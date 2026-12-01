import 'family.dart';
import 'member_policy.dart';
import 'member_policy_store.dart';
import 'permissions.dart';

/// Fachlogik der Sperre durch Moderatoren (#119, K5, E-114); kennt nur den [MemberPolicyStore]-Port. Gesendet wird
/// nicht hier, sondern in `ContactSync` (kein Gateway-Zugriff). Alle Abläufe sind serialisiert.
class MemberPolicyService {
  MemberPolicyService({required this.store, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final MemberPolicyStore store;
  final DateTime Function() _clock;

  Future<void> _tail = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() op) {
    final next = _tail.then((_) => op());
    _tail = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  DateTime get _now => DateTime.fromMillisecondsSinceEpoch(_clock().toUtc().millisecondsSinceEpoch, isUtc: true);

  /// Entscheidet über ein empfangenes Ereignis und speichert es bei [MemberPolicyVerdict.apply].
  Future<MemberPolicyVerdict> apply({
    required MemberPolicy incoming,
    required String sender,
    required String signalRoomId,
    required Family? family,
  }) => _serial(() async {
    final stored = family == null ? null : await store.get(family.roomId, incoming.userId);
    final count = family == null ? 0 : (await store.all(family.roomId)).length;
    final verdict = MemberPolicyRules.decide(
      incoming: incoming,
      sender: sender,
      signalRoomId: signalRoomId,
      family: family,
      stored: stored,
      countInRoom: count,
    );
    if (verdict == MemberPolicyVerdict.apply) await store.put(signalRoomId, incoming.copyWith(sender: sender));
    return verdict;
  });

  /// Rechnet die nächste Fassung für [target]; schreibt nichts. `ver = gespeichert.ver + 1`,
  /// `ts = max(jetzt, gespeichert.ts + 1)`.
  Future<MemberPolicy> next({required String roomId, required String me, required String target, required bool blocked}) =>
      _serial(() async {
        final cur = await store.get(roomId, target);
        final now = _now.millisecondsSinceEpoch;
        final ts = cur == null || now > cur.tsMs ? now : cur.tsMs + 1;
        return MemberPolicy(
          userId: target,
          blocked: blocked,
          version: (cur?.version ?? 0) + 1,
          updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true),
          sender: me,
        );
      });

  /// Schreibt eine selbst gesendete Fassung; `false`, wenn inzwischen eine neuere gespeichert ist (kein Überschreiben).
  /// Ist genau diese Fassung schon gespeichert (das Echo des Gateways war schneller), gilt das als Erfolg.
  Future<bool> applyLocal(String roomId, MemberPolicy record) => _serial(() async {
    final cur = await store.get(roomId, record.userId);
    if (cur != null) {
      final c = MemberPolicy.compare(record, cur);
      if (c < 0) return false;
      if (c == 0) return true;
    }
    await store.put(roomId, record);
    return true;
  });

  /// Dieselbe Fassung mit frischem `ts = max(jetzt, ts + 1)` (Wiederholung, D10): sonst verwürfe `decode` eine alte Kopie.
  MemberPolicy restamp(MemberPolicy cur) {
    final now = _now.millisecondsSinceEpoch;
    final ts = now > cur.tsMs ? now : cur.tsMs + 1;
    return MemberPolicy(
      userId: cur.userId,
      blocked: cur.blocked,
      version: cur.version,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true),
      sender: cur.sender,
    );
  }

  /// Ziele mit `blocked` im Raum (für die Anzeige der Moderatoren).
  Future<Set<String>> blockedTargets(String roomId) async => <String>{
    for (final p in await store.all(roomId))
      if (p.blocked) p.userId,
  };

  /// Gespeicherter Stand für [target] im Raum.
  Future<MemberPolicy?> stored(String roomId, String target) => store.get(roomId, target);

  /// Liegt irgendwo ein `blocked`-Datensatz für [me] (Kaltstart, D10a)?
  Future<bool> blockedForMe(String me) async => (await store.forTarget(me)).any((p) => p.blocked);

  /// Gilt für [me] eine Sperre? (D3, D10a)
  Future<bool> locked({required FamilyKnowledge knowledge, required Family? family, required String me}) async {
    final room = family == null ? null : await store.get(family.roomId, me);
    final any = knowledge == FamilyKnowledge.known && room != null ? room.blocked : await blockedForMe(me);
    return MemberPolicyRules.locksContacts(knowledge: knowledge, family: family, me: me, roomRecord: room, anyBlockedRecord: any);
  }

  /// Eigene, noch gesperrte Ziele, die [me] erneut senden darf: ich bin noch Moderator, das Ziel ist noch Mitglied
  /// und kein Moderator (D10).
  Future<List<MemberPolicy>> resendable({required String me, required Family? family}) async {
    if (family == null || !Permissions.isModeratorId(family, me)) return const <MemberPolicy>[];
    return <MemberPolicy>[
      for (final p in await store.all(family.roomId))
        if (p.blocked && p.sender == me && family.member(p.userId) != null && !Permissions.isModeratorId(family, p.userId)) p,
    ];
  }
}

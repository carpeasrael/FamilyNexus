import 'dart:convert';

import 'contacts.dart' show ContactLimits;
import 'family.dart';
import 'permissions.dart';
import 'server.dart';

/// Grenzen der Sperre durch Moderatoren (#119, K5, E-114). Wirken auf Ablage, Puffer, Verlauf und Wiederholung.
class MemberPolicyLimits {
  const MemberPolicyLimits._();

  /// Gespeicherte Datensätze je Familienraum (nur Zeilen für Familienmitglieder, jeder Status).
  static const int maxPerRoom = 200;

  /// Gepufferte, noch nicht entscheidbare Einträge: je Absender (Ziele), je Raum, Zahl der Absender.
  static const int maxPendingPerSender = 200;
  static const int maxPendingPerRoom = 400;
  static const int maxPendingSenders = 20;

  /// Verlauf im Gateway (je Absender, je Raum).
  static const int maxHistoryPerSender = 200;
  static const int maxHistoryPerRoom = 600;

  /// Ein gepufferter Eintrag verfällt bei bekannter Familie nach dieser Zeit (oder nach [maxUndecided] Neubewertungen).
  static const Duration pendingExpiry = Duration(minutes: 10);
  static const int maxUndecided = 3;

  /// Wiederholung durch den sperrenden Moderator: Anlässe werden zusammengefasst, je Ziel höchstens ein Ereignis je Frist.
  static const Duration resendCoalesce = Duration(seconds: 30);
  static const Duration resendMinInterval = Duration(hours: 1);
}

/// Sperre der Kontakte außerhalb der Familie für ein Mitglied, gesetzt von einem Moderator (#119, K5, §9.4).
/// [sender] ist der Absender des Ereignisses (nicht Teil des Ereignisinhalts), [version] und [updatedAt] ordnen
/// Fassungen desselben Ziels.
class MemberPolicy {
  const MemberPolicy({
    required this.userId,
    required this.blocked,
    required this.version,
    required this.updatedAt,
    this.sender = '',
  });

  final String userId;
  final bool blocked;
  final int version;
  final DateTime updatedAt;
  final String sender;

  int get tsMs => updatedAt.millisecondsSinceEpoch;

  List<String> validate() => <String>[
    if (!MatrixIds.isUserId(userId)) 'userId',
    if (version < 1 || version > ContactLimits.maxVersion) 'ver',
    if (tsMs.abs() > 8640000000000000) 'ts',
  ];

  MemberPolicy copyWith({String? sender}) =>
      MemberPolicy(userId: userId, blocked: blocked, version: version, updatedAt: updatedAt, sender: sender ?? this.sender);

  String get _canonical => json.encode(<String, Object?>{'contacts': blocked ? 'blocked' : 'allowed', 'ts': tsMs, 'userId': userId, 'ver': version});

  /// Totalordnung `(ver, ts, kanonische Darstellung)`, wie bei den Kontaktdatensätzen (E-40): positiv, wenn [a] gewinnt.
  static int compare(MemberPolicy a, MemberPolicy b) {
    final v = a.version.compareTo(b.version);
    if (v != 0) return v;
    final t = a.tsMs.compareTo(b.tsMs);
    if (t != 0) return t;
    return a._canonical.compareTo(b._canonical);
  }

  @override
  bool operator ==(Object other) =>
      other is MemberPolicy &&
      other.userId == userId &&
      other.blocked == blocked &&
      other.version == version &&
      other.tsMs == tsMs &&
      other.sender == sender;

  @override
  int get hashCode => Object.hash(userId, blocked, version, tsMs, sender);
}

/// Ereignisformat (E-114 K5, D1): Megolm-verschlüsseltes Zeitleisten-Ereignis im Familienraum. Ob der Absender
/// Moderator ist, entscheidet [MemberPolicyRules.decide] aus dem Raumzustand, nie aus dem Inhalt.
class MemberPolicyCodec {
  const MemberPolicyCodec._();

  static const String type = 'de.inneso.familynexus.member_policy';
  static const int schema = 1;
  static const Set<String> _keys = <String>{'v', 'userId', 'contacts', 'ver', 'ts'};

  static Map<String, Object?> encode(MemberPolicy p) {
    final problems = p.validate();
    if (problems.isNotEmpty) throw StateError('Ungültige Sperre: ${problems.join(',')}');
    return <String, Object?>{
      'v': schema,
      'userId': p.userId,
      'contacts': p.blocked ? 'blocked' : 'allowed',
      'ver': p.version,
      'ts': p.tsMs,
    };
  }

  /// `null` bei ungültigem Inhalt: fremde Felder, unbekannte Version, falsche Typen, ungültige Kennungen, Inhalt über
  /// [ContactLimits.maxContentBytes] (vor dem Zerlegen) oder `ts` mehr als [ContactLimits.maxSkew] neben [serverTime].
  static MemberPolicy? decode(Map<String, Object?> c, {required String sender, required DateTime serverTime}) {
    if (!MatrixIds.isUserId(sender)) return null;
    try {
      if (utf8.encode(json.encode(c)).length > ContactLimits.maxContentBytes) return null;
    } on JsonUnsupportedObjectError {
      return null; // nicht als JSON darstellbarer Inhalt
    }
    if (c.length != _keys.length || !c.keys.every(_keys.contains)) return null;
    if (c['v'] != schema) return null;
    final userId = c['userId'];
    final contacts = c['contacts'];
    final ver = c['ver'];
    final ts = c['ts'];
    if (userId is! String || contacts is! String || ver is! int || ts is! int) return null;
    if (contacts != 'blocked' && contacts != 'allowed') return null;
    if (ts.abs() > 8640000000000000) return null;
    final at = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
    if (at.difference(serverTime.toUtc()).abs() > ContactLimits.maxSkew) return null;
    final p = MemberPolicy(userId: userId, blocked: contacts == 'blocked', version: ver, updatedAt: at, sender: sender);
    return p.validate().isEmpty ? p : null;
  }

  /// Lokale Ablage: dieselben Werte ohne Zeitprüfung.
  static MemberPolicy? fromStored({
    required String userId,
    required String contacts,
    required int version,
    required int updatedMs,
    required String sender,
  }) {
    if (contacts != 'blocked' && contacts != 'allowed') return null;
    if (updatedMs.abs() > 8640000000000000) return null;
    final p = MemberPolicy(
      userId: userId,
      blocked: contacts == 'blocked',
      version: version,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedMs, isUtc: true),
      sender: sender,
    );
    return p.validate().isEmpty ? p : null;
  }
}

/// Was der Empfänger über seine Familie weiß (D2, D10a).
enum FamilyKnowledge {
  /// Die Familie ist gebaut.
  known,

  /// Keine Familie bekannt, aber noch nicht gesichert (Kaltstart).
  unconfirmed,

  /// Gesichert: keine Familie.
  confirmedNone,
}

enum MemberPolicyVerdict { apply, stale, notModerator, badTarget, badSender, badVersion, otherFamily, deferred, limit }

/// Reine Regeln der Sperre (E-114 K5, D2, D3, D10a). Kein SDK, keine Ablage.
class MemberPolicyRules {
  const MemberPolicyRules._();

  /// Entscheidung über ein empfangenes Ereignis (Reihenfolge fest). [family] ist der Stand des Empfängers,
  /// [signalRoomId] die Raum-ID der gescannten Zeitleiste, [countInRoom] die Zahl der gespeicherten Zeilen des Raums.
  static MemberPolicyVerdict decide({
    required MemberPolicy incoming,
    required String sender,
    required String signalRoomId,
    required Family? family,
    required MemberPolicy? stored,
    required int countInRoom,
  }) {
    if (family == null) return MemberPolicyVerdict.deferred;
    if (signalRoomId != family.roomId) return MemberPolicyVerdict.otherFamily;
    final role = Permissions.roleOf(family, sender);
    if (role == null) return MemberPolicyVerdict.deferred;
    if (role != Role.moderator) return MemberPolicyVerdict.notModerator;
    if (incoming.userId == sender) return MemberPolicyVerdict.badSender;
    if (Permissions.isModeratorId(family, incoming.userId)) return MemberPolicyVerdict.badTarget;
    if (family.member(incoming.userId) == null) return MemberPolicyVerdict.deferred;
    if (stored != null) {
      if (incoming.version > stored.version + ContactLimits.maxVersionStep) return MemberPolicyVerdict.badVersion;
      if (MemberPolicy.compare(incoming, stored) <= 0) return MemberPolicyVerdict.stale;
    }
    if (stored == null && countInRoom >= MemberPolicyLimits.maxPerRoom) return MemberPolicyVerdict.limit;
    return MemberPolicyVerdict.apply;
  }

  /// Darf [me] für [target] setzen? Ich bin Moderator, das Ziel nicht ich und kein Moderator (Senden und Empfang).
  static bool canSet(Family? family, String target, String me) =>
      family != null && target != me && Permissions.isModeratorId(family, me) && !Permissions.isModeratorId(family, target);

  /// Gilt für [me] gerade eine Sperre? [roomRecord] ist die Zeile `(family.roomId, me)`, [anyBlockedRecord] ob
  /// irgendein Raum für [me] `blocked` trägt. Moderatoren sind nie gesperrt, solange die Familie bekannt ist; eine
  /// unbekannte Rolle bei vorhandener Sperrzeile gilt als gesperrt (nie [Family.myRole], das fällt auf `member` zurück).
  static bool locksContacts({
    required FamilyKnowledge knowledge,
    Family? family,
    required String me,
    required MemberPolicy? roomRecord,
    required bool anyBlockedRecord,
  }) {
    switch (knowledge) {
      case FamilyKnowledge.confirmedNone:
        return false;
      case FamilyKnowledge.unconfirmed:
        return anyBlockedRecord;
      case FamilyKnowledge.known:
        if (family == null) return anyBlockedRecord;
        if (roomRecord == null || !roomRecord.blocked) return false;
        return Permissions.roleOf(family, me) != Role.moderator;
    }
  }
}

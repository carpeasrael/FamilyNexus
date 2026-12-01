import 'family.dart';
import 'member_policy.dart';

/// Ein noch nicht entscheidbares Ereignis der Sperre (E-114 K5, D5).
class PendingMemberPolicy {
  PendingMemberPolicy({required this.sender, required this.policy, required this.roomId, required this.receivedAt});

  final String sender;
  final MemberPolicy policy;
  final String roomId;
  final DateTime receivedAt;

  /// Wann die Familie zum ersten Mal bekannt war, seit der Eintrag liegt (Beginn der Ablauffrist).
  DateTime? knownSince;

  /// Neubewertungen bei bekannter Familie, die den Eintrag nicht entscheiden konnten.
  int undecided = 0;

  String get target => policy.userId;
}

/// Puffer der Ereignisse, die noch nicht entschieden werden können (Familie, Rolle des Absenders oder Ziel unbekannt,
/// E-114 K5, D5). Reine Klasse: kein SDK, keine Timer, keine Ablage; der Aufrufer ruft [reevaluate] bei jeder Änderung
/// des Familienstands auf und entscheidet die gelieferten Einträge endgültig (`MemberPolicyService.apply`).
///
/// Je (Raum, Absender, Ziel) bleibt nur die neueste Fassung. Grenzen aus [MemberPolicyLimits]: je Absender 200 Ziele, je
/// Raum 400 Einträge, 20 Absender. Ist die Raumgrenze erreicht, fällt der älteste Eintrag des Absenders mit den meisten
/// Einträgen, ein neuer Absender über 20 wird abgewiesen. Ablauf bei **bekannter** Familie: nach
/// [MemberPolicyLimits.pendingExpiry] (ab dem späteren von Eingang und Bekanntwerden der Familie) oder nach
/// [MemberPolicyLimits.maxUndecided] Neubewertungen ohne Entscheidung; ohne bekannte Familie verfällt nichts.
class MemberPolicyBuffer {
  MemberPolicyBuffer({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// Einfügereihenfolge = Alter (ein Ersetzen hängt den Eintrag hinten an).
  final Map<String, PendingMemberPolicy> _entries = <String, PendingMemberPolicy>{};

  /// Zähler (nie Kennungen): abgewiesene und verfallene Einträge.
  int rejected = 0;
  int expired = 0;

  int get length => _entries.length;

  List<PendingMemberPolicy> get entries => List<PendingMemberPolicy>.unmodifiable(_entries.values);

  int countFor(String roomId, String sender) => _entries.values.where((e) => e.roomId == roomId && e.sender == sender).length;

  static String _key(String room, String sender, String target) => '$room\u0000$sender\u0000$target';

  /// Nimmt ein Ereignis auf. `false`, wenn es abgewiesen wurde (neuer Absender über der Grenze); eine nicht neuere
  /// Fassung desselben Schlüssels ändert nichts und gilt als aufgenommen.
  bool add({required String sender, required MemberPolicy policy, required String roomId}) {
    final key = _key(roomId, sender, policy.userId);
    final old = _entries[key];
    if (old != null) {
      if (MemberPolicy.compare(policy, old.policy) <= 0) return true;
      _entries.remove(key);
    } else {
      final inRoom = _entries.values.where((e) => e.roomId == roomId).toList();
      final mine = inRoom.where((e) => e.sender == sender).toList();
      if (mine.isEmpty && inRoom.map((e) => e.sender).toSet().length >= MemberPolicyLimits.maxPendingSenders) {
        rejected++;
        return false;
      }
      if (mine.length >= MemberPolicyLimits.maxPendingPerSender) {
        _evict(mine.first);
      } else if (inRoom.length >= MemberPolicyLimits.maxPendingPerRoom) {
        _evict(_oldestOfBiggestSender(inRoom));
      }
    }
    _entries[key] = PendingMemberPolicy(sender: sender, policy: policy, roomId: roomId, receivedAt: _clock());
    return true;
  }

  void _evict(PendingMemberPolicy e) {
    _entries.remove(_key(e.roomId, e.sender, e.target));
    rejected++;
  }

  PendingMemberPolicy _oldestOfBiggestSender(List<PendingMemberPolicy> inRoom) {
    final counts = <String, int>{};
    for (final e in inRoom) {
      counts[e.sender] = (counts[e.sender] ?? 0) + 1;
    }
    var best = inRoom.first.sender;
    for (final e in inRoom) {
      if (counts[e.sender]! > counts[best]!) best = e.sender;
    }
    return inRoom.firstWhere((e) => e.sender == best);
  }

  /// Bewertet alle Einträge neu (Änderung des Familienstands). Liefert die Einträge, die nicht mehr „zurückgestellt“
  /// sind, und entfernt sie aus dem Puffer; der Aufrufer entscheidet sie endgültig. Ohne bekannte [family] geschieht
  /// nichts. Einträge, die weiter zurückgestellt sind, verfallen nach der Ablaufregel.
  List<PendingMemberPolicy> reevaluate(Family? family) {
    if (family == null) return const <PendingMemberPolicy>[];
    final now = _clock();
    final ready = <PendingMemberPolicy>[];
    for (final e in _entries.values.toList()) {
      e.knownSince ??= now;
      final verdict = MemberPolicyRules.decide(
        incoming: e.policy,
        sender: e.sender,
        signalRoomId: e.roomId,
        family: family,
        stored: null,
        countInRoom: 0,
      );
      final key = _key(e.roomId, e.sender, e.target);
      if (verdict != MemberPolicyVerdict.deferred) {
        _entries.remove(key);
        ready.add(e);
        continue;
      }
      e.undecided++;
      final since = e.knownSince!.isAfter(e.receivedAt) ? e.knownSince! : e.receivedAt;
      if (e.undecided >= MemberPolicyLimits.maxUndecided || now.difference(since) > MemberPolicyLimits.pendingExpiry) {
        _entries.remove(key);
        expired++;
      }
    }
    return ready;
  }

  void clear() => _entries.clear();
}

/// Drosselung der Wiederholung durch den sperrenden Moderator (E-114 K5, D10): Anlässe (neues Mitglied, Sitzungsstart)
/// setzen nur ein Merkzeichen und werden [MemberPolicyLimits.resendCoalesce] zusammengefasst; je Ziel wird höchstens
/// ein Ereignis je [MemberPolicyLimits.resendMinInterval] gesendet. Reine Klasse; der Aufrufer treibt sie.
class MemberPolicyResender {
  MemberPolicyResender({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  DateTime? _flagAt;
  final Map<String, DateTime> _lastSent = <String, DateTime>{};
  List<String> _queue = <String>[];

  /// Ein Anlass: merkt einen Lauf vor (der erste Anlass einer Gruppe setzt den Beginn der Zusammenfassung).
  void trigger() => _flagAt ??= _clock();

  /// Ein Lauf ist fällig: ein Anlass liegt länger als die Zusammenfassungsfrist, oder ein früherer Lauf blieb unfertig.
  bool get due {
    if (_queue.isNotEmpty) return true;
    final at = _flagAt;
    return at != null && _clock().difference(at) >= MemberPolicyLimits.resendCoalesce;
  }

  bool get pending => _queue.isNotEmpty || _flagAt != null;

  /// Zeitpunkt, ab dem [due] wahr wird (für den Aufrufer, der einen Timer setzt); `null` ohne Anlass.
  DateTime? get dueAt => _queue.isNotEmpty ? _clock() : _flagAt?.add(MemberPolicyLimits.resendCoalesce);

  /// Plant einen Lauf für [targets] (jetzt noch sendbare Ziele): löscht das Merkzeichen und übernimmt die Ziele, die
  /// innerhalb von [MemberPolicyLimits.resendMinInterval] nicht gesendet wurden. Liefert die Warteschlange.
  List<String> plan(Iterable<String> targets) {
    _flagAt = null;
    final now = _clock();
    _queue = <String>[
      for (final t in targets)
        if (_lastSent[t] == null || now.difference(_lastSent[t]!) >= MemberPolicyLimits.resendMinInterval) t,
    ];
    return List<String>.unmodifiable(_queue);
  }

  /// Das Ereignis für [target] wurde gesendet.
  void sent(String target) {
    _lastSent[target] = _clock();
    _queue.remove(target);
  }

  /// Leert alles (Abmelden, Familienwechsel).
  void reset() {
    _flagAt = null;
    _queue = <String>[];
    _lastSent.clear();
  }
}

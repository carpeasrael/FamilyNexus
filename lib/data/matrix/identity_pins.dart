/// Ergebnis von [decide] für die Identität eines Mitglieds (#133).
enum IdentityDecision {
  /// Noch kein Pin und nichts gesperrt: den Schlüssel merken (TOFU).
  firstSeen,

  /// Pin passt, nichts gesperrt.
  ok,

  /// Anderer Schlüssel als gemerkt, oder Geräte sind (noch) gesperrt: Die Aktion „Akzeptieren“ steht an.
  changed,
}

/// Entscheidung zur Identität eines Mitglieds. Entsperrt wird nie hier, sondern nur durch das ausdrückliche
/// Akzeptieren (E-37): Kontodaten, die der Server liefert, können also keine Sperre aufheben.
///
/// * anderer Pin als der Schlüssel ⇒ [IdentityDecision.changed];
/// * ein gesperrtes Gerät ⇒ [IdentityDecision.changed], auch bei passendem oder fehlendem Pin (sonst
///   verschwände die Aktion „Akzeptieren“, obwohl Geräte gesperrt bleiben);
/// * sonst: kein Pin ⇒ [IdentityDecision.firstSeen], passender Pin ⇒ [IdentityDecision.ok].
IdentityDecision decide({required String? pinned, required String pub, required bool anyBlocked}) {
  if (pinned != null && pinned != pub) return IdentityDecision.changed;
  if (anyBlocked) return IdentityDecision.changed;
  return pinned == null ? IdentityDecision.firstSeen : IdentityDecision.ok;
}

/// Ergebnis von [resolvePin].
typedef PinResolution = ({IdentityDecision decision, String? pinned, bool adopt});

/// Bestimmt Pin, Entscheidung und lokale Übernahme (#142). Vorrang: ausdrücklich akzeptiert, lokale Kopie dieses
/// Geräts, Kontodaten (vom Server änderbar), noch nicht gespeicherter erster Pin. Übernommen wird nur, wenn es lokal
/// noch keinen Vermerk gibt und die Identität nicht als geändert gilt.
PinResolution resolvePin({
  String? accepted,
  String? local,
  String? account,
  String? pending,
  required String pub,
  required bool anyBlocked,
}) {
  final pinned = accepted ?? local ?? account ?? pending;
  final decision = decide(pinned: pinned, pub: pub, anyBlocked: anyBlocked);
  final adopt = local == null && decision != IdentityDecision.changed;
  return (decision: decision, pinned: pinned, adopt: adopt);
}

/// Ob ein Gerät gesperrt ist, weil die App es gesperrt hat. Das SDK meldet ein Gerät auch dann als gesperrt,
/// wenn seine Selbstsignatur ungültig ist (`DeviceKeys.blocked = gesperrt || !selfSigned`); das hebt kein
/// Akzeptieren auf und würde einen Dauer-Fehlalarm erzeugen. Deshalb zählen nur Geräte mit gültiger Selbstsignatur.
bool anyBlocked(Iterable<({bool blocked, bool selfSigned})> devices) => devices.any((d) => d.blocked && d.selfSigned);

/// „Akzeptieren“ ist möglich, wenn die Identität in dieser Sitzung als geändert erkannt wurde oder Geräte noch
/// gesperrt sind (die Sperre überlebt Neustarts in der SDK-Datenbank).
bool canAccept({required bool identityChanged, required bool anyBlocked}) => identityChanged || anyBlocked;

/// Gemerkte Identitätsschlüssel der Mitglieder (TOFU, E-37) mit lokalem Vorrang vor noch nicht synchronisierten
/// Kontodaten. Das SDK aktualisiert `accountData` erst mit dem nächsten Sync, `setAccountData` überschreibt es
/// nicht: Ohne diesen Vorrang läse ein Abgleich direkt nach dem Akzeptieren noch den alten Pin und sperrte neu.
///
/// Seit #703 ist das Pin-Buch das Schreib-Buch des Spiegels; die Entscheidung trifft die gemeinsame Quelle „in dieser Sitzung
/// akzeptiert“ im Gateway (`_contactAcceptedPins`, beide Zweige).
class IdentityPinBook {
  final Map<String, ({String pub, String? base, String? own})> _accepted = <String, ({String pub, String? base, String? own})>{};
  final Map<String, String> _pending = <String, String>{};
  final Set<String> _mirrored = <String>{};

  /// Ausdrücklich akzeptierter Pin, solange die Kontodaten ihn noch nicht zeigen. Das Gateway liest ihn nur noch für die
  /// Bedingung des Spiegels (#703); die Entscheidung nimmt die gemeinsame Quelle.
  String? accepted(String uid) => _accepted[uid]?.pub;

  /// Noch nicht gespeicherter erster Pin.
  String? pending(String uid) => _pending[uid];

  /// Maßgeblicher Pin: lokal akzeptiert, sonst die lokale Kopie dieses Geräts (#142), sonst die Kontodaten, sonst
  /// ein noch nicht gespeicherter erster Pin.
  String? pinned(String uid, Map<String, String> accountPins, {Map<String, String> local = const <String, String>{}}) =>
      _accepted[uid]?.pub ?? local[uid] ?? accountPins[uid] ?? _pending[uid];

  /// Der Nutzer hat [pub] akzeptiert. [base] ist der Kontodaten-Pin zu diesem Zeitpunkt. Erst nach erfolgreichem
  /// Schreiben der Kontodaten aufrufen.
  /// [own] ist ein von diesem Gerät geschriebener, überholter Wert (#703): Sein Echo gilt nicht als Entscheidung eines anderen Geräts.
  void accept(String uid, String pub, {required String? base, String? own}) {
    _accepted[uid] = (pub: pub, base: base, own: own);
    _last[uid] = pub;
    _acceptedAt[uid] = _seq;
    _viewAt[uid] = _lastView;
    // #711: eine neue Entscheidung, neues Budget für Korrekturen.
    _corrections.remove(uid);
    _failures.remove(uid);
    _corrected.remove(uid);
    _pending.remove(uid);
  }

  /// Räumt akzeptierte Pins auf, sobald die Kontodaten sie zeigen oder inzwischen anders lauten (ein anderes
  /// eigenes Gerät hat anders entschieden). Bei fehlendem Ausgangswert genügt das Erscheinen eines Pins. Das Echo eines
  /// eigenen überholten Schreibens (`own`, #703) räumt nicht.
  ///
  /// #711: Auch das Echo **jedes** in dieser Sitzung von diesem Gerät gesendeten Werts ([sending]) räumt nicht. Unabhängig
  /// davon, ob der akzeptierte Eintrag schon geräumt ist (die Kontodaten zeigten den neuen Wert bereits einmal): Zeigen die
  /// Kontodaten einen ersetzten eigenen Wert statt des in dieser Sitzung zuletzt hier akzeptierten ([_last]), ist die Kennung
  /// „veraltet“. Korrigiert wird erst, wenn kein eigenes Schreiben der Pin-Map mehr unterwegs ist ([hasStale]): Dann hat ein
  /// ehrlicher Server alle früheren Schreibvorgänge verarbeitet, und die Korrektur ist der zuletzt verarbeitete Wert. Nach
  /// einer gelungenen Korrektur wird derselbe veraltete Wert nicht erneut korrigiert, bis die Kontodaten etwas anderes zeigen;
  /// höchstens [maxCorrections] Korrektur-Versuche (gelungen oder gescheitert) je Kennung und Entscheidung. Korrigiert wird nur
  /// für Kennungen, für die [isMember] gilt (beigetretene Familienmitglieder: nur ihr Eintrag gehört in den Spiegel).
  ///
  /// #711 (Fassung 9): Korrekturziel ist der zuletzt hier akzeptierte Wert, sonst der hier geschriebene erste Pin ([_target]).
  /// Auch ein **fehlender** Eintrag gilt als ersetzt, wenn sich der Sync-Stand seit dieser Entscheidung geändert hat (ein
  /// älteres eigenes Schreiben ohne die Kennung wurde zuletzt verarbeitet); ein bloß noch ausstehendes Echo nicht.
  void synced(Map<String, String> accountPins, {bool Function(String uid)? isMember}) {
    final view = _canonical(accountPins);
    _lastView = view;
    bool member(String uid) => isMember?.call(uid) ?? true;
    _accepted.removeWhere((uid, a) {
      final cur = accountPins[uid];
      return cur != null && (cur == a.pub || (cur != a.base && cur != a.own && !_ownEcho(uid, cur)));
    });
    _corrected.removeWhere((uid, v) => (accountPins[uid] ?? _missing) != v || !member(uid));
    _written.removeWhere((uid, _) => accountPins.containsKey(uid));
    // Inhalt: Jedes Schreiben trägt für ein Mitglied den zuletzt hier akzeptierten Wert, solange die Kontodaten einen ersetzten
    // eigenen Wert zeigen, unabhängig vom Budget (sonst schriebe ein Schreiben aus einem anderen Anlass den ersetzten Wert fort).
    _replaced.clear();
    for (final uid in <String>{..._last.keys, ..._firstPins.keys}) {
      if (!member(uid)) continue;
      final cur = accountPins[uid];
      final replaced = cur == null
          // fehlt: nur, wenn sich der Sync-Stand seit der Entscheidung geändert hat (sonst steht bloß das Echo aus)
          ? _viewAt[uid] != null && _viewAt[uid] != view
          // anderer Wert: nur ein ersetzter eigener (ein Wert eines anderen eigenen Geräts löst nichts aus)
          : cur != _target(uid) && _ownEcho(uid, cur);
      if (replaced) _replaced.add(uid);
    }
    // Abschluss-Schreiben (Fassung 10): für jedes Mitglied mit Korrekturziel, dessen Kontodaten-Eintrag fehlt, das Ziel zeigen
    // oder einen eigenen ersetzten Wert zeigen. Ein Wert eines anderen eigenen Geräts bleibt.
    _closingTargets.clear();
    for (final uid in <String>{..._last.keys, ..._firstPins.keys}) {
      if (!member(uid)) continue;
      final cur = accountPins[uid];
      if (cur == null || cur == _target(uid) || _ownEcho(uid, cur)) _closingTargets.add(uid);
    }
    // Auslöser: ein eigenes Korrektur-Schreiben nur im Rahmen des Budgets und nicht erneut für einen schon korrigierten Wert.
    _stale
      ..clear()
      ..addAll(<String, String>{
        for (final uid in _replaced)
          if (accountPins[uid] ?? _missing case final cur
              when _corrected[uid] != cur && (_corrections[uid] ?? 0) < maxCorrections && (_failures[uid] ?? 0) < maxCorrections)
            uid: cur,
      });
  }

  /// #711: Höchstens so viele Korrektur-Versuche je Kennung und Entscheidung (Schutz vor einer Schreibschleife, etwa zwischen
  /// zwei eigenen Geräten, die verschieden entschieden haben, mit einem Server, der alte Werte wiederholt, oder bei dauerhaft
  /// scheiterndem Schreiben).
  static const int maxCorrections = 3;

  /// #711: je Kennung jeder Wert, den ein Schreiben dieses Geräts in dieser Sitzung trug (auch unverändert mitgetragene), mit
  /// der laufenden Nummer des ersten Schreibens, das ihn trug.
  final Map<String, Map<String, int>> _sent = <String, Map<String, int>>{};

  /// #711: Platzhalter für einen fehlenden Eintrag in [_stale]/[_corrected].
  static const String _missing = '\u0000';

  /// #711: hier geschriebene erste Pins (Korrekturziel, wenn nichts akzeptiert ist), bis [clear].
  final Map<String, String> _firstPins = <String, String>{};

  /// #711: Sync-Stand bei der letzten Entscheidung je Kennung (Akzeptieren, geschriebener erster Pin) und der zuletzt gesehene.
  final Map<String, String> _viewAt = <String, String>{};
  String _lastView = '';

  static String _canonical(Map<String, String> m) => (m.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join(';');

  /// #711: das Korrekturziel einer Kennung.
  String? _target(String uid) => _last[uid] ?? _firstPins[uid];

  /// #711: laufende Nummer der Schreibvorgänge dieser Sitzung und je Kennung der Stand beim letzten Akzeptieren. Ein Wert ist
  /// ein ersetzter **eigener** Wert, wenn ihn ein Schreiben trug, das vor diesem Akzeptieren abging; spätere Schreibvorgänge
  /// tragen den akzeptierten Wert, außer ein anderes eigenes Gerät hat inzwischen anders entschieden.
  int _seq = 0;
  final Map<String, int> _acceptedAt = <String, int>{};

  /// #711: der in dieser Sitzung zuletzt auf diesem Gerät akzeptierte Wert je Kennung, aus beiden Zweigen ([accept], [reaccept];
  /// keine der beiden Methoden schreibt selbst). Er ist das Korrekturziel ([_target]); korrigiert wird nur für beigetretene
  /// Mitglieder nach den Regeln in [synced]. Bleibt bis [clear], auch wenn [synced] den akzeptierten Eintrag räumt.
  final Map<String, String> _last = <String, String>{};

  /// #711: veraltete Kennungen mit dem gezeigten ersetzten Wert.
  final Map<String, String> _stale = <String, String>{};

  /// #711: der veraltete Wert, für den eine Korrektur schon gelungen ist (bis die Kontodaten etwas anderes zeigen).
  final Map<String, String> _corrected = <String, String>{};
  final Map<String, int> _corrections = <String, int>{};

  /// #711: Mitglieder, deren Kontodaten einen ersetzten eigenen Wert zeigen (Inhalt von [merged], ohne Budget).
  final Set<String> _replaced = <String>{};

  /// #711: gescheiterte Korrektur-Versuche je Kennung; zurückgesetzt, sobald ein Schreiben der Pin-Map gelingt.
  final Map<String, int> _failures = <String, int>{};

  /// #711: geschriebene erste Pins, bis der Sync-Stand einen Eintrag für die Kennung zeigt.
  final Map<String, String> _written = <String, String>{};

  /// #711: Kennungen, die das laufende Schreiben aus [_persistPins] korrigiert (mit dem veralteten Wert).
  Map<String, String> _correcting = const <String, String>{};

  /// #711 (Fassung 10): Abschluss-Schreiben. Waren eigene Schreibvorgänge der Pin-Map gleichzeitig unterwegs ([_overlap]),
  /// kann der Server einen älteren zuletzt verarbeitet haben. Sind dann alle beantwortet, ist ein Abschluss-Schreiben fällig
  /// ([_closingDue]): Bei einem ehrlichen Server wird es nach allen früheren verarbeitet und trägt für jedes Mitglied in
  /// [_closingTargets] das Korrekturziel, unabhängig davon, was Echos bisher gezeigt haben. Scheitert es, wird es wie eine
  /// Korrektur mit wachsender Wartezeit wiederholt, höchstens [maxCorrections]-mal in Folge.
  bool _overlap = false;
  bool _closingDue = false;
  bool _closingInWrite = false;
  int _closingFailures = 0;
  final Set<String> _closingTargets = <String>{};
  int _inFlight = 0;

  bool _ownEcho(String uid, String value) {
    final sentAt = _sent[uid]?[value];
    final acceptedAt = _acceptedAt[uid];
    return sentAt != null && acceptedAt != null && sentAt <= acceptedAt;
  }

  /// #711: Vor jedem Schreiben der Pin-Map aufrufen (danach [sent]). Vermerkt jeden Wert, den der Inhalt trägt, auch einen
  /// unverändert aus den Kontodaten mitgetragenen: Wird dieses Schreiben zuletzt verarbeitet, steht er als Ergebnis dieses
  /// Geräts in den Kontodaten. [persist]: das Schreiben des Spiegels, dessen Erfolg [persisted] meldet; nur dort zählt eine
  /// Korrektur.
  void sending(Map<String, String> body, {bool persist = false}) {
    if (persist) {
      _correcting = _inFlight == 0
          ? <String, String>{
              for (final e in _stale.entries)
                if (body[e.key] == _target(e.key)) e.key: e.value,
            }
          : const <String, String>{};
      _closingInWrite = _inFlight == 0 && _closingDue;
    }
    if (_inFlight > 0) _overlap = true;
    _seq++;
    for (final e in body.entries) {
      (_sent[e.key] ??= <String, int>{}).putIfAbsent(e.value, () => _seq);
    }
    _inFlight++;
  }

  /// #711: Das Schreiben aus [_persistPins] ist gescheitert (nur dieselbe Sitzung): gescheiterte Korrektur-Versuche zählen
  /// getrennt; nach [maxCorrections] Fehlschlägen wird erst nach einem gelungenen Schreiben wieder versucht.
  /// Gibt die Zahl der Fehlschläge in Folge der eben gescheiterten Korrektur zurück (höchster Wert ihrer Kennungen), 0, wenn
  /// es kein Korrektur-Versuch war.
  int failed() {
    var n = 0;
    if (_closingInWrite) {
      _closingInWrite = false;
      n = ++_closingFailures;
    }
    for (final uid in _correcting.keys) {
      final f = _failures[uid] = (_failures[uid] ?? 0) + 1;
      if (f > n) n = f;
    }
    _correcting = const <String, String>{};
    return n;
  }

  /// #711: Das Schreiben ist beantwortet (Erfolg oder Fehler), nur für Schreibvorgänge dieser Sitzung aufrufen.
  void sent() {
    if (_inFlight > 0) _inFlight--;
    if (_inFlight == 0 && _overlap) {
      _overlap = false;
      _closingDue = true;
      _closingFailures = 0;
    }
  }

  /// #711: Ein Korrektur- oder Abschluss-Schreiben steht an, und kein eigenes Schreiben ist unterwegs.
  bool get hasStale => _inFlight == 0 && (_stale.isNotEmpty || (_closingDue && _closingFailures < maxCorrections));

  /// Merkt den ersten Pin eines Mitglieds, bis er in den Kontodaten steht.
  void remember(String uid, String pub) {
    _pending[uid] = pub;
    _mirrored.add(uid); // schon zum Schreiben vorgemerkt: kein zweites Schreiben durch den Spiegel (#703)
  }

  /// Merkt [pub] einmal je Sitzung zum Schreiben vor, wenn der Pin eines Mitglieds im Spiegel fehlt (#703). Gibt zurück, ob
  /// vorgemerkt wurde. Rang wie [remember]: nie über einen vorhandenen Kontodaten-Eintrag.
  bool mirrorOnce(String uid, String pub) {
    if (!_mirrored.add(uid)) return false;
    _pending[uid] = pub;
    return true;
  }

  /// #703: Die Kennung wird nicht mehr im Familienzweig geführt: ein noch nicht geschriebener Pin entfällt. Ein akzeptierter,
  /// von den Kontodaten noch nicht gezeigter Pin bleibt (sonst trüge ein Schreiben vor dem Echo den alten Wert zurück).
  void forgetPending(String uid) => _pending.remove(uid);

  /// #703: Außerhalb des Familienzweigs wurde [pub] akzeptiert. Ist für die Kennung noch ein akzeptierter Eintrag offen (von
  /// [synced] noch nicht geräumt), trägt das nächste Schreiben den neuen statt des ersetzten; der selbst geschriebene frühere
  /// Wert gilt als eigener.
  void reaccept(String uid, String pub) {
    final a = _accepted[uid];
    if (a != null && a.pub != pub) _accepted[uid] = (pub: pub, base: a.base, own: a.own ?? a.pub);
    // #711: Der hier akzeptierte Wert ist das Korrekturziel, auch ohne offenen Eintrag. Korrigiert wird nur, solange bzw.
    // sobald die Kennung beigetretenes Mitglied ist (Wiederbeitritt nach dem Austritt, `synced(isMember: …)`), und nur, wenn die
    // Kontodaten einen ersetzten eigenen Wert zeigen. Eine neue Entscheidung: neues Budget wie bei [accept].
    _last[uid] = pub;
    _acceptedAt[uid] = _seq;
    _viewAt[uid] = _lastView;
    _corrections.remove(uid);
    _failures.remove(uid);
    _corrected.remove(uid);
    _pending.remove(uid);
  }

  /// Zu schreibende Kontodaten (der Spiegel): akzeptierte Pins vor den lokalen, diese vor den Kontodaten (#142: ein
  /// vom Server geänderter Wert wird beim nächsten Schreiben überschrieben), ungespeicherte erste Pins nur ohne anderen.
  Map<String, String> merged(Map<String, String> accountPins, {Map<String, String> local = const <String, String>{}}) =>
      <String, String>{
        ..._pending,
        // #711: geschrieben, vom Sync-Stand noch nicht gezeigt: nur für fehlende Einträge (ein Schreiben aus einer nachhinkenden
        // Sicht, etwa eine Korrektur, verwirft so keinen gerade gespeicherten ersten Pin).
        ..._written,
        ...accountPins,
        ...local,
        for (final e in _accepted.entries) e.key: e.value.pub,
        // #711: veraltet oder gerade korrigiert: bis die Kontodaten etwas anderes zeigen, trägt jedes Schreiben den zuletzt hier
        // akzeptierten Wert (sonst schriebe ein Schreiben vor dem Echo der Korrektur den veralteten Wert aus dem Sync-Stand zurück).
        for (final uid in <String>{..._replaced, ..._stale.keys, ..._corrected.keys, if (_closingDue) ..._closingTargets}) uid: ?_target(uid),
      };

  /// Nach erfolgreichem Schreiben: Einträge, die jetzt in [written] stehen, sind nicht mehr „ungespeichert“.
  /// #711: Ebenso ist ein Korrektur-Schreiben erledigt, sobald [written] den akzeptierten Pin trägt (bis zum nächsten Echo).
  void persisted(Map<String, String> written) {
    for (final e in _pending.entries) {
      if (written[e.key] != e.value) continue;
      _written[e.key] = e.value;
      _firstPins[e.key] = e.value;
      _viewAt[e.key] = _lastView;
    }
    _pending.removeWhere((k, v) => written[k] == v);
    _failures.clear();
    if (_closingInWrite) {
      _closingInWrite = false;
      _closingDue = false;
      _closingFailures = 0;
    }
    for (final e in _correcting.entries) {
      if (written[e.key] != _target(e.key)) continue;
      _corrections[e.key] = (_corrections[e.key] ?? 0) + 1;
      _corrected[e.key] = e.value;
      _stale.remove(e.key);
    }
    _correcting = const <String, String>{};
  }

  /// Ob ein Schreiben ansteht: ungespeicherte erste Pins oder (#711) ein Korrektur-Schreiben.
  bool get hasPending => _pending.isNotEmpty || hasStale;

  /// Abmelden.
  void clear() {
    _accepted.clear();
    _pending.clear();
    _mirrored.clear();
    _sent.clear();
    _seq = 0;
    _acceptedAt.clear();
    _last.clear();
    _stale.clear();
    _corrected.clear();
    _written.clear();
    _replaced.clear();
    _failures.clear();
    _firstPins.clear();
    _viewAt.clear();
    _lastView = '';
    _corrections.clear();
    _correcting = const <String, String>{};
    _inFlight = 0;
    _overlap = false;
    _closingDue = false;
    _closingInWrite = false;
    _closingFailures = 0;
    _closingTargets.clear();
  }
}

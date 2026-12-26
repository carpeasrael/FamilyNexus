part of '../sdk_matrix_gateway.dart';

/// Identitäten der Mitglieder (AP-5): Abgleich der Cross-Signing-Hauptschlüssel mit den lokalen und den Konto-Vermerken,
/// Sperren der Geräte bei Schlüsselwechsel, ausdrückliches Akzeptieren. Die Felder (`_pinBook`, `_localPins`,
/// `_identityChanged`, `_pinConflictLogged`, `_pinsPersisting`) und `pinsAccountData` bleiben in der Klasse (andere Module und Tests lesen sie).
mixin _IdentitiesModule on ChangeNotifier implements MatrixGateway, _ContactPorts {
  _AppClient? get _client;
  Set<String> get _identityChanged;

  /// Zwei Karten, **nur im Speicher** (K3b-2b, E-114): `_contactSessionPins` hält Sitzungs-Pins (im Fremden-Zweig entstanden
  /// oder beim Wechsel dorthin aus dem Familienzweig übernommen, siehe [_toStrangerBranch]; nach einem Akzeptieren, gleich in
  /// welchem Zweig, der akzeptierte Schlüssel), `_contactAcceptedPins` die in dieser Sitzung akzeptierten Schlüssel (seit #703
  /// gemeinsame Quelle beider Zweige, höchster Rang).
  /// Ihre **Werte** sind trotzdem nicht rein lokal: Ist oder war eine Kennung in dieser Sitzung beigetretenes Mitglied, können
  /// dieselben Schlüssel in den Kontodaten stehen oder mit einem späteren Schreiben des Pin-Buchs dorthin gelangen, auch im
  /// Fremden-Zweig gesehene oder akzeptierte. Für Kennungen, die in dieser Sitzung nie beigetreten waren, trägt die App keinen
  /// neuen Wert ein; vorhandene Einträge (frühere Sitzungen, andere eigene Geräte) bleiben stehen. Einzelheiten:
  /// `docs/KONTAKTE.md`, „Pinning von Kontakten“.
  Map<String, String> get _contactSessionPins;
  Map<String, String> get _contactAcceptedPins;

  /// #711: Sitzungs-Pins der Familienmitglieder bei inaktiver lokaler Ablage (getrennt von [_contactSessionPins], damit sie
  /// weder als Gruppen-Pin zählen noch als Kontakt gelten).
  Map<String, String> get _memberSessionPins;
  _ContactState get _contacts;
  Map<String, int> get _acceptTickets;
  int get _contactEpoch;
  bool get _disposed;
  bool get _accountDataFresh;
  bool _isJoinedFamilyId(String userId);
  Family? get _family;
  ContactPolicy get _contactPolicy;
  bool _contactMembersComplete();

  LocalIdentityPins get _localPins;
  IdentityPinBook get _pinBook;
  Set<String> get _pinConflictLogged;
  bool get _pinsPersisting;
  set _pinsPersisting(bool value);
  FamilyMember _requireMember(Family f, String userId);
  GatewayException _map(Object e);
  void _scheduleRefresh();

  /// #711: wiederholt eine anstehende Korrektur nach einem gescheiterten Korrektur-Versuch mit wachsender Wartezeit.
  void _schedulePinRetry(int failures);

  Map<String, String> _pins() {
    final raw = _client?.accountData[SdkMatrixGateway.pinsAccountData]?.content;
    return <String, String>{
      if (raw != null)
        for (final e in raw.entries)
          if (JsonRead.string(e.value) case final v? when MatrixIds.isUserId(e.key)) e.key: v,
    };
  }

  void _setBlocked(String userId, bool blocked) {
    final list = _client?.userDeviceKeys[userId];
    if (list == null) return;
    for (final d in list.deviceKeys.values) {
      if (d.blocked != blocked) {
        d.setBlocked(blocked).catchError((Object e) {
          AppLog.w('gateway', 'Gerät konnte nicht (ent)sperrt werden');
        }).ignore();
      }
    }
  }

  /// Ob ein Gerät des Mitglieds von der App gesperrt wurde (nur Geräte, nicht der Hauptschlüssel; #133).
  bool _anyDeviceBlocked(String uid) {
    final list = _client?.userDeviceKeys[uid];
    if (list == null) return false;
    return anyBlocked(list.deviceKeys.values.map((d) => (blocked: d.blocked, selfSigned: d.selfSigned)));
  }

  /// [mirror] `false` für Kontakte außerhalb der Familie und für Kennungen im Familienraum ohne Beitritt (#703): kein Eintrag im Spiegel der Kontodaten (`_pinBook.remember`,
  /// `_persistPins`), kein Konfliktvermerk; der erste Schlüssel gilt lokal ([_localPins]) und als Sitzungs-Pin (auch bei
  /// inaktiver lokaler Ablage), ein ausdrücklich akzeptierter Schlüssel hat Vorrang.
  IdentityStatus _identityOf(String uid, String me, {bool mirror = true}) =>
      _identityOfWith(uid, me, mirror: mirror, allowNewPin: true, accountPins: null, local: null);

  /// Wie [_identityOf], mit vorab gelesenen Pins ([accountPins], [local]; `null` liest sie hier) und [allowNewPin]: nur für
  /// Kontakte ohne Spiegel (`mirror` `false`, Gruppen-Fremde, K4-3) legt `false` bei `firstSeen` weder einen Sitzungs-Pin noch
  /// einen lokalen Vermerk an (Status `unknown`, Obergrenze der Pins); bestehende Pins werden immer ausgewertet.
  IdentityStatus _identityOfWith(String uid, String me, {required bool mirror, required bool allowNewPin, required Map<String, String>? accountPins, required Map<String, String>? local}) {
    final c = _client;
    if (c == null) return IdentityStatus.unknown;
    if (uid == me) return IdentityStatus.verified;
    final master = c.userDeviceKeys[uid]?.masterKey;
    final pub = master?.publicKey;
    if (master == null || pub == null) return IdentityStatus.unknown;
    final userId = c.userID;
    // Nur mit angemeldetem Client: Ein verspäteter Abgleich nach dem Abmelden legt nichts neu an (#142).
    if (c.isLogged() && userId != null) _localPins.bind(userId);
    final accountPinMap = accountPins ?? _pins();
    if (mirror) {
      _pinBook.synced(accountPinMap, isMember: _isJoinedFamilyId);
      // #711: Die Kontodaten zeigen einen auf diesem Gerät ersetzten eigenen Wert: Korrektur-Schreiben.
      if (_pinBook.hasStale) _persistPins().ignore();
    }
    final localMap = local ?? _localPins.pins;
    if (!mirror) _toStrangerBranch(uid);
    // #711 (G1): Ohne wirksame lokale Ablage tritt der Sitzungs-Pin an die Stelle des lokalen Vermerks und steht damit vor den
    // Kontodaten, in beiden Zweigen (Fremden-Zweig zuerst, sonst der des Familienzweigs). Mit Ablage bleibt alles wie bisher.
    final localActive = _localPins.active;
    final localPin = localActive ? localMap[uid] : _contactSessionPins[uid] ?? _memberSessionPins[uid];
    final r = resolvePin(
      // #703: eine Quelle für „in dieser Sitzung akzeptiert“, in beiden Zweigen mit dem höchsten Rang.
      accepted: _contactAcceptedPins[uid],
      local: localPin,
      account: accountPinMap[uid],
      // Sitzungs-Pin vor dem vorgemerkten ersten Pin des Familienzweigs; beide mit dem niedrigsten Rang.
      // #711: bei inaktiver Ablage steht der Sitzungs-Pin schon als `local` davor.
      pending: localActive ? _contactSessionPins[uid] ?? (mirror ? _pinBook.pending(uid) : null) : (mirror ? _pinBook.pending(uid) : null),
      pub: pub,
      anyBlocked: _anyDeviceBlocked(uid),
    );
    final pinned = r.pinned;
    final accountPin = accountPinMap[uid];
    if (mirror && localActive && localPin != null && accountPin != localPin && _pinConflictLogged.add(uid)) {
      // Einmal je Mitglied, ohne Schlüssel: Die Kontodaten weichen vom lokalen Vermerk ab oder fehlen.
      AppLog.w('gateway', 'Identitätsvermerk in den Kontodaten weicht vom lokalen Stand ab; lokal gilt');
    }
    final IdentityStatus status;
    var adopt = r.adopt;
    switch (r.decision) {
      case IdentityDecision.firstSeen:
        _identityChanged.remove(uid);
        if (mirror) {
          _pinBook.remember(uid, pub);
          _persistPins().ignore();
          status = master.verified ? IdentityStatus.verified : IdentityStatus.pinned;
        } else if (allowNewPin) {
          _contactSessionPins[uid] = pub;
          status = master.verified ? IdentityStatus.verified : IdentityStatus.pinned;
        } else {
          adopt = false; // Obergrenze erreicht: kein neuer Pin, auch nicht lokal
          status = IdentityStatus.unknown;
        }
      case IdentityDecision.changed:
        _identityChanged.add(uid);
        if (!mirror) _contacts.reachCache.remove(uid);
        // Neu sperren nur bei einem anderen Schlüssel; entsperrt wird ausschließlich beim Akzeptieren (E-37).
        if (pinned != null && pinned != pub) _setBlocked(uid, true);
        status = IdentityStatus.changed;
      case IdentityDecision.ok:
        _identityChanged.remove(uid);
        // #703: Der Pin eines beigetretenen Mitglieds fehlt im Spiegel (z. B. als Gruppen-Pin vor dem Beitritt entstanden):
        // einmal je Sitzung vormerken und schreiben. Nur mit frischen Kontodaten, nie über einen vorhandenen Eintrag.
        if (mirror && _accountDataFresh && !_pinsPersisting && accountPin == null && _pinBook.accepted(uid) == null && _pinBook.mirrorOnce(uid, pub)) {
          _persistPins().ignore();
        }
        status = master.verified ? IdentityStatus.verified : IdentityStatus.pinned;
    }
    if (adopt) {
      _localPins.adopt(uid, pub);
      // #711 (G1): ohne Ablage gilt der Sitzungs-Pin als Grundlinie bis zum Ende der Sitzung (nie über einen vorhandenen).
      if (!localActive) (mirror ? _memberSessionPins : _contactSessionPins).putIfAbsent(uid, () => pub);
    }
    _localPins.flushIfDirty().ignore();
    return status;
  }

  /// #703: [uid] wird im Fremden-Zweig geführt (nicht beigetreten). Ein noch nicht geschriebener erster Pin des Familienzweigs
  /// wird Sitzungs-Pin (bewusst auch über der Obergrenze der Gruppen-Pins: es ist ein bestehender Pin, kein neuer) und entfällt
  /// im Pin-Buch (kein neuer Kontodaten-Eintrag für ein Nicht-Mitglied). Ein akzeptierter, noch nicht bestätigter Wert bleibt.
  void _toStrangerBranch(String uid) {
    final p = _pinBook.pending(uid);
    if (p != null) _contactSessionPins.putIfAbsent(uid, () => p);
    _pinBook.forgetPending(uid);
  }

  /// #703: Zähler je Kennung, der bei **jedem** Akzeptieren (beide Zweige) steigt. Ein Akzeptieren, das auf den Server wartet,
  /// erkennt daran, dass inzwischen erneut akzeptiert wurde.
  int _nextAcceptTicket(String userId) => _acceptTickets[userId] = (_acceptTickets[userId] ?? 0) + 1;

  /// Lokale Pins der **derzeit beigetretenen** Mitglieder, auch vor dem Beitritt als Kontakt- oder Gruppen-Pin entstandene.
  /// Pins anderer Kennungen (Kontakte, angeklopft, eingeladen) liefert diese Methode nicht (K3b-2b, #703); Einträge ehemaliger
  /// Mitglieder bleiben über die Kontodaten erhalten (`merged` führt sie weiter).
  Map<String, String> _memberPins() {
    final f = _family;
    final local = _localPins.pins;
    if (f == null) return const <String, String>{};
    return <String, String>{
      for (final e in local.entries)
        if (f.member(e.key)?.status == MemberStatus.joined) e.key: e.value,
    };
  }

  Future<void> _persistPins() async {
    final c = _client;
    if (_pinsPersisting || c == null || !c.isLogged() || !_pinBook.hasPending) return;
    _pinsPersisting = true;
    final epoch = _contactEpoch;
    var counted = false;
    var correctionFailures = 0;
    try {
      final merged = _pinBook.merged(_pins(), local: _memberPins());
      _pinBook.sending(merged, persist: true);
      counted = true;
      await c.setAccountData(c.userID!, SdkMatrixGateway.pinsAccountData, <String, Object?>{...merged});
      // Nur in derselben Sitzung: Die Antwort eines alten Schreibens ändert nicht das Pin-Buch einer neuen Sitzung.
      if (!_disposed && _client == c && epoch == _contactEpoch) _pinBook.persisted(merged);
    } catch (e) {
      AppLog.w('gateway', 'Identitätsvermerke nicht gespeichert');
      // #711: Ein gescheiterter Korrektur-Versuch zählt getrennt und wird mit wachsender Wartezeit wiederholt (nicht sofort, und
      // ohne auf einen Sync zu warten). Jedes andere Ende eines Schreibens (Erfolg, gescheiterter Spiegel oder erster Pin, die
      // der Server trotzdem verarbeitet haben kann) stößt eine anstehende Korrektur sofort an.
      if (counted && !_disposed && _client == c && epoch == _contactEpoch) correctionFailures = _pinBook.failed();
    } finally {
      // #711: beantwortet (auch bei Fehler), nur für dieselbe Sitzung.
      final same = !_disposed && _client == c && epoch == _contactEpoch;
      if (counted && same) _pinBook.sent();
      _pinsPersisting = false;
      // #711: Jetzt erst ist kein eigenes Schreiben mehr unterwegs; eine anstehende Korrektur wartet nicht auf den nächsten Sync.
      if (same && _pinBook.hasStale) {
        if (correctionFailures > 0) {
          _schedulePinRetry(correctionFailures);
        } else {
          _scheduleRefresh();
        }
      } else if (!same && !_disposed && _pinBook.hasStale) {
        // #711: Antwort aus einer früheren Sitzung; sie hat ein Schreiben der neuen Sitzung abgewiesen (`_pinsPersisting`).
        _scheduleRefresh();
      }
    }
  }

  @override
  Future<void> acceptIdentityChange(String userId) async {
    // Ohne Familie (K3c-1) gibt es nur Kontakte; die Richtlinie ohne Raumbindung entscheidet. Der Familienzweig gilt nur für
    // beigetretene Mitglieder; angeklopft und eingeladen nehmen den Fremden-Zweig (#703).
    final f = _family;
    if (f == null || f.member(userId)?.status != MemberStatus.joined) {
      _acceptContactIdentityChange(userId);
      return;
    }
    _requireMember(f, userId);
    final c = _client;
    final pub = c?.userDeviceKeys[userId]?.masterKey?.publicKey;
    if (c == null || pub == null || !canAccept(identityChanged: _identityChanged.contains(userId), anyBlocked: _anyDeviceBlocked(userId))) {
      throw const GatewayException(GatewayError.notFound);
    }
    final accountPins = _pins();
    final epoch = _contactEpoch;
    final ticket = _nextAcceptTicket(userId);
    final body = <String, String>{..._pinBook.merged(accountPins, local: _memberPins()), userId: pub};
    _pinBook.sending(body);
    try {
      await c.setAccountData(c.userID!, SdkMatrixGateway.pinsAccountData, <String, Object?>{...body});
    } catch (e) {
      throw _map(e);
    } finally {
      // #711: beantwortet (auch bei Fehler), nur für dieselbe Sitzung; eine anstehende Korrektur wartet nicht auf den nächsten Sync.
      if (!_disposed && _client == c && epoch == _contactEpoch) {
        _pinBook.sent();
        if (_pinBook.hasStale) _scheduleRefresh();
      }
    }
    // #703: Nach dem Warten gilt nichts mehr als geprüft. Andere Sitzung (Abmelden, Kontowechsel): nichts anfassen.
    if (_disposed || _client != c || !c.isLogged() || epoch != _contactEpoch) throw const GatewayException(GatewayError.notFound);
    // Inzwischen wurde für die Kennung erneut akzeptiert, sie ist nicht mehr beigetreten oder ihr Schlüssel ist ein anderer:
    // keine Karte setzen, nicht entsperren (fail-closed). Das abgeschickte Schreiben hat [pub] in die Kontodaten gebracht;
    // das nächste Schreiben trägt wieder den zuletzt hier akzeptierten Schlüssel, wenn es einen gibt.
    if (_acceptTickets[userId] != ticket || !_isJoinedFamilyId(userId) || c.userDeviceKeys[userId]?.masterKey?.publicKey != pub) {
      final last = _contactAcceptedPins[userId];
      if (last != null && last != pub) _pinBook.accept(userId, last, base: accountPins[userId], own: pub);
      _scheduleRefresh();
      throw const GatewayException(GatewayError.notFound);
    }
    // Erst nach erfolgreichem Schreiben: Bis der Sync die Kontodaten bringt, gilt der akzeptierte Pin lokal.
    _pinBook.accept(userId, pub, base: accountPins[userId]);
    _localPins.accept(userId, pub);
    // #703: gemeinsame Quelle „in dieser Sitzung akzeptiert“ (beide Zweige lesen sie mit dem höchsten Rang); der Sitzungs-Pin
    // folgt wie beim Akzeptieren im Fremden-Zweig.
    _contactAcceptedPins[userId] = pub;
    _contactSessionPins[userId] = pub;
    _localPins.flushIfDirty().ignore();
    _identityChanged.remove(userId);
    _setBlocked(userId, false);
    _scheduleRefresh();
  }

  /// Ob [userId] ein Kontakt ist, dessen Änderung akzeptiert werden darf (Richtlinie ohne Raumbindung).
  bool _contactAcceptable(String userId) =>
      VerificationPolicy.contactAllowed(
        contactState: _contactPolicy.enabled && _contactMembersComplete() ? _contactPolicy.contacts[userId] : null,
        blocked: _contactPolicy.blocked.contains(userId),
        contactRoomId: _contactRoomOf(userId),
      ) ||
      _groupMemberAcceptable(userId);

  /// Akzeptieren für einen **Kontakt**: kein `setAccountData`, kein `await` (keine Race zwischen Prüfung und Wirkung);
  /// der Schlüssel wirkt sofort im Speicher ([_contactAcceptedPins], seit #703 höchster Vorrang in beiden Zweigen) und lokal
  /// ([_localPins], wenn aktiv). Ein späteres Schreiben des Pin-Buchs kann ihn in die Kontodaten tragen, siehe
  /// [_contactSessionPins].
  void _acceptContactIdentityChange(String userId) {
    final c = _client;
    final pub = c?.userDeviceKeys[userId]?.masterKey?.publicKey;
    if (c == null || pub == null || !_contactAcceptable(userId) || !canAccept(identityChanged: _identityChanged.contains(userId), anyBlocked: _anyDeviceBlocked(userId))) {
      throw const GatewayException(GatewayError.notFound);
    }
    _nextAcceptTicket(userId);
    _toStrangerBranch(userId);
    _pinBook.reaccept(userId, pub);
    _contactAcceptedPins[userId] = pub;
    _contactSessionPins[userId] = pub;
    _localPins.accept(userId, pub);
    _localPins.flushIfDirty().ignore();
    _identityChanged.remove(userId);
    _contacts.reachCache.remove(userId);
    _setBlocked(userId, false);
    _scheduleRefresh();
  }
}

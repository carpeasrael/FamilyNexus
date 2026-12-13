# Anforderung: #744 Gateway nach dispose: kein Abgleich, kein Timer, keine Meldung

## Kontext
Ziel: Ein abgebautes `SdkMatrixGateway` (nach `dispose()`) legt keinen neuen Abgleichs-Timer mehr an, beginnt keinen neuen
Abgleich und ruft `notifyListeners()` nicht mehr auf. Heute meldet es sich trotzdem. Im E2E-Lauf unter Last (#701) lief nach
`test/e2e/gateway_family_e2e_test.dart` („nach dispose wartet kein Neuversuch mehr“) ein Fehler nach:
`Bad state: A SdkMatrixGateway was used after being disposed.` (Assertion von `ChangeNotifier`, nur in Debug und Tests aktiv).
Nutzen: keine nachlaufenden Fehler in Tests und Debug-Läufen, keine Arbeit und keine Timer eines toten Gateways (STD-PERF-07).

Betroffene Komponenten: `lib/data/matrix/sdk_matrix_gateway.dart`, `lib/data/matrix/gateway/live_baseline.dart`.

Hinweis zur Zählung: Die Auftragsliste spricht von „fünf Sperren“, zählt aber sechs Stellen auf: fünf in
`sdk_matrix_gateway.dart` und eine in `live_baseline.dart`. Diese Anforderung meint alle sechs (siehe Umfang und DoD-04).

Ursache (geprüft am Stand `main` d5e48435, Zeilen stimmen mit der geprüften Lösung überein):
- `dispose()` (sdk_matrix_gateway.dart, `void dispose()`, :2011–2039) setzt `_disposed = true`, bricht `_debounce` ab, erhöht
  `_joinRequestGeneration` und beendet Abos und Zeitleisten. Einen laufenden Abgleich, das laufende Nachladen der Historie und
  einen ausstehenden ersten Abgleich hält es nicht an.
- Weg 1: `_scheduleRefresh()` (:1689–1694) prüft `_disposed` nicht und legt immer einen neuen `Timer(150 ms)` an. Das SDK ruft
  `Timeline.onUpdate` (bei der Familien-Zeitleiste `onUpdate: _scheduleRefresh`, :1858) direkt aus `Timeline._requestEvents`
  auf, also auch aus `_backfill` → `requestHistory` (calendar_data.dart:84–87). `cancelSubscriptions()` hält diesen Aufruf
  nicht auf. Nach dispose entsteht so ein neuer Timer → `_refresh()` → `_refreshOnce()` → `notifyListeners()` → Assertion;
  der `catch` in `_refresh()` (:1764–1770) ruft erneut `notifyListeners()` (:1769). Die zahlreichen Aufrufer von
  `_scheduleRefresh()` prüfen `_disposed` überwiegend nicht.
- Weg 2: Ein beim dispose laufender Abgleich wartet in einem `await` und meldet danach (`notifyListeners()` :1785, :1828,
  :1896); scheitert das, meldet der `catch` erneut (:1769).
- Weg 3: `_firstRefresh()` (:1144–1155) hängt `.timeout(firstRefreshTimeout).catchError(…).whenComplete(…)` an; `whenComplete`
  ruft nach dispose trotzdem `notifyListeners()` und `_scheduleRefresh()` (auch nach der 45-s-Zeitschranke, :1160).
- Weg 4: `_trackLive` (live_baseline.dart:30–54): Der Rückruf `seed…then(…)` prüft nur die Generation, nicht `_disposed`,
  und meldet über `notifyListeners()` (:52).
- Direkte Aufrufer von `_refresh()` mit `await` (z. B. `login()` in connection.dart:75, `restore()` sdk_matrix_gateway.dart:1211)
  können nach dispose einen neuen Durchlauf starten.

## Umfang
- In Scope:
  - Fünf Sperren in `sdk_matrix_gateway.dart` nach der geprüften Lösung (Fassung 3): Eingang `_scheduleRefresh()`, Eingang
    `_refresh()`, erste Anweisung im `catch` von `_refresh()`, Eingang des `whenComplete` in `_firstRefresh()`, Bedingung der
    `do … while`-Schleife in `_refresh()`.
  - Die Sperre im `catch` lautet wörtlich `if (_disposed) { done.complete(); return; }` (geprüfte Lösung in #744): Nach
    dispose wird `done` mit `complete()` erfüllt, nicht mit `completeError()`; es folgen weder `AppLog.e` noch
    `notifyListeners()`.
  - Sperre im Rückruf von `_trackLive` in `live_baseline.dart` samt Deklaration `bool get _disposed;` im Mixin (Muster wie
    `avatars.dart:11`, `contact_group_admin.dart:11`, `direct_chats.dart:20`).
  - Kommentare an den Sperren mit Verweis auf #744 und dem Grund.
  - Neue Testdatei `test/data/gateway_dispose_refresh_test.dart` (ohne Docker) mit den Tests T1, T1a, T2, T3, T4.
  - Neue Zeile #744 in `User E2E Test/Codetestplan_Offene_Issues.md` (Gruppe A) und Ergänzung der Zeile „Stand“.
- Out of Scope:
  - Abbruch laufender SDK-Anfragen oder eines laufenden Abgleichs (er läuft zu Ende, meldet aber nichts mehr).
  - Nutzeraktionen (öffentliche Methoden), die nach einem `await` `notifyListeners()` rufen, außer über `_refresh()`.
  - `KeyVerification.onUpdate` und andere Rückrufe außerhalb der oben genannten Wege.
  - Änderungen an `test/e2e/`, an den Tests aus #701 und #710, an `.quality/`, `.claude/`, `tool/`, Workflows, `pubspec.yaml`
    (keine neue Abhängigkeit, insbesondere kein `fake_async`).
  - `docs/ENTSCHEIDUNGEN.md` und der Testplan in `User E2E Test/` (ohne Codetestplan): Das Verhalten eines nicht abgebauten
    Gateways bleibt gleich.
  - Weitere Nebenwirkungen aus der Analyse (Rauschen im Protokoll durch `_backfill` nach dispose) sind nicht Teil dieses
    Auftrags.
  - Ein Nachweis per `AppLog.capture`/`AppLog.captured` in T2, dass nach dispose kein „Abgleich fehlgeschlagen“ protokolliert
    wird (Entscheidung Q-03).
  - Der Lauf von `tool/e2e.sh` unter Last: Er bleibt Abnahme von #744, wird aber außerhalb dieses QG-Runs vom Herausgeber
    ausgeführt (Entscheidung Q-04).

## Abnahmekriterien
Abnahmekriterien sind nur die Verhaltensanforderungen AC-001 bis AC-005 sowie AC-007 und AC-008. Die Lücke in der
Nummerierung ist gewollt: Die früheren Nachweis- und Prozesspunkte stehen unter „Nachweise (Definition of Done)“.
Die Testnamen in `test/data/gateway_dispose_refresh_test.dart` beginnen mit „#744“ und enthalten die AC-ID (STD-TEST-01);
das gilt für AC-001 bis AC-005. AC-007 und AC-008 haben nach Entscheidung Q-01 keinen eigenen Test.
„Kein unbehandelter Fehler“ heißt: Die Testzone meldet bis zum Ende der Wartezeit keinen Fehler (insbesondere nicht
`A SdkMatrixGateway was used after being disposed`), der Test ist grün. Alle Tests laufen mit eingeschalteten Assertions
(Standard von `flutter test`). Die Testdatei begründet die echte Wartezeit von 400 ms in einem Kommentar (Entscheidung Q-02).

- **AC-001** – Nach dispose entsteht kein Abgleichs-Timer (Sperre in `_scheduleRefresh`, T1a)
  - Gegeben ein `SdkMatrixGateway` mit `MemoryKeyStore` (test/support/memory_stores.dart), ohne Anmeldung, mit gesetztem
    `debugBeforeRefresh`, auf dem `dispose()` aufgerufen wurde
  - Wenn `refreshReadStates()` innerhalb von `runZoned` mit einer `ZoneSpecification(createTimer: …)` aufgerufen wird, die
    jeden angelegten Timer zählt, und der Test danach 400 ms wartet
  - Dann ist die Zahl der angelegten Timer 0, `debugBeforeRefresh` wurde 0-mal aufgerufen und es gibt keinen unbehandelten
    Fehler. Nur `dart:async`, kein `fake_async`. Ohne die Sperre in `_scheduleRefresh` ist der Test rot.

- **AC-002** – Nach dispose läuft kein angestoßener Abgleich (T1)
  - Gegeben ein Gateway wie in AC-001, auf dem `dispose()` aufgerufen wurde
  - Wenn `refreshReadStates()` aufgerufen wird und der Test 400 ms wartet
  - Dann wurde `debugBeforeRefresh` 0-mal aufgerufen und es gibt keinen unbehandelten Fehler. Ohne Fix rot.

- **AC-003** – Ein vor dispose geplanter Abgleich läuft nicht mehr (T3, Absicherung des bestehenden Abbruchs von `_debounce`)
  - Gegeben ein Gateway wie in AC-001
  - Wenn `refreshReadStates()` aufgerufen wird, unmittelbar danach (ohne `await` dazwischen) `dispose()`, und der Test 400 ms
    wartet
  - Dann wurde `debugBeforeRefresh` 0-mal aufgerufen und es gibt keinen unbehandelten Fehler. Der Test ist schon ohne Fix grün
    (Charakterisierung, nicht Rot-Beleg); das steht im Kommentar des Tests.

- **AC-004** – Ein beim dispose laufender Abgleich endet ohne Meldung und ohne unbehandelten Fehler (Sperre im `catch`, T2)
  - Gegeben ein Gateway wie in AC-001, dessen `debugBeforeRefresh` beim ersten Aufruf auf einen Completer wartet
  - Wenn ein Abgleich angestoßen wird (`refreshReadStates()`), der Test wartet, bis `debugBeforeRefresh` erreicht ist, dann
    `dispose()` aufruft, den Completer erfüllt und 400 ms wartet
  - Dann gibt es keinen unbehandelten Fehler und `debugBeforeRefresh` wurde genau 1-mal aufgerufen. Ohne Fix rot.
  - Die Sperre ist die erste Anweisung im `catch` von `_refresh()` und lautet wörtlich
    `if (_disposed) { done.complete(); return; }`: `done` wird mit `complete()` erfüllt, nicht mit `completeError()`
    (geprüfte Lösung in #744).

- **AC-005** – dispose während des ersten Abgleichs: danach keine Meldung und kein weiterer Durchlauf (Sperren im
  `whenComplete` von `_firstRefresh` und am Eingang von `_refresh`, T4)
  - Gegeben ein Gateway mit Mock-Server nach dem Muster von `test/data/local_display_name_test.dart` (Anmeldung mit Passwort,
    erster Sync mit leerer Antwort, jeder weitere Sync wartet, bis der Test ihn freigibt); `restore()` ist abgeschlossen,
    erst danach wird `debugBeforeRefresh` gesetzt (beim ersten Aufruf wartet er auf einen Completer)
  - Wenn `login(…)` ohne `await` gestartet wird (sein Ergebnis oder Fehler wird abgefangen), der Test wartet, bis
    `debugBeforeRefresh` erreicht ist, dann `dispose()` aufruft, den Completer erfüllt und 400 ms wartet
  - Dann gibt es keinen unbehandelten Fehler und `debugBeforeRefresh` wurde genau 1-mal aufgerufen. Ohne Fix rot.
  - Der Test ist ein `test()`, kein `testWidgets()` (der 45-s-Timer aus `.timeout(firstRefreshTimeout)` bleibt offen; ein
    `testWidgets` meldete ihn als offenen Timer). Ein Kommentar im Test sagt das.
  - Teardown: zuerst den wartenden Sync freigeben, danach das temporäre Verzeichnis löschen; der Teardown wirft nicht.
    Der Teardown ruft kein `close()` nach `dispose()` auf. Begründung aus dem Code: `dispose()` baut den SDK-Client bereits
    ab (sdk_matrix_gateway.dart:2036 `_client?.dispose().ignore()`) und schließt den HTTP-Client (:2037), setzt `_client`
    aber nicht auf `null`; `close()` würde denselben Client ein zweites Mal abbauen (:1277–1284). Ob das SDK einen doppelten
    Abbau verträgt, ist nicht belegt und für den Test nicht nötig. Das Vorbild `local_display_name_test.dart` (:104–107)
    ruft `close()` nur, weil es `dispose()` nicht aufruft.
  - Der Test (Kommentar) oder der Entwurf begründet, warum der Aufruf `await _refresh()` aus `login()`
    (connection.dart:75) erst nach dem Ende des ersten Durchlaufs kommt und daher ohne Eingangssperre einen zweiten Durchlauf
    startet, statt sich nur über `_refreshAgain` an den laufenden anzuhängen. Belegt ist das durch die Probe P3 der
    geprüften Lösung: ohne Eingangssperre deterministisch `Expected: <1> Actual: <2>`, in 6 bis 12 Läufen.

- **AC-007** – Schleifenbedingung in `_refresh` (ohne eigenen Test)
  - Gegeben ein laufender Abgleich, während dessen `_refreshAgain` gesetzt und danach `dispose()` aufgerufen wurde
  - Wenn der aktuelle Durchlauf endet
  - Dann beginnt kein weiterer Durchlauf: Die Bedingung lautet `while (_refreshAgain && !_disposed)`.
  - Nachweis: Code-Review des Diffs; der PR nennt ausdrücklich, dass kein Test diese Bedingung abdeckt. Ausnahme von
    STD-TEST-01 nach Entscheidung Q-01; der Kommentar am Ende der Testdatei hält sie fest.

- **AC-008** – Grundlinie für Meldungen meldet nach dispose nicht (`live_baseline.dart`, ohne eigenen Test)
  - Gegeben `_trackLive` hat einen Rückruf auf `seed` angehängt, und vor dessen Erfüllung wird `dispose()` aufgerufen
  - Wenn `seed` erfüllt wird
  - Dann kehrt der Rückruf ohne Zustandsänderung und ohne `notifyListeners()` zurück: erste Anweisung
    `if (_disposed || generation != _liveGeneration) return;`; das Mixin deklariert `bool get _disposed;`.
  - Nachweis: Code-Review des Diffs; der PR nennt ausdrücklich, dass kein Test dies abdeckt. Ausnahme von STD-TEST-01 nach
    Entscheidung Q-01; der Kommentar am Ende der Testdatei hält sie fest.

## Nachweise (Definition of Done)
Diese Punkte sind Nachweis- und Prozessschritte, kein Verhalten. Sie sind keine Abnahmekriterien und fallen nicht unter
STD-TEST-01. Belegt werden sie durch Befehl und Ausgabe im PR bzw. durch Review des Diffs, nicht durch einen Test im Sinne
von STD-TEST-01. Inhaltlich sind sie unverändert gegenüber der vorigen Fassung. Die frühere Nummer steht als „AC-Nr.“ in
Klammern; die Schreibweise mit Bindestrich und drei Ziffern würde `qg.mjs` (`parseACs`, :140) wieder als Abnahmekriterium
zählen.

- **DoD-01** (vormals AC-Nr. 006) – Gegenproben je Sperre
  - Gegeben die umgesetzten Sperren
  - Wenn jeweils genau eine Sperre lokal entfernt und `flutter test test/data/gateway_dispose_refresh_test.dart` ausgeführt
    wird
  - Dann gilt: ohne Sperre in `_scheduleRefresh` ist T1a (AC-001) rot; ohne Eingangssperre in `_refresh` ist T4 (AC-005) rot
    (`debugBeforeRefresh` 2-mal statt 1-mal); ohne Sperre im `catch` sind T2 (AC-004) und T4 (AC-005) rot; ohne Sperre im
    `whenComplete` ist T4 (AC-005) rot. Mit allen Sperren sind alle fünf Tests grün. Ohne jeden Fix sind T1, T1a, T2, T4 rot
    und T3 grün. Befehl und Ausgabe jeder Gegenprobe stehen im PR.
  - Die Gegenprobe zur Eingangssperre hängt von der Reihenfolge ab, in der `login()` (connection.dart:75) `await _refresh()`
    erreicht; sie zählt nur mit der in AC-005 geforderten Begründung, dass dieser Aufruf erst nach dem Ende des ersten
    Durchlaufs kommt (Probe P3 der Lösung: `Expected: <1> Actual: <2>` in 6 bis 12 Läufen).

- **DoD-02** (vormals AC-Nr. 009) – Verhalten eines nicht abgebauten Gateways unverändert
  - Gegeben der Stand mit Fix
  - Wenn `flutter test` (ganze Suite) läuft
  - Dann sind 0 Tests fehlgeschlagen, kein bestehender Test wurde geändert, übersprungen oder abgeschwächt; die Gesamtzahl
    der Tests ist um die fünf neuen Tests höher als auf `main` d5e48435.

- **DoD-03** (vormals AC-Nr. 010) – Pflichtläufe
  - Gegeben der Stand mit Fix
  - Wenn `flutter analyze`, `flutter test` und `tool/e2e.sh` (ohne zusätzliche Last) ausgeführt werden
  - Dann meldet `flutter analyze` keine Befunde, `flutter test` 0 fehlgeschlagen, `tool/e2e.sh` alles grün. Ein Einzelfall
    mit Zeitüberschreitung wird einzeln wiederholt und beides vermerkt (Codetestplan P-4). Scheitert auch die einzelne
    Wiederholung, ist dieser Punkt nicht erfüllt, und der PR verwendet `Refs #744` statt `Closes #744`.
  - Der Lauf von `tool/e2e.sh` unter Last (wie in #701) bleibt Abnahme von #744, wird aber nach Entscheidung Q-04 außerhalb
    dieses QG-Runs vom Herausgeber nach dem Commit ausgeführt. Für #744 gilt er als bestanden, wenn die Zeile
    „A SdkMatrixGateway was used after being disposed“ in seiner Ausgabe fehlt; ein Scheitern an der bekannten 30-s-Grenze
    vor #710 blockiert #744 nicht. PR-Text und Codetestplan nennen ihn als offenen Schritt beim Herausgeber.

- **DoD-04** (vormals AC-Nr. 011) – Kommentare und Wächter
  - Gegeben der Diff
  - Dann trägt jede der sechs Sperren einen Kommentar mit Verweis auf #744 und dem Grund (bei `_scheduleRefresh`: das SDK
    ruft `onUpdate` direkt, `cancelSubscriptions` hält das nicht auf; beim `whenComplete`: `_firstRefreshRunning` bleibt
    nach dispose `true`, harmlos); bestehende Sperren bei Aufrufern (z. B. :1837, :1844, :1850) bleiben unverändert;
    `test/tool/removed_paths_test.dart` bleibt grün (die neue Testdatei nennt keinen der dort geprüften Ordner).
  - Die Testdatei enthält an ihrem Ende einen Kommentar zur Ausnahme von STD-TEST-01, der nur AC-007 und AC-008 nennt (ohne
    eigenen Test, Nachweis per Code-Review und im PR), mit Verweis auf die Vorgabe in `docs/qg-auftraege-release-1.3.md`
    (Auftrag 0, #744, 12.12.2026), und einen Kommentar, der die echte Wartezeit von 400 ms begründet (Entscheidungen Q-01
    und Q-02).

- **DoD-05** (vormals AC-Nr. 012) – Codetestplan
  - Gegeben `User E2E Test/Codetestplan_Offene_Issues.md`
  - Dann enthält Gruppe A eine neue Zeile „#744“ mit: Code-Test `test/data/gateway_dispose_refresh_test.dart` (T1, T1a, T2, T4
    rot ohne und grün mit Fix, T3 Charakterisierung), Pflichtteil `flutter analyze`, `flutter test`, `tool/e2e.sh`; als
    „ohne Test“ die Schleifenbedingung und `live_baseline.dart`; der Lauf unter Last als offener Schritt beim Herausgeber
    (Q-04); Plattform-Pflichtschritt „keiner“. Die Zeile „Stand“ nennt den Eintrag #744 mit Datum 2026-12-12. Keine andere
    Zeile ändert sich.

- **DoD-06** (vormals AC-Nr. 013) – Begrenzter Diff
  - Gegeben der Diff gegen `main`
  - Dann ändert er nur `lib/data/matrix/sdk_matrix_gateway.dart`, `lib/data/matrix/gateway/live_baseline.dart`,
    `test/data/gateway_dispose_refresh_test.dart` (neu) und `User E2E Test/Codetestplan_Offene_Issues.md`.

## Nicht-funktionale Anforderungen
- **Performance:** Keine datenintensive Änderung. Die Sperren sind je ein Lesezugriff auf ein `bool` (O(1)) im Hot Path
  `_scheduleRefresh` (viele Aufrufe je Sync); keine messbare Zusatzlast. Wirkung: nach dispose 0 neue Timer und 0 neue
  Durchläufe (STD-PERF-07). Kein Lasttest nötig (kein Budget). Testlaufzeit der neuen Datei: Wartezeiten je Test 400 ms,
  ganze Datei unter 10 s auf dem Mac.
- **Sicherheit:** Keine neue Vertrauensgrenze, keine neuen Eingaben, keine Datenklassen betroffen. Bedrohungsmodell (STRIDE,
  Grenze Homeserver → SDK → Gateway): S/T/R/I/E unverändert; D (Denial of Service) leicht verbessert, weil ein abgebautes
  Gateway keine weiteren Abgleiche und Anfragen auslöst. Fail-closed (STD-SEC-10): Nach dispose wird nichts mehr gemeldet.
  Der stille `catch` nach dispose schreibt kein `AppLog.e`; damit wird auch nichts protokolliert, was personenbezogen sein
  könnte. Keine Geheimnisse in Tests (Mock-Passwort wie im Vorbild, STD-SEC-04).
- **Dokumentation:** Kommentare an den Sperren (Warum, #744, STD-DOC-05); Kommentar in T3 (schon ohne Fix grün) und T4
  (warum `test()`); Kommentar in der Testdatei zur echten Wartezeit von 400 ms (Q-02); Kommentar am Ende der Testdatei zur
  Ausnahme von STD-TEST-01, der nur AC-007 und AC-008 nennt, mit Verweis auf die Vorgabe der Auftragsliste (Q-01, DoD-04);
  Codetestplan-Zeile #744 (DoD-05). Kein Eintrag in
  `docs/ENTSCHEIDUNGEN.md`, kein README, kein CHANGELOG (das
  Projekt führt keinen; Commit nach Conventional Commits, z. B. `fix(gateway): #744 …`). PR nennt die Gegenproben (DoD-01), die
  Punkte ohne Test (AC-007, AC-008) samt der Ausnahme von STD-TEST-01 und die Risiken (laufender Abgleich wird nicht
  abgebrochen; stiller `catch` nach dispose
  verschluckt echte Fehler des letzten Durchlaufs; `_refresh()` nach dispose liefert ein erfülltes Future; Protokollrauschen
  durch `_backfill`). Der PR nennt den Lauf unter Last als offenen Schritt beim Herausgeber (Q-04). Abschlussregel nach
  `docs/qg-auftraege-release-1.3.md`, Zeile 72: `Closes #744` mit belegtem Code-Test und `tool/e2e.sh`, sonst `Refs #744`
  (siehe DoD-03). Der PR nennt, dass er `sdk_matrix_gateway.dart` wie #710 berührt.

## Teststrategie
- Unit/Integration ohne Docker (`test/data/gateway_dispose_refresh_test.dart`):
  - AC-001: T1a (Timer-Zählung per `ZoneSpecification.createTimer`), Negativfall „nach dispose“.
  - AC-002: T1 (kein Durchlauf nach dispose).
  - AC-003: T3 (Grenzfall: Planung und dispose ohne Pause dazwischen; Charakterisierung).
  - AC-004: T2 (Fehlerfall: dispose während eines laufenden Durchlaufs, Meldung nach `await`).
  - AC-005: T4 (Grenzfall: dispose während des ersten Abgleichs nach Anmeldung, Mock-HTTP wie `local_display_name_test.dart`,
    als `test()`).
- AC-007, AC-008: Code-Review, ohne Test (Ausnahme von STD-TEST-01, Entscheidung Q-01).
- Nachweise (kein Test im Sinne von STD-TEST-01, Beleg durch Befehl und Ausgabe im PR bzw. Review des Diffs):
  - DoD-01: Mutationsproben je Sperre, Ergebnisse im PR.
  - DoD-02, DoD-03: `flutter test` ganze Suite, `flutter analyze`, `tool/e2e.sh` (Matrix-Ablauf betroffen, Synapse lokal).
  - DoD-04 bis DoD-06: Review des Diffs; `test/tool/removed_paths_test.dart` läuft in der Suite.
- Determinismus (STD-TEST-04): Die festen Wartezeiten von 400 ms (über dem Entprellen von 150 ms) sind echte Zeit; das wird
  für diese Datei hingenommen und in ihr begründet (Entscheidung Q-02).

## Erwartete Änderungsbereiche
- `lib/data/matrix/sdk_matrix_gateway.dart`: `_scheduleRefresh()` (:1689), `_refresh()` (:1749–1778), `_firstRefresh()`
  (:1144–1155); etwa 15–25 Zeilen inkl. Kommentare.
- `lib/data/matrix/gateway/live_baseline.dart`: Mixin-Deklaration und Rückruf in `_trackLive` (:6–19, :48–49); etwa 3–5 Zeilen.
- `test/data/gateway_dispose_refresh_test.dart` (neu): fünf Tests, Mock-Server für T4; etwa 150–250 Zeilen.
- `User E2E Test/Codetestplan_Offene_Issues.md`: Zeile 3 (Stand) und eine neue Zeile in Gruppe A (nach #709, :75).

## Annahmen
- A-01 `flutter test` läuft mit eingeschalteten Assertions; die Assertion von `ChangeNotifier` nach dispose
  (`debugAssertNotDisposed`) löst daher in den Tests aus und macht die Fälle ohne Fix rot.
- A-02 Unbehandelte asynchrone Fehler in der Zone eines `test()` lassen den Test fehlschlagen (Verhalten von
  `package:test`/`flutter_test`).
- A-03 `refreshReadStates()` ruft direkt `_scheduleRefresh()` (sdk_matrix_gateway.dart:1028) und ist daher ein geeigneter
  öffentlicher Auslöser ohne Anmeldung.
- A-04 Ohne Anmeldung führt `_refreshOnce()` den Zweig `client == null || !client.isLogged()` aus und ruft dort
  `notifyListeners()` (:1783–1786); damit wird Weg 2 auch ohne Server ausgelöst.
- A-05 Zeilenangaben gelten für `main` d5e48435; maßgeblich ist der Inhalt. Kommt #710 vorher auf `main`, wird rebased.

## Entscheidungen
Quelle von Q-01 bis Q-03: Vorgabe des Herausgebers in `docs/qg-auftraege-release-1.3.md`, Zeile 72 (Auftrag 0, #744),
vom 12.12.2026. Quelle von Q-04: Sitzungsauftrag des Herausgebers vom 12.12.2026 für diesen QG-Run. Endgültig bestätigt der
Herausgeber alle mit `qg req lock`.
- **Q-01** — beantwortet: Ja. AC-007 (Schleifenbedingung) und AC-008 (`live_baseline.dart`) bleiben ohne eigenen Test
  (Auftragsliste: „Schleifenbedingung und `live_baseline` als ‚ohne Test‘ nennen“). Die Ausnahme von STD-TEST-01 steht als
  Kommentar am Ende der Testdatei, mit Verweis auf diese Vorgabe. Nachweis per Code-Review; der PR nennt die Ausnahme.
  Die Ausnahme gilt nur für AC-007 und AC-008. Eingearbeitet in AC-007, AC-008, DoD-04, Dokumentation und Teststrategie.
- **Q-02** — beantwortet: Ja, die echte Wartezeit wird hingenommen (Auftragsliste: „T1a zählt Timer über eine Zone aus
  `dart:async`, **kein `fake_async`**“ und „T4 als `test()`, nicht als `testWidgets`“). Die Testdatei begründet die echte
  Wartezeit von 400 ms in einem Kommentar. Eingearbeitet in den Vorspann der Abnahmekriterien, DoD-04, Dokumentation und
  Teststrategie.
- **Q-03** — beantwortet: Nein. Ein Nachweis per `AppLog.capture`/`AppLog.captured` in T2 gehört nicht zur geprüften Lösung
  und ist nicht Teil dieses Auftrags. Eingearbeitet unter Out of Scope.
- **Q-04** — beantwortet: Der Lauf von `tool/e2e.sh` unter Last (Auftragsliste Zeile 72: „`tool/e2e.sh` Pflicht, dazu ein
  Lauf unter Last wie in #701“) liegt außerhalb dieses QG-Runs. Quelle ist der Sitzungsauftrag des Herausgebers vom
  12.12.2026, wörtlich: „Pflicht: `flutter analyze`, `flutter test` (ganze Suite, 0 fehlgeschlagen; Zahl vorher und
  nachher), `tool/e2e.sh` ohne Last (Docker läuft). Den Lauf unter Last macht der Herausgeber nach dem Commit; er ist nicht
  Teil dieser Sitzung.“ Damit bleibt der Lauf unter Last Abnahme von #744, wird aber außerhalb des QG-Runs vom Herausgeber
  ausgeführt. Für #744 gilt die Abnahmeregel aus Zeile 72: Fehlt die Zeile „A SdkMatrixGateway was used after being
  disposed“ in der Ausgabe, ist das bestanden; ein Scheitern an der bekannten 30-s-Grenze vor #710 blockiert #744 nicht.
  PR-Text und Codetestplan nennen ihn als offenen Schritt beim Herausgeber. Eingearbeitet unter Out of Scope, in DoD-03,
  DoD-05 und Dokumentation.

## Offene Fragen
- Keine.

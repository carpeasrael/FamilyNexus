# Anforderung: #701 Stufe 1 – E2e.until nennt werfende Wartebedingungen, null-sichere Bedingungen in gateway_invite, Regressionstests

## Kontext
Ziel: Eine Wartebedingung im E2E-Test, die selbst einen Fehler wirft, bricht den Test sofort ab und nennt ihren Namen
(`what`). Die Wartebedingungen in `test/e2e/gateway_invite_e2e_test.dart`, die auf einen noch nicht synchronisierten Zustand
warten, werfen nicht mehr, sondern warten weiter. Beides ist durch Tests belegt, einer davon läuft ohne Docker in `flutter test`
und in der CI.

Quelle: Lösung zu #701, Fassung 2 (10.12.2026), samt den Hinweisen der Prüfer zu Fassung 1 und dem Nachtrag vom 11.12.2026;
Auftragszeile „1 | #701 Stufe 1“ in `docs/qg-auftraege-release-1.3.md` (Branch `fix/701-e2e-wartebedingungen`, Abschluss `Refs #701`).
Das Issue selbst konnte in dieser Sitzung nicht gelesen werden (kein `gh`); Grundlage sind die Zusammenfassung im Auftrag und die
Auftragszeile. Alle Zeilenangaben sind am Stand `main` @ 821ccdc7 (inkl. #709 und #744) geprüft.

Ursache (Beleg am Stand `main` @ 821ccdc7):
- `test/e2e/gateway_invite_e2e_test.dart` wartet in sieben `E2e.until`-Bedingungen mit `x.family!.member(y.userId!)!.request == …`
  (Zeilen 48, 59, 60, 89, 130, 175, 188; stimmen mit der Lösung überein, #709 und #744 haben `test/e2e/` nicht berührt). Hat der
  Sync von `x` den Anfragenden `y` noch nicht gesehen, ist `member(…)` `null`, das zweite `!` wirft „Null check operator used on a
  null value“. Im ersten Test (Zeilen 32–61) sieht B die Anfrage von D vor A (Zeile 58/59 vor Zeile 60); Zeile 60 wirft dann, statt
  zu warten. Das ist das Flackern in #701.
- `E2e.until` und `E2e.untilAsync` (`test/e2e/e2e_support.dart`, Dartdoc Zeile 130 und 139, Methoden Zeilen 131–137 und 140–146)
  rufen die Bedingung ungeschützt auf. Wirft sie, läuft der Fehler ohne Hinweis auf die Wartestelle durch (nur „Null check
  operator …“ und der Stack des Tests). Welche der 516 Wartestellen in 16 Dateien (15 E2E-Dateien und `pen-Test/tests/pt_invite_race_e2e_test.dart`)
  gemeint war, steht nirgends. Die 30 s Frist ist als Literal in beiden Signaturen doppelt vorhanden.
- Wirkung auf bestehende Aufrufer: Eine werfende Bedingung brach schon bisher sofort ab und nichts fängt den Fehler (Suche nach
  `expect(E2e.until`, `expectLater(E2e.until` und `on TypeError`/`on StateError` in `test/`: kein Treffer). Neu ist nur der Typ und
  der Text des Fehlers. Ein Test, der vorher bestand, kann dadurch nicht rot werden. Das gilt auch für Bedingungen, die absichtlich
  weiterwerfen (`gateway_contacts_e2e_test.dart`, `rethrow` in der Bedingung „Senden nach dem Entfernen“): Der Test scheitert dort
  wie bisher, nur mit `StateError`.

Betroffene Komponenten: `test/e2e/e2e_support.dart`, `test/e2e/gateway_invite_e2e_test.dart`, neue Datei
`test/e2e/e2e_support_test.dart`, `User E2E Test/Codetestplan_Offene_Issues.md`, `docs/ENTSCHEIDUNGEN.md`. Kein App-Code.

## Umfang
- In Scope (Stufe 1 = T1, T2, T3, T6 Tests 1 bis 4, T7 nur die Zeile #701, T8 ohne den Satz zur 3-Minuten-Grenze):
  - **T1** `test/e2e/e2e_support.dart` (nach Inhalt verankert: `E2e.until` und `E2e.untilAsync`): Bedingung über private Helfer
    `_checked`/`_checkedAsync` aufrufen; wirft sie, sofort `StateError('Wartebedingung wirft (<what>): <Fehler>')` (ohne `what`:
    `'Wartebedingung wirft: <Fehler>'`) mit dem ursprünglichen Stack (`Error.throwWithStackTrace`). Kein Weiterwarten, kein
    Verschlucken. Neue Konstante `static const Duration waitTimeout = Duration(seconds: 30)` als Default von `timeout` in beiden
    Methoden (Wert unverändert). Zeitüberschreitung weiter `StateError('Zeitüberschreitung: <what>')`.
  - **T2** `test/e2e/gateway_invite_e2e_test.dart`: die sieben Wartebedingungen der Form `x.family!.member(y.userId!)!.request == …`
    werden `x.family?.member(y.userId!)?.request == …`. Die `expect`-Zeilen mit `!` bleiben unverändert.
  - **T3** `test/e2e/gateway_invite_e2e_test.dart`: neuer E2E-Test „#701: A sieht die zweite Anfrage später als B; die
    Wartebedingung auf A übersteht das“, eingefügt nach dem Test „Link eines Moderators: ein zweiter Moderator prüft und bestätigt
    die Anfrage“ (Fassung: nach Zeile 61, vor „E-78: Anfrage mit gültigem Link wartet …“).
  - **T6** neue Datei `test/e2e/e2e_support_test.dart` mit genau vier Tests (Tests 1 bis 4 der Lösung), ohne Docker und ohne `FN_E2E`.
  - **T7** Zeile für #701 in Gruppe A von `User E2E Test/Codetestplan_Offene_Issues.md` (Schritte der Stufe 1) und die Ergänzung der
    Zeile „Stand“ (wie bei #709 und #744).
  - **T8** Nachtrag zu E-36 in `docs/ENTSCHEIDUNGEN.md`.
- Out of Scope:
  - **T5** (`@Timeout(Duration(minutes: 3))` in 15 Dateien), **T6 Test 5**, der Rest von T7 und T8 (Stufe 2, Branch
    `fix/701-e2e-testgrenze` nach dem Merge von #710), Änderung der Zeile P-4 im Codetestplan, T4/M3, der Satz zur Testgrenze von
    3 Minuten. Ebenso ausgeschlossen: ein eigenes `timeout:` und eine `@Timeout`-Annotation am neuen Test aus T3 sowie jede
    Änderung der 30-s-Testgrenze in diesem Run (Entscheidung Q-01).
  - App-Code (`lib/`, #710), `tool/` (auch `tool/e2e.sh`), Workflows, `pubspec.*`, `dart_test.yaml`, `.quality/`, `.claude/`.
  - Null-sichere Umschreibung der bekannten werfenden Bedingungen in anderen Dateien (`gateway_registration_e2e_test.dart`,
    `gateway_contacts_e2e_test.dart`, `gateway_cashbook_e2e_test.dart`, `read_receipts_e2e_test.dart`, dort #682). Sie werden in
    E-36 nur genannt.
  - Wiederholen oder Verschlucken geworfener Bedingungen, Änderung des Abfrageintervalls (150 ms), Änderung des Frist-Werts (30 s),
    neue Abhängigkeiten (insbesondere kein `fake_async`).
  - Schließen des Issues: Der PR trägt `Refs #701`, nicht `Closes`.
- Der Umfang bleibt im Verhältnis zum Ticket. Weitere Nebenwirkungen und Randfälle stehen unter „Offene Fragen und Entscheidungen“
  oder hier.

## Abnahmekriterien
Testnamen der neuen Tests beginnen mit „#701“ und enthalten die AC-ID (STD-TEST-01); bei T3 bleibt der in der Lösung genannte
Name wörtlich erhalten, die AC-ID kommt als Zusatz hinzu. Alle Tests laufen mit eingeschalteten Assertions (Standard von
`flutter test`). Die Tests 1 bis 4 in `e2e_support_test.dart` verwenden `E2e.waitTimeout` nicht, damit sie auch gegen den Stand
vor T1 übersetzen (siehe AC-009).

- **AC-001** – `E2e.until` meldet eine werfende Bedingung sofort mit Namen (Test 1)
  - Gegeben eine Bedingung, die beim ersten Aufruf mit einem Null-check-Fehler wirft (z. B. `null`-Ergebnis einer Funktion mit
    `!`), und `what: 'W1'`
  - Wenn `E2e.until(cond, what: 'W1')` aufgerufen wird
  - Dann endet der Aufruf mit einem `StateError`, dessen `message` mit `Wartebedingung wirft (W1): ` beginnt und danach den Text
    des ursprünglichen Fehlers enthält (darin `Null check operator`); der Aufruf dauert weniger als 2 s (kein Weiterwarten bis
    zur Frist, kein Verschlucken); der Stack des `StateError` ist der ursprüngliche Stack der Bedingung (enthält
    `e2e_support_test.dart`). Ohne `what` beginnt die Meldung mit `Wartebedingung wirft: ` (ohne Klammer, ohne doppeltes Leerzeichen).

- **AC-002** – `E2e.untilAsync` meldet eine werfende Bedingung sofort mit Namen (Test 2)
  - Gegeben eine `async`-Bedingung, die mit einem Null-check-Fehler endet, und `what: 'W2'`
  - Wenn `E2e.untilAsync(cond, what: 'W2')` aufgerufen wird
  - Dann gilt dasselbe wie in AC-001: `StateError` mit `Wartebedingung wirft (W2): …Null check operator…`, Abbruch in weniger als 2 s,
    ursprünglicher Stack; ohne `what` die Meldung `Wartebedingung wirft: …`.

- **AC-003** – Zeitüberschreitung bleibt unverändert (Test 3)
  - Gegeben eine Bedingung, die nie wahr wird, `timeout: Duration(milliseconds: 300)` und `what: 'W3'`
  - Wenn `E2e.until` und `E2e.untilAsync` je einmal so aufgerufen werden
  - Dann endet jeder Aufruf mit `StateError` und der Meldung `Zeitüberschreitung: W3` (ohne `what`: `Zeitüberschreitung`), nicht
    mit `Wartebedingung wirft`; die Wartezeit liegt zwischen 250 ms und 5 s (Untergrenze: es wurde gewartet; Obergrenze: Frist wird
    eingehalten, großzügig wegen CI-Last).

- **AC-004** – Wird die Bedingung wahr, kehrt der Aufruf ohne Fehler zurück (Test 4)
  - Gegeben eine Bedingung, die ab dem dritten Aufruf `true` liefert
  - Wenn `E2e.until` und `E2e.untilAsync` je einmal aufgerufen werden
  - Dann kehren beide ohne Fehler zurück, die Bedingung wurde mindestens dreimal aufgerufen, die Wartezeit liegt unter 5 s.

- **AC-005** – `E2e.waitTimeout`, Signaturen, Dokumentation
  - Gegeben `test/e2e/e2e_support.dart` nach der Änderung
  - Wenn der Code geprüft wird
  - Dann gibt es `static const Duration waitTimeout = Duration(seconds: 30)`; `until` und `untilAsync` verwenden sie als Default
    von `timeout` (kein Literal `Duration(seconds: 30)` mehr in den Signaturen); die übrigen Parameter und der Rückgabetyp
    (`Future<void>`) sind unverändert, sodass alle 516 bestehenden Aufrufer (auch die mit `timeout: Duration(seconds: 60)` und
    `pen-Test/tests/pt_invite_race_e2e_test.dart`) ohne Änderung übersetzen; Dartdoc an `waitTimeout`, `until` und `untilAsync`
    nennt Zweck, Frist je Wartebedingung und beide Fehlerfälle (Zeitüberschreitung, werfende Bedingung). Der Kommentar an
    `waitTimeout` behauptet **nicht**, dass `@Timeout(Duration(minutes: 3))` am Kopf jeder E2E-Datei stehe und nennt keine
    3-Minuten-Grenze (Nachweis: Suche nach `Minuten`, `minutes` und `@Timeout` in der Datei ohne Treffer in diesem Zusammenhang).

- **AC-006** – Sieben Wartebedingungen in `gateway_invite_e2e_test.dart` sind null-sicher (T2)
  - Gegeben die Datei am Stand `main` @ 821ccdc7
  - Wenn T2 umgesetzt ist
  - Dann lauten genau diese sieben Bedingungen `x.family?.member(y.userId!)?.request == RequestCheck.<Wert>` (Wert und `what`
    unverändert): „B erkennt den Link von A als gültig“ (`valid`), „verbrauchter Link gilt nicht mehr“ (B/D, `unknown`),
    „A sieht den verbrauchten Link ebenso“ (`unknown`), „verbrauchter Link gilt nicht mehr“ (A/D im E-78-Test, `unknown`), „A sieht
    den abgelaufenen Link“ (`expired`), „Link verbraucht“ (`unknown`), „Anfrage per Code erkannt“ (`code`). Keine `expect`-Zeile,
    kein `what`, keine Erwartung und kein Test wird geändert, entfernt oder abgeschwächt. Es bleibt derselbe Zustand verlangt
    (`null == Wert` ist falsch, die Bedingung wartet weiter). Nachweis: `git diff` zeigt in dieser Datei außer dem neuen Test nur
    diese sieben geänderten Zeilen; die Suche nach `E2e.until(.*family!` in der Datei liefert keinen Treffer.

- **AC-007** – Neuer E2E-Test: A weiß später als B, die Wartebedingung auf A übersteht das (T3, grün mit Fix)
  - Gegeben ein lokaler Synapse (`tool/e2e.sh`) und der Stand mit T1 und T2
  - Wenn der neue Test läuft, der wie der bestehende Test (Zeilen 33–59) A (Gründer), B (zweiter Moderator) und C (verbraucht den Link)
    aufbaut, dann A's Sync anhält (`client.backgroundSync = false; await client.abortSync();`, `addTearDown` schaltet ihn wieder ein)
    und erst danach `d.requestToJoin(link)` ruft
  - Dann wartet der Test auf B (Anfrage sichtbar, Link unbekannt/verbraucht, null-sicher), belegt die Lage mit
    `expect(a.family!.member(d.userId!), isNull)` mit `reason`, schaltet A's Sync wieder ein ohne darauf zu warten und wartet
    mit `E2e.until(() => a.family?.member(d.userId!)?.request == RequestCheck.unknown, …)`; der Test besteht. Die Lage „A kennt D
    noch nicht, B schon“ entsteht durch das Anhalten des Syncs, nicht durch eine Wartezeit (kein `Future.delayed` als Grundlage).

- **AC-008** – Rot-Gegenprobe zu AC-007 (T3, rot ohne Fix)
  - Gegeben der neue Test, in dem nur die letzte Wartebedingung im alten Wortlaut steht
    (`a.family!.member(d.userId!)!.request == RequestCheck.unknown`); die Änderung wird nur im Arbeitsbaum des Testers vorgenommen
    und nicht eingecheckt
  - Wenn der Test (a) gegen `e2e_support.dart` aus `main` (ohne T1) und (b) gegen den Stand mit T1 läuft
  - Dann ist er in (a) rot mit dem Null-check-Fehler aus `E2e.until` (`Null check operator used on a null value`), in (b) rot mit
    `StateError` „Wartebedingung wirft (…): … Null check operator …“ und der `what`-Angabe dieser Bedingung. Befehl und Ergebniszeile
    beider Läufe stehen im Testbericht; ebenso der grüne Lauf mit T1 und T2. Beleg ausschließlich mit Docker/Synapse; ohne Lauf gilt
    AC-007 und AC-008 als nicht getestet.

- **AC-009** – `e2e_support_test.dart` läuft ohne Docker und ist rot ohne T1 (T6)
  - Gegeben die neue Datei mit genau vier Tests (je einer zu AC-001 bis AC-004), ohne `skip`, ohne Abhängigkeit von `E2e.enabled`,
    `E2e.init()`, `FN_E2E`, `FN_VOD_LIB`, Docker oder Netzwerk
  - Wenn `flutter test test/e2e/e2e_support_test.dart` ohne diese Umgebungsvariablen läuft (und `flutter test` im ganzen Projekt)
  - Dann sind vier Tests bestanden, keiner übersprungen. Mit `e2e_support.dart` aus `main` (ohne T1) sind Test 1 und Test 2 rot (der
    Fehler ist ein `TypeError`, kein `StateError` mit Namen), Test 3 und Test 4 grün (Charakterisierung des unveränderten
    Verhaltens). Beide Zustände sind mit Befehl und Ergebniszeile belegt. Die Datei läuft auch unter `tool/e2e.sh` (dort ohne
    Besonderheit) und in der CI (`dart.yml`, Schritt `flutter test`).

- **AC-010** – Codetestplan-Zeile für #701 (T7)
  - Gegeben `User E2E Test/Codetestplan_Offene_Issues.md`
  - Wenn die Änderung umgesetzt ist
  - Dann steht in Gruppe A, nach der Zeile #744, genau eine neue Zeile „#701 …“ mit den vier Spalten der Tabelle. „Code-Test“
    nennt `test/e2e/e2e_support_test.dart` (vier Tests; Test 1 und 2 rot ohne die Änderung an `e2e_support.dart`, Test 3 und 4
    Charakterisierung) und den neuen Test in `test/e2e/gateway_invite_e2e_test.dart` (rot mit der Bedingung im alten Wortlaut,
    grün mit Fix, nur mit Docker belegbar). „Lücke“ nennt Pflichtteil `flutter analyze`, `flutter test`, `tool/e2e.sh` und was
    offen bleibt (Stufe 2: `@Timeout`, Test 5, #710; Issue bleibt offen, `Refs #701`; werfende Bedingungen in anderen Dateien
    unverändert). „Plattform-Pflichtschritt“: keiner. Die Zeile „Stand“ nennt zusätzlich „2026-12-13 (Eintrag #701)“. Die Zeile
    P-4 und alle anderen Zeilen bleiben unverändert.

- **AC-011** – Nachtrag zu E-36 in `docs/ENTSCHEIDUNGEN.md` (T8)
  - Gegeben der Abschnitt „E-36 Testinfrastruktur“
  - Wenn die Änderung umgesetzt ist
  - Dann folgt auf den bestehenden Punkt ein weiterer Punkt `- **Nachtrag (2026-12-13, Issue #701):** …` (vor „E-37“; keine neue
    E-Nummer). Er sagt: (1) `E2e.until` und `E2e.untilAsync` warten höchstens `E2e.waitTimeout` (30 s) je Wartebedingung, sonst
    `StateError('Zeitüberschreitung: <what>')`; (2) eine Bedingung, die selbst wirft, bricht sofort mit `StateError('Wartebedingung
    wirft (<what>): <Fehler>')` und dem ursprünglichen Stack ab; (3) neue und geänderte Wartebedingungen werden null-sicher (`?.`)
    geschrieben und auf die Seite gerichtet, die danach gelesen wird (Anlass: #682, #701); (4) bekannte werfende Bedingungen, die
    Stufe 1 nicht ändert, nach Datei und Muster (nicht nach Zeilennummer): `mod.family!.member(…)!.displayName` in
    `gateway_registration_e2e_test.dart`, `firstWhere` auf `threads` in `gateway_contacts_e2e_test.dart` (Hilfsfunktion `idle` und
    „Weggang sichtbar, Senden frei“), `getEntry(…)!` in `gateway_cashbook_e2e_test.dart` („geschwärzte Datei gilt als fehlend“),
    `_byBody` in `read_receipts_e2e_test.dart` (#682). Er enthält keinen Satz zur Testgrenze von 3 Minuten und keine
    `@Timeout`-Aussage. (5) Er nennt die Testuhr des Test-Runners (Entscheidung Q-02): Standard 30 s je Test (`defaultTimeout`);
    die Uhr läuft seit dem letzten `heartbeat()`, nicht seit dem Teststart, und wird nicht durch `E2e.until` zurückgesetzt,
    sondern durch abgeschlossene Wartepunkte (`expectLater`, Teardowns); ein 30-s-Hänger ohne Heartbeat trifft deshalb zuerst die
    Testuhr. Beleg am Quelltext von `package:test_api` 0.7.14 (`pubspec.lock`, Zeilen 924–931), `lib/src/backend/invoker.dart`:
    `:333–338` (`defaultTimeout = Duration(seconds: 30)`), Aufrufe von `heartbeat()` in `:278` (`removeOutstandingCallback`),
    `:289` (`runTearDowns`) und `:310` (`_waitForOutstandingCallbacks`). Der Entwurf prüft diese Zeilen am Pub-Cache; weicht der
    Quelltext ab, entfällt Punkt (5), und der Nachtrag nennt nur die 30 s je Wartebedingung (AC-011 gilt dann ohne (5)). Der
    Nachtrag enthält keine der Freigabemarken aus `test/support/release_markers.dart`. `flutter test` bleibt grün (u. a.
    `test/architecture_contacts_test.dart`, `test/docs/testplan_1_56_test.dart`, `test/tool/removed_paths_state_test.dart`).

- **AC-012** – Umfangsgrenze und Wächter aus #709
  - Gegeben der Diff des PRs gegen `main`
  - Wenn er geprüft wird
  - Dann sind nur diese Dateien geändert oder neu: `test/e2e/e2e_support.dart`, `test/e2e/gateway_invite_e2e_test.dart`,
    `test/e2e/e2e_support_test.dart`, `User E2E Test/Codetestplan_Offene_Issues.md`, `docs/ENTSCHEIDUNGEN.md` (zuzüglich der
    Artefakte unter `.quality/runs/`). Nichts unter `lib/`, `tool/`, `.github/`, `pubspec.*`, `dart_test.yaml`, keine andere
    E2E-Datei. Kein neuer oder geänderter Text unter `test/` enthält eine der fünf Zeichenfolgen, die der Wächter aus #709 verbietet
    (`test/tool/removed_paths_test.dart` ist grün). Kein bestehender Test wird gelöscht, übersprungen oder abgeschwächt.

## Nicht-funktionale Anforderungen
- **Performance:** Datenmenge: 516 Aufrufe von `E2e.until`/`E2e.untilAsync`, Abfrageintervall 150 ms und Frist 30 s bleiben
  unverändert; der Helfer fügt je Abfrage nur einen `try`/`catch` hinzu, keinen zusätzlichen Wartepunkt. `e2e_support_test.dart`:
  jeder Test unter 2 s ohne Last, die ganze Datei unter 5 s (Tests 3 und 4 warten je etwa 0,5 s). Der neue E2E-Test (AC-007) läuft
  in Stufe 1 ohne eigenes `timeout:` und ohne `@Timeout`-Annotation unter der 30-s-Testuhr des Test-Runners (Entscheidung Q-01;
  T5 folgt in Stufe 2). Eine längere Grenze würde den App-Fehler M1 aus #710 verdecken; der neue Test ist bis zum App-Fix selbst ein
  Kandidat für die Meldungen M0 und M1. Der Tester misst und nennt die Laufzeit des neuen Tests (und zum Vergleich die des
  bestehenden Tests „Link eines Moderators …“). Bricht der neue Test an der 30-s-Grenze ab, gilt die Regel für wackelige Tests
  (siehe Nachweise): einmal wiederholen, beide Läufe nennen, im Issue #701 vermerken. Eine Änderung der Grenze ist in diesem Run
  ausgeschlossen. Kein Lasttest nötig, kein Limit oder Paginierung betroffen.
- **Sicherheit:** Reiner Testcode, keine Vertrauensgrenze der App berührt, keine Nutzertexte, keine neuen Abhängigkeiten. Die neue
  Fehlermeldung übernimmt den Text des ursprünglichen Fehlers; er erscheint nur in der Testausgabe, die Konten sind künstlich und
  lokal (Synapse in Docker). Keine Geheimnisse, Zugangsdaten oder echten Konten in neuen Dateien (CLAUDE.md, „Grenzen“). Kein
  Bedrohungsmodell nötig (Stufe medium).
- **Dokumentation:** Dartdoc an `E2e.waitTimeout`, `E2e.until`, `E2e.untilAsync` (STD-DOC-01, Zweck, Frist, Fehlerfälle);
  Nachtrag zu E-36 (AC-011); Codetestplan (AC-010). Kein CHANGELOG im Projekt, kein README-Bedarf. Kein l10n (keine Nutzertexte).
  Kommentare in den Tests erklären das Warum (STD-DOC-05), insbesondere die echte Wartezeit in `e2e_support_test.dart` und warum
  A's Sync angehalten wird.
- **Qualität:** `flutter analyze` ohne Befund bei den Regeln des Projekts (`strict-casts`, `strict-raw-types`, `strict-inference`,
  `prefer_single_quotes`, `require_trailing_commas`, `unawaited_futures`, `avoid_dynamic_calls`, `directives_ordering`); die
  Null-check-Fehler in `e2e_support_test.dart` entstehen so, dass der Analyzer sie nicht als „immer fehlschlagend“ meldet (z. B.
  über eine Funktion, die `null` liefert).

## Teststrategie
| AC | Ebene | Wie belegt |
|---|---|---|
| AC-001, AC-002 | Unit (ohne Docker) | `test/e2e/e2e_support_test.dart`, Test 1 und 2; Negativfall werfende Bedingung, mit und ohne `what`, Stack geprüft; rot ohne T1 |
| AC-003 | Unit | Test 3, Grenzfall Zeitüberschreitung, beide Methoden; unverändertes Verhalten |
| AC-004 | Unit | Test 4, Erfolgsfall, beide Methoden |
| AC-005 | Review und Analyse | `flutter analyze`; Diff-Prüfung der Signaturen; Suche nach `Minuten`/`@Timeout` in `e2e_support.dart`; vollständiger Lauf `tool/e2e.sh` übersetzt alle Aufrufer |
| AC-006 | Review und E2E | `git diff` der Datei; Suche nach `E2e.until(.*family!`; Lauf von `gateway_invite_e2e_test.dart` (in `tool/e2e.sh`) grün |
| AC-007, AC-008 | E2E (Docker, Synapse) | Tester führt den neuen Test grün aus, dann die zwei Rot-Läufe mit alter Bedingung (a) ohne und (b) mit T1; Befehl z. B. `tool/e2e.sh --plain-name '#701'` (das Skript hängt `"$@"` an `flutter test test/e2e --concurrency=1` an) oder gleichwertig mit `FN_E2E=1` und gestartetem Synapse |
| AC-009 | Unit | `flutter test test/e2e/e2e_support_test.dart` ohne Umgebungsvariablen (vier bestanden); Rot-Gegenprobe mit `e2e_support.dart` aus `main`; danach `flutter test` gesamt |
| AC-010 bis AC-012 | Review | Diff-Prüfung; Prüfung der Zeilen aus AC-011 (5) am Pub-Cache (`test_api` 0.7.14); `flutter test` (Dokumenttests, Wächter) grün |

Nachweise (Definition of Done), vom Tester-Agenten mit Befehl und Ergebniszeile:
- `flutter analyze`: „No issues found“.
- `flutter test` vollständig grün, kein Test übersprungen oder abgeschwächt.
- `tool/e2e.sh` vollständig grün (Referenz: `main` @ `4c9678b6`, ohne Last `+126: All tests passed!`, etwa 7,5 Minuten). Der Tester
  nennt die Ergebniszeile und die Last (`uptime`). Zeigt sich Rot in `gateway_security`, `gateway_invite` oder `gateway_family`
  in einem Test, den die Änderung nicht berührt, wird der Lauf einmal wiederholt und beide Läufe stehen im PR; Testname, Meldung
  und Last werden im Issue #701 vermerkt. Dieselbe Regel gilt für den neuen Test aus T3, wenn er an der 30-s-Testuhr abbricht
  (Entscheidung Q-01); die Grenze wird dafür nicht geändert.
- Die Rot- und Grün-Belege aus AC-008 und AC-009 stehen im PR. Läuft Docker oder der Bau von vodozemac aus einem Grund außerhalb der
  Änderung nicht, gelten AC-007 und AC-008 als nicht getestet (nicht als bestanden).
- PR auf Branch `fix/701-e2e-wartebedingungen` ab aktuellem `main`, Text `Refs #701`; das Issue bleibt offen (Stufe 2 folgt nach #710).

## Erwartete Änderungsbereiche
- `test/e2e/e2e_support.dart`: `waitTimeout`, `until`, `untilAsync`, zwei private Helfer (etwa +35 Zeilen).
- `test/e2e/gateway_invite_e2e_test.dart`: sieben geänderte Zeilen, ein neuer Test (etwa +35 Zeilen).
- `test/e2e/e2e_support_test.dart`: neu, vier Tests (etwa 100 bis 130 Zeilen).
- `User E2E Test/Codetestplan_Offene_Issues.md`: eine neue Tabellenzeile und die Zeile „Stand“.
- `docs/ENTSCHEIDUNGEN.md`: ein Nachtragspunkt in E-36.
- Zusammen 5 Dateien, etwa 200 bis 300 Zeilen, kein App-Code: Stufe medium (zentraler Test-Helfer mit 516 Aufrufern und
  zeitabhängiger E2E-Test, kein `lib/`, keine Sicherheits- oder Datenwirkung).

## Annahmen
- A-01: Die Testnamen der neuen Tests tragen „#701“ und die AC-ID (STD-TEST-01), wie bei #744; der Name des T3-Tests bleibt
  wörtlich erhalten.
- A-02: `e2e_support_test.dart` nutzt echte Zeit mit großzügigen Schranken (250 ms bis 5 s). Eine Ausnahme von STD-TEST-04, weil
  die Wartefunktion selbst zeitgebunden ist; `fake_async` steht nicht in `pubspec.yaml` und kommt nicht hinzu.
- A-03: `flutter test` findet die neue Datei ohne weitere Konfiguration (es gibt keine `dart_test.yaml`, `dart.yml` ruft
  `flutter test`); ihr Import von `e2e_support.dart` startet weder Synapse noch vodozemac (nur `E2e.init()` täte das). Die anderen
  E2E-Dateien importieren dieselbe Datei und werden in `flutter test` ebenfalls geladen.
- A-04: Mehrfaches Setzen von `client.backgroundSync = true` (im Test und im `addTearDown`) ist im Matrix-SDK harmlos; der Entwurf
  prüft das am SDK-Quelltext.
- A-05: Die Ergänzung der Zeile „Stand“ im Codetestplan gehört zur Zeile für #701 (Vorgehen wie bei #709 und #744).
- A-06: Docker ist auf dem Host verfügbar (Auftragsdokument, „E2E mit Docker“); `tool/e2e.sh` wird nicht geändert.

## Offene Fragen und Entscheidungen
Offene Fragen: keine. Beide früheren Fragen sind entschieden (Quelle: Lösungstext im Issue #701, Fassung 2, samt Prüferhinweisen;
Auftrag des Orchestrators vom 13.12.2026). Die Bestätigung durch den Herausgeber erfolgt beim Anforderungs-Lock.

- **Q-01 — beantwortet (entschieden):** Der neue E2E-Test (T3) läuft in Stufe 1 ohne eigenes `timeout:` und ohne
  `@Timeout`-Annotation unter der 30-s-Testuhr. Quelle: Lösung Fassung 2, Abschnitt 6, und Hinweis der Prüfer: „Der neue Test läuft
  selbst unter der 30-s-Testuhr … er ist bis zum App-Fix selbst ein Kandidat für M0 und M1“; eine längere Grenze würde den
  App-Fehler M1 aus #710 verdecken. Der Tester nennt die Laufzeit des neuen Tests. Bricht er an der 30-s-Grenze ab, gilt die Regel
  für die wackeligen Tests (einmal wiederholen, beide Läufe nennen, im Issue #701 vermerken); eine Änderung der Grenze ist in
  diesem Run ausgeschlossen. Die frühere Formulierung „Entscheidung: `timeout: Timeout(Duration(minutes: 3))` an genau diesem
  Test“ entfällt. Eingearbeitet in: Umfang (Out of Scope), NFR Performance, Nachweise.
- **Q-02 — beantwortet (entschieden):** Der Nachtrag zu E-36 nennt die Testuhr „seit dem letzten Heartbeat“ (AC-011, Punkt 5).
  Quelle: Lösung Fassung 1/2, Abschnitt 1.1: `test_api-0.7.14/lib/src/backend/invoker.dart:333–338`
  (`defaultTimeout = Duration(seconds: 30)`); die Uhr wird durch `heartbeat()` zurückgesetzt (Aufrufe in `invoker.dart:278`
  `removeOutstandingCallback`, `:289` `runTearDowns`, `:310` `_waitForOutstandingCallbacks`), nicht durch `E2e.until`; Hinweis 2 der
  Prüfer: „Die Uhr läuft seit dem letzten heartbeat(); jedes abgeschlossene expectLater setzt sie zurück. Ein 30-s-Hänger ohne
  Heartbeat trifft immer zuerst die Testuhr.“ Die Version `test_api` 0.7.14 steht in `pubspec.lock` (Zeilen 924–931). Der Entwurf
  prüft die Zeilen am Pub-Cache und übernimmt den Satz; nur wenn der Quelltext abweicht, entfällt er. Stand dieser Fassung: Die
  Zeilen wurden in dieser Sitzung nicht am Pub-Cache gelesen (Lesezugriff auf `~/.pub-cache` nicht freigegeben); die Prüfung ist
  Aufgabe des Entwurfs. Eingearbeitet in: AC-011 (Punkt 5), Teststrategie (Zeile AC-010 bis AC-012).

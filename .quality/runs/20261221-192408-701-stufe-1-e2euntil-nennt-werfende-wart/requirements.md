# Anforderung: #701 Stufe 1 – E2e.until nennt werfende Wartebedingungen, null-sichere Bedingungen in gateway_invite, Regressionstests (T3 deaktiviert)

## Kontext
Ziel: Eine Wartebedingung im E2E-Test, die selbst einen Fehler wirft, bricht den Test sofort ab und nennt ihren Namen (`what`).
Die Wartebedingungen in `test/e2e/gateway_invite_e2e_test.dart`, die auf einen noch nicht synchronisierten Zustand warten, werfen
nicht mehr, sondern warten weiter. Das Verhalten des Helfers ist durch Tests belegt, die ohne Docker in `flutter test` und in der CI
laufen. Der E2E-Test zu „A weiß später als B“ (T3) wird eingecheckt, aber per `skip:` deaktiviert (Anweisung des Herausgebers,
21.12.2026): Er läuft in diesem Run nirgends und ist kein Beleg.

Quelle: Lösung zu #701, Fassung 2 (10.12.2026) samt Hinweisen der Prüfer zu Fassung 1 und Nachtrag vom 11.12.2026
(`build/qg-input/issue-701.txt`); Neuaufsetzung des abgebrochenen Runs `20261213-061106-701-stufe-1-e2euntil-nennt-werfende-wart`
(Entscheidung des Herausgebers vom 19.12.2026; dessen Anforderungen sind inhaltlich übernommen, Zeilen am aktuellen Stand neu
geprüft). Stufe 1 = T1, T2, T3, T6 (Tests 1 bis 4), T7 (nur die Zeile #701, ohne P-4), T8 (ohne den Satz zur Testgrenze von
3 Minuten). PR mit `Refs #701`. Alle Zeilenangaben gelten am Stand `main` @ 1629fe1b (Arbeitsbranch `fix/701-e2e-until-wartebedingung`,
Arbeitsbaum ohne Änderungen an den fünf Dateien).

Ursache (Beleg am Stand `main` @ 1629fe1b):
- `test/e2e/gateway_invite_e2e_test.dart` wartet in sieben `E2e.until`-Bedingungen mit `x.family!.member(y.userId!)!.request == …`
  (Zeilen 48, 59, 60, 89, 130, 175, 188). Hat der Sync von `x` den Anfragenden `y` noch nicht gesehen, ist `member(…)` `null`, das
  zweite `!` wirft „Null check operator used on a null value“. Im ersten Test (Zeilen 32 bis 61) sieht B die Anfrage von D vor A
  (Zeilen 58 und 59 warten auf B, Zeile 60 liest A): Zeile 60 wirft dann, statt zu warten (Mechanismus M2 im Issue).
- `E2e.until` und `E2e.untilAsync` (`test/e2e/e2e_support.dart`, Dartdoc Zeilen 130 und 139, Methoden Zeilen 131 bis 137 und 140 bis
  146) rufen die Bedingung ungeschützt auf. Wirft sie, läuft der Fehler ohne den Namen der Wartebedingung durch; welche der 516
  Wartestellen (16 Dateien: 15 E2E-Dateien und `pen-Test/tests/pt_invite_race_e2e_test.dart`) gemeint war, steht nirgends (M0 im
  Issue). Die 30 s Frist steht als Literal in beiden Signaturen.
- Wirkung auf bestehende Aufrufer: Eine werfende Bedingung brach schon bisher sofort ab, und nichts fängt den Fehler (Suche nach
  `expect(E2e.until`, `expectLater(E2e.until`, `on TypeError`, `on StateError` in `test/` und `pen-Test/`: kein Treffer auf
  `E2e.until`). Neu sind nur Typ und Text des Fehlers; ein Test, der vorher bestand, kann dadurch nicht rot werden.

Nicht Teil dieses Runs, aber der Grund, warum das Issue offen bleibt: der App-Fehler M1 (`waitForRoomInSync`, #710) und die
Testgrenze je E2E-Datei (Stufe 2, nach #710). Die Abnahme des Issues („mehrfach grün, auch unter Last“) ist mit Stufe 1 nicht
erreichbar.

Betroffene Komponenten: `test/e2e/e2e_support.dart`, `test/e2e/gateway_invite_e2e_test.dart`, neue Datei
`test/e2e/e2e_support_test.dart`, `User E2E Test/Codetestplan_Offene_Issues.md`, `docs/ENTSCHEIDUNGEN.md`. Kein App-Code.

Verbindliche Abweichungen von der Vorlage `build/qg-input/701-stand-2026-12-21.patch` (die Vorlage ist nur Orientierung, maßgeblich sind die Kriterien unten):
- Der `skip:`-Text nennt `#701` und „Deaktiviert auf Anweisung des Herausgebers“ (Vorlage: „… des Nutzers“, ohne Issue).
- Datum des Nachtrags zu E-36 ist 2026-12-21 (Vorlage: 2026-12-13); der Nachtrag hat die Punkte (1) bis (6) mit eindeutigen Nummern
  (Vorlage: zweimal „(5)“).
- Die Zeile „Stand“ des Codetestplans trägt genau einen Eintrag zu #701 mit Datum 2026-12-21 (Vorlage: zwei Einträge).
- Die Zeile #701 im Codetestplan führt keine Rot-Gegenprobe des deaktivierten Tests als Beleg und keine AC-Nummern aus dem
  abgebrochenen Run.

## Umfang
- In Scope:
  - **T1** `test/e2e/e2e_support.dart` (nach Inhalt verankert: `E2e.until` und `E2e.untilAsync`): Bedingung über private Helfer
    aufrufen; wirft sie, gleich welchen Fehler, sofort `StateError('Wartebedingung wirft (<what>): <Fehler>')` (ohne `what`:
    `'Wartebedingung wirft: <Fehler>'`) mit dem ursprünglichen Stack (`Error.throwWithStackTrace`). Kein Weiterwarten, kein
    Verschlucken. Neue Konstante `static const Duration waitTimeout = Duration(seconds: 30)` als Default von `timeout` in beiden
    Methoden (Wert unverändert). Zeitüberschreitung weiter `StateError('Zeitüberschreitung: <what>')`.
  - **T2** `test/e2e/gateway_invite_e2e_test.dart`: die sieben Wartebedingungen der Form `x.family!.member(y.userId!)!.request == …`
    werden `x.family?.member(y.userId!)?.request == …`. Die `expect`-Zeilen mit `!` bleiben unverändert.
  - **T3** `test/e2e/gateway_invite_e2e_test.dart`: neuer E2E-Test „#701: A sieht die zweite Anfrage später als B; die Wartebedingung
    auf A übersteht das (AC-007)“, **per `skip:` deaktiviert**, eingefügt nach dem Test „Link eines Moderators: ein zweiter Moderator
    prüft und bestätigt die Anfrage“ (Zeilen 32 bis 61) und vor „E-78: Anfrage mit gültigem Link wartet …“ (Zeile 63).
  - **T6** neue Datei `test/e2e/e2e_support_test.dart` mit genau vier Tests (Tests 1 bis 4 der Lösung), ohne Docker und ohne `FN_E2E`.
  - **T7** Zeile für #701 in Gruppe A von `User E2E Test/Codetestplan_Offene_Issues.md` und der Eintrag in der Zeile „Stand“.
  - **T8** Nachtrag zu E-36 in `docs/ENTSCHEIDUNGEN.md` (Punkte (1) bis (6)).
- Out of Scope:
  - **T5** (`@Timeout(Duration(minutes: 3))` in 15 Dateien), **T6 Test 5**, der Rest von T7 und T8 (Stufe 2, Branch
    `fix/701-e2e-testgrenze` nach dem Merge von #710), Änderung der Zeile P-4 im Codetestplan, T4/M3, jede Aussage zur Testgrenze von
    3 Minuten. Ebenso ausgeschlossen: ein eigenes `timeout:` und eine `@Timeout`-Annotation an T3 und jede Änderung der
    30-s-Testgrenze (Q-01).
  - Die Rot-Gegenprobe zu T3 (Kopie des Tests mit der letzten Bedingung im alten Wortlaut) und jeder Docker-Lauf von T3: entfallen mit
    der Deaktivierung. Sie sind erst nach Entfernen des `skip:` durch den Herausgeber möglich und dann ein eigener Schritt.
  - App-Code (`lib/`, #710), `tool/` (auch `tool/e2e.sh`), `.github/`, `pubspec.*`, `dart_test.yaml`, `.quality/` (außer den Artefakten
    dieses Runs), `.claude/`, `pen-Test/`, alle anderen E2E-Dateien.
  - Null-sichere Umschreibung der bekannten werfenden Bedingungen in anderen Dateien (`gateway_registration_e2e_test.dart`,
    `gateway_contacts_e2e_test.dart`, `gateway_cashbook_e2e_test.dart`, `read_receipts_e2e_test.dart` (#682),
    `pen-Test/tests/pt_invite_race_e2e_test.dart`). Sie werden nur im Nachtrag zu E-36 genannt.
  - Wiederholen oder Verschlucken geworfener Bedingungen, Änderung des Abfrageintervalls (150 ms), Änderung des Frist-Werts (30 s),
    neue Abhängigkeiten (insbesondere kein `fake_async`).
  - Schließen des Issues: Der PR trägt `Refs #701`, nicht `Closes`.
- Der Umfang bleibt im Verhältnis zum Ticket. Weitere Nebenwirkungen und Randfälle stehen unter „Offene Fragen“ oder hier.

## Abnahmekriterien
Testnamen der neuen Tests beginnen mit „#701“ und enthalten die AC-ID (STD-TEST-01); bei T3 bleibt der in der Lösung genannte Name
wörtlich erhalten, die AC-ID kommt als Zusatz hinzu. Alle Tests laufen mit eingeschalteten Assertions (Standard von `flutter test`).
Die Tests 1 bis 4 in `e2e_support_test.dart` verwenden `E2e.waitTimeout` nicht, damit die Datei auch gegen den Stand vor T1 übersetzt
(siehe AC-008). Kein Kriterium hat einen Docker-Lauf oder `tool/e2e.sh` als Bedingung.

- **AC-001** – `E2e.until` meldet eine werfende Bedingung sofort mit Namen (Test 1)
  - Gegeben eine Bedingung, die mit einem Null-check-Fehler wirft (der `null`-Wert kommt aus einer Funktion, damit der Analyzer das `!` nicht als immer fehlschlagend meldet), und `what: 'W1'`
  - Wenn `E2e.until(cond, what: 'W1')` aufgerufen wird
  - Dann endet der Aufruf mit einem `StateError`, dessen `message` mit `Wartebedingung wirft (W1): ` beginnt, danach folgt unmittelbar (ohne zweites Leerzeichen) der Text des ursprünglichen Fehlers (darin `Null check operator`); der Aufruf dauert weniger als 2 s (kein Weiterwarten bis zur Frist, kein Verschlucken); der Stack enthält den Rahmen der Bedingungsfunktion im Test, nicht nur den der Wartefunktion. Dieses Stack-Kriterium trennt den ursprünglichen Stack von einem neu erzeugten nur dann, wenn die werfende Bedingung eine benannte Funktion auf oberster Ebene der Testdatei ist (kein Funktionsliteral im Testrumpf) und der Test deren Namen im Stack sucht. Ohne `what` beginnt die Meldung mit `Wartebedingung wirft: ` (ohne leere Klammer).
  - Teilfälle im selben Test: (a) die Bedingung ist zweimal `false` und wirft erst beim dritten Aufruf: derselbe `StateError`, genau drei Aufrufe der Bedingung, kein Aufruf nach dem Fehler; (b) die Bedingung wirft keinen `TypeError`, sondern `StateError('Keine Daten')`: die Meldung beginnt trotzdem mit `Wartebedingung wirft (<what>): ` und enthält `Keine Daten` (der Helfer fängt jeden Fehler, keine `on`-Klausel).

- **AC-002** – `E2e.untilAsync` meldet eine werfende Bedingung sofort mit Namen (Test 2)
  - Gegeben eine `async`-Bedingung, die mit einem Null-check-Fehler endet, und `what: 'W2'`
  - Wenn `E2e.untilAsync(cond, what: 'W2')` aufgerufen wird
  - Dann gilt dasselbe wie in AC-001 (`StateError` mit `Wartebedingung wirft (W2): …Null check operator…`, Abbruch in weniger als 2 s, ursprünglicher Stack, ohne `what` die Meldung `Wartebedingung wirft: …`). Das Stack-Kriterium gilt wie in AC-001 nur dann als trennend, wenn die werfende Bedingung eine benannte Funktion auf oberster Ebene der Testdatei ist und der Test deren Namen im Stack sucht. Teilfälle im selben Test: (a) wirft erst beim dritten Aufruf, genau drei Aufrufe; (b) eine Bedingung **ohne** `async`, die schon beim Aufruf synchron wirft (noch bevor sie ein `Future` liefert), ergibt denselben `StateError` mit Namen; (c) eine `async`-Bedingung, die `StateError('Keine Daten')` wirft, ergibt die Meldung `Wartebedingung wirft (<what>): …Keine Daten…`.

- **AC-003** – Zeitüberschreitung bleibt unverändert (Test 3)
  - Gegeben eine Bedingung, die nie wahr wird, `timeout: Duration(milliseconds: 300)` und `what: 'W3'`
  - Wenn `E2e.until` und `E2e.untilAsync` je einmal so aufgerufen werden
  - Dann endet jeder Aufruf mit `StateError` und der Meldung `Zeitüberschreitung: W3` (nicht mit `Wartebedingung wirft`); die Wartezeit liegt zwischen 250 ms und 5 s (Untergrenze: es wurde gewartet; Obergrenze: die Frist wird eingehalten, großzügig wegen CI-Last). Ohne `what` (Frist 100 ms, Untergrenze 90 ms) lautet die Meldung genau `Zeitüberschreitung`, ebenfalls bei beiden Methoden.

- **AC-004** – Wird die Bedingung wahr, kehrt der Aufruf ohne Fehler zurück (Test 4)
  - Gegeben eine Bedingung, die ab dem dritten Aufruf `true` liefert
  - Wenn `E2e.until` und `E2e.untilAsync` je einmal aufgerufen werden
  - Dann kehren beide ohne Fehler zurück, die Bedingung wurde mindestens dreimal aufgerufen, die Wartezeit liegt unter 5 s.

- **AC-005** – `E2e.waitTimeout`, Signaturen, Dokumentation (T1)
  - Gegeben `test/e2e/e2e_support.dart` nach der Änderung
  - Wenn der Code geprüft wird
  - Dann gibt es `static const Duration waitTimeout = Duration(seconds: 30)`; `until` und `untilAsync` verwenden sie als Default von `timeout`, das Literal `Duration(seconds: 30)` steht in der Datei genau einmal (an `waitTimeout`); die übrigen Parameter und der Rückgabetyp (`Future<void>`) sind unverändert, sodass alle 516 bestehenden Aufrufer (auch die fünf mit `timeout: const Duration(seconds: 60)` in `gateway_contacts_e2e_test.dart` und `gateway_avatar_photo_e2e_test.dart` sowie `pen-Test/tests/pt_invite_race_e2e_test.dart`) ohne Änderung übersetzen (Nachweis: `flutter analyze` ohne Befund). Dartdoc an `waitTimeout`, `until` und `untilAsync` nennt Zweck, die Standard-Frist je Aufruf (nicht je Test; einzelne Aufrufe setzen mit `timeout:` eine andere) und beide Fehlerfälle (Zeitüberschreitung, werfende Bedingung). Der Kommentar an `waitTimeout` behauptet **nicht**, dass `@Timeout(Duration(minutes: 3))` am Kopf jeder E2E-Datei stehe, und nennt keine 3-Minuten-Grenze (Nachweis: Suche nach `Minuten`, `minutes` und `@Timeout` in der Datei ohne Treffer).

- **AC-006** – Sieben Wartebedingungen in `gateway_invite_e2e_test.dart` sind null-sicher (T2)
  - Gegeben die Datei am Stand `main` @ 1629fe1b
  - Wenn T2 umgesetzt ist
  - Dann lauten genau diese sieben Bedingungen `x.family?.member(y.userId!)?.request == RequestCheck.<Wert>` (Wert und `what` unverändert): „B erkennt den Link von A als gültig“ (`valid`), „verbrauchter Link gilt nicht mehr“ (B/D im ersten Test, `unknown`), „A sieht den verbrauchten Link ebenso“ (`unknown`), „verbrauchter Link gilt nicht mehr“ (A/D im E-78-Test, `unknown`), „A sieht den abgelaufenen Link“ (`expired`), „Link verbraucht“ (`unknown`), „Anfrage per Code erkannt“ (`code`). Keine `expect`-Zeile, kein `what`, keine Erwartung und kein bestehender Test wird geändert, entfernt oder abgeschwächt; es bleibt derselbe Zustand verlangt (`null == Wert` ist falsch, die Bedingung wartet weiter). Nachweis: `git diff` zeigt in dieser Datei außer dem neuen Test (AC-007) nur diese sieben geänderten Zeilen; die Suche nach `E2e.until(.*family!` in der Datei liefert keinen Treffer. Die sieben Zeilen schützt nur der Review (kein laufender Test fängt ein zurückgenommenes `?.`).

- **AC-007** – Test „A sieht die zweite Anfrage später als B“ ist vorhanden und deaktiviert (T3)
  - Gegeben `test/e2e/gateway_invite_e2e_test.dart` nach der Änderung
  - Wenn die Datei geprüft wird (Review, Suche im Diff, `flutter analyze`, `flutter test test/e2e/gateway_invite_e2e_test.dart`)
  - Dann steht genau ein neuer Test mit dem Namen `#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)` in der bestehenden Gruppe „Einladungen gegen echten Synapse“ an der unter „Umfang“ genannten Stelle, und er trägt ein `skip:` mit einem Text, der `#701` und die Wörter `Deaktiviert auf Anweisung des Herausgebers` enthält.
  - Aufbau (Inhalt bleibt als Entwurf im Baum und ist aktiv, sobald das `skip:` entfällt): wie der Test davor (Zeilen 33 bis 59): A gründet die Familie, B wird zweiter Moderator, C verbraucht den Link von A; A's Sync wird **vor** `d.requestToJoin(link)` angehalten (`client.backgroundSync = false; await client.abortSync();`, wie in `gateway_invite_e2e_test.dart` Zeile 153 bis 155); ein `addTearDown` schaltet ihn bei Abbruch wieder ein, ohne je ein zweites `backgroundSync = true` nach dem Wiedereinschalten im Test zu setzen (Form legt der Entwurf fest, z. B. Merker); danach wartet der Test auf B (Anfrage sichtbar, Link unbekannt, null-sicher), belegt die Lage mit `expect(a.family!.member(d.userId!), isNull, reason: …)`, schaltet A's Sync wieder ein ohne darauf zu warten und wartet mit `E2e.until(() => a.family?.member(d.userId!)?.request == RequestCheck.unknown, …)`. Die Lage „A kennt D noch nicht, B schon“ entsteht durch das Anhalten des Syncs, nicht durch eine Wartezeit; kein `Future.delayed` als Grundlage, kein `timeout:`, kein `@Timeout`; jede `E2e.until`-Bedingung im Test ist null-sicher.
  - Prüfbar ohne Docker: Der Test kompiliert (`flutter analyze` ohne Befund), `flutter test test/e2e/gateway_invite_e2e_test.dart` ohne `FN_E2E` endet ohne fehlgeschlagenen Test; die Zeile mit dem `skip:` des Tests ist die **einzige** neue `skip:`-Angabe im Dart-Quelltext unter `test/` im Diff gegen `main` (die Dokumente aus AC-009 und AC-010 und die Artefakte unter `.quality/runs/` enthalten das Wort `skip:` absichtlich und zählen hier nicht); das `skip:` der Gruppe (`E2e.enabled ? false : E2e.skipReason`) und alle bestehenden Tests der Datei bleiben unverändert.
  - Der Test wird in diesem Run nicht ausgeführt. Er gilt als „deaktiviert, nicht getestet, kein Beleg“: Kein Kriterium und kein Nachweis dieses Runs hängt von einem Lauf ab, und weder PR-Text noch Dokumente beschreiben ihn als bestanden, als rot oder grün belegt oder als Schutz der sieben Bedingungen aus AC-006.
  - Anforderung an den Entwurf: `design.md` führt das `skip:` ausdrücklich als **Ausnahme von STD-TEST-04** („kein `.only`/`.skip`“) und begründet sie (Anweisung des Herausgebers; neuer Test, kein bestehender Test abgeschwächt; Inhalt bleibt im Baum; Reaktivieren heißt `skip:` entfernen und die zurückgestellten Belege nachholen). Er hält ebenso fest, dass T3 nicht als Rot-Test im Sinn von STD-TEST-02 zählt (der Test schreibt alle Bedingungen null-sicher und wäre auch gegen `main` grün) und dass die Ausnahme von STD-TEST-01 für die Kriterien ohne eigenen Test gilt.

- **AC-008** – `e2e_support_test.dart` läuft ohne Docker und ist rot ohne T1 (T6)
  - Gegeben die neue Datei mit genau vier `test(`-Aufrufen (je einer zu AC-001 bis AC-004), ohne `skip:`, ohne Abhängigkeit von `E2e.enabled`, `E2e.init()`, `FN_E2E`, `FN_VOD_LIB`, Docker oder Netzwerk; sie importiert nur `flutter_test` und `e2e_support.dart`
  - Wenn `flutter test test/e2e/e2e_support_test.dart` ohne diese Umgebungsvariablen läuft (und `flutter test` im ganzen Projekt)
  - Dann sind vier Tests bestanden und keiner übersprungen. Mit `e2e_support.dart` aus `main` (ohne T1, Kopie; der Arbeitsbaum ist danach unverändert) sind Test 1 und Test 2 rot (die Meldung hat nicht das Präfix `Wartebedingung wirft`: roher `TypeError` bzw. roher `StateError`), Test 3 und Test 4 grün (Charakterisierung des unveränderten Verhaltens, dafür gilt STD-TEST-02 nicht). Beide Zustände sind mit Befehl und Ergebniszeile belegt. Die Datei läuft auch unter `tool/e2e.sh` (dort ohne Besonderheit) und in der CI (`dart.yml`, Schritt `flutter test`).

- **AC-009** – Codetestplan-Zeile für #701 (T7)
  - Gegeben `User E2E Test/Codetestplan_Offene_Issues.md`
  - Wenn die Änderung umgesetzt ist
  - Dann steht in Gruppe A, unmittelbar nach der Zeile `| #744` (derzeit Zeile 76), genau eine neue Zeile `| #701 …` mit den vier Spalten der Tabelle und ohne `|` im Text. „Code-Test“ nennt `test/e2e/e2e_support_test.dart` (vier Tests; Test 1 und 2 rot ohne die Änderung an `e2e_support.dart`, Test 3 und 4 Charakterisierung) und den Test in `gateway_invite_e2e_test.dart` mit der Wortfolge „deaktiviert, nicht getestet, kein Beleg“ samt Grund (`skip:`, Anweisung des Herausgebers, 2026-12-21) und dem Hinweis, dass er auch gegen `main` grün wäre und die sieben Bedingungen nicht schützt. „Lücke“ nennt den Pflichtteil `flutter analyze` und `flutter test`, `tool/e2e.sh` als „nicht ausgeführt“ (optional, kein Beleg), die Ausnahmen (STD-TEST-01 für Kriterien ohne eigenen Test, STD-TEST-04 für echte Zeit in `e2e_support_test.dart` und für das `skip:`), und was offen bleibt (Stufe 2: `@Timeout`, Test 5, #710, Zeile P-4; das Issue bleibt offen, `Refs #701`; werfende Bedingungen in anderen Dateien unverändert, Liste im Nachtrag zu E-36). „Plattform-Pflichtschritt“: keiner. Verweise auf AC-Nummern in der Zeile gelten nur AC-001 bis AC-011 dieses Runs.
  - Die Zeile „Stand“ (Zeile 3) beginnt weiterhin mit `Stand: 2026-12-15 (Eintrag #715, PR 2a)` und enthält weiterhin `2026-12-13` und `#715` (Wächter der Anforderungen zu #715, siehe AC-011); sie nennt hinter diesem Anfang genau einmal `2026-12-21 (Eintrag #701)`. Es gibt weiter genau eine Zeile, die mit `Stand:` beginnt, und genau eine Zeile, die mit `| #715` beginnt. Die Zeile P-4 und alle anderen Zeilen bleiben unverändert.

- **AC-010** – Nachtrag zu E-36 in `docs/ENTSCHEIDUNGEN.md` (T8)
  - Gegeben der Abschnitt „E-36 Testinfrastruktur“
  - Wenn die Änderung umgesetzt ist
  - Dann folgt auf den bestehenden Punkt (`tool/e2e.sh` startet …) genau ein weiterer Listenpunkt `- **Nachtrag (2026-12-21, Issue #701):** …` vor „## E-37“ (keine neue E-Nummer), in einer Zeile wie die anderen Nachträge. Er enthält die eindeutig nummerierten Punkte (1) bis (6) in dieser Reihenfolge, jede Nummer genau einmal; jede Klammerzahl (1) bis (6) kommt im Nachtrag genau einmal vor, Querverweise zwischen den Punkten schreiben die Nummer ohne Klammern („siehe Punkt 6“):
    (1) `E2e.until` und `E2e.untilAsync` warten standardmäßig höchstens `E2e.waitTimeout` (30 s) je Wartebedingung und je Aufruf, nicht je Test; einzelne Aufrufe setzen ein längeres `timeout:` (60 s in `gateway_contacts_e2e_test.dart` und `gateway_avatar_photo_e2e_test.dart`); danach `StateError('Zeitüberschreitung: <what>')`; die Frist wird zwischen den Abfragen geprüft, eine Bedingung, die selbst hängt, wird nicht abgebrochen.
    (2) Eine Bedingung, die selbst wirft, bricht sofort mit `StateError('Wartebedingung wirft (<what>): <Fehler>')` und dem ursprünglichen Stack ab; sie wird weder wiederholt noch verschluckt (vorher kam der rohe Fehler ohne den Namen an).
    (3) Neue und geänderte Wartebedingungen werden null-sicher (`?.`) geschrieben und auf die Seite gerichtet, die danach gelesen wird (Anlass: #682, #701); die sieben Bedingungen in `gateway_invite_e2e_test.dart` sind umgestellt; der E2E-Test zu „A weiß später als B“ ist eingecheckt, aber deaktiviert (siehe Punkt 6).
    (4) Bekannte werfende Bedingungen, die Stufe 1 nicht ändert, nach Datei und Muster (nicht nach Zeilennummer), mindestens: `mod.family!.member(…)!.displayName` in `gateway_registration_e2e_test.dart`; `firstWhere` auf `threads` in `gateway_contacts_e2e_test.dart` (Hilfsfunktion `idle` und „Weggang sichtbar, Senden frei“); `getEntry(…)!` in `gateway_cashbook_e2e_test.dart` („geschwärzte Datei gilt als fehlend“); `a.family!.member(…)!.request` in `pen-Test/tests/pt_invite_race_e2e_test.dart` („Link M gültig“); `_byBody` in `read_receipts_e2e_test.dart` (#682).
    (5) Die Testuhr des Test-Runners (Entscheidung Q-02): Standard 30 s je Test (`defaultTimeout`); sie läuft seit dem letzten `heartbeat()`, nicht seit dem Teststart, und wird nicht durch `E2e.until` zurückgesetzt, sondern durch abgeschlossene Wartepunkte (`expectLater`, Teardowns); ein 30-s-Hänger ohne Heartbeat trifft deshalb zuerst die Testuhr, und die Meldung nennt dann nicht die Wartebedingung. Beleg: `package:test_api` 0.7.14 (Eintrag in `pubspec.lock`), `lib/src/backend/invoker.dart`: `:333–338` (`heartbeat()` beginnt in `:333`; darin steht in `:338` `defaultTimeout = Duration(seconds: 30)`); `heartbeat()` wird aufgerufen in `:278` (`removeOutstandingCallback`), `:289` (`runTearDowns`) und `:310` (`_waitForOutstandingCallbacks`).
    (6) Der E2E-Test „#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)“ ist auf Anweisung des Herausgebers deaktiviert (`skip:`, Stand 2026-12-21); er läuft weder in `tool/e2e.sh` noch sonst, gilt als nicht getestet und liefert keinen Beleg, bis das `skip:` entfällt; das Verhalten von `E2e.until` und `E2e.untilAsync` belegen weiter die vier Tests in `test/e2e/e2e_support_test.dart`.
  - Der Nachtrag enthält keinen Satz zur Testgrenze von 3 Minuten und keine `@Timeout`-Aussage (Suche nach `Minuten`, `minutes`, `@Timeout` im Nachtrag ohne Treffer), keine der Freigabemarken aus `test/support/release_markers.dart` und keine Zeile, die mit `MARKE:` beginnt. Weicht der Quelltext von `test_api` 0.7.14 von den Zeilen in Punkt (5) ab (Gegenprobe am Pub-Cache, wo zugänglich, optional), werden die Zeilenangaben angepasst, nicht der Sinn von (5). `flutter test` bleibt grün (u. a. `test/architecture_contacts_test.dart`, `test/docs/testplan_1_56_test.dart`, `test/tool/removed_paths_state_test.dart`).

- **AC-011** – Umfangsgrenze, Wächter, keine Abschwächung
  - Gegeben der Diff des PRs gegen `main`
  - Wenn er geprüft wird
  - Dann sind nur diese Dateien geändert oder neu: `test/e2e/e2e_support.dart`, `test/e2e/gateway_invite_e2e_test.dart`, `test/e2e/e2e_support_test.dart`, `User E2E Test/Codetestplan_Offene_Issues.md`, `docs/ENTSCHEIDUNGEN.md` (zuzüglich der Artefakte unter `.quality/runs/`). Nichts unter `lib/`, `tool/`, `.github/`, `pen-Test/`, `pubspec.*`, `dart_test.yaml`, keine andere E2E-Datei, kein Scratch-Ordner unter `test/`. Kein neuer oder geänderter Text unter `test/` enthält eine der fünf Zeichenfolgen, die der Wächter aus #709 verbietet (`store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`; `test/tool/removed_paths_test.dart` ist grün). Die Wächter der Anforderungen zu #715 (`test/docs/storage_format_docs_test.dart`, Anforderung AC 029, und `test/docs/storage_domain_docs_test.dart`, Anforderung AC 092) bleiben grün. Kein bestehender Test wird gelöscht, abgeschwächt oder neu übersprungen: Übersprungen wird allein der neue Test T3 (AC-007), und im Dart-Quelltext unter `test/` gibt es im Diff genau eine neue `skip:`-Angabe (die Dokumente aus AC-009 und AC-010 und die Artefakte unter `.quality/runs/` enthalten das Wort `skip:` absichtlich und zählen hier nicht); keiner der vier Tests aus AC-008 ist übersprungen.

## Nicht-funktionale Anforderungen
- **Performance:** Datenmenge: 516 Aufrufe von `E2e.until`/`E2e.untilAsync`; Abfrageintervall 150 ms und Frist 30 s bleiben unverändert (höchstens etwa 201 Abfragen je Aufruf bei 30 s); der Helfer fügt je Abfrage nur einen `try`/`catch` hinzu, keinen zusätzlichen Wartepunkt. `e2e_support_test.dart`: jeder Test unter 2 s ohne Last, die ganze Datei unter 5 s (Tests 3 und 4 sowie die Fälle „dritter Aufruf“ warten zusammen etwa 1 bis 2 s). T3 läuft nicht und wird nicht gemessen; wird das `skip:` später entfernt, läuft er in Stufe 1 ohne eigenes `timeout:` unter der 30-s-Testuhr (Q-01), und die Messung gehört dann zu diesem späteren Schritt. Kein Lasttest, keine Limits oder Paginierung betroffen.
- **Sicherheit:** Reiner Testcode, keine Vertrauensgrenze der App berührt, keine Nutzertexte, keine neuen Abhängigkeiten. Die neue Fehlermeldung übernimmt den Text des ursprünglichen Fehlers; er erscheint nur in der Testausgabe, die Konten sind künstlich und lokal (Synapse in Docker). Keine Geheimnisse, Zugangsdaten oder echten Konten in neuen Dateien oder Dokumenten (CLAUDE.md, „Grenzen“). Kein Bedrohungsmodell nötig (Stufe medium).
- **Dokumentation:** Dartdoc an `E2e.waitTimeout`, `E2e.until`, `E2e.untilAsync` (STD-DOC-01, Dart-Form: Zweck, Frist, Fehlerfälle); Nachtrag zu E-36 (AC-010); Codetestplan (AC-009). Kein CHANGELOG im Projekt, kein README-Bedarf, kein l10n (keine Nutzertexte). Kommentare in den Tests erklären das Warum (STD-DOC-05), insbesondere die echte Wartezeit in `e2e_support_test.dart`, warum A's Sync angehalten wird und warum das `skip:` steht.
- **Qualität:** `flutter analyze` ohne Befund bei den Regeln des Projekts (`strict-casts`, `strict-raw-types`, `strict-inference`, `prefer_single_quotes`, `require_trailing_commas`, `unawaited_futures`, `avoid_dynamic_calls`, `directives_ordering`); die Null-check-Fehler in `e2e_support_test.dart` entstehen so, dass der Analyzer sie nicht als „immer fehlschlagend“ meldet (z. B. über eine Funktion, die `null` liefert). STD-CODE-06: kein leerer `catch`; der Fehler wird mit Text und ursprünglichem Stack weitergereicht.

## Teststrategie
| AC | Ebene | Wie belegt (alles ohne Docker) |
|---|---|---|
| AC-001, AC-002 | Unit | `test/e2e/e2e_support_test.dart`, Test 1 und 2: Negativfälle (werfende Bedingung, mit und ohne `what`, Stack, Dauer, wirft erst beim dritten Aufruf, anderer Fehlertyp, bei `untilAsync` auch synchroner Wurf ohne `async`); rot ohne T1 |
| AC-003 | Unit | Test 3, Grenzfall Zeitüberschreitung, beide Methoden, mit und ohne `what`; unverändertes Verhalten (schon ohne T1 grün) |
| AC-004 | Unit | Test 4, Erfolgsfall, beide Methoden (schon ohne T1 grün) |
| AC-005 | Review und Analyse | `flutter analyze` (alle Aufrufer übersetzen, `pen-Test/` ist nicht von der Analyse ausgenommen); Diff-Prüfung der Signaturen; Suche nach `Minuten`, `minutes`, `@Timeout`, `Duration(seconds: 30)` in `e2e_support.dart`; `flutter test` lädt alle `*_e2e_test.dart` |
| AC-006 | Review | `git diff` der Datei, Suche nach `E2e.until(.*family!`; kein Lauf nötig |
| AC-007 | Review und Analyse | Suche im Diff (Name, `skip:`-Text, genau ein neues `skip:` im Dart-Quelltext unter `test/`), Lesen des Aufbaus; `flutter analyze`; `flutter test test/e2e/gateway_invite_e2e_test.dart` ohne Fehler; **kein Lauf des Tests, kein Rot-/Grün-Beleg** |
| AC-008 | Unit | `flutter test test/e2e/e2e_support_test.dart` ohne Umgebungsvariablen (vier bestanden); Rot-Gegenprobe mit `e2e_support.dart` aus `main`; danach `flutter test` gesamt |
| AC-009 bis AC-011 | Review | Diff-Prüfung gegen die Kriterien; Prüfung der Zeilen aus AC-010 Punkt (5) am Pub-Cache, wo zugänglich (optional); `flutter test` (Dokumenttests und Wächter) grün |

Ausnahmen, die der Entwurf begründet: STD-TEST-01 (Test mit AC-ID im Namen) für AC-005, AC-006 und AC-008 bis AC-011 (Quelltext, Dokumente, Umfang oder Läufe des Testers); STD-TEST-02 für Test 3 und 4 (Charakterisierung) und für T3 (siehe AC-007); STD-TEST-04 für die echte Zeit in `e2e_support_test.dart` (Annahme A-02) und für das `skip:` an T3 (AC-007).

Nachweise (Definition of Done), vom Tester-Agenten mit Befehl und Ergebniszeile:
- `flutter analyze`: „No issues found“.
- `flutter test test/e2e/e2e_support_test.dart` ohne Umgebungsvariablen: vier bestanden, keiner übersprungen; Rot-Gegenprobe wie in AC-008.
- `flutter test test/e2e` ohne `FN_E2E`: vier bestanden, kein Fehler; die E2E-Tests sind wie bisher durch das Gruppen-`skip:` übersprungen, dazu T3 durch sein eigenes `skip:` (zur Kontrolle: die Zahl der Übersprungenen ist um genau 1 größer als auf `main`).
- `flutter test` vollständig grün (dauert etwa 13 bis 15 Minuten; als Hintergrundaufruf abkoppeln und abwarten). Übersprungen sind darin wie bisher die E2E-Tests und Tests, die `FN_VOD_LIB` brauchen; **neu** übersprungen ist nur T3, kein bestehender Test und keiner der vier Tests aus AC-008. Ist auf `main` @ 1629fe1b bereits ein Test rot, der nicht von diesem Run stammt, ist das ein Befund für den Herausgeber und kein Freibrief: Dann nennt der Tester beide Läufe, und „dieselben Tests rot wie auf `main`, keiner mehr“ gilt als Befund, nicht als bestanden.
- `tool/e2e.sh` (Docker, Synapse): **nicht ausgeführt**, optional und im Testplan so geführt; es ändert sich kein Matrix-Ablauf der App. Wird der Lauf trotzdem gemacht, nennt der Tester Ergebniszeile und Last (`uptime`); ein Rot dort in einem Test, den die Änderung nicht berührt (bekanntermaßen lastabhängig, M1 aus #710), wird einmal wiederholt und in #701 vermerkt. Kein Kriterium hängt davon ab.
- PR auf dem Arbeitsbranch ab aktuellem `main`, Text `Refs #701`; das Issue bleibt offen (Stufe 2 folgt nach #710).

## Erwartete Änderungsbereiche
- `test/e2e/e2e_support.dart`: `waitTimeout`, `until`, `untilAsync`, drei private Helfer (etwa +50 Zeilen mit Dartdoc).
- `test/e2e/gateway_invite_e2e_test.dart`: sieben geänderte Zeilen, ein neuer, deaktivierter Test (etwa +50 Zeilen).
- `test/e2e/e2e_support_test.dart`: neu, vier Tests (etwa 200 Zeilen mit Kommentaren).
- `User E2E Test/Codetestplan_Offene_Issues.md`: eine neue Tabellenzeile und die Zeile „Stand“.
- `docs/ENTSCHEIDUNGEN.md`: ein Nachtragspunkt in E-36.
- Zusammen 5 Dateien, etwa 300 bis 350 Zeilen, kein App-Code: Stufe medium (zentraler Test-Helfer mit 516 Aufrufern, geänderter Ausnahmetyp, Zustandslogik im E2E-Test, kein `lib/`, keine Sicherheits- oder Datenwirkung).

## Annahmen
- A-01: Die Testnamen der neuen Tests tragen „#701“ und die AC-ID (STD-TEST-01); der Name des T3-Tests bleibt wörtlich erhalten.
- A-02: `e2e_support_test.dart` nutzt echte Zeit mit großzügigen Schranken (250 ms bis 5 s). Ausnahme von STD-TEST-04, weil die Wartefunktion selbst zeitgebunden ist (Frist über `DateTime.now()`, das `fake_async` nicht ersetzt); `fake_async` steht nicht in `pubspec.yaml` und kommt nicht hinzu.
- A-03: `flutter test` findet die neue Datei ohne weitere Konfiguration (keine `dart_test.yaml`, `dart.yml` ruft `flutter test`); ihr Import von `e2e_support.dart` startet weder Synapse noch vodozemac (nur `E2e.init()` täte das). `tool/e2e.sh` ruft `flutter test test/e2e`, die Datei läuft dort mit.
- A-04: Das `addTearDown` in T3 schaltet A's Sync nur wieder ein, solange er noch angehalten ist; ein zweites `backgroundSync = true` nach dem Wiedereinschalten im Test kommt nicht vor, damit die Wirkung eines doppelten Setzens am Matrix-SDK nicht angenommen werden muss. Wegen des `skip:` ist die Wirkung nicht beobachtbar; sie ist Gegenstand des Reviews.
- A-05: Die Ergänzung der Zeile „Stand“ gehört zur Zeile für #701 (Vorgehen wie bei #709 und #744); der Anfang der Zeile bleibt, weil Wächter ihn prüfen.
- A-06: In diesem Run sind nur `flutter test` und `flutter analyze` ausführbar; `tool/e2e.sh` (Docker) wird nicht ausgeführt (Q-04).
- A-07: Das Datum des Nachtrags zu E-36 ist der Schreibtag 2026-12-21, wie der Eintrag in der Zeile „Stand“.
- A-08: Der Arbeitsbranch heißt `fix/701-e2e-until-wartebedingung` (so ausgecheckt); der Name ist Sache dessen, der den PR anlegt, und kein Kriterium.

## Offene Fragen
Offene Fragen: keine. Alle früheren Fragen sind entschieden.

- **Q-01** — beantwortet: T3 bekommt weder ein eigenes `timeout:` noch eine `@Timeout`-Annotation, und die 30-s-Testgrenze wird in diesem Run nicht geändert (Quelle: Lösung Fassung 2, Abschnitt 6, und Prüferhinweis „der neue Test läuft selbst unter der 30-s-Testuhr … ein Kandidat für M0 und M1“; eine längere Grenze würde M1 aus #710 verdecken); da T3 deaktiviert ist, wird keine Laufzeit gemessen. Eingearbeitet in: Umfang (Out of Scope), AC-007, Performance.
- **Q-02** — beantwortet: Der Nachtrag zu E-36 nennt die Testuhr „seit dem letzten Heartbeat“ als Punkt (5), mit den Zeilen aus `package:test_api` 0.7.14 (`invoker.dart`: `:333–338`, `:278`, `:289`, `:310`). Quelle der Zeilenangaben: Lösung zu #701, Fassung 1/2, Abschnitt 1.1 (`build/qg-input/issue-701.txt`), und die Angabe des Herausgebers vom 20.12.2026, er habe die Zeilen in der normalen Sitzung am Pub-Cache geprüft und alle Zeilen stimmten; festgehalten im Entwurf des Vorgänger-Runs (`.quality/runs/20261213-061106-701-stufe-1-e2euntil-nennt-werfende-wart/design.md`: Kopf „Überarbeitung vom 20.12.2026“, Punkt 1, und Abschnitt „Lösungsansatz“, Unterabschnitt „Ergebnis der Prüfungen aus dem Auftrag“, Punkt 1) und im `run.json` desselben Runs (`reopened`, Eintrag vom 20.12.2026). Es ist die Mitteilung des Herausgebers; kein Agent hat die Zeilen selbst am Pub-Cache gelesen (der Entwurf des Vorgänger-Runs nennt sie „vom Entwurf nicht selbst geprüft“, und in dieser Sitzung war der Lesezugriff auf `~/.pub-cache` nicht freigegeben); eine Gegenprobe des Testers ist optional. Version `0.7.14` steht in `pubspec.lock` (Eintrag `test_api`, Zeilen 948 bis 955). Eingearbeitet in: AC-010.
- **Q-03** — beantwortet: T3 wird eingecheckt und per `skip:` deaktiviert; der Text nennt `#701` und „Deaktiviert auf Anweisung des Herausgebers“; das `skip:` ist eine Ausnahme von STD-TEST-04 und im Entwurf zu begründen; die Rot-Gegenprobe mit Docker entfällt; Codetestplan (Zeile #701) und Nachtrag zu E-36 (Punkt (6)) nennen die Deaktivierung (Quelle: Auftrag des Orchestrators für diesen Run, Anweisung des Herausgebers vom 21.12.2026). Eingearbeitet in: AC-007, AC-009, AC-010, AC-011.
- **Q-04** — beantwortet: Kein Kriterium verlangt einen Docker-Lauf; `tool/e2e.sh` wird in diesem Run nicht ausgeführt und im Testplan als „nicht ausgeführt“ geführt, ein Lauf ist optional (Quelle: Auftrag des Orchestrators, headless nur `flutter test` und `flutter analyze`). Eingearbeitet in: Teststrategie (Nachweise), AC-009.

# Lösungsentwurf: #701 Stufe 1 – E2e.until nennt werfende Wartebedingungen, null-sichere Bedingungen in gateway_invite, Regressionstests
## Bezug
Anforderungen v1 (gesperrt, 12 AC), AC-001 … AC-012. Quelle der Lösung: Issue #701, Fassung 2 samt Hinweisen der Prüfer zu Fassung 1
und Nachtrag vom 11.12.2026 (`build/qg-input/issue-701.txt`). Stufe 1 = T1, T2, T3, T6 (Tests 1 bis 4), T7 (nur Zeile #701 und „Stand“),
T8 (ohne Satz zur Testgrenze von 3 Minuten, **mit** Punkt (5) von AC-011 nach Entscheidung des Herausgebers vom 20.12.2026). PR mit `Refs #701`; Arbeitsbranch im Baum: `fix/701-e2e-until-wartebedingung` (`.git/HEAD`), die Anforderungen nennen `fix/701-e2e-wartebedingungen` (Befund B-5).
Reiner Testcode: Kein `lib/`, kein `tool/`, kein `.github/`, kein `pubspec.*`.

**Stand am 21.12.2026 in einem Satz:** T1, T2, T3, T6, T7 und T8 sind im Baum und gestagt; T3 (der E2E-Test zu AC-007) ist per `skip:` deaktiviert, AC-007 und AC-008 sind damit **nicht ausgeführt und nicht getestet**.

**Überarbeitung vom 20.12.2026** (Phase design, vom Herausgeber per `qg design reopen` wieder geöffnet; zweite Fassung nach der Fix-Liste des Design-Gates; Kurzfassung). Entscheidungen des Herausgebers, verbindlich und als Daten übernommen:
1. **AC-011 Punkt (5) wird aufgenommen.** Beleg des Herausgebers am Pub-Cache `test_api` 0.7.14 (`pubspec.lock`), geprüft in der normalen Sitzung: `lib/src/backend/invoker.dart`, `defaultTimeout = Duration(seconds: 30)` in Zeile 338 innerhalb von `heartbeat()`
   (`heartbeat()` beginnt in Zeile 333); `heartbeat()` wird aufgerufen in Zeile 278 (`removeOutstandingCallback`), 289 (`runTearDowns`) und 310 (`_waitForOutstandingCallbacks`). Alle Zeilen aus AC-011 stimmen. Die Fassung des Nachtrags **mit** (5) ist die verbindliche Fassung (Dokumentationsplan, T8).
   Die frühere Abweichung von AC-011/Q-02 („ohne (5)“) entfällt. Der Dartdoc von `waitTimeout` bleibt unverändert (keine Minuten, kein `@Timeout`, AC-005).
2. **„Weg B“:** Damit die Tests vor dem Design-Gate rot sind, hatte der Herausgeber T1 (`test/e2e/e2e_support.dart`) und T2 (die sieben Bedingungen in `test/e2e/gateway_invite_e2e_test.dart`) aus dem Prüfstand genommen; gestagt waren nur `test/e2e/e2e_support_test.dart` und T3.
   Er hat T1 und T2 nach der Freigabe zur Implementierung **wortgetreu** nach Skizze T1 und Tabelle T2 eingespielt (Patch `build/qg-input/t1t2.patch`), weil der Implementierer unter `test/**` nichts ändern darf. Stand jetzt: siehe 21.12.2026.
3. **Rot-Beleg:** Im Baum ohne T1 waren `e2e_support_test.dart` Test 1 und 2 **rot**, Test 3 und 4 grün (Mitteilung des Herausgebers). Mit T1 im Baum sollen alle vier grün sein (Lauf des Testers, noch nicht ausgeführt).
   Der Rot-Beleg zu AC-001 und AC-002 liegt damit vor (rot ohne T1, grün mit T1); eine Ausnahme von STD-TEST-02 für diese beiden Tests ist nicht nötig.

**Abweichung des Herausgebers vom 21.12.2026** (Phase design, vom Herausgeber am 2026-12-21 per `qg design reopen` wieder geöffnet; Grund: T1 und T2 nach der Freigabe eingespielt, Weg B; Test AC-007 deaktiviert). Entscheidungen, verbindlich und als Daten übernommen:
1. **T3 ist deaktiviert.** Der E2E-Test „#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)“ in `test/e2e/gateway_invite_e2e_test.dart` trägt `skip: 'Deaktiviert auf Anweisung des Nutzers'`.
   **AC-007 und AC-008 gelten als „nicht ausgeführt, nicht getestet“ und zählen nicht als Beleg.**
2. **T1 und T2 sind im Baum:** vom Herausgeber eingespielt (Weg B) und gestagt. Sie werden nicht neu geschrieben; Skizze T1 und Tabelle T2 bleiben in diesem Entwurf unverändert.
3. **T7 und T8 sind im Baum:** vom Herausgeber nachgezogen und gestagt. T7 = `User E2E Test/Codetestplan_Offene_Issues.md` (Zeile #701 und Zeile „Stand“; sie beginnt weiter mit `Stand: 2026-12-15 (Eintrag #715, PR 2a)`, AC-092);
   T8 = `docs/ENTSCHEIDUNGEN.md` (Nachtrag zu E-36 samt Punkt (5)). Der Entwurf hat beide durch Lesen gegen den Entwurf und gegen Entscheidung 1 geprüft: Sie geben die Deaktivierung und „nicht getestet“ im Kern richtig wieder.
   Abweichungen vom Wortlaut des Entwurfs und zwei kleine Widersprüche stehen unter „Abgleich Baum und Entwurf“ (Befunde B-1 bis B-5, alle gering, keiner betrifft Code). Der Entwurf ändert an den Dateien nichts.

Stand des Index (`git diff --cached --stat`, vom Orchestrator am 2026-12-21 ausgeführt): `User E2E Test/Codetestplan_Offene_Issues.md` 3 +-, `docs/ENTSCHEIDUNGEN.md` 1 +, `test/e2e/e2e_support.dart` 61, `test/e2e/e2e_support_test.dart` 204 (neu), `test/e2e/gateway_invite_e2e_test.dart` 61; fünf Dateien.
Keine ungestagten Änderungen an diesen Dateien (auch das `git status` zu Beginn der Sitzung zeigt für alle fünf nur gestagte Änderungen: `M ` bzw. `A `). Der Implementierer ändert danach nichts mehr, sondern gleicht ab und meldet Abweichungen („Was der Implementierer tut“).

**Rahmen dieser Sitzung:** headless; Agenten führen höchstens `flutter test` und `flutter analyze` aus; `tool/e2e.sh` wird **nicht** ausgeführt (kein Docker-Lauf); kein Commit und kein Push durch Agenten.
Dem Entwurf standen nur Lesen, Suchen und Schreiben von `design.md` zur Verfügung: weder `git status` noch `git diff` noch `flutter test` noch `flutter analyze` wurden ausgeführt. Der Stand des Index ist die Angabe des Orchestrators; der Abgleich Baum und Entwurf beruht auf dem Lesen der Dateien im Arbeitsbaum (und von `.git/HEAD`).
Die Lauf-Ergebnisse zu `e2e_support_test.dart` (Test 1 und 2 rot ohne T1, Test 3 und 4 grün) sind die Mitteilung des Herausgebers vom 20.12.2026. Was ohne `tool/e2e.sh` nicht belegbar ist (AC-007, AC-008, der Lauf-Teil von AC-006), gilt als **nicht getestet** (siehe „Belegstand“).

**Basisstand: `main` @ `1629fe1b`** (#715 PR 2a und #686 sind gemergt). Alle Stellen unten sind nach Inhalt verankert, nicht nach Zeilennummer; Zeilennummern sind Fundstellen am Arbeitsbaum vom 21.12.2026 (gelesen und gesucht):
- `User E2E Test/Codetestplan_Offene_Issues.md` (gestagt, T7): Die Zeile `Stand:` (Zeile 3) beginnt mit
  `Stand: 2026-12-15 (Eintrag #715, PR 2a), 2026-12-19 (Eintrag #686), 2026-12-21 (Eintrag #701, E2E-Test deaktiviert), 2026-12-13 (Eintrag #715), 2026-12-13 (Eintrag #701), 2026-12-12 (Einträge #709, #744), 2026-12-04 …`.
  Gruppe A endet mit den Zeilen `| #709`, `| #744` (Zeile 76), `| #701` (77), `| #715` (78), `| #686` (79); es gibt genau eine Zeile `| #701` und genau eine Zeile `| #715`.
- `docs/ENTSCHEIDUNGEN.md` (gestagt, T8): `## E-36 Testinfrastruktur` (Zeile 217), der bestehende Punkt `tool/e2e.sh` startet … (218), der Nachtrag zu #701 als **ein** Listenpunkt (219), eine Leerzeile (220), `## E-37 …` (221).
- `pubspec.lock`: Eintrag `test_api`, Version `0.7.14`, Zeilen 948 bis 955 (bestätigt nur die Version für Punkt (5); AC-011 nennt dafür „Zeilen 924–931“, das ist am Stand `1629fe1b` überholt, der Nachtrag nennt keine Zeilen von `pubspec.lock`, nur den Eintrag).
- `test/e2e/e2e_support.dart` (gestagt, T1): `waitTimeout` (Zeile 137), `until` (147), `untilAsync` (164), `_checked` (174), `_checkedAsync` (183), `_conditionError` (195). `Duration(seconds: 30)` steht genau einmal (Zeile 137). Die Suche nach `Minuten`, `minutes`, `@Timeout` in der Datei hat keinen Treffer.
- `test/e2e/gateway_invite_e2e_test.dart` (gestagt, T2 und T3): Der neue Test (T3) steht in den Zeilen 63 bis 108, das `skip:` in Zeile 63. Die sieben Bedingungen der Tabelle unter T2 stehen im **neuen** Wortlaut `x.family?.member(y.userId!)?.request == …` in den Zeilen 48, 59, 60, 136, 177, 222 und 235 (Suche `E2e.until(.*family!` in der Datei: kein Treffer).
- Gestagt laut `git status` zu Beginn der Sitzung: genau die fünf Dateien oben (`M ` bzw. `A `, keine ungestagte Änderung), sonst nur Artefakte unter `.quality/runs/`. Kein Scratch-Ordner unter `test/` (Glob `test/e2e*/**`: nur die 17 Dateien in `test/e2e/`).
- Die Vorlagen unter `build/qg-input/` (`t1t2.patch`, `docs-701.patch`, `docs-701-final.patch`) sind erledigt; maßgeblich ist der Baum. Die Docs-Vorlage `docs-701-final.patch` kennt die Deaktivierung noch nicht (Suche nach „Deaktiviert“: kein Treffer; die Zeile „Stand“ der Vorlage hat nur `2026-12-13 (Eintrag #701)`): Die Deaktivierung kommt vom Herausgeber im Baum hinzu (Befunde B-3, B-4).
- Bestehende Aufrufer mit längerer Frist (für den Dartdoc und den Nachtrag zu E-36): fünf Aufrufe mit `timeout: const Duration(seconds: 60)`, drei in
  `gateway_contacts_e2e_test.dart` (u. a. „Weggang sichtbar, Senden frei“, „Senden nach dem Entfernen“) und zwei in `gateway_avatar_photo_e2e_test.dart`; in `test/e2e/` und `pen-Test/` gibt es keine andere Frist über `E2e.until*`.
- Weitere werfende Wartebedingung außerhalb von `test/e2e/` (für den Nachtrag zu E-36, Punkt (4)): `pen-Test/tests/pt_invite_race_e2e_test.dart`, Bedingung „Link M gültig“
  (`E2e.until(() => a.family!.member(m.userId!)!.request == RequestCheck.valid, what: 'Link M gültig')`, Zeile 108, am Dateistand erneut gefunden). Die übrigen `family!.member(…)!.request` im Projekt stehen in `expect` und `print`, nicht in einer Wartebedingung
  (Suche über alle `*.dart`: `pt_invite_race_e2e_test.dart` 96, 108, 131, 133; `gateway_family_e2e_test.dart` 343, 513; `gateway_registration_e2e_test.dart` 135; `gateway_security_e2e_test.dart` 201; nur 108 ist eine Wartebedingung).
  Im Projekt bleiben genau zwei Treffer der Form `E2e.until(…family!…)`: diese Zeile 108 und `gateway_registration_e2e_test.dart` Zeile 109 (`mod.family!.member(…)!.displayName`); beide stehen im Nachtrag, Punkt (4).
- Wächter für diese Dokumente: `test/docs/storage_format_docs_test.dart` (AC-029) und `test/docs/storage_domain_docs_test.dart` (AC-092), siehe T7.

## Lösungsansatz
**Kern.** `E2e.until` und `E2e.untilAsync` rufen die Bedingung nicht mehr ungeschützt auf, sondern über zwei private Helfer
(`_checked`, `_checkedAsync`). Wirft die Bedingung, gleich welcher Fehler (die Helfer fangen mit `catch (e, st)`, ohne `on`-Klausel), wird der Fehler sofort als `StateError('Wartebedingung wirft (<what>): <Fehler>')`
mit dem ursprünglichen Stack (`Error.throwWithStackTrace`) neu geworfen; der Text dafür kommt aus dem dritten privaten Helfer `_conditionError`.
Dadurch nennt jeder Abbruch durch eine werfende Bedingung
ihren Namen (Ursache M2 aus #701: heute kommt nur „Null check operator used on a null value“ ohne `what`). Die 30 s je Wartebedingung werden
zur benannten Konstante `E2e.waitTimeout` (Wert und Verhalten unverändert; sie ist die Standard-Frist, einzelne Aufrufe setzen mit `timeout:` weiterhin eine andere). Die sieben Bedingungen der Form
`x.family!.member(y.userId!)!.request == …` in `gateway_invite_e2e_test.dart` werden `x.family?.member(y.userId!)?.request == …`:
Hat der Sync von `x` den Anfragenden noch nicht gesehen, ist die Bedingung falsch und es wird weitergewartet (`null == Wert` ist
falsch), verlangt wird derselbe Endzustand wie zuvor. Zwei Arten von Tests sind dafür vorgesehen: vier Unit-Tests ohne Docker für den Helfer
(laufen in `flutter test` und in der CI) und ein E2E-Test, der die Lage „A weiß später als B“ durch angehaltenen Sync von A herstellt. **Der E2E-Test ist am 21.12.2026 deaktiviert** (`skip:`, Entscheidung des Herausgebers);
belegt ist die Änderung damit nur durch die vier Unit-Tests, `flutter analyze` und `flutter test`, nicht durch einen E2E-Lauf.
Der Nachtrag zu E-36 hält die Regeln fest (Punkte (1) bis (4)), nennt die davon unabhängige Testuhr des Test-Runners (Punkt (5), Beleg des Herausgebers) und vermerkt in einem Zusatzpunkt des Herausgebers, dass der E2E-Test deaktiviert ist (Befund B-2).

**Verworfene Alternativen.**
- *Eine werfende Bedingung wie „falsch“ behandeln (weiterwarten, `catch` leer).* Verschluckt Testfehler, ein echter Fehler würde erst nach 30 s
  als namenlose Zeitüberschreitung auftreten. Ausdrücklich außerhalb des Umfangs (Anforderungen, „Wiederholen oder Verschlucken“).
- *Nur Zeile 60 in `gateway_invite` umschreiben.* Belegt nötig ist nur diese Zeile; die sechs anderen sind dieselbe Form in derselben Datei
  und werden mit umgestellt (AC-006), damit die Datei einheitlich ist und ein Blick genügt.
- *Eigene Ausnahmeklasse mit `cause`-Feld statt `StateError`.* Sauberer für STD-CODE-06, aber die Anforderung legt `StateError` fest (AC-001,
  AC-002). Die Ursache bleibt über Text (`$e`) und ursprünglichen Stack erhalten.
- *`until` als dünne Hülle um `untilAsync`.* Ein Helfer weniger, aber jede Prüfung bekäme einen zusätzlichen asynchronen Schritt in 516
  Aufrufen; das Zeitverhalten der Synchronbedingungen änderte sich ohne Not.
- *`fake_async` statt echter Zeit.* `E2e.until` misst die Frist mit `DateTime.now()`; `fake_async` ersetzt Timer und die Uhr aus `package:clock`,
  nicht `DateTime.now()`. Eine deterministische Zeitsteuerung bräuchte eine Änderung des zentralen Helfers (Uhr einspeisen) und eine
  neue direkte Abhängigkeit (`fake_async` steht nur transitiv aus `flutter_test` in `pubspec.lock`, nicht in `pubspec.yaml`). Beides liegt außerhalb des
  Umfangs; deshalb echte Zeit mit großzügigen Schranken (Annahme A-02, Ausnahme von STD-TEST-04, im Kopf der Testdatei begründet).
- *Den Aufbau „A, B, C“ aus dem bestehenden Test in eine Hilfsfunktion ziehen und im neuen Test wiederverwenden.* Würde Zeilen des
  bestehenden Tests ändern; AC-006 erlaubt dort nur die sieben Bedingungen. Der Aufbau (etwa 16 Zeilen) steht deshalb im neuen Test noch
  einmal; eine spätere Zusammenführung ist ein eigener Schritt.
- *Das Teardown des neuen E2E-Tests unbedingt schreiben (ein zweites `backgroundSync = true` nach dem Wiedereinschalten im Test) und die Wirkung eines zweiten `true` am SDK belegen.* Der Beleg am Matrix-SDK ist für den Entwurf nicht erreichbar (Pub-Cache nicht lesbar; die Prüfung des Herausgebers betrifft nur `test_api`, nicht das Matrix-SDK);
  das bedingte Teardown, wie es im Test steht, macht die Annahme überflüssig (siehe „Ergebnis der Prüfungen“, Punkt 2).

### Ergebnis der Prüfungen aus dem Auftrag
Der Pub-Cache (`~/.pub-cache`) ist für diesen Entwurf nicht lesbar: Der Lesezugriff wurde in den Überarbeitungen vom 20.12.2026 nicht freigegeben (Grep auf `test_api-0.7.14/lib/src/backend/invoker.dart` abgelehnt) und am 21.12.2026 nicht erneut versucht; im Projekt liegt keine Kopie von `invoker.dart` oder `client.dart`.
Daher gilt für die beiden Punkte:

1. **Zeilen aus AC-011 (5), `package:test_api` 0.7.14, `lib/src/backend/invoker.dart`: Beleg des Herausgebers (20.12.2026), vom Entwurf nicht selbst geprüft.** Der Herausgeber hat die Stelle in der normalen Sitzung am Pub-Cache geprüft und meldet:
   `heartbeat()` beginnt in `:333`; darin steht in `:338` `defaultTimeout = Duration(seconds: 30)`; `heartbeat()` wird aufgerufen in `:278` (`removeOutstandingCallback`), `:289` (`runTearDowns`) und `:310` (`_waitForOutstandingCallbacks`). Alle Zeilen aus AC-011 stimmen.
   Der Entwurf übernimmt das als Daten und behauptet keine eigene Prüfung. Am Projekt bestätigt ist nur die Version: Der Eintrag `test_api` in `pubspec.lock` nennt `0.7.14` (Zeilen 948–955).
   **Entscheidung (Herausgeber, verbindlich): Punkt (5) gehört zum Nachtrag zu E-36.** Die Fassung mit (5) ist die verbindliche; AC-011 gilt in voller Fassung, die frühere Abweichung von Wortlaut und Q-02 („ohne Beleg entfällt (5)“, Orchestrator, Fix-Liste Runde 2, Punkt 6) entfällt, weil der Beleg jetzt vorliegt.
   Der Beleg ist so formuliert, dass er zur Angabe des Herausgebers passt: `heartbeat()` ab `:333`, `defaultTimeout` in `:338` innerhalb von `heartbeat()`; der Bereich `:333–338` bleibt als Angabe erhalten (er enthält Kopf und Zuweisung), die Klammer „(`defaultTimeout = …`)“ steht nicht mehr hinter dem ganzen Bereich.
   **Gegenprobe des Testers, erwünscht, aber keine Bedingung:** Wo der Pub-Cache zugänglich ist (normale Sitzung), kann der Tester die zwei lesenden Befehle unten ausführen und Befehl und Ausgabe nennen. Weicht die Ausgabe ab, meldet er das; ohne Zugriff bleibt die Prüfung des Herausgebers der Beleg
   (er gilt dann nicht als vom Tester belegt, aber auch nicht als offen).
2. **A-04 (`client.backgroundSync`, `abortSync`, mehrfaches Setzen auf `true`) im Matrix-SDK 14.2.0:** **nicht am SDK-Quelltext geprüft.** Indirekte Belege im
   Projekt: (a) Das Muster `backgroundSync = false; await abortSync(); …; backgroundSync = true;` steht schon im Test „Pen-Test F-01“ derselben Datei und in
   `pen-Test/tests/pt_invite_race_e2e_test.dart` und lief im Referenzlauf `+126` grün (Issue #701, 12.12.2026). (b) Die App ruft selbst `abortSync()` und danach
   `backgroundSync = true` (`SdkMatrixGateway.retrySync`). Beide Stellen haben **kein** Teardown; ein **zweites** `true` im `addTearDown` nach dem Wiedereinschalten im Test hat im Projekt keinen Beleg.
   **Entscheidung (Fix-Liste Runde 2, Punkt 6): Das Teardown des neuen Tests ist bedingt geschrieben**, sodass ein doppeltes `backgroundSync = true` nie vorkommt und die Annahme A-04 nicht mehr getragen werden muss
   (**erledigt, am Dateistand nachgesehen:** der Test enthält den Merker `syncPaused` und das bedingte `addTearDown`, Form unter T3, Stand der Testdateien unter „Betroffene Komponenten und Schnittstellen“). Begründung:
   - Es geht ohne Prüfung am SDK: Der Merker `syncPaused` hängt nur vom Ablauf des Tests ab.
   - AC-007 bleibt dem Inhalt nach erfüllt: Gefordert ist, dass ein `addTearDown` den Sync wieder einschaltet. Das bedingte Teardown tut das in dem einzigen Zustand, in dem es nötig ist (der Test bricht ab, solange der Sync angehalten ist,
     auch wenn schon `abortSync()` oder `d.requestToJoin(link)` fehlschlägt). Ist der Sync am Testende schon wieder an, hat der Test ihn selbst eingeschaltet; ein zweites Einschalten bewirkte nichts außer dem unbelegten Fall.
     Der Sync von A ist damit in jedem Ausgang wieder eingeschaltet, genau wie im Wortlaut gemeint.
   - Kosten: eine lokale Variable, zwei Zuweisungen und die Bedingung im `addTearDown` im neuen Test; kein Eingriff in bestehende Tests, kein `Future.delayed`, kein `timeout:` (Q-01).
   - Ein unbedingtes Teardown (der frühere Stand des Tests) hätte dem Tester einen Punkt „nicht belegt“ hinterlassen, den kein Agent schließen kann. Das bedingte Teardown vermeidet ihn. Der Tester prüft die Annahme nicht mehr; im Review von T3 prüft er nur, dass das Teardown bedingt ist.
   - Mit dem `skip:` an T3 (21.12.2026) läuft das Teardown nicht; die Form bleibt Gegenstand des Reviews, ihre Wirkung ist nicht beobachtbar.
3. **A-03 (`flutter test` findet die neue Datei, Import startet nichts):** Am Projekt belegt. Es gibt keine `dart_test.yaml` (Suche: keine Datei); `dart.yml` ruft
   `flutter test` ohne Filter (Schritt „Run tests“, Kommentar: E2E-Tests werden dort übersprungen); `tool/e2e.sh` ruft `flutter test test/e2e --concurrency=1 "$@"` und lädt die
   Datei dort mit. Der Dateiname `e2e_support_test.dart` endet auf `_test.dart` und passt nicht auf `*_e2e_test.dart`. Der Import von `e2e_support.dart` startet
   weder Synapse noch vodozemac (`E2e.init()` täte das und wird nicht gerufen; die statischen Felder sind träge).

Gegenprobe zu Punkt 1 (nur lesend, Version aus `pubspec.lock`; vom Tester wahlweise auszuführen, siehe oben):
```
sed -n '270,340p' "$HOME/.pub-cache/hosted/pub.dev/test_api-0.7.14/lib/src/backend/invoker.dart"
grep -n 'heartbeat()\|defaultTimeout' "$HOME/.pub-cache/hosted/pub.dev/test_api-0.7.14/lib/src/backend/invoker.dart"
```
Erwartet (Angabe des Herausgebers): Aufrufe von `heartbeat()` in den Zeilen 278, 289, 310; die Definition `heartbeat()` ab Zeile 333; `defaultTimeout = Duration(seconds: 30)` in Zeile 338. Weitere Treffer (z. B. Kommentare) sind möglich; verglichen werden nur diese fünf Stellen.

## Betroffene Komponenten und Schnittstellen

### Aufteilung und Ist-Stand
Stand im Baum vom 21.12.2026 (gelesen); „Index“ nach `git diff --cached --stat` laut Orchestrator.

| Datei | Stand im Baum | Index | Wer / Rest |
|---|---|---|---|
| `test/e2e/e2e_support.dart` | **T1 eingespielt** (Herausgeber, Weg B), gestagt; Zeile für Zeile gleich der Skizze unter T1 | 61 | nichts zu ändern; Abgleich gegen `git diff --cached` (Implementierer) |
| `test/e2e/gateway_invite_e2e_test.dart` | gestagt: **T2 eingespielt** (die sieben Zeilen im neuen Wortlaut, gleich der Tabelle unter T2) und **T3** (Zeilen 63 bis 108, bedingtes Teardown `syncPaused`), **T3 per `skip:` deaktiviert** (Zeile 63) | 61 (= 47 Zeilen T3 samt Leerzeile + 2 × 7 geänderte Zeilen) | nichts zu ändern; das `skip:` bleibt stehen (Entscheidung des Herausgebers) |
| `test/e2e/e2e_support_test.dart` (neu) | gestagt; Test-Autor, vier Tests zu AC-001 bis AC-004 (Fix-Listen Runde 1, 3 und 4 umgesetzt), ohne `skip` | 204 (neu) | nichts zu ändern |
| `User E2E Test/Codetestplan_Offene_Issues.md` | **T7 im Baum** (Herausgeber), gestagt: Zeile `| #701` und Zeile „Stand“; mit Deaktivierungsvermerk; Befunde B-1, B-3, B-4 | 3 +- | nichts zu ändern; Abweichungen melden |
| `docs/ENTSCHEIDUNGEN.md` | **T8 im Baum** (Herausgeber), gestagt: Nachtrag zu E-36 als ein Listenpunkt (Zeile 219), mit Zusatz zur Deaktivierung; Befunde B-2, B-4 | 1 + | nichts zu ändern; Abweichungen melden |

`pen-Test/tests/pt_invite_race_e2e_test.dart` wird nicht geändert, nur im Nachtrag zu E-36 genannt. Ein Scratch-Ordner unter `test/` für Rot-Gegenproben ist vor dem Code-Gate zu entfernen (AC-012); derzeit gibt es keinen.

### Zuständigkeit
1. **Herausgeber:** Er hat T1 und T2 (Weg B) eingespielt, T7 und T8 samt Deaktivierung nachgezogen und alle fünf Dateien gestagt. Weitere Änderungen an diesen Dateien (z. B. zu den Befunden B-1 bis B-4) liegen bei ihm; der Implementierer ändert unter `test/**` und in den Dokumenten nichts.
2. **Skizze T1 und Tabelle T2 sind festgeschrieben.** Sie werden in diesem Entwurf nicht geändert; der Baum entspricht ihnen (am Dateistand gelesen: die Zeilen von T1 und die sieben Zeilen von T2 gleich).
3. **Implementierer:** keine Änderung; Abgleich und Meldung (siehe unten). **Tester:** `flutter analyze`, `flutter test`, Verfahren für die Gegenproben (Schritte 1 bis 3 und 5); `tool/e2e.sh` und damit AC-007/AC-008 nicht in dieser Sitzung.

### Was der Implementierer tut
1. **Keine Änderung.** T1, T2, T3, T6, T7 und T8 sind im Baum und gestagt. Der Implementierer ändert keine Datei, stagt nichts (`git add` entfällt; nie `git add -A`), committet und pusht nicht (Rahmen dieser Sitzung). Er lässt das `skip:` an T3 stehen.
2. **Abgleich vor dem Code-Gate gegen `git diff --cached`; Abweichungen meldet er, statt sie anzupassen:**
   (a) `test/e2e/e2e_support.dart` gegenüber `main`: nur die Änderungen der Skizze unter T1;
   (b) `test/e2e/gateway_invite_e2e_test.dart` gegenüber `main`: der neue Test T3 (mit `skip:`) samt Leerzeile und genau die sieben Zeilen der Tabelle unter T2, sonst nichts;
   (c) `test/e2e/e2e_support_test.dart`: neu, vier Tests, unverändert;
   (d) `User E2E Test/Codetestplan_Offene_Issues.md` gegenüber `main`: genau die Zeile `| #701` (nach `| #744`) und die Zeile „Stand“ (Anfang unverändert), sonst nichts (Stat `3 +-`);
   (e) `docs/ENTSCHEIDUNGEN.md` gegenüber `main`: genau ein neuer Listenpunkt in E-36 vor `## E-37` (Stat `1 +`);
   (f) `git diff --cached --stat` und `git status`: nur die fünf Dateien aus AC-012 und Artefakte unter `.quality/runs/`, kein Scratch-Ordner unter `test/`.
   Die bekannten Befunde B-1 bis B-5 nennt er im Bericht mit; weicht der Diff darüber hinaus vom Entwurf ab, **meldet er es, statt es zu ändern**.
3. **Pflichtlauf `flutter test`** (ganze Suite, mit den Dokumentwächtern AC-029 und AC-092 und `test/tool/removed_paths_test.dart`) und `flutter analyze` (der Tester führt beide aus, der Implementierer mindestens `flutter test`); davor gezielt
   `flutter test test/e2e/e2e_support_test.dart` (vier bestanden erwartet, T1 ist im Baum) und `flutter test test/docs/storage_format_docs_test.dart test/docs/storage_domain_docs_test.dart test/tool/removed_paths_test.dart`.
   Befehl und Ergebniszeile werden genannt. Die ganze Suite braucht etwa 13 bis 15 Minuten; sie wird abgekoppelt gestartet und abgewartet. Mehr als diese beiden Befehle führt in dieser Sitzung niemand aus: `tool/e2e.sh` bleibt aus, AC-007 und AC-008 sind nicht getestet.
4. **Anker am dann aktuellen `main` erneut prüfen** (Zeilenanfang von „Stand“, Zeile `| #744`, Zeile vor `## E-37`) ist Sache dessen, der den PR anlegt (Herausgeber, normale Sitzung), damit der PR sauber rebased; PR mit `Refs #701`.
5. Keine weitere Datei, kein Eingriff in `lib/`, `tool/`, `.github/`, `pubspec.*`, `dart_test.yaml`.

### Abgleich Baum und Entwurf (21.12.2026, durch Lesen der Dateien; kein `git diff`, siehe „Rahmen“)
| Stelle | Vorgabe im Entwurf | Befund am Arbeitsbaum | Ergebnis |
|---|---|---|---|
| T1: `waitTimeout`, `until`, `untilAsync`, `_checked`, `_checkedAsync`, `_conditionError` | Skizze unter T1 | `e2e_support.dart` Zeilen 130 bis 195: Dartdoc, Signaturen, Rümpfe und Kommentare wortgleich zur Skizze (`waitTimeout` 137, `until` 147, `untilAsync` 164, `_checked` 174, `_checkedAsync` 183, `_conditionError` 195) | identisch |
| AC-005 an `e2e_support.dart` | `Duration(seconds: 30)` genau einmal; kein `Minuten`, `minutes`, `@Timeout` | genau ein Treffer für `Duration(seconds: 30)` (Zeile 137); kein Treffer für `Minuten`, `minutes`, `@Timeout` in der Datei (Treffer für `minutes` in `test/e2e/` nur in `gateway_cashbook_e2e_test.dart`, vorbestehend, nicht im Index) | erfüllt; `flutter analyze` und Übersetzung der Aufrufer prüft der Tester |
| T2: sieben Bedingungen | Tabelle unter T2 | Zeilen 48, 59, 60, 136, 177, 222, 235 mit `x.family?.member(y.userId!)?.request == …`, `what` und Wert wie in der Tabelle (alle sieben einzeln gelesen) | identisch |
| AC-006 Suche | `E2e.until(.*family!` ohne Treffer | in `gateway_invite_e2e_test.dart` kein Treffer; die übrigen `family!` der Datei stehen in `expect` (z. B. Zeilen 102, 121); im Projekt bleiben zwei Treffer außerhalb des Umfangs (`pen-Test/tests/pt_invite_race_e2e_test.dart` 108, `gateway_registration_e2e_test.dart` 109, beide im Nachtrag, Punkt (4)) | erfüllt |
| Zeilensumme `gateway_invite` | T3 und sieben Zeilen | Index 61 = 47 (Zeilen 63 bis 109, T3 samt Leerzeile) + 2 × 7 (sieben geänderte Zeilen); alte Zeilen 89, 130, 175, 188 aus `main` stehen jetzt in 136, 177, 222, 235 (Versatz 47) | stimmig |
| T3: neuer Test | Form unter T3, nach „Link eines Moderators …“ | Zeilen 63 bis 108: wörtlicher Name plus „(AC-007)“, **`skip: 'Deaktiviert auf Anweisung des Nutzers'` in Zeile 63**, `syncPaused`, bedingtes `addTearDown`, `expect(a.family!.member(d.userId!), isNull, reason: …)`, `backgroundSync = true; syncPaused = false;`, null-sichere Bedingung auf A; kein `Future.delayed`, kein `timeout:`, kein `@Timeout` (Suche in der Datei: kein Treffer); 9 `E2e.until` | identisch bis auf das `skip:` (Entscheidung 1) |
| Tests in `e2e_support_test.dart` | genau vier `test(`; Importe nur `flutter_test` und `e2e_support.dart`; kein `E2e.waitTimeout`, `skip`, Aufruf von `E2e.init` | vier Tests (Zeilen 96, 133, 173, 190) mit den Namen `#701 AC-001: …` bis `#701 AC-004: …`; Importe in den Zeilen 8 und 10; kein `waitTimeout`, kein `skip`; `E2e.init` steht nur im Kopfkommentar (Zeile 3, „kein E2e.init()“) | identisch |
| T7: Zeile `| #701` | Gruppe A, nach `| #744`, Wortlaut unter T7 | genau eine Zeile `| #701` (Zeile 77) zwischen `| #744` (76) und `| #715` (78); `| #686` (79) letzte Zeile der Gruppe; genau eine Zeile `| #715`; vier Spalten | erfüllt; Wortlaut mit zwei Zusätzen der Entscheidung 1 (**B-4**) und einem Widerspruch in Spalte „Lücke“ (**B-1**) |
| T7: Zeile „Stand“ | Einfügung `2026-12-13 (Eintrag #701), ` hinter `2026-12-13 (Eintrag #715), `; Anfang unverändert | Zeile 3 beginnt mit `Stand: 2026-12-15 (Eintrag #715, PR 2a), `; `2026-12-13 (Eintrag #701), ` steht hinter `2026-12-13 (Eintrag #715), `; **zusätzlich** `2026-12-21 (Eintrag #701, E2E-Test deaktiviert), ` hinter `2026-12-19 (Eintrag #686), ` | erfüllt; Zusatzeintrag **B-3** |
| T8: Nachtrag (1) bis (5) | verbindlicher Wortlaut unter T8 | Zeile 219: ein Listenpunkt, nach dem bestehenden Punkt (218), vor Leerzeile (220) und `## E-37` (221); (1), (2), (4) und (5) (Testuhr, samt Beleg-Satz mit `:333–338`, `:338`, `:278`, `:289`, `:310`, `0.7.14`) wortgleich; (3) endet abweichend; ein zweiter Satz beginnt ebenfalls mit „(5)“; Suche in der Zeile: Treffer für `heartbeat`, `defaultTimeout`, `test_api`, `invoker.dart`, `:278`, `:289`, `:310`; kein Treffer für `Minuten`, `minutes`, `@Timeout`, `3 Minuten`, `MARKE:` | erfüllt; Abweichung in (3) (**B-4**), doppelte Nummer (5) (**B-2**) |
| Wächter AC-029, AC-092 | `Stand:`-Zeile beginnt mit `Stand: 2026-12-15 (Eintrag #715, PR 2a)`, enthält `2026-12-13` und `#715`; genau eine Zeile `| #715` | Testquellen gelesen (`startsWith`, `contains`): erfüllt (Anfang unverändert, `2026-12-13` und `#715` vorhanden, eine Zeile `| #715`) | erfüllt nach Lesen; Lauf im Pflichtlauf `flutter test` |
| Wächter #709 | keine der fünf verbotenen Zeichenfolgen unter `test/` | Suche in `test/e2e/`: kein Treffer | erfüllt |
| Scratch, Umfang | nur fünf Dateien | Glob `test/e2e*/**`: 17 Dateien in `test/e2e/`, kein Scratch-Ordner; Index laut Orchestrator: fünf Dateien | erfüllt |
| Branch | `fix/701-e2e-wartebedingungen` (Anforderungen, Auftragszeile) | `.git/HEAD`: `refs/heads/fix/701-e2e-until-wartebedingung` | **B-5** |

**Befunde (alle gering, keiner betrifft Code; der Entwurf ändert die Dateien nicht, Entscheidung beim Herausgeber):**
- **B-1 (Codetestplan, Zeile `| #701`, Spalte „Lücke“):** Der Satz „… belegt per Review bzw. Tester-Lauf: AC-005, AC-006, **AC-008**, AC-009, AC-010 bis AC-012“ führt AC-008 weiter als belegt; AC-008 ist nicht ausgeführt und nicht getestet (Entscheidung 1). Die Spalte „Code-Test“ der Zeile sagt es richtig („gilt als nicht getestet und zählt nicht als Beleg“, mit dem Hinweis, dass die folgenden Angaben den Entwurf des Tests beschreiben). Empfehlung: AC-008 in „Lücke“ streichen oder mit „(nicht ausgeführt)“ versehen.
- **B-2 (ENTSCHEIDUNGEN, Nachtrag zu E-36):** Die Nummer „(5)“ kommt zweimal vor (Testuhr, danach die Deaktivierung des E2E-Tests). AC-011 und dieser Entwurf kennen (1) bis (5) mit (5) = Testuhr; die Reihenfolge der Punkte ist dadurch uneindeutig. Empfehlung: den zweiten Punkt „(6)“ nennen. Inhaltlich ist der Zusatz richtig: Er sagt, dass der Test auf Anweisung des Nutzers deaktiviert ist (`skip:`, Stand 2026-12-21), weder in `tool/e2e.sh` noch sonst läuft, und dass das Verhalten von `E2e.until` und `E2e.untilAsync` weiter die vier Tests in `e2e_support_test.dart` belegen; „nicht getestet“ steht dort nicht wörtlich, folgt aber aus „läuft weder … noch sonst“.
- **B-3 (Codetestplan, Zeile „Stand“):** Die Zeile trägt zwei Einträge zu #701 (`2026-12-21 (Eintrag #701, E2E-Test deaktiviert)` und `2026-12-13 (Eintrag #701)`). AC-010 verlangt „2026-12-13 (Eintrag #701)“ (vorhanden); der Eintrag vom 2026-12-21 ist ein Zusatz und verletzt weder AC-010 noch die Wächter (Anfang unverändert, `2026-12-13` und `#715` bleiben enthalten). Er weicht vom Wortlaut unter T7 ab („Einfügung nur `2026-12-13 (Eintrag #701), `“); die Reihenfolge der Daten ist ohnehin nicht fortlaufend (2026-12-19 steht vor 2026-12-13).
- **B-4 (gewollte Wortlautabweichungen als Folge der Deaktivierung, kein Widerspruch):** Codetestplan, Spalte „Code-Test“: eingefügter Fettsatz „**Deaktiviert (`skip:`, auf Anweisung des Nutzers, 2026-12-21): nicht ausführbar, gilt als nicht getestet und zählt nicht als Beleg; die folgenden Angaben beschreiben den Entwurf des Tests.**“; Spalte „Lücke“: „(Matrix-Ablauf; der neue Test ist übersprungen, solange das `skip:` steht)“ statt „(… der neue Test läuft unter der 30-s-Testuhr, Laufzeit im PR)“.
  Nachtrag zu E-36, Punkt (3): „… sind die sieben Bedingungen … umgestellt; ein E2E-Test, der den Sync von A anhält, damit A später als B weiß, ist als Entwurf eingecheckt, aber deaktiviert, siehe unten)“ statt „… umgestellt, und ein E2E-Test hält dort den Sync von A an, damit A später als B weiß)“.
  Beide Fassungen geben Entscheidung 1 richtig wieder (Test deaktiviert, kein Beleg) und erfüllen AC-010 und AC-011 weiter.
- **B-5 (Branch):** Der Arbeitsbranch heißt `fix/701-e2e-until-wartebedingung`; die Anforderungen („PR auf Branch `fix/701-e2e-wartebedingungen` ab aktuellem `main`“) und die Auftragszeile nennen `fix/701-e2e-wartebedingungen`. Kein Inhalt betroffen; der Branch-Name ist Sache dessen, der den PR anlegt (Herausgeber). Der Entwurf legt keinen Namen fest.

Sonst keine Abweichung: T1, T2, T3 (bis auf `skip:`), die vier Tests, T7 und T8 entsprechen dem Entwurf.

**Stand der Testdateien** (am Dateistand nachgesehen; Tests vom Test-Autor geschrieben, vom Entwurf nicht verändert; Befund der Durchsicht gegen die AC und gegen die Fix-Listen):
- `e2e_support_test.dart`: vier Tests mit den Namen `#701 AC-001: …` bis `#701 AC-004: …` (STD-TEST-01); jeder Aufruf bekommt eine ausdrückliche Frist. In den Tests 1, 2 und 4 ist es `timeout: _guard` (5 s), damit ein
  Rückfall „weiterwarten statt abbrechen“ nach 5 s mit `Zeitüberschreitung` und einer lesbaren Fehlermeldung endet statt an der 30-s-Testuhr; Test 3 setzt die Fristen 300 ms und 100 ms selbst (siehe unten). Die Null-check-Fehler kommen
  aus `_lookup('fehlt')!` (Funktion liefert `null`, der Analyzer meldet nichts); nur die Teilfälle `W1c` und `W2d` werfen stattdessen `StateError('Keine Daten')` (Fix-Liste Runde 4 unten). Der Stack wird auf den Namen der Bedingung geprüft (`_syncConditionThrows`,
  `_asyncConditionThrows`), nicht nur auf den Dateinamen; Test 3 prüft beide Methoden mit `what` (300 ms, Untergrenze 250 ms, Obergrenze 5 s) und ohne `what` (100 ms,
  Untergrenze 90 ms – AC-003 legt für den Fall ohne `what` keine Frist fest); Test 4 zählt Aufrufe (`++syncCalls >= 3` bei `until`, `++asyncCalls >= 3` bei `untilAsync`; erwartet werden mindestens drei Aufrufe).
  Importiert nur `flutter_test` und `e2e_support.dart`, übersetzt also auch gegen den Stand ohne T1 (AC-009; so steht es im Baum). Konform mit AC-001 bis AC-004 und AC-009.
  Erwartete Laufzeit der Datei einschließlich der unten genannten Ergänzungen (Fix-Listen Runde 1, 3 und 4) etwa 2,2 s ohne Last; die Teilfälle `W1c` und `W2d` werfen sofort und ändern sie nicht.
- `gateway_invite_e2e_test.dart`: neuer Test mit dem wörtlichen Namen aus der Lösung plus „(AC-007)“, **mit `skip: 'Deaktiviert auf Anweisung des Nutzers'`**; Aufbau wie der bestehende Test (A gründet, B zweiter Moderator, C verbraucht den Link);
  D meldet sich **vor** dem Anhalten an (nur die Anfrage soll an A vorbeigehen); danach `final client = a.sdkClient!;`, `var syncPaused = false;`, das **bedingte** Teardown
  `addTearDown(() { if (syncPaused) client.backgroundSync = true; })`, `syncPaused = true;`, `client.backgroundSync = false;`, `await abortSync()`, `d.requestToJoin(link)`; zwei null-sichere Wartebedingungen auf B;
  `expect(a.family!.member(d.userId!), isNull, reason: …)`; `backgroundSync = true` ohne Warten, unmittelbar danach `syncPaused = false;`; null-sichere Wartebedingung auf A. Das Teardown schaltet den Sync also nur ein, solange er noch angehalten ist;
  ein zweites `backgroundSync = true` kommt nie vor. Kein `Future.delayed`, kein eigenes `timeout:`, keine `@Timeout`-Annotation (Q-01). Der Inhalt entspricht AC-007; **belegt ist AC-007 nicht, weil der Test deaktiviert ist.** Die sieben Zeilen von T2 stehen im neuen Wortlaut (T2 ist im Baum).
- **Fix-Liste Runde 1 an den Test-Autor: erledigt.** Die drei Punkte stehen in `test/e2e/e2e_support_test.dart` (am Dateistand nachgesehen; weiterhin genau vier `test(`):
  1. *Kopfkommentar zu `fake_async` (STD-DOC-05):* Er sagt jetzt, dass `E2e.until` die Frist mit `DateTime.now()` misst, `fake_async` diese Uhr nicht ersetzt (nur Timer, Mikrotasks und die Uhr aus `package:clock`),
     eine gesteuerte Zeit also eine Änderung des Helfers bräuchte, und dass `fake_async` nicht in `pubspec.yaml` steht, sondern nur transitiv über `flutter_test` in `pubspec.lock`.
  2. *Enge Präfixprüfung (AC-001, „ohne doppeltes Leerzeichen“):* `_expectReportedWithName` prüft die Meldung mit dem Muster `^<Präfix>\S[\s\S]*$` (Präfix mit `RegExp.escape`), also bis zum ersten Zeichen des Originaltextes;
     ein zweites Leerzeichen nach dem Doppelpunkt fiele auf.
  3. *Fall „wirft erst beim dritten Aufruf“ in Test 1 und Test 2* (je ein weiterer Aufruf mit `timeout: _guard` und `what` `W1b` beziehungsweise `W2b`, kein fünfter Test): Die Bedingung liefert zweimal `false`, der dritte Aufruf wirft
     über `_syncConditionThrows` beziehungsweise `_asyncConditionThrows`. Erwartet: `StateError` mit Namen, ursprünglicher Stack, Abbruch unter 2 s (etwa 0,3 s) und `expect(calls, 3)`. Zweck: Der Fall trennt einen Helfer, der die Bedingung
     in jeder Runde schützt, von einem, der nur den ersten Aufruf schützt oder nur vor der Schleife prüft. Ohne T1 bleibt auch dieser Fall rot (`TypeError`).
- **Fix-Liste Runde 3 an den Test-Autor (Teilfall `W2c`): erledigt, am Dateistand nachgesehen** (weiterhin genau vier `test(`). Test 2 (`#701 AC-002: …`) hat einen vierten Aufruf mit `what: 'W2c'`
  und der Bedingung `() => Future<bool>.value(_syncConditionThrows())`: eine Bedingung **ohne** `async`, die schon beim Aufruf synchron wirft, noch bevor sie ein `Future` liefert. Erwartet wie bei den anderen Fällen: `StateError`
  `Wartebedingung wirft (W2c): …Null check operator…`, ursprünglicher Stack mit `_syncConditionThrows`, Abbruch unter 2 s. Zweck: Der Fall trennt ein `_checkedAsync`, das `cond()` **innerhalb** des `try` aufruft, von einem, das `cond()`
  außerhalb des `try` aufriefe; die `async`-Fälle (`W2`, `W2b`) fängt auch ein solcher Helfer ab, weil der Fehler dort erst im `Future` steckt. Ohne T1 rot (`TypeError`). Die Laufzeit ändert sich nicht (der Wurf ist sofort).
- **Fix-Liste Runde 4 an den Test-Autor (Teilfälle `W1c` und `W2d`, Parameter für den Originaltext; STD-TEST-03, MINOR-Folge): umgesetzt** (weiterhin genau vier `test(`, kein fünfter Test).
  1. `_expectReportedWithName` hat einen weiteren benannten Parameter für den erwarteten Originaltext der Bedingung; die Meldung muss nach dem Präfix diesen Text enthalten.
  2. Test 1 (`#701 AC-001: …`) hat einen weiteren Aufruf mit `what: 'W1c'`, dessen Bedingung **synchron** `StateError('Keine Daten')` wirft (kein `TypeError`). Test 2 (`#701 AC-002: …`) hat einen weiteren Aufruf mit `what: 'W2d'`,
     dessen Bedingung als **`async`-Bedingung** `StateError('Keine Daten')` wirft. Beide Aufrufe haben wie die übrigen Fälle eine ausdrückliche Frist (`timeout: _guard`).
  3. Erwartet jeweils: `StateError` mit der Meldung `Wartebedingung wirft (W1c): …` beziehungsweise `Wartebedingung wirft (W2d): …`, die den Originaltext `Keine Daten` enthält (`toString()` des `StateError` liefert `Bad state: Keine Daten`), und Abbruch unter 2 s (sofort).
  Zweck: Alle Fälle davor werfen einen `TypeError` (Null-check). Ein `on TypeError catch` im Helfer bestünde sie; einen `StateError` reichte es roh und ohne den Namen der Wartebedingung durch. Die beiden Teilfälle trennen das verlangte `catch (e, st)` ohne `on`-Klausel
  (T1, verbindlich) von einem zu engen `on TypeError catch`. Ohne T1 rot: Der rohe `StateError('Keine Daten')` kommt ohne `Wartebedingung wirft (…)` an, die Prüfung des Präfixes schlägt fehl (hier kein `TypeError`). Die Laufzeit ändert sich nicht (der Wurf ist sofort).
- **Änderung am Test (Fix-Liste Runde 2, Punkt 6): erledigt, am Dateistand nachgesehen** (der Test-Autor hat sie vorgenommen; der Implementierer nimmt keine vor). In `gateway_invite_e2e_test.dart`, im neuen Test „#701: A sieht die zweite Anfrage später als B; …“ (nach Inhalt: der Block von
  `final client = a.sdkClient!;` bis `client.backgroundSync = true;` samt `syncPaused = false;`, kurz vor der letzten Wartebedingung „A sieht den verbrauchten Link ebenso“) steht genau dies (Wortlaut unter T3):
  1. Vor `client.backgroundSync = false;` stehen `var syncPaused = false;`, danach `addTearDown(() { if (syncPaused) client.backgroundSync = true; });` und `syncPaused = true;`; die frühere Zeile `addTearDown(() => client.backgroundSync = true);` ist entfallen.
  2. Unmittelbar nach dem Wiedereinschalten im Test (`client.backgroundSync = true;`, noch vor der letzten Wartebedingung) steht `syncPaused = false;`.
  3. Der Kommentar vor `final client = a.sdkClient!;` nennt genau, wann das Teardown einschaltet: nur solange der Sync noch angehalten ist (Abbruch zwischen Anhalten und Wiedereinschalten); danach tut es nichts,
     damit nie zweimal eingeschaltet wird (die Wirkung eines zweiten `true` ist am SDK nicht belegt). Ein zweiter Absatz begründet die Reihenfolge des Merkers: vor dem Anhalten gesetzt (scheitert `abortSync()`, wirkt das Teardown trotzdem), erst nach dem Wiedereinschalten gelöscht
     (wirft das Setzen, versucht das Teardown es noch einmal).
  Sonst unverändert (am Dateistand nachgesehen): gleicher Ablauf, gleiche Namen, gleiche Bedingungen, kein `Future.delayed`, kein `timeout:`; hinzugekommen ist allein das `skip:` des Herausgebers (21.12.2026).

### T1: `test/e2e/e2e_support.dart` (nach Inhalt: Klasse `E2e`, Methoden `until` und `untilAsync`) – vom Herausgeber eingespielt (Weg B), im Baum und gestagt; der Baum entspricht der Skizze Zeile für Zeile
Öffentliche Schnittstelle (alle Aufrufer übersetzen ohne Änderung; Parameter und Rückgabetyp unverändert, nur der Default von `timeout` ist jetzt eine Konstante). Die Skizze ist die verbindliche Vorgabe (sie war die Vorlage des Patches des Herausgebers) und bleibt unverändert:

```dart
  /// Standard-Frist je Wartebedingung für [until] und [untilAsync]: 30 s je Aufruf, nicht je Test; einzelne Aufrufe setzen mit `timeout:` eine andere Frist.
  ///
  /// Ist die Bedingung danach nicht wahr, endet der Aufruf mit `StateError('Zeitüberschreitung: <what>')`. Wirft die Bedingung
  /// selbst, endet er sofort mit `StateError('Wartebedingung wirft (<what>): <Fehler>')`. Die Frist wird zwischen den Abfragen geprüft:
  /// Eine Bedingung, die selbst hängt, wird nicht abgebrochen (Verhalten unverändert).
  ///
  /// Die Testgrenze des Test-Runners gilt unabhängig von dieser Frist; hat der Test keine eigene Testgrenze, kann sie vor dieser Frist greifen.
  static const Duration waitTimeout = Duration(seconds: 30);

  /// Wartet, bis [cond] wahr ist (Sync läuft im Hintergrund), höchstens [timeout] (Standard: [waitTimeout]).
  ///
  /// [cond] wird sofort und danach alle 150 ms geprüft. [what] nennt die Wartebedingung in den Fehlermeldungen. Fehlerfälle:
  /// - Zeitüberschreitung: `StateError('Zeitüberschreitung: <what>')`, ohne [what] `StateError('Zeitüberschreitung')`.
  /// - [cond] wirft selbst: sofort `StateError('Wartebedingung wirft (<what>): <Fehler>')`, ohne [what]
  ///   `StateError('Wartebedingung wirft: <Fehler>')`, mit dem ursprünglichen Stack der Bedingung. Es wird weder weitergewartet noch der Fehler
  ///   verschluckt. Wer auf einen noch nicht synchronisierten Zustand wartet, schreibt die Bedingung deshalb null-sicher (`x?.y == z`
  ///   statt `x!.y == z`), sonst bricht der Test ab, statt zu warten.
  static Future<void> until(bool Function() cond, {Duration timeout = waitTimeout, String? what}) async {
    final end = DateTime.now().add(timeout);
    while (!_checked(cond, what)) {
      if (DateTime.now().isAfter(end)) throw StateError('Zeitüberschreitung${what == null ? '' : ': $what'}');
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// [until] für eine Bedingung, die erst den Server oder die Ablage fragen muss. Frist (Standard: [waitTimeout]) und Abfrageintervall (150 ms)
  /// wie bei [until]. Fehlerfälle, beide als `StateError`:
  /// - Zeitüberschreitung: `StateError('Zeitüberschreitung: <what>')`, ohne [what] `StateError('Zeitüberschreitung')`.
  /// - [cond] wirft oder ihr `Future` endet mit einem Fehler: sofort `StateError('Wartebedingung wirft (<what>): <Fehler>')`, ohne [what]
  ///   `StateError('Wartebedingung wirft: <Fehler>')`, mit dem ursprünglichen Stack der Bedingung. Das gilt auch für eine Bedingung ohne `async`,
  ///   die schon beim Aufruf synchron wirft. Es wird weder weitergewartet noch der Fehler verschluckt.
  ///
  /// Die Frist wird zwischen zwei Abfragen geprüft: Ein `Future` der Bedingung, das selbst nicht endet, wird nicht abgebrochen und hält
  /// den Aufruf über die Frist hinaus fest (Verhalten unverändert).
  static Future<void> untilAsync(Future<bool> Function() cond, {Duration timeout = waitTimeout, String? what}) async {
    final end = DateTime.now().add(timeout);
    while (!await _checkedAsync(cond, what)) {
      if (DateTime.now().isAfter(end)) throw StateError('Zeitüberschreitung${what == null ? '' : ': $what'}');
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// Ruft [cond] einmal auf. Wirft sie, gleich welchen Fehler, endet der Aufruf sofort mit dem benannten Fehler und dem ursprünglichen Stack
  /// (statt den rohen Fehler ohne Namen der Wartebedingung durchzureichen).
  static bool _checked(bool Function() cond, String? what) {
    try {
      return cond();
    } catch (e, st) {
      Error.throwWithStackTrace(_conditionError(e, what), st);
    }
  }

  /// Wie [_checked] für eine asynchrone Bedingung.
  static Future<bool> _checkedAsync(Future<bool> Function() cond, String? what) async {
    try {
      // `cond()` und `await` stehen beide im `try`: Eine Bedingung ohne `async` kann schon beim Aufruf synchron werfen (noch vor dem `Future`),
      // und ein Fehler im `Future` entkäme ohne `await` dem `catch`.
      return await cond();
    } catch (e, st) {
      Error.throwWithStackTrace(_conditionError(e, what), st);
    }
  }

  /// Baut den benannten Fehler für eine werfende Bedingung (nur der Text; geworfen wird in [_checked] und [_checkedAsync],
  /// damit der ursprüngliche Stack erhalten bleibt).
  static StateError _conditionError(Object error, String? what) => StateError('Wartebedingung wirft${what == null ? '' : ' ($what)'}: $error');
```

- Die Prüfreihenfolge bleibt: erst `cond()`, dann Frist, dann 150 ms warten. Die erste Prüfung läuft ohne Verzögerung, der Abbruch einer werfenden Bedingung beim ersten Aufruf also sofort (AC-001/002: unter 2 s); wirft sie erst später, endet der Aufruf bei dieser Prüfung, ohne die Bedingung noch einmal aufzurufen.
- **`_checkedAsync` ruft `cond()` innerhalb des `try` auf (verbindlich, so festgeschrieben).** Das deckt drei Fälle mit einer Form: (a) die Bedingung ist `async` und endet mit einem Fehler (`await` im `try`), (b) die Bedingung liefert ein fehlgeschlagenes `Future`, (c) die Bedingung ist keine `async`-Funktion und wirft schon
  beim Aufruf synchron (z. B. `() => Future<bool>.value(_syncConditionThrows())`). Niemand verschiebt `cond()` oder das `await` aus dem `try`. Fall (c) belegt Test 2 mit dem Teilfall `W2c`; er ist ohne diese Form rot.
- **`_checked` und `_checkedAsync` fangen mit `catch (e, st)` jeden Fehler (verbindlich, so festgeschrieben): keine `on`-Klausel, also auch kein `on TypeError`, `on Error` oder `on Exception`.** Die Bedingungen der E2E-Tests werfen in der Praxis `TypeError` (Null-check), aber auch `StateError`
  und `GatewayException`; ein engerer Fang ließe jeden anderen Fehler roh und ohne den Namen der Wartebedingung durch. Der Fang wird nicht verengt. Belegt durch die Teilfälle `W1c` (Test 1, synchron) und `W2d` (Test 2, `async`-Bedingung), die `StateError('Keine Daten')` werfen; mit einem
  `on TypeError catch` sind beide rot.
- Meldungsformat: mit `what` `Wartebedingung wirft (W1): Null check operator used on a null value`; ohne `what` `Wartebedingung wirft: …` (kein leeres `()`, kein zweites Leerzeichen).
  Der Text des Originals ist `$error` (was `toString()` liefert, bei einem `StateError` also `Bad state: Keine Daten`); der Typ steht nicht eigens in der Meldung (der ursprüngliche Stack zeigt die Stelle).
- Lint: keine Verletzung der Regeln des Projekts (`strict-casts`, `strict-inference`, `prefer_single_quotes`, `require_trailing_commas`, `unawaited_futures`, `avoid_dynamic_calls`).
  `Error.throwWithStackTrace` hat den Rückgabetyp `Never`; der Analyzer meldet bei beiden `catch`-Zweigen keinen fehlenden Rückgabewert (die Form ist in der Kopie des Issue-Autors mit `flutter analyze` ohne Befund erprobt). `flutter analyze` am Baum: Pflichtlauf des Testers, vom Entwurf nicht ausgeführt.
  Die Konstante `waitTimeout` steht vor den Methoden, die sie als Default nutzen.
- STD-CODE-05: Der Hilfsname `_conditionError` sagt, was die Funktion tut (sie baut einen Fehler); `_checked`/`_checkedAsync` prüfen und werfen. Ein Name wie `_throwing` wäre irreführend, weil die Funktion nicht wirft.
- AC-005: Der Quelltext von `e2e_support.dart` enthält weder „Minuten“, „minutes“ noch „@Timeout“, und kein Kommentar spricht von einer Grenze je Testdatei. Das Literal `Duration(seconds: 30)` steht genau einmal (an `waitTimeout`, Zeile 137; am Baum am 21.12.2026 gesucht; `flutter analyze` macht der Tester).
  Der Dartdoc nennt `waitTimeout` die Standard-Frist (nicht „Höchstdauer“), weil fünf bestehende Aufrufer mit `timeout: const Duration(seconds: 60)` eine längere Frist setzen.
  Der Dartdoc von `untilAsync` nennt beide `StateError`-Formen (`Zeitüberschreitung: <what>`, `Wartebedingung wirft (<what>): <Fehler>`) ausdrücklich, statt nur auf `until` zu verweisen.
  Der letzte Satz im Dartdoc von `waitTimeout` **bleibt unverändert** (Entscheidung des Herausgebers) und bleibt bewusst neutral (STD-DOC-05): Er sagt nur, dass die Testgrenze des Test-Runners unabhängig von der Frist gilt und ohne eigene Testgrenze am Test vor dieser Frist greifen kann.
  Er nennt weder einen Minuten- noch einen Sekundenwert der Testgrenze, keine `@Timeout`-Annotation und keine Zeilenangaben aus `test_api` (AC-005 verlangt es so; Wert und Beleg zur Testuhr stehen im Nachtrag zu E-36, Punkt (5), wo sie bei einem Paketwechsel gepflegt werden); die Suche nach `Minuten`, `minutes`, `@Timeout` bleibt ohne Treffer, AC-005 ist erfüllt.
  Der Dartdoc sagt „Testgrenze des Test-Runners“, der Nachtrag (5) „Testuhr“: gemeint ist dasselbe; der Dartdoc wird deshalb nicht angepasst.
- Breaking Change: **nur** Typ und Text des Fehlers einer werfenden Bedingung (vorher z. B. `TypeError` roh, jetzt `StateError` mit Namen). Belegt, dass kein Aufrufer daran hängt: Suche in `test/e2e/` und
  `pen-Test/` nach `expect(E2e.until`, `expectLater(E2e.until`, `on TypeError`, `on StateError`, `throwsStateError` ohne Treffer (die Treffer von `throwsA(isA<GatewayException>…)` gelten Aufrufen am Gateway, nicht `E2e.until`).
  Bedingungen, die absichtlich weiterwerfen (`rethrow` in „Senden nach dem Entfernen“, `gateway_contacts_e2e_test.dart`), scheitern wie bisher, jetzt mit `StateError`.

### T2: `test/e2e/gateway_invite_e2e_test.dart` (die sieben Bedingungen, nach `what` und Beteiligten verankert) – vom Herausgeber eingespielt (Weg B), im Baum und gestagt; der Baum entspricht der Tabelle
Nur `family!` wird `family?` und das zweite `!` vor `.request` wird `?`; `what`, Vergleichswert und alles andere bleiben. `expect`-Zeilen mit `!` bleiben unverändert (AC-006).

| # | Test | Bedingung (neu) | `what` | Zeile im Baum |
|---|---|---|---|---|
| 1 | „Link eines Moderators …“ | `b.family?.member(c.userId!)?.request == RequestCheck.valid` | `B erkennt den Link von A als gültig` | 48 |
| 2 | „Link eines Moderators …“ | `b.family?.member(d.userId!)?.request == RequestCheck.unknown` | `verbrauchter Link gilt nicht mehr` (B/D) | 59 |
| 3 | „Link eines Moderators …“ | `a.family?.member(d.userId!)?.request == RequestCheck.unknown` | `A sieht den verbrauchten Link ebenso` (im bestehenden Test) | 60 |
| 4 | „E-78: Anfrage mit gültigem Link wartet …“ | `a.family?.member(d.userId!)?.request == RequestCheck.unknown` | `verbrauchter Link gilt nicht mehr` (A/D) | 136 |
| 5 | „E-78: Link läuft während des Wartens ab …“ | `a.family?.member(c.userId!)?.request == RequestCheck.expired` | `A sieht den abgelaufenen Link` | 177 |
| 6 | „Pen-Test F-01 …“ | `a.family?.member(other.userId!)?.request == RequestCheck.unknown` | `Link verbraucht` | 222 |
| 7 | „Familien-Code ohne Link: Moderator sieht die Anfrage als „Code“ …“ | `a.family?.member(c.userId!)?.request == RequestCheck.code` | `Anfrage per Code erkannt` | 235 |

Die Zeilen der letzten Spalte sind die Zeilen im Baum (nach dem neuen Test T3); der Herausgeber hat sie an Ort und Stelle geändert, sie stehen dort im neuen Wortlaut.
Nachweis am Baum (21.12.2026): Suche `E2e.until(.*family!` in der Datei ohne Treffer; die sieben Zeilen stehen in den Zeilen der Tabelle mit `what` und Wert der Tabelle (einzeln gelesen). `git diff` gegen `main` soll außer dem neuen Test genau diese sieben Zeilen zeigen: Die Zeilensumme des Index (61 = 47 + 2 × 7) passt dazu, der Zeilenversatz 47
der alten Zeilen 89, 130, 175, 188 gegenüber `main` stammt allein vom neuen Test T3; den Diff selbst prüft der Implementierer beim Abgleich und der Tester, der Entwurf hat ihn nicht gelesen.
Der neue Test selbst ist bereits null-sicher. `request` ist `RequestCheck?` (`lib/domain/family.dart`), `Family.member` liefert `FamilyMember?`: `null == Wert` ist falsch, der Typ stimmt ohne Cast.

### T3: neuer E2E-Test (Test-Autor, geschrieben und gestagt; Teardown bedingt, erledigt, am Dateistand nachgesehen) – **deaktiviert** (Herausgeber, 21.12.2026)
Der Test trägt in Zeile 63 `skip: 'Deaktiviert auf Anweisung des Nutzers'`: `test('#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)', skip: 'Deaktiviert auf Anweisung des Nutzers', () async { … })`.
Er läuft damit weder in `tool/e2e.sh` noch in `flutter test` (auch nicht mit `FN_E2E=1`). **AC-007 und AC-008 sind nicht ausgeführt, nicht getestet und zählen nicht als Beleg.** Der Inhalt bleibt als Entwurf des Tests im Baum; wird das `skip:` später entfernt, gelten Verfahren und Belege dieses Entwurfs (AC-007: grüner Lauf, AC-008: Rot-Gegenproben),
und Codetestplan (Zeile `| #701`, Zeile „Stand“) und Nachtrag zu E-36 (Zusatzpunkt) sind mit nachzuziehen (eigener Schritt, nicht Teil von Stufe 1).

Ablauf wie oben unter „Stand der Testdateien“. Wesentliche Entwurfsentscheidungen: Die Lage „A kennt D noch nicht, B schon“ entsteht ausschließlich durch den angehaltenen Sync von A (deterministisch, unabhängig von
Last); `expect(a.family!.member(d.userId!), isNull)` belegt die Lage (scheitert die Voraussetzung, ist der Test mit erklärendem `reason` rot und nicht stillschweigend grün); das Wiedereinschalten geschieht ohne Warten, die
folgende Bedingung auf A muss zuerst auf ein fehlendes Mitglied treffen und wartet. Läuft in der bestehenden Gruppe `skip: E2e.enabled ? false : E2e.skipReason` (Muster aller E2E-Dateien, ohne Docker übersprungen); das `skip:` am Test selbst kommt hinzu.

**Rolle des Tests, ehrlich benannt.** Der eingecheckte Test schreibt alle Bedingungen null-sicher und wäre deshalb auch gegen `main` (ohne T1, ohne T2) grün; er ist ohne die Änderung **nicht** rot. Er ist ein Regressionsmuster für die Wartebedingung auf A
(„A weiß später als B“, durch angehaltenen Sync deterministisch hergestellt). Rot würde er nur in der Gegenprobe des Testers nach AC-008 (Kopie mit der letzten Bedingung im alten Wortlaut, Läufe (a) und (b)); sie setzt das Entfernen des `skip:` in der Kopie und `tool/e2e.sh` voraus und entfällt in dieser Sitzung. Er schützt die sieben bestehenden Zeilen von T2 nicht
(Risiken). Die Folge für STD-TEST-02 und STD-TEST-04 steht unter „Ausnahmen von den Standards“.

**Teardown (Ist-Stand, am Dateistand nachgesehen; Entscheidung zu A-04, Begründung unter „Ergebnis der Prüfungen“, Punkt 2).** Das Teardown schaltet den Sync nur wieder ein, solange er angehalten ist; im Test steht das Wiedereinschalten
ohne Warten. Der Merker wird gesetzt, bevor der Sync angehalten wird (scheitert `abortSync()`, ist das Teardown trotzdem wirksam), und erst gelöscht, nachdem der Test ihn wieder eingeschaltet hat (wirft das Setzen, versucht das Teardown es noch einmal).
Der Test hat genau diese Form; niemand ändert sie:
```dart
final client = a.sdkClient!;
var syncPaused = false;
addTearDown(() {
  if (syncPaused) client.backgroundSync = true;
});
syncPaused = true;
client.backgroundSync = false;
await client.abortSync();
await d.requestToJoin(link);
// … Wartebedingungen auf B, expect(a.family!.member(d.userId!), isNull, reason: …) wie bisher …
client.backgroundSync = true;
syncPaused = false;
await E2e.until(() => a.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'A sieht den verbrauchten Link ebenso');
```

### T7 und T8: siehe „Dokumentationsplan“. Keine weitere Datei wird berührt.

## Datenfluss und Vertrauensgrenzen
- Reiner Testcode; keine App-Schnittstelle, keine Eingabe von außen, keine Autorisierung, keine Ausgabekodierung, keine Nutzertexte (kein l10n), keine neue Abhängigkeit.
- Daten: `cond` (Test-Closure) → `_checked`/`_checkedAsync` → Rückgabewert `bool` oder `StateError` (Text aus `_conditionError`: der Text des Originalfehlers `$error`) mit dessen Stack. Der Text erscheint nur in der Testausgabe.
  Konten und Server sind künstlich und lokal (Synapse in Docker, selbst registrierte Konten `inva-<lauf>-<n>` usw.).
- Geheimnisse (STD-SEC-04): keine in den neuen Dateien (kein Passwort, kein Token, keine Schlüssel; die Konten des neuen Tests stammen aus `_login`, wie in den Nachbartests). Die Fehlermeldung enthält nur, was `toString()` des
  Originalfehlers liefert; Bedingungen lesen lokalen Zustand und werfen `TypeError`, `StateError` oder `GatewayException`, keine mit Zugangsdaten. Auch der Nachtrag zu E-36 enthält keine Geheimnisse (Namen von Dateien, Muster, Versionsnummer und Zeilenangaben eines öffentlichen Pakets).
- Keine echten Konten, kein matrix.org: Der neue Test läuft nur gegen den lokalen Synapse (`E2e.server` = `https://localhost:18448`); ohne `FN_E2E=1` wird er übersprungen und ist derzeit auch mit `FN_E2E=1` übersprungen (`skip:`).
- Wächter aus #709: `test/tool/removed_paths_test.dart` verbietet in `*.dart` unter `test/` fünf Zeichenfolgen (vier Pfade mit dem Präfix des Ordners für Store-Texte und ein Pfad der Exportunterlagen). Keine der Stellen unter `test/` (`e2e_support.dart`, `e2e_support_test.dart`, `gateway_invite_e2e_test.dart` im Baum) enthält eine davon
  (am Baum am 21.12.2026 durchsucht: kein Treffer für die fünf Zeichenfolgen in `test/e2e/`); der Implementierer fügt unter `test/` nichts hinzu. Die Dokumentänderungen (T7, T8) liegen
  außerhalb dessen, was der Wächter liest. `flutter test` (Test 1 des Wächters, AC-001 aus #709) belegt es.
- `test/support/release_markers.dart`: Der Nachtrag zu E-36 enthält keine der sechs Marken (`K3b-2 abgeschlossen`, `K3c Pin-Sackgasse gelöst`, `K3c abgeschlossen`, `K4 abgeschlossen`, `K5 abgeschlossen`, `K6 abgeschlossen`)
  und keine Zeile, die mit `MARKE:` beginnt (der Nachtrag ist ein einziger Listenpunkt, der mit `- **Nachtrag` beginnt; auch der Zusatzpunkt zur Deaktivierung enthält keine Marke; Suche in Zeile 219: kein Treffer für `MARKE:`). Die Wächter `architecture_contacts_test.dart` (genau eine Zeile je Marke) und
  `removed_paths_state_test.dart` (Abschnitt E-116) bleiben unberührt, weil sie andere Abschnitte lesen. Auch die Tests zu E-74 (`storage_domain_docs_test.dart`, `_section(…, '## E-74 ', …)`) lesen nur ihren Abschnitt; E-36 liegt davor.

## Algorithmen, Datenmengen und Ressourcen
- **Hot Path `until`/`untilAsync`:** je Aufruf höchstens `Frist / 150 ms` + 1 Prüfungen, bei 30 s also höchstens etwa 201 Prüfungen; je Prüfung ein Aufruf der Bedingung. Neu je Prüfung: ein `try`/`catch` (synchron) bzw. ein zusätzlicher asynchroner
  Rahmen mit einem `Future` (asynchron). Das sind Mikrosekunden gegenüber 150 ms Wartezeit; die Anzahl der Prüfungen, Timer und das Abfrageintervall bleiben gleich. Datenmenge laut NFR: 516 bestehende Aufrufe (15 E2E-Dateien und
  `pen-Test/tests/pt_invite_race_e2e_test.dart`), dazu 9 im neuen Test. Komplexität O(Frist/Intervall) je Aufruf, Speicher O(1); keine Paginierung, kein Streaming, keine Batches.
- **Limits und Timeouts:** 30 s je Wartebedingung (`waitTimeout`, Standard; fünf bestehende Aufrufe setzen 60 s) und 150 ms Intervall unverändert; die Testuhr des Runners (30 s je Test ohne eigene Angabe, seit dem letzten `heartbeat()`; Punkt (5) des Nachtrags) bleibt unverändert und wird in Stufe 1 nicht angefasst (Q-01).
  Die Frist wird nur zwischen den Abfragen geprüft; ein `Future` der Bedingung, das selbst hängt, wird nicht abgebrochen (Verhalten unverändert, im Dartdoc von `waitTimeout` und `untilAsync` vermerkt; kein Teil von Stufe 1, ein Abbruch per `Future.timeout` wäre eine Verhaltensänderung für 516 Aufrufer).
- **`e2e_support_test.dart`:** Laufzeit je Test: Tests 1 und 2: die Fälle mit Wurf beim ersten Aufruf (in Test 1 auch der Teilfall `W1c` mit `StateError`, in Test 2 auch der synchrone Wurf `W2c` und der `async`-Wurf `W2d` mit `StateError`) im Millisekundenbereich (sofortiger Abbruch), der Fall „wirft erst beim dritten Aufruf“ etwa 0,3 s (zweimal 150 ms Wartezeit);
  Test 3 etwa 1 s (zweimal rund 300 ms, zweimal rund 150 ms), Test 4 etwa 0,6 s; die Datei bleibt unter 3 s ohne Last (NFR: je Test unter 2 s, Datei unter 5 s).
  Die Schranken sind großzügig (5 s) gegen CI-Last; die einzige enge Schranke (unter 2 s bei Abbruch durch die werfende Bedingung) trennt „sofort beziehungsweise nach der Wartezeit bis zum Wurf“ von „bis zur Frist“ und hat gegen den Rückfall „weiterwarten“ eine Reserve (die Frist ist dort 5 s; im Fall „dritter Aufruf“ liegt der erwartete Wert bei 0,3 s, die Reserve zur Schranke bei 1,7 s).
  Nebenläufigkeit: Die vier Tests laufen nacheinander in einem Isolate, keine gemeinsamen Zustände außer der leeren Tabelle `_table` und den lokalen Aufrufzählern. Ressourcen: keine Timer oder Streams bleiben offen (`Future.delayed` läuft aus).
- **Neuer E2E-Test (T3):** gleicher Aufbau und etwa dieselbe Dauer wie „Link eines Moderators …“ (vier `_login`, ein Beitritt, ein Link, eine zweite Anfrage); er läuft, sobald das `skip:` entfernt ist, unter der 30-s-Testuhr, ohne eigenes `timeout:` (Q-01).
  Solange das `skip:` steht, wird nichts ausgeführt und keine Laufzeit gemessen; die Messung (und die Regel für wackelige Tests aus den Anforderungen: einmal wiederholen, beide Läufe nennen, in #701 vermerken) greift erst nach dem Entfernen.
  Ein Teil des Aufbaus (Anmeldung von D) liegt vor dem Anhalten des Syncs, damit das Fenster „A synchronisiert nicht“ kurz bleibt (zwei Wartebedingungen auf B).

## Fehlerbehandlung
| Fall | Verhalten | Nach außen |
|---|---|---|
| Bedingung wird wahr | Rückkehr ohne Fehler | – |
| Bedingung bleibt falsch bis zur Frist | `StateError('Zeitüberschreitung: <what>')`, ohne `what` `StateError('Zeitüberschreitung')` (unverändert) | Testfehler mit Namen |
| `cond` wirft synchron (`until`), beim ersten oder einem späteren Aufruf | sofort `StateError('Wartebedingung wirft (<what>): <Fehler>')`, ursprünglicher Stack, kein Weiterwarten, kein erneuter Aufruf | Testfehler mit Namen |
| `cond` wirft oder liefert ein fehlgeschlagenes `Future` (`untilAsync`): drei Formen, (a) `async`-Bedingung mit Fehler, (b) fehlgeschlagenes `Future`, (c) Bedingung ohne `async`, die schon beim Aufruf synchron wirft | wie oben: `_checkedAsync` ruft `cond()` **innerhalb** des `try` auf und wartet dort mit `await`, damit (a) bis (c) denselben `StateError` mit Namen und ursprünglichem Stack ergeben; Fall (c) ist durch Test 2 (Teilfall `W2c`) abgedeckt | Testfehler mit Namen |
| `cond` wirft einen anderen Fehler als `TypeError`, z. B. `StateError('Keine Daten')` (`until` und `untilAsync`) | wie oben, gleich welcher Fehler: `_checked` und `_checkedAsync` fangen mit `catch (e, st)` ohne `on`-Klausel (verbindlich); die Meldung enthält den Originaltext (`Wartebedingung wirft (<what>): Bad state: Keine Daten`); durch Test 1 (Teilfall `W1c`, synchron) und Test 2 (Teilfall `W2d`, `async`-Bedingung) abgedeckt | Testfehler mit Namen |
| Bedingung auf noch nicht synchronisierten Zustand (`x?.y`) | `null`/falsch, weiterwarten bis zur Frist | – |
| `Future` der Bedingung hängt selbst (`untilAsync`) | nicht abgebrochen, die Frist wird erst nach dem Ende des `Future` geprüft (unverändert) | – |
| Test hängt ohne abgeschlossenen Wartepunkt länger als die Testuhr (30 s ohne `heartbeat()`) | Der Test-Runner bricht den Test ab, bevor die Frist der Wartebedingung greift; die Meldung nennt dann nicht die Wartebedingung (Punkt (5) des Nachtrags; keine Änderung in Stufe 1, Q-01) | Testfehler des Runners ohne `what` |

- Fail-closed: Ein Fehler wird nie verschluckt und nie als „falsch“ gewertet; ein Test mit kaputter Bedingung bleibt rot (keine Abschwächung).
- Keine Interna nach außen im Sinn von STD-SEC-10: Die Meldung erscheint in der Testausgabe; der Stack ist der ursprüngliche (gewollt, Diagnose). Es wird nichts protokolliert außer dem Testergebnis; keine PII, keine Geheimnisse (siehe Datenfluss).
- `Error.throwWithStackTrace` erhält den Stack auch über `async`-Grenzen: Der `catch` des Aufrufers (und `expect(..., throwsA)`) sieht den ursprünglichen Stack der Bedingung (Test 1 und 2 prüfen den Namen der Bedingung im Stack, Test 2 auch beim synchronen Wurf `W2c`).
- STD-CODE-06: kein leerer `catch`; der Fehler wird mit Text und ursprünglichem Stack weitergereicht (Dart-`StateError` hat kein `cause`-Feld; die Anforderung legt `StateError` fest).

## Abhängigkeiten
Keine. Kein neues Paket, `pubspec.yaml`, `pubspec.lock` und `dart_test.yaml` unverändert; kein `fake_async` (siehe Lösungsansatz). Genutzt werden nur `flutter_test` (vorhanden) und `dart:core`
(`Error.throwWithStackTrace`, Dart 2.16 oder neuer; das Projekt verlangt `sdk: ^3.13.5`). `test_api` 0.7.14 (transitiv über `flutter_test`) wird nur im Nachtrag zu E-36 als Quelle genannt, nicht importiert.

## Abbildung AC → Umsetzung
| AC | Komponente/Funktion | Testart |
|---|---|---|
| AC-001 | `E2e.until` + `_checked` + `_conditionError` (T1, im Baum, gestagt); Test `#701 AC-001: …` in `e2e_support_test.dart` (im Baum, gestagt) | Unit (ohne Docker): Negativfall, mit und ohne `what`, Stack, Dauer, enge Präfixprüfung; zusätzlich der Fall „wirft erst beim dritten Aufruf“ (Zähler 3) und der Teilfall `W1c` (die Bedingung wirft synchron `StateError('Keine Daten')` statt `TypeError`, der Originaltext wird geprüft; trennt `catch (e, st)` von einem zu engen `on TypeError catch`). **Rot ohne T1** (Meldung des Herausgebers vom 20.12.2026: `TypeError` statt `StateError` mit Namen, bei `W1c` der rohe `StateError` ohne Namen), **grün mit T1** (Lauf des Testers, `flutter test`; noch nicht ausgeführt) |
| AC-002 | `E2e.untilAsync` + `_checkedAsync` + `_conditionError` (T1, im Baum, gestagt); Test `#701 AC-002: …` (im Baum, gestagt) | Unit (ohne Docker), wie AC-001 mit `async`-Bedingung; zusätzlich Teilfall `W2b` (dritter Aufruf), Teilfall `W2c` (synchroner Wurf einer Bedingung ohne `async`, `() => Future<bool>.value(_syncConditionThrows())`; belegt, dass `_checkedAsync` `cond()` innerhalb des `try` aufruft) und Teilfall `W2d` (`async`-Bedingung, die `StateError('Keine Daten')` wirft; trennt `catch (e, st)` von `on TypeError catch`). **Rot ohne T1** (`TypeError`, bei `W2d` der rohe `StateError` ohne Namen), **grün mit T1** (Lauf des Testers) |
| AC-003 | unveränderte Zeitüberschreitung in `until`/`untilAsync`; Test `#701 AC-003: …` | Unit, Grenzfall Frist, beide Methoden; Charakterisierungstest, schon ohne T1 grün (AC-009), STD-TEST-02 gilt für ihn nicht |
| AC-004 | unveränderte Rückkehr bei wahr werdender Bedingung; Test `#701 AC-004: …` | Unit, Erfolgsfall, beide Methoden; Charakterisierungstest, schon ohne T1 grün (AC-009), STD-TEST-02 gilt für ihn nicht |
| AC-005 | `E2e.waitTimeout` und Dartdoc an `waitTimeout` (mit neutralem Satz zur Testgrenze des Test-Runners, ohne Wert; unverändert), `until`, `untilAsync` (beide `StateError`-Formen ausdrücklich genannt) (T1, im Baum) | Review und `flutter analyze`; Suche nach `Minuten`, `minutes`, `@Timeout`, `Duration(seconds: 30)` in `e2e_support.dart` (am Baum gesucht: `Duration(seconds: 30)` genau einmal, an `waitTimeout`; die anderen drei ohne Treffer). Dass alle Aufrufer übersetzen, belegen `flutter analyze` und `flutter test` (sie laden alle `*_e2e_test.dart`; `pen-Test/` steht nicht in der Ausschlussliste von `analysis_options.yaml`); der Lauf `tool/e2e.sh` entfällt in dieser Sitzung. Ohne Test mit AC-ID im Namen (Ausnahme von STD-TEST-01) |
| AC-006 | sieben Bedingungen in `gateway_invite_e2e_test.dart` (T2, Tabelle oben, im Baum) | Review: `git diff` der Datei, Suche `E2e.until(.*family!` (am Baum: kein Treffer in der Datei). **Der Lauf der Datei in `tool/e2e.sh` ist nicht ausgeführt (Rahmen) und damit nicht getestet.** Ohne Test mit AC-ID im Namen (Ausnahme von STD-TEST-01) |
| AC-007 | neuer E2E-Test in `gateway_invite_e2e_test.dart` (T3, im Baum, gestagt, **per `skip:` deaktiviert**); mit T1 und T2 | **Nicht ausgeführt, nicht getestet, kein Beleg** (Entscheidung des Herausgebers vom 21.12.2026). Vorgesehen war E2E (Docker, Synapse): `tool/e2e.sh --plain-name '#701: A sieht die zweite Anfrage'`, grün, Laufzeit gemessen; das gilt erst nach Entfernen des `skip:` und einem Lauf in der normalen Sitzung. Review möglich: Teardown bedingt (`syncPaused`, kein unbedingtes zweites `backgroundSync = true`). Der Test hat die AC-ID im Namen (STD-TEST-01 formal erfüllt); er wäre auch gegen `main` grün (Regressionsmuster; Ausnahmen von STD-TEST-02 und STD-TEST-04, siehe unten) |
| AC-008 | derselbe Test mit der letzten Bedingung im alten Wortlaut (nur im Arbeitsbaum des Testers, nicht eingecheckt) | **Nicht ausgeführt, nicht getestet, kein Beleg** (T3 deaktiviert, `tool/e2e.sh` nicht ausgeführt). Vorgesehen war E2E: (a) mit `e2e_support.dart` aus `main`: `Null check operator used on a null value`; (b) mit T1: `StateError` „Wartebedingung wirft (A sieht den verbrauchten Link ebenso): … Null check operator …“; Verfahren siehe unten, Schritt 4 (entfällt). Tester-Lauf (Ausnahme von STD-TEST-01); dies wäre der einzige Rot-Beleg zum E2E-Test gewesen |
| AC-009 | `e2e_support_test.dart` (vier Tests, kein `skip`, kein Aufruf von `E2e.init`) | `flutter test test/e2e/e2e_support_test.dart` ohne Umgebungsvariablen: vier bestanden (mit T1 im Baum). Rot-Zustand: Test 1 und 2 rot, Test 3 und 4 grün im Baum ohne T1 (Meldung des Herausgebers vom 20.12.2026; der Tester wiederholt ihn mit dem Verfahren unten, Schritt 2, mit Befehl und Ergebniszeile, weil AC-009 beide Zustände im Testbericht verlangt); danach `flutter test` gesamt. Kein Test trägt „AC-009“ im Namen: Ausnahme von STD-TEST-01 |
| AC-010 | Zeile `#701` und „Stand“ in `Codetestplan_Offene_Issues.md` (T7, im Baum, gestagt; Herausgeber) | Review (Diff, Abgleich gegen den Wortlaut unter T7; Befunde B-1, B-3, B-4); `flutter test` mit den Wächtern AC-029 (`storage_format_docs_test.dart`: genau eine Zeile `#715`, „Stand“ nennt `#715` und `2026-12-13`) und AC-092 (`storage_domain_docs_test.dart`: genau eine Zeile `#715`; „Stand“ beginnt mit `Stand: 2026-12-15 (Eintrag #715, PR 2a)` und nennt `2026-12-13`). Ohne Test mit AC-ID im Namen (Ausnahme von STD-TEST-01) |
| AC-011 | Nachtrag in E-36 (T8, im Baum, gestagt; Herausgeber), verbindliche Fassung **mit** Punkt (5), Beleg des Herausgebers, dazu der Zusatzpunkt zur Deaktivierung | Review (Diff) gegen die Punkte (1) bis (5) in dieser Reihenfolge (Punkt (4) mit fünf Fundstellen, darunter `pen-Test/tests/pt_invite_race_e2e_test.dart`; Punkt (5) mit den Angaben `:333–338`, `:338`, `:278`, `:289`, `:310`, `0.7.14`; Befunde B-2, B-4); Suche im Nachtrag (am Baum gelesen): **Treffer** für `heartbeat`, `defaultTimeout`, `test_api`, `invoker.dart`, `:278`, `:289`, `:310` (alle in (5)); **kein** Treffer für `Minuten`, `minutes`, `@Timeout`, „3 Minuten“; optional die Gegenprobe des Testers am Pub-Cache (Befehle oben); `flutter test` (Wächter und Dokumenttests). Ohne Test mit AC-ID im Namen (Ausnahme von STD-TEST-01) |
| AC-012 | Diff beschränkt auf fünf Dateien (T1 und T2 vom Herausgeber eingespielt, T7 und T8 vom Herausgeber nachgezogen, Testdateien im Baum; alle fünf im Index) | Review: `git status`/`git diff --stat` gegen `main`, Abgleich des Implementierers gegen `git diff --cached` (siehe „Was der Implementierer tut“, 2); `flutter test` (`removed_paths_test.dart`). Kein **bestehender** Test wird gelöscht, übersprungen oder abgeschwächt: T3 ist neu (mit `skip:` auf Anweisung des Nutzers), geändert sind an bestehenden Tests nur die sieben Zeilen. Ohne Test mit AC-ID im Namen (Ausnahme von STD-TEST-01) |

**Belegstand dieses Entwurfs (21.12.2026).** Der Entwurf hat nichts ausgeführt; belegt ist nur, was durch Lesen am Arbeitsbaum feststellbar war.
| Beleg | Stand |
|---|---|
| Abgleich T1, T2, T3, vier Tests, T7, T8 gegen den Entwurf | durch Lesen und Suchen am Arbeitsbaum geprüft (siehe „Abgleich Baum und Entwurf“; Befunde B-1 bis B-5); `git diff --cached` nicht gelesen, Index-Stand laut Orchestrator |
| Test 1 und 2 rot, Test 3 und 4 grün ohne T1 | Mitteilung des Herausgebers vom 20.12.2026; vom Entwurf nicht ausgeführt. Wiederholung des Rot-Zustands durch den Tester (Verfahren unten, Schritt 2) |
| Test 1 bis 4 grün mit T1 (jetzt im Baum) | Lauf des Testers (`flutter test test/e2e/e2e_support_test.dart`); noch nicht ausgeführt |
| `flutter analyze`, `flutter test` (ganze Suite, auch die Dokumentwächter) | Pflichtläufe des Testers (headless möglich), `flutter test` zusätzlich Pflichtlauf des Implementierers; nicht vom Entwurf ausgeführt |
| `tool/e2e.sh` (Lauf-Teil von AC-006, AC-007, AC-008) | **nicht ausgeführt** (Rahmen der Sitzung); AC-007 und AC-008 zusätzlich per `skip:` deaktiviert: **nicht ausgeführt, nicht getestet, kein Beleg**. Das Issue bleibt ohnehin offen (`Refs #701`) |
| Zeilen in `test_api` 0.7.14 (Punkt (5)) | Beleg des Herausgebers; Gegenprobe des Testers optional; vom Entwurf nicht geprüft |

Ausnahmen von den Standards, die der Entwurf bewusst macht:
- **STD-TEST-01** für AC-005, AC-006, AC-008, AC-009 und AC-010 bis AC-012 (sie betreffen Quelltext-Eigenschaften, Dokumente, den Umfang des Diffs oder
  Läufe des Testers; ein Test mit der AC-ID im Namen belegte dort nichts, was Review oder Tester-Lauf nicht belegen), im Codetestplan (T7) ausdrücklich vermerkt.
- **STD-TEST-02** (Test vor der Implementierung, rot ohne sie) in zwei Fällen:
  - *Test 3 und 4 in `e2e_support_test.dart` (AC-003, AC-004):* Es sind Charakterisierungstests des unveränderten Verhaltens (Zeitüberschreitung, Rückkehr bei wahr werdender Bedingung); sie sind ohne T1 grün (AC-009) und sollen es sein, weil sie sichern,
    dass T1 dieses Verhalten nicht verändert.
  - *Der neue E2E-Test in `gateway_invite_e2e_test.dart` (AC-007):* Er schreibt alle Bedingungen null-sicher und ist deshalb gegen `main` (ohne T1) grün, ohne die Änderung also **nicht** rot. Er ist ein Regressionsmuster für die Wartebedingung auf A
    („A weiß später als B“, deterministisch durch angehaltenen Sync). Der Rot-Beleg wäre die Kopie des Testers nach AC-008 (letzte Bedingung im alten Wortlaut, Läufe (a) ohne und (b) mit T1), nicht der eingecheckte Test; **sie entfällt, solange T3 deaktiviert ist und `tool/e2e.sh` nicht läuft: Es gibt für den E2E-Test keinen Rot-Beleg.** Er schützt die sieben bestehenden
    Zeilen von T2 nicht (Risiken, im Codetestplan vermerkt).
- **Keine Ausnahme für Test 1 und 2 in `e2e_support_test.dart` (AC-001, AC-002):** Die Tests standen vor T1 im Baum und waren dort rot (`TypeError` statt `StateError` mit Namen, auch im Fall „dritter Aufruf“ und im Teilfall `W2c`; in den Teilfällen `W1c` und `W2d` der rohe `StateError('Keine Daten')` ohne Namen der Wartebedingung);
  mit T1 sind sie grün (Lauf des Testers). Der Rot-Beleg liegt vor (Meldung des Herausgebers), STD-TEST-02 ist erfüllt.
- **STD-TEST-04** (echte Zeit; kein `.skip`) in zwei Fällen: (1) echte Zeit in `e2e_support_test.dart` (Test 3 und 4, dazu der Fall „dritter Aufruf“ in Test 1 und 2; Annahme A-02), im Kopf der Testdatei begründet und im Codetestplan vermerkt.
  (2) **`skip:` an T3** (Entscheidung des Herausgebers auf Anweisung des Nutzers, 21.12.2026; Text `'Deaktiviert auf Anweisung des Nutzers'`): Der Standard verbietet `.skip`; der Test ist neu, nicht abgeschwächt, und sein Inhalt bleibt als Entwurf im Baum. Der Codetestplan und der Nachtrag zu E-36 nennen die Deaktivierung. Das gruppenweite `skip: E2e.enabled ? false : E2e.skipReason` aller E2E-Dateien ist das bestehende Projektmuster und davon unberührt.

**Verfahren für die Gegenproben des Testers** (damit nichts im Baum zurückbleibt). T1 und T2 sind eingespielt; Index und Arbeitsbaum tragen den Stand des Herausgebers; deshalb **kein** `git checkout`, `git restore`, `git stash` und `git reset` für die Gegenproben (sie würden gestagte Änderungen verwerfen oder verschieben), nur Kopieren von Dateien:
1. Vorher notieren: `git diff --cached --stat`, `git diff --stat` und `shasum` von `test/e2e/e2e_support.dart` und `test/e2e/gateway_invite_e2e_test.dart`; beide Dateien an einen Ort außerhalb des Repositorys kopieren (z. B. in ein neues Verzeichnis unter `$TMPDIR`).
2. **AC-009, ohne T1 (Wiederholung des Rot-Belegs für den Testbericht; der Rot-Beleg selbst liegt schon vor, siehe „Ausnahmen“):** `git show main:test/e2e/e2e_support.dart` in die Datei `test/e2e/e2e_support.dart` schreiben; `flutter test test/e2e/e2e_support_test.dart`: Test 1 und 2 rot, Test 3 und 4 grün; Befehl und Ergebniszeile notieren. Datei aus der Sicherung zurückkopieren.
3. **AC-009, mit T1:** `flutter test test/e2e/e2e_support_test.dart`: vier bestanden; Befehl und Ergebniszeile notieren. (Das ist der Grün-Beleg mit T1.)
4. **AC-008 (entfällt in dieser Sitzung: T3 ist deaktiviert und `tool/e2e.sh` läuft nicht; gilt erst wieder nach Entfernen des `skip:`):** In einer Kopie der Datei `gateway_invite_e2e_test.dart` (im Arbeitsbaum an Ort und Stelle, danach aus der Sicherung wiederhergestellt) das `skip:` des Tests entfernen und nur die **letzte** Bedingung des neuen Tests (die unmittelbar nach `client.backgroundSync = true;` und `syncPaused = false;`, `what` „A sieht den verbrauchten Link ebenso“;
   nicht die gleichnamige in „Link eines Moderators …“) auf `a.family!.member(d.userId!)!.request` zurücksetzen. Lauf (a) mit `e2e_support.dart` aus `main` (wie in Schritt 2), Lauf (b) mit T1; je mit `tool/e2e.sh --plain-name '#701: A sieht die zweite Anfrage'`. Dateien danach aus der Sicherung zurückkopieren.
5. Nachher: `shasum`, `git diff --cached --stat` und `git diff --stat` müssen den Werten aus Schritt 1 entsprechen; `git status` zeigt nur die fünf Dateien und `.quality/runs/`. Mehr als die in der Anforderung genannten Läufe verlangt der Entwurf nicht.

## Dokumentationsplan
- **Dartdoc (STD-DOC-01, Dart-Form):** `waitTimeout` (Standard-Frist je Wartebedingung, nicht je Test; einzelne Aufrufe setzen mit `timeout:` eine andere; die Frist wird zwischen den Abfragen geprüft, eine hängende Bedingung wird nicht abgebrochen;
  ein neutraler Schlusssatz: die Testgrenze des Test-Runners gilt unabhängig von der Frist und kann ohne eigene Testgrenze am Test vor ihr greifen, ohne Minuten- oder Sekundenwert, ohne `@Timeout`, ohne Zeilenbelege aus `test_api`; unverändert), `until`, `untilAsync`
  (Zweck, Frist, beide Fehlerfälle; bei `untilAsync` beide `StateError`-Formen ausdrücklich ausgeschrieben, auch der synchrone Wurf einer Bedingung ohne `async`, und zusätzlich: ein hängendes `Future` der Bedingung wird nicht abgebrochen, Verhalten unverändert)
  und die privaten Helfer `_checked`, `_checkedAsync`, `_conditionError` mit je einem Satz zum Warum (siehe Skizze in T1; im Baum, vom Herausgeber eingespielt). Kommentare in den Tests erklären das Warum
  (STD-DOC-05): echte Zeit mit großzügigen Schranken (Ausnahme von STD-TEST-04, Annahme A-02) und warum A's Sync angehalten wird (und warum das Teardown bedingt ist); beides steht in den vom Test-Autor geschriebenen Dateien (der Kopfkommentar von `e2e_support_test.dart` ist berichtigt, siehe „Fix-Liste Runde 1 an den Test-Autor: erledigt“, Punkt 1; der Kommentar zum Teardown steht im neuen Test vor `final client = a.sdkClient!;` und erklärt, wann das Teardown einschaltet und warum der Merker vor dem Anhalten gesetzt und nach dem Wiedereinschalten gelöscht wird: erledigt, am Dateistand nachgesehen).
- **README, CHANGELOG:** nicht betroffen (reine Testhilfe; im Projekt gibt es keinen CHANGELOG und kein `docs/adr`). **ADR (STD-DOC-04):** Das Projekt führt Entscheidungen in `docs/ENTSCHEIDUNGEN.md`; dort der Nachtrag zu E-36 (T8). Keine neue E-Nummer.
- **T8, `docs/ENTSCHEIDUNGEN.md` (im Baum, gestagt; Herausgeber):** Ein Listenpunkt am Ende des Abschnitts „E-36 Testinfrastruktur“, unmittelbar nach dem bestehenden Punkt (`tool/e2e.sh` startet …) und vor der Leerzeile und der Überschrift „E-37“ (am Baum: der bestehende Punkt in Zeile 218, der Nachtrag in Zeile 219, die Leerzeile in 220, `## E-37` in 221).
  **Grundfassung (verbindlicher Wortlaut der Punkte (1) bis (5), Entscheidung des Herausgebers vom 20.12.2026)**; eine einzige Zeile in der Datei, wie die anderen Nachträge. Der Baum folgt ihr bis auf die unten genannten Abweichungen (B-2, B-4):

~~~text
- **Nachtrag (2026-12-13, Issue #701):** Wartebedingungen der E2E-Tests (`test/e2e/e2e_support.dart`). (1) `E2e.until` und `E2e.untilAsync` warten standardmäßig höchstens `E2e.waitTimeout` (30 s) je Wartebedingung und je Aufruf, nicht je Test; einzelne Aufrufe setzen ein längeres `timeout:` (60 s in `gateway_contacts_e2e_test.dart` und `gateway_avatar_photo_e2e_test.dart`); danach `StateError('Zeitüberschreitung: <what>')`; die Frist wird zwischen den Abfragen geprüft; eine Bedingung, die selbst hängt, wird nicht abgebrochen. (2) Eine Bedingung, die selbst wirft (typisch `x!` auf einen noch nicht synchronisierten Zustand), bricht sofort mit `StateError('Wartebedingung wirft (<what>): <Fehler>')` und dem ursprünglichen Stack ab; sie wird weder wiederholt noch verschluckt (vorher kam der rohe Fehler ohne den Namen der Wartebedingung an). (3) Neue und geänderte Wartebedingungen werden null-sicher (`?.`) geschrieben und auf die Seite gerichtet, die danach gelesen wird: Wer `a.family` liest, wartet auf `a`, nicht auf `b` (Anlass: #682, #701; in `gateway_invite_e2e_test.dart` sind die sieben Bedingungen der Form `x.family!.member(y)!.request` umgestellt, und ein E2E-Test hält dort den Sync von A an, damit A später als B weiß). (4) Bekannte werfende Bedingungen, die diese Änderung nicht umschreibt (sie melden im Fehlerfall jetzt `Wartebedingung wirft …`): `mod.family!.member(…)!.displayName` in `gateway_registration_e2e_test.dart`; `firstWhere` auf `threads` in `gateway_contacts_e2e_test.dart` (Hilfsfunktion `idle` und „Weggang sichtbar, Senden frei“); `getEntry(…)!` in `gateway_cashbook_e2e_test.dart` („geschwärzte Datei gilt als fehlend“); `a.family!.member(…)!.request` in `pen-Test/tests/pt_invite_race_e2e_test.dart` (Bedingung „Link M gültig“); `_byBody` in `read_receipts_e2e_test.dart` (#682). (5) Die Testuhr des Test-Runners ist davon unabhängig: Standard 30 s je Test (`defaultTimeout`); sie läuft seit dem letzten `heartbeat()`, nicht seit dem Teststart, und wird nicht durch `E2e.until` zurückgesetzt, sondern durch abgeschlossene Wartepunkte (`expectLater`, Teardowns). Ein 30-s-Hänger ohne Heartbeat trifft deshalb zuerst die Testuhr, und die Meldung nennt dann nicht die Wartebedingung. Beleg: `package:test_api` 0.7.14 (Eintrag in `pubspec.lock`), `lib/src/backend/invoker.dart`: `:333–338` (`heartbeat()` beginnt in `:333`; darin steht in `:338` `defaultTimeout = Duration(seconds: 30)`); `heartbeat()` wird aufgerufen in `:278` (`removeOutstandingCallback`), `:289` (`runTearDowns`) und `:310` (`_waitForOutstandingCallbacks`).
~~~

  **Abgleich des Baums mit der Grundfassung (21.12.2026, gelesen):** Der Beleg-Satz am Ende von (5) steht im Baum wörtlich in der verbindlichen Fassung („`:333–338` (`heartbeat()` beginnt in `:333`; darin steht in `:338` `defaultTimeout = Duration(seconds: 30)`); `heartbeat()` wird aufgerufen in …“), nicht in der ungenauen Fassung der früheren Vorlage `docs-701.patch`; es ist nichts zu ersetzen.
  (1), (2), (4) und die ersten Sätze von (5) sind wortgleich. **Abweichungen des Baums (Herausgeber, 21.12.2026, Folge der Entscheidung 1):**
  (a) Punkt (3) endet mit „…; ein E2E-Test, der den Sync von A anhält, damit A später als B weiß, ist als Entwurf eingecheckt, aber deaktiviert, siehe unten)“ statt mit „…, und ein E2E-Test hält dort den Sync von A an, damit A später als B weiß)“ (B-4).
  (b) Hinter dem Beleg-Satz steht ein weiterer Satz, der mit „(5)“ beginnt: „(5) Der E2E-Test „#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)“ in `gateway_invite_e2e_test.dart` ist auf Anweisung des Nutzers deaktiviert (`skip:`, Stand 2026-12-21); er läuft weder in `tool/e2e.sh` noch sonst, bis das `skip:` entfernt wird. Das Verhalten von `E2e.until` und `E2e.untilAsync` belegen weiter die vier Tests in `test/e2e/e2e_support_test.dart`.“
  Er gibt die Deaktivierung richtig wieder (der Testname im Zitat entspricht dem Test im Baum). **Befund B-2:** die Nummer „(5)“ ist doppelt; Empfehlung „(6)“, Entscheidung beim Herausgeber.

  **Wortlaut von (5) gegen AC-011 geprüft:**
  - Enthalten sind alle Teile aus AC-011 (5): Standard 30 s je Test (`defaultTimeout`); Uhr seit dem letzten `heartbeat()`, nicht seit dem Teststart; nicht durch `E2e.until` zurückgesetzt, sondern durch abgeschlossene Wartepunkte (`expectLater`, Teardowns); 30-s-Hänger ohne Heartbeat trifft zuerst die Testuhr; Beleg `test_api` 0.7.14, `invoker.dart`, `:333–338`, `:278` (`removeOutstandingCallback`), `:289` (`runTearDowns`), `:310` (`_waitForOutstandingCallbacks`).
  - Der Beleg ist gegen die Angabe des Herausgebers angepasst: `heartbeat()` beginnt in `:333`, `defaultTimeout` steht in `:338` innerhalb von `heartbeat()`; der Bereich `:333–338` bleibt als Angabe erhalten.
  - **Abweichungen vom Wortlaut von AC-011, bewusst:** (a) Der Satz „… und die Meldung nennt dann nicht die Wartebedingung“ steht nicht in AC-011; er folgt zwingend daraus (die Testuhr des Runners kennt `what` nicht), braucht keinen Beleg am Quelltext und bleibt. Der Herausgeber kann ihn streichen, ohne dass etwas anderes bricht.
    (b) Der Nachtrag nennt für `pubspec.lock` keine Zeilen („Eintrag in `pubspec.lock`“), weil AC-011 „Zeilen 924–931“ nennt, der Eintrag am Stand `1629fe1b` aber in 948–955 steht; Zeilenangaben dort veralten bei jedem Paketwechsel, die Version `0.7.14` genügt.
    (c) Der Satz der Anforderung „Der Entwurf prüft diese Zeilen am Pub-Cache; weicht der Quelltext ab, entfällt Punkt (5)“ ist Verfahrenstext und kein Nachtragstext; er ist durch die Prüfung des Herausgebers erledigt.
  - Nicht enthalten, wie AC-011 verlangt: kein Satz zur Testgrenze von 3 Minuten, keine `@Timeout`-Aussage, keine Freigabemarke aus `test/support/release_markers.dart`, keine Zeile, die mit `MARKE:` beginnt; keine neue E-Nummer (am Baum gesucht).
  - Vor „E-37“: Das Datum 2026-12-13 steht so in AC-011 (Datum der Lauf-Anlage), nicht das des Schreibtags. Die Namen der beiden Dateien mit `timeout:` von 60 s stehen nach Inhalt im Text, nicht nach Zeilennummer.
  - Punkt (1) enthält den Halbsatz „die Frist wird zwischen den Abfragen geprüft; eine Bedingung, die selbst hängt, wird nicht abgebrochen“ (STD-DOC-05, Nachtrag aus Runde 4): Er ist konsistent mit dem Dartdoc von `waitTimeout`, `until` und `untilAsync` (Verhalten unverändert).
  - Punkt (4) nennt fünf Fundstellen: Die fünfte (`pen-Test/tests/pt_invite_race_e2e_test.dart`, Bedingung „Link M gültig“, Wartebedingung `a.family!.member(m.userId!)!.request == RequestCheck.valid`, am Baum Zeile 108) stammt aus der Fix-Liste Runde 3, Punkt 4. AC-011 zählt die bekannten werfenden
    Bedingungen auf, ohne die Liste abzuschließen; die Ergänzung ist mit dem Wortlaut vereinbar. Der Nachtrag nennt die Datei nur, `pen-Test/` wird nicht geändert (AC-012).
  - Die Zeilenangaben zu `test_api` sind Angaben zu Version 0.7.14; bei einem Paketwechsel in `pubspec.lock` sind sie neu zu belegen (Risiken).

- **T7, `User E2E Test/Codetestplan_Offene_Issues.md`** (im Baum, gestagt; Herausgeber; Anker am Stand `1629fe1b`, siehe „Bezug“):
  - Zeile „Stand“ (nach Inhalt: die einzige Zeile, die mit `Stand:` beginnt; Zeile 3): Der Zeilenanfang `Stand: 2026-12-15 (Eintrag #715, PR 2a), ` bleibt unverändert, ebenso alles bis `2026-12-13 (Eintrag #715), `.
    Vorgesehen war allein die Einfügung von `2026-12-13 (Eintrag #701), ` unmittelbar hinter `2026-12-13 (Eintrag #715), ` und vor `2026-12-12 (Einträge #709, #744), ` (Muster „Datum (Eintrag …)“ wie bei #709 und #744; bei gleichem Datum nach dem Eintrag #715). Ergebnis nach Grundfassung:
    `Stand: 2026-12-15 (Eintrag #715, PR 2a), 2026-12-19 (Eintrag #686), 2026-12-13 (Eintrag #715), 2026-12-13 (Eintrag #701), 2026-12-12 (Einträge #709, #744), 2026-12-04 (Einträge #655, #659, #635), …`; der Rest der Zeile ist unverändert.
    **Im Baum zusätzlich** (Herausgeber): `2026-12-21 (Eintrag #701, E2E-Test deaktiviert), ` hinter `2026-12-19 (Eintrag #686), ` (Befund B-3; verträglich mit AC-010 und den Wächtern).
  - **Wächter der Zeile „Stand“** (beide müssen grün bleiben, deshalb steht die Einfügung nicht am Zeilenanfang und nicht vor `2026-12-13 (Eintrag #715)`): `test/docs/storage_domain_docs_test.dart`, Test „AC-092: Stand-Zeile beginnt mit …“ (Zeilen 270 bis 274)
    verlangt `startsWith('Stand: 2026-12-15 (Eintrag #715, PR 2a)')` (Konstante `_docDate` = `2026-12-15`) und `contains('2026-12-13')`; `test/docs/storage_format_docs_test.dart`, Test „AC-029: Codetestplan hat genau eine Zeile #715 …“ verlangt in der Zeile
    `contains('2026-12-13')` und `contains('#715')`. Beide bleiben erfüllt: Der Anfang ist unverändert, `2026-12-13` und `#715` bleiben erhalten (Testquellen und Zeile am 21.12.2026 gelesen).
  - Neue Zeile in Gruppe A **unmittelbar nach der Zeile `| #744 …`** (AC-010: „nach der Zeile #744“; im Baum Zeile 77, davor `| #744` in 76, danach `| #715` in 78 und `| #686` in 79 als letzte Zeile der Gruppe; die Zeilen `#715` und `#686` bleiben unverändert, es gibt keine zweite Zeile mit `| #715`,
    was AC-029 und AC-092 verlangen). Genau eine Zeile mit `| #701` am Anfang, vier Spalten, kein `|` im Text. Die Platzhalter `<what>` stehen in Backticks (sonst blendet Markdown sie als HTML aus).
    **Grundfassung des Wortlauts** (Stand 20.12.2026; die Spalte „Code-Test“ ist konsistent mit „Ausnahmen von den Standards“: der eingecheckte E2E-Test ist ohne die Änderung nicht rot; Rot-Beleg wäre die Tester-Kopie nach AC-008; begründete Ausnahme von STD-TEST-02):

~~~text
| #701 Stufe 1: `E2e.until` und `E2e.untilAsync` nennen eine werfende Wartebedingung; null-sichere Bedingungen in `gateway_invite` (Nachtrag zu E-36) | `test/e2e/e2e_support_test.dart` (4 Tests, ohne Docker und ohne `FN_E2E`, laufen in `flutter test` und in der CI): Test 1 und 2 (AC-001, AC-002: eine werfende Bedingung endet sofort mit `StateError` und der Meldung `Wartebedingung wirft (<what>): …` und dem ursprünglichen Stack, mit und ohne `what`; auch wenn sie erst beim dritten Aufruf wirft, bei `untilAsync` auch, wenn eine Bedingung ohne `async` schon beim Aufruf synchron wirft; auch wenn sie keinen `TypeError`, sondern einen `StateError('Keine Daten')` wirft (Teilfälle `W1c` synchron, `W2d` als `async`-Bedingung; sie trennen `catch (e, st)` ohne `on`-Klausel von einem zu engen `on TypeError catch`)) rot ohne die Änderung an `e2e_support.dart` (dort `TypeError` statt `StateError` mit Namen, bei `W1c` und `W2d` der rohe `StateError` ohne Namen); Test 3 und 4 (AC-003, AC-004: Zeitüberschreitung bleibt `Zeitüberschreitung: <what>`, eine wahr werdende Bedingung kehrt zurück) sind Charakterisierungstests des unveränderten Verhaltens und schon ohne die Änderung grün (AC-009); STD-TEST-02 gilt für sie nicht. `test/e2e/gateway_invite_e2e_test.dart`, Test „#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)“ (A's Sync angehalten, B sieht die Anfrage von D, A noch nicht, die null-sichere Bedingung auf A wartet): Der eingecheckte Test schreibt alle Bedingungen null-sicher und ist deshalb ohne die Änderung nicht rot, auch gegen `main` grün; er ist ein Regressionsmuster für die Wartebedingung auf A. Rot ist nur die Kopie des Testers mit der letzten Bedingung im alten Wortlaut (`a.family!.member(d.userId!)!.request`, nicht eingecheckt, AC-008): Lauf (a) ohne die Änderung an `e2e_support.dart` mit „Null check operator used on a null value“, Lauf (b) mit ihr mit `StateError` `Wartebedingung wirft (…)`. Begründete Ausnahme von STD-TEST-02: Der Rot-Beleg ist der Tester-Lauf, nicht der eingecheckte Test; grün mit allen Änderungen; nur mit Docker (`tool/e2e.sh`) belegbar | Ohne Test mit der AC-ID im Namen (Ausnahme von STD-TEST-01), belegt per Review bzw. Tester-Lauf: AC-005, AC-006, AC-008, AC-009, AC-010 bis AC-012. Echte Wartezeit in Test 3 und 4 sowie im Fall „wirft erst beim dritten Aufruf“ in Test 1 und 2 (Ausnahme von STD-TEST-04, Annahme A-02: die Wartefunktion ist selbst zeitgebunden; Schranken 250 ms bis 5 s). Pflichtteil `flutter analyze`, `flutter test`, `tool/e2e.sh` (Matrix-Ablauf; der neue Test läuft unter der 30-s-Testuhr, Laufzeit im PR). Offen (Stufe 2, nach #710): `@Timeout` in den E2E-Dateien, Test 5, Zeile P-4; das Issue bleibt offen (`Refs #701`, nicht `Closes`), die Abnahme „mehrfach grün, auch unter Last“ ist damit nicht erreicht. Die sieben umgestellten Bedingungen schützt nur der Review: Nimmt jemand das `?.` in einer bestehenden Zeile zurück, bleibt der neue Test grün. Werfende Bedingungen in `gateway_registration`, `gateway_contacts`, `gateway_cashbook`, `read_receipts` (#682) und `pen-Test/tests/pt_invite_race_e2e_test.dart` bleiben unverändert (Liste im Nachtrag zu E-36) | keiner |
~~~

  **Abgleich des Baums mit der Grundfassung (21.12.2026, gelesen):** Die Zeile im Baum entspricht ihr bis auf die Zusätze der Entscheidung 1 (B-4): (a) Spalte „Code-Test“ nach „… die null-sichere Bedingung auf A wartet)“ der Fettsatz „**Deaktiviert (`skip:`, auf Anweisung des Nutzers, 2026-12-21): nicht ausführbar, gilt als nicht getestet und zählt nicht als Beleg; die folgenden Angaben beschreiben den Entwurf des Tests.**“;
  (b) Spalte „Lücke“: „`tool/e2e.sh` (Matrix-Ablauf; der neue Test ist übersprungen, solange das `skip:` steht)“ statt „… der neue Test läuft unter der 30-s-Testuhr, Laufzeit im PR)“. Die Zeile „Stand“ hat den Zusatzeintrag (B-3). **Befund B-1** (Spalte „Lücke“ führt AC-008 weiter unter „belegt per Review bzw. Tester-Lauf“) siehe „Abgleich Baum und Entwurf“.
  Die Zeile P-4 und alle anderen Zeilen bleiben unverändert (AC-010; Stat `3 +-` = zwei Zeilen für die geänderte Zeile „Stand“ plus die neue Zeile `| #701`).
  Begründung der Position: AC-010 verlangt „nach der Zeile #744“; die Einfügung dort lässt das Tabellenende (jetzt `| #686`) frei, an dem die zweite Orchestrator-Spur und #715 (PR 2b) Zeilen ergänzen können (weniger Zusammenführungskonflikte).
  **Passt die Zeile zur Fassung mit (5) und zur Deaktivierung?** Ja, bis auf B-1: Sie verweist für die werfenden Bedingungen auf die „Liste im Nachtrag zu E-36“ (Punkt (4)), führt Test 1 und 2 als „rot ohne die Änderung an `e2e_support.dart`“ (belegt: Test 1 und 2 rot ohne T1, grün mit T1) und hält `@Timeout`/Test 5/P-4 als offen (Stufe 2). Die Deaktivierung gibt sie richtig wieder: „nicht ausführbar, gilt als nicht getestet und zählt nicht als Beleg“, mit dem Hinweis, dass die folgenden Angaben den Entwurf des Tests beschreiben (damit auch die Aussagen zu AC-008 und zur Ausnahme von STD-TEST-02). Eine eigene Erwähnung von (5) ist nach AC-010 nicht verlangt.

## Risiken
| Risiko | Gegenmaßnahme |
|---|---|
| Zeitabhängige Unit-Tests (A-02) flackern unter CI-Last | Schranken 5 s (nur der Abbruch durch die werfende Bedingung hat 2 s, im Fall „dritter Aufruf“ bei erwarteten 0,3 s); Untergrenzen kleiner als die Fristen (250 ms bei 300 ms, 90 ms bei 100 ms); jeder Aufruf mit ausdrücklicher Frist (5 s in Test 1, 2 und 4; Test 3 setzt 300 ms und 100 ms und prüft nach oben gegen 5 s), damit ein Rückfall schnell und lesbar rot wird. Läuft nicht gegen die 30-s-Testuhr |
| **T3 ist deaktiviert (`skip: 'Deaktiviert auf Anweisung des Nutzers'`): AC-007 und AC-008 haben keinen Beleg; die Wartebedingung auf A („A weiß später als B“) ist durch keinen laufenden Test geschützt, und der Testcode kann unbemerkt altern** | Entscheidung des Herausgebers, im Entwurf, im Codetestplan (Fettsatz in der Zeile `| #701`, Eintrag in „Stand“) und im Nachtrag zu E-36 (Zusatzpunkt) als „nicht getestet, kein Beleg“ festgehalten; das Issue bleibt offen (`Refs #701`, nicht `Closes`). Der Test bleibt als Entwurf im Baum und ist durch Entfernen des `skip:` wieder aktiv; dann gelten Verfahren Schritt 4 und die Belege dieses Entwurfs, und die drei Stellen (Codetestplan-Zeile, Zeile „Stand“, Nachtrag) sind nachzuziehen. Restrisiko: Der Begründungstext des `skip:` nennt weder Issue noch Frist; wer das `skip:` findet, braucht die beiden Dokumente, um den Zusammenhang zu verstehen |
| Der Zusatz zur Deaktivierung in den Dokumenten (B-1 bis B-4) bleibt unstimmig (AC-008 als „belegt“ geführt, doppelte Nummer (5), zwei Einträge zu #701 in „Stand“) | Befunde im Entwurf dokumentiert; Entscheidung beim Herausgeber; keiner betrifft Code oder die Wächter (AC-029, AC-092 bleiben erfüllt); der Tester prüft sie im Review der Dokumente |
| Der Branch-Name im Baum (`fix/701-e2e-until-wartebedingung`) weicht von den Anforderungen (`fix/701-e2e-wartebedingungen`) ab (B-5) | Sache des PR-Erstellers (Herausgeber); der Inhalt ist nicht betroffen |
| Der E2E-Test scheitert nach dem Entfernen des `skip:` unter Last an der 30-s-Testuhr (Q-01; M1 aus #710 ist nicht behoben) | Keine Änderung der Grenze in diesem Run. Dann misst der Tester die Laufzeit beider Tests; Regel für wackelige Tests: einmal wiederholen, beide Läufe nennen, in #701 vermerken. Der Test hat denselben Aufbau wie der Nachbartest (17 s unter Last 150 laut Issue). Punkt (5) des Nachtrags erklärt, warum die Meldung dann nicht die Wartebedingung nennt |
| Die Lage „A kennt D noch nicht“ tritt nicht ein (z. B. wenn ein Pfad A doch erreicht) | Gilt erst nach dem Entfernen des `skip:`: `expect(…, isNull, reason: …)` macht das sichtbar: Der Test ist dann rot mit Begründung, nie grün ohne Aussage. Im Referenzlauf des Issue-Autors war die Lage deterministisch (A kennt D: null) |
| A-04: zweites `backgroundSync = true` im Teardown (SDK nicht prüfbar) | Entschieden und umgesetzt, nicht mehr offen: Das Teardown im Test ist bedingt (`syncPaused`, Form unter T3; am Dateistand nachgesehen), ein zweites `true` kommt nie vor. Der Tester prüft nur im Review, dass das Teardown bedingt ist. Restrisiko: Das bedingte Teardown selbst wäre falsch geschrieben (Merker zu früh gelöscht); die Reihenfolge im Test (Merker vor dem Anhalten gesetzt, nach dem Wiedereinschalten gelöscht, am Dateistand nachgesehen) und das Review decken das ab; die Wirkung ist wegen des `skip:` nicht beobachtbar |
| Die Zeilenangaben zu `test_api` 0.7.14 in Punkt (5) stammen vom Herausgeber, der Entwurf hat sie nicht selbst am Pub-Cache gelesen; sie veralten bei einem Paketwechsel in `pubspec.lock` | Die Version steht ausdrücklich im Nachtrag (0.7.14, Eintrag in `pubspec.lock`), damit der Bezug erkennbar bleibt; der Tester kann die zwei lesenden Befehle als Gegenprobe ausführen (optional, keine Bedingung); weicht die Ausgabe ab, werden die Zeilenangaben im Nachtrag angepasst, nicht der Sinn von (5). Die Aussage zur Testuhr beruht zusätzlich auf Hinweis 2 der Prüfer („Die Uhr läuft seit dem letzten heartbeat() …“) |
| Der Baum weicht später vom Entwurf ab (weitere Änderungen an den gestagten Dateien, Patch nicht wortgetreu, Skizze und Baum auseinander) | Skizze T1 und Tabelle T2 sind festgeschrieben und werden nicht mehr geändert; der Baum entspricht ihnen (gelesen, 21.12.2026). Der Implementierer gleicht vor dem Code-Gate gegen `git diff --cached` ab und meldet Abweichungen, statt sie anzupassen („Was der Implementierer tut“, 2). Ohne T1 wären Test 1 und 2 in `e2e_support_test.dart` rot |
| T3 schützt die sieben bestehenden Zeilen nicht: Nimmt jemand das `?.` dort zurück, bleibt der neue Test grün; er ist auch ohne die Änderung nicht rot (Ausnahme von STD-TEST-02) und läuft zurzeit gar nicht | bekannt (Hinweis der Prüfer), im Codetestplan vermerkt; Schutz durch AC-006-Suche im Review. Kein Wächtertest (Umfang, AC-012) |
| Ein künftiger Umbau verschiebt `cond()` in `_checkedAsync` aus dem `try` (der Fall einer Bedingung ohne `async`, die synchron wirft, ließe den rohen Fehler durch) | Test 2, Teilfall `W2c`, ist dann rot; die Form ist im Entwurf verbindlich festgeschrieben (T1) |
| Ein künftiger Umbau verengt das `catch (e, st)` in `_checked` oder `_checkedAsync` zu `on TypeError catch` (andere Fehler, z. B. `StateError` oder `GatewayException`, kämen roh und ohne Namen an) | Test 1, Teilfall `W1c`, und Test 2, Teilfall `W2d`, sind dann rot (`StateError('Keine Daten')`); die Form ist im Entwurf verbindlich festgeschrieben (T1: keine `on`-Klausel) |
| Der neutrale Satz zur Testgrenze im Dartdoc von `waitTimeout` wird später mit einem Wert oder einer Zeilenangabe aus `test_api` ergänzt (AC-005: keine Minuten, kein `@Timeout`) | Der Satz nennt bewusst keinen Wert und keine Quelle (Suche nach `Minuten`, `minutes`, `@Timeout`); Wert und Beleg zur Testuhr gehören in den Nachtrag zu E-36, Punkt (5), und werden dort gepflegt |
| Rot-Gegenproben (Verfahren, Schritt 2) verändern den gestagten Stand oder hinterlassen Reste (Scratch-Ordner unter `test/`, nicht zurückgesetzte Dateien) | Verfahren unter „Abbildung AC → Umsetzung“: nur Kopieren von Dateien, kein `git checkout`/`restore`/`stash`/`reset`, `shasum` und `git diff --stat` vorher und nachher gleich. Ein früherer Scratch-Ordner `test/e2e_scratch701/` ist nicht mehr vorhanden (Glob am 21.12.2026: nur die 17 Dateien in `test/e2e/`). Vor dem Code-Gate: `git status` darf nur die fünf Dateien und `.quality/runs/` zeigen (AC-012); `e2e_support.dart` muss die Fassung mit T1 tragen |
| Die Einfügungen in die Zeile „Stand“ brechen die Wächter AC-092 (`storage_domain_docs_test.dart`, `startsWith` auf den Zeilenanfang) oder AC-029 (`storage_format_docs_test.dart`, `contains` von `2026-12-13` und `#715`) | Zeilenanfang bleibt unverändert, die Einfügungen stehen hinter `2026-12-13 (Eintrag #715), ` beziehungsweise hinter `2026-12-19 (Eintrag #686), `; beide Wächter laufen in `flutter test` (Pflichtlauf) und sind in der AC-Abbildung (AC-010) genannt; Testquellen und Zeile gelesen: erfüllt. Wer später den Anfang der Zeile verändert (z. B. #715 PR 2b), ändert auch AC-092; das ist dann dessen PR |
| Zusammenführungskonflikte mit der zweiten Spur (E15) und #715 (PR 2b) in `Codetestplan_Offene_Issues.md` (Zeile „Stand“, Gruppe A) und `ENTSCHEIDUNGEN.md` (E-36/E-37); die Zeile „Stand“ ist seit `766cf3ef` schon zweimal vorn ergänzt worden (#715 PR 2a, #686) | Einfügungen an kleinen, nach Inhalt benannten Stellen; wer später kommt, rebased (Auftrag). Keine Umformatierung bestehender Zeilen. Vor dem Anlegen des PRs prüft der PR-Ersteller die Anker (Zeilenanfang, `| #744`, Zeile vor `## E-37`) am dann aktuellen `main` erneut |
| Nachtrag und Codetestplan prüfen nur Wortlaute (Dokumenttests) | Review gegen AC-010/AC-011 in der Reihenfolge der Punkte (1) bis (5); `flutter test` (Dokumenttests, Wächter) grün |
| `tool/e2e.sh` läuft in dieser Sitzung nicht (Rahmen; Docker oder Bau von vodozemac nicht verfügbar) | AC-007 und AC-008 gelten als nicht getestet (nicht als bestanden), ebenso der Lauf-Teil von AC-006; die Übersetzung aller Aufrufer (AC-005) belegen `flutter analyze` und `flutter test`; `Refs #701` bleibt ohnehin |
| Fehlermeldung enthält Text des Originalfehlers (z. B. `GatewayException`) | nur Testausgabe, lokale künstliche Konten; keine Geheimnisse in den Bedingungen (Datenfluss) |
| Das Datum im Nachtrag ist das der Lauf-Anlage | so in AC-011 festgelegt; keine Entwurfsentscheidung |

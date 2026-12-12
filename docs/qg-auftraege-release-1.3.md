# Aufträge für `claude --agent qg-orchestrator` (Release 1.3, Ergänzung zu Block A)

Ergänzt `docs/qg-auftraege-block-a.md` um die Issues, die dort fehlen (Stand 12.12.2026, `main` @ `bedc3825`). Je Issue eine eigene Orchestrator-Sitzung (oder nacheinander in einer). Den Auftragstext unten einfügen, `<NR>`, `<BRANCH>` und `<ABSCHLUSS>` ersetzen und den Hinweis der Zeile anhängen.

**Voraussetzung für alle Zeilen: #709 ist gemergt** (`main` grün). Vorher nur #709 starten, mit dem eigenen Auftrag im nächsten Abschnitt. Danach als Erstes #744 (Zeile 0).

## Zuerst: #709 (macht `main` grün)

Vollständiger Auftrag, so einfügen. Empfohlen: #739 (Sprintplan) vorher mergen; nötig ist es nicht, weil #709 den Sprintplan nicht mehr ändert.

```text
Auftrag: GitHub-Issue #709 umsetzen. Vollständigen QG-Ablauf bis einschließlich Commit fahren.

Ausgangslage
- Die Lösung ist von zwei unabhängigen Agenten geprüft (beide OK) und steht in drei Kommentaren im Issue: `gh issue view 709 --comments`. Maßgeblich ist Fassung 5 vom 11.12.2026. Sie ergänzt Fassung 4 vom 10.12.2026, die vollständig gilt, soweit Fassung 5 sie nicht ersetzt (Abschnitt „Ebenfalls geändert“). Die „Hinweise der Prüfer für die Umsetzung“ zu Fassung 3 und zu Fassung 5 gelten beide. Die Lösung ist Anforderungs- und Entwurfsgrundlage.
- Stand der Lösung: `main` @ `bedc3825`. Ist `main` weitergelaufen, Zeilenangaben am aktuellen Stand prüfen und nach Inhalt verankern.
- Ursache: `store/` und `docs/export-compliance/` sind gelöscht (Entscheidung des Herausgebers vom 09.12.2026), 18 Testdateien lesen daraus, die CI hat 70 rote Tests.
- Die Ordner `store/` und `docs/export-compliance/` können lokal beim Herausgeber liegen, ebenso lokale Änderungen, z. B. an `tool/build_export_pdfs.py`: nicht anfassen, nicht stagen. Nie `git add -A`.

Wichtig für Design- und Code-Gate
- Das Entfernen der Tests ist die ausdrückliche Entscheidung des Herausgebers vom 09.12.2026 („Die Tests entfallen mit den Dateien“). Es ist keine Abschwächung im Sinne von STD-TEST. Es entfällt genau, was eine gelöschte Datei liest. Die vier Ausnahmen aus Fassung 3, Abschnitt 2.1, bleiben erhalten oder sind belegt doppelt. Jede andere Zusicherung bleibt unverändert.
- Kein Test wird übersprungen, gelockert oder auf „Datei fehlt, dann grün“ umgestellt.

Abweichung von der Lösung (Sprintplan inzwischen neu gefasst)
- `Sprint/sprint_1.3.md` NICHT ändern. Die in Fassung 4 und 5 genannten Stellen beziehen sich auf den Sprintplan vom 10.12. Der Sprintplan vom 12.12. (PR #739) enthält R2 als entschieden, D1 mit `.gitignore` und nicht mehr den falschen Satz „der Wächter aus #709 verbietet den Pfad“. Im PR als Abweichung nennen.

Regeln
- Branch `fix/709-tests-geloeschte-ordner` ab aktuellem `main` (`git fetch` vorher).
- Kein Release, kein Merge, keine Geheimnisse. `tool/`, `.github/`, `.claude/` nicht ändern. Die Punkte `release.yml:498` und `review-consistency.md:19` bleiben beim Herausgeber.
- `.gitignore`: genau die Zeilen `/store/` und `/docs/export-compliance/`, mit führendem Schrägstrich, im Abschnitt aus Fassung 5, 2.5.
- Wächter `test/tool/removed_paths_test.dart` mit zwei Tests (Fassung 4/5, 2.4):
  - Suchmuster und erwartete `.gitignore`-Zeilen aus zwei Teilen zusammengesetzt.
  - Testnamen ohne die fünf Präfixe.
  - Ein vorangestelltes `test/` zählt nicht als Treffer.
  - Neue Kommentare nennen nur Dateinamen ohne Ordner.
- Nummern:
  - `docs/ENTSCHEIDUNGEN.md`: nächste freie, heute E-116.
  - Testplan: Planversion 1.67, P-112.
  - Alle Nummern vor dem Commit am aktuellen Stand prüfen.
- Regressionstest: der Wächter, rot ohne Fix (beide Tests), grün mit Fix. Pflicht: `flutter analyze`, `flutter test` (ganze Suite, 0 fehlgeschlagen).
- Kein Matrix-Ablauf, also kein `tool/e2e.sh` und kein Plattform-Pflichtschritt.
- Belege aus Abschnitt 3 der Fassungen 4 und 5 im PR:
  - Vorher-/Nachher-Vergleich der Testnamen je gekürzter Datei (`--reporter json`). Für `cash_book_claims_test.dart` gegen `96968b40`, abzüglich der plangemäß entfallenden Tests.
  - Je ganz gelöschter Datei der Beleg, dass jedes `expect` eine gelöschte Datei liest.
  - Zahl bestandener Tests gegen 4950.
  - `git check-ignore -v` positiv und negativ, `git ls-files -ci --exclude-standard` leer.
  - Die zwei heute wirkungslosen Tests nennen.
- Danach nach CLAUDE.md Schritt 5 und 6: Testplan-Agent, getrennter Tester-Agent, PR mit `Closes #709`, CI abwarten (Job `build` grün), Ergebnis im Issue vermerken.
- Im PR nennen, dass Zeile 12 des Sprintplans („`main` ist rot“) mit dem Merge überholt ist.
- Nach dem PR in #684, #685, #563 und #636 je einen Kommentar mit Verweis auf #709 (Neubewertung nach dem Merge, Fassung 3, Abschnitt 5).

Bericht am Ende:
- Stand des QG-Runs: Stufe, Iterationen je Gate.
- Commit-SHA und `git show --stat`.
- Rot- und Grün-Beleg des Wächters mit Befehl und Ergebniszeile.
- Ergebniszeilen von `flutter analyze` und `flutter test` mit der Zahl vorher und nachher.
- Abweichungen von der Lösung im Issue.
- Nicht Ausgeführtes.
```

## Reihenfolge und Ketten

- **Kette l10n/Datenschutz:** #686 → #685 (Block A, Zeilen 4 und 5) → **#727 → #728 → #729**. Gleiche ARB-Dateien und Testdateien; gemergt oder gestapelt, nach jedem Stapeln `flutter gen-l10n` neu ausführen, Planversion und P-Nummer im Testplan zuletzt vergeben.
- **Kette Kontakte/Identität:** #675 (Block A, Zeile 7) → **#703 → #711**, gestapelt.
- **E2E:** #701 Stufe 1 → #710 → (Merge) → #701 Stufe 2.
- **Direkt nach #709:** #744. Ein kleiner Fix ohne Abhängigkeiten. Er nimmt der Abnahme von #701 einen Fehler unter Last ab und sollte deshalb vor den E2E-Läufen von #701 und #710 auf `main` sein.
- **Frei nach #709:** #715; #721 nach #626 (Block A, Zeile 12).
- **Nicht mehr in 1.3.0:** #730. Der Herausgeber hat es am 12.12.2026 nach „Release v1.4“ verschoben; Zeile 11 gilt für v1.4.

| Reihenfolge | Issue | Branch | Abschluss | Hinweis |
|---|---|---|---|---|
| 0 | #744 | `fix/744-gateway-nach-dispose` | `Closes #744` mit belegtem Code-Test und `tool/e2e.sh`, sonst `Refs #744` | Lösung vom 12.12.2026 (Fassung 3, 3 Iterationen) samt „Hinweisen der Prüfer“ (Iteration 3). Fünf Sperren auf `_disposed`: `_scheduleRefresh`, Eingang von `_refresh()`, `catch` und Schleife in `_refresh()`, `whenComplete` in `_firstRefresh`, `live_baseline.dart`. Der Code steht als Diff in der Lösung. Neue Testdatei `test/data/gateway_dispose_refresh_test.dart` mit T1, T1a, T2, T3, T4, ohne Docker. T1a zählt Timer über eine Zone aus `dart:async`, **kein `fake_async`** (stünde nicht in `pubspec.yaml`). T4 als `test()`, nicht als `testWidgets`. Gegenproben aus 3.3 in den PR (je eine Sperre entfernt). Schleifenbedingung und `live_baseline` als „ohne Test“ nennen. Codetestplan-Zeile #744, kein Plattform-Pflichtschritt. `tool/e2e.sh` Pflicht, dazu ein Lauf unter Last wie in #701. Er zählt auch für #701; bis #710 kann er an der bekannten 30-s-Grenze scheitern, für #744 zählt dann nur, dass „used after being disposed“ nicht mehr auftritt. Berührt `sdk_matrix_gateway.dart` wie #710: wer zuletzt kommt, rebased |
| 1 | #701 Stufe 1 | `fix/701-e2e-wartebedingungen` | `Refs #701` | Maßgeblich: Lösung **Fassung 2** vom 10.12.2026 (ersetzt Fassung 1); die „Hinweise der Prüfer“ zu Fassung 1 gelten weiter. Stufe 1 = T1, T2, T3, T6 (Tests 1 bis 4), T7, T8 ohne den Satz zur Testgrenze. Kommentar an `waitTimeout` für Stufe 1 anpassen (die 3-Minuten-Annotation kommt erst mit T5). T3 ist in der einzucheckenden Fassung noch nicht gelaufen: der Tester belegt Rot und Grün mit Docker. `tool/` nicht ändern (F5). `tool/e2e.sh` ist Pflicht (Docker verfügbar) |
| 2 | #710 | `fix/710-raum-im-sync` | `Closes #710` mit belegtem Code-Test und `tool/e2e.sh`, sonst `Refs #710` | Lösung Teile 1 bis 3 (Fassung 2, 09.12.2026), Entscheidungen F1 bis F6 und N1, Hinweise der Prüfer (Iteration 2). Rückkehr erst bei `finished`, nicht bei `cleaningUp`. V1 bis V8 (`test/data/room_ready_test.dart`) laufen nur mit vodozemac: der Tester führt sie mit `FN_VOD_LIB` aus und belegt, dass nichts übersprungen wurde. **`tool/e2e.sh` ergänzt der Herausgeber** (F2a), nicht der Orchestrator. Plattform-Pflichtschritte aus Abschnitt 6 ins Release-Gate |
| 3 | #701 Stufe 2 | `fix/701-e2e-testgrenze` ab `main`, **erst nach dem Merge von #710** (vorher macht die Annotation die Suite grün, obwohl die App 30 s hängt) | `Closes #701` nur mit den Abnahmeläufen aus 3.3 | T5, T6 Test 5, Rest von T7 und T8. Abnahme: `tool/e2e.sh` dreimal ohne Last, zweimal unter Last, kein Test erreicht 30 s. Ohne diese Läufe `Refs #701`. Überschneidung mit #682 (`read_receipts_e2e_test.dart`, Kopf der Datei): wer zuletzt kommt, rebased |
| 4 | #703 | `fix/703-gruppen-pin-nicht-beigetretene`, gestapelt auf den Branch von #675 | `Closes #703` mit belegtem `tool/e2e.sh`, sonst `Refs #703` | Lösung vom 09.12.2026 (Teile 1 bis 4, Fassung 5) **plus Neubewertung vom 11.12.2026**: Satz `f4account` in `privacyContactsBody` nach #728 anpassen (je nachdem, ob #728 schon gemergt ist; beide Fälle stehen in der Neubewertung), I-34 im Testplan nachziehen, Vermerke „überholt durch #703“ an den #728-Stellen. Tests in eigener Datei `test/data/identity_branch_703_test.dart`. `tool/e2e.sh` ist Pflicht (Matrix-Ablauf, neuer E2E-Fall). Prototyp-Diff aus der Lösung nur als Vorlage |
| 5 | #711 | `fix/711-pins-inaktive-ablage`, gestapelt auf `fix/703-…` | `Closes #711` mit `flutter analyze`, `flutter test` und `tool/e2e.sh` belegt, sonst `Refs #711` | Lösung **Fassung 10** (Teile 1 bis 4, 10 Iterationen, Iterationen 6 bis 10 vom Herausgeber freigegeben). Kein neues Format der Kontodaten. D1/D2/D3 in `identity_branch_703_test.dart` auf das behobene Verhalten umstellen (Erwartung `k4` bzw. `k3`), neue Tests aus Teil 4. Codetestplan-Zeile #711, Plattform-Pflichtschritt „keiner“ |
| 6 | #727 | `fix/727-datenschutz-kontakte`, nach #686 und #685 (gemergt oder gestapelt) | `Closes #727` | Entscheidungen des Herausgebers vom 11.12.2026 am Anfang der Lösung. `lib/l10n/gen/*` neu erzeugen. Ausnahme `allowedEn['privacyContactsBody'] = 'room ID'` in `terminology_test.dart` nach Inhalt verankern (#709 ändert die Datei an anderen Stellen). Positivliste nach #686: 19 Texte. Kein Matrix-Ablauf, kein `tool/e2e.sh`; einzige Geräteprüfung ist die Sichtprüfung I-34 im Release-E2E |
| 7 | #728 | `fix/728-datenschutz-kontakte-ergaenzungen`, nach #727 | `Closes #728` | Lösung **Fassung 6** (6 Iterationen, Iteration 6 vom Herausgeber freigegeben) mit der redaktionellen Berichtigung vom 11.12. (Verweise „#675 Punkt 1“ meinen #703). Ist #703 schon gemergt: Fassung des Satzes `f4account` aus der #703-Neubewertung übernehmen. Alle Belege nach #709, #686, #685, #727 neu erheben. Kein `tool/e2e.sh` |
| 8 | #729 | `fix/729-gruppe-annehmen-verlauf`, nach #728 | `Closes #729` | Lösung (2 Iterationen) und Stand-Kommentar vom 11.12.2026. Auch `docs/KONTAKTE.md:360–361` und Testplan I-25/I-29 mit altem Wortlaut nachziehen. Kein `tool/e2e.sh`, kein Plattform-Pflichtschritt |
| 9 | #715 | `feat/715-storage-format`, darauf gestapelt `feat/715-storage-domain` | PR 1: `Refs #715`, `Refs #120`; PR 2: `Closes #715`, `Refs #120` | Lösung Teile 1 bis 4, Entscheidungen F1 und F12, Nachtrag vom 11.12.2026. Ausgeliefert hinter `StorageFlags.enabled = false`. **`cryptography: 2.9.0`** exakt gepinnt (`pubspec.yaml`, `pubspec.lock`, `docs/ABHAENGIGKEITEN.md`): Wer von #563 und #715 zuerst kommt, trägt es ein; `pubspec.*` sind Governance-Dateien, der Herausgeber prüft genau diesen Diff; Nachweis nach STD-SEC-09 vorher. Pflicht zusätzlich `dart tool/check_lib_size.dart`. Kein `tool/e2e.sh`. WebCrypto ist Plattform-Pflichtschritt erst für die Freigabe des Schalters |
| 10 | #721 | `feat/721-whatsapp-trennung`, nach #626 | `Closes #721` und `Refs #121`, wenn A1 erteilt und A2 auf `main` ist (F5), sonst `Refs #721` | Lösung Teile 1 bis 3, Entscheidungen A1 (Skript im PR) und F2 (Flavors erst in C2), Nachträge vom 11. und 12.12.2026. **Kein WhatsApp-Code, keine Verhaltensänderung.** Das Prüfskript `tool/check_*.sh` ist Governance-Datei: der Herausgeber prüft es im PR. Neuer Eintrag E-76 in `docs/ENTSCHEIDUNGEN.md`. QG-Stufe voraussichtlich hoch (~18 Dateien). Pflicht zusätzlich `dart tool/check_lib_size.dart`; `tool/e2e.sh` empfohlen. Tester baut Web und macOS und ruft das Prüfskript (6.4) |
| 11 (v1.4) | #730 | `docs/730-kryptografie-inventar` | `Refs #730` (nie `Closes`) | Option A (Entscheidungen vom 11.12.2026): `docs/KRYPTOGRAFIE.md`, Eintrag „E-⟨nächste freie Nummer⟩ Post-Quanten-Kryptografie“ in `docs/ENTSCHEIDUNGEN.md`, Wächtertest mit den Negativfällen aus der Lösung, Folge-Issues #731 bis #738 schon angelegt (nicht neu anlegen). Einfügestellen nach Inhalt verankern. **Seit 12.12.2026 in Milestone „Release v1.4“**, nicht Teil von 1.3.0: erst nach dem Release 1.3.0 starten, PR-Milestone „Release v1.4“. Die Überschneidungen mit #715 und #563 (`docs/KRYPTOGRAFIE.md`, `cryptography`) hängen nicht an der Reihenfolge, laut den Nachträgen in beiden Issues nimmt #730 den Stand auf. Nummer in `docs/ENTSCHEIDUNGEN.md` beim Start neu bestimmen. Kein `tool/e2e.sh` |

## Auftragstext

Auftrag: GitHub-Issue #<NR> umsetzen. Vollständigen QG-Ablauf bis einschließlich Commit fahren.

Ausgangslage
- Die Lösung ist von zwei unabhängigen Agenten geprüft (beide OK) und steht als Kommentar im Issue: `gh issue view <NR> --comments`. Maßgeblich ist die in der Zeile genannte Fassung samt späteren Nachträgen, Neubewertungen und „Hinweisen der Prüfer“; sie ist Anforderungs- und Entwurfsgrundlage (Ursache, Änderung je Datei, Tests, Risiken, Ausgeschlossenes).
- Die Lösung nennt den Stand `main` @ `650d7aa8` oder `bedc3825`; ist `main` inzwischen weitergelaufen (insbesondere durch #709), Zeilenangaben vor der Umsetzung am aktuellen Stand prüfen und Stellen nach Inhalt verankern.
- Wächter aus #709: neue Testtexte und Kommentare unter `test/` und `integration_test/` ohne die Präfixe `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`.
- Fremde, unversionierte Dateien im Arbeitsbaum nicht anfassen, nicht stagen. Nie `git add -A`.

Regeln
- Branch `<BRANCH>` ab aktuellem `main` (`git fetch` vorher), bei gestapelten Branches ab dem genannten Branch; das Stapeln im PR nennen.
- Bestehende Tests nicht abschwächen. Kein Release, kein Merge, keine Geheimnisse. `tool/`, Workflows, `pubspec.*` nur, wo die Zeile es ausdrücklich vorsieht; der Herausgeber prüft diesen Diff.
- Regressionstest rot ohne und grün mit dem Fix. Pflicht: `flutter analyze`, `flutter test`; `tool/e2e.sh` bei Matrix-Abläufen Pflicht, Ablauf und Ausnahmen nach „E2E mit Docker“ unten.
- Nutzertexte über l10n (de und en). Weichen Verhalten oder Datenmodell ab: `docs/ENTSCHEIDUNGEN.md`, Testplan und `User E2E Test/Codetestplan_Offene_Issues.md` nachziehen.
- Danach nach CLAUDE.md Schritt 5 und 6: Testplan-Agent, getrennter Tester-Agent, PR mit `<ABSCHLUSS>`, CI abwarten, Ergebnis im Issue vermerken.

Bericht am Ende: Stand des QG-Runs (Stufe, Iterationen je Gate), Commit-SHA, `git show --stat`, Rot- und Grün-Beleg mit Befehl und Ergebniszeile, Ergebniszeilen von `flutter analyze`, `flutter test` und gegebenenfalls `tool/e2e.sh`, Abweichungen von der Lösung im Issue, nicht Ausgeführtes.

## E2E mit Docker (seit 12.12.2026)

Gilt für alle Aufträge hier und in Block A.

- **Docker ist auf dem MacBook verfügbar** (Docker Desktop 29.10.1). Läuft er nicht: `open -a Docker` und warten, bis `docker info` antwortet.
- **Referenzlauf:** `tool/e2e.sh` auf `main` @ `4c9678b6` vom 12.12.2026, ohne Last: `07:30 +126: All tests passed!`, Exit-Code 0, Dauer etwa 7,5 Minuten. Vermerkt in #701.
- **Pflicht** bei jedem Issue mit Matrix-Ablauf:
  - Das betrifft #675, #681, #701, #703, #710 und #711.
  - #682 braucht den Lauf ebenfalls, als Rot- und Grün-Beleg seiner Teständerung.
  - Der Tester-Agent führt `tool/e2e.sh` auf dem Commit des PRs aus und nennt die Ergebniszeile und die Last (`uptime`).
- **Rot wegen der Änderung:** Der Testschritt ist fehlgeschlagen. Zurück zu CLAUDE.md Schritt 6 („Fehlgeschlagen“), nicht mit `Refs` weiter.
- **Rot in einem der Tests, die #701 als wackelig nennt:**
  - Betroffen sind `gateway_security` (#138), `gateway_invite` und `gateway_family`.
  - Den Lauf einmal wiederholen und beide Läufe im PR nennen.
  - Ein grüner Wiederholungslauf zählt nur, wenn der rote Test die Änderung nicht berührt.
  - Ergänzend im Issue #701 vermerken: Testname, Meldung, Last.
- **`Refs` statt `Closes`** nur noch, wenn `tool/e2e.sh` aus einem Grund außerhalb der Änderung nicht läuft. Gemeint sind Docker, das Synapse-Image oder der Bau von vodozemac. Grund und Ausgabe stehen dann im PR, der Schritt gilt als nicht getestet.
- Die Synapse-Container räumt das Skript am Ende selbst ab. Ein abgebrochener Lauf hinterlässt sie, dann `tool/synapse/password_variants.sh down; tool/synapse/down.sh` aufrufen.

## Hinweise zu Block A (`docs/qg-auftraege-block-a.md`)

- Zeile 13 (#681): Die Klärung „Schemaänderung für 1.3.0 ausgeschlossen“ ist erledigt. Der Herausgeber hat #681 am 11.12.2026 ausdrücklich für 1.3.0 entschieden (Migration v11, kein Downgrade auf Builds vor 1.3.0, Plattform-Pflichtschritt „Migration mit großem Bestand“).
- Zeile 14 (#604): nimmt Migration v12, nach #681.
- Alle Block-A-Zeilen nennen `main` @ `0e2a4a02`; seitdem ist `main` weitergelaufen, insbesondere durch #709.

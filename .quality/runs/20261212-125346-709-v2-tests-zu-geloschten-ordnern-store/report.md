# Quality-Gate-Bericht — #709 (v2): Tests zu gelöschten Ordnern store/ und docs/export-compliance/ entfernen, Wächter und .gitignore

| Feld | Wert |
|---|---|
| Run | `20261212-125346-709-v2-tests-zu-geloschten-ordnern-store` |
| Komplexität | **high** (Gegenprüfung: high) |
| Ausführungsstufe am Ende | **high** – Opus 5.5 · high (claude-opus-5-5 / high) |
| Anforderungen | v1, 40 AC, freigegeben von Carpe Asrael (2026-12-12T13:39:26.777Z) |
| Freigabe zur Implementierung | 2026-12-12T16:43:50.064Z, Stufe high |
| Code-Gate | BESTANDEN 2026-12-12T18:15:47.653Z, Stand `ed6e4ed92057535d01b49f8d5a3f57e52b2d36fce58fa5887f9f580a416c1c05` |

## Iterationen und Eskalation

| Phase | Iterationen gesamt | davon ohne Einigung | Hochsetzungen |
|---|---|---|---|
| req | 2 | 0 | — |
| design | 4 | 3 | — |
| code | 1 | 0 | — |

### Stufenverlauf

- 2026-12-12T12:54:14.756Z: — → **high** (Komplexität)

## Gegenprüfung Phase „req“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| req | A | PASS | `qg-reqcheck-high` | claude-opus-5-5 | 0/0/0/5 |

## Gegenprüfung Phase „design“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/4 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/1 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/1 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/1 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/3 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/3 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/4 |

## Gegenprüfung Phase „code“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| acceptance | A | PASS | `qg-rev-acceptance-a-high` | claude-opus-5-5 | 0/0/0/3 |
| acceptance | B | PASS | `qg-rev-acceptance-b-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/3 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/4 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/1 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/1 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/2 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/1 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/4 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/2 |

## Rückverfolgbarkeit AC → Test

| AC | Testdateien |
|---|---|
| AC-001 | `test/tool/removed_paths_test.dart` |
| AC-002 | `test/tool/removed_paths_test.dart` |
| AC-003 | `test/tool/removed_paths_test.dart` |
| AC-004 | `test/tool/removed_paths_test.dart` |
| AC-005 | `test/tool/removed_paths_test.dart` |
| AC-006 | `test/l10n/notifications_claim_test.dart` |
| AC-007 | `test/l10n/wording_test.dart` |
| AC-008 | `test/l10n/privacy_summary_claims_test.dart` |
| AC-009 | `test/l10n/terminology_test.dart` |
| AC-010 | `test/store/play_screenshots_test.dart` |
| AC-011 | `test/tool/removed_paths_test.dart` |
| AC-012 | `test/tool/removed_paths_state_test.dart` |
| AC-013 | `test/tool/removed_paths_test.dart` |
| AC-014 | `test/tool/removed_paths_test.dart` |
| AC-015 | `test/tool/removed_paths_test.dart` |
| AC-016 | `test/tool/removed_paths_test.dart` |
| AC-017 | `test/tool/removed_paths_test.dart` |
| AC-018 | `test/tool/removed_paths_test.dart` |
| AC-019 | `test/tool/removed_paths_test.dart` |
| AC-020 | `test/tool/removed_paths_test.dart` |
| AC-021 | `test/tool/removed_paths_test.dart` |
| AC-022 | `test/tool/removed_paths_test.dart` |
| AC-023 | `test/tool/removed_paths_test.dart` |
| AC-024 | `test/tool/removed_paths_state_test.dart` |
| AC-025 | `test/tool/removed_paths_state_test.dart` |
| AC-026 | `test/tool/removed_paths_state_test.dart` |
| AC-027 | `test/tool/removed_paths_state_test.dart` |
| AC-028 | `test/tool/removed_paths_state_test.dart` |
| AC-029 | `test/tool/removed_paths_test.dart` |
| AC-030 | `test/tool/removed_paths_test.dart` |
| AC-031 | `test/tool/removed_paths_test.dart` |
| AC-032 | `test/tool/removed_paths_test.dart` |
| AC-033 | `test/tool/removed_paths_test.dart` |
| AC-034 | `test/tool/removed_paths_test.dart` |
| AC-035 | `test/tool/removed_paths_test.dart` |
| AC-036 | `test/tool/removed_paths_test.dart` |
| AC-037 | `test/tool/removed_paths_test.dart` |
| AC-038 | `test/tool/removed_paths_test.dart` |
| AC-039 | `test/tool/removed_paths_test.dart` |
| AC-040 | `test/tool/removed_paths_test.dart` |

## Abnahme nach der Implementierung

| AC | Prüfer A | Prüfer B |
|---|---|---|
| AC-001 | PASS — '#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)' grün (JSON-Lauf); nur dart:io und f | PASS — '#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)' grün; Imports nur dart:io und flutt |
| AC-002 | PASS — '#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen (AC-002 | PASS — '#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen (AC-002 |
| AC-003 | PASS — '#709 der Wächter enthält keines der Muster als Literal (AC-003)' grün; Kopfkommentar beschreibt die | PASS — '#709 der Wächter enthält keines der Muster als Literal (AC-003)' grün; Kopfkommentar beschreibt die |
| AC-004 | PASS — Grün mit Fix: Wächter 4/4, Zustandstests 6/6. Rot ist statisch nachvollzogen: auf 3016bd43 nennen 20 | PASS — Grün mit Fix: Wächter 4/4 und Zustandstests 6/6 (je mehrfach gelaufen). Rot auf 3016bd43 aus dem Inh |
| AC-005 | PASS — '#709 Grenzfälle des Musters (AC-005)' grün; Beispiele aus zwei Literalen zusammengesetzt; Kontrolld | PASS — '#709 Grenzfälle des Musters (AC-005)' grün; Beispiele aus benachbarten Literalen; Kontrolldatei übe |
| AC-006 | PASS — notifications_claim_test.dart de und en '#296, E-88: privacy5Body … (AC-006)' grün; je 5 Begriffe; M | PASS — notifications_claim_test.dart: de und en '#296, E-88: privacy5Body nennt … (AC-006)' grün; fünf Begr |
| AC-007 | PASS — wording_test.dart 'E-112: eventReadOnly nennt Moderatoren … (AC-007)' grün; nutzt die Variable de | PASS — 'E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)' grün; nutzt die v |
| AC-008 | PASS — privacy_summary_claims_test.dart de und en 'privacyPublisherBody: nicht leer, genau eine E-Mail-Adre | PASS — de und en 'privacyPublisherBody: nicht leer, genau eine E-Mail-Adresse, sie steht je ARB genau einma |
| AC-009 | PASS — terminology_test.dart '6 der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009)' grün, mit bei | PASS — '#659 … 6 der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009)' grün, innerhalb der Gruppe # |
| AC-010 | PASS — play_screenshots_test.dart '#349 die Reihenfolge beginnt mit den vier Funktionen des Issues (AC-010) | PASS — '#349 die Reihenfolge beginnt mit den vier Funktionen des Issues (AC-010)' grün |
| AC-011 | PASS — privacy_sections_test.dart nicht im Diff und im Lauf grün | PASS — privacy_sections_test.dart unverändert (nicht im Diff), 16/16 grün, einschließlich 'Kontakte (K6) ei |
| AC-012 | PASS — '#709 die acht entfernten Testdateien gibt es nicht mehr (AC-012)' grün; die Löschungen im Diff sind | PASS — '#709 die acht entfernten Testdateien gibt es nicht mehr (AC-012)' grün; Diff: genau 8 Löschungen un |
| AC-013 | PASS — Diff: Bildgruppen, Bildvergleich, _locales, _maxBytes, _dir, _chunks und dart:typed_data entfernt; K | PASS — play_screenshots_test.dart 19/19 grün; Bildgruppen, _locales, _maxBytes, _dir, _chunks und dart:type |
| AC-014 | PASS — Diff: Gruppe 'Store-Datenschutzerklärung', Test zur Sperre und Import cash_book.dart entfernt; _flat | PASS — cash_book_claims_test.dart lädt wieder, 6/6 grün; Gruppe, Test von Zeile 154 und Import cash_book.da |
| AC-015 | PASS — Diff: beide Store-Tests entfernt, Kommentar nachgezogen; Lauf grün | PASS — terminology_test.dart 8 Tests (7 bleibende + Test 6) grün; beide Store-Tests entfernt; Kommentar nac |
| AC-016 | PASS — _files enthält genau 4 Einträge; die 6 Tests grün | PASS — _files enthält genau die zwei ARB-Dateien, README.md und Concept.md; 6/6 grün |
| AC-017 | PASS — Diff: 2 Tupel der Exportunterlagen und der Test zu den Store-Erklärungen entfernt; Test 'Store-Angab | PASS — zwei Tupel zu den Exportunterlagen und der Store-Test entfernt; 14/14 grün, 'Store-Angaben und Dokum |
| AC-018 | PASS — Diff: 2 Tests entfernt, Kopfkommentar nachgezogen; 8 Tests grün | PASS — metadata_claims_test.dart 8/8 grün; zwei Tests zur Erklärung entfernt; Kopfkommentar nachgezogen |
| AC-019 | PASS — 18 Tests grün, keine weiteren Änderungen am Namen | PASS — privacy_summary_claims_test.dart 18/18 grün; nur der Herausgeber-Test ersetzt (AC-008) |
| AC-020 | PASS — Diff: 2 Tests und _flat entfernt, Kopfkommentar mit STORE.md; Lauf grün | PASS — read_receipts_claim_test.dart 8/8 grün; _flat und zwei Tests entfernt; Kommentar nennt STORE.md |
| AC-021 | PASS — Diff: 2 Tests und _flat entfernt; 4 Tests grün | PASS — restore_chat_claim_test.dart 4/4 grün; _flat und zwei Tests entfernt |
| AC-022 | PASS — Diff: 2 Tests und _flat entfernt; 6 Tests grün | PASS — anniversaries_claim_test.dart 6/6 grün; _flat und zwei Tests entfernt |
| AC-023 | PASS — Diff: in beiden Dateien nur eine Kommentarzeile geändert | PASS — Diff: in architecture_contacts_test.dart und store_screenshots_test.dart ändert sich je nur eine Kom |
| AC-024 | PASS — '#709 .gitignore enthält den Abschnitt … wörtlich (AC-024)' grün; .gitignore Zeilen 80 bis 84 direkt | PASS — '#709 .gitignore enthält den Abschnitt … wörtlich (AC-024)' grün; Diff: fünf Zeilen am Ende nach .qu |
| AC-025 | PASS — '#709 git schließt beide Ordner über .gitignore aus … (AC-025)' grün (223 ms); git ls-files -ci --ex | PASS — '#709 git schließt beide Ordner über .gitignore aus … (AC-025)' grün; git ls-files -ci --exclude-sta |
| AC-026 | PASS — '#709 E-116 steht genau einmal … (AC-026)' grün; Inhalt (a) bis (f) im Diff geprüft; keine MARKE:-Ze | PASS — '#709 E-116 steht genau einmal … (AC-026)' grün; Inhalt (a) bis (f) gegen design.md D1 durchgesehen, |
| AC-027 | PASS — '#709 docs/STORE.md beginnt mit dem Hinweis … (AC-027)' grün; numstat docs/STORE.md 2 0, also 0 gelö | PASS — '#709 docs/STORE.md beginnt mit dem Hinweis … (AC-027)' grün; Diff STORE.md +2/−0; privacy_full_poli |
| AC-028 | PASS — '#709 README verlinkt die veröffentlichte Datenschutzerklärung … (AC-028)' grün; Halbsatz in Release | PASS — '#709 README verlinkt die veröffentlichte Datenschutzerklärung … (AC-028)' grün; Halbsatz im Abschni |
| AC-029 | PASS — Diff ARCHITEKTUR.md: Halbsatz ersetzt durch 'liegen nicht mehr im Repository (#709)'; docs_consisten | PASS — Diff ARCHITEKTUR.md: Halbsatz durch 'liegen nicht mehr im Repository (#709)' ersetzt; docs_consisten |
| AC-030 | PASS — Word-Diff: Vermerk in TESTPLAN_KONTAKTE.md Zeile 101, 104 und 105 (nur bei release_notes_test und pr | PASS — Diff: Vermerke in TESTPLAN_KONTAKTE.md Zeile 101, 104 und 105 (105 nur bei release_notes_test und pr |
| AC-031 | PASS — Diff OFFEN.md: 'store/: nicht mehr im Repository (#709)', der Teil zu STORE.md bleibt | PASS — Diff OFFEN.md: '`store/`: nicht mehr im Repository (#709)', der Teil zu docs/STORE.md bleibt |
| AC-032 | PASS — Word-Diff Testplan: Kopfzeile 1.67 (12.12.2026), Historie 1.67, P-112, G-03, G-06, B-19 (a) bis (c), | PASS — word-diff Testplan: Planversion 1.67 (12.12.2026), Historienzeile 1.67, P-112, G-03, G-06, B-19 (a)( |
| AC-033 | PASS — Diff Checkliste: K6 (3) mit 'entfällt seit #709' | PASS — word-diff Checkliste Zeile 58: '(entfällt seit #709)' hinter 'lesen' und hinter 'übernehmen' wie im  |
| AC-034 | PASS — Diff Codetestplan: Stand-Zeile ergänzt, neue Zeile #709 mit 2+2 und 6 Tests, Vermerke in den Zeilen  | PASS — word-diff Codetestplan: Stand-Zeile ergänzt; neue Zeile #709 in Gruppe A (Zeile 75, vor Gruppe B in  |
| AC-035 | PASS — Ausnahmen geprüft: Ausnahme 1 und 4 mit privacy_sections_test grün, Ausnahme 2 mit AC-006 grün, Ausn | PASS — Die acht Dateien sind gelöscht; alle vier Ausnahmen sind nachweislich abgedeckt (AC-006, AC-007, pri |
| AC-036 | PASS — Diff-Hunks je gekürzter Datei zeigen nur die geplanten Entfernungen und Umbenennungen (AC-008 bis AC | PASS — Namensvergleich mit git grep (3016bd43 gegen Index) für cash_book, terminology, metadata, avatar_pho |
| AC-037 | PASS — Diff cash_book: 'if (CashBookFlags.enabled) return;' entfernt; die Fälle in contacts_drafts sind mit | PASS — git grep 3016bd43: cash_book Zeile 155, contacts_drafts Zeile 242, 258 und 218 mit 'if (…Flags.enabl |
| AC-038 | PASS — flutter analyze => 'No issues found!' | PASS — flutter analyze --no-pub: 'No issues found!' |
| AC-039 | PASS — flutter test => +4996 ~130, 0 Fehler, 0 Ladefehler. Rechnung: 4972 vorher + 11 (gekürzte Dateien ink | PASS — Ganze Suite: 4996 bestanden, 130 übersprungen, 0 rot, 0 Ladefehler, Exit 0; das entspricht 4972 + 24 |
| AC-040 | PASS — Diff nur an den 35 erwarteten Dateien; kein skip:, .skip oder neues 'Datei fehlt, dann grün'; kein Ü | PASS — Diff: 35 Dateien, nur aus 'Erwartete Änderungsbereiche'; kein neues skip, .skip oder existsSync auße |

## Hinweise (INFO)

- [acceptance/A] Der Lauf der ganzen Suite des Orchestrators ist unvollständig (+4814 ~130 -1)
- [acceptance/A] Rohausgaben von O-1 und O-2 fehlen noch
- [acceptance/A] Pflichtangaben im PR-Text erst nach dem PR prüfbar
- [acceptance/B] Rohausgaben der Rot-Läufe O-1 und O-2 fehlen noch
- [acceptance/B] Pflichtangaben aus AC-040 (a)/(b) und Belege für AC-035 bis AC-037 sowie AC-039 stehen erst im PR
- [docs/A] Kopfkommentar 'aus zwei Literalen' trifft auf drei- und vierteilige Beispiele in Test 4 nicht wörtlich zu
- [docs/A] Grenzen nennen die Umgehung über benachbarte Literale nicht ausdrücklich
- [docs/A] Satz 'Längen sind gegen die Store-Grenzen geprüft' bleibt nach AC-027 unverändert
- [docs/B] Header comment names only runtime-composed paths as a bypass, not adjacent literals
- [docs/B] File header is a /// block directly before the doc comment of _removedTests
- [docs/B] E-116 has no 'Verworfen' bullet, although the file preamble names the format 'Frage · gewählt · verworfen · Begründung'
- [docs/B] Unrelated timing failure when the whole suite runs under load
- [performance/A] Process.runSync ohne Zeitlimit: das Zeitlimit von flutter test kann einen hängenden git-Aufruf nicht abbrechen
- [performance/B] Process.runSync has no timeout, and the flutter test timeout cannot interrupt it
- [security/A] Entfernte Ordnerinhalte bleiben in der git-Historie
- [security/A] git wird über den PATH und mit der Repository-Konfiguration ausgeführt
- [security/B] semgrep lokal nicht verfügbar
- [standards/A] Rückgabe am Ende von _firstDeviation ist praktisch unerreichbar
- [standards/A] Pfad 'test/store/$name' zweimal gebildet
- [standards/A] Zerlegung der check-ignore-Ausgabe über verschachtelte indexOf-Aufrufe
- [standards/A] Cast 'stdout as String' ohne vorherige Typprüfung
- [standards/B] Hard-to-read parsing of the check-ignore output
- [standards/B] S3 (c) depends on the local git setup

---
_Erzeugt von qg.mjs v2. Nachweise unter `evidence/`. Prüfbar mit `node .quality/bin/qg.mjs verify-commit <sha>`._

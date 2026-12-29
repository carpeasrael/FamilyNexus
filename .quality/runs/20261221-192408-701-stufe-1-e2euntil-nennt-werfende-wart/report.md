# Quality-Gate-Bericht — #701 Stufe 1: E2e.until nennt werfende Wartebedingungen (Neuaufsetzung)

| Feld | Wert |
|---|---|
| Run | `20261221-192408-701-stufe-1-e2euntil-nennt-werfende-wart` |
| Komplexität | **medium** (Gegenprüfung: medium) |
| Ausführungsstufe am Ende | **medium** – Sonnet 5.5 · extra high (claude-sonnet-5-5 / xhigh) |
| Anforderungen | v1, 11 AC, freigegeben von <Name> (2026-12-21T20:17:57.434Z) |
| Freigabe zur Implementierung | 2026-12-22T09:33:53.594Z, Stufe medium |
| Code-Gate | BESTANDEN 2026-12-22T10:02:05.029Z, Stand `ef4594b159fd4a7c546da2cee67bbb150afacf38fba4354a0100669045d89644` |

## Iterationen und Eskalation

| Phase | Iterationen gesamt | davon ohne Einigung | Hochsetzungen |
|---|---|---|---|
| req | 2 | 1 | — |
| design | 4 | 2 | — |
| code | 1 | 0 | — |

### Stufenverlauf

- 2026-12-21T19:26:01.647Z: — → **medium** (Komplexität)

## Gegenprüfung Phase „req“ (Stufe medium)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| req | A | PASS | `qg-reqcheck-medium` | claude-sonnet-5-5 | 0/0/0/4 |

## Gegenprüfung Phase „design“ (Stufe medium)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| docs | A | PASS | `qg-rev-docs-a-medium` | claude-sonnet-5-5 | 0/0/0/3 |
| docs | B | PASS | `qg-rev-docs-b-medium` | claude-sonnet-5-5 | 0/0/0/4 |
| performance | A | PASS | `qg-rev-performance-a-medium` | claude-sonnet-5-5 | 0/0/0/2 |
| performance | B | PASS | `qg-rev-performance-b-medium` | claude-sonnet-5-5 | 0/0/0/3 |
| security | A | PASS | `qg-rev-security-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| security | B | PASS | `qg-rev-security-b-medium` | claude-sonnet-5-5 | 0/0/0/0 |
| standards | A | PASS | `qg-rev-standards-a-medium` | claude-sonnet-5-5 | 0/0/0/2 |
| standards | B | PASS | `qg-rev-standards-b-medium` | claude-sonnet-5-5 | 0/0/0/3 |

## Gegenprüfung Phase „code“ (Stufe medium)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| acceptance | A | PASS | `qg-rev-acceptance-a-medium` | claude-sonnet-5-5 | 0/0/0/2 |
| acceptance | B | PASS | `qg-rev-acceptance-b-medium` | claude-sonnet-5-5 | 0/0/0/3 |
| docs | A | PASS | `qg-rev-docs-a-medium` | claude-sonnet-5-5 | 0/0/0/3 |
| docs | B | PASS | `qg-rev-docs-b-medium` | claude-sonnet-5-5 | 0/0/0/3 |
| performance | A | PASS | `qg-rev-performance-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| performance | B | PASS | `qg-rev-performance-b-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| security | A | PASS | `qg-rev-security-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| security | B | PASS | `qg-rev-security-b-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| standards | A | PASS | `qg-rev-standards-a-medium` | claude-sonnet-5-5 | 0/0/0/2 |
| standards | B | PASS | `qg-rev-standards-b-medium` | claude-sonnet-5-5 | 0/0/0/3 |

## Rückverfolgbarkeit AC → Test

| AC | Testdateien |
|---|---|
| AC-001 | `test/data/gateway_dispose_refresh_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/e2e/e2e_support_test.dart`, `test/l10n/terminology_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-002 | `test/data/gateway_dispose_refresh_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/e2e/e2e_support_test.dart`, `test/features/settings_account_label_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-003 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/e2e/e2e_support_test.dart`, `test/features/data_report_event_types_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-004 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/e2e/e2e_support_test.dart`, `test/features/data_report_event_types_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-005 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/l10n/terminology_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-006 | `test/data/storage/storage_crypto_vectors_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/fixtures/storage/storage_vectors.dart`, `test/l10n/notifications_claim_test.dart`, `test/l10n/terminology_test.dart` |
| AC-007 | `test/data/gateway_dispose_refresh_test.dart`, `test/data/storage/storage_crypto_vectors_test.dart`, `test/e2e/gateway_invite_e2e_test.dart`, `test/l10n/wording_test.dart` |
| AC-008 | `test/data/gateway_dispose_refresh_test.dart`, `test/data/storage/storage_crypto_vectors_test.dart`, `test/domain/storage/storage_area_test.dart`, `test/l10n/privacy_summary_claims_test.dart` |
| AC-009 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/l10n/terminology_test.dart` |
| AC-010 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/store/play_screenshots_test.dart` |
| AC-011 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/tool/removed_paths_test.dart` |

## Abnahme nach der Implementierung

| AC | Prüfer A | Prüfer B |
|---|---|---|
| AC-001 | PASS — Test „#701 AC-001“ grün (flutter test test/e2e/e2e_support_test.dart). Er prüft mit benannten Top-Le | PASS — Test '#701 AC-001: E2e.until meldet eine werfende Bedingung sofort mit Namen' grün (+1 im Lauf der D |
| AC-002 | PASS — Test „#701 AC-002“ grün. Er prüft W2 und den Fall ohne what, W2b mit drei Aufrufen, W2c (Bedingung o | PASS — Test '#701 AC-002: E2e.untilAsync meldet eine werfende Bedingung sofort mit Namen' grün. Er prüft W2 |
| AC-003 | PASS — Test „#701 AC-003“ grün. Beide Methoden enden mit `Zeitüberschreitung: W3` nach mindestens 250 ms un | PASS — Test '#701 AC-003: eine nie wahre Bedingung endet unverändert mit der Zeitüberschreitung' grün. unti |
| AC-004 | PASS — Test „#701 AC-004“ grün. Eine Bedingung, die ab dem dritten Aufruf wahr wird, kehrt bei until und un | PASS — Test '#701 AC-004: wird die Bedingung wahr, kehrt der Aufruf ohne Fehler zurück' grün. Bei beiden Me |
| AC-005 | PASS — e2e_support.dart Zeile 139: `static const Duration waitTimeout = Duration(seconds: 30)`, Default von | PASS — Diff e2e_support.dart: `static const Duration waitTimeout = Duration(seconds: 30)`, Default von time |
| AC-006 | PASS — Diff zeigt in gateway_invite_e2e_test.dart genau sieben geänderte Zeilen `x.family?.member(y.userId! | PASS — git diff --cached der Datei: genau sieben Bedingungszeilen von `x.family!.member(y)!.request` auf `x |
| AC-007 | PASS — Genau ein neuer Test mit dem geforderten Namen in der Gruppe, zwischen dem Moderator-Test und dem E- | PASS — T3 steht in der Gruppe 'Einladungen gegen echten Synapse' zwischen dem Test 'Link eines Moderators…' |
| AC-008 | PASS — Grüner Zustand mit T1 gemessen: vier Tests bestanden, keiner übersprungen, ohne FN_E2E, ohne Docker, | PASS — Datei hat genau vier test()-Aufrufe, kein skip:, importiert nur flutter_test und e2e_support.dart, n |
| AC-009 | PASS — Genau eine Zeile `| #701 …` (Zeile 77) unmittelbar nach `| #744` (76) und vor `| #715` (78), vier Sp | PASS — Codetestplan: genau eine Zeile `| #701` (Zeile 77) direkt nach `| #744`, vier Spalten, fünf `|`. Sie |
| AC-010 | PASS — Ein Listenpunkt `- **Nachtrag (2026-12-21, Issue #701):** …` in einer Zeile, direkt nach dem tool/e2 | PASS — ENTSCHEIDUNGEN.md Zeile 219: ein Listenpunkt `- **Nachtrag (2026-12-21, Issue #701):** …` in einer Z |
| AC-011 | PASS — git diff --cached gegen 862f20ed: fünf Dateien, 374 Einfügungen und 14 Löschungen. Die Löschungen si | PASS — git diff --cached --stat: genau die fünf genannten Dateien, nichts unter lib/, tool/, .github/, pen- |

## Hinweise (INFO)

- [acceptance/A] Rot-Gegenprobe mit e2e_support.dart aus main von mir nicht ausgeführt
- [acceptance/A] Punkt (5) trägt den Zusatz „(Entscheidung Q-02)“ aus der Anforderung nicht
- [acceptance/B] Rot-Gegenprobe zu AC-008 von mir nicht ausgeführt
- [acceptance/B] Dartdoc von until/untilAsync nennt die Frist je Aufruf, den Override per timeout: nur implizit
- [acceptance/B] Zeilen aus package:test_api 0.7.14 in Punkt (5) nicht gegengeprüft
- [docs/A] Bekannte, im Design-Gate abgenommene Ausnahmen von STD-TEST-04
- [docs/A] Dartdoc von until/untilAsync nennt den Aufruf-eigenen timeout nur indirekt
- [docs/A] Codetestplan-Zeile nennt die Exception-Teilfälle W1d und W2e nicht
- [docs/B] Rot-Beschreibung ordnet Test 2 dem rohen StateError zu
- [docs/B] Dartdoc von until und untilAsync nennt das Überschreiben der Frist nur implizit
- [docs/B] Zeilenangaben zu package:test_api 0.7.14 in Punkt (5) sind von keinem Agenten gelesen
- [performance/A] Hängende Bedingung wird weiter nicht abgebrochen (unverändert, dokumentiert)
- [performance/B] Hängende asynchrone Bedingung wird nicht abgebrochen (unverändert, dokumentiert)
- [security/A] semgrep im Prüfumfeld nicht verfügbar
- [security/B] Fehlertext der Bedingung steht jetzt in der StateError-Meldung
- [standards/A] Neues `skip:` an T3 ist eine genehmigte Ausnahme
- [standards/A] Formatprüfung mit `dart format` im Prüfer-Sandbox nicht ausführbar
- [standards/B] Neues skip: an T3 ist eine dokumentierte Ausnahme, kein Verstoß
- [standards/B] Zeilenangaben zu package:test_api 0.7.14 sind für mich nicht nachprüfbar
- [standards/B] T3 bleibt ungeprüft; die Erwartung `a.family!.member(d.userId!) isNull` ist ohne Lauf nicht belegt

---
_Erzeugt von qg.mjs v2. Nachweise unter `evidence/`. Prüfbar mit `node .quality/bin/qg.mjs verify-commit <sha>`._

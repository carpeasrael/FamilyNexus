# Quality-Gate-Bericht — Fix #686: Konto-Kachel und Datenübersicht beschriften die volle Matrix-ID mit Benutzer-ID statt Benutzername

| Feld | Wert |
|---|---|
| Run | `20261219-171715-fix-686-konto-kachel-und-datenubersicht-` |
| Komplexität | **medium** (Gegenprüfung: medium) |
| Ausführungsstufe am Ende | **medium** – Sonnet 5.5 · extra high (claude-sonnet-5-5 / xhigh) |
| Anforderungen | v1, 6 AC, freigegeben von <Name> (2026-12-19T18:17:05.874Z) |
| Freigabe zur Implementierung | 2026-12-19T19:12:59.887Z, Stufe medium |
| Code-Gate | BESTANDEN 2026-12-19T19:49:11.857Z, Stand `29cb1a31854d6f8dde90b287456513855f79d863638427164c736a5cc9784193` |

## Iterationen und Eskalation

| Phase | Iterationen gesamt | davon ohne Einigung | Hochsetzungen |
|---|---|---|---|
| req | 1 | 0 | — |
| design | 2 | 1 | — |
| code | 1 | 0 | — |

### Stufenverlauf

- 2026-12-19T17:17:42.747Z: — → **medium** (Komplexität)

## Gegenprüfung Phase „req“ (Stufe medium)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| req | A | PASS | `qg-reqcheck-medium` | claude-sonnet-5-5 | 0/0/0/4 |

## Gegenprüfung Phase „design“ (Stufe medium)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| docs | A | PASS | `qg-rev-docs-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| docs | B | PASS | `qg-rev-docs-b-medium` | claude-sonnet-5-5 | 0/0/0/2 |
| performance | A | PASS | `qg-rev-performance-a-medium` | claude-sonnet-5-5 | 0/0/0/0 |
| performance | B | PASS | `qg-rev-performance-b-medium` | claude-sonnet-5-5 | 0/0/0/0 |
| security | A | PASS | `qg-rev-security-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| security | B | PASS | `qg-rev-security-b-medium` | claude-sonnet-5-5 | 0/0/0/2 |
| standards | A | PASS | `qg-rev-standards-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| standards | B | PASS | `qg-rev-standards-b-medium` | claude-sonnet-5-5 | 0/0/0/1 |

## Gegenprüfung Phase „code“ (Stufe medium)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| acceptance | A | PASS | `qg-rev-acceptance-a-medium` | claude-sonnet-5-5 | 0/0/0/0 |
| acceptance | B | PASS | `qg-rev-acceptance-b-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| docs | A | PASS | `qg-rev-docs-a-medium` | claude-sonnet-5-5 | 0/0/0/0 |
| docs | B | PASS | `qg-rev-docs-b-medium` | claude-sonnet-5-5 | 0/0/0/0 |
| performance | A | PASS | `qg-rev-performance-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| performance | B | PASS | `qg-rev-performance-b-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| security | A | PASS | `qg-rev-security-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| security | B | PASS | `qg-rev-security-b-medium` | claude-sonnet-5-5 | 0/0/0/0 |
| standards | A | PASS | `qg-rev-standards-a-medium` | claude-sonnet-5-5 | 0/0/0/1 |
| standards | B | PASS | `qg-rev-standards-b-medium` | claude-sonnet-5-5 | 0/0/0/2 |

## Rückverfolgbarkeit AC → Test

| AC | Testdateien |
|---|---|
| AC-001 | `test/data/gateway_dispose_refresh_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/l10n/terminology_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-002 | `test/data/gateway_dispose_refresh_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/features/settings_account_label_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-003 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/features/data_report_event_types_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-004 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/features/data_report_event_types_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-005 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/l10n/terminology_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-006 | `test/data/storage/storage_crypto_vectors_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/fixtures/storage/storage_vectors.dart`, `test/l10n/notifications_claim_test.dart`, `test/l10n/terminology_test.dart` |

## Abnahme nach der Implementierung

| AC | Prüfer A | Prüfer B |
|---|---|---|
| AC-001 | PASS — Test '8 #686 AC-001: accountUserId steht in beiden ARB-Dateien unmittelbar hinter accountUsername' i | PASS — Test '8 #686 AC-001: accountUserId steht in beiden ARB-Dateien unmittelbar hinter accountUsername' i |
| AC-002 | PASS — Beide Tests in settings_account_label_test.dart ('#686 AC-002: Konto-Kachel nennt die volle ID „Benu | PASS — settings_account_label_test.dart: '#686 AC-002: Konto-Kachel nennt die volle ID „Benutzer-ID“ (de)'  |
| AC-003 | PASS — Test '#686 AC-003 …' ist grün. Er prüft im Abschnitt 'Matrix-Datenbank (Zwischenspeicher)' bzw. 'Mat | PASS — data_report_event_types_test.dart: '#686 AC-003: lokale Datenübersicht nennt die volle Matrix-ID …'  |
| AC-004 | PASS — Test '#686 AC-004 …' ist grün. Er prüft im Abschnitt 'Konto' bzw. 'Account' die Zeilen 'Benutzer-ID: | PASS — data_report_event_types_test.dart: '#686 AC-004: Online-Datenübersicht nennt die volle Matrix-ID …'  |
| AC-005 | PASS — Test '7 #686 AC-005: accountUsername beschriftet nur das Anmeldefeld (Fundstellen, absichtlich stren | PASS — Test '7 #686 AC-005: accountUsername beschriftet nur das Anmeldefeld (Fundstellen, absichtlich stren |
| AC-006 | PASS — Test '3 Positivliste: die 19 Texte mit der Matrix-ID einer Person nennen den Begriff (#686, AC-006)' | PASS — Test '3 Positivliste: die 19 Texte mit der Matrix-ID einer Person nennen den Begriff (#686, AC-006)' |

## Hinweise (INFO)

- [acceptance/B] Konto-Kachel-Test hängt am Vorfahren GlassCard und an genau einem Treffer für den Titel „Konto“ / “Account”
- [performance/A] Kein Performance-Budget nötig (begründet)
- [performance/B] Test 7 liest alle .dart-Dateien unter lib/ synchron und liest dabei jede Datei einmal ganz
- [security/A] semgrep ist in der Prüfumgebung nicht installiert
- [standards/A] Inventar-Aufbau im AC-003-Test dupliziert den Aufbau aus dem Test zu #261
- [standards/B] Die Negativprüfung steht in beiden Berichtstests wortgleich
- [standards/B] Die lokale Hilfsfunktion `openSettings` heißt wie die in test/support/nav.dart

---
_Erzeugt von qg.mjs v2. Nachweise unter `evidence/`. Prüfbar mit `node .quality/bin/qg.mjs verify-commit <sha>`._

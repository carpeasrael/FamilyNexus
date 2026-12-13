# Quality-Gate-Bericht — #744 Gateway nach dispose: kein Abgleich, keine Meldung mehr

| Feld | Wert |
|---|---|
| Run | `20261212-215454-744-gateway-nach-dispose-kein-abgleich-k` |
| Komplexität | **high** (Gegenprüfung: high) |
| Ausführungsstufe am Ende | **high** – Opus 5.5 · high (claude-opus-5-5 / high) |
| Anforderungen | v1, 7 AC, freigegeben von Carpe Asrael (2026-12-12T22:19:18.716Z) |
| Freigabe zur Implementierung | 2026-12-12T23:25:45.049Z, Stufe high |
| Code-Gate | BESTANDEN 2026-12-13T01:21:17.512Z, Stand `de58728b6f186afe90adce23e013876c117b33c7de72cbba531e42f9f6084b49` |

## Iterationen und Eskalation

| Phase | Iterationen gesamt | davon ohne Einigung | Hochsetzungen |
|---|---|---|---|
| req | 3 | 2 | — |
| design | 3 | 2 | — |
| code | 1 | 0 | — |

### Stufenverlauf

- 2026-12-12T21:55:35.874Z: — → **high** (Komplexität)

## Gegenprüfung Phase „req“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| req | A | PASS | `qg-reqcheck-high` | claude-opus-5-5 | 0/0/0/5 |

## Gegenprüfung Phase „design“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/3 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/2 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/2 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/2 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/2 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/1 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/3 |

## Gegenprüfung Phase „code“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| acceptance | A | PASS | `qg-rev-acceptance-a-high` | claude-opus-5-5 | 0/0/0/0 |
| acceptance | B | PASS | `qg-rev-acceptance-b-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/1 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/0 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/1 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/2 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/1 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/1 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/1 |

## Rückverfolgbarkeit AC → Test

| AC | Testdateien |
|---|---|
| AC-001 | `test/data/gateway_dispose_refresh_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-002 | `test/data/gateway_dispose_refresh_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-003 | `test/data/gateway_dispose_refresh_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-004 | `test/data/gateway_dispose_refresh_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-005 | `test/data/gateway_dispose_refresh_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-007 | `test/data/gateway_dispose_refresh_test.dart`, `test/l10n/wording_test.dart` |
| AC-008 | `test/data/gateway_dispose_refresh_test.dart`, `test/l10n/privacy_summary_claims_test.dart` |

## Abnahme nach der Implementierung

| AC | Prüfer A | Prüfer B |
|---|---|---|
| AC-001 | PASS — Test '#744 AC-001 (T1a): nach dispose legt refreshReadStates() keinen Abgleichs-Timer an' grün. Er z | PASS — '#744 AC-001 (T1a): nach dispose legt refreshReadStates() keinen Abgleichs-Timer an' grün. Zählzone  |
| AC-002 | PASS — Test '#744 AC-002 (T1): nach dispose stößt refreshReadStates() keinen Abgleich an' grün, calls==0 na | PASS — '#744 AC-002 (T1): nach dispose stößt refreshReadStates() keinen Abgleich an' grün; calls==0 nach 40 |
| AC-003 | PASS — Test '#744 AC-003 (T3): ein unmittelbar vor dispose geplanter Abgleich läuft nicht' grün, calls==0.  | PASS — '#744 AC-003 (T3): ein unmittelbar vor dispose geplanter Abgleich läuft nicht' grün; der Kommentar n |
| AC-004 | PASS — Test '#744 AC-004 (T2): ein beim dispose laufender Abgleich endet ohne Meldung …' grün: calls==1, ke | PASS — '#744 AC-004 (T2): ein beim dispose laufender Abgleich endet ohne Meldung und ohne unbehandelten Feh |
| AC-005 | PASS — Test '#744 AC-005 (T4): dispose während des ersten Abgleichs nach der Anmeldung …' grün, in drei Läu | PASS — '#744 AC-005 (T4): dispose während des ersten Abgleichs nach der Anmeldung: keine Meldung, kein weit |
| AC-007 | PASS — Code-Review: sdk_matrix_gateway.dart:1774 `} while (_refreshAgain && !_disposed);` mit Kommentar #74 | PASS — Code-Review des Diffs: `} while (_refreshAgain && !_disposed);` (sdk_matrix_gateway.dart:1774) mit K |
| AC-008 | PASS — Code-Review: live_baseline.dart deklariert `bool get _disposed;` im Mixin, die erste Anweisung im Rü | PASS — Code-Review des Diffs live_baseline.dart: `bool get _disposed;` im Mixin; erste Anweisung im Rückruf |

## Hinweise (INFO)

- [acceptance/B] Rot-Beleg ohne Fix nur am Code nachvollzogen, nicht vom Prüfer ausgeführt
- [acceptance/B] Ergebnis der ganzen Suite für den Prüfer nicht lesbar
- [docs/A] Zusätzlicher Halbsatz in der Doku von _firstRefresh() (nicht im Soll-Code des Entwurfs)
- [docs/A] Coverage-Bericht erzeugt, aber für den Prüfer nicht lesbar
- [docs/B] The 'disposed' side of the loop condition (S4) and of the live_baseline guard (S6) is not covered by any test
- [performance/B] Nachlauf eines beim dispose laufenden Durchlaufs kann weiter Timer.periodic (_watchJoinRequest) bzw. Zeitleisten-Abos anlegen
- [security/A] The quiet catch after dispose drops error logs from the last run
- [security/A] `login()` after dispose still keeps the session (behaviour unchanged)
- [security/B] semgrep auf dem Prüfrechner nicht installiert
- [standards/A] Einzeilige Sperre im catch weicht von der sonst mehrzeiligen Blockform ab
- [standards/B] Sperre im catch absichtlich einzeilig

---
_Erzeugt von qg.mjs v2. Nachweise unter `evidence/`. Prüfbar mit `node .quality/bin/qg.mjs verify-commit <sha>`._

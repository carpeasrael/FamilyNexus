# Quality-Gate-Bericht — #715 PR 1/2: Speicherformat v1 (fnx_format, storage_format_v1, storage_names, storage_crypto mit webcrypto 0.6.4), Tests, Doku

| Feld | Wert |
|---|---|
| Run | `20261213-182348-715-pr-12-speicherformat-v1-fnx_format-s` |
| Komplexität | **high** (Gegenprüfung: high) |
| Ausführungsstufe am Ende | **high** – Opus 5.5 · high (claude-opus-5-5 / high) |
| Anforderungen | v1, 34 AC, freigegeben von Carpe Asrael (2026-12-13T20:25:24.804Z) |
| Freigabe zur Implementierung | 2026-12-14T00:27:32.454Z, Stufe high |
| Code-Gate | BESTANDEN 2026-12-14T07:37:08.586Z, Stand `e80022f8baefc39842384c057e32ddc20caecd6e13bfb06b7d36899139a6b346` |

## Iterationen und Eskalation

| Phase | Iterationen gesamt | davon ohne Einigung | Hochsetzungen |
|---|---|---|---|
| req | 6 | 3 | — |
| design | 5 | 4 | — |
| code | 7 | 5 | — |

### Stufenverlauf

- 2026-12-13T18:24:17.514Z: — → **high** (Komplexität)

## Gegenprüfung Phase „req“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| req | A | PASS | `qg-reqcheck-high` | claude-opus-5-5 | 0/0/0/6 |

## Gegenprüfung Phase „design“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/2 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/2 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/2 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/3 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/4 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/2 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/5 |

## Gegenprüfung Phase „code“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| acceptance | A | PASS | `qg-rev-acceptance-a-high` | claude-opus-5-5 | 0/0/0/1 |
| acceptance | B | PASS | `qg-rev-acceptance-b-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/2 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/2 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/1 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/1 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/3 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/2 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/3 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/4 |

## Rückverfolgbarkeit AC → Test

| AC | Testdateien |
|---|---|
| AC-001 | `test/data/gateway_dispose_refresh_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-002 | `test/data/gateway_dispose_refresh_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-003 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-004 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-005 | `test/data/gateway_dispose_refresh_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-006 | `test/data/storage/storage_crypto_vectors_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/fixtures/storage/storage_vectors.dart`, `test/l10n/notifications_claim_test.dart` |
| AC-007 | `test/data/gateway_dispose_refresh_test.dart`, `test/data/storage/storage_crypto_vectors_test.dart`, `test/l10n/wording_test.dart` |
| AC-008 | `test/data/gateway_dispose_refresh_test.dart`, `test/data/storage/storage_crypto_vectors_test.dart`, `test/domain/storage/storage_area_test.dart`, `test/l10n/privacy_summary_claims_test.dart` |
| AC-009 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/l10n/terminology_test.dart` |
| AC-010 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/store/play_screenshots_test.dart` |
| AC-011 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-012 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/tool/removed_paths_state_test.dart` |
| AC-013 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-014 | `test/data/storage/storage_crypto_preconditions_test.dart`, `test/data/storage/storage_crypto_tamper_test.dart`, `test/fixtures/storage/storage_test_helpers.dart`, `test/fixtures/storage/storage_vectors.dart`, `test/tool/removed_paths_test.dart` |
| AC-015 | `test/data/storage/storage_crypto_preconditions_test.dart`, `test/data/storage/storage_crypto_tamper_test.dart`, `test/domain/storage/storage_area_test.dart`, `test/domain/storage/storage_format_v1_test.dart`, `test/fixtures/storage/storage_test_helpers.dart`, `test/fixtures/storage/storage_vectors.dart`, `test/tool/removed_paths_test.dart` |
| AC-016 | `test/data/storage/storage_crypto_tamper_test.dart`, `test/data/storage/storage_crypto_vectors_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-017 | `test/data/storage/storage_crypto_vectors_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-018 | `test/domain/storage/storage_names_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-019 | `test/domain/storage/storage_names_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-020 | `test/domain/storage/storage_names_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-021 | `test/data/storage/storage_crypto_preconditions_test.dart`, `test/domain/storage/storage_area_test.dart`, `test/domain/storage/storage_format_v1_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-022 | `test/architecture_storage_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-023 | `test/architecture_storage_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-024 | `test/tool/removed_paths_state_test.dart` |
| AC-025 | `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_state_test.dart` |
| AC-026 | `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_state_test.dart` |
| AC-027 | `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_state_test.dart` |
| AC-028 | `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_state_test.dart` |
| AC-029 | `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-030 | `test/docs/storage_format_docs_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-031 | `test/fixtures/storage/gen_vectors.mjs`, `test/tool/removed_paths_test.dart` |
| AC-032 | `test/data/storage/storage_crypto_benchmark_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-033 | `test/data/storage/storage_crypto_preconditions_test.dart`, `test/data/storage/storage_crypto_tamper_test.dart`, `test/docs/storage_format_docs_test.dart`, `test/domain/storage/fnx_format_test.dart`, `test/fixtures/storage/storage_test_helpers.dart`, `test/fixtures/storage/storage_vectors.dart`, `test/tool/removed_paths_test.dart` |
| AC-034 | `test/data/storage/storage_crypto_benchmark_test.dart`, `test/tool/removed_paths_test.dart` |

## Abnahme nach der Implementierung

| AC | Prüfer A | Prüfer B |
|---|---|---|
| AC-001 | PASS — storage_format_docs_test (AC-001) ist grün. Der gestagte Diff von pubspec.lock zeigt genau die 7 Pak | PASS — storage_format_docs_test 'AC-001: pubspec.yaml pinnt webcrypto 0.6.4 …' grün; git diff --cached acbf |
| AC-002 | PASS — storage_format_docs_test (AC-002) und docs_consistency_test sind grün. Im Diff von ABHAENGIGKEITEN.m | PASS — Diff ABHAENGIGKEITEN.md: webcrypto-Zeile (2026-12-10, apache-2.0, Verweis E-74), boring/native_toolc |
| AC-003 | PASS — fnx_format_test, AC-003-Gruppe (Inhalts-Kopf 28 Byte, Manifest-Kopf Bytes 0 bis 39 und 88 Byte, Bere | PASS — fnx_format_test 'AC-003 S1-AC8: Inhalts-Kopf … genau 28 Byte', 'Manifest-Kopf … (Bytes 0 bis 39)', ' |
| AC-004 | PASS — fnx_format_test für L = 0, 1, 65536 und 65537 sowie die Gegenprobe 65541 → 65601 und 7 → 111 ist grü | PASS — fnx_format_test 'AC-004 S1-AC8: L = 0/1/65536/65537 …' und 'Gegenprobe … 65 601 … 111' grün (VM, DDC |
| AC-005 | PASS — fnx_format_test für 2^32−1, 2^32 und 2^40 (Blöcke, sealedLength, Längenfeld, Rundlauf) sowie 2^40+1  | PASS — fnx_format_test 'AC-005 S1-AC8: L = 4294967295/4294967296/1099511627776 … Rundlauf', '2^40 + 1 … too |
| AC-006 | PASS — storage_crypto_vectors_test, AC-006-Gruppe (leer 44 Byte, FamilyNexus 55 Byte, Zwei-Block mit SHA-25 | PASS — storage_crypto_vectors_test 'AC-006 S1-AC5: leerer Inhalt … 44 Byte', 'FamilyNexus … 55 Byte', 'Zwei |
| AC-007 | PASS — Die Chrome-Läufe mit DDC und mit Wasm enden je mit '+77: All tests passed!'; die drei AC-007-Fälle ( | PASS — Chrome DDC und Wasm je +77 All tests passed; enthalten 'AC-007 S1-AC1: Zwei-Block-Inhalt, Bit im Chi |
| AC-008 | PASS — Die AC-008-Rundläufe in storage_crypto_vectors_test (Inhalte shared, private und attachments; Manife | PASS — vectors_test 'AC-008 S1-AC5: openContent liefert leer, FamilyNexus und den Zwei-Block-Inhalt', 'open |
| AC-009 | PASS — storage_crypto_tamper_test, AC-009-Gruppe: alle Tabellenzeilen sowie die Reihenfolgefälle und 'priva | PASS — tamper_test: 26 Tabellenfälle 'AC-009 S1-AC1: … ergibt <Fehlerart>' (notFnx, damaged, unsupportedVer |
| AC-010 | PASS — storage_crypto_tamper_test, AC-010: Präfix, Block 0, Block 1, Tag, Tausch (131 072 Byte) und Entfern | PASS — tamper_test 'AC-010 S1-AC1: Präfix/Chiffrat Block 0/Block 1/Tag/vertauscht/letzter Block entfernt, m |
| AC-011 | PASS — storage_crypto_tamper_test, AC-011: die Fälschung ergibt mit dem Original-Hash hashMismatch und lief | PASS — tamper_test 'AC-011 S1-AC1: gültig neu versiegelt unter derselben Blob-ID, mit Original-Hash hashMis |
| AC-012 | PASS — storage_crypto_tamper_test, AC-012: alle Tabellenzeilen einschließlich Gesamtlänge 28 bis 87, Bereic | PASS — tamper_test: 24 Tabellenfälle 'AC-012 S1-AC1: …', 'Gesamtlänge 28 bis 87 Byte ergibt damaged', 'Bere |
| AC-013 | PASS — storage_crypto_tamper_test, AC-013: Inhalt 2^40 → damaged und 2^40+1 → tooLarge, auch mit falschem D | PASS — tamper_test 'AC-013 S1-AC1: Inhalt mit Längenfeld 2^40 in einer 28-Byte-Datei ergibt damaged' (auch  |
| AC-014 | PASS — expectFailure prüft bei jedem Fehlerfall Fehlerart, fehlenden Rückgabewert und mit leaksIn die Textd | PASS — expectFailure/expectArgumentError prüfen jede Ausnahme mit leaksIn (Hex und Dezimalliste); tamper_te |
| AC-015 | PASS — storage_crypto_preconditions_test (a) mit 0/16/31/33 Byte bei allen vier Methoden, (b2), (b3) und (b | PASS — preconditions_test 'AC-015 (a) …' für 0/16/31/33 Byte bei allen vier Methoden, '(b2)', '(b3)', '(b4) |
| AC-016 | PASS — storage_crypto_tamper_test, AC-016 (Präfix, Nonce und MDEK verschieden) ist grün; die Vektoren entst | PASS — tamper_test 'AC-016 S1-AC1: zwei Versiegelungen … verschiedene Präfixe und Dateien' und '… Präfix, U |
| AC-017 | PASS — storage_crypto_vectors_test, AC-017 (Puffer unverändert, vier Vektoren gleichzeitig byte-gleich, gle | PASS — vectors_test 'AC-017 S1-AC1: Klartext, DEK und Datei … byte-gleich', 'Bereichsschlüssel … byte-gleic |
| AC-018 | PASS — storage_names_test, AC-018: alle Tabellenzeilen mit Fixpunkt, JSON und UTF-8. Grün. | PASS — storage_names_test: 11 Fälle 'AC-018 S1-AC8: … ergibt n Einheiten, Fixpunkt, JSON und UTF-8 unveränd |
| AC-019 | PASS — storage_names_test, AC-019: 10 000 Fälle mit fester Saat, 0 Verstöße. Grün. | PASS — storage_names_test 'AC-019 S1-AC8: Fixpunkt, ≤ 100 Einheiten, … 0 Verstöße' grün (Random(715), 10 00 |
| AC-020 | PASS — storage_names_test ist grün; Code-Review von storage_names.dart: 15 Literalpaare, mimeForName nach A | PASS — storage_names_test 'AC-020 S1-AC8: genau diese 15 Paare', 'Nachschlagen nach A-04', 'Standard-WriteR |
| AC-021 | PASS — storage_format_v1_test (Konstanten, readInt-Fälle, Formen von ID, Matrix-ID und MIME) ist grün auf V | PASS — storage_format_v1_test 'AC-021 S1-AC8: …' (Konstanten, readInt 1/1.0/1e3/1.5/-0/2^53+1/2^52+1/'1'/nu |
| AC-022 | PASS — architecture_storage_test ist grün (VM); architecture_test.dart ist unverändert (nicht im Diff) und  | PASS — test/architecture_storage_test.dart im VM-Lauf grün; Review: webcrypto nur in storage_crypto.dart, k |
| AC-023 | PASS — architecture_storage_test mit Selbsttest der Muster ist grün; Code-Review: in lib/domain/storage und | PASS — architecture_storage_test (Lexer mit Selbsttest) grün; Review fnx_format.dart und storage_crypto.dar |
| AC-024 | PASS — git diff --cached --name-status: keine Änderungen in verbotenen Pfaden, unter test/ nur A; removed_p | PASS — git diff --cached --name-status acbf8d42: unter test/ nur Status A, keine verbotenen Pfade geändert; |
| AC-025 | PASS — storage_format_docs_test (AC-025) ist grün. Durchsicht des FS-Diffs: 5.6.1 bis 5.6.9 decken 4.1 bis  | PASS — Diff FS: ### 5.6 Format v1 (5.6.1 bis 5.6.9) mit Fehlerabbildung nach Festlegung 2, Iteration-4-Fest |
| AC-026 | PASS — storage_format_docs_test (AC-026, Begriffe und Überschrift als Literal) ist grün. Durchsicht: Nachtr | PASS — Diff ENTSCHEIDUNGEN.md: Nachtrag 13.12.2026 mit dem geforderten ersten Satz und den Punkten 1 bis 11 |
| AC-027 | PASS — storage_format_docs_test (AC-027) und der Bestandstest zu ARCHITEKTUR.md sind grün; der Diff zeigt i | PASS — Diff ARCHITEKTUR.md: Baum mit domain/storage (FnxFormat, StorageFormatV1, StorageNames) und data/sto |
| AC-028 | PASS — storage_format_docs_test (AC-028) und docs_consistency_test sind grün; die README-Zeile auf Englisch | PASS — Diff README Requirements: GitHub-Releases von dart-lang/tools mit Prüfsumme, glibc ≥ 2.34, optionale |
| AC-029 | PASS — storage_format_docs_test (AC-029) ist grün; die eine Zeile '| #715' nennt Testdateien, die Chrome-Lä | PASS — Diff Codetestplan: genau eine Zeile '| #715 …' mit Testdateien, --platform chrome und --wasm, Lücke  |
| AC-030 | PASS — storage_format_docs_test (AC-030) ist grün; der neue Checklistenpunkt nennt Fälligkeit, Plattformen, | PASS — Diff Checkliste: Punkt #715 mit Fälligkeit 1.3.0, je Plattform Release-Build und Start, Prüfpunkt bs |
| AC-031 | PASS — Nur Code-Review, weil node für Prüfer gesperrt ist: gen_vectors.mjs nutzt nur node:crypto, hat keine | PASS — Nur Review, da der Hook den Node-Lauf blockiert: gen_vectors.mjs nutzt nur node:crypto, hat keine Su |
| AC-032 | PASS — storage_crypto_benchmark_test, AC-032 ist grün (@TestOn('vm'), Rundlauf byte-gleich, keine harte Sch | PASS — benchmark_test 'AC-032: 8 MiB …' grün; versiegeln Maximum 10 ms (Budget 500), öffnen mit SHA-256 Max |
| AC-033 | PASS — storage_crypto_preconditions_test, AC-033: Epochen 2147483648, 0, −1 und 2^32 → ArgumentError; 1 und | PASS — preconditions_test 'AC-033 S1-AC1: sealManifest mit Epoche 2147483648/0/-1/4294967296 ergibt Argumen |
| AC-034 | PASS — storage_crypto_benchmark_test, AC-034 ist grün: Isolate.run und Haupt-Isolat liefern je 1 048 860 By | PASS — benchmark_test 'AC-034: StorageCrypto in Isolate.run liefert dieselben Bytes wie im Haupt-Isolat (1  |

## Hinweise (INFO)

- [acceptance/A] Zusätzlicher offener Bestätigungsvermerk im E-74-Nachtrag
- [acceptance/B] AC-031: Node-Lauf im Prüfer-Sandbox nicht ausführbar
- [acceptance/B] AC-026: PR-Text noch nicht prüfbar
- [docs/A] Property tests on StorageRandom.secure() use real randomness
- [docs/A] §5.1 'Zusatzdaten' still names Datei-ID, Epoche and Formatversion
- [docs/B] Verhaltensprüfung der Standardquelle nutzt echten Zufall (Random.secure)
- [docs/B] AC-026-Begriffe werden im ganzen E-74-Abschnitt gesucht, nicht nur im Nachtrag
- [performance/A] SHA-256 und native Verschlüsselung laufen synchron auf dem aufrufenden Isolat
- [performance/B] SHA-256 und native AES-GCM laufen synchron auf dem aufrufenden Isolat
- [security/A] TOCTOU zwischen Hash und Entschlüsselung nur über Dart-Doc abgesichert
- [security/A] Replay älterer Manifeste in PR 1 nicht erkannt
- [security/A] semgrep nicht verfügbar
- [security/B] Testnaht `random:` ist öffentlich und nicht gegen Produktivnutzung abgesichert
- [security/B] Hashbindung gilt nur bei unverändertem Eingabepuffer (TOCTOU, dokumentiert)
- [standards/A] Kopf-Offsets 4 bis 7 als nackte Literale
- [standards/A] FnxFormat.wrappedKeyLength in lib/ ungenutzt
- [standards/A] Formatprüfung nicht ausführbar
- [standards/B] FnxFormat.wrappedKeyLength wird nirgends verwendet
- [standards/B] Grenzprüfung von blocksFor doppelt zu _checkPlainLength
- [standards/B] Einbuchstabige Namen in privaten Hilfen
- [standards/B] Fehlende Leerzeile zwischen mod251 und vTwoBlockPlain

---
_Erzeugt von qg.mjs v2. Nachweise unter `evidence/`. Prüfbar mit `node .quality/bin/qg.mjs verify-commit <sha>`._

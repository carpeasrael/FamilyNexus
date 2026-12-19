# Quality-Gate-Bericht — #715 PR 2a: Domäne des Familienspeichers (gestapelt auf #751)

| Feld | Wert |
|---|---|
| Run | `20261215-083736-715-pr-2a-domane-des-familienspeichers-g` |
| Komplexität | **high** (Gegenprüfung: high) |
| Ausführungsstufe am Ende | **high** – Opus 5.5 · high (claude-opus-5-5 / high) |
| Anforderungen | v1, 37 AC, freigegeben von Carpe Asrael (2026-12-15T10:00:37.938Z) |
| Freigabe zur Implementierung | 2026-12-15T17:07:42.571Z, Stufe high |
| Code-Gate | BESTANDEN 2026-12-15T17:28:40.195Z, Stand `3b093c5e023fc18cd2b4e3de71c9825f8d4593a6dc6d8794c917d72db4b6dc61` |

## Iterationen und Eskalation

| Phase | Iterationen gesamt | davon ohne Einigung | Hochsetzungen |
|---|---|---|---|
| req | 1 | 0 | — |
| design | 7 | 4 | — |
| code | 4 | 3 | — |

### Stufenverlauf

- 2026-12-15T08:38:07.112Z: — → **high** (Komplexität)

## Gegenprüfung Phase „req“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| req | A | PASS | `qg-reqcheck-high` | claude-opus-5-5 | 0/0/0/3 |

## Gegenprüfung Phase „design“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/1 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/1 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/0 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/0 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/1 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/1 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/1 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/1 |

## Gegenprüfung Phase „code“ (Stufe high)

| Domäne | Slot | Ergebnis | Agent | Modell | B/M/m/i |
|---|---|---|---|---|---|
| acceptance | A | PASS | `qg-rev-acceptance-a-high` | claude-opus-5-5 | 0/0/0/0 |
| acceptance | B | PASS | `qg-rev-acceptance-b-high` | claude-opus-5-5 | 0/0/0/1 |
| docs | A | PASS | `qg-rev-docs-a-high` | claude-opus-5-5 | 0/0/0/0 |
| docs | B | PASS | `qg-rev-docs-b-high` | claude-opus-5-5 | 0/0/0/2 |
| performance | A | PASS | `qg-rev-performance-a-high` | claude-opus-5-5 | 0/0/0/0 |
| performance | B | PASS | `qg-rev-performance-b-high` | claude-opus-5-5 | 0/0/0/2 |
| security | A | PASS | `qg-rev-security-a-high` | claude-opus-5-5 | 0/0/0/0 |
| security | B | PASS | `qg-rev-security-b-high` | claude-opus-5-5 | 0/0/0/3 |
| standards | A | PASS | `qg-rev-standards-a-high` | claude-opus-5-5 | 0/0/0/2 |
| standards | B | PASS | `qg-rev-standards-b-high` | claude-opus-5-5 | 0/0/0/2 |

## Rückverfolgbarkeit AC → Test

| AC | Testdateien |
|---|---|
| AC-035 | `test/architecture_storage_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-036 | `test/architecture_storage_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-037 | `test/architecture_storage_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-038 | `test/domain/storage/manifest_codec_test.dart`, `test/domain/storage/manifest_ops_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-039 | `test/domain/storage/manifest_codec_test.dart`, `test/domain/storage/manifest_view_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-040 | `test/domain/storage/manifest_codec_test.dart`, `test/tool/removed_paths_test.dart` |
| AC-041 | `test/domain/storage/manifest_codec_test.dart` |
| AC-042 | `test/domain/storage/manifest_codec_test.dart` |
| AC-043 | `test/domain/storage/manifest_codec_test.dart` |
| AC-044 | `test/domain/storage/manifest_view_test.dart` |
| AC-045 | `test/domain/storage/manifest_view_test.dart` |
| AC-046 | `test/domain/storage/manifest_ops_test.dart` |
| AC-047 | `test/domain/storage/manifest_ops_test.dart` |
| AC-048 | `test/domain/storage/manifest_ops_test.dart` |
| AC-049 | `test/domain/storage/manifest_ops_test.dart` |
| AC-050 | `test/domain/storage/manifest_ops_test.dart` |
| AC-051 | `test/domain/storage/manifest_ops_test.dart` |
| AC-052 | `test/domain/storage/storage_permissions_test.dart` |
| AC-053 | `test/domain/storage/storage_permissions_test.dart` |
| AC-054 | `test/domain/storage/storage_permissions_test.dart` |
| AC-055 | `test/domain/storage/storage_permissions_test.dart` |
| AC-056 | `test/domain/storage/storage_key_ring_test.dart` |
| AC-057 | `test/domain/storage/storage_quota_test.dart` |
| AC-058 | `test/domain/storage/storage_quota_test.dart` |
| AC-059 | `test/domain/storage/privacy_rule_test.dart` |
| AC-060 | `test/domain/storage/privacy_rule_test.dart` |
| AC-061 | `test/domain/storage/storage_paths_test.dart` |
| AC-062 | `test/domain/storage/storage_paths_test.dart` |
| AC-085 | `test/architecture_storage_test.dart` |
| AC-086 | `test/data/storage/manifest_benchmark_test.dart` |
| AC-088 | `test/docs/storage_domain_docs_test.dart` |
| AC-089 | `test/docs/storage_domain_docs_test.dart` |
| AC-092 | `test/docs/storage_domain_docs_test.dart` |
| AC-093 | `test/docs/storage_domain_docs_test.dart` |
| AC-095 | `test/docs/storage_domain_docs_test.dart` |
| AC-096 | `test/docs/storage_domain_docs_test.dart` |
| AC-097 | `test/docs/storage_domain_docs_test.dart` |

## Abnahme nach der Implementierung

| AC | Prüfer A | Prüfer B |
|---|---|---|
| AC-035 | PASS — architecture_storage_test: 'AC-035 S1-AC7: StorageFlags.enabled == false', Mustertest (privater Kons | PASS — architecture_storage_test: 'AC-035 S1-AC7: StorageFlags.enabled == false', '... Muster von ContactFl |
| AC-036 | PASS — architecture_storage_test: AC-036 lib/ ohne random:, implements/extends StorageRandom nur in storage | PASS — architecture_storage_test: 'AC-036 ... kein Aufruf ... random:', '... implements/extends StorageRand |
| AC-037 | PASS — architecture_storage_test: AC-037 Positivprobe (manifest_codec, manifest_ops, storage_quota und alle | PASS — 'AC-037 S1-AC7: Positivprobe ... manifest_codec.dart, manifest_ops.dart und storage_quota.dart' and  |
| AC-038 | PASS — manifest_codec_test AC-038: Rundlauf byte-gleich, Feldsätze der vier Arten, v 1.0/rev 1e3 → 1/1000 o | PASS — manifest_codec_test, AC-038 group (round trip, field sets, integer tokens for v 1.0 and rev 1e3) gre |
| AC-039 | PASS — manifest_codec_test AC-039: je Tabellenzelle ein Test (invalid, unsupportedVersion inkl. {"v":2}, co | PASS — manifest_codec_test, AC-039 table cases green; code check: v first (_checkVersion), then the key set |
| AC-040 | PASS — manifest_codec_test AC-040: Grenzwerte angenommen/invalid, alle Formverstöße, jedes Pflichtfeld je F | PASS — manifest_codec_test, AC-040 limits, shapes, missing fields and JSON types green; rules defined once  |
| AC-041 | PASS — manifest_codec_test AC-041: Gleitkommaformen angenommen, Bruchwerte und Zeichenketten invalid, size  | PASS — manifest_codec_test, AC-041 group (1.0, 1e3, 946684800000.0, 9.466848e11, invalid fractions and stri |
| AC-042 | PASS — manifest_codec_test AC-042: 10 000 größte ehrliche Einträge ≤ 16 777 216 Byte, dekodiert fehlerfrei; | PASS — 'AC-042 S1-AC8: 10 000 größte ehrliche Einträge ≤ 16 777 216 Byte und dekodieren fehlerfrei' green;  |
| AC-043 | PASS — manifest_codec_test AC-043: alle 7 Zeilen der Tabelle und seen = null; ManifestGuard.accept (false = | PASS — manifest_codec_test, 'AC-043 S1-AC8: seen (3, 10, H), neu …' (7 rows) and 'seen = null nimmt jedes n |
| AC-044 | PASS — manifest_view_test AC-044: alle Fälle 'nicht nutzbar', nutzbare Datei und Ordner a.pdf, Wurzelregel  | PASS — manifest_view_test, AC-044 cases (not usable: name/U+200B/type/foreign owner, folder ' a', folder a. |
| AC-045 | PASS — manifest_view_test AC-045: D1..D20, 10 000er-Kette, Zyklen aus 2/17/18 (dazu 10 000), Kette unter ge | PASS — manifest_view_test, AC-045 group (D1..D20, 10 000 chain depth 10 000, cycles 2/17/18, chain under de |
| AC-046 | PASS — manifest_ops_test AC-046: Codec-Rundlauf mit docx gelesen, [ok, invalidType], hasChanges true, docx- | PASS — manifest_ops_test: 'AC-046 … wird gelesen', '… rename des pdf → ok, create eines neuen docx → invali |
| AC-047 | PASS — manifest_ops_test AC-047: Schritte 1–8 je mit Testfällen (exists je Feld, Zyklen 2/17/18, D15/D16/D1 | PASS — manifest_ops_test, AC-047 steps (1)-(8), all 7 ordering pairs, effect of ok, K-7 (blob 33, actor @x, |
| AC-048 | PASS — manifest_ops_test AC-048: denied, notFound (fehlt/Löschmarke/31 hex), alreadyDone, canRename denied, | PASS — manifest_ops_test, AC-048 cases including the order denied → notFound → alreadyDone → denied(canRena |
| AC-049 | PASS — manifest_ops_test AC-049: notFound inkl. Ordner (Q-01 d), alreadyDone, denied, conflict inkl. expect | PASS — manifest_ops_test, AC-049 cases including folder → notFound (Q-01 d), conflict also for expectedBlob |
| AC-050 | PASS — manifest_ops_test AC-050: denied, notFound, alreadyDone (anderer Löscher), denied, notEmpty/nur Lösc | PASS — manifest_ops_test, AC-050 cases (notFound/alreadyDone/denied/notEmpty, deletion-marker field set, bl |
| AC-051 | PASS — manifest_ops_test AC-051: ein Ergebnis je Operation, nacheinander wirkend, kein Abbruch, Basis unver | PASS — manifest_ops_test, AC-051 cases (one result per op, sequential, rejection does not abort, base uncha |
| AC-052 | PASS — storage_permissions_test AC-052: canConfigureStorage = isModerator; canWriteArea gemeinsam nur actor | PASS — storage_permissions_test, AC-052 (canConfigureStorage, canWriteArea Shared/Private/Attachment) green |
| AC-053 | PASS — storage_permissions_test AC-053: canDelete/canRename gemeinsam (eigener, Moderator fremd wahr, Mitgl | PASS — storage_permissions_test, AC-053 for canDelete and canRename in all three areas green |
| AC-054 | PASS — storage_permissions_test AC-054: canReplace gemeinsam nur Besitzer, privat/Anhang genau actor == are | PASS — storage_permissions_test, AC-054 (shared: owner only; private/attachments: actor == areaOwner even w |
| AC-055 | PASS — storage_permissions_test AC-055: alle 9 Tabellenzeilen je ein Test (eigene Person, Stichtag, null, M | PASS — storage_permissions_test, all 9 rows of the AC-055 table green |
| AC-056 | PASS — storage_key_ring_test AC-056: added/duplicate/conflict, invalid (Epoche, 31/33 Byte), letztes Byte,  | PASS — storage_key_ring_test, 8 AC-056 tests (added/duplicate/conflict, invalid limits, last byte, current, |
| AC-057 | PASS — storage_quota_test AC-057: appBytes 1/4/10/1024, 0/1025 ArgumentError, effectiveLimit inkl. availabl | PASS — storage_quota_test, AC-057 cases (appBytes incl. ArgumentError, effectiveLimit, checkUpload at 4 GB  |
| AC-058 | PASS — storage_quota_test AC-058: usageByArea = 4 296 016 000, Löschmarken und Ordner zählen nicht; grün | PASS — storage_quota_test, 'AC-058 S1-AC4: Summe von enc lebender Dateien …' green (4 296 016 000) |
| AC-059 | PASS — privacy_rule_test AC-059: gültige und alle ungültigen Formen, readableByModerators und isPrivateReac | PASS — privacy_rule_test, AC-059 valid/invalid dates, readableByModerators, isPrivateReached green; mutatio |
| AC-060 | PASS — privacy_rule_test AC-060: alle Tabellenzeilen, drei K-4-Fälle als eigene Tests, Zurücknehmen dann ne | PASS — privacy_rule_test, all rows of the AC-060 table, the 3 K-4 cases as separate tests, 'Zurücknehmen, d |
| AC-061 | PASS — storage_paths_test AC-061: 3 gültige, 14 ungültige Formen je ein Test (isValidRoot false); grün in a | PASS — storage_paths_test, AC-061 valid/invalid root forms green (isValidRoot returns false) |
| AC-062 | PASS — storage_paths_test AC-062: alle Datei- und Ordnerbauer Zeichen für Zeichen, root A/B/C/D, ArgumentEr | PASS — storage_paths_test, AC-062 paths character by character, A/B/C/D, ID errors per builder, root and fa |
| AC-085 | PASS — git diff --cached --name-status c02970cd, Diffs zu test/, storage_area.dart und ENTSCHEIDUNGEN.md au | PASS — git diff --cached --name-status c02970cd, the -U0 diff of the test/ENTSCHEIDUNGEN/storage_area files |
| AC-086 | PASS — manifest_benchmark_test Einzellauf: 4 ok / invalid:depth / Kette D1–D16 verschachtelt korrekt; Maxim | PASS — single run of manifest_benchmark_test.dart: all 5 results correct; maxima 0.8/1.1/3.2/7.3/4.1 ms aga |
| AC-088 | PASS — storage_domain_docs_test AC-088 grün; Durchsicht FS §5.1 (Kontext C, blobId, 5.6.3, 5.6.7 Punkte 1 u | PASS — storage_domain_docs_test: 'AC-088: §5.1 nennt blobId und 5.6.3 …', 'AC-088: §5.2 verweist für den Ko |
| AC-089 | PASS — storage_domain_docs_test AC-089 grün; Durchsicht §5.5, §6 (Widerspruch aufgelöst), §7 (sechs Signatu | PASS — storage_domain_docs_test: six AC-089 tests (§5.5, §6, §7, §9, §10, §11) green; review: §6 consistent |
| AC-092 | PASS — storage_domain_docs_test AC-092 grün; Durchsicht Zeile #715 (PR 1 und 2a, zehn Testdateien, Chrome-L | PASS — storage_domain_docs_test: 'AC-092: genau eine Zeile #715 mit Stand 2a …' and 'Stand-Zeile beginnt mi |
| AC-093 | PASS — Ausnahme nach Q-04, vom Herausgeber bestätigt (Kopfkommentar in test/docs/storage_domain_docs_test.d | PASS — Exception confirmed by the publisher (Q-04, header comment of storage_domain_docs_test.dart); proof  |
| AC-095 | PASS — storage_domain_docs_test AC-095 grün; Durchsicht docs/ARCHITEKTUR.md: domain/storage/ nennt alle gef | PASS — storage_domain_docs_test: 'AC-095: ARCHITEKTUR.md nennt die neuen Typen der Domäne' green; data/stor |
| AC-096 | PASS — storage_domain_docs_test AC-096 grün; Durchsicht FS 5.6.6: Zeile create mit size außerhalb 2^40 → in | PASS — storage_domain_docs_test: 'AC-096: Zeile create nennt invalid:enc auch für size außerhalb 0 bis 2^40 |
| AC-097 | PASS — storage_domain_docs_test AC-097 und AC 026 (PR 1) grün; Durchsicht des Nachtrags 15.12.2026: Dateien | PASS — storage_domain_docs_test: three AC-097 tests (one E-74 heading, PR 1 addendum kept, PR 2a addendum w |

## Hinweise (INFO)

- [acceptance/B] A folder cycle written directly into the manifest can never be deleted
- [docs/B] Doc of StorageOpResult.notFound leaves out the parent without depth
- [docs/B] The notFound claim for non-hex ids needs a structurally valid base
- [performance/B] Schlimmstfall O(n + k·n) bei vielen create unter einer langen Kette
- [performance/B] decode prüft die 16-MiB-Grenze der Bytes nicht selbst
- [security/B] v + 1 can leave the format range when v = 2^31 - 1
- [security/B] Area of the base vs. ctx.area is only a precondition
- [security/B] semgrep not available in the environment
- [standards/A] Grenzwerte in Fehlermeldungen als Literal
- [standards/A] Kommentarzeile deutlich länger als die übrigen Zeilen der Datei
- [standards/B] size/enc-Regel an zwei Stellen formuliert
- [standards/B] Kommentarzeile 4 ist länger als die übliche Breite von 120

---
_Erzeugt von qg.mjs v2. Nachweise unter `evidence/`. Prüfbar mit `node .quality/bin/qg.mjs verify-commit <sha>`._

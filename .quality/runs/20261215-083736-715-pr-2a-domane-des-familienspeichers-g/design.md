# Lösungsentwurf: #715 PR 2a – Domäne des Familienspeichers (Codec, Wächter, Anzeige, Operationen, Rechte, Schlüsselring, Kontingent, Regel unter 14, Pfade, Schalter)

Der Entwurf steht vollständig in dieser Datei. Kennungen wie „L-6“, „R13“, „EN-2“ meinen Abschnitte dieser Datei. Die
Nummern L-x und R-x sind aus dem geprüften Vorlagenentwurf (`build/qg-input/pr2-vorlage/design.md`, Runde 11)
übernommen, damit Verweise der Anforderung („R13 des Entwurfs“, „L-17“) gültig bleiben; Lücken in der Nummerierung
gehören zu PR 2b.

## Bezug

- Anforderungen v1 dieses Runs (`requirements.md`, gesperrt), 37 AC: AC-035 bis AC-062, AC-085, AC-086, AC-088,
  AC-089, AC-092, AC-093, AC-095, AC-096, AC-097. D-1 (Fassung für 2a), D-2, D-4, D-5, K-2, K-3, K-4, K-7
  (Domänenteil), K-8 bestätigt (Herausgeber, 14.12.2026); A-02 bis A-13 gelten, A-06 in Variante 1.
- Vorlage: `build/qg-input/pr2-vorlage/design.md` (gesamter PR 2), hier strikt auf 2a gekürzt. Nicht übernommen:
  `StorageRemote`, `ManifestWriter`, `BlobUploader`, Fake, Protokoll, Speicher der Writer-Runde, Statusmatrix, D1/D3/D5
  der Vorlage (FS-Statuszeile, E-74-Überschrift, OFFEN) und alle Writer-Messungen. `build/qg-input/pr2b/` wird nicht
  verwendet.
- Lösung `build/qg-input/issue715_loesung.md`: Fassung 4 (4.5, 4.6, 4.7, 5.1 bis 5.6) mit Fassung 5 und den
  Festlegungen der Prüfer (Iteration 5).
- Code von PR 1 auf `c02970cd` (= `HEAD`): `FnxFormat.sealedLength(FnxKind kind, int plainLength)` (maßgeblich nach
  Hinweis F-3; im Entwurf immer `FnxFormat.sealedLength(FnxKind.content, size)`), `FnxFormat.minManifestEpoch`/
  `maxManifestEpoch`, `StorageFormatV1` (Konstanten `maxContentLength`, `maxEntries`, `minRev`, `maxRev`,
  `minEntryVersion`, `maxEntryVersion`, `minTimestamp`, `maxTimestamp`, `minNameLength`, `maxNameLength`, `maxDepth`;
  Prüfungen `readInt`, `isId`, `isSha256Hex`, `isMatrixId`, `isMime`), `StorageNames.normalizeV1`,
  `StorageTypesV1.mimeForName`, `WriteRules`, `StorageArea`/`ManifestArea`/`SharedArea`/`PrivateArea`/`AttachmentArea`,
  `StorageKeyLookup` (`Uint8List? Function(int epoch)`) in `storage_crypto.dart`.
- Tests im Arbeitsbaum (maßgeblich ihr aktueller Inhalt): `test/domain/storage/*_test.dart` (8),
  `test/fixtures/storage/storage_items.dart`, `test/architecture_storage_test.dart` (ergänzt),
  `test/data/storage/manifest_benchmark_test.dart`, `test/docs/storage_domain_docs_test.dart`. Abgleich im Abschnitt
  „Abstimmung mit den Tests“.
- Hinweise der Anforderungsprüfung: F-1 (D-1-Satz in AC-097 zeichengleich per Doku-Test, Test T-097b), F-2 (ohne
  Wirkung), F-3 (Signatur aus PR 1, s. o.).
- Fix-Liste Design-Gate Iteration 1 (D1 bis D8) ist eingearbeitet: E-74-Nachtrag Punkt 6 und Doku-Test (D1),
  Architekturtest (D2), Timeouts (D3), Laufzeitmessung (D4), Formatgrenzen aus Konstanten (D5, Abschnitt
  „Formatgrenzen“), Reihenfolgefälle (D6, Abschnitt „Abstimmung mit den Tests“), `create` mit einer Tiefenberechnung,
  Vorbedingung eindeutiger IDs, `ManifestSeen` ohne `==` (D7), Abstimmung belegt (D8).
- Fix-Liste Design-Gate Iteration 2 ist eingearbeitet: Abgleich mit den angepassten Tests (vier Korrekturen, Abschnitt
  „Abstimmung mit den Tests“; K-8-Fall mit 9 999 Ordnern auch unter „Timeouts“), final Felder von `WriteContext` und
  den Operationen, `PrivacyRule` über `compareTo`, private Hilfen für `allDepths` und `isValidRoot`, `fieldSet`
  entfernt, `StorageTree.of` begründet.
- Standards `.quality/standards/STANDARDS.md`, `CLAUDE.md`, `analysis_options.yaml` (u. a. `avoid_dynamic_calls`,
  `strict-casts`, `require_trailing_commas`, `directives_ordering`), Grenze `tool/check_lib_size.dart` (1 000 Zeilen je
  Datei unter `lib/`).

## Lösungsansatz

**Kern:** Alle Regeln der Domäne von S1 entstehen als reines Dart in neun neuen Dateien unter `lib/domain/storage/`,
die Speicherrechte als sechs statische Methoden in `Permissions` (`lib/domain/permissions.dart`). Kein Code berührt
`lib/data/`, `lib/app/`, `lib/features/`, `lib/ui/`; nichts ist verdrahtet (`StorageFlags.enabled = false`). Die
Domäne liest keine Uhr, erzeugt keinen Zufall und protokolliert nie. Der Writer (PR 2b) baut auf genau dieser API auf;
2a legt sie deshalb so fest, wie die Vorlage sie für den Writer geprüft hat.

**Leitentscheidungen:**

- **L-1 Domäne ohne Datenschicht.** Codec, `ManifestGuard`, `ManifestView`, `StorageTree`, `ManifestOps`,
  `StorageKeyRing`, `StorageQuota`, `PrivacyRule`, `StoragePaths` arbeiten auf Werten. Importe nur `dart:convert`,
  `dart:typed_data` und Dateien aus `lib/domain/`. Grund: STD-CODE-09, browserfähig prüfbar (D-5), AC 022 (d) (PR 1).
- **L-2 Codecfehler als Ausnahme.** `ManifestCodec.decode` wirft genau `ManifestException(ManifestError)` (Muster
  `FnxException` aus PR 1). Operationen, Ring und Regel unter 14 liefern Ergebnisarten (Enums), keine Ausnahmen.
  `ArgumentError` nur für Programmierfehler (Pfade, Kontingentwerte). Verworfen: `Result`-Typ im Codec (zwei
  Fehlerkanäle im späteren Writer).
- **L-3 Formatgrenzen nur aus den Konstanten von PR 1 (STD-CODE-08).** Tiefe, Eintragszahl, `rev`, `v`, Größen,
  Zeitstempel, Namenslängen und Epochen stehen in `StorageFormatV1` bzw. `FnxFormat`; die neuen Dateien lesen sie dort
  und schreiben keine Zahl doppelt. 2^53 − 1 ist genau einmal definiert (`storageMaxExactInt`, Abschnitt
  „Formatgrenzen“). Die Dateien aus PR 1 bleiben unverändert (AC-085); fehlende Werte (Schlüssellänge 43 bzw. 32,
  Grenzen von `root`) sind je eine private benannte Konstante an ihrer einzigen Verwendungsstelle.
- **L-4 `StorageItem` ist ein unveränderlicher Datensatz mit einem Konstruktor für alle vier Feldsätze.** Die
  Strukturregeln stehen genau einmal in `StorageItem.hasValidStructure`; der Codec prüft JSON-Typen und
  Schlüsselmengen, baut den Eintrag und ruft die Prüfung. Der Konstruktor prüft nichts (K-7: `apply` darf Einträge mit
  ungeprüften Eingaben bauen; die Abwehr liegt in der Selbstprüfung des Writers, AC 073 (2b)). Getrennte Signaturen
  (K-7) gelten für die Operationen `CreateFolder`/`CreateFile`.
- **L-5 `StorageManifest.area` ist `ManifestArea`.** Der Codec vergleicht mit `area.areaLabel` und gibt das übergebene
  Objekt zurück. Kein `==` auf Bereichen; `storage_area.dart` ändert sich nur in Kommentarzeile 4 (AC-085).
- **L-6 Eine Tiefendefinition, zwei Berechnungen (K-8).** `StorageTree` liest eine `Map<String, StorageItem>` ohne
  Kopie. `depthOf` (Einzelberechnung, O(Tiefe), Zykluserkennung über die besuchten `id` dieses Aufrufs) nutzt
  `ManifestOps`; `allDepths` (je Manifest, O(n), Memo mit Zustand, kein Rekursionsstapel) nutzt `ManifestView`. Beide
  beruhen auf derselben privaten Schrittfunktion `_validParent`.
- **L-7 Nutzbarkeit als statische Funktion `ManifestView.issuesFor`** (Menge aus `name`, `type`, `owner`), `issuesOf`
  und `isUsable` delegieren. So nutzt die Selbstprüfung des Writers in 2b dieselbe Regel, ohne `ManifestView` zu
  ändern. Rückgabe ist eine von acht vorgebauten `const`-Mengen.
- **L-12 Keine neue Abhängigkeit**, keine Änderung an `pubspec.*`.
- **L-14 Sammlungen an öffentlichen Schnittstellen unveränderlich** oder je Aufruf neu und dem Aufrufer gehörig
  (STD-CODE-07; Tabelle „Sammlungen“).
- **L-16 Namen öffentlicher Booleans (STD-CODE-05):** `hasValidStructure`, `isFile`, `isDir`, `isLive`, `isUsable`,
  `isValidRoot`, `isPrivateReached`, `hasChanges`. Vorgegeben durch Anforderung bzw. Format: `StorageItem.del`,
  `StorageFlags.enabled`, `actorIsJoined`, `actorIsModerator`, `senderIsModerator`, `privateAreaUsed`; Methoden mit
  Verbform `ManifestGuard.accept`, `StorageQuota.checkUpload`, `serverBelowApp`, `PrivacyRule.readableByModerators`;
  Rechte `Permissions.can…` (Projektmuster).
- **L-17 Ein Ring je Bereich, in S1 als Vorbedingung (A-06, Variante 1).** `StorageKeyRing` hat keinen Bereich. Das
  Dart-Doc nennt „ein Ring je Bereich“ (Familienring nur für `SharedArea`, Ring der Person p nur für
  `PrivateArea(p)`) und die Folge eines falschen Rings (R13). Die technische Bindung ist Sicherheitsanforderung für S2.

**Verworfen:**
- `==`/`hashCode` auf `StorageItem`, `StorageManifest`, `ManifestSeen` und Bereichen (Tests vergleichen Felder über
  `fieldsOf`; kein Test und kein AC vergleicht `ManifestSeen`-Werte, STD-CODE-10). Einzige Ausnahme: `PrivateFrom`
  (reines Datum; AC-059, `privacy_rule_test.dart` vergleicht zwei geparste Daten mit `expect(_d(…), _d(…))`).
- Vergleichsoperatoren `<`, `<=`, `>`, `>=` auf `PrivateFrom`: kein Test nutzt sie (`privacy_rule_test.dart` vergleicht
  über `compareTo`), STD-CODE-10; die Regel unter 14 vergleicht über `compareTo`.
- Getter `StorageItem.fieldSet` neben `fieldSetFor`: zweiter Weg zu derselben Liste ohne Testbedarf (STD-CODE-10);
  `encode` ruft `fieldSetFor(item.kind, del: item.del)`.
- Name `ApplyResult` (gleichnamiges `enum` in `lib/domain/shopping.dart`); stattdessen `ManifestApplyResult`.
- Prüfung „Bereich der Basis = Bereich des Kontexts“ in `apply`: Die Bindung leistet der Writer als ersten Schritt
  (2b); eine zweite Prüfung in `apply` hätte keine AC und eine abweichende Fehlerart. In 2a nur Vorbedingung im
  Dart-Doc (R16), Vormerkung S2.
- Vor-Scanner für JSON-Tiefe (widerspräche „`v` zuerst“, begrenzt die Breite nicht; R7).
- Tiefenprüfung bei `rename`, `replace`, `delete` (K-8); `copyWith` auf `StorageItem` (STD-CODE-10).
- `notEmpty` über einen Durchlauf je `delete` (O(n) je Operation; STD-PERF-02) – stattdessen Kinderzähler.
- Öffentlicher `label`-Getter für `StorageOpResult` (`invalid:depth` usw.): kein Aufrufer in 2a (STD-CODE-10); die
  Zuordnung steht im Dart-Doc jedes Werts.
- Neue Konstanten in `storage_format_v1.dart` (z. B. 2^53 − 1): Datei aus PR 1 bleibt unverändert (AC-085).
- Unterdrückungen (`// ignore:`, `// ignore_for_file:`) in Code und Tests (STD-CODE-03).
- Bereich am `StorageKeyRing` in S1 (A-06).

## Betroffene Komponenten und Schnittstellen

### Dateiliste

| Datei | Status | Inhalt (öffentlich) | ca. Zeilen |
|---|---|---|---|
| `lib/domain/storage/storage_flags.dart` | neu | `StorageFlags` | 15 |
| `lib/domain/storage/storage_item.dart` | neu | `storageMaxExactInt`, `StorageKind`, `StorageItem`, `StorageManifest` | 200 |
| `lib/domain/storage/manifest_codec.dart` | neu | `ManifestError`, `ManifestException`, `ManifestSeen`, `ManifestGuard`, `ManifestCodec` | 240 |
| `lib/domain/storage/manifest_view.dart` | neu | `StorageItemIssue`, `StorageTree`, `ManifestView` | 200 |
| `lib/domain/storage/manifest_ops.dart` | neu | `ManifestOp`, `CreateFolder`, `CreateFile`, `Rename`, `Replace`, `Delete`, `WriteContext`, `StorageOpResult`, `ManifestApplyResult`, `ManifestOps` | 320 |
| `lib/domain/storage/storage_key_ring.dart` | neu | `KeyRingAdd`, `StorageKeyRing` | 90 |
| `lib/domain/storage/storage_quota.dart` | neu | `StorageQuota` | 100 |
| `lib/domain/storage/privacy_rule.dart` | neu | `PrivateFrom`, `PrivacyDecision`, `PrivacyRule` | 140 |
| `lib/domain/storage/storage_paths.dart` | neu | `StoragePaths` | 160 |
| `lib/domain/storage/storage_area.dart` | geändert | nur Kommentarzeile 4 | ±1 |
| `lib/domain/permissions.dart` | geändert | sechs neue statische Methoden | +90 |

Keine Datei erreicht 1 000 Zeilen. Namenskollisionen: Keiner der neuen Namen (auch `storageMaxExactInt`) kommt unter
`lib/` als `class`, `enum`, `typedef`, `mixin`, `extension` oder Top-Level-Konstante vor (geprüft per Suche).
Importe (azyklisch, STD-CODE-09):

| Datei | importiert |
|---|---|
| `storage_flags.dart` | nichts |
| `storage_item.dart` | `fnx_format.dart`, `storage_area.dart`, `storage_format_v1.dart` |
| `manifest_codec.dart` | `dart:convert`, `dart:typed_data`, `fnx_format.dart` (Epochengrenzen), `storage_area.dart`, `storage_format_v1.dart`, `storage_item.dart` |
| `manifest_view.dart` | `storage_area.dart`, `storage_format_v1.dart` (`maxDepth`), `storage_item.dart`, `storage_names.dart` |
| `manifest_ops.dart` | `../permissions.dart`, `fnx_format.dart`, `manifest_view.dart`, `storage_area.dart`, `storage_format_v1.dart`, `storage_item.dart`, `storage_names.dart` |
| `storage_key_ring.dart` | `dart:typed_data`, `fnx_format.dart` (Epochengrenzen) |
| `storage_quota.dart` | `storage_item.dart` (`StorageManifest`, `storageMaxExactInt`) |
| `privacy_rule.dart` | nichts |
| `storage_paths.dart` | `storage_area.dart`, `storage_format_v1.dart` |
| `permissions.dart` | `family.dart`, `storage/privacy_rule.dart`, `storage/storage_area.dart` (A-02) |

`permissions.dart` importiert weder `data/storage` noch `package:webcrypto` (AC-037). Kein Import aus
`attachment_policy.dart`, `calendar_event.dart`, `server.dart` (AC 022 (d) (PR 1)).

### Formatgrenzen (STD-CODE-08, L-3)

| Grenze | Quelle (einzige Definition) | genutzt in |
|---|---|---|
| 2^53 − 1 (exakte Ganzzahl in VM, dart2js, Wasm) | `storageMaxExactInt` (neu, Top-Level in `storage_item.dart`, Literal `9007199254740991`) | `ManifestCodec.decode` (Lesegrenze oberstes `v` und Zahlfelder der Einträge), `StorageQuota` (Wertebereich) |
| `v` des Eintrags 1 … 2^31 − 1 | `StorageFormatV1.minEntryVersion`/`maxEntryVersion` | `StorageItem.hasValidStructure` |
| `created`, `ts` | `StorageFormatV1.minTimestamp`/`maxTimestamp` | `hasValidStructure` |
| `name` 1 … 100 UTF-16-Einheiten | `StorageFormatV1.minNameLength`/`maxNameLength` | `hasValidStructure` |
| `owner`, `by`, `mime`, IDs, `sha256` | `StorageFormatV1.isMatrixId`, `isMime`, `isId`, `isSha256Hex` | `hasValidStructure`, `StoragePaths` |
| `size` 0 … 2^40 | `StorageFormatV1.maxContentLength` | `hasValidStructure`, `ManifestOps` (`create`, `replace`) |
| `enc` | `FnxFormat.sealedLength(FnxKind.content, size)` | `hasValidStructure`, `ManifestOps` |
| `epoch` 1 … 2^31 − 1 | `FnxFormat.minManifestEpoch`/`maxManifestEpoch` | `ManifestCodec.decode`, `StorageKeyRing.add` |
| `rev` 1 … 2^52 | `StorageFormatV1.minRev`/`maxRev` | `ManifestCodec.decode` |
| 10 000 Einträge | `StorageFormatV1.maxEntries` | `ManifestCodec.decode` (`tooLarge`), `ManifestOps` (`limitEntries`) |
| Tiefe 16 | `StorageFormatV1.maxDepth` | `ManifestView` (Wurzel bei Tiefe > `maxDepth`), `ManifestOps` (`invalidDepth` bei `depthOf(parent) >= maxDepth`) |
| `key` 43 Zeichen base64url | private `_keyLength` in `storage_item.dart` | `hasValidStructure` |
| Version 1 | private `_version` in `manifest_codec.dart` | `encode`, `decode` |
| Schlüssel 32 Byte, 1 000 Epochen | private `_keyLength` bzw. öffentlich `StorageKeyRing.maxEpochs` | `StorageKeyRing` |
| `root` ≤ 4 Segmente zu 1 … 64 Zeichen | private `_maxRootSegments`, `_maxSegmentLength` | `StoragePaths.isValidRoot` |
| Kontingent 1 … 1024 GB, 1 GB = 2^30 | `StorageQuota.minGb`/`maxGb`/`bytesPerGb` | `StorageQuota` |

### Öffentliche API

**`storage_flags.dart`** (Muster `ContactFlags`)
```dart
class StorageFlags { const StorageFlags._(); static const bool enabled = false; }
```
Dart-Doc (Zeilen mit `///`) nennt die Freigabe-Bedingung (5.7 in der Fassung der Ersetzungstabelle): „Freigabe erst,
wenn S2 bis S5 erledigt sind, die Löschmarken aufgeräumt werden (S4) und die Testvektoren in Chrome mit Release-Build
(dart2js `-O4`), in Firefox, in Safari und auf Geräten bestanden sind (Lösung #715, 5.7).“ Damit stehen `S2`, `S5`,
`S4`, `Löschmarken`, `-O4`, `Firefox`, `Safari`, `Geräte` in `///`-Zeilen (AC-035). Formatiert als
`const StorageFlags._();` und `static const bool enabled = false;` (Regex des Architekturtests).

**`storage_item.dart`**
```dart
/// Größte ganze Zahl, die VM, dart2js und Wasm exakt darstellen (2^53 − 1).
const int storageMaxExactInt = 9007199254740991;
enum StorageKind { file, dir }                    // JSON "file" / "dir" = name
final class StorageItem {
  const StorageItem({required String id, required StorageKind kind, required int v, required bool del,
    required String owner, required String by, required int created, required int ts, required String parent,
    String? name, String? mime, int? size, int? enc, String? blob, String? key, String? sha256});
  // final Felder gleichen Namens
  bool get isFile; bool get isDir; bool get isLive;            // isLive == !del
  static List<String> fieldSetFor(StorageKind kind, {required bool del});  // eine von vier const-Listen, O(1)
  bool get hasValidStructure;                                  // alle Strukturregeln 4.5 je Eintrag
  @override String toString();                                // 'StorageItem(file, live, v 3)', ohne Werte
}
final class StorageManifest {
  StorageManifest({required String family, required ManifestArea area, required int epoch, required int rev,
    required Iterable<StorageItem> entries});                  // entries = List.unmodifiable(entries), eine Kopie
  final String family; final ManifestArea area; final int epoch; final int rev; final List<StorageItem> entries;
  @override String toString();                                 // 'StorageManifest(epoch 3, rev 17, 4 entries)'
}
```
- Feldsätze (Reihenfolge = Kodierreihenfolge): Löschmarke Ordner `id, kind, v, del, owner, by, created, ts, parent`;
  Löschmarke Datei dazu `blob`; lebender Ordner dazu `name`; lebende Datei `…, parent, name, mime, size, enc, blob,
  key, sha256` (AC-038). Einziger Zugang ist `fieldSetFor(kind, del: del)` (Codec beim Lesen und Schreiben,
  `_hasExactFieldSet`); kein Instanz-Getter `fieldSet` (STD-CODE-10).
- `hasValidStructure` = `_hasExactFieldSet && _hasValidHead && _hasValidLiveName && _hasValidFileFields` (private
  Prädikate, kognitive Komplexität je ≤ 15; Grenzen nur aus der Tabelle „Formatgrenzen“):
  - Feldsatz: Felder des Feldsatzes gesetzt, alle übrigen `null`.
  - Kopf: `isId(id)`; `v` in `minEntryVersion..maxEntryVersion`; `isMatrixId(owner)`, `isMatrixId(by)`; `created`,
    `ts` in `minTimestamp..maxTimestamp`; `parent == ''` oder (`isId(parent)` und `parent != id`).
  - Lebend: `name.length` in `minNameLength..maxNameLength` (UTF-16-Einheiten).
  - Lebende Datei: `isMime(mime)`; `size` in `0..maxContentLength`; `enc == FnxFormat.sealedLength(FnxKind.content,
    size)`, aufgerufen nur bei gültigem `size` (kein `ArgumentError`); `isId(blob)`; `key` genau `_keyLength` (43)
    Zeichen aus `[A-Za-z0-9_-]` (Prüfung je Code-Unit); `isSha256Hex(sha256)`. Löschmarke Datei: `isId(blob)`.
- `entries` ist `Iterable`, damit `apply` `working.values` ohne zweite Kopie übergibt.

**`manifest_codec.dart`**
```dart
enum ManifestError { invalid, unsupportedVersion, contextMismatch, tooLarge }
final class ManifestException implements Exception {
  const ManifestException(this.error); final ManifestError error;
  @override String toString();                                 // 'ManifestException(<error.name>)'
}
final class ManifestSeen {                                     // Werttyp ohne == und hashCode
  const ManifestSeen({required int epoch, required int rev, required String sha256});
  final int epoch; final int rev; final String sha256;
  @override String toString();                                 // 'ManifestSeen(epoch 3, rev 17)', ohne sha256
}
abstract final class ManifestGuard { static bool accept(ManifestSeen? seen, ManifestSeen candidate); }
abstract final class ManifestCodec {
  static Uint8List encode(StorageManifest manifest);
  static StorageManifest decode(Uint8List bytes, {required String familyId, required ManifestArea area,
    required int headerEpoch});                                // wirft ManifestException
}
```
`accept` liefert `false` für „rollback“ und `true` für „angenommen“ (Darstellung nach Anforderung „Begriffe und
Werte“; der Writer bildet `false` in 2b auf `rollback` ab).

**`manifest_view.dart`**
```dart
enum StorageItemIssue { name, type, owner }
final class StorageTree {
  StorageTree(Map<String, StorageItem> byId);                  // liest die Map, kopiert nicht, kein Cache
  factory StorageTree.of(Iterable<StorageItem> entries);       // baut die Map einmal, O(n)
  int? depthOf(String id);                                     // Einzelberechnung O(Tiefe); null = keine Tiefe
  Map<String, int?> allDepths();                               // je Eintrag (auch Löschmarken), neue Map, O(n)
}
final class ManifestView {
  ManifestView(StorageManifest manifest, {String? areaOwner});
  final StorageManifest manifest; final String? areaOwner;
  List<StorageItem> get rootItems;                             // unveränderlich, Manifest-Reihenfolge
  List<StorageItem> childrenOf(String id);                     // unveränderlich; ohne Kinder const []
  int? depthOf(String id);                                     // O(1), Nachschlag in der privaten Tiefen-Map
  Set<StorageItemIssue> issuesOf(StorageItem item);            // = issuesFor(item, area: manifest.area, areaOwner: …)
  bool isUsable(StorageItem item);                             // issuesOf(item).isEmpty
  static Set<StorageItemIssue> issuesFor(StorageItem item, {required ManifestArea area, String? areaOwner});
}
```
Begründung der zwei Konstruktoren von `StorageTree`: `StorageTree(map)` braucht `ManifestOps.apply` (liest die
Arbeits-Map ohne Kopie, sieht so jede vorige Operation); `StorageTree.of(entries)` braucht `ManifestView` (baut die
Map aus `manifest.entries` an genau einer Stelle, bei doppelter `id` gilt der letzte Eintrag) und ist der Einstieg der
Tests von AC-045 (`manifest_view_test.dart`, `_single`, `_perManifest`). Beide haben damit einen Produktivaufrufer.

**`manifest_ops.dart`**
```dart
sealed class ManifestOp { const ManifestOp(); }
final class CreateFolder extends ManifestOp {
  const CreateFolder({required this.id, required this.parent, required this.name});
  final String id, parent, name; }
final class CreateFile extends ManifestOp {
  const CreateFile({required this.id, required this.parent, required this.name, required this.mime,
    required this.size, required this.enc, required this.blob, required this.key, required this.sha256});
  final String id, parent, name, mime; final int size, enc; final String blob, key, sha256;
  @override String toString(); }                               // 'CreateFile(size <n>)', ohne id, name, key, sha256
final class Rename extends ManifestOp {
  const Rename({required this.id, required this.name}); final String id, name; }
final class Replace extends ManifestOp {
  const Replace({required this.id, required this.expectedBlob, required this.blob, required this.key,
    required this.sha256, required this.size, required this.enc, required this.mime});
  final String id, expectedBlob, blob, key, sha256; final int size, enc; final String mime;
  @override String toString(); }                               // 'Replace(size <n>)', ohne key, sha256
final class Delete extends ManifestOp { const Delete({required this.id}); final String id; }
final class WriteContext {
  const WriteContext({required this.area, this.areaOwner, required this.actor,
    required this.actorIsJoined, required this.actorIsModerator, required this.now,
    this.writeRules = const WriteRules()});
  final ManifestArea area; final String? areaOwner; final String actor;
  final bool actorIsJoined, actorIsModerator; final int now; final WriteRules writeRules; }
enum StorageOpResult { ok, alreadyDone, exists, notFound, denied, conflict, notEmpty, invalidDepth, invalidName,
  invalidType, invalidEnc, limitEntries }                      // Dart-Doc je Wert: 'invalid:depth' … 'limit:entries'
final class ManifestApplyResult {                              // privater Konstruktor
  final StorageManifest manifest; final List<StorageOpResult> results; final bool hasChanges; }
abstract final class ManifestOps {
  static ManifestApplyResult apply(StorageManifest base, List<ManifestOp> ops, WriteContext ctx);
}
```
Jede Operation und `WriteContext` haben öffentliche `final` Felder gleichen Namens und Typs wie ihre
Konstruktorparameter (Initialisierung über `this.`); `WriteContext.area` hat den Typ `ManifestArea`. So lesen die Tests
sie (`c.area` in `_apply` von `manifest_ops_test.dart`, `newDocx.id`), und `apply` liest sie ohne Umweg. `kind` folgt
aus der Signatur (K-7). `CreateFile` hat alle sechs Dateifelder als Pflichtfelder, nicht nullbar. Alle Operationen
haben `const`-Konstruktoren (Tests nutzen `const Rename(…)`, `const Delete(…)`). `toString` ohne Geheimnis und ohne
Namen (STD-SEC-04); `CreateFolder`, `Rename`, `Delete` haben das Standard-`toString` (nennt keine Werte).

**`storage_key_ring.dart`**
```dart
enum KeyRingAdd { added, duplicate, conflict, invalid, limit }
final class StorageKeyRing {
  StorageKeyRing();
  static const int maxEpochs = 1000;
  KeyRingAdd add(int epoch, Uint8List key);                    // kopiert key
  Uint8List? keyFor(int epoch);                                // Kopie je Aufruf; passt als StorageKeyLookup
  int? get current;                                            // höchste Epoche oder null
  @override String toString();                                 // 'StorageKeyRing(<n> epochs)', nie Schlüssel
}
```

**`storage_quota.dart`**
```dart
abstract final class StorageQuota {
  static const int bytesPerGb = 1073741824, defaultGb = 10, minGb = 1, maxGb = 1024;
  static int appBytes(int gb);                                 // ArgumentError außerhalb minGb..maxGb
  static int effectiveLimit(int appGb, int used, int available);
  static bool checkUpload(int used, int enc, int limit);
  static bool serverBelowApp(int appGb, int used, int available);
  static int usageByArea(StorageManifest manifest);            // Summe enc lebender Dateien
}
```
Art der Ablehnung bei `appBytes(0)`/`appBytes(1025)`: `ArgumentError` (AC-057, Test `throwsArgumentError`).

**`privacy_rule.dart`**
```dart
final class PrivateFrom implements Comparable<PrivateFrom> {   // reines Datum, == und hashCode (AC-059)
  static PrivateFrom? tryParse(String iso);                    // streng YYYY-MM-DD + Kalender
  final int year, month, day;
  @override int compareTo(PrivateFrom other); @override String toString();   // 'YYYY-MM-DD'
}
enum PrivacyDecision { accept, ignore }
abstract final class PrivacyRule {
  static bool readableByModerators(PrivateFrom? privateFrom, PrivateFrom today);
  static bool isPrivateReached(PrivateFrom? current, PrivateFrom today);
  static PrivacyDecision acceptUpdate({required PrivateFrom? current, required String? incoming,
    required PrivateFrom today, required bool senderIsModerator, required bool privateAreaUsed});
}
```
`today` ist ein `PrivateFrom` (reines Datum, A-07), `incoming` der Rohwert des Ereignisses (`null` = Zurücknehmen).
Privater Konstruktor `PrivateFrom._(year, month, day)`; nur `tryParse` erzeugt Werte. `PrivateFrom` hat keine
Vergleichsoperatoren `<`, `<=`, `>`, `>=`; Vergleiche laufen über `compareTo` (wie in `privacy_rule_test.dart`).

**`storage_paths.dart`**
```dart
final class StoragePaths {
  StoragePaths({String root = defaultRoot, required String familyId});   // ArgumentError, Meldung ohne Wert
  static const String defaultRoot = 'FamilyNexus';
  static bool isValidRoot(String root);
  final String root, familyId;
  String get familyDir, sharedDir, sharedBlobsDir, sharedManifest, privateRootDir, attachmentsRootDir;
  String sharedBlob(String blobId); String privateDir(String personId); String privateBlobsDir(String personId);
  String privateManifest(String personId); String privateBlob(String personId, String blobId);
  String attachmentsDir(String personId); String attachment(String personId, String blobId);
  String manifestFor(ManifestArea area); String blobFor(StorageArea area, String blobId);
}
```
Art der Ablehnung bei der Prüfung von `root` selbst: `isValidRoot` liefert `false` (AC-061); der Konstruktor wirft
`ArgumentError` (AC-062). Jede ID über `StorageFormatV1.isId`, sonst `ArgumentError` ohne Wert in der Meldung.
`manifestFor`/`blobFor` (erschöpfender `switch` über den Bereich) sind der einzige Weg, auf dem 2b Pfade baut.

**Rechte (`lib/domain/permissions.dart`, neu in `Permissions`)**
```dart
static bool canConfigureStorage(Family f);
static bool canWriteArea({required StorageArea area, required String actor, required bool actorIsJoined, String? areaOwner});
static bool canDeleteStorageItem({required StorageArea area, required String ownerId, required String actor,
  required bool actorIsModerator, String? areaOwner});
static bool canRenameStorageItem({/* wie canDeleteStorageItem */});
static bool canReplaceStorageItem({required StorageArea area, required String ownerId, required String actor, String? areaOwner});
static bool canReadPrivateArea({required String targetUserId, required String me, required Family? family,
  required PrivateFrom? privateFrom, required PrivateFrom today});
```
Regeln nach Lösung 5.4, deny by default, je erschöpfender `switch` über `StorageArea`:
- `canConfigureStorage` = `isModerator(f)` (Wortlaut AC-052; `isModerator` prüft `f.myRole`, nicht den Beitritt –
  Vormerkung S2, siehe „Vormerkungen“).
- `canWriteArea`: `SharedArea` → `actorIsJoined`; `PrivateArea`/`AttachmentArea` → `areaOwner != null && actor ==
  areaOwner`.
- `canDeleteStorageItem` = `canRenameStorageItem` (eine private Hilfe `_canManageItem`): `SharedArea` → `ownerId ==
  actor || actorIsModerator`; sonst `areaOwner != null && actor == areaOwner` (`ownerId` spielt keine Rolle).
- `canReplaceStorageItem`: `SharedArea` → `ownerId == actor`; sonst `areaOwner != null && actor == areaOwner`.
- `canReadPrivateArea`: `targetUserId == me` → wahr; sonst `isModeratorId(family, me) && roleOf(family,
  targetUserId) != null && PrivacyRule.readableByModerators(privateFrom, today)` (beigetretener Moderator,
  beigetretenes Ziel, vor dem Stichtag; AC-055).
- Die drei Eintragsrechte prüfen kein `actorIsJoined` und gelten nur nach `canWriteArea` (wie in `apply`); das sagt
  ihr Dart-Doc.

### Sammlungen an öffentlichen Schnittstellen

| Symbol | Typ | Festlegung | Aufwand |
|---|---|---|---|
| `StorageManifest.entries` | `List<StorageItem>` | `List.unmodifiable` im Konstruktor, genau eine Kopie | O(n) |
| `StorageItem.fieldSetFor` | `List<String>` | eine von vier `const`-Listen | O(1) |
| `ManifestApplyResult.results` | `List<StorageOpResult>` | `List.unmodifiable` | O(k) |
| `ManifestApplyResult.manifest` | `StorageManifest` | neues Manifest; ohne Änderung die Basis selbst | O(n) |
| `StorageTree.allDepths()` | `Map<String, int?>` | neue Map je Aufruf, gehört dem Aufrufer | O(n) |
| `ManifestView.rootItems` | `List<StorageItem>` | einmal im Konstruktor `List.unmodifiable`, identisch je Aufruf | O(1) je Aufruf |
| `ManifestView.childrenOf` | `List<StorageItem>` | je Elternteil im Konstruktor eingefroren; sonst `const <StorageItem>[]` | O(1) |
| `issuesOf`/`issuesFor` | `Set<StorageItemIssue>` | eine von acht `const`-Mengen | O(1) |
| `StorageKeyRing.keyFor` | `Uint8List` | Kopie je Aufruf; `add` kopiert die Eingabe | O(32) |
| `StorageTypesV1.byExtension` (PR 1) | `Map` | `const`, unverändert | – |

### Dart-Doc-Vorgaben (STD-DOC-01)

| Symbol | Pflichtinhalt |
|---|---|
| alle öffentlichen Symbole | Zweck, Parameter, Rückgabe, Ausnahmen (`ArgumentError`, `ManifestException`), Aufwand (Abschnitt „Aufwand“) |
| `StorageFlags` | Freigabe-Bedingung (s. o., AC-035) |
| `storageMaxExactInt` | Bedeutung (exakt in VM, dart2js, Wasm), Verwendung (Lesegrenze des Codecs, Kontingentwerte) |
| `StorageItem.hasValidStructure` | Regeln 4.5 mit Verweis auf die Konstanten; „Konstruktor prüft nicht“ |
| `ManifestCodec.decode` | Prüfreihenfolge, Zahlregel inkl. Gleitkommaformen für `ts`/`created` (K-3), `v` zuerst; doppelte JSON-Schlüssel: der letzte Wert gilt, den Parser erreichen ab 2b nur authentisch versiegelte Manifeste |
| `ManifestGuard.accept` | Regel aus FS 5.6.5, `false` = Rückspielung/Gabelung; Grenze ohne `seen` (neues Gerät) |
| `StorageTree` | Definition K-8 (Tiefe ohne Obergrenze, „keine Tiefe“ bei fehlendem, gelöschtem Elternteil, Datei als Elternteil oder Zyklus), Zykluserkennung, Aufwand beider Berechnungen; „die Map wird nicht kopiert, jeder Aufruf liest ihren aktuellen Stand“ |
| `ManifestView` | Anzeigeregeln, Löschmarken nie angezeigt (Q-05), Aufwand: Konstruktor O(n), `depthOf` O(1); Vorbedingung `areaOwner`; Vorbedingung eindeutige `id` (bei doppelter gilt die letzte) |
| `WriteContext`, `ManifestView`/`issuesFor`, Speicherrechte, `PrivacyRule.acceptUpdate` | Vorbedingung an der Vertrauensgrenze ausgeschrieben (Abschnitt „Autorisierungspunkte“) |
| `ManifestOps.apply` | Prüfreihenfolge je Operation, Zustand über die Liste, Grenze K-7 (Formverstöße ohne eigene Prüfung fängt die Selbstprüfung des `ManifestWriter`, Lösung #715, 4.6 Schritt 4), `now` ungeprüft; Vorbedingungen: `base.area` ist derselbe Bereich wie `ctx.area`, und die `id` der Basis sind eindeutig (wie aus `ManifestCodec.decode`); keine Ausnahme bei Formverstößen |
| `StorageKeyRing` | „ein Ring je Bereich“ (Familienring nur für `SharedArea`, Ring der Person p nur für `PrivateArea(p)`) und die ausgeschriebene Folge eines falschen Rings (R13); Vergleich ohne frühen Abbruch; `toString` ohne Schlüssel |
| `StorageQuota.checkUpload` | überlauffreier Vergleich; `ArgumentError` bei Wert < 0 oder > `storageMaxExactInt` |
| `StoragePaths` | zulässige Formen von `root` und IDs, `ArgumentError` ohne Wert, kein Pfad aus ungeprüften Teilen |

Dart-Doc und Kommentare unter `lib/` verweisen nicht auf Kennungen dieses Entwurfs oder der Anforderung (keine L-, R-,
EN-, TB-, A-Nummern, keine „Pflicht-Nachweis n“); Verweise auf die Lösung nur mit Abschnitt („Lösung #715, 4.6“), wie
in PR 1. Kommentare dürfen `random:`, `<<`, `>>` nennen (die Regeln prüfen ohne Kommentare); Zeichenketten nicht, und
kein Bezeichner `random` steht vor einem `:` (auch nicht im Bedingungsausdruck `c ? random : x`), weil die Regel aus
AC-036 jede solche Stelle meldet. `package:boring` steht unter `lib/` nirgends (AC 022 (b) (PR 1)).

### Breaking Changes

Keine. `permissions.dart` wird nur ergänzt. `storage_area.dart`: nur Zeile 4 wird zu „Die übrigen Teile der
Bereichsdomäne stehen in den übrigen Dateien von `lib/domain/storage/`; ein Schlüsselring je Bereich ist
`StorageKeyRing` (#715 S1).“ Zeilen 11–12 bleiben (kein `==`). Alle öffentlichen Signaturen bleiben (prüft
`ac085MissingAreaSignatures` im Architekturtest). Die Dateien aus PR 1 unter `lib/` bleiben sonst unverändert (AC-085).

## Datenfluss und Vertrauensgrenzen

### Datenfluss (S1: nur Tests rufen auf)

```
Klartext-Bytes, Kontext (F, Bereich, Kopf-Epoche) ─▶ ManifestCodec.decode ─▶ StorageManifest | ManifestException   (TB1)
seen, Kandidat (epoch, rev, sha256) ───────────────▶ ManifestGuard.accept ─▶ bool                                (TB1)
StorageManifest, areaOwner ────────────────────────▶ ManifestView: StorageTree.allDepths, issuesFor ─▶ Baum      (TB1)
StorageManifest, ops, WriteContext ────────────────▶ ManifestOps.apply
      Permissions.canWriteArea (einmal) → je Operation Tabelle 4.6 (Permissions.can…, StorageTree.depthOf,
      WriteRules, FnxFormat.sealedLength) ─▶ ManifestApplyResult ─▶ ManifestCodec.encode ─▶ Bytes                 (TB2)
Bereichsschlüssel ─────────────────────────────────▶ StorageKeyRing.add / keyFor (ab 2b an openManifest)          (TB7)
root, Familien-ID, Personen-/Blob-ID ──────────────▶ StoragePaths ─▶ Pfad (ab 2b an StorageRemote)                (TB2)
used, available, enc, limit ───────────────────────▶ StorageQuota                                                  (TB2)
privateFrom, today, Absender, privateAreaUsed ─────▶ PrivacyRule / Permissions.canReadPrivateArea                  (TB2)
```

### Vertrauensgrenzen und Validierung

| TB | Grenze | Eingabe und Validierung (Schema, STD-SEC-01) | STRIDE (Domänenteil) |
|---|---|---|---|
| TB1 | Manifest-Klartext → Codec/Guard/Anzeige (untrusted; ab 2b aus Nextcloud über `openManifest`) | UTF-8 streng, JSON, oberste Ebene Objekt, `v` zuerst, Schlüsselmengen exakt (oben und je Feldsatz), JSON-Typen, Zahlregel `readInt` mit Grenzen aus `StorageFormatV1`/`FnxFormat`, Kontext (`family`, `area`, `epoch`), ≤ `maxEntries` Einträge, Strukturregeln je Eintrag, `id` eindeutig; Anzeige: Fixpunkt des Namens, Typ-Allowlist `StorageTypesV1`, `owner` im privaten Bereich | S: abweichender Kontext → `contextMismatch`. T: Rückspielung/Gabelung → `accept` = `false`; Rest ohne `seen` (R2). R: `by`/`ts` selbst behauptet (S2 `storage_item`). I: Fehler nur mit Art, `toString` ohne Werte. D: `tooLarge`; Tiefen O(n) bzw. O(Tiefe) mit Zykluserkennung; feindliches JSON (R7). E: gefälschter `owner` wirkt nur in der eigenen App (R1); privat zählt `actor == areaOwner`; fremder `owner` privat → „nicht nutzbar“ |
| TB2 | Aufrufer → `ManifestOps`, Rechte, `PrivacyRule`, `StoragePaths`, `StorageQuota` (2a nur Tests; ab S2 Oberfläche/Ereignisse) | Rechte je Operation zuerst; Namen nur als Fixpunkt von `writeRules.name`; Typ nach `writeRules.type`; `size`-Bereich und `enc`; Tiefe; `limit:entries`; Formverstöße ohne eigene Prüfung → Selbstprüfung 2b (K-7); Pfade nur aus geprüften IDs und `root` (Allowlist, STD-SEC-07); Kontingentwerte mit Bereichsprüfung | S: fremder `actor` → `denied`. T: keine stille Normalisierung von Namen. R: `by`, `ts` je Änderung (STD-DI-01). D: Grenzen, keine Ausnahme bei `size` außerhalb. E: unter der Vorbedingung `areaOwner` (R14) schreibt ein Moderator nie fremde private Bereiche/Anhänge; Moderator liest privat nur vor dem Stichtag; `privateFrom` nach Erreichen nicht in die Zukunft |
| TB5 | Produktivcode → Zufallsquelle | Architekturregel gegen `random:` und eigene `StorageRandom` (AC-036, K-2); die Domäne erzeugt keinen Zufall | S/I: keine vorhersagbaren Nonces, DEKs, `blobId`s |
| TB7 | Schlüsselmaterial → `StorageKeyRing` (ab S2 aus `storage_key`) | Epoche in `FnxFormat.minManifestEpoch..maxManifestEpoch`, genau 32 Byte, ≤ `maxEpochs`, Kopien rein und raus | S: abweichender Schlüssel für bekannte Epoche → `conflict`, alter bleibt. T: Puffer des Aufrufers ändert den Ring nicht. I: kein Schlüssel in `toString`; Vergleich ohne frühen Abbruch. D: `limit`. E: falscher Ring für einen Bereich (R13), in S1 nur Vorbedingung |

### Autorisierungspunkte

| Ort | Prüfung | Ergebnis bei Verstoß |
|---|---|---|
| `ManifestOps.apply`, jede Operation zuerst | `Permissions.canWriteArea(area: ctx.area, actor, actorIsJoined, areaOwner)` (einmal je `apply` berechnet; `ctx` ist für alle Operationen gleich) | `denied`, auch bei sonst ungültigen Eingaben |
| `apply` `rename` / `delete` | `canRenameStorageItem` / `canDeleteStorageItem` mit `ownerId = item.owner` (nach `notFound`, `alreadyDone`) | `denied` |
| `apply` `replace` | `canReplaceStorageItem` (nach `notFound`, `alreadyDone`, vor `conflict`) | `denied` |
| `ManifestView`/`issuesFor` | `PrivateArea`: `areaOwner == null` oder `owner != areaOwner` | `owner` → „nicht nutzbar“ |
| `canReadPrivateArea`, `canConfigureStorage` | nur Regeln in S1; Aufrufer ab S2/S3 | – |

**Vorbedingung an der Vertrauensgrenze (STD-SEC-02, R14)**, ausgeschrieben im Dart-Doc von `WriteContext`,
`ManifestView` (mit `issuesFor`), den fünf Speicherrechten mit Personenbezug und `PrivacyRule.acceptUpdate`: Bei
`PrivateArea(p)`/`AttachmentArea(p)` ist `areaOwner` die Matrix-ID der Person p aus dem bestätigten Mitgliedszustand,
nie standardmäßig die eigene ID; `actor` (eigene Matrix-ID), `actorIsJoined`, `actorIsModerator` und `family` stammen
ebenso aus dem bestätigten Zustand beigetretener Mitglieder (`Permissions.roleOf`/`isModeratorId`); bei
`canReadPrivateArea` gilt das für `targetUserId` und dessen `privateFrom`; bei `acceptUpdate` stammt
`senderIsModerator` aus dem bestätigten Zustand des Absenders und `current` ist der gespeicherte Stichtag derselben
Person. Die Domäne kann die Zuordnung `personId` → Matrix-ID nicht prüfen. Bei `ManifestOps.apply` zusätzlich:
`base.area` ist derselbe Bereich wie `ctx.area` (R16), und die `id` der Basis sind eindeutig (wie aus
`ManifestCodec.decode`; sonst gilt in der Arbeits-Map der letzte Eintrag einer `id`).

### Geheimnisse und Ausgabekodierung

- Geheimnisse: `key` (DEK) in `StorageItem`, `CreateFile`, `Replace`; Bereichsschlüssel im `StorageKeyRing`. Keines
  erscheint in `toString` oder Ausnahmen (STD-SEC-04): `toString` ohne Werte für `StorageItem`, `StorageManifest`,
  `ManifestSeen` (ohne `sha256`), `CreateFile`, `Replace`, `StorageKeyRing` (weder base64, base64url, hex noch
  Byteliste; Test vorhanden), `ManifestException` (nur Art).
- Personenbezogen (Namen, Matrix-IDs, „privat ab“): ebenfalls nicht in `toString`/Meldungen; `PrivateFrom.toString`
  liefert das Datum (nötig für ISO-Form und Test; der Typ trägt keinen Personenbezug).
- `ArgumentError`-Meldungen nennen keinen Wert (Muster `PrivateArea`, z. B. `ArgumentError('genau 32 Zeichen [0-9a-f]
  erwartet', 'blobId')`).
- Ausgabe des Codecs: kompaktes JSON nur aus Ganzzahl-Token, Escaping des SDK-Encoders; Pfade nur aus geprüften Teilen.
- Die Domäne protokolliert nie (keine `AppLog`-Zeile, kein `print`).
- Testwerte sind synthetisch mit geringer Entropie (`keyB64(n)`, `shaHex(n)`); der secrets-Check bleibt grün.

## Algorithmen, Datenmengen und Ressourcen

Datenmengen (NFR): Manifest bis 10 000 Einträge bzw. 16 MiB; üblich 10 bis 2 000; typischer Eintrag ≈ 444 Byte
(10 000 ≈ 4,4 MB), größter ehrlicher Eintrag ≈ 1 357 Byte (10 000 ≈ 13,57 MB). Keine Verschiebungsoperatoren, kein
64-Bit-Zugriff, Konstanten über 2^31 nur als Literale aus `StorageFormatV1`/`FnxFormat` bzw. `storageMaxExactInt`
(AC 023 (PR 1)); `^` und `|` (Ringvergleich) sind keine Verschiebungen.

**Aufwand der öffentlichen Methoden** (n Einträge, k Operationen, m Mitglieder): O(1) – `StorageItem`-Getter,
`fieldSetFor`, `hasValidStructure` (Feldlängen begrenzt), `ManifestGuard.accept`,
`ManifestView.rootItems`/`childrenOf`/`depthOf`, `StorageKeyRing.add`/`keyFor`/`current`, `StorageQuota` außer
`usageByArea`, `PrivacyRule`, `PrivateFrom.tryParse`, `StoragePaths` (Längen begrenzt), Speicherrechte außer
`canReadPrivateArea`; O(|name|) ≤ 100 bei gültigen Einträgen – `issuesOf`/`issuesFor`/`isUsable`; O(m) –
`canReadPrivateArea`; O(Tiefe) ≤ n – `StorageTree.depthOf`; O(n) – `encode`, `decode`, `StorageManifest(…)`,
`StorageTree.of`, `allDepths`, `ManifestView(…)`, `usageByArea`; O(n + k + Σ Tiefe der `create`) – `apply`, schlimmster
Fall O(n + k · n) (R12).

### Codec

- **encode**, O(n): `JsonUtf8Encoder(null, _toEncodable, 65536).convert(top)` mit `top = {v: _version, family, area:
  area.areaLabel, epoch, rev, entries: manifest.entries}`; `Object? _toEncodable(Object? value)` bildet `StorageItem`
  auf eine Map in Feldsatz-Reihenfolge ab (`StorageItem.fieldSetFor(item.kind, del: item.del)`; `kind` als
  `kind.name`), sonst `JsonUnsupportedObjectError`. Ergebnis `out is Uint8List ? out : Uint8List.fromList(out)`. Der
  Encoder (Indent `null`) ist gleichwertig zu `jsonEncode` (A-08): kompakt, gleiches Escaping, einzelne Surrogate als
  `\uXXXX` (R8). Grund für den UTF-8-Encoder mit Puffer statt `utf8.encode(jsonEncode(…))`: kein Zwischen-String; der
  Writer in 2b übernimmt ihn unverändert für sein Speicherbudget. Ints werden als Ganzzahl-Token geschrieben (VM:
  `int`; JS: ganzzahlige Zahl < 2^53, keine Exponentenform unter 1e21). Zwei Kodierungen derselben Werte sind
  byte-gleich. Kodieren validiert nicht.
- **decode**, O(n), feste Prüfreihenfolge (die erste Abweichung bestimmt die Fehlerart):
  1. `Utf8Decoder(allowMalformed: false).fuse(JsonDecoder()).convert(bytes)`; `FormatException` → `invalid`. Oberste
     Ebene keine `Map<String, Object?>` → `invalid`.
  2. `v` fehlt oder keine Zahl → `invalid`; `readInt(v, -storageMaxExactInt, storageMaxExactInt)` = `null` (Bruch,
     nicht endlich, außerhalb) → `invalid`; Ganzzahl ≠ `_version` → `unsupportedVersion`. `v` vor allen übrigen
     Feldern (AC-039).
  3. Schlüsselmenge genau `{v, family, area, epoch, rev, entries}` (Länge 6 und jeder Schlüssel vorhanden) → sonst
     `invalid`.
  4. `family`, `area` sind `String`; `epoch = readInt(…, FnxFormat.minManifestEpoch, FnxFormat.maxManifestEpoch)`;
     `rev = readInt(…, StorageFormatV1.minRev, StorageFormatV1.maxRev)`; `entries` ist `List<Object?>` → sonst
     `invalid`.
  5. `family != familyId`, `area != area.areaLabel` oder `epoch != headerEpoch` → `contextMismatch`.
  6. `entries.length > StorageFormatV1.maxEntries` → `tooLarge`.
  7. Je Element `_decodeEntry(Object? raw) → StorageItem?` (`null` = Formfehler): `Map<String, Object?>`; `kind`
     `"file"`/`"dir"`; `del` ist `bool`; Schlüsselmenge = `StorageItem.fieldSetFor(kind, del: del)`;
     Zeichenkettenfelder `String`; Zahlfelder `readInt(…, -storageMaxExactInt, storageMaxExactInt)`; Eintrag bauen.
     Danach `hasValidStructure` (die einzige Stelle der Bereichsgrenzen je Eintrag) und `id` eindeutig
     (`Set<String>`). Jeder Verstoß → `invalid`. Hilfen `_entryString`, `_entryInt` (STD-CODE-04).
  8. `StorageManifest(family, area: <übergebenes Objekt>, epoch, rev, entries)`.
- Gefangen wird nur `FormatException`; `StackOverflowError`, Speicherfehler u. a. gehen unverändert nach oben
  (fail-closed, R7). JSON-Werte werden nur über Typprüfungen (`is`, Muster) gelesen, nie dynamisch aufgerufen
  (`avoid_dynamic_calls`, `strict-casts`).
- Doppelte Schlüssel in einem JSON-Objekt: `JsonDecoder` übernimmt den letzten Wert; S1 prüft das nicht (Vormerkung S2).
- `v` als Ganzzahl außerhalb ±`storageMaxExactInt` (z. B. `1e300`) gilt als `invalid`, nicht `unsupportedVersion`
  (nicht von der Anforderung festgelegt; fail-closed, EN-3).
- Keine eigene Bytegrenze in `decode`: Die Länge ≤ `StorageFormatV1.maxManifestLength` prüft ab 2b der Leser vor dem
  Entschlüsseln (Kopf, `FnxFormat.readPlainLength`); eine zusätzliche Grenze im Codec ist Vormerkung S2.
- Ein führendes UTF-8-BOM (`EF BB BF`) wird nicht eigens behandelt; das Ergebnis hängt am SDK-Decoder. Ein ehrlicher
  Writer schreibt kein BOM (`encode`). Festlegen und testen: Vormerkung S2.

### ManifestGuard

`accept(seen, candidate)`: `seen == null` → `true`; sonst `false`, wenn `candidate.epoch < seen.epoch`,
`candidate.rev < seen.rev` oder `candidate.rev == seen.rev && candidate.sha256 != seen.sha256`; sonst `true`. O(1).
Deckt die Tabelle AC-043 vollständig ab (`(4, 10, H')` fällt unter die dritte Bedingung).

### StorageTree (K-8)

- Schrittfunktion (eine Definition, `_validParent(StorageItem e) → StorageItem?`): Elternteil `p = byId[e.parent]`
  ist gültig, wenn vorhanden, lebend und Ordner. `parent == ''` ist die Wurzel. Tiefe = 1 + Zahl gültiger
  Ordner-Vorfahren; kaputte Kette (fehlend, gelöscht, Datei) oder Zyklus → `null`. Löschmarken haben eine Tiefe nach
  derselben Definition (die Anzeige zeigt sie nicht).
- `depthOf(id)`: `e = byId[id]`, fehlt → `null`; iterativ nach oben mit `Set<String> visited` dieses Aufrufs
  (Start-`id` zuerst); bei `parent == ''` Ergebnis; ungültiges Elternteil → `null`; Elternteil schon besucht → `null`
  (Zyklus oder Kette in einen Zyklus). O(Tiefe), höchstens n Nachschläge, keine Obergrenze.
- `allDepths()`: Ergebnis-Map `depths` und Zustand je `id` (unbesucht / auf dem Weg / fertig). Je unbesuchtem Eintrag
  ein Lauf nach oben, der die Einträge auf einen Stapel legt, bis (a) Wurzel → Tiefe 1 für den obersten, rückwärts +1;
  (b) fertiger Vorfahr mit Tiefe d → rückwärts d + 1, …; (c) fertiger Vorfahr ohne Tiefe, ungültiges Elternteil oder
  Vorfahr „auf dem Weg“ (Zyklus) → alle Einträge des Stapels `null`. Jeder Eintrag kommt höchstens einmal auf einen
  Stapel; O(n) Nachschläge über `Map`, kein Rekursionsstapel (VM, DDC, Wasm). Die Map enthält genau die `id` aller
  Einträge. Beide Berechnungen liefern je Eintrag dasselbe Ergebnis (AC-045), weil beide genau `_validParent` folgen
  und ein Weg ohne Wurzel in beiden `null` ergibt.
- Struktur von `allDepths` (STD-CODE-04, kognitive Komplexität je Funktion ≤ 15): `allDepths` iteriert nur über die
  Einträge und ruft je unbesuchtem Eintrag zwei private Hilfen: `int? _climb(StorageItem start, List<StorageItem>
  stack, Map<String, _Visit> state, Map<String, int?> depths)` (Lauf nach oben, legt den Stapel an, liefert die
  Basistiefe: 0 bei Wurzel, d bei fertigem Vorfahr, `null` bei Fall (c)) und `void _settle(List<StorageItem> stack,
  int? base, Map<String, _Visit> state, Map<String, int?> depths)` (rückwärts `base + 1, base + 2, …` bzw. `null`,
  Zustand „fertig“). `_Visit` ist ein privates `enum { onPath, done }`.
- Die Map wird nicht kopiert; nichts wird über Aufrufe zwischengespeichert (das Memo lebt nur in einem
  `allDepths`-Lauf). `apply` ändert seine Arbeits-Map nur zwischen zwei Aufrufen.

### ManifestView

Konstruktor O(n): `_depths = StorageTree.of(manifest.entries).allDepths()` als privates `final` Feld (`of` baut die Map
einmal; bei doppelter `id` gilt der letzte Eintrag; aus dem Codec kommen nur eindeutige; nach dem Konstruktor nie
geändert, nie herausgegeben). Je lebendem Eintrag in Manifest-Reihenfolge: `parent == ''`, Tiefe `null` oder Tiefe >
`StorageFormatV1.maxDepth` → Wurzel, sonst Liste des Elternteils (`Map<String, List<StorageItem>>`). Löschmarken werden
übersprungen (weder Baum noch Wurzel). Danach `List.unmodifiable` je Liste. Ein Eintrag mit Tiefe ≤ `maxDepth` hat
immer ein Elternteil mit Tiefe < `maxDepth`, das selbst im Baum steht; der Baum ist damit zusammenhängend.

`issuesFor(item, {area, areaOwner})`: Löschmarke → leere Menge; `name`: `name == null` oder
`StorageNames.normalizeV1(name) != name`; `type` (nur lebende Dateien): `name == null` oder
`StorageTypesV1.mimeForName(name) != mime`; `owner` (nur `PrivateArea`): `areaOwner == null || owner != areaOwner`.
Ordner haben keine Typprüfung (AC-044). Index `(name ? 1 : 0) + (type ? 2 : 0) + (owner ? 4 : 0)` in acht `const`-Mengen
(Elemente in Aufzählungsreihenfolge). Die Anzeige nutzt die eingefrorenen Regeln v1, nicht `WriteRules`.

### ManifestOps.apply

- **Aufbau** O(n): Arbeits-Map `working` (`LinkedHashMap` `id → StorageItem` in Manifest-Reihenfolge), Kinderzähler
  `liveChildren` (`parent → Zahl lebender Kinder`, je lebendem Eintrag mit `parent != ''` +1), `tree =
  StorageTree(working)` (keine Kopie), `canWrite = Permissions.canWriteArea(…)` einmal.
- **Zustand über die Liste (A-03)**: Jede Operation sieht die Wirkung der vorigen. `ok` ersetzt bzw. ergänzt den
  Eintrag in `working` (Schlüsselreihenfolge bleibt, neue Einträge hinten). `liveChildren`: `ok` bei `create` +1 beim
  Elternteil (`parent != ''`); `ok` bei `delete` −1 beim Elternteil des gelöschten Eintrags; `rename`/`replace` ändern
  ihn nicht; jedes andere Ergebnis ändert nichts. O(1) je Operation.
- **Struktur** (STD-CODE-04): `_applyCreate`, `_applyRename`, `_applyReplace`, `_applyDelete` hinter einem
  erschöpfenden `switch` über `ManifestOp`; Hilfen `_isIdenticalCreate`, `_checkParent` (liefert `notFound`,
  `invalidDepth` oder `null`), `_isAcceptableName` (auch `rename`), `_isValidEnc` (auch `replace`).
- **`create`** (Datei und Ordner), Reihenfolge AC-047:
  1. `!canWrite` → `denied`.
  2. `working[id]` vorhanden: identisch (lebend, `owner == actor`, gleiche `kind, parent, name, blob, key, sha256`;
     beim Ordner sind die drei Dateifelder beidseits `null`) → `alreadyDone`; sonst (anderer Wert, fremder `owner`,
     Löschmarke) → `exists`.
  3. und 4. `_checkParent`, nur bei `parent != ''`, mit genau einer Tiefenberechnung:
     `final p = working[parent]; if (p == null || !p.isLive || !p.isDir) return notFound;`
     `final parentDepth = tree.depthOf(parent); if (parentDepth == null) return notFound;`
     `if (parentDepth >= StorageFormatV1.maxDepth) return invalidDepth;` – die lokale Variable wird nach der
     Null-Prüfung zu `int` (Typ-Promotion, kein `!`). Ein `parent`, der nicht 32 hex ist, fehlt in der Map und fällt
     bei `notFound` auf. Tiefe des neuen Eintrags = `parentDepth + 1`, ohne Obergrenze der Berechnung.
  5. `name.isEmpty || name == '..' || ctx.writeRules.name(name) != name` → `invalidName` (keine stille Normalisierung).
  6. Datei: `ctx.writeRules.type(name) != mime` → `invalidType`.
  7. Datei: `size < 0 || size > StorageFormatV1.maxContentLength` → `invalidEnc` ohne Aufruf von `sealedLength`;
     sonst `enc != FnxFormat.sealedLength(FnxKind.content, size)` → `invalidEnc`.
  8. `working.length >= StorageFormatV1.maxEntries` (Löschmarken zählen) → `limitEntries`.
  9. `ok`: neuer `StorageItem` mit `owner = by = actor`, `v = 1`, `created = ts = now`, `del = false`, übrige Felder
     unverändert aus der Operation.
- **`rename`**: (1) `!canWrite` → `denied`; (2) `working[id]` fehlt oder Löschmarke → `notFound`; (3) `item.name ==
  name` → `alreadyDone`; (4) `!canRenameStorageItem(ownerId: item.owner, …)` → `denied`; (5) Name wie `create`
  Schritt 5 → `invalidName`; (6) Datei: `writeRules.type(name) != item.mime` → `invalidType`; (7) `ok`: `name` neu,
  `v + 1`, `by = actor`, `ts = now`.
- **`replace`**: (1) `denied`; (2) fehlt, Löschmarke oder Ordner → `notFound`; (3) `item.blob == op.blob` →
  `alreadyDone`; (4) `!canReplaceStorageItem` → `denied`; (5) `item.blob != op.expectedBlob` → `conflict` (auch bei
  `expectedBlob`, der nicht 32 hex ist); (6) `writeRules.type(item.name) != op.mime` → `invalidType`; (7) `size`/`enc`
  wie `create` Schritt 7 → `invalidEnc`; (8) `ok`: `blob, key, sha256, size, enc, mime` neu, `v + 1`, `by`, `ts`;
  `name`, `owner`, `created` bleiben. Kommentar an `_applyReplace`: `conflict` entsteht erst nach `canWriteArea` und
  `canReplaceStorageItem`; das Löschen nach `conflict` in 2b stützt sich darauf.
- **`delete`**: (1) `denied`; (2) fehlt → `notFound`; (3) Löschmarke → `alreadyDone` (auch wenn ein anderer gelöscht
  hat); (4) `!canDeleteStorageItem` → `denied`; (5) Ordner mit `liveChildren[id] > 0` → `notEmpty`; (6) `ok`:
  Löschmarke im Feldsatz (`blob` bleibt bei Dateien; `name, mime, size, enc, key, sha256` entfallen), `v + 1`,
  `by = actor`, `ts = now`.
- **Ergebnis**: `hasChanges` = mindestens ein `ok`; dann `StorageManifest(family: base.family, area: base.area,
  epoch: base.epoch, rev: base.rev, entries: working.values)` (eine Kopie; `rev`/`epoch` setzt der Writer), sonst
  `manifest` = `base`. `results` unveränderlich, ein Ergebnis je Operation in Listenreihenfolge. Die Basis bleibt
  unverändert (ihre Liste ist unveränderlich, `working` ist eine eigene Map).
- **K-7**: `apply` wirft bei keinem Formverstoß der Operationen: `size` außerhalb → `invalidEnc` ohne `sealedLength`;
  `id`/`parent` nicht 32 hex → `notFound` über die Map; `expectedBlob` ungültig → `conflict`; `mime` → `invalidType`.
  Ungeprüft bleiben `id` bei `create`, `blob`, `key`, `sha256`, die `mime`-Form unter erweiterten `WriteRules`,
  `actor` und `now`; sie ergeben das Ergebnis nach der Tabelle und fallen in 2b in der Selbstprüfung auf (AC 073
  (2b)). Ausnahmen aus übergebenen `WriteRules`-Funktionen und `Error`-Typen gehen unverändert nach oben.
- **Wiederholbarkeit (AC-051)** folgt aus Schritt 2 bzw. den `alreadyDone`-Zeilen: noch einmal angewendet ergibt
  `create` `alreadyDone` (identisch), `rename` `alreadyDone` (gleicher Name), `replace` `alreadyDone` (gleiches `blob`),
  `delete` `alreadyDone`; `[create X, delete X]` ergibt beim zweiten Mal `[exists, alreadyDone]`.

### Übrige Bausteine

- **`StorageKeyRing`** (`Map<int, Uint8List>`, `int? _current`): `add` → Epoche außerhalb
  `FnxFormat.minManifestEpoch..maxManifestEpoch` oder `key.length != _keyLength` (32) → `invalid`; bekannte Epoche →
  Vergleich aller 32 Byte ohne frühen Abbruch (`diff |= a[i] ^ b[i]`) → `duplicate` bzw. `conflict` (alter Schlüssel
  bleibt); `length >= maxEpochs` → `limit`; sonst `Uint8List.fromList(key)` speichern, `_current = max`. `keyFor` →
  `Uint8List.fromList` oder `null`. Reihenfolge `invalid` → bekannt → `limit` → `added` (eine bekannte Epoche ergibt
  auch bei vollem Ring `duplicate`/`conflict`). `toString` nennt nur die Zahl der Epochen.
- **`StorageQuota`** (Obergrenze der Werte: `storageMaxExactInt`):
  - `appBytes(gb)`: `gb` außerhalb `minGb..maxGb` → `ArgumentError`; sonst `gb * bytesPerGb` (≤ 2^40, exakt).
  - `effectiveLimit(appGb, used, available)`: `app = appBytes(appGb)`; `used` < 0 oder > `storageMaxExactInt` →
    `ArgumentError`; `available` < −3 oder > `storageMaxExactInt` → `ArgumentError`; `available` −1, −2, −3 → `app`;
    sonst überlauffrei `available >= app - used ? app : used + available` (= `min(app, used + available)`).
  - `serverBelowApp(appGb, used, available)`: dieselbe Prüfung; −1..−3 → `false`; sonst `available < app - used`.
  - `checkUpload(used, enc, limit)`: jeder Wert < 0 oder > `storageMaxExactInt` → `ArgumentError` (Meldung ohne Wert);
    sonst `used <= limit && enc <= limit - used` (kein `used + enc`).
  - `usageByArea`: Summe `enc` lebender Dateien, O(n); über 2^53 im Web ungenau nur bei feindlichen Manifesten (R1).
- **`PrivateFrom.tryParse`**: Länge genau 10; Ziffern je Code-Unit `0x30..0x39` an 0–3, 5–6, 8–9; `-` an 4 und 7
  (kein `RegExp` mit `\d`, kein `$` vor Zeilenumbruch); Jahr 1 bis 9999, Monat 1 bis 12, Tag 1 bis Monatslänge
  (Schaltjahr `y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)`). `compareTo` über `year * 10000 + month * 100 + day`;
  `==`/`hashCode` über dieselbe Zahl. Keine Vergleichsoperatoren.
- **`PrivacyRule`** (Vergleiche über `compareTo`): `readableByModerators(pf, today)` = `pf != null &&
  today.compareTo(pf) < 0`; `isPrivateReached(current, today)` = `current != null && today.compareTo(current) >= 0`.
  `acceptUpdate`, erste zutreffende Zeile (Lösung 5.5, Tabelle AC-060), mit `inc = PrivateFrom.tryParse(incoming)`
  bei `incoming != null`: kein Moderator → `ignore`; `incoming == null` → `accept` (ab sofort privat); `incoming !=
  null` und `inc == null` → `ignore`; `isPrivateReached(current, today)` und `inc.compareTo(today) > 0` → `ignore`;
  `current == null` und `privateAreaUsed` → `ignore`; `current == null` → `accept` (Erstangabe); nicht erreicht →
  `accept` (F9); erreicht und `inc.compareTo(today) <= 0` → `accept`. Die Zeilenfolge steht im Dart-Doc.
- **`StoragePaths.isValidRoot`**: Länge ≥ 1, `split('/')` ergibt 1 bis `_maxRootSegments` (4) Segmente; jedes
  Segment 1 bis `_maxSegmentLength` (64) Zeichen, erstes aus `[A-Za-z0-9]`, übrige aus `[A-Za-z0-9._-]` (Prüfung je
  Code-Unit). Damit sind `''`, `/x`, `x/`, `a//b`, `.`, `..`, `a/../b`, `-a`, `a b`, `a\b`, `%2e%2e`, `ä`, 65 Zeichen und
  5 Segmente ungültig. Struktur (STD-CODE-04, kognitive Komplexität je Funktion ≤ 15): `isValidRoot` prüft nur Länge
  und Segmentzahl und ruft je Segment `static bool _isValidSegment(String segment)` (Länge, erstes Zeichen, übrige),
  das je Code-Unit `static bool _isSegmentUnit(int unit, {required bool first})` nutzt. Konstruktor: ungültiges `root`
  bzw. `!isId(familyId)` → `ArgumentError` (fester Text, ohne Wert); `familyDir = '$root/$familyId'`, die übrigen
  Pfade daraus; jeder Bauer prüft seine IDs vor dem Zusammensetzen.

### Grenzen, Nebenläufigkeit, Event-Loop

- Grenzen: nur aus der Tabelle „Formatgrenzen“ (10 000 Einträge, 2^52 für `rev`, 2^40 für `size`, Tiefe 16 für neue
  Einträge, 1 000 Epochen, `root` ≤ 4 Segmente zu 64 Zeichen).
- Laufzeit-Timeouts: Die Domäne hat kein Netz und keine Wartezeiten. Test-Timeouts: Abschnitt „Timeouts (D-5)“.
- Nebenläufigkeit: Alle Funktionen sind synchron und ohne gemeinsamen Zustand; `StorageKeyRing` ist ein einfacher
  veränderlicher Wert im aufrufenden Isolate.
- Event-Loop (STD-PERF-05): Codec und `ManifestView` laufen in S1 nur in Tests. Vormerkung S2 (PR-Text):
  `Isolate.run`/`compute` für Manifeste mit begrenzter Parallelität, im Web Worker.

### Performance-Budget und Messung (AC-086, STD-PERF-01, STD-TEST-07)

| Messgröße (VM, macOS arm64) | Basis | Budget (Maximum aus 5 Läufen) |
|---|---|---|
| `apply` mit `create`, `rename`, `replace`, `delete` | 1 000 typische Einträge | < 100 ms |
| dto. | 9 999 typische Einträge | < 1 000 ms |
| `apply` mit einem `create` unter D10 000 | Kette aus 10 000 Ordnern | < 100 ms |
| `ManifestView(…)` plus `isUsable` für jeden Eintrag | 10 000 typische Einträge | < 100 ms |
| dto. | Kette aus 10 000 Ordnern | < 100 ms |

Erwartung: Aufbau O(n) dominiert (Map, Kinderzähler, eine Kopie bzw. Tiefen und Kinderlisten); `isUsable` ist O(|name|)
je Eintrag. 10 000 Einträge liegen im einstelligen bis niedrigen zweistelligen Millisekundenbereich auf der VM. Die
Messdatei beschreibt der Abschnitt „Laufzeitmessung“.

## Fehlerbehandlung

| Klasse | Herkunft | Verhalten nach außen |
|---|---|---|
| `ManifestException(ManifestError)` | `ManifestCodec.decode` | Ausnahme mit genau einer Art; keine Ursache, kein Klartext, kein Wert (A-05, STD-CODE-06-Abweichung; STD-SEC-10) |
| `ArgumentError` | Programmierfehler: `StoragePaths` (ID, `root`, Familien-ID), `StorageQuota` (`appBytes`, Werte < 0, < −3, > `storageMaxExactInt`) | unverändert nach oben, feste Meldung ohne Wert |
| Ergebnisarten | `StorageOpResult`, `KeyRingAdd`, `PrivacyDecision`, `bool` aus Guard und Rechten | Rückgabewert, keine Ausnahme |
| `Error` (u. a. `StackOverflowError`, Speicherfehler) | SDK, Laufzeit | unverändert nach oben (fail-closed) |

- `apply` wirft bei keinem Formverstoß der Operationen (K-7); `sealedLength` wird nur mit gültigem `size` gerufen.
- `hasValidStructure` wirft nie (auch `sealedLength` nur bei gültigem `size`).
- Fail-closed im Codec: jeder Strukturverstoß ergibt `invalid` für das ganze Manifest (L2 der Lösung).
- Deny by default in allen Rechten: jeder nicht ausdrücklich erlaubte Fall ist `false` (`areaOwner == null`, Familie
  `null`, nicht beigetreten).
- Logging: keines in der Domäne (Q-03 der Vorlage, K-5 der Vorlage gilt nur für den Writer in 2b).

## Abhängigkeiten

Keine neuen Pakete, keine Änderung an `pubspec.*` (auch keine offene Entscheidung dazu). Genutzt werden nur das SDK
(`dart:convert`, `dart:typed_data`) und vorhandene Domänendateien. `package:webcrypto` bleibt nur in
`storage_crypto.dart`; der Ringtest nutzt `StorageCrypto` aus PR 1 als Test-Abhängigkeit (A-11).

## Abbildung AC → Umsetzung

Testnamen tragen die AC-ID und, wo vorhanden, die S1-AC-ID der Lösung (STD-TEST-01). Jede Testdatei unter
`test/domain/storage/` und die Fixture sind ohne `dart:io`, Isolate und `@TestOn` (Kopfkommentar „Browserfähig: ohne
`dart:io`, ohne Isolate, ohne `@TestOn`“).

| AC | Komponente/Funktion | Testart (Datei) |
|---|---|---|
| AC-035 (S1-AC7) | `StorageFlags` | Architektur: `enabled == false`; Muster `ContactFlags` per Regex; `///`-Zeilen enthalten die acht Begriffe (`test/architecture_storage_test.dart`) |
| AC-036 (S1-AC7) | Regel K-2 | Architektur mit Selbsttest (`architecture_storage_test.dart`, siehe „Architekturtest“) |
| AC-037 (S1-AC7) | neue Dateien in AC 022/AC 023 (PR 1); `permissions.dart` | Positivprobe als eigener Test, Importprobe `permissions.dart` (`architecture_storage_test.dart`) |
| AC-038 bis AC-042 (S1-AC8) | `ManifestCodec`, `StorageItem`, `StorageManifest` | Unit, Grenz-, Negativ-, Typfälle, ab 2^32, 10 000 größte Einträge (`test/domain/storage/manifest_codec_test.dart`, Chrome) |
| AC-043 (S1-AC8) | `ManifestGuard`, `ManifestSeen` | Unit, Entscheidungstabelle (`manifest_codec_test.dart`, Chrome) |
| AC-044 (S1-AC8) | `ManifestView`, `StorageItemIssue`, `issuesFor` | Unit, Anzeige, Kette 10 000 (`test/domain/storage/manifest_view_test.dart`, Chrome) |
| AC-045 (S1-AC8) | `StorageTree.depthOf`/`allDepths` | Unit, Ketten und Zyklen, Gleichheit beider Berechnungen (`manifest_view_test.dart`, Chrome) |
| AC-046 (S1-AC8) | Codec + `apply` mit verschärften `WriteRules` | Unit (`test/domain/storage/manifest_ops_test.dart`, Chrome) |
| AC-047 bis AC-051 (S1-AC2) | `ManifestOps.apply`, Operationen, `WriteContext`, `ManifestApplyResult`, Kinderzähler | Unit je Zeile der Tabelle 4.6, Reihenfolgefälle (`manifest_ops_test.dart`, Chrome) |
| AC-052 bis AC-055 (S1-AC3) | `Permissions` (sechs neue Regeln) | Entscheidungstabellen (`test/domain/storage/storage_permissions_test.dart`, Chrome) |
| AC-056 (S1-AC11) | `StorageKeyRing` | Unit; Bereichsbindung per Code-Review (`test/domain/storage/storage_key_ring_test.dart`, Chrome) |
| AC-057, AC-058 (S1-AC4) | `StorageQuota` | Unit, ab 2^32 (`test/domain/storage/storage_quota_test.dart`, Chrome) |
| AC-059, AC-060 (S1-AC6) | `PrivateFrom`, `PrivacyRule` | Entscheidungstabelle, K-4-Fälle einzeln (`test/domain/storage/privacy_rule_test.dart`, Chrome) |
| AC-061, AC-062 (S1-AC12) | `StoragePaths` | Unit, Zeichen für Zeichen (`test/domain/storage/storage_paths_test.dart`, Chrome) |
| AC-085 | Bestand | Teil als Test in `test/architecture_storage_test.dart` (Gruppe „Bestand und Wächter #709“: entfernte Ordnerpfade, Signaturen von `storage_area.dart`, Selbsttests); Diff-Teile per Befehl aus Pflicht-Nachweis 6 mit Ausgabe (Q-04); `test/tool/removed_paths_test.dart` |
| AC-086 | Laufzeit `apply`, `ManifestView` | Messung (`test/data/storage/manifest_benchmark_test.dart`, `@TestOn('vm')`) |
| AC-088, AC-089, AC-096 | FS | Datei-Lesetest + Durchsicht (`test/docs/storage_domain_docs_test.dart`) |
| AC-092 | Codetestplan | Datei-Lesetest (`storage_domain_docs_test.dart`) |
| AC-093 | PR-Text | ohne Test: bestätigte Ausnahme nach Q-04 (Kommentar im Kopf von `storage_domain_docs_test.dart`); Durchsicht durch den Orchestrator |
| AC-095 | `docs/ARCHITEKTUR.md` | Begriffstest + Durchsicht (`storage_domain_docs_test.dart`) |
| AC-097 | E-74-Nachtrag PR 2a | Datei-Lesetest inkl. D-1-Satz zeichengleich (F-1) + Durchsicht (`storage_domain_docs_test.dart`) |

### Abstimmung mit den Tests

Abgeglichen mit dem aktuellen Inhalt der Testdateien nach den vier Korrekturen aus Design-Gate Iteration 2; Entwurf
und Tests stimmen in diesem Stand überein. Die vier Korrekturen und ihre Deckung im Entwurf:

- **`manifest_codec_test.dart`, Hilfe `_numberTokens`:** liest Zahl-Token nur außerhalb von Zeichenketten (Beginn `-`
  oder Ziffer, weiter über `[0-9.eE+-]`); `true`, `false`, `null` ergeben keine Token. Zwei Selbsttests („true, false,
  null und Zeichenketten ergeben keine Zahl-Token“; „1.0, 1e3, -2 und 4E+2 werden als Zahl-Token erkannt“). Der
  AC-038-Fall prüft damit, dass `encode` nach dem Lesen von `1.0`/`1e3` nur Ganzzahl-Token schreibt – deckungsgleich
  mit „Ints werden als Ganzzahl-Token geschrieben“ (Abschnitt „Codec“, encode).
- **`manifest_ops_test.dart`, AC-047 (1):** die ungültige Eingabe ist `_file(size: -1, enc: 44)`; 44 ist
  `FnxFormat.sealedLength(FnxKind.content, 0)`, also verstößt nur `size`. Ergebnis `denied` folgt aus `create`
  Schritt 1 vor Schritt 7; ohne Schreibrecht wird `sealedLength` nie erreicht. Dieselbe Form (`size: -1, enc: 44`)
  nutzen die K-7-Fälle von `create` und `replace` (`invalidEnc` ohne Ausnahme, `sealedLength` nur bei gültigem
  `size`).
- **`storage_quota_test.dart`, AC-057 `checkUpload`:** je `limit` ein eigenes `enc ≤ limit` (`(4294967296,
  encFor(2147483648))`, `(1099511627776, 4296015900)`), damit `used = limit − enc ≥ 0` (Vorbedingung im Test
  geprüft). Deckungsgleich mit `checkUpload`: negative Werte → `ArgumentError`, sonst `used <= limit && enc <= limit -
  used`; Grenzfall `used + enc == limit` → `true`, `+ 1` → `false`.
- **`manifest_view_test.dart`, K-8-Fall:** „AC-045 S1-AC8 (K-8): Kette aus 9 999 Ordnern unter gelöschtem Elternteil
  (10 000 Einträge) → keine Tiefe für jeden Ordner, beide Berechnungen gleich, alle an der Wurzel“ statt 10 000
  Ordnern. 9 999 Ordner und die Löschmarke ergeben genau `StorageFormatV1.maxEntries`; der Rundlauf über den Codec in
  `_allLiveAtRoot` besteht (10 001 Einträge wären `tooLarge`, Codec Schritt 6). Erwartung: `_validParent` der D1
  liefert `null` (gelöschtes Elternteil), damit keine Tiefe für alle 9 999 Ordner in beiden Berechnungen; Anzeige
  stellt alle an die Wurzel, die Löschmarke erscheint nirgends.

Übrige Belege (unverändert gültig):

- **`manifest_ops_test.dart`:** `_apply` baut die Basis mit `manifestOf(entries, area: c.area)` (liest das Feld
  `WriteContext.area`; Vorbedingung `base.area` = `ctx.area` erfüllt); Operationen mit benannten Parametern,
  `const`-Konstruktoren und lesbaren Feldern (`newDocx.id`); `writeCtx(rules: WriteRules(type: …))` für AC-046;
  `ManifestApplyResult.results`/`manifest`/`hasChanges`; `StorageOpResult.invalidDepth` usw.; `toString` von
  `CreateFile`/`Replace` ohne `key`/`sha256`. Die Reihenfolgefälle laufen so durch die Schritte oben:

  | Fall (Test) | Basis / Operation | entscheidender Schritt |
  |---|---|---|
  | AC-047 `exists` vor `notFound` | X vorhanden, `parent` fehlt | `create` 2 vor 3 |
  | AC-047 `exists` vor `invalid:name` | X vorhanden, Name `' a.pdf'` | 2 vor 5 |
  | AC-047 `notFound` vor `invalid:name` | Elternteil fehlt, Name ungültig | 3 vor 5 |
  | AC-047 `invalid:depth` vor `invalid:name` | Elternteil D16, Name ungültig | 4 vor 5 |
  | AC-047 `invalid:name` vor `invalid:type` | `' a.pdf'` mit `image/png` | 5 vor 6 |
  | AC-047 `invalid:type` vor `invalid:enc` | `image/png`, `enc` 1 | 6 vor 7 |
  | AC-047 `invalid:enc` vor `limit:entries` | 10 000 Einträge, `enc` 1 | 7 vor 8 |
  | AC-048 `denied` vor `notFound` | leer, nicht beigetreten | `rename` 1 vor 2 |
  | AC-048 `alreadyDone` vor `denied` | fremder Eintrag, gleicher Name | 3 vor 4 |
  | AC-048 `denied` vor `invalid:name` | fremder Eintrag, `' b.pdf'` | 4 vor 5 |
  | AC-048 `invalid:name` vor `invalid:type` | `' a.png'` auf `a.pdf` | 5 vor 6 |
  | AC-049 `denied` vor `notFound` | leer, nicht beigetreten | `replace` 1 vor 2 |
  | AC-049 `notFound` vor `alreadyDone` | Löschmarke mit Blob A, neues Blob A | 2 vor 3 (Löschmarke ist `notFound`) |
  | AC-049 `notFound` vor `denied` | fremder Ordner | 2 vor 4 (Ordner ist `notFound`) |
  | AC-049 `alreadyDone` vor `denied` | fremder Eintrag, neues Blob = aktuelles | 3 vor 4 |
  | AC-049 `denied` vor `conflict` | veraltetes `expectedBlob`, ohne Schreib- bzw. Ersetzungsrecht | 1 bzw. 4 vor 5 |
  | AC-049 `conflict` vor `invalid:type`, `invalid:type` vor `invalid:enc` | wie Test | 5 vor 6, 6 vor 7 |
  | AC-050 `denied` vor `notFound` | leer, nicht beigetreten | `delete` 1 vor 2 |
  | AC-050 `alreadyDone` vor `denied` | fremde Löschmarke | 3 vor 4 |
  | AC-050 `denied` vor `notEmpty` | fremder Ordner mit lebendem Kind | 4 vor 5 |

  Die Kinderzähler-Fälle von AC-050 (Kind in derselben Liste angelegt bzw. gelöscht, abgelehnte oder wirkungslose
  Operationen) folgen aus der Regel „nur `ok` bei `create`/`delete` ändert `liveChildren`“.
- **Restgrenzen der Reihenfolgefälle:** „`notFound` vor `alreadyDone`“ ist bei `rename` und `delete` nicht mit genau
  zwei Verstößen darstellbar: Bei `rename` haben ein fehlender Eintrag und eine Löschmarke keinen Namen, der
  `alreadyDone` auslösen könnte; bei `delete` ist eine vorhandene Löschmarke gefunden, ihr `alreadyDone` setzt also das
  Fehlen von `notFound` voraus. Bei `create` ist „`denied` vor …“ durch Test (1) mit sonst ungültigen Eingaben belegt.
  Die Tests nennen das in Kommentaren; die übrigen benachbarten Paare sind belegt.
- **`manifest_view_test.dart`:** `ManifestView(m, areaOwner:)`, `rootItems`, `childrenOf` (auch unbekannte `id` →
  unveränderliche leere Liste), `depthOf`, `issuesOf`, `isUsable`, `ManifestView.issuesFor(item, area:, areaOwner:)`,
  `StorageTree(map)`, `StorageTree.of`, `allDepths()` mit genau den `id` aller Einträge (auch Löschmarken).
- **`manifest_codec_test.dart`:** `ManifestSeen(epoch:, rev:, sha256:)` ohne Vergleich von Werten (daher ohne `==`),
  `ManifestGuard.accept` als `bool`, `toString` von `StorageItem`/`StorageManifest`/`ManifestSeen` ohne Geheimnis.
- **`storage_key_ring_test.dart`:** `StorageKeyRing()`, `add`, `keyFor` (als `StorageKeyLookup`), `current`;
  `toString` ohne Schlüssel in vier Formen.
- **`privacy_rule_test.dart`:** `PrivateFrom.tryParse`, `year`/`month`/`day`, `toString`, `compareTo` und
  Wertgleichheit (`==`); keine Vergleichsoperatoren (der Entwurf sieht keine vor).
- **`storage_quota_test.dart`, `storage_paths_test.dart`, `storage_permissions_test.dart`:** `throwsArgumentError`,
  `StoragePaths(root:, familyId:)`, `isValidRoot`, `Permissions.can…` mit benannten Parametern.
- **`manifest_benchmark_test.dart`, `architecture_storage_test.dart`, `storage_domain_docs_test.dart`:** wie in den
  folgenden Abschnitten beschrieben.
- Fixture `test/fixtures/storage/storage_items.dart`: nur, was Tests von 2a nutzen (STD-CODE-08); Bausteine nur für
  den Writer (übergroße feindliche Einträge) kommen mit 2b. `hostileMime` (127 Zeichen aus `[a-z0-9.+/-]`) bleibt für
  AC-042.

### Architekturtest (Ergänzung von `test/architecture_storage_test.dart`, D-1)

- Neuer Import `package:family_nexus/domain/storage/storage_flags.dart`. Kommentar Z. 8–12 auf den Stand von 2a („PR 1
  und PR 2a“; die Prüfung `StorageFlags.enabled == false` steht in der Gruppe „Schalter und Zufall“ (Q-03 von PR 1),
  ebenso die Regel gegen `random:` (K-2) und die Positivprobe). Sonst nur hinzugefügte Zeilen; keine Zeile mit `test(`
  oder `expect(` entfällt oder ändert sich (D-1, AC-085).
- Neue öffentliche Hilfen (Muster `usesPlainRandom`), beide auf `stripComments(source)`:
  - `bool passesRandomArgument(String source) => RegExp(r'(?<![A-Za-z0-9_$])random\s*:').hasMatch(stripComments(source));`
    (benanntes Argument `random:`, auch in Zeichenketten; `_random:`/`xrandom:` zählen nicht).
  - `bool implementsStorageRandom(String source) => _implementsStorageRandom.hasMatch(stripComments(source));` mit
    `_implementsStorageRandom = RegExp(r'\b(?:implements|extends)\s+' r'(?:(?:[A-Za-z_$][\w$]*\.)?[A-Za-z_$][\w$]*(?:<[^{};]*?>)?\s*,\s*)*' r'(?:[A-Za-z_$][\w$]*\.)?StorageRandom\b')`
    (auch als weiterer Typ einer Liste, mit Importpräfix und Typargumenten mit Records; keine Typschranke).
  - Konstante `_domainFiles2a` mit den neun neuen Dateien.
- Gruppe „Speicherschicht: Schalter und Zufall, neue Domänendateien (#715 PR 2a)“ (lokal `flagsFile`):
  - AC-035: `StorageFlags.enabled` ist `false`; der Code ohne Kommentare enthält `class StorageFlags`,
    `const StorageFlags._();` und `static const bool enabled = false;` (je Regex mit Leerraum); die `///`-Zeilen
    enthalten `S2`, `S5`, `S4`, `Löschmarken`, `-O4`, `Firefox`, `Safari`, `Geräte`.
  - AC-036: kein Treffer von `passesRandomArgument` unter `lib/`; Treffer von `implementsStorageRandom` genau
    `[lib/data/storage/storage_crypto.dart]`. Selbsttest positiv: `StorageCrypto(random: r)`, `BlobUploader(remote:
    x, random: r)`, `f(random:r)`, `const s = 'random: ';`; `class W implements StorageRandom {}`, `class W extends
    StorageRandom {}`, `class W implements Comparable<W>, StorageRandom {}` und sechs Fälle mit Präfix, Record-Typ und
    Zeilenumbruch (z. B. `class W implements sc.StorageRandom {}`, `class W implements Comparable<(int, int)>,
    StorageRandom {}`). Selbsttest negativ für beide Hilfen: `StorageCrypto()`, `{StorageRandom? random}`, `final
    StorageRandom random;`, `// StorageCrypto(random: r)`, `/// Beispiel: 'random: '`; für `implementsStorageRandom`
    zusätzlich Kommentar, Typschranken (`void f<T extends Object>(StorageRandom r) {}` u. a.), `MyStorageRandom`,
    `sc.StorageRandomFactory`, `Base<StorageRandom>`.
  - AC-037: die geprüften Dateien (`_dartFiles` von `lib/domain/storage` und `lib/data/storage`) enthalten
    `manifest_codec.dart`, `manifest_ops.dart`, `storage_quota.dart` und alle Dateien aus `_domainFiles2a`;
    `lib/domain/permissions.dart` hat Direktiven, keine mit `data/storage` oder `package:webcrypto`,
    `mentionsWebcrypto` ist `false`, und eine Direktive importiert `storage/storage_area.dart` (A-02).
- Gruppe „Speicherschicht: Bestand und Wächter #709 (#715 PR 2a, Teil von AC-085)“ – nur Teile, die auch nach 2a
  gelten und keine zulässige spätere Änderung sperren:
  - Die zwölf Testdateien von 2a (`_ac085TestFiles2a`) und alle Dateien unter `test/domain/storage`,
    `test/data/storage`, `test/fixtures/storage` enthalten keinen der fünf entfernten Ordnerpfade aus #709
    (`_ac085Removed`, je aus zwei Literalen; Hilfen `ac085PatternsIn`, `ac085Findings`).
  - Selbsttests: jedes Muster wird gemeldet (auch direkt hinter `test/`), ähnliche Pfade nicht; Kontrolldatei im
    temporären Ordner; diese Datei enthält kein Muster als ein Literal.
  - `storage_area.dart` behält jede öffentliche Signatur aus PR 1 (`ac085MissingAreaSignatures` gegen
    `_ac085AreaSignatures`, Code ohne Kommentare, Leerraum zusammengefasst). Selbsttest: geänderte Signaturen werden
    gemeldet, auskommentierte zählen nicht; zulässige Ergänzungen (`==` mit `hashCode`, geänderter Kommentar, neues
    Mitglied) melden nichts.
  - Die Diff-Teile von AC-085 (Namensliste, unveränderte Dateien, nur Zeile 4 in `storage_area.dart`, nur
    Kommentarzeilen in dieser Datei, `docs/ENTSCHEIDUNGEN.md` nur hinzugefügt, FS-Statuszeile) belegen die vier
    Befehle aus Pflicht-Nachweis 6 (Q-04).
- Ausgenommen von den Chrome-Läufen (D-5, `dart:io`).

### Laufzeitmessung `test/data/storage/manifest_benchmark_test.dart` (D-4, D-5)

- `@TestOn('vm')`, `dart:io` nur für `Platform.version`, `Platform.operatingSystem` und `stdout.writeln` (Muster
  `storage_crypto_benchmark_test.dart`); `setUpAll` gibt Dart-Version und Plattform aus.
- Typischer Eintrag nach AC-086 (`_typical(i)`): `fileItem(id: hexId(0x50000000 + i), name:
  'Dokument-${i.toString().padLeft(5, '0')}.pdf', size: 1048576, enc: 1048860, blob: hexId(0x51000000 + i), key:
  keyB64(i + 1), sha256: shaHex(i + 1), owner/by: '@mitglied1:example.org', created/ts: tNow)`, `parent ''`.
- Kontext `writeCtx(actor: '@mitglied1:example.org')` (gemeinsam, beigetreten, `now` = 1 765 000 000 000). Vier
  Operationen auf verschiedene Einträge (`_fourOps`): `CreateFile` (neue `id` `hexId(0x5fffffff)`, `Neu.pdf`),
  `Rename` (Eintrag 0), `Replace` (Eintrag 1, `expectedBlob` = aktuelles `blob`, `size` 2048), `Delete` (Eintrag 2).
- Gemessene Arbeit der Anzeige (`_viewAndEvaluate`): Aufbau von `ManifestView(base)` **plus** `isUsable` für jeden
  Eintrag (AC-086 „alle Einträge ausgewertet“); geprüft wird außerhalb der Stoppuhr.
- Fünf Tests in fester Reihenfolge: `apply` 1 000 (Budget 100 ms) → `apply` 9 999 (1 000 ms) → `apply` `CreateFolder`
  unter D10 000 (100 ms) → `ManifestView` 10 000 typische (100 ms) → `ManifestView` Kette 10 000 (100 ms). Je
  Messgröße 1 Aufwärmlauf (geprüft, nicht gemessen), 5 Läufe mit `Stopwatch` (`elapsedMicroseconds / 1000`). Basen
  werden außerhalb der Messung gebaut.
- Ausgabe je Messgröße eine Zeile `AC-086 #715 <Messgröße>: [w1, …, w5] ms (Median m, Maximum x, Budget b)`; alle
  Werte, Median und Maximum mit einer Nachkommastelle (`toStringAsFixed(1)`).
- Erwartungen je Lauf (Korrektheit, ohne Zeitschranke, STD-TEST-04): `apply` → `[ok, ok, ok, ok]` und `n + 1`
  Einträge; `create` unter D10 000 → `[invalidDepth]`, `hasChanges` = `false`; `ManifestView` 10 000 typische →
  10 000 nutzbar und 10 000 `rootItems`; `ManifestView` Kette → 10 000 nutzbar, `rootItems` genau D1 und D17 bis
  D10 000, D2 bis D16 je einziges Kind ihres Vorgängers, D16 ohne Kinder.
- Alle fünf Tests mit `timeout: _long` (5 min, EN-5). 2b ergänzt dieselbe Datei um die Writer-Runden davor.

### Doku-Test `test/docs/storage_domain_docs_test.dart` (D-4, D-5)

- Kopf: Zweck, `readNormalized` (#325), Ausnahme von den Chrome-Läufen (D-5), PR-1-Doku-Test bleibt unverändert; dazu
  der Vermerk „AC-093 (PR-Text) hat keinen Test; Nachweis per Durchsicht des PR-Texts nach Q-04 (Ausnahme bestätigt
  vom Herausgeber, 15.12.2026)“.
- Konstanten `_docDate = '2026-12-15'`, `_d1Sentence` (D-1-Satz zeichengleich), `_nachtrag2a = '- **Nachtrag
  15.12.2026 (#715, S1 PR 2a):**'`, `_nachtrag1 = '- **Nachtrag 13.12.2026 (#715, S1 PR 1):**'`. Lokale Hilfen
  `_flat` (Leerraum zu einem Leerzeichen; nur für FS-Abschnitte), `_section(text, start, end)` (Muster aus PR 1; die
  PR-1-Datei bleibt unverändert, D-1), `_topLevelPoint(text, start)` (genau ein Punkt, der mit `start` beginnt, samt
  Folgezeilen mit führendem Leerzeichen, diese getrimmt, mit einem Leerzeichen verbunden), `_expectTerms`,
  `_expectNoTerms`. FS-Abschnitte: §5.1 `### 5.1 `, §5.2 `### 5.2 `, §5.5 `### 5.5 ` (Ende `^#{2,3} `); §6 `## 6. `, §7
  `## 7. `, §9 `## 9. `, §10 `## 10. `, §11 `## 11. ` (Ende `^## `).
- AC-088: `_flat(§5.1)` enthält `blobId`, `5.6.3`, `5.6.7`, `MDEK`, nicht `Datei-ID`; `_flat(§5.2)` enthält `5.6.2`,
  nicht `Schlüssel-ID`.
- AC-089 (je Abschnitt ein Test): §5.5 enthält `SharedArea`, `PrivateArea`, `ManifestArea` und `StorageItem` als eigenes
  Wort (`(?<![A-Za-z])StorageItem\b`), nicht `SharedStorageItem`/`PrivateStorageItem`; §6 `Stichtag gesetzt und
  erreicht`, `nie benutzt`, `ab sofort privat`, nicht `Ist ein Mitglied einmal privat`; §7 die sechs Namen und
  `actor == areaOwner`, nicht `canDeleteStorageItem(owner, me, isModerator)` und `canReadPrivateArea(target, me,
  today)`; §9 `507`, `S5` und eines von `2^30`, `1 073 741 824`, `1073741824`; §10 `expectedBlob`, `conflict`,
  `lastSeen`, `S4`, `5.6.6`, nicht `älter als 24 h` und `räumt ein Moderator-Gerät auf`; §11 `StorageTypesV1`,
  `StorageNames`, nicht ``Namensbereinigung aus `AttachmentPolicy` ``.
- AC-096: genau eine Zeile beginnt mit `` | `create( ``; sie enthält `invalid:enc` und (`1 099 511 627 776` oder
  `2^40`); genau eine Zeile beginnt mit `` | `replace( ``; sie enthält `Ordner` und `notFound`.
- AC-097 (T-097a): genau eine Zeile beginnt mit `## E-74 `; Abschnitt E-74 (bis `^## E-75 `) enthält
  `**Nachtrag 13.12.2026 (#715, S1 PR 1):**` und `(Bestätigung durch den Herausgeber erbeten)`, nicht `Bestätigung
  durch den Herausgeber bei der Freigabe offen`; die Zeile mit `_nachtrag2a` steht nach der Zeile mit `_nachtrag1`.
  Der Punkt `_topLevelPoint(E-74, _nachtrag2a)` enthält 30 Begriffe: die 20 aus dem Nachweis von AC-097 (`15.12.2026`,
  `#715`, `PR 2a`, `PR 2b`, `StorageFlags.enabled = false`, `ManifestGuard`, `lastSeen`, `permissions.dart`, `D-1`,
  `D-2`, `D-4`, `D-5`, `K-2`, `K-3`, `K-4`, `K-7`, `K-8`, `STD-CODE-04`, `STD-CODE-06`, `bestätigt (Herausgeber,
  14.12.2026)`) und zusätzlich `lib/domain/storage/`, `StorageRemote`, `ManifestWriter`, `BlobUploader`,
  `FakeNextcloud`, `D-3`, `K-1`, `K-5`, `K-6` und `folgen mit PR 2b` (case-sensitiv).
- AC-097 (T-097b, F-1): `_topLevelPoint(E-74, _nachtrag2a)` enthält `_d1Sentence` zeichengleich, ohne `_flat`:
  ``D-1 bestätigt (Herausgeber, 14.12.2026); in 2a nur der Teil zu `test/architecture_storage_test.dart`, der Teil zu
  `storage_format_docs_test.dart` folgt mit PR 2b``. Der Satz steht darum in einer Zeile des Nachtrags.
- AC-092: genau eine Zeile beginnt mit `| #715`; ihre erste Spalte enthält `2a`; die Zeile enthält die elf Dateinamen
  (die zehn aus AC-092 und `architecture_storage_test.dart`), `--platform chrome`, `--wasm`, `ausgenommen`,
  `flutter analyze`, `check_lib_size`, `PR 2b`, `S2 bis S5`, `ManifestGuard`, `Firefox`, `Safari`, `Release-Build`,
  `Geräte`, nicht `PR 1 von 2` und nicht `Teile von PR 2:`; die erste Zeile mit `Stand:` beginnt mit `Stand:
  2026-12-15 (Eintrag #715, PR 2a)` und enthält `2026-12-13`.
- AC-095: `docs/ARCHITEKTUR.md` enthält `StorageFlags`, `StorageItem`, `ManifestGuard`, `ManifestView`,
  `StorageTree`, `ManifestOps`, `StorageKeyRing`, `StoragePaths`.

### Timeouts (D-5)

`const Timeout _long = Timeout(Duration(minutes: 5));` je Datei, gleiche Erwartungen wie ohne Timeout, genau für diese
Tests (alle übrigen mit dem Standard-Timeout):
- `manifest_codec_test.dart` (2): „AC-039 S1-AC8: 10 000 Einträge bestehen, 10 001 → tooLarge“; „AC-042 S1-AC8:
  10 000 größte ehrliche Einträge ≤ 16 777 216 Byte und dekodieren fehlerfrei“.
- `manifest_view_test.dart` (6): AC-044 „Kette aus 10 000 Ordnern: D1 bis D16 verschachtelt, D17 bis D10 000 an der
  Wurzel“; AC-045 „Kette aus 10 000 Ordnern: unterster Ordner hat Tiefe 10 000, ohne Stapelüberlauf“; AC-045 „Kette
  aus 10 000 Ordnern: Einzel- und Gesamtberechnung gleich für jeden Eintrag“ (Σ Tiefe ≈ 5 · 10^7 Nachschläge, R5);
  AC-045 „Kette aus 10 000 Ordnern und Zyklus aus 2 Ordnern im selben Manifest: beide Berechnungen enden“; AC-045
  (K-8) „Zyklus aus 10 000 Ordnern → keine Tiefe für jeden Ordner, beide Berechnungen gleich, alle an der Wurzel“
  (Einzelberechnung als Stichprobe von mindestens 12 Ordnern, weil sie für alle 10^8 Nachschläge kostete); AC-045
  (K-8) „Kette aus 9 999 Ordnern unter gelöschtem Elternteil (10 000 Einträge) → keine Tiefe für jeden Ordner, beide
  Berechnungen gleich, alle an der Wurzel“ (Stichprobe wie oben; 9 999 Ordner plus Löschmarke = `maxEntries`, damit
  der Codec-Rundlauf besteht).
- `manifest_ops_test.dart` (3): AC-047 (4) „Elternteil D10 000 einer Kette aus 10 000 Ordnern → invalid:depth (ohne
  Obergrenze)“; AC-047 (8) „10 000 Einträge, Löschmarken mitgezählt → limit:entries; 9 999 → ok“; AC-047 „invalid:enc
  vor limit:entries“.
- `manifest_benchmark_test.dart` (alle 5, einheitlich 5 min): `apply` auf 1 000 bzw. 9 999 typische Einträge,
  `apply` mit `create` unter D10 000, `ManifestView` über 10 000 typische Einträge, `ManifestView` über die Kette.

### Pflicht-Nachweise und Abdeckung

- Pflicht-Nachweise 1 bis 7 der Anforderung. Chrome-Liste genau die 11 Dateien aus Pflicht-Nachweis 4 (8 neue, 3 aus
  PR 1); keine weitere browserfähige Testdatei. Ausnahmen nur nach D-5: `architecture_storage_test.dart`,
  `storage_domain_docs_test.dart`, `storage_format_docs_test.dart` (`dart:io`), `manifest_benchmark_test.dart`
  (`@TestOn('vm')`). Kein `skip`, kein `onPlatform`.
- Abdeckung (STD-TEST-05): `flutter test --coverage --branch-coverage` über die neuen Testdateien; Ziel je neuer
  `lib/`-Datei und für die geänderten Zeilen von `permissions.dart` 90 % Zeilen, 80 % Zweige; Unterschreitung ist ein
  Befund im Testbericht mit Begründung.
- Rot-Gegenprobe (STD-TEST-02): alle neuen Tests gegen fehlende Dateien bzw. leere Stubs; Doku-Test gegen die
  unveränderten Dokumente.

## Dokumentationsplan

Datum der Doku: 2026-12-15 bzw. 15.12.2026 (bestätigt). Doku-Wortlaute enthalten keine run-internen Kennungen (keine
L-, R-, EN-, TB-, A-Nummern, keine „Pflicht-Nachweis n“); D-x und K-x nur mit Kurzbeschreibung (E-74, PR-Text).
Kein CHANGELOG (Release Notes nur lokal, E-116/E-117), kein ADR (Entscheidung im E-74-Nachtrag), README unverändert
(keine Verhaltensänderung, keine Abhängigkeit). Commit `feat(storage): Domäne des Familienspeichers (#715 PR 2a)`.
Zeilen in `docs/ENTSCHEIDUNGEN.md` werden nicht hart umbrochen (Stil der Datei); FS-Texte im Stil der FS (Umbruch
bei 120 Zeichen, Folgezeilen mit zwei Leerzeichen eingerückt). Jeder Wortlaut unten ist gegen den Doku-Test (Abschnitt
„Doku-Test“) und die weiterhin grünen Tests von PR 1 (AC 025 bis AC 029 (PR 1)) geprüft.

### Dart-Doc (STD-DOC-01)

Nach „Dart-Doc-Vorgaben“; `storage_area.dart` Zeile 4 nach „Breaking Changes“.

### FS `docs/NEXTCLOUD_FAMILIENSPEICHER.md` (AC-088, AC-089, AC-096)

Unverändert bleiben in 2a: Zeile 3 (Statuszeile), 5.6-Intro, letzter Punkt von 5.6.6, 5.6.8 „Grenze“, 5.6.5, §8, §12
(alle 2b) und der Punkt „Algorithmen“ (AC 025 (PR 1); der neue Punkt „Zusatzdaten“ beginnt mit `- **`, damit der
Punkt „Algorithmen“ davor endet).
- §5.1 Schaubild, Zeile 103: `   Manifest des Bereichs, verschlüsselt mit einem MDEK, den FSK_e bzw. PSK_e umhüllt
  (5.6.7 Punkt 3)`.
- §5.1 „Zusatzdaten (AAD)“ (ersetzt FS:115–116): „- **Zusatzdaten (AAD):** Kontext C aus Kennung, Familien-ID,
  Bereichskennung (`shared`/`private:<person>`/`attachments:<person>`) und `blobId` bzw. `"manifest"`, dazu der Kopf
  mit Formatversion und Epoche; die Epoche steht im Kopf und ist bei Inhalten 0 (5.6.3; Abweichungen 5.6.7 Punkte 1
  und 2). Eine Datei kann so nicht unbemerkt in einen anderen Bereich verschoben werden.“ (enthält `blobId`, `5.6.3`,
  `5.6.7`; „Datei-ID“ entfällt)
- §5.2 Kopf (ersetzt FS:129): „- Kopf jeder `.fnx`-Datei (5.6.2): Magic `FNX1`, Formatversion, Art, Bereichsart,
  reserviertes Byte, Epoche (bei Inhalten 0), Nonce-Präfix, Klartextlänge und beim Manifest die Umhüllung (Nonce und
  umhüllter MDEK).“
- §5.5 (ersetzt FS:158–159): „- Durchsetzung wie bei privaten Terminen: getrennte Bereichstypen (`SharedArea` /
  `PrivateArea`, beide `ManifestArea`) für denselben Eintragstyp `StorageItem`, getrennte Sendewege; dass PSK und
  private Manifeste den Familienraum nie erreichen, belegt ein Test mit S3.“
- 5.6.6 Tabelle, Zeile `create` (FS:366): Erste Spalte unverändert (beginnt mit `` `create( ``); in der Prüfspalte
  wird „`enc ≠ sealedLength(size)` → `invalid:enc`“ zu „`size` < 0 oder > 1 099 511 627 776 (2^40) oder `enc ≠
  sealedLength(size)` → `invalid:enc`“.
- 5.6.6 Tabelle, Zeile `replace` (FS:368): „fehlt oder gelöscht → `notFound`“ wird zu „fehlt, gelöscht oder ein Ordner
  (keine Datei mit dieser `id`) → `notFound`“; „Typ, `enc` → `invalid:*`“ wird zu „Typ → `invalid:type`; `size` < 0
  oder > 1 099 511 627 776 (2^40) oder `enc ≠ sealedLength(size)` → `invalid:enc`“. Übrige Zeilen und Reihenfolge
  bleiben.
- §6 „Nicht umkehrbar“ (ersetzt FS:513–515): „- **Nicht umkehrbar** (5.6.7 Punkt 7, `PrivacyRule`): Einmal privat ist
  ein Mitglied, wenn der Stichtag gesetzt und erreicht ist; danach ignoriert seine App Angaben, die `privateFrom` in
  die Zukunft verlegen. Eine Erstangabe gilt nur, solange der private Bereich nie benutzt wurde (kein privates
  Manifest, keine PSK-Epoche). Zurücknehmen (`privateFrom` fehlt) heißt ab sofort privat; eine spätere neue Angabe gilt
  wieder nur bei nie benutztem Bereich.“ FS:505 („Ohne Angabe gilt das Mitglied als 14 oder älter (privat).“) bleibt
  und widerspricht nicht mehr.
- §7 (ersetzt FS:533–534): „- Regeln in `domain/permissions.dart` (deny by default): `canConfigureStorage(f)`,
  `canWriteArea({area, actor, actorIsJoined, areaOwner})`, `canDeleteStorageItem` und
  `canRenameStorageItem({area, ownerId, actor, actorIsModerator, areaOwner})`,
  `canReplaceStorageItem({area, ownerId, actor, areaOwner})` und
  `canReadPrivateArea({targetUserId, me, family, privateFrom, today})`. Moderatoren schreiben fremde private Bereiche
  nie, auch unter 14 nicht; im privaten Bereich zählt `actor == areaOwner`, nicht `owner`. Voraussetzung: `areaOwner`
  ist die Matrix-ID der Person des Bereichs aus dem bestätigten Mitgliedszustand.“
- §9, neuer Punkt nach FS:571: „- Das App-Kontingent prüft nur neue Inhalte (Blob-Uploads, `StorageQuota.checkUpload`);
  Löschen und Umbenennen sperrt die App nie (Nextcloud kann einen Manifest-PUT bei vollem Server mit 507 ablehnen).
  1 GB = 2^30 Byte (1 073 741 824 Byte). Anhänge zählen erst mit S5 ins Kontingent.“
- §10 (ersetzt FS:579–583): „- Manifest-Änderungen als Operationen statt ganzer Fassungen (5.6.6): `PUT` mit
  `If-Match: <ETag>`; bei `412` lädt der Writer das Manifest neu und wendet dieselben Operationen erneut an, höchstens
  8 Versuche mit Pausen bis 7,8 s. `replace` trägt `expectedBlob`; weicht das aktuelle Blob ab, endet es mit `conflict`
  statt „letzter gewinnt“.“ und „- Blobs werden **vor** dem Manifest-Eintrag hochgeladen. Verwaiste Blobs räumt erst
  S4 auf, nur über die `lastSeen`-Kette (nur Blobs, die in keiner bekannten Fassung des Manifests referenziert sind;
  Vormerkung S4).“
- §11 (ersetzt FS:592–593): „- Dateien im Familienspeicher: eingefrorene Regeln v1 (`StorageNames.normalizeV1`,
  `StorageTypesV1`; Stand von `AttachmentPolicy` am 11.12.2026, 5.6.7 Punkt 9), Größe nur durch das Kontingent
  begrenzt, keine automatische Ausführung.“

### E-74 in `docs/ENTSCHEIDUNGEN.md` (AC-097)

Überschrift (:472) und Nachtrag PR 1 (:484–496) bleiben zeichengleich. Neue Zeilen direkt nach :496 (vor der Leerzeile
vor E-75), nur hinzugefügt; jeder Unterpunkt ist eine Zeile mit zwei Leerzeichen Einrückung:
```
- **Nachtrag 15.12.2026 (#715, S1 PR 2a):** PR 2 ist nach Entscheidung des Herausgebers vom 15.12.2026 in PR 2a und PR 2b geteilt. Mit PR 2a liegt die Domäne von S1 als reines Dart im Code; nichts ist verdrahtet, nichts sichtbar.
  1. **Dateien:** `lib/domain/storage/` mit `storage_flags.dart` (`StorageFlags`), `storage_item.dart` (`StorageItem`, `StorageManifest`), `manifest_codec.dart` (`ManifestCodec`, `ManifestGuard`, `ManifestSeen`), `manifest_view.dart` (`ManifestView`, `StorageTree`), `manifest_ops.dart` (`ManifestOps`, `WriteContext`), `storage_key_ring.dart` (`StorageKeyRing`), `storage_quota.dart` (`StorageQuota`), `privacy_rule.dart` (`PrivacyRule`, `PrivateFrom`) und `storage_paths.dart` (`StoragePaths`); die Speicherrechte in `lib/domain/permissions.dart`.
  2. **Schalter:** `StorageFlags.enabled = false`. Freigabe-Bedingung (5.7 in der Fassung der Ersetzungstabelle): S2 bis S5 erledigt, Löschmarken aufgeräumt (S4), Vektoren in Chrome mit Release-Build (dart2js `-O4`), in Firefox, in Safari und auf Geräten.
  3. **Replay und Gabelung:** `ManifestGuard` lehnt ältere und gegabelte Fassungen ab (`rollback`), sobald das Gerät `lastSeen` hat. Rest-Risiko: Ohne `lastSeen` (neues Gerät; dauerhaftes `lastSeen` ab S2) wird eine zurückgespielte Fassung angenommen. Den Einbau in den Writer bringt PR 2b.
  4. **Teilung:** PR 2b (gestapelt auf PR 2a) bringt `StorageRemote`, `ManifestWriter`, `BlobUploader` und `FakeNextcloud` und schließt #715.
  5. **Benannte Abweichungen und Konkretisierungen, bestätigt (Herausgeber, 14.12.2026):** D-1 bestätigt (Herausgeber, 14.12.2026); in 2a nur der Teil zu `test/architecture_storage_test.dart`, der Teil zu `storage_format_docs_test.dart` folgt mit PR 2b. In PR 2a ist von den Testdateien aus PR 1 nur `test/architecture_storage_test.dart` geändert (Kommentar zu Q-03 nachgezogen, neue Tests); keine Zeile mit `test(` oder `expect(` entfällt oder ändert sich; `test/docs/storage_format_docs_test.dart` bleibt unverändert. D-2 keine Änderung der Checkliste der Gerätenachtests (reines Dart, kein Native Asset). D-4 zusätzliche Testdateien für die Doku (`test/docs/storage_domain_docs_test.dart`) und die Laufzeitmessung (`test/data/storage/manifest_benchmark_test.dart`). D-5 jede neue browserfähige Testdatei läuft auch in Chrome (DDC und Wasm); ausgenommen sind nur Tests, die Dateien über `dart:io` lesen, und die Laufzeitmessung (nur VM). K-2 Regel gegen `random:` und eigene `StorageRandom` im Produktivcode. K-3 Zahlregel für `ts` mit den Gleitkommaformen `946684800000.0` und `9.466848e11`. K-4 „benutzter Bereich“ der Regel unter 14 als Eingabewert. K-7 Formverstöße in den Eingaben der Operationen ohne Ausnahme, `size` außerhalb 0 bis 2^40 als `invalid:enc`; die übrigen fängt die Selbstprüfung des Writers (PR 2b). K-8 Tiefe ohne Schrittgrenze, mit linearem Aufwand und Zykluserkennung.
  6. **PR 2b:** D-3 (Download-Puffer), K-1 (Löschen nach `conflict`), K-5 (Protokoll nur mit der Fehlerart) und K-6 (Testnaht der Selbstprüfung) folgen mit PR 2b.
  7. **STD-CODE-06 und STD-CODE-04:** Die in PR 1 benannten Abweichungen gelten auch für die neuen Typen von PR 2a, bestätigt (Herausgeber, 14.12.2026): Ausnahmen ohne `cause` (`ManifestException`); benannte Pflichtparameter statt Objektparameter bei mehr als 4 Parametern (z. B. `canReadPrivateArea`, `WriteContext`, `CreateFile`).
```
Abgleich mit dem Doku-Test: Der Punkt (Kopfzeile plus Unterpunkte 1 bis 7) enthält alle 30 geprüften Begriffe –
`15.12.2026`, `#715`, `PR 2a` (Kopf); `PR 2b` (Kopf, 3, 4, 5, 6); `lib/domain/storage/`, `permissions.dart` (1);
`StorageFlags.enabled = false` (2); `ManifestGuard`, `lastSeen` (3); `StorageRemote`, `ManifestWriter`,
`BlobUploader`, `FakeNextcloud` (4); `D-1`, `D-2`, `D-4`, `D-5`, `K-2`, `K-3`, `K-4`, `K-7`, `K-8`,
`bestätigt (Herausgeber, 14.12.2026)` (5, auch 7); `D-3`, `K-1`, `K-5`, `K-6`, `folgen mit PR 2b` (6, klein
geschrieben); `STD-CODE-04`, `STD-CODE-06` (7) – und den D-1-Satz wörtlich in Unterpunkt 5 (Wortlaut bestätigt,
Herausgeber, 15.12.2026). „Bestätigung durch den Herausgeber bei der Freigabe offen“ kommt nicht vor; AC 026 (PR 1)
bleibt grün (Überschrift und Begriffe von PR 1 unverändert).

### Codetestplan `User E2E Test/Codetestplan_Offene_Issues.md` (AC-092)

- Stand-Zeile (Z. 3): `Stand: 2026-12-15 (Eintrag #715, PR 2a), 2026-12-13 (Eintrag #715), …` (Rest unverändert;
  AC 029 (PR 1) findet weiter `2026-12-13` und `#715`).
- Zeile #715 (Z. 77), erste Spalte: `#715 Familienspeicher S1, PR 1 und 2a (Format v1, StorageCrypto, Domäne)`.
- Zweite Spalte: Text von PR 1 unverändert (mit den drei browserfähigen Dateien von PR 1, AC 029 (PR 1)), danach:
  „PR 2a: `test/domain/storage/manifest_codec_test.dart` (AC-038 bis AC-043), `manifest_view_test.dart` (AC-044,
  AC-045), `manifest_ops_test.dart` (AC-046 bis AC-051), `storage_permissions_test.dart` (AC-052 bis AC-055),
  `storage_key_ring_test.dart` (AC-056), `storage_quota_test.dart` (AC-057, AC-058), `privacy_rule_test.dart` (AC-059,
  AC-060), `storage_paths_test.dart` (AC-061, AC-062), Fixture `test/fixtures/storage/storage_items.dart`;
  `test/data/storage/manifest_benchmark_test.dart` (AC-086, nur VM); `test/architecture_storage_test.dart` (zusätzlich
  AC-035 bis AC-037 und der Testteil von AC-085); `test/docs/storage_domain_docs_test.dart` (AC-088, AC-089, AC-092,
  AC-095 bis AC-097). Chrome-Läufe für PR 1 und 2a: `flutter test --platform chrome
  test/domain/storage/manifest_codec_test.dart test/domain/storage/manifest_view_test.dart
  test/domain/storage/manifest_ops_test.dart test/domain/storage/storage_permissions_test.dart
  test/domain/storage/storage_key_ring_test.dart test/domain/storage/storage_quota_test.dart
  test/domain/storage/privacy_rule_test.dart test/domain/storage/storage_paths_test.dart
  test/data/storage/storage_crypto_vectors_test.dart test/domain/storage/fnx_format_test.dart
  test/domain/storage/storage_format_v1_test.dart` und derselbe mit `--wasm`; ausgenommen sind
  `architecture_storage_test.dart`, `storage_domain_docs_test.dart` und `storage_format_docs_test.dart` (lesen Dateien
  über `dart:io`) sowie `manifest_benchmark_test.dart` (Messung, nur VM). Pflichtläufe: `flutter analyze`,
  `flutter test`, `dart tool/check_lib_size.dart`, Einzellauf der Messung; AC-085 zusätzlich per `git diff` gegen
  `c02970cd`.“ (in der Zelle eine Zeile)
- Dritte Spalte: „Teile von PR 2: … (R14, Abwehr in PR 2).“ wird zu „PR 2b: Datenteil mit Fake (`StorageRemote`,
  `ManifestWriter`, `BlobUploader`, `FakeNextcloud`) mit dem Writer-Teil von AC-046 und AC-086; danach S2 bis S5.
  Replay derselben Epoche: `ManifestGuard` in PR 2a umgesetzt, der Einbau in den Writer folgt mit PR 2b.“; der Rest
  („Nicht ausführbar: Firefox, Safari, Release-Build im Browser (dart2js `-O4`), Geräte, …“) bleibt. Vierte Spalte
  unverändert. Danach steht in der Zeile weder `PR 1 von 2` noch `Teile von PR 2:` (beide kommen nur einmal in Z. 77
  vor).

### `docs/ARCHITEKTUR.md` (AC-095)

Zeile 13 wird (Umbruch im Stil des Baums, Folgezeilen an Spalte 24):
```
    storage/           Format v1 des Familienspeichers (#715): FnxFormat, StorageFormatV1, StorageNames, StorageArea;
                       Domäne S1 (nicht verdrahtet): StorageFlags, StorageItem, ManifestCodec, ManifestGuard,
                       ManifestView, StorageTree, ManifestOps, StorageKeyRing, StorageQuota, PrivacyRule, StoragePaths
```
Zeile 22 (`data/storage/`) und der Absatz Familienspeicher (Z. 136–139) bleiben (2b; AC 027 (PR 1) bleibt grün).

### PR-Text (AC-093)

Ohne Test (bestätigte Ausnahme nach Q-04, vermerkt im Kopf von `storage_domain_docs_test.dart`); Durchsicht durch den
Orchestrator. Gliederung (ohne run-interne Kennungen):
1. Kopf: `Refs #715`, `Refs #120` (kein `Closes`/`Fixes`/`Resolves`); „gestapelt auf #751 (Basis
   `feat/715-storage-format`)“; PR 2b folgt gestapelt auf 2a und schließt #715; Teilung nach Entscheidung des
   Herausgebers vom 15.12.2026.
2. Umfang: neun Domänendateien, Rechte, Tests, Fixture, Messung, Doku (FS, E-74-Nachtrag, Codetestplan, ARCHITEKTUR).
3. Sicherheit: Rechte deny by default, Prüfreihenfolge, `ManifestGuard` mit Rest-Risiko ohne `lastSeen`, Vorbedingung
   `areaOwner` (nicht prüfbar), „ein Ring je Bereich“ mit der Folge eines falschen Rings, Domäne ohne Protokoll.
4. D-1 (Fassung für 2a, wie im E-74-Nachtrag), D-2, D-4, D-5, K-2, K-3, K-4, K-7, K-8 mit Kurzbeschreibung und
   „bestätigt (Herausgeber, 14.12.2026)“; D-3, K-1, K-5, K-6 „folgen mit PR 2b“.
5. STD-CODE-06 und STD-CODE-04 für die neuen Typen, bestätigt (Herausgeber, 14.12.2026).
6. Vormerkungen mit Domänenbezug (S2: Rechte und Besitz nur aus bestätigten `storage_item`, Kontexte nur aus
   bestätigtem Mitgliedszustand, Annahmeregeln des Rings, Ring an den Bereich binden mit Test; S3: `privateAreaUsed`,
   Zustand der Regel unter 14 speichern, privat nur `owner` = Kind; S4: Löschmarken aufräumen, `rev = 2^52` sperrt,
   Mindestepoche; S5: Anhänge im Kontingent), dazu die Vormerkungen aus diesem Entwurf (Abschnitt „Vormerkungen“).
   Vollständige Liste mit 2b.
7. Grenzen mit Szenario: viele `create` unter einer feindlichen langen Kette (R12), `v` = 2^31 − 1 eines fremden
   Writers (R17).
8. Nicht getestet: Firefox, Safari, Release-Build im Browser (dart2js `-O4`), Geräte.
9. Messwerte AC-086 mit Budget, Dart-Version, Plattform.
10. Zahlen der ganzen Suite vorher (`c02970cd`) und nachher, Chrome-Läufe (Zahl je Lauf, Flutter-, Dart-,
    Chrome-Version), Abdeckung, Ergebnis der vier Befehle aus AC-085.

## Risiken

| R | Risiko | Gegenmaßnahme |
|---|---|---|
| R1 | Gefälschte `owner`/`by` im gemeinsamen Manifest (TB1); `usageByArea` über 2^53 im Web ungenau bei feindlichen Manifesten | Rechte wirken nur in der eigenen App; privat zählt `actor == areaOwner`; S2 stützt Rechte und Besitz auf `storage_item`; Summe nur Anzeige, Prüfung über `quota-used-bytes` |
| R2 | Rollback-Rest ohne `seen` (neues Gerät) | dokumentiert (E-74-Nachtrag, Dart-Doc); S2 dauerhaftes `lastSeen`, S4 Mindestepoche |
| R4 | dart2js-Fallen und Lexergrenze des Architekturtests (`<` vor `>>`) | Literale, `~/`/`%`, `dart format`, DDC-Lauf der Grenzfälle (AC-041, AC-057) |
| R5 | Laufzeit der 10 000er-Fälle im Browser (DDC) über dem Standard-Timeout; Einzelberechnung für jeden Eintrag einer 10 000er-Kette ist Σ Tiefe ≈ 5 · 10^7 Nachschläge, für jeden Ordner eines Zyklus aus 10 000 wären es 10^8 | `_long` = 5 min genau für die benannten Fälle (Abschnitt „Timeouts“); beim Zyklus Stichprobe; gleiche Erwartungen |
| R6 | Löschmarken zählen gegen 10 000 | Freigabe an S4 gebunden (`StorageFlags`) |
| R7 | Breite/Tiefe feindlichen JSONs (TB1): `JsonDecoder` baut den ganzen Baum vor `tooLarge` (z. B. `[{},{},…]` in 16 MiB, Speicherverstärkung um ein Vielfaches der Bytes); DDC/dart2js wandelt rekursiv um, tiefe Verschachtelung ergibt `StackOverflowError` | in 2a nur Tests als Aufrufer; ab 2b Länge ≤ 16 MiB vor dem Entschlüsseln und nur authentisch versiegelte Dateien (AES-GCM, Kontext C), also nur Mitglieder; Fehler gehen fail-closed nach oben; Vormerkung S2: Isolate mit Speichergrenze und zählender Parser (Abbruch nach `maxEntries` Elementen bzw. Tiefe) |
| R8 | Kodierung einzelner Surrogate hängt am JSON-Encoder des SDK | Rundlauf-Testfall AC-038 in VM, DDC, Wasm; bei Abweichung Escape in `_toEncodable` |
| R12 | `apply` mit vielen `create` unter langen Ketten O(k · n). Szenario: Ein Mitglied legt im gemeinsamen Manifest eine Kette aus 9 000 Ordnern an (gültig, die Anzeige stellt sie an die Wurzel); jede Liste mit k `create` unter dem untersten Ordner kostet k · 9 000 Nachschläge (k = 100: 9 · 10^5), je Versuch des Writers (bis 8) erneut | Budget gemessen für ein `create` unter D10 000 (< 100 ms); jedes `create` endet dort mit `invalid:depth`, ohne Schreibwirkung; Szenario im PR-Text; Vormerkung S2: Tiefen-Cache je `apply` oder Obergrenze der Operationen je Liste |
| R13 | Falscher Ring für einen Bereich (vom Ring und später vom Writer nicht prüfbar). Schwerste Folge: Ein Writer für `PrivateArea(p)` mit dem Familienring legt bei der Ersteinrichtung das private Manifest unter dem FSK an; die Selbstprüfung besteht, und alle Mitglieder mit FSK können die Inhaltsschlüssel (`key`) und die privaten Inhalte lesen | Vorbedingung „ein Ring je Bereich“ mit dieser Folge im Dart-Doc (A-06); S1 ohne Produktivaufrufer (`StorageFlags.enabled = false`); Sicherheitsanforderung S2 mit Test: Ring an den Bereich binden (gemeinsam erzeugt, Bereich am Ring geprüft) |
| R14 | Zuordnung `PrivateArea(p)`/`AttachmentArea(p)` → `areaOwner` ungeprüft: `WriteContext(area: PrivateArea(p_kid), actor: '@mod:x', areaOwner: '@mod:x')` ergibt `ok` für alle Operationen | Vorbedingung ausgeschrieben im Dart-Doc von `WriteContext`, `ManifestView`, Rechten, `acceptUpdate`; S1 ohne Produktivaufrufer; S2: Zuordnung `personId` → Matrix-ID an einer Stelle aus State-Events, Kontexte nur daraus |
| R15 | Doku-Zwischenstand bis 2b: FS-Intro von 5.6, letzter Punkt von 5.6.6, 5.6.8 „Grenze“ und Nachtrag PR 1 (Punkte 5 und 9) nennen „den zweiten Teil“ bzw. „kommt mit PR 2“, obwohl die Domäne mit 2a vorliegt | bewusst (Anforderung: 2a lässt diese Stellen unverändert; AC 087 (2b), AC 090 (2b)); der E-74-Nachtrag PR 2a nennt den tatsächlichen Stand |
| R16 | `apply` vertraut darauf, dass `base.area` und `ctx.area` derselbe Bereich sind und die `id` der Basis eindeutig sind; ein Fehlaufruf (z. B. private Basis mit gemeinsamem Kontext) prüfte Rechte im falschen Bereich | Vorbedingungen im Dart-Doc von `apply`; in 2a kein Aufrufer außer Tests (die Tests bauen die Basis mit `area: ctx.area`); der Writer bindet den Bereich in 2b als ersten Schritt (Wertvergleich, `ArgumentError`); Vormerkung S2: Prüfung in `apply` selbst erwägen |
| R17 | Eintrag mit `v` = 2 147 483 647 (fremder Writer): `rename`/`replace`/`delete` ergeben `v + 1` außerhalb der Strukturregel; `apply` meldet `ok`, die Selbstprüfung des Writers lehnt ab, der Eintrag ist dann nicht mehr änderbar | kein Wurf in `apply` (K-7); Begrenzung durch die Strukturregel; Vormerkung S4 (Aufräumen/Wiederherstellung); als Grenze im PR-Text |
| R18 | `canConfigureStorage` = `isModerator(f)` prüft nur `f.myRole`, nicht den Beitritt | Wortlaut AC-052; in S1 ohne Aufrufer; Vormerkung S2: nur beigetretene Moderatoren (Aufrufer aus bestätigtem Zustand oder Regel ergänzen) |

### Vormerkungen aus diesem Entwurf (PR-Text, Punkt 6; nicht umsetzen)

- **S2:** Bereichsgleichheit `base.area` = `ctx.area` in `apply` prüfen (R16); `canConfigureStorage` nur für
  beigetretene Moderatoren (R18); `JsonDecoder` mit Zählern gegen Speicherverstärkung und tiefe Verschachtelung bzw.
  Isolate mit Speichergrenze (R7); optionale Bytegrenze `bytes.length > StorageFormatV1.maxManifestLength` →
  `tooLarge` im Codec; Verhalten bei führendem UTF-8-BOM festlegen und testen; Prüfung doppelter JSON-Schlüssel;
  Tiefen-Cache je `apply` oder Obergrenze der Operationen (R12); `Isolate.run`/`compute` für Manifeste.
- **S4:** Einträge mit `v` an der Obergrenze (R17).

## Entscheidungen dieses Entwurfs

- **EN-1** `ManifestGuard.accept` liefert `bool` (`false` = „rollback“); der Writer bildet es in 2b ab.
- **EN-2** Art der Ablehnungen: `StorageQuota.appBytes` und Kontingentwerte → `ArgumentError`; `isValidRoot` →
  `false`, `StoragePaths(...)` → `ArgumentError` (AC-057, AC-061, AC-062).
- **EN-3** Prüfreihenfolge des Codecs bei mehreren Verstößen: UTF-8/JSON → oberste Ebene → `v` → Schlüsselmenge →
  Typen/Bereiche → Kontext → Zahl der Einträge → Einträge (Form, Struktur, Eindeutigkeit). `v` als Ganzzahl außerhalb
  ±`storageMaxExactInt` → `invalid`.
- **EN-4** `canWriteArea` wird je `apply` einmal berechnet (gleiches Ergebnis je Operation, `ctx` unveränderlich).
- **EN-5** Messung in `test/data/storage/manifest_benchmark_test.dart` mit `timeout` 5 min für alle fünf Tests (2a
  misst nur Domäne).
- **EN-6** 2^53 − 1 als `storageMaxExactInt` in `storage_item.dart` (einzige Definition, von Codec und Kontingent
  importiert); alle übrigen Formatgrenzen aus `StorageFormatV1`/`FnxFormat` (L-3).
- **EN-7** `create` berechnet `depthOf(parent)` genau einmal (`_checkParent`) und nutzt den Wert für `notFound` und
  `invalidDepth`.
- **EN-8** `PrivateFrom` vergleicht nur über `compareTo` (und `==`); keine Vergleichsoperatoren (Tests nutzen
  `compareTo`, STD-CODE-10).
- Keine offene Frage an den Herausgeber; keine Änderung an `pubspec.*`.

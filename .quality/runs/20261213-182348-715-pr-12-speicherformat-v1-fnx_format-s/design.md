# Lösungsentwurf: #715 PR 1 von 2 – Speicherformat v1 (FNX1), StorageCrypto mit webcrypto 0.6.4, Tests, Doku

## Bezug

- Anforderungen v1 (gesperrt, Hash `77201c8c…01d2`), AC-001 … AC-034 (34 AC).
- Lösung `build/qg-input/issue715_loesung.md`: Fassung 4 (4.1 bis 4.7, Abschnitte 5.6, 7, 8, Hinweise der Prüfer Iteration 4), Fassung 5 (F5-1 bis F5-10, Ersetzungstabelle), Festlegungen 1 bis 7 der Iteration 5.
- Entscheidungen des Herausgebers vom 13.12.2026: Q-01 bis Q-07, F13 bis F17, D-1 bis D-4, K-1, K-2.
- Prototyp `build/qg-input/prototyp/` (nur Vorlage; Abweichungen unten benannt).
- Standards `.quality/standards/STANDARDS.md`. Projektregeln `CLAUDE.md`, `docs/ARCHITEKTUR.md`, `analysis_options.yaml`.
- INFO-Hinweise der letzten Anforderungsprüfung (Iteration 6, PASS): gefunden in `.quality/state/20261213-182348-715-pr-12-speicherformat-v1-fnx_format-s/verdicts/req-req-a-77201c8c9ac6-a5bce62ec964bd19d.json`, Befunde F-1 bis F-6. Behandlung siehe Abschnitt „Behandlung der INFO-Hinweise F-1 bis F-6“ am Ende.
- Fix-Liste des Design-Gates, Iteration 1 (FAIL), Punkte 1 bis 10. Behandlung siehe Abschnitt „Behandlung der Fix-Liste Design-Gate Iteration 1“ am Ende.
- Fix-Liste des Design-Gates, Iteration 2 (FAIL in standards und docs; security und performance grün), Punkte 1 bis 9. Behandlung siehe Abschnitt „Behandlung der Fix-Liste Design-Gate Iteration 2“ am Ende. Maßgeblich für die Testdetails ist der gestagte Teststand (`git diff --cached`) nach der Anpassung durch den Test-Autor.
- Fix-Liste des Design-Gates, Iteration 3, Punkte 1 bis 6. Behandlung siehe Abschnitt „Behandlung der Fix-Liste Design-Gate Iteration 3“ am Ende.
- Fix-Liste des Design-Gates, Iteration 4 (nur INFO, keine Änderung an API oder Verhalten), Punkte 1 bis 7. Behandlung siehe Abschnitt „Behandlung der Fix-Liste Design-Gate Iteration 4“ am Ende.

## Lösungsansatz

**Kern:** Das Format v1 liegt als reines Dart in `lib/domain/storage/` (Konstanten, Kopf, Längen, Namen, Bereiche). Die einzige Datei mit Kryptografie ist `lib/data/storage/storage_crypto.dart`. Sie baut nur den Rahmen (Kontext C, Nonces, AAD, Blöcke, Umhüllung) und ruft AES-256-GCM über `package:webcrypto` auf. Die Prüfreihenfolge von 4.4 steht für Kopf und Längen an genau einer Stelle (`FnxFormat.checkHeader`), Hash und Entschlüsselung folgen in `StorageCrypto`. Fehler der Datei werden zu genau einer Fehlerart (`FnxException`), Programmier- und Umgebungsfehler gehen unverändert nach oben (Festlegung 2).

**Leitentscheidungen mit Begründung:**

1. **Kopfprüfung in der Domäne, nicht in `StorageCrypto`.** AC-005 verlangt `tooLarge` „bei der Kopfprüfung“ in `fnx_format_test.dart`, browserfähig und ohne Kryptobibliothek. Darum liegen auch die Fehlerarten (`FnxFailure`) und die Ausnahme (`FnxException`) in `fnx_format.dart`. PR 2 (Codec, Writer) nutzt dieselben Typen, ohne `data/` zu importieren (Schichtregel `features → domain ← data`, STD-CODE-09).
2. **`expectedSha256` ist ein `String` aus genau 64 Zeichen `[0-9a-f]`.** Das ist dieselbe Form wie das Manifestfeld `sha256` (4.5). PR 2 reicht den Wert also ohne Umwandlung durch. Die Form prüft `StorageCrypto` vor jedem Hash- oder Kryptoaufruf (`ArgumentError`, A-05). Verglichen wird vollständig über alle 32 Byte, ohne vorzeitigen Abbruch (4.4 Schritt 10, AC-010 letzter Fall).
   - Umsetzung des Vergleichs (verbindlich): eine Schleife mit Akkumulator (`diff |= a ^ b`) über alle 64 Code-Units des erwarteten und des berechneten Hex-Werts (gleichwertig: über alle 32 Byte), ausgewertet erst nach der Schleife (`diff == 0`). Kein String-`==` und kein vorzeitiger Abbruch. Beide Werte haben nach der Formprüfung genau 64 Zeichen; die Bitoperatoren wirken nur auf Werte < 2^16 (dart2js-Regel „Bitoperatoren nur auf Werten < 2^32“).
   - Verworfen: `Uint8List` mit 32 Byte. PR 2 müsste dann an jeder Stelle umwandeln, und es gäbe zwei Formen desselben Werts.
3. **`keyFor` ist eine synchrone Funktion** `Uint8List? Function(int epoch)` (`typedef StorageKeyLookup`). Der Ring in PR 2 liegt im Speicher, `null` bedeutet „Epoche unbekannt“ (Q-01).
   - Verworfen: `FutureOr`/`Future`. Das brächte keinen Nutzen und eine weitere Unterbrechung zwischen Kopf- und Schlüsselprüfung.
4. **`StorageRandom` ist eine Schnittstelle mit `nextBytes(int length)`** und der Fabrik `StorageRandom.secure()` (`Random.secure()`). Sie ist die einzige Testnaht (Fassung 4, Abschnitt 8; STD-TEST-04). Produktivcode übergibt kein `random`, nur Tests tun das.
   - Verworfen: `dart:math` `Random` direkt injizieren (Muster aus `key_store.dart:23`). Ein fester Bytevektor je Ziehung wäre damit nur über ein Byte-für-Byte-`nextInt` zu bauen, und die Reihenfolge der Ziehungen wäre im Test nicht prüfbar.
5. **Testfall 16 (A-07):** Der Vektortest importiert `package:webcrypto` direkt und ruft `AesGcmSecretKey.importRawKey` und `encryptBytes(…, tagLength: 128)` mit genau den Argumenten auf, die `StorageCrypto` verwendet. Die Ortsregel AC-022 gilt nur für `lib/`.
   - Verworfen: eine nur für Tests sichtbare Funktion in `storage_crypto.dart`. Sie vergrößert die öffentliche API (STD-CODE-10) und bräuchte `package:meta` (`@visibleForTesting`) oder eine Namenskonvention ohne Durchsetzung. Der Rahmen von `StorageCrypto` ist durch die vier FNX-Vektoren belegt, Testfall 16 belegt Version und Aufrufweg der Bibliothek.
6. **Blöcke nacheinander, nicht parallel.** Nur so bleibt der Speicher bei „Datei plus Klartext plus ein Block“ (NFR Speicher). Die Reihenfolge ist deterministisch. Im Browser bringt `Future.wait` über SubtleCrypto keinen belegten Vorteil.
7. **Ein Schlüsselimport je Datei.** Inhalt: DEK einmal. Manifest: Bereichsschlüssel einmal, MDEK einmal. Kein Import je Block, anders als im Prototyp (`fnx_webcrypto.dart.txt:52-62`); Hinweis der Prüfer, Iteration 5.
8. **Grenzprüfungen nur in den Kopfbauern der Domäne.** `FnxFormat.contentHeader` und `FnxFormat.manifestHeaderStart` lehnen Werte außerhalb von 4.2 mit `ArgumentError` ab: Epoche 1 bis 2 147 483 647, Manifest höchstens 16 777 216 Byte, Inhalt höchstens 2^40 Byte, Präfix 8 Byte, Umhüllungs-Nonce 12 Byte. So hat jede Grenze genau eine Quelle, und kein Aufrufer kann einen Kopf außerhalb der Wertebereiche erzeugen (A-09, K-1). `StorageCrypto` ruft den Kopfbauer vor jedem Kryptoaufruf auf. Es sind reine Zahlvergleiche (NFR Performance). Weil die Kopfbauer nur die Zahl L brauchen und keinen Klartext, ist auch die Grenze 2^40 in O(1) direkt testbar (`fnx_format_test.dart`).
9. **Architekturtest mit Lexer statt Regex (AC-023).** Ein Zeichen-Scanner entfernt Kommentare und verfolgt Zeichenketten über einen Stack (auch Zeichenketten innerhalb von `${…}`). Ein zweiter Scanner zählt offene Typargumente und meldet `>>`/`>>>` nur, wenn sie nicht offene Typargumente schließen. Erklärende Kommentare („keine Verschiebungsoperatoren“) machen den Test damit nicht rot. Zeichenkettenliterale bleiben erhalten und werden mitgeprüft, das ist konservativ. Beide Scanner sind in kleine Funktionen zerlegt (kognitive Komplexität ≤ 15 je Funktion, STD-CODE-04). Einzelheiten im Abschnitt „Architekturtest (AC-022, AC-023) im Einzelnen“.
10. **Die vier Methoden von `StorageCrypto` sind `async`.** Jede Vorbedingungsverletzung (`ArgumentError`, `StateError` der Testnaht) und jeder Dateifehler (`FnxException`) kommt über das zurückgegebene Future, nie synchron beim Aufruf. Die Testhilfen `expectFailure`/`expectArgumentError` erwarten genau das (sie bekommen das Future als Argument).
11. **`FnxFormat.checkHeader` bleibt ein Einstieg; `kind: FnxKind.manifest` mit einem Bereich, der kein `ManifestArea` ist, ist eine Vorbedingungsverletzung (`ArgumentError`).** Die Prüfung steht als erste Anweisung, vor jedem Lesezugriff auf `file`; sie endet also auch bei einer leeren Datei als `ArgumentError`, nie als Fehlerart der Datei. Begründung:
    - Anhänge haben kein Manifest (4.6). Ohne die Vorbedingung würde Schritt 5 bei einem Manifestkopf mit Bereichsbyte `0x03` bestehen und ein `FnxHeader` für eine Kombination entstehen, die das Format nicht kennt. Die Vorbedingung schließt das fail-closed aus.
    - Es ist ein Fehler des Aufrufers (Programmierfehler), kein Dateischaden. Darum `ArgumentError` und nicht `wrongArea` (Festlegung 2, gleiche Linie wie A1 bis A3 in `StorageCrypto`).
    - `openManifest` erreicht den Fall nie, weil sein Parameter statisch `ManifestArea` ist. Betroffen sind nur direkte Aufrufer der Domäne (ab PR 2 der Codec).
    - Keine Signaturänderung: Die gestagten Tests rufen `checkHeader(file, kind: …, area: …)` bereits auf.
    - Verworfen: zwei Einstiege `checkContentHeader(Uint8List file, StorageArea area)` und `checkManifestHeader(Uint8List file, ManifestArea area)`. Das wäre typsicher, verdoppelt aber die öffentliche API (STD-CODE-10) und verlangt das Nachziehen aller Kopftests, ohne für PR 1 einen Fall abzudecken, den die Vorbedingung nicht schon abdeckt.

**Verworfen (gesamt):**
- Kontext C, Nonce und AAD in der Domäne. Fassung 4, Abschnitt 7, ordnet „Blöcke, Umhüllung“ `storage_crypto.dart` zu, und die Anforderung nennt für `fnx_format.dart` nur Kopf, Längen und Prüfung.
- `ArgumentError.value(...)`/`RangeError.range(...)`. Beide geben den Wert in `toString()` aus, gewählt ist `ArgumentError(<Meldung ohne Wert>)` (AC-014, STD-SEC-10).
- Originalausnahme (`OperationError`) als `cause` in `FnxException` mitführen. Sie trägt keine zusätzliche Information. Wer sie protokolliert, könnte Interna weitergeben (STD-SEC-10). **Benannte Abweichung von STD-CODE-06** („cause“), mit dieser Begründung; sie steht im E-74-Nachtrag und im PR-Text als „Bestätigung durch den Herausgeber erbeten“ (Dokumentationsplan Punkte 5 und 10).
- Ein Objektparameter (eigener Kontexttyp aus Familie, Bereich und Objekt) für Funktionen mit mehr als 4 Parametern. Siehe „Benannte Abweichung von STD-CODE-04“ im Abschnitt „Öffentliche API“.
- Überschreiben von Schlüsseln nach Gebrauch. AC-017 verlangt, dass die Puffer des Aufrufers unverändert bleiben. Für den intern erzeugten MDEK gibt es in Dart keine Garantie (Kopien durch GC, Schlüsselobjekte in BoringSSL/WebCrypto). Es bleibt ohne Wirkung und ist nicht gefordert.
- Regex-Muster für Verschiebungsoperatoren (Iteration 1 des Entwurfs). Sie konnten `x>>(y)` nicht von `Map<String, List<int>>()` unterscheiden und brauchten eine Review-Regel gegen Zeichenkettenliterale in Interpolationen. Der Lexer löst beides.
- Unterdrückungen jeder Art (`// ignore:`, `// ignore_for_file:`, `gitleaks:allow` und Ähnliches) in Code und Tests (STD-CODE-03). Wo ein Werkzeug anschlagen würde, wird der Grund beseitigt, nicht die Meldung (Beispiel: TC16-Schlüssel, Abschnitt „Testdetails“).

## Betroffene Komponenten und Schnittstellen

### Dateizuschnitt (neu)

| Datei | Inhalt | Zeilen ca. | Importe (erlaubt) |
|---|---|---|---|
| `lib/domain/storage/storage_format_v1.dart` | `StorageFormatV1`: eingefrorene Konstanten (Literale), `readInt`, Formen ID / Matrix-ID / MIME / SHA-256-Hex | 110 | keine (nur `dart:core`) |
| `lib/domain/storage/storage_names.dart` | `StorageNames.normalizeV1`, `StorageTypesV1`, `WriteRules` | 120 | keine |
| `lib/domain/storage/storage_area.dart` | sealed `StorageArea`, `ManifestArea`, `SharedArea`, `PrivateArea`, `AttachmentArea` (schlank, D-4) | 70 | `storage_format_v1.dart` |
| `lib/domain/storage/fnx_format.dart` | `FnxKind`, `FnxFailure`, `FnxException`, `FnxHeader`, `FnxFormat` (Kopfkonstanten, Kopfbau, `readPlainLength`, `checkHeader`, `blocksFor`, `sealedLength`) | 170 | `dart:typed_data`, `storage_area.dart`, `storage_format_v1.dart` |
| `lib/data/storage/storage_crypto.dart` | `StorageCrypto`, `StorageRandom`, `StorageKeyLookup`, `OpenedManifest`; privat: Kontext C, Nonce, AAD, Blockschleifen, Hashvergleich | 270 | `dart:convert`, `dart:math`, `dart:typed_data`, `package:crypto/crypto.dart`, `package:webcrypto/webcrypto.dart`, `../../domain/storage/…` |

Summe `lib/` rund 740 Zeilen. Die größte Datei hat rund 270 Zeilen, die Grenze liegt bei 1 000 (`tool/check_lib_size.dart`). Kein `package:flutter/` und kein `dart:io` in beiden Ordnern. Die Domäne importiert nichts aus `data/`.

Nicht in PR 1: `storage_flags.dart` (Q-03) und alle übrigen Dateien aus Fassung 4, Abschnitt 7 (Out of Scope).

### Öffentliche API (verbindliche Signaturen)

```dart
// lib/domain/storage/storage_format_v1.dart
abstract final class StorageFormatV1 {
  static const int blockSize = 65536;
  static const int tagLength = 16;
  static const int contentHeaderLength = 28;
  static const int manifestHeaderLength = 88;
  static const int maxContentLength = 1099511627776;
  static const int maxManifestLength = 16777216;
  static const int maxEntries = 10000;
  static const int minRev = 1;
  static const int maxRev = 4503599627370496;
  static const int minEntryVersion = 1;
  static const int maxEntryVersion = 2147483647;
  static const int minTimestamp = 946684800000;
  static const int maxTimestamp = 4102444800000;
  static const int minNameLength = 1;
  static const int maxNameLength = 100;
  static const int minMimeLength = 1;
  static const int maxMimeLength = 127;
  static const int minMatrixIdLength = 3;
  static const int maxMatrixIdLength = 255;
  static const int maxDepth = 16;
  static const String contextDomain = 'de.inneso.familynexus.storage.v1';

  /// Zahlregel 4.5; `null` = abgelehnt.
  static int? readInt(Object? value, int min, int max);
  static bool isId(String value);         // genau 32 Zeichen [0-9a-f]
  static bool isMatrixId(String value);   // 3..255 UTF-16-Einheiten, beginnt mit '@', enthält ':'
  static bool isMime(String value);       // 1..127 Zeichen aus [a-z0-9.+/-]
  static bool isSha256Hex(String value);  // genau 64 Zeichen [0-9a-f]
}
```
- `isId` und `isSha256Hex` prüfen die Länge und jede Code-Unit einzeln gegen `0x30..0x39` und `0x61..0x66`. Kein `RegExp` mit `\d` (könnte je nach Modus andere Ziffern wie U+0660 annehmen) und keine Abhängigkeit von `$` (Zeilenende vor einem abschließenden `\n`). Die Tests prüfen beides mit Formfällen (`…\n` am Ende, U+0660 an einer Stelle).

```dart
// lib/domain/storage/storage_names.dart
abstract final class StorageNames {
  /// Eingefrorene Namensregel v1 (Fassung 4, 5.6, Schritte 1 bis 5).
  static String normalizeV1(String raw);
}

abstract final class StorageTypesV1 {
  /// Genau 15 Paare, Literale (Stand attachment_policy.dart:26-42 am 11.12.2026).
  static const Map<String, String> byExtension = <String, String>{ /* 15 Paare aus AC-020 */ };
  /// A-04: Endung nach dem letzten Punkt, ohne Groß-/Kleinschreibung; ohne Punkt oder mit Punkt am Ende `null`.
  static String? mimeForName(String fileName);
}

typedef StorageNameRule = String Function(String raw);
typedef StorageTypeRule = String? Function(String fileName);

final class WriteRules {
  const WriteRules({this.name = StorageNames.normalizeV1, this.type = StorageTypesV1.mimeForName});
  final StorageNameRule name;
  final StorageTypeRule type;
}
```

```dart
// lib/domain/storage/storage_area.dart
sealed class StorageArea {
  const StorageArea._();
  int get kindByte;      // 0x01 shared, 0x02 private, 0x03 attachments (Kopf, Byte 6)
  String get areaLabel;  // Bereichskennung im Kontext C: 'shared' | 'private:<p>' | 'attachments:<p>'
}

/// Nur gemeinsam oder privat (Anhänge haben kein Manifest, 4.6).
sealed class ManifestArea implements StorageArea {}

final class SharedArea extends StorageArea implements ManifestArea {
  const SharedArea() : super._();
}
final class PrivateArea extends StorageArea implements ManifestArea {
  /// @throws ArgumentError, wenn `personId` nicht `^[0-9a-f]{32}$` ist.
  PrivateArea(String personId);
  final String personId;
}
final class AttachmentArea extends StorageArea {
  /// @throws ArgumentError wie oben.
  AttachmentArea(String personId);
  final String personId;
}
```
- Ein privater `ManifestArea` entsteht über den Konstruktor `PrivateArea`, einen eigenen Konstruktor gibt es nicht. Der Test für AC-015 (b1) prüft ihn mit dem statischen Typ `ManifestArea`.
- `switch` über `StorageArea` bzw. `ManifestArea` ist erschöpfend.
- Kein `==`/`hashCode` und kein eigenes `toString()` in PR 1. Kein AC verlangt das, und das wäre eine spekulative Erweiterung.

```dart
// lib/domain/storage/fnx_format.dart
enum FnxKind { manifest(0x01), content(0x02); const FnxKind(this.byte); final int byte; }

/// Fehlerarten 4.4.
enum FnxFailure { notFnx, damaged, unsupportedVersion, wrongKind, wrongArea, tooLarge, hashMismatch, authFailed, unknownEpoch }

final class FnxException implements Exception {
  const FnxException(this.failure);
  final FnxFailure failure;
  @override
  String toString() => 'FnxException: ${failure.name}'; // nur die Fehlerart; Test prüft Gleichheit
}

final class FnxHeader {          // Ergebnis von checkHeader; Konstruktor privat
  final FnxKind kind;
  final int epoch;
  final int plainLength;
  int get headerLength;          // 28 bzw. 88
  int get blockCount;            // FnxFormat.blocksFor(plainLength)
}

abstract final class FnxFormat {
  static const List<int> magic = <int>[0x46, 0x4e, 0x58, 0x31]; // "FNX1"
  static const int version = 0x01;
  static const int epochOffset = 8;
  static const int prefixOffset = 12;
  static const int prefixLength = 8;
  static const int lengthOffset = 20;
  static const int wrapNonceOffset = 28;
  static const int wrapNonceLength = 12;
  static const int wrapAadHeaderLength = 40;   // Kopf[0..40) in der AAD der Umhüllung
  static const int wrappedKeyOffset = 40;
  static const int wrappedKeyLength = 48;
  static const int minManifestEpoch = 1;
  static const int maxManifestEpoch = 2147483647;

  static int headerLength(FnxKind kind);
  static int maxPlainLength(FnxKind kind);
  /// n = max(1, ceil(L / 65536)); @throws ArgumentError bei L < 0 oder L > 2^40.
  static int blocksFor(int plainLength);
  /// Kopf + L + 16·n; @throws ArgumentError bei L < 0 oder L > maxPlainLength(kind).
  static int sealedLength(FnxKind kind, int plainLength);
  /// 28 Byte, Epoche 0. @throws ArgumentError (Präfix ≠ 8 Byte, L außerhalb 0..2^40).
  static Uint8List contentHeader({required StorageArea area, required Uint8List prefix, required int plainLength});
  /// Kopf[0..40): Basis mit Epoche + Umhüllungs-Nonce.
  /// @throws ArgumentError (Epoche außerhalb 1..2147483647, L außerhalb 0..16777216, Längen von Präfix/Nonce).
  static Uint8List manifestHeaderStart({required ManifestArea area, required int epoch, required Uint8List prefix,
      required int plainLength, required Uint8List wrapNonce});
  /// Liest Offset 20..27 als zwei uint32; `null`, wenn der hohe Teil > 256 ist (sicher über jeder Grenze).
  /// @throws ArgumentError bei weniger als 28 Byte.
  static int? readPlainLength(Uint8List bytes);
  /// 4.4: openContent Schritte 1 bis 9 bzw. openManifest Schritte 1 bis 7; liest nur Bytes 0..27.
  /// Funktioniert für jede `Uint8List`-Sicht (auch `offsetInBytes ≠ 0`).
  /// @throws ArgumentError, wenn `kind == FnxKind.manifest` und `area` kein `ManifestArea` ist
  ///   (Vorbedingung, geprüft vor jedem Lesezugriff auf `file`).
  /// @throws FnxException mit der ersten verletzten Prüfung.
  static FnxHeader checkHeader(Uint8List file, {required FnxKind kind, required StorageArea area});
}
```

```dart
// lib/data/storage/storage_crypto.dart  (einzige Datei mit package:webcrypto)
typedef StorageKeyLookup = Uint8List? Function(int epoch);

/// Quelle der Zufallsbytes. Produktivcode nutzt nur `StorageRandom.secure()`;
/// eigene Implementierungen übergeben nur Tests (Testnaht, deterministische Vektoren).
abstract interface class StorageRandom {
  /// Standard: Random.secure().
  factory StorageRandom.secure() = _SecureStorageRandom;
  /// Liefert genau `length` frische Zufallsbytes.
  Uint8List nextBytes(int length);
}

final class OpenedManifest {     // Konstruktor privat; kein eigenes toString (kein Klartext in Texten)
  final Uint8List plain;
  final int epoch;               // Kopf-Epoche
}

final class StorageCrypto {
  /// `random` übergeben nur Tests; ohne Angabe gilt `StorageRandom.secure()`.
  StorageCrypto({StorageRandom? random});

  /// DEK je Blob frisch erzeugen, nie für mehrere Inhalte wiederverwenden (Nonce = 8-Byte-Zufallspräfix ‖ Blockzähler).
  Future<Uint8List> sealContent({required Uint8List dek, required String familyId, required StorageArea area,
      required String blobId, required Uint8List plain}) async;

  /// Die Hashbindung (SA-9) gilt nur, solange `file` bis zum Abschluss des Futures unverändert bleibt.
  Future<Uint8List> openContent({required Uint8List dek, required String familyId, required StorageArea area,
      required String blobId, required Uint8List file, required String expectedSha256}) async;

  Future<Uint8List> sealManifest({required Uint8List areaKey, required int epoch, required String familyId,
      required ManifestArea area, required Uint8List plain}) async;

  Future<OpenedManifest> openManifest({required StorageKeyLookup keyFor, required String familyId,
      required ManifestArea area, required Uint8List file}) async;
}
```
- **Alle vier Methoden sind mit `async` deklariert.** Vorbedingungs- und Dateifehler (`ArgumentError`, `StateError`, `FnxException`) kommen ausschließlich über das zurückgegebene Future; kein Aufruf wirft synchron.
- **Benannte Abweichung von STD-CODE-04 („Parameter ≤ 4, sonst Objektparameter“):** `sealContent` (5), `openContent` (6), `sealManifest` (5) und `FnxFormat.manifestHeaderStart` (5) haben mehr als 4 Parameter. Sie sind durchgehend **benannte Pflichtparameter** (`required`), in Dart das Gegenstück zum Objektparameter: Jeder Wert steht am Aufruf mit Namen, Vertauschen gleichartiger Werte (`familyId`/`blobId`, `prefix`/`wrapNonce`) ist ausgeschlossen, und kein Wert ist optional. Ein eigener Kontexttyp (Familie, Bereich, Objekt) wäre eine Erweiterung, die PR 1 nicht braucht und die PR 2 erst mit dem Codec sinnvoll schneiden kann. Die Abweichung steht im E-74-Nachtrag und im PR-Text als „Bestätigung durch den Herausgeber erbeten“ (Dokumentationsplan Punkte 5 und 10). Sie gilt ebenso für Testhilfen mit mehr als 4 Parametern, die **optionale benannte Parameter** haben (z. B. `open(file, sha, {dek, familyId, area, blobId})` im Tamper-Test): Abweichende Werte stehen am Aufruf mit Namen, die Standardwerte sind die Eingaben V, ein Vertauschen gleichartiger Werte ist damit ebenso ausgeschlossen.
- **Breaking Changes:** keine. Alle Module sind neu, und nichts in `app/`, `features/` oder `ui/` importiert sie (AC-022 (f)).
- Die Anhebungen im Lock (u. a. `code_assets` 2.2.0, Hauptversion) betreffen nur Build-Hooks. Sie sind Risiko 19 und durch die ganze Suite und die PR-CI abgedeckt.

### Änderungen an der API gegenüber Iteration 2

- **Keine Signaturänderung.** Alle Namen, Parameter und Rückgabetypen oben sind dieselben wie in Iteration 2; die Tests müssen keine Aufrufe umstellen.
- **Neu ist nur eine Vorbedingung:** `FnxFormat.checkHeader(file, kind: FnxKind.manifest, area: <kein ManifestArea>)` wirft `ArgumentError` (Leitentscheidung 11), vor jedem Lesezugriff. Dazu gehört ein Negativtest in `fnx_format_test.dart` (siehe Zeile AC-005 und „Testdetails“).
- Dart-Doc ergänzt (keine Wirkung auf Signaturen): `StorageRandom`/`StorageCrypto` („`random` übergeben nur Tests“), `openContent` (Hashbindung nur bei unverändertem Puffer).

### Testdateien (neu)

Diese Tabelle ist die Vorlage für die Zeile `| #715 …` im Codetestplan (AC-029, Dokumentationsplan Punkt 8).

| Datei | AC | Plattform |
|---|---|---|
| `test/fixtures/storage/storage_vectors.dart` | gemeinsame Eingaben V (`vFamily`, `vBlob`, `vPerson`, `otherId`, `byteRange`, `mod251` und Fabriken je Wert), Erwartungswerte aus AC-006 (Hex/Länge/SHA-256, Testfall 16, TC16-Schlüssel aus zwei gleichen Hälften zusammengesetzt), `hexOf`, `fromHex`, `sha256Hex`, `offsetView` (Sicht mit `offsetInBytes ≠ 0`), `leaksIn`; zugleich Quelle der Erwartungswerte für den Doku-Test | ohne `dart:io`, ohne Bezug auf `data/`, browserfähig |
| `test/fixtures/storage/storage_randoms.dart` | `QueueStorageRandom` (mit `.content()`/`.manifest()`, `requests`, `remaining`), `CountingStorageRandom`; getrennt, damit Domänentests nicht von `data/` abhängen | ohne `dart:io`, browserfähig |
| `test/fixtures/storage/storage_test_helpers.dart` | `throwsFailure`, `expectFailure`, `expectArgumentError`, Byte-Hilfen (`asciiBytes`, `flipBit`, `withByte`, `withPlainLength`, `swapRanges`, `pngBytes`, `shaLastByteOff`), `sameBytes(a, b)` für große Puffer | ohne `dart:io`, browserfähig |
| `test/fixtures/storage/gen_vectors.mjs` | AC-031 (TC16-Schlüssel wie in `storage_vectors.dart` aus zwei gleichen Hälften zusammengesetzt) | Node, nicht in der CI |
| `test/domain/storage/fnx_format_test.dart` | AC-003, AC-004, AC-005 (inkl. aller `ArgumentError`-Verträge von `FnxFormat`), AC-033 (Grenzen der Kopfbauer direkt) | VM, Chrome DDC, Chrome Wasm (Pflicht) |
| `test/domain/storage/storage_format_v1_test.dart` | AC-021 (+ Formfälle `isId`/`isSha256Hex` zu AC-015 (b2) bis (b4), u. a. `\n` am Ende und U+0660) | VM, DDC, Wasm (Pflicht) |
| `test/domain/storage/storage_names_test.dart` | AC-018, AC-019, AC-020 (+ Linearitätsfälle `normalizeV1`) | VM; Chrome empfohlen |
| `test/domain/storage/storage_area_test.dart` | AC-008 (Bereichskennungen direkt), AC-015 (b1) | VM; browserfähig, Chrome empfohlen |
| `test/data/storage/storage_crypto_vectors_test.dart` | AC-006, AC-007, AC-008 (Rundlauf), AC-017 | VM, DDC, Wasm (Pflicht) |
| `test/data/storage/storage_crypto_tamper_test.dart` | AC-009 bis AC-014, AC-016 | VM; Chrome empfohlen |
| `test/data/storage/storage_crypto_preconditions_test.dart` | AC-015 (a), (b2), (b3), (b4); AC-033 | VM (16-MiB-Fall), keine `@TestOn`-Einschränkung nötig |
| `test/data/storage/storage_crypto_benchmark_test.dart` | AC-032, AC-034 | `@TestOn('vm')` (`dart:io` für `stdout`, `dart:isolate`) |
| `test/architecture_storage_test.dart` | AC-022, AC-023 | VM (`dart:io`) |
| `test/docs/storage_format_docs_test.dart` | AC-001, AC-002, AC-025 bis AC-030 | VM (`dart:io` über `test/support/text_norm.dart`; Erwartungswerte aus `storage_vectors.dart`) |

Entscheidungen, die die Anforderungen dem Entwurf überlassen:
- **AC-008:** Die direkte Prüfung der Bereichskennungen kommt nach `test/domain/storage/storage_area_test.dart`. Sie ist reine Domäne und unabhängig vom Rundlauf.
- **AC-015 (b1):** ebenfalls in `storage_area_test.dart`.
- **AC-015 (a), (b2) bis (b4) und AC-033:** eigene Datei `storage_crypto_preconditions_test.dart`, die nach AC-015 und AC-033 zulässig ist. So bleibt der Manipulationstest auf Dateibytes beschränkt, und der Speicherfall mit 16 MiB liegt nicht in einer Datei, die man in Chrome laufen lassen will. Die Grenzen der Kopfbauer (auch 2^40) prüft zusätzlich `fnx_format_test.dart` direkt, ohne Kryptobibliothek.
- **Drei Fixture-Dateien statt einer:** `storage_vectors.dart` und `storage_test_helpers.dart` importieren nur die Domäne bzw. nichts aus `lib/`. Nur `storage_randoms.dart` importiert `package:family_nexus/data/storage/storage_crypto.dart` (für `StorageRandom`). Die Domänentests (`fnx_format_test.dart`, `storage_format_v1_test.dart`) binden damit keine Datenschicht und keine Kryptobibliothek ein, auch nicht transitiv. Alle drei liegen in `test/fixtures/storage/`, weil `storage_randoms.dart` und `storage_test_helpers.dart` nur zusammen mit den Vektoren und dem Generator genutzt werden und die Anforderung diesen Ordner für Generator und gemeinsame Vektordatei vorgibt (Testplan zu AC-006 und AC-031); `test/support/` bleibt für projektweite Fakes und Hilfen (z. B. `text_norm.dart`).
- **Doku-Test importiert `storage_vectors.dart`:** Die Erwartungswerte für FS 5.6 haben damit genau eine Quelle (keine Literalkopie, die auseinanderlaufen kann). `storage_vectors.dart` importiert nichts aus `data/`, der Doku-Test bindet also keine Kryptobibliothek ein.

## Datenfluss und Vertrauensgrenzen

### Versiegeln (Eingaben vom Aufrufer im eigenen Prozess)

`sealContent` (`async`), in dieser Reihenfolge. Alles bis Schritt 4 läuft synchron vor dem ersten `await`; eine Ausnahme dort wird trotzdem nur über das Future gemeldet:
1. `dek.length == 32`, sonst `ArgumentError` (Festlegung 5).
2. `StorageFormatV1.isId(familyId)`, `isId(blobId)`, sonst `ArgumentError` (Q-01).
3. Präfix ziehen: `_draw(8)`. Die Länge wird geprüft, bei Abweichung kommt `StateError` (Fehler der Testnaht). Das Ergebnis wird kopiert und so nie mit dem Lieferanten geteilt.
4. `FnxFormat.contentHeader(area, prefix, plain.length)`, darin die Grenze 2^40 (`ArgumentError`, AC-033). Die Grenze selbst ist über `FnxFormat.contentHeader` in O(1) direkt getestet (`fnx_format_test.dart`); nur ein `sealContent` mit tatsächlich mehr als 2^40 Byte Klartext bleibt ungetestet (nicht ausführbar). Dann Kontext C mit `objectId = blobId`.
5. `AesGcmSecretKey.importRawKey(dek)` einmal.
6. Ausgabepuffer `Uint8List(FnxFormat.sealedLength(content, L))` einmal anlegen. L ist die tatsächliche Länge des Klartexts, keine Angabe aus einer Datei. Kopf hineinschreiben.
7. Für Block i = 0 … n−1:
   - Klartext als `Uint8List.sublistView` (keine Kopie);
   - neue Nonce `Präfix ‖ uint32(i)` (12 Byte, je Block neu angelegt);
   - neue AAD `C ‖ Kopf ‖ uint32(i) ‖ uint8(letzter ? 1 : 0)`;
   - `encryptBytes(block, nonce, additionalData: aad, tagLength: 128)`, Ergebnis an die Blockposition kopieren.
8. Den Puffer zurückgeben. Bei einer Ausnahme in den Schritten 1 bis 7 gibt es kein Ergebnis, die Ausnahme geht nach oben (Festlegung 2).

Nonce-Sicherheit: Die Nonce eines Inhaltsblocks besteht aus 8 Zufallsbyte und dem Blockzähler. Eindeutig ist sie nur, solange jeder DEK genau einen Inhalt verschlüsselt. Darum verlangt das Dart-Doc von `sealContent`: DEK je Blob frisch erzeugen, nie wiederverwenden (Dokumentationsplan Punkt 1).

`sealManifest` (`async`):
1. `areaKey.length == 32` prüfen.
2. `isId(familyId)` prüfen.
3. Ziehungen in fester Reihenfolge: Präfix (8), Umhüllungs-Nonce (12), MDEK (32).
4. `FnxFormat.manifestHeaderStart(area, epoch, prefix, L, wrapNonce)`. Darin stecken die Prüfungen Epoche 1 bis 2 147 483 647 und L ≤ 16 777 216 (`ArgumentError`, AC-033, K-1, Q-06).
5. Kontext C mit `objectId = 'manifest'`.
6. Bereichsschlüssel importieren (einmal) und den MDEK umhüllen: `encryptBytes(mdek, wrapNonce, additionalData: C ‖ Kopf[0..40))`. Das ergibt 48 Byte.
7. Kopf = Kopf[0..40) ‖ umhüllter MDEK (88 Byte).
8. MDEK importieren (einmal), dann die Blöcke wie beim Inhalt.

Die Umhüllung nutzt eine 12-Byte-Zufalls-Nonce unter dem langlebigen Bereichsschlüssel. Nach der üblichen Grenze für Zufalls-Nonces bei AES-GCM ist vor 2^32 Manifest-Versiegelungen je Bereichsschlüssel eine neue Epoche fällig (FS 5.6 „Umsetzungsregeln“, Dokumentationsplan Punkt 4). Der MDEK selbst ist je Versiegelung frisch.

Die Reihenfolge der Ziehungen (Präfix, Nonce, MDEK) ist Teil des Testvertrags, nicht des Formats. Sie steht im Dart-Doc von `StorageRandom`. Weil alle Ziehungen vor dem ersten `await` liegen, verschränken sich gleichzeitige Aufrufe auf einer gemeinsamen Instanz nicht.

### Öffnen (TB1: Dateibytes untrusted; Prüfreihenfolge 4.4)

`openContent` (`async`):

| Schritt | Prüfung | Ort | Fehler |
|---|---|---|---|
| A1 | `dek.length == 32` | `StorageCrypto` | `ArgumentError` |
| A2 | `isId(familyId)`, `isId(blobId)` | `StorageCrypto` | `ArgumentError` |
| A3 | `isSha256Hex(expectedSha256)` | `StorageCrypto` | `ArgumentError` (A-05) |
| 1 | Länge ≥ 4 und Magic | `FnxFormat.checkHeader` | `notFnx` |
| 2 | Länge ≥ 5; Version = 1 | `checkHeader` | `damaged`; `unsupportedVersion` |
| 3 | Länge ≥ 28 | `checkHeader` | `damaged` |
| 4 | Art = Inhalt | `checkHeader` | `wrongKind` |
| 5 | Bereichsart = `area.kindByte` | `checkHeader` | `wrongArea` |
| 6 | reserviert = 0 | `checkHeader` | `damaged` |
| 7 | Epoche = 0 | `checkHeader` | `damaged` |
| 8 | `readPlainLength` ≠ `null` und ≤ 2^40 | `checkHeader` | `tooLarge` |
| 9 | `file.length == sealedLength(content, L)` | `checkHeader` | `damaged` |
| 10 | SHA-256 aller Bytes (`package:crypto`) = `expectedSha256`, alle 32 Byte verglichen | `StorageCrypto` | `hashMismatch` |
| 11 | DEK einmal importieren; alle Blöcke entschlüsseln (`OperationError` → `authFailed`, `FormatException` → `damaged`) | `StorageCrypto` | `authFailed` / `damaged` |
| 12 | Klartext erst nach dem letzten Block zurückgeben | `StorageCrypto` | – |

- A1 bis A3 liegen vor Schritt 1. Damit endet AC-015 (b2) bis (b4) auch mit einer leeren Datei als `ArgumentError` und nicht als `notFnx`. Das belegt, dass kein Hash und kein Kryptoaufruf vorausgeht.
- Schritt 2 vor Schritt 3: Eine Datei mit Magic und Version `0x02` endet bei 5 und bei 27 Byte als `unsupportedVersion`, nicht als `damaged` (AC-009).
- Den Klartextpuffer `Uint8List(L)` legt der Code erst nach Schritt 10 an. Ab Schritt 9 gilt `L < file.length`, die Reservierung richtet sich also nach der tatsächlichen Dateigröße, nie nach der behaupteten Länge (AC-013).
- `file` darf eine beliebige Sicht sein (TB1). Hash (`sha256.convert(file)`), Kopf und Blöcke (`Uint8List.sublistView(file, …)`) beziehen sich immer auf die Sicht, nie auf `file.buffer` ab Offset 0. Die Tests öffnen dazu aus `Uint8List.sublistView(padded, 7)` (`offsetView`).
- Schritt 10 hasht die Bytes, Schritt 11 entschlüsselt dieselben Bytes nach weiteren `await`. Die Bindung des Eintrags an genau diese Bytes (SA-9) gilt darum nur, solange der Aufrufer `file` bis zum Abschluss des Futures nicht verändert. Das steht im Dart-Doc von `openContent` (Dokumentationsplan Punkt 1). Eine Kopie vor dem Hash würde den Speicher um L erhöhen (NFR „Datei plus Klartext plus ein Block“) und ist darum nicht vorgesehen.

`openManifest` (`async`):

| Schritt | Prüfung | Fehler |
|---|---|---|
| A2 | `isId(familyId)` | `ArgumentError` |
| 1 bis 7 | `checkHeader(file, kind: manifest, area: area)`: 4.4 Schritte 1 bis 3 wie oben, dann Art = Manifest, Bereichsart (ein Kopf mit `0x03` passt nie zu `ManifestArea`), reserviert, Epoche ≥ 1, L ≤ 16 MiB, Gesamtlänge | wie oben |
| 8 | `key = keyFor(header.epoch)`: bei `null` folgt `unknownEpoch`, bei `key.length != 32` ein `ArgumentError` (AC-015 (a); kein `unknownEpoch`) | `unknownEpoch` / `ArgumentError` |
| 9 | Bereichsschlüssel einmal importieren; Umhüllung öffnen (Nonce = Bytes 28..39, AAD = `C ‖ file[0..40)`) | `authFailed` |
| 10 | MDEK einmal importieren; alle Blöcke (AAD = `C ‖ file[0..88) ‖ uint32(i) ‖ letzter`) | `authFailed` |
| 11 | `OpenedManifest(plain, header.epoch)` | – |

- Der entschlüsselte MDEK hat immer 32 Byte (GCM gibt die Länge des Klartexts zurück). Eine weitere Längenprüfung entfällt, AES-128 ist damit ausgeschlossen.
- `keyFor` wird erst in Schritt 8 aufgerufen. Darauf stützt sich der Zähltest zu F-2 (AC-013, Manifestfälle).
- `area` ist hier statisch `ManifestArea`; die Vorbedingung von `checkHeader` (Leitentscheidung 11) greift über `openManifest` nie.
- Ein älteres, gültiges Manifest derselben Epoche öffnet fehlerfrei (Replay). PR 1 erkennt das nicht; die Abwehr kommt mit `ManifestGuard`/`rev` in PR 2 (Risiko R14).

### Kopfprüfung im Einzelnen (dart2js-fest)

- Vorbedingung zuerst: `kind == FnxKind.manifest && area is! ManifestArea` → `ArgumentError` (Meldung ohne Wert, z. B. `area: Manifest nur für gemeinsamen oder privaten Bereich`), noch vor Schritt 1 (Leitentscheidung 11).
- Die Schritte 1 bis 3 (Magic, Version, Mindestlänge) lesen nur die vorhandenen Indizes 0 bis 4 der Sicht (`file[i]`, jeweils erst nach der Längenprüfung des Schritts). Magic wird Byte für Byte verglichen (kein `ascii.decode`).
- `ByteData.sublistView(file, 0, 28)` entsteht erst ab Schritt 4, wenn Länge ≥ 28 belegt ist; früher angelegt, würfe es bei kürzeren Dateien `RangeError` statt `notFnx` bzw. `damaged`. Ab Schritt 4 laufen alle Lesezugriffe darüber, also auch für Sichten mit `offsetInBytes ≠ 0`.
- `readPlainLength`:
  - `hi = getUint32(20)`, `lo = getUint32(24)`;
  - bei `hi > 256` folgt `null`;
  - sonst `hi * 4294967296 + lo`. Das ist höchstens 2^40 + 2^32 − 1 < 2^53 und damit exakt in JS-Double. Auf der VM gibt es keinen Überlauf, weil `hi` begrenzt ist, bevor multipliziert wird.
- Schreiben: `hi = L ~/ 4294967296`, `lo = L % 4294967296`, je `setUint32`. Der Literalwert `4294967296` steht als private Konstante in `fnx_format.dart`.
- `blocksFor(L) = L == 0 ? 1 : (L + 65535) ~/ 65536`. Für L ≤ 2^40 ist das in Double exakt (40 Bit Mantisse). Belegt durch die Grenzfälle in AC-005 im DDC-Lauf.

### Kontext C (privat in `storage_crypto.dart`)

`C = f(contextDomain) ‖ f(familyId) ‖ f(area.areaLabel) ‖ f(objectId)` mit `f(s) = uint16(len(utf8(s))) ‖ utf8(s)` (`ByteData.setUint16`). Alle vier Werte sind geprüft bzw. konstant, die Längen liegen also unter 65 536. C bildet immer der Leser aus seinen Parametern, nie aus der Datei (NFR Sicherheit).

### Vertrauensgrenzen

| Grenze | Eingabe | Validierung (Schema, STD-SEC-01) | Autorisierung | Ausgabe |
|---|---|---|---|---|
| **TB1** Nextcloud / Dateibytes → `openContent`/`openManifest` | `file` (beliebige Bytes, beliebige Länge, beliebige Sicht) | `checkHeader` als Allowlist: Magic, Version, Art, Bereichsart, reserviert, Epoche, Längengrenze, exakte Gesamtlänge; danach Hash (Inhalt) und AES-GCM mit AAD aus der Erwartung des Lesers | keine in S1 (Rechte kommen mit PR 2) | Klartext nur nach vollständiger Prüfung; sonst `FnxException` mit Fehlerart, ohne Bytes |
| **TB2** Manifest-Eintrag → `openContent` | `dek`, `blobId`, `expectedSha256` (ab PR 2 aus dem entschlüsselten Manifest) | Schlüssel 32 Byte, ID-Form, Hash-Form, sonst `ArgumentError`; der Hash bindet den Eintrag an genau diese Bytes (SA-9, AC-011), solange der Puffer bis zum Ende des Futures unverändert bleibt | – | wie TB1 |
| **TB3** Build-Lieferkette → BoringSSL-Binary | Paketinhalt, Download | Hash in `pubspec.lock`, fixierte SHA-256 in `boring` (`hashes.dart`), exakter Pin `webcrypto: 0.6.4`; `fetch` (F16), `change_case` im Modus `fetch` nicht ausgeführt (F17) | – | Build bricht bei Abweichung ab |
| **TB4** Laufzeit (WebCrypto ohne sicheren Kontext, fehlendes Native Asset) | Umgebung | keine; Fehler werden nicht umgedeutet | – | `UnsupportedError`, Ladefehler, `StateError` und `ArgumentError` gehen unverändert nach oben, nie als `damaged` (Festlegung 2) |
| Aufrufer → `seal*` (im Prozess) | Schlüssel, IDs, Epoche, Klartext | Schlüssel 32 Byte, IDs, Epoche 1..2 147 483 647, Größengrenzen (AC-033) | – | `.fnx` oder Ausnahme ohne Teil-Ergebnis |

**Geheimnisse:**
- DEK, MDEK und Bereichsschlüssel gibt es nur im Speicher. Sie stehen nie in Ausnahmen oder Logs, `StorageCrypto` protokolliert nichts.
- Testvektoren sind öffentliche Konstanten (`00..1f` usw., STD-SEC-04). Sie stehen ohne Unterdrückungskommentar im Test; der TC16-Schlüssel ist aus zwei gleichen Hälften zusammengesetzt (Abschnitt „Testdetails“).

**Ausgabekodierung:** Es gibt keine Textausgabe. `FnxException.toString()` gibt genau `FnxException: <name>` aus (der Test prüft Gleichheit), `ArgumentError`-Meldungen nennen Parameter und Regel ohne Wert (z. B. `dek: genau 32 Byte erwartet`). `OpenedManifest` hat kein eigenes `toString()`.

**Lebensdauer der Eingaben** (`webcrypto-0.6.4/lib/webcrypto.dart:17-28`):
- `StorageCrypto` verändert keinen Puffer des Aufrufers und verwendet keine eigenen Puffer zweimal: Nonce und AAD werden je Block neu angelegt.
- Dart-Doc der vier Methoden: „Die übergebenen Puffer dürfen bis zum Abschluss des Futures nicht verändert werden.“ Bei `openContent` zusätzlich: „Nur dann gilt die Bindung an `expectedSha256` (SA-9) für die entschlüsselten Bytes.“

## Algorithmen, Datenmengen und Ressourcen

| Hot Path | Laufzeit | Speicher (je laufendem Aufruf) | Bei NFR-Mengen |
|---|---|---|---|
| `checkHeader`, `readPlainLength`, `sealedLength`, `blocksFor` | O(1), liest höchstens 28 Byte | O(1) | – |
| `sealContent` | O(L), n = ⌈L/65 536⌉ Kryptoaufrufe nacheinander, ein Schlüsselimport | Klartext (Aufrufer) + Ausgabe (L + 28 + 16n) + ein Blockergebnis (≤ 65 552) + Nonce/AAD (< 300 Byte) | 25 MB: 382 Blöcke; 8 MiB: 128 |
| `openContent` | O(L): SHA-256 über die Datei (synchron, `package:crypto`), dann n Entschlüsselungen | Datei (Aufrufer) + Klartext L + ein Block | entspricht NFR „Datei plus Klartext plus ein Block“ |
| `sealManifest` / `openManifest` | O(L) + eine Umhüllung | wie oben; 16-MiB-Test rund 3 × 16 MiB (Klartext, Datei, geöffneter Klartext) | 16 777 216 Byte: 256 Blöcke, Datei 16 781 400 Byte |
| `normalizeV1` | O(m) in der Eingabelänge m (siehe unten) | O(m) | unbegrenzte Eingabe vom Dateiwähler, linear; Testfälle mit je ≥ 10^6 UTF-16-Einheiten |
| `readInt`, Formprüfungen | O(1) bzw. O(Länge ≤ 255) | O(1) | – |

**Keine Reservierung nach behaupteter Länge (AC-013):**
- Lesend legt der Code einen Puffer erst an, wenn Schritt 9 (Inhalt) bzw. 7 (Manifest) bewiesen hat, dass die Länge zur tatsächlichen Datei passt.
- Fälle mit 2^40 oder 16 MiB in einer Datei von 28 bzw. 88 Byte enden in `checkHeader` mit O(1) Aufwand.
- Schreibend gilt immer die tatsächliche Klartextlänge.

**Grenzen und Limits:**
- Inhalt 2^40, Manifest 16 MiB, Epoche 1 bis 2 147 483 647 beim Schreiben bzw. ≥ 1 beim Lesen.
- Schlüssel 32 Byte, Nonce 12 Byte, Tag 16 Byte.
- Je DEK genau ein Inhalt; je Bereichsschlüssel weniger als 2^32 Manifest-Versiegelungen (Zufalls-Nonce der Umhüllung), danach neue Epoche. Beides ist Vertrag mit dem Aufrufer (Dart-Doc, FS 5.6), PR 1 zählt nicht mit.
- Keine Netzzugriffe und keine Timeouts, es ist eine reine Rechenoperation. Timeouts und Wiederholungen gehören zu `StorageRemote` (PR 2).
- Parallelität: Die API ist nebenläufig nutzbar. Es gibt keinen geteilten veränderlichen Zustand außer `StorageRandom`, und dessen Ziehungen sind synchron vor dem ersten `await` (siehe oben).
- Testlaufzeit: Die großen Fälle (AC-032 mit 8 MiB × 6 Läufe, AC-034 mit 1 MiB im Isolat, AC-033 mit 16 MiB) tragen `timeout: Timeout(Duration(minutes: 3))`, damit die Standardgrenze von 30 s auf langsamen CI-Rechnern nicht falsch rot macht. Große Puffer vergleichen die Tests mit `sameBytes` statt mit dem Deep-Matcher von `expect`.

**Event-Loop (STD-PERF-05):** Nativ rechnet BoringSSL synchron auf dem aufrufenden Isolat (F5-4). In PR 1 ist das hinnehmbar, weil nichts verdrahtet ist. Die Pflicht zu `Isolate.run`/`compute` ab S2 bleibt. AC-034 belegt die Isolat-Fähigkeit mit 1 MiB. `StorageCrypto` hat keine Flutter-Abhängigkeit, die Schließung ist sendbar.

**`normalizeV1` linear und frei von ReDoS:**
1. Letztes Segment über `lastIndexOf('/')` und `lastIndexOf(r'\')`, ohne `split`.
2. Ein `replaceAll` mit der eingefrorenen Zeichenklasse als Literal, Kopie von `attachment_policy.dart:48`: `[\x00-\x1F\x7F-\x9F<>:"|?*؜​-‏‪-‮⁠-⁤⁦-⁩﻿]` → `_`. Danach eine Schleife über die Code-Units: Ein hohes Surrogat gefolgt von einem niedrigen bleibt stehen, jedes andere Surrogat wird `_`. Die Zeichenklasse hat keine Quantoren, also kein ReDoS (STD-SEC-12).
   - Zusammenbau verbindlich mit `StringBuffer` (`writeCharCode`) oder einer `List<int>` der Code-Units und `String.fromCharCodes` am Ende. Kein `+=` je Zeichen auf einem `String` (das wäre O(m²)). So bleibt der Schritt O(m).
3. Statt der wörtlichen Schleife „`trim` und führende Punkte entfernen, bis sich nichts mehr ändert“ gibt es einen Durchlauf mit Indizes.
   - Von vorn werden alle Zeichen übersprungen, die `.` oder Leerraum sind, von hinten nur Leerraum.
   - Leerraum heißt `s[i].trim().isEmpty`, also genau Darts Definition von `trim` (AC-019).
   - Das Ergebnis ist dasselbe wie bei der Schleife: Sie entfernt genau das größte Präfix aus Leerraum und Punkten und das größte Suffix aus Leerraum.
   - Ein einziges `substring(start, end)` am Ende, keine wiederholten Teilstrings.
   - Die Schleife wäre im schlimmsten Fall O(m²), etwa bei `'. . . .'`.
4. Über 100 Einheiten:
   - Endung wie in `attachment_policy.dart:52-54`: `dot = lastIndexOf('.')`, Endung nur bei `dot > 0 && length - dot <= 10`.
   - `cut = 100 - ext.length`; ist `s.codeUnitAt(cut - 1)` ein hohes Surrogat, gilt `cut - 1`.
   - Ergebnis `s.substring(0, cut) + ext` (eine Verkettung zweier Teile, O(100)), danach Schritt 3 erneut.
5. Das Ergebnis darf leer sein.

Fixpunkt: Nach den Schritten 1 bis 5 ändert keiner der Schritte das Ergebnis mehr (keine Trenner, keine Zeichen der Liste, keine einzelnen Surrogate, Ränder bereinigt, höchstens 100 Einheiten). AC-018 und AC-019 prüfen das. Die Linearitätsfälle (je ≥ 10^6 UTF-16-Einheiten) belegen, dass die Umsetzung bei großen Eingaben in der Standardzeit des Tests fertig wird: Eine quadratische Umsetzung bräuchte rund 5·10^11 Zeichenkopien und liefe sicher in das Timeout, die lineare braucht Millisekunden.

**`readInt` (Zahlregel 4.5, auf allen Plattformen gleich):**
- `x is int`: angenommen, wenn `min ≤ x ≤ max`. Unter dart2js ist `1.0 is int` wahr, das Ergebnis ist trotzdem dasselbe.
- `x is double`: verlangt `isFinite` und `x == x.truncateToDouble()`, außerdem `min ≤ x ≤ max`. Erst danach `x.toInt()`.
- Sonst `null`.
- Das entspricht der Formel `x is num && x.isFinite && x == x.truncate() && min ≤ x.toInt() ≤ max` aus 4.5. Vermieden wird damit `truncate()`/`toInt()` auf sehr großen Doubles, was auf der VM sättigt.
- Alle Grenzen liegen unter 2^53.

**dart2js-Fallen (Festlegung 3) als verbindliche Regeln für `lib/domain/storage` und `lib/data/storage`:**
- Keine Verschiebungsoperatoren (`<<`, `>>`, `>>>`, auch mit `=`). Zerlegung nur mit `~/` und `%`. Durchgesetzt von AC-023.
- Kein `getUint64`/`setUint64`. Der Architekturtest meldet zusätzlich `getInt64`, `setInt64`, `Uint64List` und `Int64List`: Das ist dieselbe Falle.
- Konstanten über 2^31 nur als Literale (`1099511627776`, `4294967296`, `4503599627370496`, `4102444800000`), nicht als Ausdruck.
- Bitoperatoren `&`, `|`, `^`, `~` nur auf Werten < 2^32 (Bytes beim Hashvergleich). Prüfung im Review, weil kein AC dafür einen Test verlangt.
- Zufall unter `lib/data/storage` nur über `Random.secure()`; kein Konstruktoraufruf von `Random` mit oder ohne Saat, auch nicht als `Random ()` oder `Random.new`. Durchgesetzt von AC-022 (e) mit dem Muster `\bRandom\s*(\(|\.\s*new\b)` im kommentarfreien Text.
- Im Wasm-Lauf gibt es diese Fallen nicht (64 Bit), maßgeblich ist der DDC-Lauf.

## Fehlerbehandlung

| Klasse | Auslöser | Verhalten nach außen |
|---|---|---|
| `FnxException(FnxFailure.x)` | Dateischaden nach 4.4 (Kopf, Längen, Hash, AES-GCM, unbekannte Epoche) | genau eine Fehlerart, kein Rückgabewert, kein Teil-Klartext; `toString()` genau `FnxException: <name>`; über das Future |
| `OperationError` aus `webcrypto` | falsches Tag, Schlüssel oder AAD beim Entschlüsseln | wird `authFailed`, nur in `on OperationError` direkt um `decryptBytes` |
| `FormatException` aus `webcrypto` | ungültige Eingabe an die Bibliothek (nach unseren Prüfungen nicht erreichbar) | wird `damaged`, nur direkt um `decryptBytes`; **nicht getestet** (Review, AC-014) |
| `ArgumentError` (eigene) | Schlüssel ≠ 32 Byte, IDs, Hash-Form, Epoche, Größengrenzen, Kopfbau, `readPlainLength` mit < 28 Byte, `checkHeader` mit `kind: manifest` und einem Bereich ohne Manifest | geht über das Future nach oben (in der Domäne synchron); Meldung ohne Wert, ohne Schlüssel- oder Klartextbytes |
| `StateError` (eigene) | `StorageRandom` liefert eine falsche Länge | geht über das Future nach oben (Fehler der Testnaht bzw. der Umgebung) |
| `UnsupportedError`, Ladefehler des Native Assets, `ArgumentError`/`StateError` aus der Bibliothek | WebCrypto ohne sicheren Kontext, fehlende `bssl_dart` | geht unverändert nach oben, nie als Fehlerart der Datei (TB4); **nicht getestet** (Review, AC-014) |
| Ausnahmen beim Versiegeln | alle | gehen nach oben, kein Teil-Ergebnis |

- **Kein `catch` ohne Typ** und kein `catch (e)` (STD-CODE-06). Die einzigen `on`-Klauseln stehen in einer privaten Hilfsfunktion `_decrypt(key, nonce, aad, data)`, die nur `decryptBytes` umschließt. Unsere eigene Logik liegt außerhalb des `try`, eine eigene `FormatException` oder ein eigener `ArgumentError` kann also nicht versehentlich umgedeutet werden.
- `encryptBytes` und `importRawKey` werden nicht umschlossen (Versiegeln: nach oben; Import mit geprüften 32 Byte).
- **Kein `cause` in `FnxException`** (benannte Abweichung von STD-CODE-06, Begründung STD-SEC-10; siehe „Verworfen“). Aufgeführt im E-74-Nachtrag und im PR-Text, jeweils als „Bestätigung durch den Herausgeber erbeten“.
- **Fail-closed:**
  - Ein Teilergebnis (bisher entschlüsselte Blöcke) verlässt die Funktion nie. Der Puffer wird nicht zurückgegeben.
  - Die Reihenfolge der Prüfungen ist fest, die erste verletzte bestimmt die Fehlerart.
  - Eine unzulässige Kombination von Art und Bereich (`checkHeader`) endet als `ArgumentError`, bevor eine Dateiprüfung besteht.
- **Logging:** keines in `StorageCrypto` und in der Domäne (Architekturtest „kein print“ bleibt grün). Ab PR 2 protokollieren Aufrufer nur `failure.name` (STD-SEC-11, ohne Bytes und ohne IDs).
  - **Vormerkung für PR 2:** `hashMismatch`, `authFailed` und `unknownEpoch` deuten auf Manipulation bzw. einen veralteten Schlüsselring hin. PR 2 protokolliert sie (nur die Fehlerart, ohne Bytes, IDs, Schlüssel oder Pfade), damit sie auffallen. In PR 1 gibt es keine Protokollierung; die Vormerkung steht im PR-Text (Dokumentationsplan Punkt 10).

## Abhängigkeiten

- **`webcrypto` 0.6.4** (direct main, exakt gepinnt, Apache-2.0). Sie steht schon in `pubspec.yaml` (nach `cupertino_ui: 1.1.7`). Begründung, Pflege, GHSA, Lieferkette, vorgebaute Ziele und Dart-Version nach F5-2 (STD-SEC-09 positiv). Bestätigung F13 durch den Herausgeber.
- **Transitiv neu bzw. angehoben** (`pubspec.lock`, genau die 7 Änderungen aus F5-3, `sdks:` unverändert):
  - neu: `boring` 0.6.0 (BSD-3-Clause), `native_toolchain_cmake` 0.3.4 (Apache-2.0), `change_case` 2.2.0 (MIT, nicht aktiv gepflegt, F17);
  - angehoben: `code_assets` 2.2.0, `native_toolchain_c` 0.19.6, `objective_c` 9.6.4.
  - Nachweis Festlegung 1 in E-74 und im PR-Text.
- **Bestehend genutzt:** `crypto` 3.0.7 (SHA-256, schon direct main), `dart:math` (`Random.secure`), `dart:typed_data`, `dart:convert`.
- **Tests (nur SDK, keine Pakete):**
  - `dart:io`: Architekturtest (Dateien lesen), Doku-Test (über `test/support/text_norm.dart`), Benchmarktest (`stdout.writeln` für die Messwerte; Datei `@TestOn('vm')`);
  - `dart:isolate`: nur Benchmarktest (`Isolate.run`, VM);
  - die drei Fixture-Dateien ohne `dart:io` (browserfähig).
- **Keine weiteren Änderungen an `pubspec.*`** (A-01). Die Kommentarzeile zu `webcrypto` hat der Orchestrator bereits gesetzt (Dokumentationsplan Punkt 2).

## Abbildung AC → Umsetzung

Testnamen beginnen mit der AC-ID und, wo vorhanden, der S1-AC-ID, z. B. `'AC-006 S1-AC5 leerer Inhalt, gemeinsamer Bereich: Bytes gleich Node/OpenSSL'`.

| AC | Komponente/Funktion | Testart (Datei) |
|---|---|---|
| AC-001 | `pubspec.yaml` (Pin + Kommentar), `pubspec.lock` (7 Pakete, `sdks:`) | Datei-Lesetest `storage_format_docs_test.dart`: Zeile `  webcrypto: 0.6.4` genau einmal unter `dependencies:`, die Kommentarzeilen direkt davor enthalten `Apache-2.0`, `#715` und `AES-256-GCM`, kein `cryptography`, kein `boring` als direkte Abhängigkeit; im Lock je Paket `dependency:` und `version:` nach Tabelle, Block `sdks:` zeichengleich. Diff-Teil per Befehl (Q-05) |
| AC-002 | `docs/ABHAENGIGKEITEN.md` | Datei-Lesetest: genau eine Zeile je Paket, Art und Version = Lock, Lizenz, Datum `2026-12-10` bei `webcrypto`, Hinweise (`AES-256-GCM`, `#715`, `E-74`, `STD-SEC-09`; `boring`: `BoringSSL`; `change_case`: `nicht aktiv gepflegt`, `native_toolchain_cmake`, `F17`, `E-74`), drei angehobene Zeilen ohne altes Datum, Pub-Punkte `—`, kein `neuer: x` mit x ≤ neue Version (Versionsvergleich numerisch je Teil), Stand-Zeile mit `2026-12-13`; Bestandstest `docs_consistency_test.dart` |
| AC-003 | `FnxFormat.contentHeader`, `manifestHeaderStart`, `StorageArea.kindByte`, `StorageFormatV1.manifestHeaderLength` | Unit `fnx_format_test.dart`: Hex-Vergleich 28 bzw. 40 Byte, `kindByte` 1/2/3 auch im Kopf aller drei Bereiche; 88 Byte gegen den Manifest-Vektor (AC-006); `checkHeader` auch auf `Uint8List.sublistView(padded, 7)` (`offsetView`) |
| AC-004 | `blocksFor`, `sealedLength` | Unit `fnx_format_test.dart`, Tabelle L = 0, 1, 65 536, 65 537; Gegenprobe 65 541 → 65 601, 7 → 111 |
| AC-005 | `blocksFor`, `sealedLength`, `contentHeader`, `manifestHeaderStart`, `readPlainLength`, `checkHeader` | Unit `fnx_format_test.dart`: Tabelle 2^32 − 1, 2^32, 2^40 (Blöcke, Länge, Bytes 20..27 als Hex, Rundlauf über `readPlainLength`); 28-Byte-Kopf mit 2^40 + 1 → `tooLarge`, mit 2^40 → `damaged` (Grenze bestanden). **Negativtests aller `ArgumentError`-Verträge von `FnxFormat`** mit Grenz-Gegenprobe (Gegenprobe ohne Ausnahme): `blocksFor` L = −1 und 2^40 + 1 (Gegenprobe 0, 2^40); `sealedLength` L = −1 und L > `maxPlainLength(kind)` je Art (Inhalt 2^40 + 1, Manifest 16 777 217; Gegenprobe 2^40 bzw. 16 777 216); `contentHeader` L = 2^40 + 1, L = −1, Präfix 7 und 9 Byte (Gegenprobe 2^40, 0, 8 Byte); `manifestHeaderStart` Präfix ≠ 8, Nonce ≠ 12 (je 11 und 13), Epoche 0 und 2 147 483 648, L = 16 777 217 (Gegenprobe Epoche 1 und 2 147 483 647, L = 16 777 216); `readPlainLength` mit 27 Byte (Gegenprobe 28 Byte); `checkHeader(kind: manifest, area: AttachmentArea(vPerson))` → `ArgumentError`, auch mit leerer Datei (Gegenprobe `kind: content` mit `AttachmentArea` prüft normal); VM, DDC, Wasm |
| AC-006 | `StorageCrypto.sealContent`/`sealManifest` mit `QueueStorageRandom` | Integration mit echter Bibliothek `storage_crypto_vectors_test.dart`: vier Vektoren (Hex bzw. Länge + SHA-256), Testfall 16 direkt über `package:webcrypto` (A-07), Schlüssel aus `storage_vectors.dart` (zusammengesetzte Konstante) |
| AC-007 | wie AC-006 + `_decrypt`-Abbildung | dieselbe Datei in DDC und Wasm; dazu Bit in Block 1 (echter Hash → `hashMismatch`, Hash der Manipulation → `authFailed`), andere Familie → `authFailed`, Manifest mit gekipptem Tag → `authFailed`; Ausgabe beider Läufe im Bericht |
| AC-008 | `openContent`/`openManifest`; `StorageArea.areaLabel` | Rundlauf in `storage_crypto_vectors_test.dart` (alle Vektoren, Inhalt privat und Anhänge, gemeinsames Manifest; Kopf-Epoche 3), Öffnen auch aus `Uint8List.sublistView(padded, 7)` (`offsetView`, TB1); Bereichskennungen direkt in `storage_area_test.dart` |
| AC-009 | `checkHeader` über `openContent` | `storage_crypto_tamper_test.dart`, eine Testgruppe je Tabellenzeile, je Fall `expectFailure(…, FnxFailure.x, …)`; dazu „Version `0x02` bei 27 Byte → `unsupportedVersion`“ (Version vor Mindestlänge 28) |
| AC-010 | Schritte 10 und 11 von `openContent` | `storage_crypto_tamper_test.dart`: sechs Manipulationen je zweimal (echter Hash / Hash der Manipulation); Tausch mit 131 072 Byte; „letzter Block entfernt“ am Zwei-Block-Vektor (Längenfeld 65 536, Datei 65 580 Byte); falscher DEK und Kontext; Hash nur in Byte 31 anders |
| AC-011 | Hashprüfung | `storage_crypto_tamper_test.dart`: Fälschung mit bekanntem DEK unter derselben Blob-ID; Original-Hash → `hashMismatch`, Hash der Fälschung → deren Klartext |
| AC-012 | `checkHeader` (Manifest), `keyFor`, Umhüllung, Blöcke | `storage_crypto_tamper_test.dart`: jede Zeile der Tabelle; `keyFor` kennt 3 (`40..5f`) und 4 (`60..7f`); Kontext privat mit Person V, wo die Zeile nichts anderes sagt (F-3); Manifest mit zwei vollen Blöcken (131 072 Byte); dazu Manifest als Inhalt → `wrongKind` |
| AC-013 | `checkHeader` vor Hash und Krypto; Reservierung erst nach Schritt 9 | `storage_crypto_tamper_test.dart`: Inhalt 2^40 / 2^40 + 1 (28 Byte) → `damaged` / `tooLarge`, auch mit falschem DEK und mit fremdem, wohlgeformtem Hash; Manifest 16 777 216 / 16 777 217 (88 Byte) mit `keyFor`, das einen nicht passenden Schlüssel liefert und die Aufrufe zählt (erwartet 0, F-2); Speicher im Review (F-5) |
| AC-014 | `FnxException.toString`, `_decrypt`, Meldungen ohne Werte | `storage_crypto_tamper_test.dart`: für jeden Fehlerfall Fehlerart und kein Rückgabewert (`expectFailure`), `leaksIn(toString, …)` leer für den jeweils übergebenen DEK bzw. Bereichsschlüssel und jeden Klartext des Falls; `toString()` gleich `'FnxException: <name>'`; Review für `FormatException` und Umgebungsfehler (**nicht getestet**) |
| AC-015 | Längenprüfung der Schlüssel; `isId` in `StorageCrypto` und den Bereichen; `isSha256Hex` | (a), (b2) bis (b4) in `storage_crypto_preconditions_test.dart` mit `expectArgumentError` (Datei = passender Vektor, bei `openContent` der echte Hash des Vektors, F-3; zusätzlich (b2) bis (b4) mit leerer Datei → `ArgumentError`); Formfälle für ID und Hash mit `\n` am Ende und U+0660 an einer Stelle (abgelehnt), in `storage_format_v1_test.dart` (`isId`/`isSha256Hex`) und über `StorageCrypto` in `storage_crypto_preconditions_test.dart` ((b2)/(b3) IDs, (b4) Hash); (b1) in `storage_area_test.dart`; Leck-Prüfung über `leaksIn` bei (a) |
| AC-016 | `_draw` aus `StorageRandom`, Standard `StorageRandom.secure()` | `storage_crypto_tamper_test.dart` mit `CountingStorageRandom`: zwei Versiegelungen unterscheiden sich in Präfix bzw. Präfix, Nonce und umhülltem MDEK; Rundlauf mit `StorageCrypto()` ohne `random` (Standardquelle, Inhalt und Manifest); `StorageRandom.secure().nextBytes(n).length == n`; zwei `StorageRandom.secure().nextBytes(32)` verschieden und nicht alle null; zwei `StorageCrypto().sealManifest(...)` mit gleichen Eingaben verschieden in Bytes 12..20, 28..40 und 40..88 (falsch rot je Feld: Präfix ≈ 2^-64, Umhüllungs-Nonce ≈ 2^-96, umhüllter MDEK ≈ 2^-256; das kürzeste Feld bestimmt den Vergleich); AC-006; AC-022 (e) (Muster `\bRandom\s*(\(\|\.\s*new\b)` im kommentarfreien Text unter `lib/data/storage` verboten, meldet auch `Random ()` und `Random.new`); Review `Random.secure()` |
| AC-017 | keine Mutation, keine geteilten Puffer | `storage_crypto_vectors_test.dart`: Kopien vor und nach allen vier Operationen vergleichen; `Future.wait` der vier Vektoren mit je eigenem `QueueStorageRandom` → byte-gleich; Review „Puffer je Block neu“, „ein Import je Datei“ |
| AC-018 | `StorageNames.normalizeV1` | `storage_names_test.dart`: Tabelle, je Ergebnis Fixpunkt, JSON- und UTF-8-Rundlauf; Linearitätsfälle mit je ≥ 10^6 UTF-16-Einheiten (NFR Performance, ohne Zeitschranke, Standard-Timeout) |
| AC-019 | `normalizeV1` | `storage_names_test.dart`: 10 000 Fälle, `Random(715)`, Länge 0 bis 130 Einheiten, Alphabet aus AC-019 (Emoji und einzelne Surrogate als Bausteine); Eigenschaften, 0 Verstöße |
| AC-020 | `StorageTypesV1.byExtension`, `mimeForName`, `WriteRules` | `storage_names_test.dart`: genau 15 Paare (Map-Gleichheit), A-04-Fälle (`a.PDF`, `a.`, `a`, `.pdf`), `const WriteRules().name == StorageNames.normalizeV1`, `.type == StorageTypesV1.mimeForName` |
| AC-021 | `StorageFormatV1` | `storage_format_v1_test.dart`: jede Konstante gegen ein Literal; `readInt` mit `jsonDecode` der Fälle aus AC-021; Grenzen ± 1; Formen (inkl. `\n` am Ende, U+0660); VM, DDC, Wasm |
| AC-022 | Ort der Bibliothek, Importregeln | `architecture_storage_test.dart` (a) bis (g) mit Positivproben; (a) zusätzlich kommentarfreier Text aller `lib/`-Dateien außer `storage_crypto.dart` ohne `package:webcrypto`; (e) zusätzlich `\bRandom\s*(\(\|\.\s*new\b)` im kommentarfreien Text |
| AC-023 | Verbotsmuster im kommentarfreien Text (Lexer) | `architecture_storage_test.dart`: Scanner mit Interpolations-Stack (`stripComments` über `_CommentStripper`) und Zählung offener Typargumente (`shiftFindings` über `_scanLess`, `_scanGreater`, `_int64Findings`; auch `<(` für Record-Typen); kognitive Komplexität ≤ 15 je Funktion; Selbsttest mit allen Beispielen aus AC-023, weiteren Fundstellen (u. a. `x>>(y)`, Interpolation, Zeichenkette) und weiteren Negativfällen (Typargumente, Record-Typen, Kommentare) |
| AC-024 | – (keine Änderung an Bestand) | Befehl `git diff --name-status main...HEAD` (Q-05); Bestandstest `test/tool/removed_paths_test.dart` |
| AC-025 | FS 5.6 und §5.1 „Algorithmen“ | Datei-Lesetest (Erwartungswerte importiert aus `storage_vectors.dart`, dazu `65601`) + Durchsicht |
| AC-026 | E-74-Nachtrag; PR-Text | Datei-Lesetest (Begriffe, Überschrift als Literal) + Durchsicht; PR-Text durch den Orchestrator |
| AC-027 | `docs/ARCHITEKTUR.md` | Datei-Lesetest (`domain/storage/`, `data/storage/`, `FnxFormat`, `StorageFormatV1`, `StorageNames`, `StorageCrypto`, `package:webcrypto`, `lib/data/storage/storage_crypto.dart`, `test/architecture_storage_test.dart`) + Bestandstest #657 |
| AC-028 | `README.md` „Requirements“ | Datei-Lesetest (`webcrypto`, `2.34`, `ARM64`, `dart-lang/tools` im Abschnitt) + Bestandstests README |
| AC-029 | Codetestplan | Datei-Lesetest (genau eine Zeile `\| #715` mit `--platform chrome`, `--wasm`, den drei Pflichtdateien, `Firefox`, `Safari`; Stand-Zeile mit `#715` und `2026-12-13`) |
| AC-030 | Checkliste | Datei-Lesetest (genau ein Punkt `- [ ]` mit `#715` und `bssl_dart`, darin `#684`, `1.3.0`, `libbssl_dart.so`, `Frameworks/`, `Release-Build`, `Firefox`, `Safari`) + Durchsicht |
| AC-031 | `test/fixtures/storage/gen_vectors.mjs` | Befehl (Q-05), außerhalb dieser Sitzung; sonst **nicht getestet** |
| AC-032 | `sealContent`/`openContent` 8 MiB | `storage_crypto_benchmark_test.dart` (`@TestOn('vm')`), Messung ohne Schranke, Ausgabe mit `stdout.writeln`, `timeout: Timeout(Duration(minutes: 3))`; Bericht aus einem Einzellauf dieser Datei mit Rechner und Modus (JIT) |
| AC-033 | `manifestHeaderStart`/`contentHeader` über `seal*` und direkt | `storage_crypto_preconditions_test.dart`: Epochen 1 und 2 147 483 647 mit Rundlauf; 2 147 483 648, 0, −1, 2^32 → `ArgumentError`; 16 777 216 Byte Rundlauf (Datei 16 781 400 Byte, Vergleich mit `sameBytes`, `timeout: Timeout(Duration(minutes: 3))`); 16 777 217 → `ArgumentError`; Leck-Prüfung über `expectArgumentError`/`leaksIn`. Die Inhaltsgrenze 2^40 ist über `FnxFormat.contentHeader` in O(1) **direkt getestet** (`fnx_format_test.dart`: 2^40 + 1 → `ArgumentError`, Gegenprobe 2^40, siehe AC-005), ebenso die Kopfbauer-Grenzen des Manifests. Nur `sealContent` mit tatsächlich mehr als 2^40 Byte Klartext bleibt **nicht getestet** (nicht ausführbar; der Aufruf erreicht dieselbe Prüfung, Review) |
| AC-034 | `StorageCrypto` in `Isolate.run` | `storage_crypto_benchmark_test.dart`: 1 MiB, Haupt-Isolat und `Isolate.run` mit je eigenem `QueueStorageRandom.content()` (`a0..a7`), beide 1 048 860 Byte und byte-gleich (`sameBytes`), `timeout: Timeout(Duration(minutes: 3))` |

### Testdetails, die die Umsetzung binden

- **Keine Unterdrückungen (STD-CODE-03):** Weder Tests noch Code enthalten `// ignore:`, `// ignore_for_file:`, `gitleaks:allow` oder vergleichbare Kommentare. Schlägt ein Werkzeug an, wird die Ursache beseitigt.
- **`storage_vectors.dart`** (ohne `dart:io`, ohne Import aus `lib/`):
  - Eingaben V als Konstanten (`vFamily`, `vBlob`, `vPerson`, dazu `otherId` für Gegenproben) und als `Uint8List`-Fabriken über `byteRange(start, n)` bzw. `mod251(n)`, alle Erwartungswerte aus AC-006 und Testfall 16 als Hex-Literale, zeichengleich zu den Anforderungen.
  - **TC16-Schlüssel als zusammengesetzte Konstante:** eine private Konstante für die 16-Byte-Hälfte `feffe9928665731c6d6a8f9467308308` und `tc16Key` als `const` aus zweimal dieser Hälfte (der Schlüssel des öffentlichen GCM-Testfalls besteht aus zwei gleichen Hälften). Ergebnis zeichengleich zu den Anforderungen (64 Hex-Zeichen), ohne `gitleaks:allow`. Begründung: Ein 64-stelliges Hex-Literal sieht für Geheimnisscanner wie ein Schlüssel aus; die Zusammensetzung beseitigt den Anlass, statt die Meldung zu unterdrücken, und bleibt durch den Vektortest (Testfall 16) abgesichert. `gen_vectors.mjs` setzt den Schlüssel ebenso aus zwei Hälften zusammen.
  - `hexOf`, `fromHex`, `sha256Hex` (`package:crypto`).
  - `offsetView(bytes, {before = 7, after = 0})`: Kopie als Sicht in einen größeren, mit `0xee` gefüllten Puffer; mit `after == 0` gleich `Uint8List.sublistView(padded, 7)`. Belegt, dass `checkHeader`, Hash und Blöcke relativ zur Sicht lesen (TB1).
  - `leaksIn(String text, Map<String, List<int>> values) → List<String>`: Namen der Werte, deren Anfang im Text steht, als Hex der ersten 8 Byte oder als Dezimalliste der ersten 4 Byte ohne schließende Klammer (Form von `List<int>.toString()`). Leere Werte zählen nicht. Begründung: Enthält ein Text die ganze Darstellung, dann auch ihren Anfang; die Prüfung bleibt damit vollständig und für 16 MiB billig (keine Darstellung des ganzen Werts wird gebaut).
  - Keine der Zeichenfolgen aus dem Wächter von #709.
  - Der Doku-Test importiert die Erwartungswerte von hier (eine Quelle, keine Literalkopie).
- **`storage_randoms.dart`** (importiert `StorageRandom` aus `lib/data/storage/storage_crypto.dart`; getrennt, damit Domänentests nicht von `data/` abhängen):
  - `QueueStorageRandom(List<Uint8List>)` liefert die nächste Folge als Kopie. Weicht die Länge ab oder ist die Folge erschöpft, kommt `StateError`. Fabriken `.content()` (`a0..a7`) und `.manifest()` (`d0..d7`, `b0..bb`, `c0..df`); `requests` hält die angefragten Längen, `remaining` die offenen Folgen. Damit ist die Reihenfolge der Ziehungen geprüft.
  - `CountingStorageRandom` liefert einen fortlaufenden Bytezähler (mod 256) über alle Ziehungen. Er ist deterministisch und wiederholt sich innerhalb zweier Versiegelungen nicht.
- **`storage_test_helpers.dart`** (importiert nur `lib/domain/storage/fnx_format.dart`):
  - `throwsFailure(FnxFailure failure) → Matcher`: erwartet eine `FnxException` mit genau dieser Fehlerart; gemeinsam für Domänen- und Vektortests (ersetzt die lokalen Kopien `_throwsFailure`).
  - `expectFailure(Future run, FnxFailure failure, Map<String, List<int>> secrets)`: erwartet eine `FnxException` mit genau dieser Fehlerart über das Future, sonst scheitert der Test (auch bei einem Rückgabewert, damit ist „kein Rückgabewert“ belegt); `leaksIn(e.toString(), secrets)` muss leer sein. Andere Ausnahmen gehen durch.
  - `expectArgumentError(Future run, Map<String, List<int>> secrets)`: entsprechend für `ArgumentError`; eine `FnxException` (z. B. `unknownEpoch`) lässt den Test scheitern.
  - In `secrets` stehen je Fall der übergebene DEK bzw. Bereichsschlüssel und jeder Klartext des Falls (bei Dateifällen dazu die Datei).
  - Byte-Hilfen `asciiBytes`, `flipBit`, `withByte`, `withPlainLength` (nur `~/` und `%`), `swapRanges`, `pngBytes`, `shaLastByteOff`.
  - `sameBytes(List<int> actual, List<int> expected) → String?`: Vergleich in einer engen Schleife, `null` bei Gleichheit, sonst Längen und erste abweichende Stelle. Verwendung `expect(sameBytes(a, b), isNull)` für Puffer ab 1 MiB statt des Deep-Matchers.
- **`FnxException.toString()`:** Ein Test prüft Gleichheit mit `'FnxException: <name>'` für jede Fehlerart.
- **`expectedSha256` in Tests:** `sha256Hex(bytes)` (= `sha256.convert(bytes).toString()` aus `package:crypto`).
- **`ArgumentError`-Verträge von `FnxFormat` (`fnx_format_test.dart`):** je Vertrag mindestens ein Fall knapp außerhalb und eine Gegenprobe genau auf der Grenze (Liste in Zeile AC-005). Die Domänentests sind synchron (`expect(() => …, throwsArgumentError)`), weil `FnxFormat` keine Futures hat. Die Vorbedingung von `checkHeader` (Leitentscheidung 11) gehört dazu; ist sie im gestagten Teststand noch nicht enthalten, zieht der Test-Autor sie nach.
- **Form von ID und Hash:** `isId('0123456789abcdef0123456789abcdef\n')`, `isSha256Hex('<63 Zeichen>\n')` und je ein Wert mit U+0660 statt einer Ziffer sind `false` (`storage_format_v1_test.dart`); über `StorageCrypto` enden dieselben Werte als `ArgumentError` (`storage_crypto_preconditions_test.dart`: (b2)/(b3) für die IDs, (b4) für den Hash).
- **Standardquelle:** Ein Rundlauf mit `StorageCrypto()` (ohne `random`) belegt, dass die Standardquelle verdrahtet ist; `StorageRandom.secure().nextBytes(n).length == n` für mehrere n (u. a. 0, 8, 12, 32). Dazu eine Verhaltensprüfung: Zwei Aufrufe `StorageRandom.secure().nextBytes(32)` liefern verschiedene Werte, und keiner besteht nur aus Nullbytes; zwei `StorageCrypto().sealManifest(...)` mit gleichen Eingaben unterscheiden sich in den Bytes 12..20 (Präfix), 28..40 (Umhüllungs-Nonce) und 40..88 (umhüllter MDEK). Die Falsch-Rot-Wahrscheinlichkeit bei echtem Zufall gilt je Feld: ≈ 2^-256 für den Vergleich zweier 32-Byte-Ziehungen (gleich bzw. alle null) und für den umhüllten MDEK, ≈ 2^-96 für die Umhüllungs-Nonce (12 Byte), ≈ 2^-64 für das Präfix (8 Byte); den Vergleich der beiden `sealManifest` bestimmt das kürzeste Feld (mindestens ≈ 2^-64).
- **Linearitätsfälle `normalizeV1`:** je ≥ 10^6 UTF-16-Einheiten: `'. ' * 500000 + 'x'` → `'x'` (Schritt 3 trägt den Rand aus Punkten und Leerraum ab), `'a' * 1000000` → `'a' * 100` (Schritt 4), dazu ein Fall für Schritt 2 mit 10^6 Zeichen der Liste; erwartet wird jeweils das Ergebnis nach den Regeln (höchstens 100 Einheiten, Fixpunkt). Keine Zeitschranke im Test (STD-TEST-04). Begründung der Größe: Eine quadratische Umsetzung bräuchte rund 5·10^11 Zeichenkopien und fiele sicher durch das Standard-Timeout, die lineare braucht Millisekunden.
- **AC-009:** Zusätzlich zum Fall „Version `0x02` (5 Byte)“ (nicht statt seiner) prüft ein Fall „Version `0x02` bei 27 Byte → `unsupportedVersion`“. Er belegt die Reihenfolge Version (Schritt 2) vor Mindestlänge (Schritt 3). Die frühere Dublette (`asciiBytes('FNX1', [2])` zweimal) ist entfernt; jeder Fall steht genau einmal in der Tabelle.
- **AC-019, Generator:** Bausteine werden gezogen, bis die Zielzahl an UTF-16-Einheiten erreicht oder überschritten ist. Prüfungen: `normalizeV1(r) == r`, `r.length <= 100`, JSON- und UTF-8-Rundlauf, keine Zeichen der Liste (dieselbe Zeichenklasse wie im Code, als Testliteral), keine einzelnen Surrogate, `r.trim() == r`, `!r.startsWith('.')`.
- **AC-032 (F-1):**
  - ein Aufwärmlauf, dann 5 gemessene Läufe je Richtung mit `Stopwatch`;
  - gemessen wird nur der Aufruf von `sealContent` bzw. `openContent`; die Vergleiche (`sameBytes`, Länge) und `sha256Hex` des Ergebnisses liegen außerhalb der Stoppuhr;
  - ausgegeben werden alle Werte, Median und Maximum mit `stdout.writeln` aus `dart:io` (Datei `@TestOn('vm')`), **ohne Lint-Unterdrückung** (kein `// ignore: avoid_print`, STD-CODE-03);
  - bewertet wird das Maximum gegen das Budget (≤ 500 ms bzw. ≤ 1 000 ms), ohne Schranke im Test;
  - `timeout: Timeout(Duration(minutes: 3))`, ebenso an AC-034 und am 16-MiB-Fall von AC-033;
  - **Testbericht:** Die Werte stammen aus einem Einzellauf nur dieser Datei (`flutter test test/data/storage/storage_crypto_benchmark_test.dart`), nicht aus der ganzen Suite, damit keine parallelen Tests die Messung stören. Der Bericht nennt Rechner (Modell, CPU, Arbeitsspeicher, Betriebssystem) und Modus (JIT, VM von `flutter test`). Die Dauer des 16-MiB-Falls aus AC-033 kann zusätzlich berichtet werden (optional, ohne Bewertung).

### Architekturtest (AC-022, AC-023) im Einzelnen

- Dateien: rekursiv `*.dart` unter `lib/…` ohne `/l10n/gen/`, sortiert, Pfade über `posix()` aus `test/support/text_norm.dart`. Fehlt ein Ordner, ist die Liste leer; das meldet die Positivprobe (g).
- Direktiven: Zeilen, die nach `trim()` mit `import `, `export ` oder `part ` beginnen. `export` und `part` zählen mit, damit die Ortsregel nicht über ein Re-Export oder eine Teildatei umgangen wird.
- Regeln:
  - (a) Direktiven mit `package:webcrypto/` nur in `lib/data/storage/storage_crypto.dart` (Liste der Fundorte gleich genau dieser Datei, zugleich Positivprobe). **Zusätzlich** enthält der kommentarfreie Text (`stripComments`) keiner `lib/`-Datei außer `storage_crypto.dart` die Zeichenfolge `package:webcrypto`. Das erfasst mehrzeilige bedingte Importe (`import 'a.dart'` / `if (dart.library.js_interop) 'package:webcrypto/…'`), bei denen der Paketname nicht auf der Zeile mit `import` steht.
  - (b) `package:boring` kommt im ganzen Text keiner Datei unter `lib/` vor (auch nicht in Kommentaren).
  - (c) `lib/features` und `lib/ui` ohne `package:webcrypto`, `package:crypto/` und `/data/storage/` in Direktiven.
  - (d) `lib/domain/storage` ohne die sieben Zeichenfolgen aus AC-022 (d) in Direktiven.
  - (e) `lib/data/storage` ohne `package:flutter/` und `package:cryptography` in Direktiven. Dazu im kommentarfreien Text die Bezeichner `AesCbcSecretKey`, `AesCtrSecretKey`, `fillRandomBytes` (je `\b…\b`) und das Muster `\bRandom\s*(\(|\.\s*new\b)`: Zufall nur über `Random.secure()`, nie `Random()`, `Random(seed)`, `Random ()` oder `Random.new`. `Random.secure()`, `StorageRandom(` und `_SecureStorageRandom(` treffen das Muster nicht (nach `Random` folgt `.secure` bzw. vor `Random` steht kein Wortanfang).
  - (f) `lib/app`, `lib/features` und `lib/ui` ohne `domain/storage/` und `data/storage/` in Direktiven.
  - (g) Beide Ordner existieren und enthalten je mindestens eine `*.dart`; `storage_crypto.dart` existiert.
- **Zerlegung des Lexers (STD-CODE-04):** Beide Scanner sind in kleine, einzweckige Funktionen zerlegt; jede hat eine kognitive Komplexität ≤ 15. Die öffentlichen Einstiege `stripComments(String)` und `shiftFindings(String)` bleiben mit unverändertem Verhalten (der Selbsttest unten sichert das ab):
  - `stripComments` delegiert an die private Klasse `_CommentStripper`, die den Rahmen-Stack hält und je Zustand eine kleine Methode hat (Code-Zeichen, Zeilenkommentar, Blockkommentar, Zeichenkette, Escape, Interpolation öffnen/schließen).
  - `shiftFindings` setzt sich zusammen aus `_scanLess` (Behandlung von `<`: `<<`/`<<=` melden, Typargument öffnen), `_scanGreater` (Folge von `>` gegen offene Typargumente, `=>` überspringen) und `_int64Findings` (Regex für die 64-Bit-Zugriffe).
- **Kommentarfilter `stripComments(String)`** (Lexer, Entscheidung zu AC-023):
  - Ein Stack von Rahmen: Code-Rahmen (mit Zähler der geschweiften Klammern) und Zeichenketten-Rahmen (Begrenzer `'`, `"`, `'''`, `"""`, roh mit `r`).
  - In Code entfernt er `//`, `///` bis zum Zeilenende und `/* … */`, auch verschachtelt; Zeilenumbrüche bleiben erhalten (Zeilennummern in der Meldung).
  - In Zeichenketten verarbeitet er Escapes (nicht roh) und öffnet bei `${` einen neuen Code-Rahmen; das zugehörige `}` (Klammertiefe 0) schließt ihn. Zeichenketten innerhalb von Interpolationen werden damit korrekt verfolgt.
  - Zeichenketten bleiben unverändert im Ergebnis und werden mitgeprüft (konservativ: `'a >> b'` wird gemeldet).
- **Verbotsmuster `shiftFindings(String)`** (auf den Text ohne Kommentare, Scanner statt Regex für die Verschiebungen):
  - `<<` und `<<=` werden immer gemeldet (ein Typargument beginnt nie mit `<`).
  - Ein `<` direkt vor einem Bezeichneranfang oder vor `(` (Record-Typ, z. B. `List<(int, String)>`) öffnet ein Typargument und erhöht den Zähler.
  - Eine Folge von n ≥ 2 `>` (auch mit folgendem `=`) wird gemeldet, wenn weniger als n Typargumente offen sind; sonst schließt sie n offene. Ein einzelnes `>` schließt eines. Das `>` von `=>` zählt nicht.
  - `;`, `{` und `}` setzen den Zähler auf 0.
  - Damit wird `x>>(y)` gemeldet, `Map<String, List<int>>()` aber nicht.
  - 64-Bit (`_int64Findings`): Regex `\b(get|set)U?[Ii]nt64\b` und `\bU?[Ii]nt64List\b`.
- **Selbsttest:**
  - meldet alle zehn Positivbeispiele aus AC-023 mit genau dem erwarteten Operator;
  - meldet weitere Fundstellen: Verschiebung in Klammerausdruck, in einem Listenliteral mit Typargument, nach einer Kaskade, `x>>(y)`, in einer Interpolation (`'${len >> 8}'`), in einer Zeichenkette, Code nach einer Zeichenkette mit `//`, `getInt64`, `setInt64`, `Uint64List`, `Int64List`;
  - meldet keines der acht Negativbeispiele aus AC-023 und keine weiteren Typargumente und Vergleiche (verschachtelt, nullbar, Konstruktoraufruf `Map<String, List<int>>()`, über Zeilen, Record-Typen mit `<(`, `a < b && c > d`);
  - lässt Kommentare fallen (`// a << 1`, `/* x >> 32 */`, `/// len >>> 1`, geschachtelte Blockkommentare, Kommentar nach einer Zeichenkette mit `//`);
  - prüft, dass der Filter Code und Zeichenketten (auch roh und dreifach) zeichengleich lässt;
  - Regel (e): meldet `Random()`, `Random(1)`, `Random ()` und `Random.new`, nicht aber `Random.secure()`, `StorageRandom.secure()`, `_SecureStorageRandom()`, `QueueStorageRandom(values)`, `_SecureRandom()` und `StorageRandom random`.
- **Grenzen (bewusst, beide im Testkopf kommentiert):** Geprüft wird nur der statische Quelltext. Zur Laufzeit zusammengesetzte Bezeichner oder Importpfade fallen nicht auf. Außerdem heben Vergleiche mit `<` direkt vor einem Bezeichner ohne Leerraum, die in derselben Anweisung vor einem `>>` stehen (z. B. `f(a<b, c<d>>e)`), die Meldung auf; `dart format` setzt Leerraum um binäre Operatoren, dann öffnet `<` kein Typargument. Ausgleich: Formatierung und Review.

## Dokumentationsplan

Reihenfolge der Umsetzung:
- **P1:** alle Tests rot gegen leere Stubs bzw. fehlende Dateien (STD-TEST-02).
- **P2:** Domäne.
- **P3:** `storage_crypto.dart`.
- **P4:** Architektur-, Benchmark- und Isolat-Tests grün, `flutter analyze`.
- **P5:** Doku.
- **P6:** Nachweise durch den Tester.

`test/store/docs_consistency_test.dart` und `storage_format_docs_test.dart` sind bis P5 erwartet rot (außer den AC-001-Fällen, die mit dem vorbereiteten `pubspec.*` schon grün sein können).

Jeder Punkt unten nennt die Zeichenfolgen, die `storage_format_docs_test.dart` erwartet. Ein exakt umgesetzter Plan macht den Test grün.

1. **Dart-Doc (STD-DOC-01)** für jedes öffentliche Symbol der fünf neuen Dateien: Zweck, Parameter, Rückgabe, `Throws`.
   - Bei `sealContent` und `sealManifest`: Schlüssel 32 Byte, Epoche 1 bis 2 147 483 647, Manifest ≤ 16 777 216 Byte, Inhalt ≤ 2^40 Byte, Lebensdauer der Puffer; Fehler kommen über das Future.
   - Bei `sealContent` zusätzlich: „Den DEK je Blob frisch erzeugen und nicht für mehrere Inhalte wiederverwenden: Die Nonce besteht aus einem 8-Byte-Zufallspräfix und dem Blockzähler.“
   - Bei `sealManifest` zusätzlich: vor 2^32 Versiegelungen je Bereichsschlüssel neue Epoche (Zufalls-Nonce der Umhüllung).
   - Bei `openContent` und `openManifest`: Prüfreihenfolge, Fehlerarten, Form von `expectedSha256`, `keyFor`-Vertrag, beliebige Sicht als `file`.
   - Bei `openContent` zusätzlich: „Die Bindung an `expectedSha256` (SA-9) gilt nur, solange `file` bis zum Abschluss des Futures unverändert bleibt.“
   - Bei `openManifest` zusätzlich: Ein älteres gültiges Manifest derselben Epoche wird nicht erkannt; die Abwehr von Replays (`rev`) liegt beim Aufrufer (ab PR 2).
   - Bei `StorageRandom`: Reihenfolge der Ziehungen; „Eigene Implementierungen übergeben nur Tests, Produktivcode nutzt `StorageRandom.secure()`.“
   - Beim Konstruktor `StorageCrypto`: „`random` übergeben nur Tests; ohne Angabe gilt `StorageRandom.secure()`.“
   - Bei `FnxFormat.checkHeader`: Vorbedingung `kind: manifest` nur mit `ManifestArea` (`ArgumentError`).
   - Kommentare erklären das Warum, etwa die dart2js-Fallen. Der Kommentarfilter macht sie für AC-023 unschädlich (STD-DOC-05).
2. **`pubspec.yaml`, Kommentar zu `webcrypto` (AC-001): erledigt durch den Orchestrator.**
   - Im vorbereiteten Stand steht direkt über `  webcrypto: 0.6.4` die Zeile
     `  # AES-256-GCM des Familienspeichers (#715, E-74): nativ BoringSSL (Paket boring, Native Asset), im Browser WebCrypto; Apache-2.0.`
   - Sie erfüllt den AC-001-Test (`Apache-2.0`, `#715`, `AES-256-GCM` in den Kommentarzeilen direkt davor). Kommentare ändern das Lock nicht, `flutter pub get` ist nicht nötig.
   - `pubspec.*` staged der Orchestrator nach der Freigabe zur Implementierung (vor der Freigabe lässt das Gate nur Tests zu). Der Implementierer ändert `pubspec.*` nicht (A-01).
3. **`docs/ABHAENGIGKEITEN.md` (AC-002, F5-7, Festlegung 1, A-06), P5.** Spalten wie vorhanden: Paket, Art, Version, Veröffentlicht, Lizenz, Pub-Punkte, Hinweis (Hinweis ist die letzte Spalte).
   - Zeile `webcrypto` alphabetisch unter den direkten: `| \`webcrypto\` | direct main | 0.6.4 | 2026-12-10 | apache-2.0 | — | AES-256-GCM des Familienspeichers (#715, E-74); Nachweis STD-SEC-09 in E-74; Pub-Punkte nicht geprüft |`.
   - Transitiv neu (Art `transitive`):
     - `boring` 0.6.0 `bsd-3-clause`, Hinweis „BoringSSL als Native Asset (Build-Hook, Modus fetch, F16) …“;
     - `native_toolchain_cmake` 0.3.4 `apache-2.0`, Hinweis „nur beim Bau aus Quellen (buildMode: checkout) …“;
     - `change_case` 2.2.0 `mit`, Hinweis „nicht aktiv gepflegt, nur Build-Hook über `native_toolchain_cmake`, F17, E-74“.
     - Je mit „Pub-Punkte nicht geprüft“ und Datum aus dem Pub-Cache, sonst `—`.
   - `code_assets` 2.2.0, `native_toolchain_c` 0.19.6, `objective_c` 9.6.4 (Art `transitive`):
     - Datum aus `~/.pub-cache/hosted/pub.dev/.cache/*-versions.json`, sonst `—`; nicht das alte Datum (`2026-06-01`, `2026-06-29`, `2026-07-27`);
     - Pub-Punkte `—`, Lizenz bleibt `bsd-3-clause`;
     - Hinweis ohne veraltetes „neuer: …“, z. B. „angehoben mit #715 (F5-3), Pub-Punkte nicht geprüft“.
   - Die Zeile, die mit `Stand:` beginnt, um „… Zeilen zu #715 (`webcrypto`, `boring`, `native_toolchain_cmake`, `change_case`, `code_assets`, `native_toolchain_c`, `objective_c`) am 2026-12-13 von Hand nach `pubspec.lock` nachgezogen.“ ergänzen.
4. **FS `docs/NEXTCLOUD_FAMILIENSPEICHER.md` (AC-025), P5:**
   - `### 5.6 Format v1` genau einmal, nach 5.5 (vor `## 6.`), Unterabschnitte mit `####`, damit der Test den Abschnitt bis zur nächsten Überschrift `### `/`## ` schneidet:
     - 4.1 Kennungen;
     - 4.2 Kopf (Tabelle);
     - 4.3 Blöcke, Nonce, AAD, Hash;
     - 4.4 Lesen, mit Fehlerabbildung nach Festlegung 2 statt „jede andere Ausnahme wird `damaged`“, Text `OperationError` → `authFailed`, `FormatException` → `damaged`, Umgebungsfehler nach oben; alle neun Fehlerarten `notFnx`, `damaged`, `unsupportedVersion`, `wrongKind`, `wrongArea`, `tooLarge`, `hashMismatch`, `authFailed`, `unknownEpoch` wörtlich;
     - 4.5 Strukturregeln, Zahlregel, Anzeigeregeln;
     - 4.6 Operationen und Writer mit den Festlegungen 1 bis 3 der Iteration 4;
     - 4.7 Abweichungen, mit Hinweis „Punkt 9 gilt nur für Verschärfungen“;
     - „Umsetzungsregeln“: dart2js nach Festlegung 3; nur `32-Byte`-Schlüssel (Schreibweise mit Bindestrich, z. B. „nur 32-Byte-Schlüssel“); Vorbedingungen beim Versiegeln (Epoche 1 bis 2 147 483 647, Manifest ≤ 16 777 216 Byte, Inhalt ≤ 2^40 Byte); Bibliothek `webcrypto` 0.6.4 (BoringSSL nativ, WebCrypto im Browser); DEK je Blob frisch, nie wiederverwendet; **„Vor 2^32 Manifest-Versiegelungen je Bereichsschlüssel ist eine neue Epoche fällig (Zufalls-Nonce der Umhüllung).“**
     - „Testvektoren“: Tabelle V in genau der Schreibweise der Anforderung: die drei IDs (`00112233445566778899aabbccddeeff`, `0123456789abcdef0123456789abcdef`, `ffeeddccbbaa99887766554433221100`), „Bytes `00` bis `1f`“, „`a0` bis `a7`“, „`40` bis `5f`“, „`b0` bis `bb`“, „`c0` bis `df`“, „`d0` bis `d7`“, „65 541 Byte, Byte i = `i mod 251`“, `{"v":1}`; alle Erwartungswerte aus AC-006 zeichengleich (Hex des leeren Inhalts, Hex von „FamilyNexus“, **Länge des Zwei-Block-Inhalts 65 601 Byte**, SHA-256 des Zwei-Block-Inhalts, Hex und SHA-256 des Manifests) und das Ergebnis von Testfall 16 (`522dc1f0…d551b` vollständig), jede SHA-256 vollständig. Die Werte stimmen mit `test/fixtures/storage/storage_vectors.dart` überein; der Test liest sie von dort.
     - **Schreibweise der Werte:** Der Test (`_flat`) ersetzt zuerst jede Folge von Leerraum (Leerzeichen, Zeilenumbruch, Tabulator, geschütztes und schmales Leerzeichen) durch ein einzelnes Leerzeichen und entfernt danach Tausendertrenner zwischen Zifferngruppen (`65 541` = `65541`, `65 601` = `65601`, `2 147 483 647` = `2147483647`, `16 777 216` = `16777216`). Hex-Werte und SHA-256 werden deshalb **nicht umbrochen und nicht gruppiert**: jeder Wert steht vollständig in einem Codeabschnitt auf einer Zeile (eine Tabellenzelle oder ein eigener Codeblock je Wert); ein Umbruch würde zu einem Leerzeichen im Wert, und der Vergleich schlüge fehl.
     - Dazu ein Satz nach F-4: „§5.1 (Zusatzdaten) und §5.2 (Kopf) werden mit dem zweiten Teil von S1 an diesen Abschnitt angeglichen; bis dahin gilt 5.6.“
   - §5.1, Punkt „Algorithmen“ (FS:111-114, Q-02), bleibt **ein** Aufzählungspunkt, der mit `- **Algorithmen` beginnt, Folgezeilen mit zwei Leerzeichen eingerückt:
     - „(Vorschlag)“ entfällt (F-4), der Punkt beginnt also mit `- **Algorithmen:**`.
     - „AES-256-GCM für Manifest und Inhalte; …“ bleibt (der Test verlangt `AES-256-GCM`).
     - Der Satz „Die Bibliothek wird in `ABHAENGIGKEITEN.md` geprüft …“ wird ersetzt durch „Bibliothek: `webcrypto` 0.6.4, nativ BoringSSL, im Browser WebCrypto (Nachweis E-74, Format 5.6).“
     - „`vodozemac` bietet keine allgemeine Datei-AEAD“ bleibt.
     - Alle übrigen Aussagen von §5.1 und die übrigen FS-Abschnitte bleiben unverändert.
   - Test: Überschrift genau einmal, jede Eingabe aus V und jeder Erwartungswert wörtlich (aus `storage_vectors.dart`), dazu `65601`, neun Fehlerarten, `OperationError`, `webcrypto`, `0.6.4`, `32-Byte`, `2147483647`, `16777216`; im Punkt „Algorithmen“ `webcrypto`, `BoringSSL`, `WebCrypto`, `AES-256-GCM` vorhanden, „wird in `ABHAENGIGKEITEN.md` geprüft“ und „(Vorschlag)“ nicht vorhanden.
5. **E-74-Nachtrag `docs/ENTSCHEIDUNGEN.md` (AC-026), P5:**
   - Ein Punkt `- **Nachtrag 13.12.2026 (#715, S1 PR 1):** …` am Ende des E-74-Abschnitts, vor `## E-75`.
   - Erster Satz: „Mit PR 1 sind nur das Format v1 und `StorageCrypto` im Code; nichts ist verdrahtet, nichts sichtbar.“
   - Danach die Punkte 1 bis 11 aus AC-026, Quellen:
     - 1 → F5-2 (Bibliothek `webcrypto` 0.6.4, BoringSSL, Nachweis STD-SEC-09);
     - 2 → Festlegung 1 + F17 (`boring`, `native_toolchain_cmake`, `change_case`; dart-lang/tools#2980, #2981);
     - 3 → Festlegung 4 (Unterschied zu E-50, E-52, E-54);
     - 4 → FS 5.6, 4.7, L1/L2;
     - 5 → Fassung 4, 4.5/4.6;
     - 6 → Festlegung 3 + F5-4;
     - 7 → F5-5 (Build-Modus `fetch`, Ausweg `checkout`);
     - 8 → F5-5 Punkt 7/8 + Festlegung 7 (Plattform-Pflichtschritt, Exportvermerk #684);
     - 9 → „`StorageFlags.enabled = false` kommt mit PR 2“ + Freigabe-Bedingung nach Ersetzungstabelle 5.7;
     - 10 → Verworfen-Liste aus AC-026 Punkt 10;
     - 11 → Bestätigung F13 bis F17 mit den fünf Inhalten (F13, F14, F15, F16, F17 je wörtlich).
   - Zusätzlich ein Unterpunkt „Benannte Abweichungen (Bestätigung durch den Herausgeber erbeten)“ mit zwei Sätzen:
     - „`FnxException` führt keine Ursache (`cause`) mit (STD-CODE-06); Grund STD-SEC-10, die Originalausnahme der Bibliothek trägt keine Information für den Aufrufer und könnte beim Protokollieren Interna weitergeben.“
     - „`sealContent`, `openContent`, `sealManifest` und `FnxFormat.manifestHeaderStart` haben mehr als 4 Parameter (STD-CODE-04); sie sind benannte Pflichtparameter, das Dart-Gegenstück zum Objektparameter, ein eigener Kontexttyp folgt bei Bedarf mit PR 2.“
   - Diese Bitte um Bestätigung betrifft nur die zwei Abweichungen. Der Vermerk „Bestätigung durch den Herausgeber bei der Freigabe offen“ (bezogen auf F13 bis F17) steht weiterhin **nicht** im Nachtrag (AC-026); F13 bis F17 sind bestätigt.
   - Überschrift Zeile 472 zeichengleich (Q-07).
   - Der Test prüft im Abschnitt E-74: `webcrypto`, `0.6.4`, `boring`, `native_toolchain_cmake`, `change_case`, `fetch`, `checkout`, `STD-SEC-09`, `BoringSSL`, `#684`, `F13` bis `F17`, `13.12.2026`, `#715`, und die Überschrift als Literal.
6. **`docs/ARCHITEKTUR.md` (AC-027), P5:**
   - Im Baum unter `domain/` (nach Zeile 12, vor `data/`) eine eingerückte Zeile
     `    storage/           Format v1 des Familienspeichers (#715): FnxFormat, StorageFormatV1, StorageNames, StorageArea`.
   - Unter `data/` (nach `platform/`) eine Zeile
     `    storage/           StorageCrypto (AES-256-GCM, Format v1, #715)`.
   - In „Sicherheitsgrundlagen“ ein Punkt mit genau diesen Bestandteilen:
     „Familienspeicher (#715): Format v1 in `lib/domain/storage/` (reines Dart), `package:webcrypto` (AES-256-GCM; nativ BoringSSL, im Browser WebCrypto) nur in `lib/data/storage/storage_crypto.dart`, geprüft von `test/architecture_storage_test.dart`; `app`, `features` und `ui` importieren die Speicherschicht nicht (S1 nicht verdrahtet).“
   - Damit entstehen `domain/storage/` (aus `lib/domain/storage/`) und `data/storage/` (aus `lib/data/storage/storage_crypto.dart`) als Zeichenfolgen, dazu `FnxFormat`, `StorageFormatV1`, `StorageNames`, `StorageCrypto`, `package:webcrypto`, `lib/data/storage/storage_crypto.dart` und `test/architecture_storage_test.dart`. Die Baumzeilen allein enthalten `domain/storage/` nicht, darum ist der Satz verbindlich.
   - Die Migrationszeile, die `Sql…Store`-Namen und der Abschnitt „Kontakte und Gruppen“ bleiben unberührt (Bestandstest #657).
7. **`README.md` „Requirements“ (AC-028, D-2), P5:** eine neue Tabellenzeile auf Englisch im Abschnitt `## Requirements`.
   - Spalte 1: „`webcrypto` (BoringSSL native assets): network access to the GitHub releases of dart-lang/tools on the first build (prebuilt BoringSSL, verified by checksum); glibc ≥ 2.34 on Linux hosts; optional C toolchain for tree-shaking in release builds; no prebuilt library for Windows ARM64“.
   - Spalte 2: „Every build, including `flutter test` (family storage encryption, #715)“.
   - Erwartete Zeichenfolgen: `webcrypto`, `2.34`, `ARM64`, `dart-lang/tools`.
   - Die Bestandsbegriffe der README-Tests bleiben unberührt.
8. **Codetestplan `User E2E Test/Codetestplan_Offene_Issues.md` (AC-029, D-1), P5:**
   - Genau eine Zeile in Gruppe A nach `#744`, beginnend mit `| #715 Familienspeicher S1, PR 1 von 2 (Format v1, StorageCrypto) |`; keine weitere Zeile beginnt mit `| #715`.
   - Code-Test: alle Testdateien aus der Tabelle „Testdateien (neu)“ (drei Fixture-Dateien, Generator, acht Testdateien unter `test/domain/storage` und `test/data/storage`, Architektur- und Doku-Test), dazu die Chrome-Befehle `flutter test --platform chrome test/domain/storage/fnx_format_test.dart test/domain/storage/storage_format_v1_test.dart test/data/storage/storage_crypto_vectors_test.dart` und derselbe mit `--wasm`.
   - Lücke: Teile von PR 2 (S1-AC2, AC3, AC4, AC6, AC9 bis AC12, Codec- und Anzeigeteile von S1-AC8, Fake), Replay derselben Epoche (R14, Abwehr in PR 2). Nicht ausführbar: Firefox, Safari, Release-Build im Browser (dart2js `-O4`), Geräte, WebCrypto ohne sicheren Kontext, fehlendes Native Asset, `FormatException`, `sealContent` mit Klartext über 2^40 Byte (die Grenze selbst ist über `FnxFormat.contentHeader` getestet); AC-031 (`gen_vectors.mjs`) und der dart2js-Lauf `-O4` werden außerhalb der Sitzung belegt.
   - Plattform-Pflichtschritt: Verweis auf den Checklistenpunkt.
   - Die Zeile, die mit `Stand:` beginnt, vorn um „2026-12-13 (Eintrag #715), “ ergänzen.
   - Erwartete Zeichenfolgen in der Zeile: `--platform chrome`, `--wasm`, `storage_crypto_vectors_test.dart`, `fnx_format_test.dart`, `storage_format_v1_test.dart`, `Firefox`, `Safari`; in der Stand-Zeile `2026-12-13` und `#715`. Die Ergänzungen zu Lücke und „Nicht ausführbar“ stehen in derselben Zeile und enthalten kein `|`; sie ändern an diesen Erwartungen nichts.
9. **Checkliste `User E2E Test/Checkliste_Geraetenachtests.md` (AC-030, D-1), P5:**
   - Ein neuer Abschnitt `## Release-Build je Plattform (Native Asset BoringSSL)` vor `## Browser (Web)`, darin genau ein Punkt, der mit `- [ ] **#715 …**` beginnt; Fortsetzungszeilen sind mit mindestens zwei Leerzeichen eingerückt (der Test fügt sie an), keine Leerzeile innerhalb des Punkts. Bestandteile:
     - Fälligkeit: erster Release-Build nach PR 1, also `1.3.0`;
     - je Plattform `Release-Build` und Start der App (Android, iOS, macOS, Linux, Windows; Web ohne Native Asset, `flutter build web --release` mit Hooks);
     - Prüfpunkt `bssl_dart` im Paket (`lib/<abi>/libbssl_dart.so` in APK und AAB, `Frameworks/` bei iOS und macOS, DLL unter Windows, Bundle unter Linux), erwartet: keines;
     - Folge: Exportvermerk `#684`;
     - Grenze: nur Build, Paketierung und Signatur, nicht das Laden;
     - Vormerkung für die Freigabe des Schalters: Vektoren in Chrome-Release (`-O4`), `Firefox`, `Safari`, Geräte.
   - Kein anderer offener Punkt mit `#715` nennt `bssl_dart`.
10. **PR-Text (AC-026, Orchestrator):** `Refs #715`, `Refs #120`, STD-SEC-09-Nachweis für `webcrypto` und die drei neuen transitiven Pakete (Festlegung 1), Bestätigung F13 bis F17 mit denselben Inhalten wie Punkt 11, benannte Abweichungen D-1 bis D-4, dazu unter der Überschrift **„Benannte Abweichungen – Bestätigung durch den Herausgeber erbeten“**: „kein `cause` in `FnxException`“ (STD-CODE-06, Begründung STD-SEC-10) und „mehr als 4 Parameter als benannte Pflichtparameter“ (STD-CODE-04, Funktionen wie in Punkt 5); Liste „nicht getestet“; Restrisiken R14 (Replay derselben Epoche, Abwehr in PR 2); Vormerkung für PR 2: Protokollierung von `hashMismatch`, `authFailed` und `unknownEpoch` (nur Fehlerart); Benchmarkwerte AC-032 aus dem Einzellauf mit Rechner und Modus (JIT).
11. **Kein CHANGELOG, kein `docs/adr/`**: beide gibt es im Repository nicht, die Entscheidung steht als E-74-Nachtrag (STD-DOC-03/04 sinngemäß). Commit nach Conventional Commits, `feat(storage): …`, durch den Orchestrator nach dem Code-Gate.

## Risiken

| Nr. | Risiko | Gegenmaßnahme |
|---|---|---|
| R1 | Format schwer rückholbar (E-74) | Version- und reserviertes Byte, Vektoren gegen Node/OpenSSL (AC-006, AC-031), Testfall 16, drei Plattformläufe; vor der Freigabe des Schalters gibt es keinen Altbestand |
| R2 | Junge Bibliothek (0.6.4 seit 10.12.2026) | exakter Pin, Vektoren als Regressionsschutz; ein Update ist ein eigener PR mit denselben Vektoren (F5-9, 2) |
| R3 | dart2js-Fallen in eigenem Code (Verschiebungen, 64-Bit-Zugriffe, Bitoperatoren > 2^32, Überlauf beim Längenfeld) | Verbotsmuster mit Selbsttest (AC-023), `readPlainLength` mit Grenze für `hi`, Literale, Grenzfälle ab 2^32 im DDC-Lauf (AC-005, AC-021); Bitoperatoren nur auf Bytes (Review); empfohlener dart2js-Lauf `-O4` außerhalb des Repositorys (hier nicht ausführbar) |
| R4 | Lexer im Architekturtest zu grob (falsch rot, z. B. bei ungewöhnlichen Typargumenten) oder zu weit (Lücke) | Scanner mit Interpolations-Stack und Zählung offener Typargumente (auch `<(`), in kleine Funktionen zerlegt (`_CommentStripper`, `_scanLess`, `_scanGreater`, `_int64Findings`; Komplexität ≤ 15); Selbsttest mit allen Beispielen aus AC-023, `x>>(y)`, Interpolation, Zeichenkette, Record-Typen und Kommentaren; dokumentierte Grenze: nur statischer Quelltext (zur Laufzeit zusammengesetzte Bezeichner fallen nicht auf) und unformatierte Vergleiche `a<b` vor `>>` in derselben Anweisung; `dart format` und Review |
| R5 | Fehlerabbildung verschluckt Umgebungsfehler oder deutet eigene Fehler um | `on OperationError`/`on FormatException` nur in `_decrypt` um `decryptBytes`; sonst kein `catch`; Review; Umgebungsfehler bleiben **nicht getestet** (TB4) |
| R6 | Build-Hook braucht Netz beim ersten Build (A-02), glibc ≥ 2.34, Windows nur x64 | CI auf fünf Plattformen im Debug-Build, README-Zeile, Plattform-Pflichtschritt; Ausweg `checkout` nur mit Governance-Änderung (F5-9, 18, 20) |
| R7 | Kommentar in `pubspec.yaml` (A-01) | erledigt: Der Orchestrator hat die Zeile im vorbereiteten Stand gesetzt und staged `pubspec.*` nach der Freigabe; der Implementierer ändert `pubspec.*` nicht |
| R8 | Speicherspitze im 16-MiB-Test (rund 48 MiB) und Dauer der ganzen Suite (13 bis 15 min) | eigener VM-Test ohne Chrome-Pflicht; Benchmark nur 8 MiB × 6 Läufe; `sameBytes` statt Deep-Matcher, Timeout 3 min an den großen Fällen; ganze Suite abgekoppelt laufen lassen |
| R9 | Doku-Tests zu starr (Brüche bei späteren Textänderungen) | Prüfung von Begriffen und Abschnittsgrenzen statt ganzer Sätze; Literale nur, wo die AC sie verlangen (E-74-Überschrift, Vektorwerte); Vektorwerte aus `storage_vectors.dart` importiert (eine Quelle) |
| R10 | Festes Datum 2026-12-13 in Doku und Tests (F-6) | bewusst festgehalten als Stand der Daten (Lock, Entscheidungen), nicht als Commit-Datum; bleibt auch bei späterem Commit gültig |
| R11 | Die Ersetzung der Schleife in `normalizeV1` weicht von der wörtlichen Fassung ab | Gleichwertigkeit oben begründet; AC-018 (`'. .x'`, `'..'`) und die Eigenschaften aus AC-019 (`trim`-Fixpunkt) prüfen sie; Zusammenbau mit `StringBuffer`/`String.fromCharCodes` hält O(m); Linearitätsfälle mit je ≥ 10^6 Einheiten (quadratisch rund 5·10^11 Kopien, sicher im Timeout) |
| R12 | Synchrones Rechnen blockiert das Isolat bei großen Inhalten | nicht verdrahtet in PR 1; `Isolate.run` ab S2 (AC-034 belegt die Fähigkeit) |
| R13 | Nonce-Wiederholung durch Fehlgebrauch (DEK für mehrere Inhalte; sehr viele Manifest-Versiegelungen unter einem Bereichsschlüssel) | Vertrag im Dart-Doc von `sealContent`/`sealManifest` und in FS 5.6 „Umsetzungsregeln“ (DEK je Blob frisch; neue Epoche vor 2^32 Versiegelungen); Umsetzung der Erzeugung und Rotation in PR 2 |
| R14 | Replay: Ein älteres, gültiges Manifest derselben Epoche (gleicher Bereichsschlüssel, gleicher Kontext C) öffnet in PR 1 fehlerfrei; ein Angreifer mit Schreibzugriff auf Nextcloud könnte einen früheren Stand zurückspielen | In PR 1 nicht verdrahtet, keine Nutzerdaten. Abwehr in PR 2 über `ManifestGuard` und das Feld `rev` (monoton, nicht kleiner als der zuletzt gesehene Stand). Vermerkt im Dart-Doc von `openManifest`, im PR-Text (Restrisiko) und als Vorbedingung für die Freigabe des Schalters |

**Nicht getestet (im Bericht so zu führen):**
- WebCrypto ohne sicheren Kontext;
- fehlendes Native Asset;
- `FormatException` aus `webcrypto`;
- `sealContent` mit tatsächlich mehr als 2^40 Byte Klartext (nicht ausführbar; die Grenze 2^40 selbst ist über `FnxFormat.contentHeader` in O(1) direkt getestet, AC-005/AC-033);
- Replay eines älteren Manifests derselben Epoche (in PR 1 nicht abgewehrt, R14);
- Firefox und Safari;
- Release-Builds und Start auf den Geräten;
- Pub-Punkte;
- AC-031 und der dart2js-Lauf: in dieser Sitzung nicht ausführbar, sie werden außerhalb belegt.

**Nicht ausgeführte Werkzeuge (Testbericht im Code-Gate):** semgrep ist lokal nicht installiert (`command not found`). Der Testbericht führt den Lauf als „nicht ausgeführt (Werkzeug fehlt)“, zusammen mit der Durchsicht von Hand (OWASP-Katalog über `lib/domain/storage`, `lib/data/storage` und `gen_vectors.mjs`, das nur `node:crypto` nutzt). Steht semgrep zur Verfügung, wird der Lauf nachgeholt.

## Behandlung der INFO-Hinweise F-1 bis F-6 (Anforderungsprüfung, Iteration 6)

| Hinweis | Wirkung im Entwurf |
|---|---|
| F-1 Budget ohne p95 | AC-032: ein Aufwärmlauf und 5 gemessene Läufe je Richtung. Berichtet werden alle Werte, Median und Maximum, bewertet wird das Maximum (bei n = 5 eine konservative Näherung für p95). Weiter ohne harte Schranke (STD-TEST-04) |
| F-2 AC-013 „DEK“ beim Manifest | Die Manifestfälle nutzen ein `keyFor`, das einen nicht passenden 32-Byte-Bereichsschlüssel liefert und seine Aufrufe zählt. Erwartet werden `damaged` bzw. `tooLarge` und 0 Aufrufe. Damit ist belegt, dass weder Schlüsselsuche noch Entschlüsselung stattfindet |
| F-3 stillschweigende Eingaben | AC-015 (a) `openContent` mit dem echten SHA-256 des Vektors; AC-012 Kontext privat mit Person V, wo die Zeile nichts anderes nennt. Beides ist in der Tabelle „Abbildung AC“ festgehalten |
| F-4 FS uneinheitlich, „(Vorschlag)“ | „(Vorschlag)“ in FS:111 entfällt; 5.6 vermerkt, dass §5.1 (AAD) und §5.2 (Kopf) mit dem zweiten Teil nachgezogen werden. Der Doku-Test prüft das Fehlen von „(Vorschlag)“ im Punkt „Algorithmen“ |
| F-5 nur durchgesehene Punkte | Der Doku-Test prüft zusätzlich die Stand-Zeile (`2026-12-13`) und den Hinweis zu `change_case` (`nicht aktiv gepflegt`, `F17`, `E-74`). „Keine Reservierung nach behaupteter Länge“ führt der Bericht als Code-Review, gestützt auf die Regel „Puffer erst nach Schritt 9 bzw. 7“ (Abschnitt Datenfluss) |
| F-6 festes Datum | Bewusst festgehalten (R10). Die Tests prüfen das Literal `2026-12-13`, das Datum beschreibt den Stand der Daten |

## Behandlung der Fix-Liste Design-Gate Iteration 1

| Punkt | Behandlung im Entwurf |
|---|---|
| 1 [STD-DOC-05] Fixtures | Tabelle „Testdateien (neu)“ mit drei Fixture-Dateien (`storage_vectors.dart`, `storage_randoms.dart`, `storage_test_helpers.dart`) und Begründung der Trennung; „Testdetails“ mit `leaksIn` (Präfixprüfung: Hex der ersten 8 Byte, Dezimalliste der ersten 4 Byte, mit Begründung), `expectFailure`, `expectArgumentError`, Byte-Hilfen, `sameBytes`, `offsetView`; `expectNoLeak` überall ersetzt; Tabelle als Vorlage für AC-029 markiert |
| 2 [STD-DOC-05] Architekturtest | Abschnitt neu: Lexer mit Interpolations-Stack, Zählung offener Typargumente (auch `<(`), `x>>(y)` gemeldet, Direktiven import/export/part; Review-Regel und alte Grenze gestrichen, tatsächliche Grenze benannt; Regel (a) mit kommentarfreiem Text auf `package:webcrypto`, Regel (b) ganzer Text, Regel (e) mit Zufallsmuster (seit Iteration 3: `\bRandom\s*(\(\|\.\s*new\b)`); R4, Zeilen AC-022/AC-023 und Leitentscheidung 9 angeglichen |
| 3 [STD-CODE-03] AC-032 | `stdout.writeln` aus `dart:io`, keine Lint-Unterdrückung; `dart:io` im Abschnitt Abhängigkeiten/Tests; `sameBytes` außerhalb der Stoppuhr; Timeout 3 min an AC-032, AC-034 und am 16-MiB-Fall von AC-033 |
| 4 [STD-DOC-05, AC-027] Doku-Plan | Punkt 6 mit festem Satz „Format v1 in `lib/domain/storage/` …“; alle Punkte 2 bis 9 mit den Zeichenfolgen, die `storage_format_docs_test.dart` erwartet (u. a. `32-Byte`, Testfall-16-Wert in FS 5.6, `AES-256-GCM` im Punkt „Algorithmen“, `dart-lang/tools`, Einrückung der Checklistenpunkte, `Stand:`-Zeilen) |
| 5 `normalizeV1` | `StringBuffer` bzw. `String.fromCharCodes` vorgeschrieben, kein `+=` je Zeichen, O(m) |
| 6 `async` | Leitentscheidung 10, Signaturen mit `async`, Datenfluss und Fehlertabelle: alle Fehler über das Future |
| 7 kein `cause` | als benannte Abweichung in Fehlerbehandlung, E-74-Nachtrag (Punkt 5) und PR-Text (Punkt 10) |
| 8 Nonce-Verträge | Dart-Doc `sealContent` (DEK je Blob frisch), `sealManifest` und FS 5.6 „Umsetzungsregeln“ (neue Epoche vor 2^32 Manifest-Versiegelungen je Bereichsschlüssel); Datenfluss, Limits, R13 |
| 9 pubspec-Kommentar | Doku-Plan Punkt 2 und R7 als erledigt durch den Orchestrator; Staging von `pubspec.*` nach der Freigabe |
| 10 Testseitige Ergänzungen | Leck-Prüfung mit übergebenem DEK und jedem Klartext; `toString()`-Gleichheit; `offsetView`/`sublistView(padded, 7)` in Vektor- und Kopftest (AC-003, AC-008); AC-009 mit „Version 0x02 bei 27 Byte → `unsupportedVersion`“ |

## Behandlung der Fix-Liste Design-Gate Iteration 2

| Punkt | Behandlung im Entwurf |
|---|---|
| 1 [STD-CODE-03] Unterdrückungen | „Verworfen“ um „Unterdrückungen jeder Art“ ergänzt; „Testdetails“ beginnt mit der Regel „Keine Unterdrückungen“ und beschreibt `tc16Key` als `const` aus zwei gleichen Hälften (`feffe9928665731c6d6a8f9467308308`) ohne `gitleaks:allow`, mit Begründung; „Geheimnisse“ und Tabelle „Testdateien“ angeglichen |
| 2 [STD-CODE-04] Lexer | Abschnitt Architekturtest: neuer Punkt „Zerlegung des Lexers“ (kognitive Komplexität ≤ 15 je Funktion; `stripComments` → `_CommentStripper` mit kleinen Methoden; `shiftFindings` → `_scanLess`, `_scanGreater`, `_int64Findings`; Verhalten unverändert, durch den Selbsttest gesichert); Leitentscheidung 9, Zeile AC-023 und R4 angeglichen |
| 3 [STD-DOC-05] FS 5.6 | Dokumentationsplan Punkt 4: „Länge des Zwei-Block-Inhalts 65 601 Byte“ in der Liste der Erwartungswerte; Satz zu `_flat` neu (erst jeder Leerraum → ein Leerzeichen, dann Tausendertrenner); festgelegt, dass Hex-Werte und SHA-256 nicht umbrochen und nicht gruppiert werden; Test liest die Werte aus `storage_vectors.dart` und prüft `65601` (auch Zeile AC-025, Testdateien-Tabelle, R9) |
| 4 [STD-TEST-03/05] 2^40 | Zeile AC-033, Datenfluss `sealContent` Schritt 4, Leitentscheidung 8, Codetestplan (Punkt 8) und „Nicht getestet“: Grenze 2^40 über `FnxFormat.contentHeader` (O(1)) direkt getestet, nur `sealContent` mit tatsächlich mehr als 2^40 Byte Klartext ungetestet. Zeile AC-005 mit allen neuen Negativtests der Kopfbauer, `blocksFor`, `sealedLength`, `readPlainLength` und Grenz-Gegenproben; Testdetails „`ArgumentError`-Verträge“ |
| 5 Regel (e) | Muster `\bRandom\s*(\(\|\.\s*new\b)` gleich formuliert in dart2js-Fallen, Zeilen AC-016 und AC-022, Regel (e) im Architekturtest (mit Positiv-/Negativfällen im Selbsttest) und in der Tabelle zu Iteration 1 |
| 6 `checkHeader` mit Anhangsbereich | Entschieden: Vorbedingung (`ArgumentError`) statt zweier Einstiege, Leitentscheidung 11 mit Begründung und verworfener Alternative; Dart-Doc der Signatur, Abschnitt „Kopfprüfung im Einzelnen“, Fehlertabelle; eigener Absatz „Änderungen an der API gegenüber Iteration 2“ (keine Signaturänderung); Negativtest in Zeile AC-005 |
| 7 Restrisiken | R14 (Replay derselben Epoche, Abwehr `ManifestGuard`/`rev` in PR 2) mit Eintrag in „Nicht getestet“ und `openManifest`-Datenfluss; Dart-Doc `StorageCrypto`/`StorageRandom` („`random` übergeben nur Tests“) in API und Doku-Plan Punkt 1; Dart-Doc `openContent` (SA-9 nur bei unverändertem Puffer) in API, Datenfluss, TB2 und Doku-Plan Punkt 1; Protokollierung von `hashMismatch`/`authFailed`/`unknownEpoch` (nur Fehlerart) als Vormerkung für PR 2 in „Fehlerbehandlung“ und PR-Text |
| 8 Testbericht AC-032 | Testdetails AC-032: Werte aus einem Einzellauf der Benchmark-Datei mit Rechner und Modus (JIT), Dauer des 16-MiB-Falls optional; Zeile AC-032 und PR-Text angeglichen |
| 9 Benannte Abweichungen | Kein `cause` (STD-CODE-06) und > 4 Parameter als benannte Pflichtparameter (STD-CODE-04, mit Liste der Funktionen) im Abschnitt „Öffentliche API“, in „Fehlerbehandlung“, im E-74-Nachtrag (Punkt 5, Unterpunkt „Bestätigung durch den Herausgeber erbeten“, abgegrenzt vom verbotenen Vermerk zu F13 bis F17) und im PR-Text (Punkt 10) |
| Teststand (Test-Autor) | `throwsFailure` in `storage_test_helpers.dart`; Rundlauf mit `StorageCrypto()` und `StorageRandom.secure().nextBytes(n).length == n` (AC-016); ID-/Hash-Formfälle mit `\n` und U+0660 (AC-015, AC-021, Formprüfung je Code-Unit in der API; Domäne in `storage_format_v1_test.dart`, über `StorageCrypto` in `storage_crypto_preconditions_test.dart`); Linearitätsfall `normalizeV1` (AC-018, Hot-Path-Tabelle, R11) |

## Behandlung der Fix-Liste Design-Gate Iteration 3

| Punkt | Behandlung im Entwurf |
|---|---|
| 1 Linearitätsfall `normalizeV1` | Testdetails „Linearitätsfälle“: je ≥ 10^6 UTF-16-Einheiten, `'. ' * 500000 + 'x'` → `'x'`, `'a' * 1000000` → `'a' * 100`, dazu ein Schritt-2-Fall mit 10^6 Zeichen der Liste; Begründung (quadratisch rund 5·10^11 Kopien, sicherer Timeout; linear Millisekunden). Tabelle „Testdateien“ angeglichen; 10^5 ersetzt in Hot-Path-Tabelle, Fixpunkt-Absatz, Zeile AC-018 und R11 |
| 2 Standardquelle | Testdetails „Standardquelle“ und Zeile AC-016: zwei `StorageRandom.secure().nextBytes(32)` verschieden und nicht alle null; zwei `StorageCrypto().sealManifest(...)` mit gleichen Eingaben verschieden in Bytes 12..20, 28..40 und 40..88 (falsch rot je Feld: zwei 32-Byte-Ziehungen und umhüllter MDEK ≈ 2^-256, Umhüllungs-Nonce ≈ 2^-96, Präfix ≈ 2^-64; das kürzeste Feld bestimmt den Sealmanifest-Vergleich) |
| 3 Formfälle `\n` und U+0660 | Dateinamen präzisiert in Zeile AC-015, Testdetails „Form von ID und Hash“ und Zeile „Teststand“ zu Iteration 2: Domäne in `storage_format_v1_test.dart`, über `StorageCrypto` in `storage_crypto_preconditions_test.dart` ((b2)/(b3) IDs, (b4) Hash) |
| 4 Architekturtest | „Grenzen (bewusst, beide im Testkopf kommentiert)“; Negativfälle der Regel (e) im Selbsttest: `Random.secure()`, `StorageRandom.secure()`, `_SecureStorageRandom()`, `QueueStorageRandom(values)`, `_SecureRandom()`, `StorageRandom random` |
| 5 TC16-Schlüssel | Testdetails `storage_vectors.dart` und Zeile `gen_vectors.mjs` der Tabelle „Testdateien“: auch der Generator setzt den Schlüssel aus zwei gleichen Hälften zusammen |
| 6 STD-CODE-04 | Benannte Abweichung im Abschnitt „Öffentliche API“ gilt auch für Testhilfen mit optionalen benannten Parametern (z. B. `open(...)` im Tamper-Test) |

## Behandlung der Fix-Liste Design-Gate Iteration 4

Alle Punkte sind INFO; API, Signaturen und Verhalten bleiben unverändert.

| Punkt | Behandlung im Entwurf |
|---|---|
| 1 Kopfprüfung unter 28 Byte | Abschnitt „Kopfprüfung im Einzelnen“: Die Schritte 1 bis 3 (Magic, Version, Mindestlänge) lesen nur die vorhandenen Indizes 0 bis 4 der Sicht; `ByteData.sublistView(file, 0, 28)` erst ab Schritt 4, wenn Länge ≥ 28 belegt ist (sonst `RangeError` statt `notFnx`/`damaged`) |
| 2 AC-009 „zusätzlich“ statt „statt“ | Testdetails AC-009: Der Fall „Version `0x02` bei 27 Byte“ kommt zusätzlich zum Fall „Version `0x02` (5 Byte)“; die frühere Dublette (`asciiBytes('FNX1', [2])` zweimal) ist entfernt. Entspricht dem gestagten Tamper-Test (beide Fälle je einmal) |
| 3 Codetestplan-Zeile | Dokumentationsplan Punkt 8: Lücke um „Replay derselben Epoche (R14, Abwehr in PR 2)“ ergänzt, „Nicht ausführbar“ um „AC-031 (`gen_vectors.mjs`) und dart2js-Lauf `-O4` außerhalb der Sitzung“. Geprüft gegen `test/docs/storage_format_docs_test.dart` (AC-029): Der Test verlangt nur genau eine Codetestplan-Zeile zu #715 und das Vorkommen der sieben Begriffe; die Ergänzung steht in derselben Zeile, ohne Spaltentrenner, und stört die Erwartungen nicht |
| 4 Hashvergleich | Leitentscheidung 2: Schleife mit Akkumulator (bitweises Oder der XOR-Werte je Stelle) über alle 64 Code-Units bzw. 32 Byte, Auswertung erst nach der Schleife, kein String-`==` |
| 5 semgrep | Abschnitt „Nicht ausgeführte Werkzeuge (Testbericht im Code-Gate)“ nach „Nicht getestet“: semgrep lokal nicht installiert, im Testbericht als „nicht ausgeführt (Werkzeug fehlt)“ mit Durchsicht von Hand |
| 6 Ordner `test/fixtures/storage/` | Entscheidung „Drei Fixture-Dateien statt einer“ um die Ortsbegründung ergänzt: Nähe zu Vektoren und Generator, Ordner von der Anforderung vorgegeben (Testplan zu AC-006 und AC-031); `test/support/` bleibt für projektweite Fakes und Hilfen |
| 7 Testseite (Test-Autor) | Kein Eingriff in den Entwurf nötig, erwarteter Teststand: (a) `storage_crypto_vectors_test.dart` importiert `dart:async` (als ersten Import, `directives_ordering`), weil `(manifest, contents).wait` die Record-Erweiterung aus `dart:async` braucht; gleichwertig ist ein Ersatz durch `await` beider schon gestarteter Futures. (b) Kopfkommentare der Testdateien als `//` (oder als Bibliotheks-Doc vor `library;`), damit sie nicht als Dart-Doc an die erste Deklaration geraten. (c) `storage_area_test.dart`: `_badIds` um die Formfälle `'<31 Hex>\n'` (Länge 32) und einen Wert mit U+0660 an einer Stelle ergänzt (AC-015 (b1), gleiche Formfälle wie bei `isId`) |

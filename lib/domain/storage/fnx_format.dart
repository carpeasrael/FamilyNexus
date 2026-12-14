/// Kopf, Längen und Kopfprüfung der `.fnx`-Dateien im Format v1 (#715, E-74;
/// `docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitte 5.6.2 bis 5.6.4).
///
/// Reines Dart ohne Kryptobibliothek, damit Kopf und Grenzen auch im Browser (DDC, Wasm) direkt prüfbar sind und
/// spätere Leser (Codec, Writer) dieselben Typen nutzen. Hash und Entschlüsselung folgen in `StorageCrypto`.
///
/// dart2js: Das Längenfeld steht als zwei uint32 (hoch, niedrig) und wird nur mit `~/` und `%` zerlegt; ein
/// 64-Bit-Zugriff auf `ByteData` wirft dort, und Verschiebungen auf Werten ab 2^32 rechnen dort falsch.
library;

import 'dart:typed_data';

import 'storage_area.dart';
import 'storage_format_v1.dart';

/// Art einer `.fnx` (Kopf, Offset 5).
enum FnxKind {
  /// Manifest eines Bereichs, Byte `0x01`.
  manifest(0x01),

  /// Inhalt einer Datei, Byte `0x02`.
  content(0x02);

  const FnxKind(this.byte);

  /// Wert im Kopf.
  final int byte;
}

/// Fehlerarten beim Öffnen einer `.fnx` (5.6.4). Jede steht für einen Schaden oder eine Abweichung der Datei, nie für
/// einen Programmier- oder Umgebungsfehler.
enum FnxFailure {
  /// Keine `.fnx` (zu kurz für die Magic oder Magic falsch).
  notFnx,

  /// Beschädigt: Kopf zu kurz, reserviertes Byte oder Epoche falsch, Längen passen nicht, oder die Bibliothek lehnt
  /// die Eingabe als fehlerhaft geformt ab (`FormatException`, Festlegung 2).
  damaged,

  /// Formatversion ungleich 1.
  unsupportedVersion,

  /// Manifest statt Inhalt bzw. Inhalt statt Manifest.
  wrongKind,

  /// Bereichsart im Kopf passt nicht zum erwarteten Bereich.
  wrongArea,

  /// Klartextlänge über der Grenze der Art (Inhalt 2^40 Byte, Manifest 16 MiB).
  tooLarge,

  /// SHA-256 der Datei weicht vom erwarteten Wert ab (nur Inhalte).
  hashMismatch,

  /// AES-GCM lehnt ab: Tag, Schlüssel oder Kontext falsch.
  authFailed,

  /// Für die Epoche des Manifests ist kein Bereichsschlüssel bekannt.
  unknownEpoch,
}

/// Ausnahme beim Öffnen einer `.fnx` mit genau einer [FnxFailure].
///
/// Trägt bewusst keine Ursache und keine Bytes (STD-SEC-10): Die Textdarstellung ist genau
/// `FnxException: <Fehlerart>`.
final class FnxException implements Exception {
  /// Ausnahme mit der Fehlerart [failure].
  const FnxException(this.failure);

  /// Die erste verletzte Prüfung nach 5.6.4.
  final FnxFailure failure;

  @override
  String toString() => 'FnxException: ${failure.name}';
}

/// Geprüfter Kopf einer `.fnx`, Ergebnis von [FnxFormat.checkHeader].
final class FnxHeader {
  const FnxHeader._({required this.kind, required this.epoch, required this.plainLength});

  /// Art der Datei.
  final FnxKind kind;

  /// Epoche aus dem Kopf: bei Inhalten 0, bei Manifesten mindestens 1.
  final int epoch;

  /// Klartextlänge aus dem Kopf, höchstens [FnxFormat.maxPlainLength] der Art.
  final int plainLength;

  /// Kopflänge: 28 bei Inhalten, 88 bei Manifesten.
  int get headerLength => FnxFormat.headerLength(kind);

  /// Zahl der Blöcke, [FnxFormat.blocksFor] der Klartextlänge.
  int get blockCount => FnxFormat.blocksFor(plainLength);
}

/// Aufbau und Prüfung des Kopfs v1 (Big-Endian) sowie die Längen der Blöcke.
abstract final class FnxFormat {
  /// Magic `FNX1` (ASCII `46 4E 58 31`), Offset 0.
  static const List<int> magic = <int>[0x46, 0x4e, 0x58, 0x31];

  /// Formatversion, Offset 4.
  static const int version = 0x01;

  /// Offset der Epoche (uint32).
  static const int epochOffset = 8;

  /// Offset des Nonce-Präfixes.
  static const int prefixOffset = 12;

  /// Länge des Nonce-Präfixes in Byte.
  static const int prefixLength = 8;

  /// Offset des Längenfelds (zwei uint32: hoch, niedrig).
  static const int lengthOffset = 20;

  /// Offset der Umhüllungs-Nonce (nur Manifest).
  static const int wrapNonceOffset = 28;

  /// Länge der Umhüllungs-Nonce in Byte.
  static const int wrapNonceLength = 12;

  /// Länge des Kopfanfangs, der in die AAD der Umhüllung eingeht (Kopf[0..40)).
  static const int wrapAadHeaderLength = 40;

  /// Offset des umhüllten MDEK (nur Manifest).
  static const int wrappedKeyOffset = 40;

  /// Länge des umhüllten MDEK in Byte: 32 Byte Chiffrat und 16 Byte Tag.
  static const int wrappedKeyLength = 48;

  /// Kleinste Epoche eines Manifests.
  static const int minManifestEpoch = 1;

  /// Größte Epoche beim Versiegeln eines Manifests (Q-06, wie der Schlüsselring).
  static const int maxManifestEpoch = 2147483647;

  /// 2^32, Teiler für das Längenfeld (Literal statt Verschiebung, dart2js).
  static const int _twoPow32 = 4294967296;

  /// Größter hoher Teil des Längenfelds, der unter 2^40 + 2^32 bleibt; darüber ist jede Grenze sicher überschritten.
  static const int _maxLengthHigh = 256;

  /// Kopflänge der Art [kind]: 28 bzw. 88 Byte.
  static int headerLength(FnxKind kind) => switch (kind) {
        FnxKind.content => StorageFormatV1.contentHeaderLength,
        FnxKind.manifest => StorageFormatV1.manifestHeaderLength,
      };

  /// Größte Klartextlänge der Art [kind]: 2^40 bzw. 16 777 216 Byte.
  static int maxPlainLength(FnxKind kind) => switch (kind) {
        FnxKind.content => StorageFormatV1.maxContentLength,
        FnxKind.manifest => StorageFormatV1.maxManifestLength,
      };

  /// Zahl der Blöcke für [plainLength] Byte Klartext: `max(1, ceil(L / 65536))`; eine leere Datei hat einen leeren
  /// Block. Für L ≤ 2^40 auch unter dart2js exakt.
  ///
  /// Wirft [ArgumentError] bei L < 0 oder L > 2^40.
  static int blocksFor(int plainLength) {
    if (plainLength < 0 || plainLength > StorageFormatV1.maxContentLength) {
      throw ArgumentError('0 bis 1099511627776 erwartet', 'plainLength');
    }
    if (plainLength == 0) return 1;
    return (plainLength + StorageFormatV1.blockSize - 1) ~/ StorageFormatV1.blockSize;
  }

  /// Länge der versiegelten Datei: Kopf + L + 16 · [blocksFor] (5.6.3).
  ///
  /// Wirft [ArgumentError] bei L < 0 oder L > [maxPlainLength] der Art [kind].
  static int sealedLength(FnxKind kind, int plainLength) {
    _checkPlainLength(kind, plainLength);
    return headerLength(kind) + plainLength + StorageFormatV1.tagLength * blocksFor(plainLength);
  }

  /// Kopf eines Inhalts (28 Byte) im Bereich [area] mit Epoche 0, dem Nonce-Präfix [prefix] und der
  /// Klartextlänge [plainLength].
  ///
  /// Wirft [ArgumentError], wenn [prefix] nicht 8 Byte hat oder [plainLength] außerhalb 0 bis 2^40 liegt.
  static Uint8List contentHeader({
    required StorageArea area,
    required Uint8List prefix,
    required int plainLength,
  }) {
    _checkPrefix(prefix);
    _checkPlainLength(FnxKind.content, plainLength);
    final out = _base(StorageFormatV1.contentHeaderLength, FnxKind.content, area, 0);
    _writePrefixAndLength(out, prefix, plainLength);
    return out;
  }

  /// Anfang des Manifest-Kopfs, Bytes 0 bis 39: Kopf mit der Epoche [epoch], dem Präfix [prefix] und der Länge
  /// [plainLength], danach die Umhüllungs-Nonce [wrapNonce]. Die Bytes 40 bis 87 (umhüllter MDEK) ergänzt
  /// `StorageCrypto`.
  ///
  /// Wirft [ArgumentError], wenn [epoch] außerhalb 1 bis 2 147 483 647 liegt, [plainLength] außerhalb 0 bis
  /// 16 777 216, [prefix] nicht 8 Byte oder [wrapNonce] nicht 12 Byte hat. So entsteht nie ein Kopf, den der
  /// eigene Leser ablehnt oder unter einer anderen Epoche liest.
  static Uint8List manifestHeaderStart({
    required ManifestArea area,
    required int epoch,
    required Uint8List prefix,
    required int plainLength,
    required Uint8List wrapNonce,
  }) {
    if (epoch < minManifestEpoch || epoch > maxManifestEpoch) {
      throw ArgumentError('1 bis 2147483647 erwartet', 'epoch');
    }
    _checkPrefix(prefix);
    if (wrapNonce.length != wrapNonceLength) {
      throw ArgumentError('genau 12 Byte erwartet', 'wrapNonce');
    }
    _checkPlainLength(FnxKind.manifest, plainLength);
    final out = _base(wrapAadHeaderLength, FnxKind.manifest, area, epoch);
    _writePrefixAndLength(out, prefix, plainLength);
    out.setRange(wrapNonceOffset, wrapNonceOffset + wrapNonceLength, wrapNonce);
    return out;
  }

  /// Liest das Längenfeld (Offset 20 bis 27) der Sicht [bytes] als zwei uint32.
  ///
  /// Gibt `null` zurück, wenn der hohe Teil über 256 liegt: Dann liegt die Länge sicher über jeder Grenze, und die
  /// Rechnung bleibt unter 2^53 (exakt auch in JavaScript). Wirft [ArgumentError], wenn [bytes] kürzer als
  /// 28 Byte ist.
  static int? readPlainLength(Uint8List bytes) {
    if (bytes.length < StorageFormatV1.contentHeaderLength) {
      throw ArgumentError('mindestens 28 Byte erwartet', 'bytes');
    }
    return _readLength(ByteData.sublistView(bytes, 0, StorageFormatV1.contentHeaderLength));
  }

  /// Prüft den Kopf von [file] in der Reihenfolge von 5.6.4: bei Inhalten (`openContent`) die Schritte 1 bis 9, bei
  /// Manifesten (`openManifest`) die Schritte 1 bis 7. Gelesen werden nur die Bytes 0 bis 27 und die Länge;
  /// [file] darf eine beliebige `Uint8List`-Sicht sein (auch mit `offsetInBytes ≠ 0`).
  ///
  /// Vorbedingung: Bei `kind == FnxKind.manifest` muss [area] ein [ManifestArea] sein, sonst [ArgumentError], noch
  /// vor jedem Lesezugriff auf [file]. Anhänge haben kein Manifest; es ist ein Fehler des Aufrufers, kein Dateischaden.
  ///
  /// Gibt den geprüften Kopf zurück. Wirft [FnxException] mit der ersten verletzten Prüfung: `notFnx`, `damaged`,
  /// `unsupportedVersion`, `wrongKind`, `wrongArea` oder `tooLarge`.
  static FnxHeader checkHeader(Uint8List file, {required FnxKind kind, required StorageArea area}) {
    if (kind == FnxKind.manifest && area is! ManifestArea) {
      throw ArgumentError('Manifest nur für gemeinsamen oder privaten Bereich', 'area');
    }
    _checkStart(file);
    _checkKindAndArea(file, kind, area);
    final data = ByteData.sublistView(file, 0, StorageFormatV1.contentHeaderLength);
    final epoch = data.getUint32(epochOffset);
    final epochValid = switch (kind) {
      FnxKind.content => epoch == 0,
      FnxKind.manifest => epoch >= minManifestEpoch,
    };
    if (!epochValid) throw const FnxException(FnxFailure.damaged);
    final plainLength = _readLength(data);
    if (plainLength == null || plainLength > maxPlainLength(kind)) {
      throw const FnxException(FnxFailure.tooLarge);
    }
    if (file.length != sealedLength(kind, plainLength)) throw const FnxException(FnxFailure.damaged);
    return FnxHeader._(kind: kind, epoch: epoch, plainLength: plainLength);
  }

  /// 5.6.4, `openContent` Schritte 1 bis 3 (`openManifest` Schritt 1): Magic, Version, Mindestlänge. Liest nur
  /// vorhandene Indizes; die Version kommt vor der Mindestlänge, damit eine kurze Datei mit fremder Version als
  /// `unsupportedVersion` endet.
  static void _checkStart(Uint8List file) {
    if (file.length < magic.length) throw const FnxException(FnxFailure.notFnx);
    for (var i = 0; i < magic.length; i++) {
      if (file[i] != magic[i]) throw const FnxException(FnxFailure.notFnx);
    }
    if (file.length <= magic.length) throw const FnxException(FnxFailure.damaged);
    if (file[4] != version) throw const FnxException(FnxFailure.unsupportedVersion);
    if (file.length < StorageFormatV1.contentHeaderLength) throw const FnxException(FnxFailure.damaged);
  }

  /// 5.6.4, `openContent` Schritte 4 bis 6 (`openManifest` Schritte 2 bis 4): Art, Bereichsart, reserviertes Byte.
  static void _checkKindAndArea(Uint8List file, FnxKind kind, StorageArea area) {
    if (file[5] != kind.byte) throw const FnxException(FnxFailure.wrongKind);
    if (file[6] != area.kindByte) throw const FnxException(FnxFailure.wrongArea);
    if (file[7] != 0) throw const FnxException(FnxFailure.damaged);
  }

  static int? _readLength(ByteData data) {
    final high = data.getUint32(lengthOffset);
    if (high > _maxLengthHigh) return null;
    return high * _twoPow32 + data.getUint32(lengthOffset + 4);
  }

  /// Neuer Kopfpuffer der Länge [size] mit Magic, Version, Art, Bereichsart, reserviertem Byte und Epoche.
  static Uint8List _base(int size, FnxKind kind, StorageArea area, int epoch) {
    final out = Uint8List(size)..setRange(0, magic.length, magic);
    out[4] = version;
    out[5] = kind.byte;
    out[6] = area.kindByte;
    out[7] = 0;
    ByteData.sublistView(out).setUint32(epochOffset, epoch);
    return out;
  }

  static void _writePrefixAndLength(Uint8List out, Uint8List prefix, int plainLength) {
    out.setRange(prefixOffset, prefixOffset + prefixLength, prefix);
    ByteData.sublistView(out)
      ..setUint32(lengthOffset, plainLength ~/ _twoPow32)
      ..setUint32(lengthOffset + 4, plainLength % _twoPow32);
  }

  static void _checkPrefix(Uint8List prefix) {
    if (prefix.length != prefixLength) throw ArgumentError('genau 8 Byte erwartet', 'prefix');
  }

  static void _checkPlainLength(FnxKind kind, int plainLength) {
    if (plainLength < 0 || plainLength > maxPlainLength(kind)) {
      throw ArgumentError(
        switch (kind) {
          FnxKind.content => '0 bis 1099511627776 erwartet',
          FnxKind.manifest => '0 bis 16777216 erwartet',
        },
        'plainLength',
      );
    }
  }
}

/// Dateiformat v1 der passwortverschlüsselten Exportdatei (`.fnexport`, #563, E-120), ohne Kryptografie.
///
/// Kopf (45 Byte, ganz als AAD gebunden) ‖ Chiffrat ‖ GCM-Tag (16 Byte). Zahlen big-endian. Verschlüsselt und
/// abgeleitet wird nur in `lib/data/crypto/export_cipher.dart`.
library;

import 'dart:convert';
import 'dart:typed_data';

/// Was die Datei enthält. Gilt erst, wenn die Datei authentifiziert ist.
enum ExportKind {
  localReport(0x01),
  onlineReport(0x02);

  const ExportKind(this.code);
  final int code;

  static ExportKind? fromCode(int code) => ExportKind.values.where((k) => k.code == code).firstOrNull;
}

enum ExportError {
  /// Über [ExportFormat.maxPlainBytes].
  tooLarge,

  /// Kennung fehlt: fremde Datei.
  notAnExport,

  /// Neuere Fassung des Formats, der Ableitung oder der Art.
  unsupportedVersion,

  damaged,

  /// Bei AES-GCM nicht unterscheidbar.
  wrongPasswordOrDamaged,
}

class ExportException implements Exception {
  const ExportException(this.error);
  final ExportError error;

  @override
  String toString() => 'ExportException(${error.name})';
}

/// Aufwand von Argon2id: Speicher in KiB und Durchläufe. Die Parallelität ist fest 1 (im Browser gibt es keine Isolates).
class ExportKdfCost {
  const ExportKdfCost({required this.memoryKiB, required this.iterations});

  /// Produktwert: Mindestkonfiguration der OWASP-Empfehlung für Argon2id (E-120).
  static const ExportKdfCost standard = ExportKdfCost(memoryKiB: 19456, iterations: 2);

  /// Untere Lesegrenze, zugleich der Wert für Tests.
  static const ExportKdfCost minimum = ExportKdfCost(memoryKiB: 1024, iterations: 1);

  /// Obere Lesegrenze: So lange kann eine fremde Datei die App höchstens beschäftigen.
  static const ExportKdfCost maximum = ExportKdfCost(memoryKiB: 32768, iterations: 3);

  final int memoryKiB;
  final int iterations;

  bool get allowed =>
      memoryKiB >= minimum.memoryKiB &&
      memoryKiB <= maximum.memoryKiB &&
      iterations >= minimum.iterations &&
      iterations <= maximum.iterations;
}

/// Geprüfter Kopf einer Datei. [kindCode] ist noch nicht authentifiziert.
class ExportHeader {
  const ExportHeader({
    required this.kindCode,
    required this.cost,
    required this.bytes,
    required this.salt,
    required this.nonce,
    required this.sealed,
  });

  final int kindCode;
  final ExportKdfCost cost;

  /// Der ganze Kopf, so wie er in der Datei steht (AAD).
  final Uint8List bytes;
  final Uint8List salt;
  final Uint8List nonce;

  /// Chiffrat samt Tag.
  final Uint8List sealed;
}

abstract final class ExportFormat {
  static const String extension = 'fnexport';
  static const String mimeType = 'application/octet-stream';

  static const int version = 0x01;
  static const int kdfArgon2id = 0x01;
  static const int parallelism = 1;

  static const int saltLength = 16;
  static const int nonceLength = 12;
  static const int tagLength = 16;
  static const int keyLength = 32;
  static const int headerLength = 45;

  /// Größter Klartext in UTF-8-Byte, beim Speichern und beim Öffnen: Was sich speichern lässt, lässt sich auch öffnen.
  static const int maxPlainBytes = 8 * 1024 * 1024;
  static const int maxFileBytes = maxPlainBytes + headerLength + tagLength;

  static final Uint8List _magic = ascii.encode('FNEXPORT');
  static const int _versionAt = 8;
  static const int _kindAt = 9;
  static const int _kdfAt = 10;
  static const int _memoryAt = 11;
  static const int _iterationsAt = 15;
  static const int _parallelismAt = 16;
  static const int _saltAt = 17;
  static const int _nonceAt = 33;

  /// Baut den Kopf. Wirft [ArgumentError] bei falschen Längen oder einem Aufwand, den [parse] nicht annähme.
  static Uint8List header({
    required ExportKind kind,
    required ExportKdfCost cost,
    required Uint8List salt,
    required Uint8List nonce,
  }) {
    if (salt.length != saltLength) throw ArgumentError('genau $saltLength Byte erwartet', 'salt');
    if (nonce.length != nonceLength) throw ArgumentError('genau $nonceLength Byte erwartet', 'nonce');
    if (!cost.allowed) throw ArgumentError('außerhalb der Lesegrenzen', 'cost');
    final out = Uint8List(headerLength)
      ..setAll(0, _magic)
      ..setAll(_saltAt, salt)
      ..setAll(_nonceAt, nonce);
    out[_versionAt] = version;
    out[_kindAt] = kind.code;
    out[_kdfAt] = kdfArgon2id;
    ByteData.sublistView(out).setUint32(_memoryAt, cost.memoryKiB);
    out[_iterationsAt] = cost.iterations;
    out[_parallelismAt] = parallelism;
    return out;
  }

  /// Prüft Größe, Kopf und Aufwand, bevor irgendetwas abgeleitet wird. Wirft [ExportException].
  static ExportHeader parse(Uint8List file) {
    if (file.length > maxFileBytes) throw const ExportException(ExportError.tooLarge);
    if (!_hasMagic(file)) throw const ExportException(ExportError.notAnExport);
    if (file.length <= _versionAt) throw const ExportException(ExportError.damaged);
    if (file[_versionAt] != version) throw const ExportException(ExportError.unsupportedVersion);
    if (file.length < headerLength + tagLength) throw const ExportException(ExportError.damaged);
    if (file[_kdfAt] != kdfArgon2id) throw const ExportException(ExportError.unsupportedVersion);
    final cost = ExportKdfCost(
      memoryKiB: ByteData.sublistView(file).getUint32(_memoryAt),
      iterations: file[_iterationsAt],
    );
    if (!cost.allowed || file[_parallelismAt] != parallelism) throw const ExportException(ExportError.damaged);
    return ExportHeader(
      kindCode: file[_kindAt],
      cost: cost,
      bytes: Uint8List.sublistView(file, 0, headerLength),
      salt: Uint8List.sublistView(file, _saltAt, _nonceAt),
      nonce: Uint8List.sublistView(file, _nonceAt, headerLength),
      sealed: Uint8List.sublistView(file, headerLength),
    );
  }

  static bool _hasMagic(Uint8List file) {
    if (file.length < _magic.length) return false;
    for (var i = 0; i < _magic.length; i++) {
      if (file[i] != _magic[i]) return false;
    }
    return true;
  }
}

enum ExportPasswordProblem { tooShort, tooLong, mismatch }

/// Regeln für das Passwort einer Exportdatei. Gezählt werden Unicode-Zeichen; gekürzt oder normalisiert wird nichts.
abstract final class ExportPassword {
  static const int minLength = 14;
  static const int maxLength = 512;

  /// Beim Festlegen; `null` = in Ordnung.
  static ExportPasswordProblem? check(String password, {String? repeated}) {
    final length = password.runes.length;
    if (length < minLength) return ExportPasswordProblem.tooShort;
    if (length > maxLength) return ExportPasswordProblem.tooLong;
    if (repeated != null && repeated != password) return ExportPasswordProblem.mismatch;
    return null;
  }

  /// Beim Öffnen gelten nur die Grenzen, die eine Ableitung überhaupt sinnvoll machen.
  static bool canTry(String password) => password.isNotEmpty && password.runes.length <= maxLength;
}

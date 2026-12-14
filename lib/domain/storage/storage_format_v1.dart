/// Eingefrorene Konstanten, Zahlregel und Formen des Speicherformats v1 des Familienspeichers (#715, E-74;
/// `docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitte 5.6.1 und 5.6.5).
///
/// Alle Werte stehen als Literale und nie als Ausdruck: Unter dart2js ergeben Verschiebungen um 32 Bit oder mehr
/// den Wert 0, eine aus Verschiebungen gebildete Konstante über 2^31 wäre dort also falsch. Die Werte ändern sich
/// nur mit einer neuen Formatversion (Leitregel L2), nicht mit den lebenden Regeln der App.
library;

/// Konstanten und Prüfungen des Formats v1, rein und ohne Abhängigkeiten.
abstract final class StorageFormatV1 {
  /// Klartext je Block in Byte (64 KiB).
  static const int blockSize = 65536;

  /// Länge des AES-GCM-Tags je Block und je Umhüllung in Byte (128 Bit).
  static const int tagLength = 16;

  /// Kopflänge eines Inhalts (Art `0x02`) in Byte.
  static const int contentHeaderLength = 28;

  /// Kopflänge eines Manifests (Art `0x01`) in Byte: 28 + Umhüllungs-Nonce 12 + umhüllter MDEK 48.
  static const int manifestHeaderLength = 88;

  /// Größte Klartextlänge eines Inhalts: 2^40 Byte.
  static const int maxContentLength = 1099511627776;

  /// Größte Klartextlänge eines Manifests: 16 MiB.
  static const int maxManifestLength = 16777216;

  /// Höchstzahl der Einträge eines Manifests.
  static const int maxEntries = 10000;

  /// Kleinster Wert von `rev`.
  static const int minRev = 1;

  /// Größter Wert von `rev`: 2^52.
  static const int maxRev = 4503599627370496;

  /// Kleinste Versionsnummer `v` eines Eintrags.
  static const int minEntryVersion = 1;

  /// Größte Versionsnummer `v` eines Eintrags.
  static const int maxEntryVersion = 2147483647;

  /// Kleinster Zeitstempel (`ts`, `created`) in ms UTC: 2000-01-01T00:00Z.
  static const int minTimestamp = 946684800000;

  /// Größter Zeitstempel (`ts`, `created`) in ms UTC: 2100-01-01T00:00Z.
  static const int maxTimestamp = 4102444800000;

  /// Kleinste Namenslänge in UTF-16-Einheiten.
  static const int minNameLength = 1;

  /// Größte Namenslänge in UTF-16-Einheiten.
  static const int maxNameLength = 100;

  /// Kleinste Länge eines MIME-Typs.
  static const int minMimeLength = 1;

  /// Größte Länge eines MIME-Typs.
  static const int maxMimeLength = 127;

  /// Kleinste Länge einer Matrix-ID in UTF-16-Einheiten.
  static const int minMatrixIdLength = 3;

  /// Größte Länge einer Matrix-ID in UTF-16-Einheiten.
  static const int maxMatrixIdLength = 255;

  /// Größte Tiefe eines Eintrags im Baum (Eintrag an der Wurzel: Tiefe 1).
  static const int maxDepth = 16;

  /// Erstes Feld des Kontexts C in jeder AAD (5.6.3).
  static const String contextDomain = 'de.inneso.familynexus.storage.v1';

  /// Länge einer ID (`familyId`, `personId`, `fileId`, `blobId`) in Hex-Zeichen (128 Bit).
  static const int _idLength = 32;

  /// Länge eines SHA-256-Werts in Hex-Zeichen.
  static const int _sha256HexLength = 64;

  /// Zahlregel aus 5.6.5: nimmt eine JSON-Zahl [value] genau dann an, wenn sie endlich und ganzzahlig ist und
  /// `min ≤ value ≤ max` gilt; das Ergebnis ist dann immer ein `int`.
  ///
  /// Liefert auf der VM, unter dart2js und unter Wasm dasselbe, obwohl `1.0 is int` unter dart2js wahr und auf der
  /// VM falsch ist. Ein `double` wird erst nach der Grenzprüfung umgewandelt, so sättigt `toInt()` auf der VM nie.
  /// Gibt `null` zurück, wenn [value] keine Zahl, nicht endlich, nicht ganzzahlig oder außerhalb der Grenzen ist.
  static int? readInt(Object? value, int min, int max) {
    if (value is int) return value >= min && value <= max ? value : null;
    if (value is double) {
      if (!value.isFinite || value != value.truncateToDouble()) return null;
      if (value < min || value > max) return null;
      return value.toInt();
    }
    return null;
  }

  /// `true`, wenn [value] genau 32 Zeichen aus `[0-9a-f]` hat (Form der IDs, 5.6.1).
  ///
  /// Jede Code-Unit wird einzeln geprüft: Ein `RegExp` mit `\d` könnte je nach Modus andere Ziffern (etwa U+0660)
  /// annehmen, und `$` passt auch vor einem abschließenden Zeilenumbruch.
  static bool isId(String value) => _isLowerHex(value, _idLength);

  /// `true`, wenn [value] genau 64 Zeichen aus `[0-9a-f]` hat (Form von `sha256` und `expectedSha256`).
  static bool isSha256Hex(String value) => _isLowerHex(value, _sha256HexLength);

  /// `true`, wenn [value] 3 bis 255 UTF-16-Einheiten hat, mit `@` beginnt und `:` enthält (Felder `owner`, `by`).
  static bool isMatrixId(String value) =>
      value.length >= minMatrixIdLength &&
      value.length <= maxMatrixIdLength &&
      value.startsWith('@') &&
      value.contains(':');

  /// `true`, wenn [value] 1 bis 127 Zeichen aus `[a-z0-9.+/-]` hat (Feld `mime`).
  static bool isMime(String value) {
    if (value.length < minMimeLength || value.length > maxMimeLength) return false;
    for (var i = 0; i < value.length; i++) {
      if (!_isMimeChar(value.codeUnitAt(i))) return false;
    }
    return true;
  }

  static bool _isLowerHex(String value, int length) {
    if (value.length != length) return false;
    for (var i = 0; i < value.length; i++) {
      final c = value.codeUnitAt(i);
      final digit = c >= 0x30 && c <= 0x39;
      final letter = c >= 0x61 && c <= 0x66;
      if (!digit && !letter) return false;
    }
    return true;
  }

  /// `a`–`z`, `0`–`9`, `.`, `+`, `/`, `-`.
  static bool _isMimeChar(int c) =>
      (c >= 0x61 && c <= 0x7a) || (c >= 0x30 && c <= 0x39) || c == 0x2e || c == 0x2b || c == 0x2f || c == 0x2d;
}

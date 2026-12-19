/// Kontingent des Familienspeichers (#715 S1, E-74; Lösung #715, 5.3).
///
/// Alle Werte sind Byte-Zahlen bis 2^53 − 1 ([storageMaxExactInt]); jeder Vergleich ist ohne Überlauf geschrieben,
/// damit er auch unter dart2js exakt bleibt.
library;

import 'storage_item.dart';

/// App-Kontingent, Serverangaben und Prüfung neuer Inhalte.
abstract final class StorageQuota {
  /// 1 GB = 2^30 Byte.
  static const int bytesPerGb = 1073741824;

  /// Standard des App-Kontingents in GB.
  static const int defaultGb = 10;

  /// Kleinstes App-Kontingent in GB.
  static const int minGb = 1;

  /// Größtes App-Kontingent in GB.
  static const int maxGb = 1024;

  /// Kleinste Sonderangabe von `quota-available-bytes` (−1 bis −3: unbekannt, nicht berechnet, unbegrenzt).
  static const int _minAvailableMarker = -3;

  /// App-Kontingent [gb] in Byte (höchstens 2^40, exakt).
  ///
  /// Wirft [ArgumentError], wenn [gb] außerhalb [minGb] bis [maxGb] liegt; es entsteht dann kein Byte-Wert. O(1).
  static int appBytes(int gb) {
    if (gb < minGb || gb > maxGb) throw ArgumentError('1 bis 1024 erwartet', 'gb');
    return gb * bytesPerGb;
  }

  /// Wirksame Grenze: das kleinere von App-Kontingent [appGb] und Server (`used + available`); bei [available] −1,
  /// −2 oder −3 (keine Angabe des Servers) nur das App-Kontingent.
  ///
  /// Wirft [ArgumentError] bei ungültigem [appGb] ([appBytes]), bei [used] unter 0 und bei [available] unter −3
  /// (fail-closed, kein stilles „nur App-Kontingent“) oder bei Werten über 2^53 − 1. O(1).
  static int effectiveLimit(int appGb, int used, int available) {
    final app = appBytes(appGb);
    _checkServerValues(used, available);
    if (available < 0) return app;
    return available >= app - used ? app : used + available;
  }

  /// `true`, wenn der Server weniger Platz bietet als das App-Kontingent (`used + available` < App-Kontingent);
  /// `false` bei Gleichheit und bei [available] −1, −2 oder −3.
  ///
  /// Wirft [ArgumentError] wie [effectiveLimit]. O(1).
  static bool serverBelowApp(int appGb, int used, int available) {
    final app = appBytes(appGb);
    _checkServerValues(used, available);
    if (available < 0) return false;
    return available < app - used;
  }

  /// `true`, wenn ein neuer Inhalt mit [enc] Byte bei [used] belegten Byte unter die Grenze [limit] passt
  /// (`used + enc ≤ limit`). Nur neue Inhalte werden so geprüft; Löschen und Umbenennen sperrt das Kontingent nie.
  ///
  /// Überlauffrei verglichen (`enc ≤ limit − used`, nie `used + enc`). Wirft [ArgumentError], wenn ein Wert unter 0
  /// oder über 2^53 − 1 liegt; die Meldung nennt den Wert nicht. O(1).
  static bool checkUpload(int used, int enc, int limit) {
    _checkByteCount(used, 'used');
    _checkByteCount(enc, 'enc');
    _checkByteCount(limit, 'limit');
    return used <= limit && enc <= limit - used;
  }

  /// Summe von `enc` der lebenden Dateien von [manifest]; Ordner und Löschmarken zählen nicht. Nur zur Anzeige: Bei
  /// feindlichen Manifesten über 2^53 im Web ungenau, die Prüfung stützt sich auf die Angaben des Servers. O(n).
  static int usageByArea(StorageManifest manifest) {
    var sum = 0;
    for (final entry in manifest.entries) {
      final enc = entry.enc;
      if (entry.isLive && entry.isFile && enc != null) sum += enc;
    }
    return sum;
  }

  static void _checkServerValues(int used, int available) {
    _checkByteCount(used, 'used');
    if (available < _minAvailableMarker || available > storageMaxExactInt) {
      throw ArgumentError('-3 bis 2^53 - 1 erwartet', 'available');
    }
  }

  static void _checkByteCount(int value, String name) {
    if (value < 0 || value > storageMaxExactInt) throw ArgumentError('0 bis 2^53 - 1 erwartet', name);
  }
}

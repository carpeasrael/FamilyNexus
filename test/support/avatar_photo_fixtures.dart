import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Erzeugt ein gültiges Baseline-JPEG für die Avatar-Foto-Tests (#434).
Uint8List jpegBytes({int width = 64, int height = 48, int quality = 70, bool noisy = false}) {
  final image = img.Image(width: width, height: height);
  var seed = 7;
  for (final p in image) {
    if (noisy) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      p
        ..r = seed & 255
        ..g = (seed >> 8) & 255
        ..b = (seed >> 16) & 255;
    } else {
      p
        ..r = 200
        ..g = (p.x * 255 ~/ width)
        ..b = (p.y * 255 ~/ height);
    }
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: quality));
}

/// Stelle (Index des Markerbytes `FF`) des ersten Segments mit dem Marker [marker], oder -1.
int segmentAt(Uint8List b, int marker) {
  var i = 2;
  while (i + 3 < b.length && b[i] == 0xFF) {
    final m = b[i + 1];
    if (m == marker) return i;
    if (m == 0xDA) return -1;
    i += 2 + ((b[i + 2] << 8) | b[i + 3]);
  }
  return -1;
}

/// Kopf eines verlustfreien WebP mit den Maßen [width] × [height], die Bilddaten fehlen (#704). Bestehen die Maße die
/// Prüfung, endet das Dekodieren mit „nicht lesbar“, sonst mit „zu viele Pixel“. So lässt sich die Grenze von 50 MP
/// prüfen, ohne 50 MP zu dekodieren.
Uint8List webpHeader(int width, int height) {
  final b = Uint8List.fromList(base64Decode('UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==').sublist(0, 30));
  // Hinter `VP8L`, Länge und Signatur 0x2F: 14 Bit Breite − 1, 14 Bit Höhe − 1.
  ByteData.sublistView(b).setUint32(21, (width - 1) | (height - 1) << 14, Endian.little);
  return b;
}

/// Maße an der Grenze von Avatar- und Bon-Foto (#704): Handyfotos mit 12, 24 und 48 MP, genau 50 000 000 Pixel, volle Seite.
const List<(int, int)> sizesWithinLimit = <(int, int)>[(4032, 3024), (5712, 4284), (8064, 6048), (8160, 6120), (8000, 6250), (8192, 6103)];

/// Zuerst der kleinste Wert über 50 000 000 mit erlaubten Seiten; 8160 × 6144 liefern manche Geräte mit „50 MP“.
const List<(int, int)> sizesOverLimit = <(int, int)>[(6182, 8088), (8000, 6251), (8192, 6104), (8160, 6144), (8193, 8193)];

/// Ein JPEG-Segment: Marker plus Länge plus Inhalt.
Uint8List segment(int marker, List<int> payload) {
  final len = payload.length + 2;
  return Uint8List.fromList(<int>[0xFF, marker, len >> 8, len & 255, ...payload]);
}

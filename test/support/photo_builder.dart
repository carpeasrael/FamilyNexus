import 'dart:convert';
import 'dart:typed_data';

/// Bausteine für Bilder mit Metadaten (#626): fügt Segmente bzw. Blöcke in ein vorhandenes Bild ein.
Uint8List cat(Iterable<List<int>> parts) => Uint8List.fromList(<int>[for (final p in parts) ...p]);

List<int> be16(int v) => <int>[v >> 8 & 255, v & 255];
List<int> be32(int v) => <int>[...be16(v >> 16), ...be16(v & 0xFFFF)];
List<int> le32(int v) => be32(v).reversed.toList();

/// JPEG-Segment mit Länge.
Uint8List seg(int marker, List<int> data) => cat(<List<int>>[<int>[0xFF, marker], be16(data.length + 2), data]);

/// Klartext, der in keinem Ergebnis stehen darf (Ort, Kamera).
const String gpsText = 'GPS-52.5200N-13.4050E';
const String cameraText = 'Kamera-Modell-X';

/// TIFF mit Kameratext, GPS-Text und (falls angegeben) Ausrichtung. [type] 3 = SHORT, 4 = LONG.
Uint8List tiff({int? orientation, bool little = false, int type = 3, int count = 1}) {
  List<int> n16(int v) => little ? be16(v).reversed.toList() : be16(v);
  List<int> n32(int v) => little ? le32(v) : be32(v);
  final n = orientation == null ? 1 : 2;
  final dataAt = 8 + 2 + 12 * n + 4;
  final text = latin1.encode('$cameraText $gpsText\x00');
  return cat(<List<int>>[
    little ? <int>[0x49, 0x49] : <int>[0x4D, 0x4D], n16(42), n32(8), //
    n16(n),
    n16(0x010F), n16(2), n32(text.length), n32(dataAt),
    if (orientation != null) ...<List<int>>[
      n16(0x0112), n16(type), n32(count),
      if (type == 3) ...<List<int>>[n16(orientation), n16(0)] else n32(orientation),
    ],
    n32(0), text,
  ]);
}

Uint8List exifSegment({int? orientation, bool little = false, int type = 3, int count = 1}) =>
    seg(0xE1, cat(<List<int>>[latin1.encode('Exif\x00\x00'), tiff(orientation: orientation, little: little, type: type, count: count)]));

/// Fügt [insert] an der Stelle [at] ein.
Uint8List splice(Uint8List b, int at, List<int> insert) =>
    cat(<List<int>>[Uint8List.sublistView(b, 0, at), insert, Uint8List.sublistView(b, at)]);

/// Hinter dem `JFIF`-Block (18 Byte ab Byte 2) der Beispielbilder.
const int afterJfif = 20;

/// Segmente eines JPEG: Marker, Stelle und Inhalt ohne Länge; `0` steht für die Bilddaten hinter `SOS`.
List<({int marker, int at, Uint8List data})> jpegSegments(Uint8List b) {
  final out = <({int marker, int at, Uint8List data})>[];
  var i = 2;
  while (true) {
    if (b[i] != 0xFF) throw StateError('kein Marker bei $i');
    final m = b[i + 1];
    if (m == 0xD9) {
      out.add((marker: m, at: i, data: Uint8List(0)));
      return out;
    }
    final len = b[i + 2] << 8 | b[i + 3];
    out.add((marker: m, at: i, data: Uint8List.sublistView(b, i + 4, i + 2 + len)));
    i += 2 + len;
    if (m == 0xDA) {
      final start = i;
      while (!(b[i] == 0xFF && b[i + 1] != 0 && !(b[i + 1] >= 0xD0 && b[i + 1] <= 0xD7))) {
        i++;
      }
      out.add((marker: 0, at: start, data: Uint8List.sublistView(b, start, i)));
    }
  }
}

/// Setzt Breite und Höhe im Bildkopf eines JPEG.
Uint8List jpegWithSize(Uint8List b, int width, int height) {
  final sof = jpegSegments(b).firstWhere((s) => s.marker >= 0xC0 && s.marker <= 0xCF && s.marker != 0xC4 && s.marker != 0xCC);
  return Uint8List.fromList(b)..setRange(sof.at + 5, sof.at + 9, <int>[...be16(height), ...be16(width)]);
}

/// PNG-Block; die Prüfsumme ist beliebig, das Bereinigen prüft sie nicht.
Uint8List pngChunk(String type, List<int> data) => cat(<List<int>>[be32(data.length), latin1.encode(type), data, <int>[1, 2, 3, 4]]);

List<({String type, int at, Uint8List raw})> pngChunks(Uint8List b) {
  final out = <({String type, int at, Uint8List raw})>[];
  for (var i = 8; i < b.length;) {
    final len = ByteData.sublistView(b).getUint32(i);
    out.add((type: latin1.decode(b.sublist(i + 4, i + 8)), at: i, raw: Uint8List.sublistView(b, i, i + 12 + len)));
    i += 12 + len;
  }
  return out;
}

/// WebP-Block samt Füllbyte.
Uint8List webpChunk(String type, List<int> data) =>
    cat(<List<int>>[latin1.encode(type), le32(data.length), data, if (data.length.isOdd) <int>[0]]);

List<({String type, Uint8List data})> webpChunks(Uint8List b) {
  final out = <({String type, Uint8List data})>[];
  for (var i = 12; i < b.length;) {
    final len = ByteData.sublistView(b).getUint32(i + 4, Endian.little);
    out.add((type: latin1.decode(b.sublist(i, i + 4)), data: Uint8List.sublistView(b, i + 8, i + 8 + len)));
    i += 8 + len + len % 2;
  }
  return out;
}

Uint8List webp(Iterable<List<int>> chunks) {
  final body = cat(chunks);
  return cat(<List<int>>[latin1.encode('RIFF'), le32(body.length + 4), latin1.encode('WEBP'), body]);
}

/// `VP8X` mit Kennbits (0x20 Farbprofil, 0x10 Transparenz, 0x08 EXIF, 0x04 XMP, 0x02 Animation).
Uint8List vp8x(int flags, {int width = 48, int height = 32}) => webpChunk('VP8X', <int>[
      flags, 0, 0, 0, //
      ...le32(width - 1).take(3), ...le32(height - 1).take(3),
    ]);

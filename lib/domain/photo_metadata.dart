import 'dart:typed_data';

import 'attachment_policy.dart';

/// Die Datei ist kein unterstütztes Bild, oder ihr Aufbau lässt sich nicht sicher lesen: Das Foto wird nicht gesendet.
class PhotoMetadataException implements Exception {
  const PhotoMetadataException();
}

/// Das Foto hat mehr als [PhotoMetadata.maxPixels] Bildpunkte.
class PhotoTooManyPixelsException implements Exception {
  const PhotoTooManyPixelsException();
}

/// Entfernt Orts-, Kamera- und andere Metadaten aus einem Foto, ohne es neu zu kodieren (#626, E-19).
///
/// Behaltensliste statt Verbotsliste: Es bleibt nur, was für die Anzeige nötig ist (Bilddaten, Farbprofil, Ausrichtung).
/// Alles hinter dem Bildende fällt weg (angehängte Einzelbilder mit eigenem EXIF, Motion Photo). Was sich nicht sicher
/// lesen lässt, wirft [PhotoMetadataException]. GIF bleibt unverändert.
class PhotoMetadata {
  const PhotoMetadata._();

  /// Deckt 48-Megapixel-Fotos (8064 × 6048). Beim Senden wird das Bild für das Vorschaubild ganz dekodiert.
  static const int maxPixels = 50000000;

  static const Map<String, String> _extensions = <String, String>{
    'image/jpeg': '.jpg',
    'image/png': '.png',
    'image/gif': '.gif',
    'image/webp': '.webp',
  };

  /// Macht ein gewähltes Foto fertig zum Senden: Format aus dem Inhalt, passende Endung, keine Metadaten.
  static ({String name, Uint8List bytes}) prepare(String name, Uint8List bytes) {
    final mime = mimeOf(bytes);
    if (mime == null) throw const PhotoMetadataException();
    return (name: alignName(AttachmentPolicy.sanitizeFileName(name), mime), bytes: strip(bytes, mime));
  }

  /// Format aus den ersten Bytes, `null` = keines der vier unterstützten.
  static String? mimeOf(Uint8List b) {
    if (_has(b, 0, const <int>[0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (_has(b, 0, _pngSignature)) return 'image/png';
    if (_hasText(b, 0, 'GIF87a') || _hasText(b, 0, 'GIF89a')) return 'image/gif';
    if (_hasText(b, 0, 'RIFF') && _hasText(b, 8, 'WEBP')) return 'image/webp';
    return null;
  }

  /// Gleicht die Endung an [mime] an, wenn sie fehlt oder nicht passt. Eine passende (`.jpeg`) bleibt.
  static String alignName(String name, String mime) {
    if (AttachmentPolicy.mimeForName(name) == mime) return name;
    final dot = name.lastIndexOf('.');
    // Ein langer Rest hinter einem Punkt ist keine Endung, sondern Teil des Namens.
    final stem = dot > 0 && name.length - dot - 1 <= 10 ? name.substring(0, dot) : name;
    return '$stem${_extensions[mime]!}';
  }

  /// Liefert das Bild ohne Metadaten. [mime] stammt aus [mimeOf].
  static Uint8List strip(Uint8List bytes, String mime) => switch (mime) {
        'image/jpeg' => _Jpeg(bytes).strip(),
        'image/png' => _stripPng(bytes),
        'image/webp' => _stripWebp(bytes),
        'image/gif' => _checkGif(bytes),
        _ => throw const PhotoMetadataException(),
      };

  // ---- PNG ----

  static const List<int> _pngSignature = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

  static const Set<String> _pngKeep = <String>{
    'IHDR', 'PLTE', 'IDAT', 'IEND', 'tRNS', 'gAMA', 'cHRM', 'sRGB', 'iCCP', 'cICP', 'mDCV', 'cLLI', 'sBIT', 'bKGD', 'pHYs', //
    'acTL', 'fcTL', 'fdAT', // bewegtes PNG
  };

  static Uint8List _stripPng(Uint8List b) {
    final d = ByteData.sublistView(b);
    final out = BytesBuilder(copy: false)..add(_view(b, 0, 8));
    var i = 8;
    var hasData = false;
    while (true) {
      if (i + 12 > b.length) throw const PhotoMetadataException();
      final len = d.getUint32(i);
      final type = String.fromCharCodes(b, i + 4, i + 8);
      if ((type == 'IHDR') != (i == 8)) throw const PhotoMetadataException(); // genau einmal, am Anfang
      if (type == 'IHDR') {
        if (len != 13 || i + 16 > b.length) throw const PhotoMetadataException();
        _checkSize(d.getUint32(i + 8), d.getUint32(i + 12));
      }
      final end = i + 12 + len;
      if (end > b.length) throw const PhotoMetadataException();
      if (_pngKeep.contains(type)) {
        out.add(_view(b, i, end));
      } else if (b[i + 4] & 0x20 == 0) {
        throw const PhotoMetadataException(); // unbekannt, aber zum Anzeigen nötig (Großbuchstabe am Anfang)
      }
      if (type == 'IDAT') hasData = true;
      if (type == 'IEND') {
        if (len != 0) throw const PhotoMetadataException();
        break;
      }
      i = end;
    }
    if (!hasData) throw const PhotoMetadataException();
    return out.toBytes();
  }

  // ---- WebP ----

  static const Set<String> _webpKeep = <String>{'VP8 ', 'VP8L', 'VP8X', 'ALPH', 'ANIM', 'ANMF', 'ICCP'};
  static const int _webpExifFlag = 0x08;
  static const int _webpXmpFlag = 0x04;

  static Uint8List _stripWebp(Uint8List b) {
    if (b.length < 20) throw const PhotoMetadataException();
    final d = ByteData.sublistView(b);
    final first = String.fromCharCodes(b, 12, 16);
    // Maße vor dem Aufbau prüfen: Ein zu großes Foto soll auch so gemeldet werden.
    final size = _webpSize(b, d, first, 20);
    if (size == null) throw const PhotoMetadataException();
    _checkSize(size.width, size.height);
    final end = 8 + d.getUint32(4, Endian.little);
    if (end > b.length) throw const PhotoMetadataException();

    final body = BytesBuilder(copy: false);
    Uint8List? header;
    int? orientation;
    var seenExif = false;
    var images = 0;
    var frames = 0;
    var i = 12;
    while (i < end) {
      if (i + 8 > end) throw const PhotoMetadataException();
      final type = String.fromCharCodes(b, i, i + 4);
      final len = d.getUint32(i + 4, Endian.little);
      final data = i + 8;
      final next = data + len;
      if (next > end) throw const PhotoMetadataException();
      if (type == 'VP8X') {
        if (i != 12 || len != 10) throw const PhotoMetadataException();
        header = Uint8List.fromList(_view(b, i, next));
      } else if (_webpKeep.contains(type)) {
        if (type == 'VP8 ' || type == 'VP8L') {
          images++;
          final own = _webpSize(b, d, type, data);
          if (own != size) throw const PhotoMetadataException();
        }
        if (type == 'ANMF') frames++;
        body.add(_view(b, i, next));
        if (len.isOdd) body.addByte(0);
      } else if (type == 'EXIF' && !seenExif) {
        // Der Dekoder wertet nur den ersten EXIF-Block aus, und nur ohne das Präfix „Exif“ des JPEG-Formats.
        seenExif = true;
        orientation = _tiffOrientation(b, data, next);
      }
      i = next + (len.isOdd ? 1 : 0);
    }
    if (images > 1 || (images == 0 && frames == 0)) throw const PhotoMetadataException();

    if (header != null) {
      final keep = orientation != null && header[8] & _webpExifFlag != 0;
      header[8] &= ~_webpXmpFlag;
      if (keep) {
        final tiff = _minimalTiff(orientation);
        body
          ..add('EXIF'.codeUnits)
          ..add(_uint32le(tiff.length))
          ..add(tiff);
      } else {
        header[8] &= ~_webpExifFlag;
      }
    }
    final out = BytesBuilder(copy: false)
      ..add('RIFF'.codeUnits)
      ..add(_uint32le(4 + (header?.length ?? 0) + body.length))
      ..add('WEBP'.codeUnits);
    if (header != null) out.add(header);
    out.add(body.takeBytes());
    return out.toBytes();
  }

  /// Maße aus dem Kopf des Blocks [type], dessen Daten bei [p] beginnen; `null` = nicht lesbar.
  static ({int width, int height})? _webpSize(Uint8List b, ByteData d, String type, int p) {
    int u24(int at) => b[at] | b[at + 1] << 8 | b[at + 2] << 16;
    switch (type) {
      case 'VP8X':
        if (p + 10 > b.length) return null;
        return (width: u24(p + 4) + 1, height: u24(p + 7) + 1);
      case 'VP8 ':
        if (p + 10 > b.length || b[p] & 1 != 0 || !_has(b, p + 3, const <int>[0x9D, 0x01, 0x2A])) return null;
        return (width: d.getUint16(p + 6, Endian.little) & 0x3FFF, height: d.getUint16(p + 8, Endian.little) & 0x3FFF);
      case 'VP8L':
        if (p + 5 > b.length || b[p] != 0x2F) return null;
        final bits = d.getUint32(p + 1, Endian.little);
        return (width: (bits & 0x3FFF) + 1, height: ((bits >> 14) & 0x3FFF) + 1);
      default:
        return null;
    }
  }

  // ---- GIF ----

  static Uint8List _checkGif(Uint8List b) {
    if (b.length < 13) throw const PhotoMetadataException();
    final d = ByteData.sublistView(b);
    _checkSize(d.getUint16(6, Endian.little), d.getUint16(8, Endian.little));
    return b;
  }

  // ---- gemeinsam ----

  static void _checkSize(int width, int height) {
    if (width == 0 || height == 0) throw const PhotoMetadataException();
    // Einzeln zuerst: PNG erlaubt so große Angaben, dass das Produkt überliefe.
    if (width > maxPixels || height > maxPixels || width * height > maxPixels) throw const PhotoTooManyPixelsException();
  }

  /// Ausrichtung 2 bis 8 aus dem ersten Verzeichnis eines TIFF-Kopfs in `[start, end)`. `null` = keine, 1 oder nicht lesbar.
  /// So eng wie der Bilddekoder: Kennung 0x0112, Typ SHORT, genau ein Wert.
  static int? _tiffOrientation(Uint8List b, int start, int end) {
    if (end - start < 8) return null;
    final d = ByteData.sublistView(b, start, end);
    final Endian e;
    if (_has(b, start, const <int>[0x49, 0x49, 0x2A, 0x00])) {
      e = Endian.little;
    } else if (_has(b, start, const <int>[0x4D, 0x4D, 0x00, 0x2A])) {
      e = Endian.big;
    } else {
      return null;
    }
    final ifd = d.getUint32(4, e);
    if (ifd + 2 > d.lengthInBytes) return null;
    final count = d.getUint16(ifd, e);
    for (var k = 0; k < count; k++) {
      final at = ifd + 2 + 12 * k;
      if (at + 12 > d.lengthInBytes) return null;
      if (d.getUint16(at, e) != 0x0112) continue;
      if (d.getUint16(at + 2, e) != 3 || d.getUint32(at + 4, e) != 1) return null;
      final value = d.getUint16(at + 8, e);
      return value >= 2 && value <= 8 ? value : null;
    }
    return null;
  }

  /// TIFF mit genau einem Eintrag, der Ausrichtung.
  static Uint8List _minimalTiff(int orientation) => Uint8List.fromList(<int>[
        0x4D, 0x4D, 0x00, 0x2A, 0, 0, 0, 8, // Kopf, Verzeichnis ab Byte 8
        0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation, 0, 0, // ein Eintrag
        0, 0, 0, 0, // kein weiteres Verzeichnis
      ]);

  static Uint8List _uint32le(int v) => Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little);

  static Uint8List _view(Uint8List b, int start, int end) => Uint8List.sublistView(b, start, end);

  static bool _has(Uint8List b, int at, List<int> want) {
    if (at + want.length > b.length) return false;
    for (var k = 0; k < want.length; k++) {
      if (b[at + k] != want[k]) return false;
    }
    return true;
  }

  static bool _hasText(Uint8List b, int at, String want) => _has(b, at, want.codeUnits);
}

/// Durchlauf durch ein JPEG von `SOI` bis zum ersten `EOI`, auch durch die Bilddaten und zwischen den Scans.
class _Jpeg {
  _Jpeg(this._b);

  final Uint8List _b;
  final List<Uint8List> _parts = <Uint8List>[
    Uint8List.fromList(const <int>[0xFF, 0xD8]),
  ];

  /// Stelle in [_parts] für die Ausrichtung: hinter dem ersten `JFIF`-Block, sonst hinter `SOI`.
  int _anchor = 1;
  bool _sawJfif = false;
  bool _sawExif = false;
  bool _sawFrame = false;
  bool _sawScan = false;
  int? _orientation;

  static const int _sos = 0xDA;
  static const int _eoi = 0xD9;
  static const int _app0 = 0xE0;
  static const int _app1 = 0xE1;
  static const int _app2 = 0xE2;
  static const int _app14 = 0xEE;
  static const int _com = 0xFE;

  /// Tabellen und Angaben zum Dekodieren: DHT, DAC, DQT, DNL, DRI.
  static const Set<int> _tables = <int>{0xC4, 0xCC, 0xDB, 0xDC, 0xDD};

  /// Bildkopf `SOF0` bis `SOF15`; C4, C8 und CC haben eine andere Bedeutung.
  static bool _isFrame(int m) => m >= 0xC0 && m <= 0xCF && m != 0xC4 && m != 0xC8 && m != 0xCC;

  Uint8List strip() {
    var i = 2;
    while (true) {
      if (i >= _b.length || _b[i] != 0xFF) throw const PhotoMetadataException();
      while (i < _b.length && _b[i] == 0xFF) {
        i++; // Füllbytes vor dem Marker
      }
      if (i >= _b.length) throw const PhotoMetadataException();
      final m = _b[i++];
      if (m == _eoi) break;
      if (!_isKnown(m) || i + 2 > _b.length) throw const PhotoMetadataException();
      final len = _b[i] << 8 | _b[i + 1];
      // Ein Bildkopf nennt die Maße vorn: Ein zu großes Foto wird auch dann so gemeldet, wenn der Rest fehlt.
      if (_isFrame(m)) _readFrame(i);
      if (len < 2 || i + len > _b.length) throw const PhotoMetadataException();
      _segment(m, i, len);
      i += len;
      if (m == _sos) i = _scanData(i);
    }
    if (!_sawScan) throw const PhotoMetadataException();
    final orientation = _orientation;
    if (orientation != null) _parts.insert(_anchor, _exif(orientation));
    final out = BytesBuilder(copy: false);
    _parts.forEach(out.add);
    out.add(const <int>[0xFF, _eoi]);
    return out.toBytes();
  }

  /// Alles andere (zweites `SOI`, `DHP`, `EXP`, `JPGn`, `RES`, `TEM`, `RSTn` außerhalb eines Scans) wird nicht gelesen.
  static bool _isKnown(int m) => _isFrame(m) || _tables.contains(m) || m == _sos || m == _com || (m >= _app0 && m <= 0xEF);

  void _readFrame(int i) {
    if (_sawFrame || i + 8 > _b.length) throw const PhotoMetadataException();
    _sawFrame = true;
    // Höhe 0 (sie stünde dann hinter dem ersten Scan in `DNL`) gilt als nicht lesbar.
    PhotoMetadata._checkSize(_b[i + 5] << 8 | _b[i + 6], _b[i + 3] << 8 | _b[i + 4]);
  }

  /// Übernimmt das Segment, dessen Länge [len] bei [i] steht, ganz, gekürzt oder gar nicht.
  void _segment(int m, int i, int len) {
    bool id(String text) => len >= 2 + text.length && PhotoMetadata._hasText(_b, i + 2, text);
    if (_isFrame(m) || _tables.contains(m)) {
      _keep(m, i, len);
    } else if (m == _sos) {
      if (!_sawFrame) throw const PhotoMetadataException();
      _sawScan = true;
      _keep(m, i, len);
    } else if (m == _app0 && id('JFIF\x00')) {
      _jfif(i, len);
    } else if (m == _app1 && id('Exif\x00') && !_sawExif && !_sawScan) {
      // Nur das erste EXIF vor den Bilddaten zählt, wie im Bilddekoder.
      _sawExif = true;
      _orientation = PhotoMetadata._tiffOrientation(_b, i + 8, i + len);
    } else if (m == _app2 && id('ICC_PROFILE\x00')) {
      _keep(m, i, len);
    } else if (m == _app14 && id('Adobe') && len >= 14) {
      // Steuert die Farbumrechnung. Feste Länge, ein längerer Rest fällt weg.
      _parts.add(Uint8List.fromList(<int>[0xFF, m, 0, 14, ...PhotoMetadata._view(_b, i + 2, i + 14)]));
    }
  }

  void _keep(int m, int i, int len) => _parts
    ..add(Uint8List.fromList(<int>[0xFF, m]))
    ..add(PhotoMetadata._view(_b, i, i + len));

  /// `JFIF` ohne eingebettetes Vorschaubild: Es kann das Bild vor einem Zuschnitt zeigen.
  void _jfif(int i, int len) {
    if (len < 16) throw const PhotoMetadataException();
    _parts.add(Uint8List.fromList(<int>[0xFF, _app0, 0, 16, ...PhotoMetadata._view(_b, i + 2, i + 14), 0, 0]));
    if (!_sawJfif && !_sawScan) _anchor = _parts.length;
    _sawJfif = true;
  }

  /// Übernimmt die Bilddaten ab [start] unverändert und liefert die Stelle des nächsten Markers.
  int _scanData(int start) {
    var i = start;
    while (true) {
      while (i < _b.length && _b[i] != 0xFF) {
        i++;
      }
      final marker = i;
      while (i < _b.length && _b[i] == 0xFF) {
        i++;
      }
      if (i >= _b.length) throw const PhotoMetadataException(); // Bildende fehlt
      final m = _b[i];
      if (m == 0x00 || (m >= 0xD0 && m <= 0xD7)) continue; // gestopftes Byte oder Neustart: gehört zu den Daten
      _parts.add(PhotoMetadata._view(_b, start, marker));
      return marker;
    }
  }

  static Uint8List _exif(int orientation) {
    final tiff = PhotoMetadata._minimalTiff(orientation);
    return Uint8List.fromList(<int>[0xFF, _app1, 0, 8 + tiff.length, ...'Exif\x00\x00'.codeUnits, ...tiff]);
  }
}

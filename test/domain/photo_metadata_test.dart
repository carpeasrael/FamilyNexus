import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:family_nexus/domain/attachment_policy.dart';
import 'package:family_nexus/domain/photo_metadata.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/photo_builder.dart';
import '../support/photo_samples.dart';

const _jpeg = 'image/jpeg';
const _png = 'image/png';
const _webp = 'image/webp';

final _broken = throwsA(isA<PhotoMetadataException>());
final _tooMany = throwsA(isA<PhotoTooManyPixelsException>());

/// Was die Engine zeigt: Maße (nach Ausrichtung) und Bildpunkte des ersten Bildes.
Future<(int, int, String)> _shown(Uint8List b) async {
  final codec = await ui.instantiateImageCodec(b);
  final image = (await codec.getNextFrame()).image;
  final data = (await image.toByteData())!;
  final result = (image.width, image.height, base64Encode(data.buffer.asUint8List()));
  image.dispose();
  codec.dispose();
  return result;
}

bool _contains(Uint8List b, String text) => latin1.decode(b).contains(text);

void _noTraces(Uint8List b) {
  for (final t in <String>[gpsText, cameraText, 'xap/1.0', 'Photoshop', 'geheim']) {
    expect(_contains(b, t), isFalse, reason: t);
  }
}

List<int> _markers(Uint8List b) => <int>[for (final s in jpegSegments(b)) if (s.marker != 0) s.marker];

List<String> _scans(Uint8List b) => <String>[for (final s in jpegSegments(b)) if (s.marker == 0) base64Encode(s.data)];

/// Ausrichtung im Ergebnis; `null` = kein EXIF. Verlangt, dass außer ihr nichts drinsteht.
int? _jpegOrientation(Uint8List b) {
  final app1 = jpegSegments(b).where((s) => s.marker == 0xE1).toList();
  if (app1.isEmpty) return null;
  final d = app1.single.data;
  expect(d.length, 32);
  expect(latin1.decode(d.sublist(0, 6)), 'Exif\x00\x00');
  expect(d.sublist(6, 24), <int>[0x4D, 0x4D, 0, 42, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1]);
  expect(d.sublist(26), everyElement(0));
  return d[24] << 8 | d[25];
}

void main() {
  final xmp = seg(0xE1, latin1.encode('http://ns.adobe.com/xap/1.0/\x00<x>$gpsText</x>'));
  final iptc = seg(0xED, latin1.encode('Photoshop 3.0\x00geheim'));
  final comment = seg(0xFE, latin1.encode('geheim'));
  final mpf = seg(0xE2, latin1.encode('MPF\x00geheim'));
  List<int> icc(int part, int of) => seg(0xE2, <int>[...latin1.encode('ICC_PROFILE\x00'), part, of, ...List<int>.filled(40, part)]);
  final adobe = seg(0xEE, <int>[...latin1.encode('Adobe'), 0, 100, 0, 0, 0, 0, 1]);

  group('JPEG', () {
    for (final (name, sample) in <(String, Uint8List)>[
      ('ein Scan', PhotoSamples.jpegSequential),
      ('progressiv', PhotoSamples.jpegProgressive),
      ('mit Neustart-Markern', PhotoSamples.jpegRestart),
    ]) {
      test('$name: Metadaten weg, Farbprofil und Adobe bleiben, Bildpunkte und Scans gleich', () async {
        final input = splice(sample, afterJfif, cat(<List<int>>[exifSegment(orientation: 6), xmp, iptc, comment, mpf, icc(1, 2), icc(2, 2), adobe]));
        final out = PhotoMetadata.strip(input, _jpeg);
        _noTraces(out);
        expect(_jpegOrientation(out), 6);
        expect(_markers(out).where((m) => m == 0xE2), hasLength(2));
        final profile = jpegSegments(out).where((s) => s.marker == 0xE2).toList();
        expect(profile.map((s) => s.data[12]), <int>[1, 2]);
        expect(profile.first.data, icc(1, 2).skip(4));
        expect(jpegSegments(out).singleWhere((s) => s.marker == 0xEE).data, adobe.skip(4));
        expect(_markers(out).where((m) => m == 0xED || m == 0xFE), isEmpty);
        expect(_scans(out), _scans(sample));
        final shown = await _shown(input);
        expect((shown.$1, shown.$2), (32, 48), reason: 'gedreht');
        expect(await _shown(out), shown);
      });

      test('$name: ohne Metadaten bleibt die Datei Byte für Byte gleich', () {
        expect(PhotoMetadata.strip(sample, _jpeg), sample);
      });
    }

    test('zwischen den Scans: Kommentar, EXIF und XMP weg, Bildpunkte gleich', () async {
      final sample = PhotoSamples.jpegProgressive;
      final scans = jpegSegments(sample).where((s) => s.marker == 0xDA).toList();
      var input = sample;
      for (final s in scans.skip(1).toList().reversed) {
        input = splice(input, s.at, cat(<List<int>>[comment, exifSegment(orientation: 6), xmp]));
      }
      final out = PhotoMetadata.strip(input, _jpeg);
      _noTraces(out);
      expect(out, sample, reason: 'EXIF hinter dem ersten Scan zählt auch für die Ausrichtung nicht');
      expect(await _shown(out), await _shown(input));
    });

    test('arithmetisch kodiert: Aufbau und Scans bleiben, Metadaten weg', () {
      final sample = PhotoSamples.jpegArithmetic;
      expect(_markers(sample), contains(0xCC));
      expect(PhotoMetadata.strip(splice(sample, afterJfif, cat(<List<int>>[exifSegment(), comment])), _jpeg), sample);
    });

    test('hinter dem Bildende wird abgeschnitten (angehängtes Bild mit eigenem EXIF, Video)', () {
      final second = splice(PhotoSamples.jpegSequential, afterJfif, exifSegment(orientation: 3));
      final input = cat(<List<int>>[PhotoSamples.jpegSequential, second, latin1.encode('ftypmp42 geheim')]);
      expect(PhotoMetadata.strip(input, _jpeg), PhotoSamples.jpegSequential);
    });

    test('Vorschaubild im JFIF-Kopf und JFXX weg, Kopf bleibt gültig', () async {
      final sample = PhotoSamples.jpegSequential;
      final head = seg(0xE0, <int>[...latin1.encode('JFIF\x00'), 1, 2, 0, 0, 1, 0, 1, 2, 3, ...List<int>.filled(18, 0xAB)]);
      final jfxx = seg(0xE0, <int>[...latin1.encode('JFXX\x00'), 0x13, 1, 1, 9, 9, 9]);
      final input = cat(<List<int>>[<int>[0xFF, 0xD8], head, jfxx, sample.sublist(afterJfif)]);
      final out = PhotoMetadata.strip(input, _jpeg);
      expect(out, sample);
      expect(await _shown(out), await _shown(input));
    });

    test('zu kurzer JFIF-Kopf: nicht gesendet', () {
      final head = seg(0xE0, <int>[...latin1.encode('JFIF\x00'), 1, 2, 0, 0, 1]);
      expect(() => PhotoMetadata.strip(cat(<List<int>>[<int>[0xFF, 0xD8], head, PhotoSamples.jpegSequential.sublist(afterJfif)]), _jpeg), _broken);
    });

    group('Ausrichtung', () {
      final bare = cat(<List<int>>[<int>[0xFF, 0xD8], PhotoSamples.jpegSequential.sublist(afterJfif)]);

      for (var o = 1; o <= 8; o++) {
        for (final little in <bool>[true, false]) {
          test('$o (${little ? 'II' : 'MM'}) wirkt wie im Original, mit und ohne JFIF-Kopf', () async {
            for (final (base, at) in <(Uint8List, int)>[(PhotoSamples.jpegSequential, afterJfif), (bare, 2)]) {
              final input = splice(base, at, exifSegment(orientation: o, little: little));
              final out = PhotoMetadata.strip(input, _jpeg);
              _noTraces(out);
              expect(_jpegOrientation(out), o == 1 ? null : o);
              if (o > 1) expect(jpegSegments(out).firstWhere((s) => s.marker == 0xE1).at, at);
              expect(await _shown(out), await _shown(input));
            }
          });
        }
      }

      test('EXIF vor dem JFIF-Kopf: Ausrichtung steht im Ergebnis dahinter', () {
        final out = PhotoMetadata.strip(splice(PhotoSamples.jpegSequential, 2, exifSegment(orientation: 8)), _jpeg);
        expect(_markers(out).take(2), <int>[0xE0, 0xE1]);
        expect(_jpegOrientation(out), 8);
      });

      test('zwei JFIF-Köpfe: die Ausrichtung steht hinter dem ersten', () {
        final sample = PhotoSamples.jpegSequential;
        final head = Uint8List.sublistView(sample, 2, afterJfif);
        final out = PhotoMetadata.strip(splice(sample, afterJfif, cat(<List<int>>[head, exifSegment(orientation: 6)])), _jpeg);
        expect(_markers(out).take(3), <int>[0xE0, 0xE1, 0xE0]);
      });

      test('0, 9, kein Eintrag, falscher Typ, zwei Werte und unlesbares EXIF: keine Ausrichtung, kein Fehler', () async {
        for (final e in <List<int>>[
          exifSegment(orientation: 0),
          exifSegment(orientation: 9),
          exifSegment(),
          exifSegment(orientation: 6, type: 4),
          exifSegment(orientation: 6, count: 2),
          seg(0xE1, latin1.encode('Exif\x00')),
          seg(0xE1, latin1.encode('Exif\x00\x00')),
          seg(0xE1, latin1.encode('Exif\x00\x00XX*\x00\x08\x00\x00\x00geheim')),
          seg(0xE1, <int>[...latin1.encode('Exif\x00\x00MM\x00*'), 0xFF, 0xFF, 0xFF, 0xFF]),
          seg(0xE1, <int>[...latin1.encode('Exif\x00\x00MM\x00*'), 0, 0, 0, 8, 0xFF, 0xFF]),
        ]) {
          final input = splice(PhotoSamples.jpegSequential, afterJfif, e);
          final out = PhotoMetadata.strip(input, _jpeg);
          expect(out, PhotoSamples.jpegSequential);
          expect(await _shown(out), await _shown(input));
        }
      });

      test('zwei EXIF-Blöcke: der erste gilt', () async {
        final input = splice(PhotoSamples.jpegSequential, afterJfif, cat(<List<int>>[exifSegment(orientation: 6), exifSegment(orientation: 3)]));
        final out = PhotoMetadata.strip(input, _jpeg);
        expect(_jpegOrientation(out), 6);
        expect(await _shown(out), await _shown(input));
      });
    });

    test('Adobe-Block: ohne Kennung weg, zu lang auf die feste Länge gekürzt', () {
      final sample = PhotoSamples.jpegSequential;
      expect(PhotoMetadata.strip(splice(sample, afterJfif, seg(0xEE, latin1.encode('geheim-geheim'))), _jpeg), sample);
      final long = seg(0xEE, <int>[...adobe.skip(4), ...latin1.encode('geheim')]);
      expect(PhotoMetadata.strip(splice(sample, afterJfif, long), _jpeg), splice(sample, afterJfif, adobe));
    });

    test('Füllbytes vor einem Marker sind erlaubt', () {
      final sample = PhotoSamples.jpegProgressive;
      final sos = jpegSegments(sample).where((s) => s.marker == 0xDA).elementAt(1).at;
      expect(PhotoMetadata.strip(splice(splice(sample, sos, <int>[0xFF, 0xFF]), afterJfif, <int>[0xFF]), _jpeg), sample);
    });

    test('Marker außerhalb der Listen: nicht gesendet', () {
      final sample = PhotoSamples.jpegSequential;
      for (final extra in <List<int>>[
        seg(0xDE, <int>[0, 0]), seg(0xDF, <int>[0]), seg(0xC8, <int>[0]), seg(0xF0, <int>[0]), seg(0xF7, <int>[0]), //
        seg(0x02, <int>[0]), <int>[0xFF, 0x01], <int>[0xFF, 0xD0], <int>[0xFF, 0xD8], <int>[0xFF, 0x00], <int>[0x12],
      ]) {
        expect(() => PhotoMetadata.strip(splice(sample, afterJfif, extra), _jpeg), _broken, reason: '$extra');
      }
    });

    test('kaputter Aufbau: nicht gesendet', () {
      final sample = PhotoSamples.jpegSequential;
      final sof = jpegSegments(sample).firstWhere((s) => s.marker == 0xC0);
      final sofEnd = sof.at + 4 + sof.data.length;
      final sos = jpegSegments(sample).firstWhere((s) => s.marker == 0xDA);
      final cases = <String, Uint8List>{
        'ohne Bildende': Uint8List.sublistView(sample, 0, sample.length - 2),
        'im Scan abgeschnitten': Uint8List.sublistView(sample, 0, sos.at + 30),
        'im Kopf abgeschnitten': Uint8List.sublistView(sample, 0, 40),
        'endet mit FF': Uint8List.sublistView(sample, 0, sample.length - 1),
        'nur SOI': Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF]),
        'Ende ohne Scan': cat(<List<int>>[Uint8List.sublistView(sample, 0, sos.at), <int>[0xFF, 0xD9]]),
        'Scan ohne Bildkopf': cat(<List<int>>[Uint8List.sublistView(sample, 0, sof.at), Uint8List.sublistView(sample, sofEnd)]),
        'zweiter Bildkopf': splice(sample, sofEnd, Uint8List.sublistView(sample, sof.at, sofEnd)),
        'Breite 0': jpegWithSize(sample, 0, 32),
        'Höhe 0': jpegWithSize(sample, 48, 0),
        'Länge über das Dateiende': splice(sample, afterJfif, <int>[0xFF, 0xE5, 0xFF, 0xFF]),
        'Länge unter 2': splice(sample, afterJfif, <int>[0xFF, 0xE5, 0, 1]),
      };
      cases.forEach((name, b) => expect(() => PhotoMetadata.strip(b, _jpeg), _broken, reason: name));
    });
  });

  group('PNG', () {
    final sample = PhotoSamples.png;
    final idat = pngChunks(sample).firstWhere((c) => c.type == 'IDAT').at;
    final secrets = <Uint8List>[
      pngChunk('tEXt', latin1.encode('geheim')),
      pngChunk('zTXt', latin1.encode('geheim')),
      pngChunk('iTXt', latin1.encode('XML:com.adobe.xmp geheim')),
      pngChunk('eXIf', tiff(orientation: 6)),
      pngChunk('tIME', latin1.encode('geheim!')),
      pngChunk('prVt', latin1.encode('geheim')),
    ];

    test('Texte, EXIF, Zeit und Unbekanntes weg, Bildpunkte gleich', () async {
      final input = splice(splice(sample, sample.length - 12, cat(secrets)), idat, cat(secrets));
      final out = PhotoMetadata.strip(input, _png);
      _noTraces(out);
      final kept = <Uint8List>[
        for (final c in pngChunks(sample))
          if (<String>{'IHDR', 'PLTE', 'IDAT', 'IEND', 'pHYs', 'sBIT', 'gAMA', 'cHRM', 'sRGB'}.contains(c.type)) c.raw,
      ];
      expect(out, cat(<List<int>>[sample.sublist(0, 8), ...kept]), reason: 'behaltene Blöcke samt Prüfsumme unverändert');
      expect(await _shown(out), await _shown(sample));
    });

    test('Farbangaben und Animation bleiben, hinter dem Bildende wird abgeschnitten', () {
      final keep = <String>['tRNS', 'gAMA', 'cHRM', 'sRGB', 'iCCP', 'cICP', 'mDCV', 'cLLI', 'sBIT', 'bKGD', 'pHYs', 'acTL', 'fcTL', 'fdAT', 'PLTE'];
      final input = splice(sample, idat, cat(<List<int>>[for (final t in keep) pngChunk(t, <int>[1, 2, 3])]));
      final clean = PhotoMetadata.strip(input, _png);
      expect(pngChunks(clean).map((c) => c.type), containsAll(keep));
      expect(PhotoMetadata.strip(cat(<List<int>>[input, latin1.encode('geheim')]), _png), clean);
    });

    test('unbekannter Block, der zum Anzeigen nötig ist: nicht gesendet', () {
      expect(() => PhotoMetadata.strip(splice(sample, idat, pngChunk('CgBI', <int>[0])), _png), _broken);
    });

    test('kaputter Aufbau: nicht gesendet', () {
      final end = pngChunks(sample).last;
      final head = pngChunks(sample).first;
      final cases = <String, Uint8List>{
        'ohne Ende': Uint8List.sublistView(sample, 0, end.at),
        'abgeschnitten': Uint8List.sublistView(sample, 0, idat + 20),
        'nur Kennung': Uint8List.sublistView(sample, 0, 8),
        'ohne Bilddaten': cat(<List<int>>[sample.sublist(0, 8), head.raw, end.raw]),
        'ohne Kopf': cat(<List<int>>[sample.sublist(0, 8), sample.sublist(idat)]),
        'zweiter Kopf': splice(sample, idat, head.raw),
        'Ende mit Inhalt': cat(<List<int>>[Uint8List.sublistView(sample, 0, end.at), pngChunk('IEND', latin1.encode('geheim'))]),
        'falsche Kopflänge': cat(<List<int>>[sample.sublist(0, 8), pngChunk('IHDR', List<int>.filled(12, 1)), sample.sublist(idat)]),
        'Länge über das Dateiende': splice(sample, idat, <int>[0x7F, 0xFF, 0xFF, 0xFF, ...latin1.encode('tEXt')]),
        'Breite 0': Uint8List.fromList(sample)..setRange(16, 20, <int>[0, 0, 0, 0]),
      };
      cases.forEach((name, b) => expect(() => PhotoMetadata.strip(b, _png), _broken, reason: name));
    });
  });

  group('WebP', () {
    final image = webpChunks(PhotoSamples.webpLossy).single;
    final picture = webpChunk(image.type, image.data);
    final xmpChunk = webpChunk('XMP ', latin1.encode('<x>$gpsText</x>'));
    Uint8List exifChunk(List<int> data) => webpChunk('EXIF', data);

    test('einfache Dateien bleiben gleich, ein angehängter Block fällt weg', () async {
      for (final s in <Uint8List>[PhotoSamples.webpLossy, PhotoSamples.webpLossless]) {
        expect(PhotoMetadata.strip(s, _webp), s);
        final input = webp(<List<int>>[s.sublist(12), webpChunk('ABCD', latin1.encode('geheim!')), exifChunk(tiff(orientation: 6)), xmpChunk]);
        final out = PhotoMetadata.strip(input, _webp);
        expect(out, s, reason: 'ohne VP8X wertet die Engine EXIF nicht aus');
        expect(await _shown(out), await _shown(input));
      }
    });

    for (var o = 1; o <= 8; o++) {
      test('Ausrichtung $o bleibt, XMP und die übrigen Angaben fallen weg', () async {
        final input = webp(<List<int>>[vp8x(0x0C), picture, exifChunk(tiff(orientation: o, little: o.isEven)), xmpChunk]);
        final out = PhotoMetadata.strip(input, _webp);
        _noTraces(out);
        final chunks = webpChunks(out);
        expect(chunks.map((c) => c.type), <String>['VP8X', 'VP8 ', if (o > 1) 'EXIF']);
        expect(chunks.first.data[0], o > 1 ? 0x08 : 0);
        expect(ByteData.sublistView(out).getUint32(4, Endian.little), out.length - 8);
        final shown = await _shown(input);
        expect((shown.$1, shown.$2), o >= 5 ? (32, 48) : (48, 32));
        expect(await _shown(out), shown);
        expect(PhotoMetadata.strip(out, _webp), out);
      });
    }

    test('EXIF, das der Decoder nicht auswertet, entfällt: Präfix, fehlendes Kennbit, zweiter Block, unlesbar', () async {
      final six = tiff(orientation: 6);
      for (final (name, chunks) in <(String, List<List<int>>)>[
        ('Präfix wie im JPEG', <List<int>>[vp8x(0x08), picture, exifChunk(<int>[...latin1.encode('Exif\x00\x00'), ...six])]),
        ('Kennbit fehlt', <List<int>>[vp8x(0), picture, exifChunk(six)]),
        ('nur der erste zählt', <List<int>>[vp8x(0x08), picture, exifChunk(tiff()), exifChunk(six)]),
        ('unlesbar', <List<int>>[vp8x(0x08), picture, exifChunk(latin1.encode('geheim'))]),
      ]) {
        final input = webp(chunks);
        final out = PhotoMetadata.strip(input, _webp);
        expect(out, webp(<List<int>>[vp8x(0), picture]), reason: name);
        expect(await _shown(out), await _shown(input), reason: name);
      }
    });

    test('Transparenz, Animation und Farbprofil bleiben, hinter dem Bildende wird abgeschnitten', () async {
      for (final s in <Uint8List>[PhotoSamples.webpAlpha, PhotoSamples.webpAnimated]) {
        expect(PhotoMetadata.strip(s, _webp), s);
        final tagged = webp(<List<int>>[s.sublist(12), xmpChunk]);
        tagged[20] |= 0x04;
        expect(PhotoMetadata.strip(cat(<List<int>>[tagged, latin1.encode('geheim')]), _webp), s);
        expect(await _shown(PhotoMetadata.strip(tagged, _webp)), await _shown(s));
      }
      final profile = webp(<List<int>>[vp8x(0x20), webpChunk('ICCP', <int>[1, 2, 3]), picture]);
      expect(PhotoMetadata.strip(profile, _webp), profile);
      final unmarked = webp(<List<int>>[vp8x(0), webpChunk('ICCP', <int>[1, 2, 3]), picture]);
      expect(PhotoMetadata.strip(unmarked, _webp), unmarked, reason: 'ein fehlendes Kennbit wird nicht gesetzt');
      // Teilbilder dürfen kleiner sein als die Fläche (24 × 16 auf 48 × 32).
      final small = webp(<List<int>>[vp8x(0x02), PhotoSamples.webpAnimated.sublist(30)]);
      expect(PhotoMetadata.strip(small, _webp), small);
    });

    test('kaputter Aufbau: nicht gesendet', () {
      final s = PhotoSamples.webpLossy;
      final cases = <String, Uint8List>{
        'abgeschnitten': Uint8List.sublistView(s, 0, s.length - 4),
        'nur Kennung': Uint8List.sublistView(s, 0, 12),
        'Länge zu groß': Uint8List.fromList(s)..setRange(4, 8, le32(s.length)),
        'Länge zu klein': Uint8List.fromList(s)..setRange(4, 8, le32(s.length - 20)),
        'Länge 0': Uint8List.fromList(s)..setRange(4, 8, le32(0)),
        'Reste statt eines Blocks': webp(<List<int>>[picture, <int>[1, 2, 3]]),
        'beginnt mit einem anderen Block': webp(<List<int>>[xmpChunk, picture]),
        'andere Maße im Kopf': webp(<List<int>>[vp8x(0, width: 47), picture]),
        'zwei Bilder': webp(<List<int>>[picture, picture]),
        'ohne Bild': webp(<List<int>>[vp8x(0)]),
        'zweiter Kopf': webp(<List<int>>[vp8x(0), picture, vp8x(0)]),
        'Kopf mit falscher Länge': webp(<List<int>>[webpChunk('VP8X', <int>[0, 0, 0, 0, 47, 0, 0, 31, 0, 0, 0, 0]), picture]),
        'kein Schlüsselbild': Uint8List.fromList(s)..[20] |= 1,
        'falscher Startcode': Uint8List.fromList(s)..[23] = 0,
        'VP8L ohne Kennung': Uint8List.fromList(PhotoSamples.webpLossless)..[20] = 0,
      };
      cases.forEach((name, b) => expect(() => PhotoMetadata.strip(b, _webp), _broken, reason: name));
    });
  });

  test('GIF bleibt Byte für Byte gleich, abgeschnitten oder ohne Maße wird es nicht gesendet', () {
    final gif = cat(<List<int>>[latin1.encode('GIF89a'), <int>[48, 0, 32, 0, 0, 0, 0], latin1.encode('...')]);
    expect(PhotoMetadata.strip(gif, 'image/gif'), gif);
    expect(() => PhotoMetadata.strip(gif.sublist(0, 12), 'image/gif'), _broken);
    expect(() => PhotoMetadata.strip(Uint8List.fromList(gif)..[6] = 0, 'image/gif'), _broken);
  });

  group('Pixelgrenze: 8064 × 6048 geht, 8000 × 6251 nicht, auch wenn die Bilddaten fehlen', () {
    test('JPEG', () {
      final sample = PhotoSamples.jpegSequential;
      final ok = jpegWithSize(sample, 8064, 6048);
      expect(PhotoMetadata.strip(ok, _jpeg), ok);
      final big = jpegWithSize(sample, 8000, 6251);
      expect(() => PhotoMetadata.strip(big, _jpeg), _tooMany);
      final sof = jpegSegments(sample).firstWhere((s) => s.marker == 0xC0).at;
      expect(() => PhotoMetadata.strip(big.sublist(0, sof + 10), _jpeg), _tooMany);
    });

    test('PNG', () {
      Uint8List sized(int w, int h) => Uint8List.fromList(PhotoSamples.png)..setRange(16, 24, <int>[...be32(w), ...be32(h)]);
      expect(PhotoMetadata.strip(sized(8064, 6048), _png), hasLength(greaterThan(100)));
      expect(() => PhotoMetadata.strip(sized(8000, 6251), _png), _tooMany);
      expect(() => PhotoMetadata.strip(sized(8000, 6251).sublist(0, 33), _png), _tooMany);
      expect(() => PhotoMetadata.strip(sized(0xFFFFFFFF, 0xFFFFFFFF), _png), _tooMany, reason: 'kein Überlauf');
    });

    test('WebP', () {
      Uint8List lossy(int w, int h) => Uint8List.fromList(PhotoSamples.webpLossy)..setRange(26, 30, <int>[w & 255, w >> 8, h & 255, h >> 8]);
      expect(PhotoMetadata.strip(lossy(8064, 6048), _webp), lossy(8064, 6048));
      expect(() => PhotoMetadata.strip(lossy(8000, 6251), _webp), _tooMany);
      expect(() => PhotoMetadata.strip(lossy(8000, 6251).sublist(0, 40), _webp), _tooMany);
      final canvas = webp(<List<int>>[vp8x(0, width: 8000, height: 6251)]);
      expect(() => PhotoMetadata.strip(canvas, _webp), _tooMany);
      final lossless = Uint8List.fromList(PhotoSamples.webpLossless)..setRange(21, 25, le32(7999 | 6250 << 14));
      expect(() => PhotoMetadata.strip(lossless, _webp), _tooMany);
    });

    test('GIF', () {
      Uint8List gif(int w, int h) => cat(<List<int>>[latin1.encode('GIF87a'), <int>[w & 255, w >> 8, h & 255, h >> 8, 0, 0, 0]]);
      expect(PhotoMetadata.strip(gif(8064, 6048), 'image/gif'), gif(8064, 6048));
      expect(() => PhotoMetadata.strip(gif(8000, 6251), 'image/gif'), _tooMany);
    });
  });

  test('Idempotenz: ein zweiter Durchlauf ändert nichts', () {
    for (final s in <Uint8List>[PhotoSamples.jpegProgressive, PhotoSamples.jpegRestart]) {
      final once = PhotoMetadata.strip(splice(s, afterJfif, cat(<List<int>>[exifSegment(orientation: 6), xmp, icc(1, 1), adobe])), _jpeg);
      expect(PhotoMetadata.strip(once, _jpeg), once);
    }
  });

  group('Format und Name', () {
    test('das Format kommt aus dem Inhalt', () {
      expect(PhotoMetadata.mimeOf(PhotoSamples.jpegSequential), _jpeg);
      expect(PhotoMetadata.mimeOf(PhotoSamples.png), _png);
      expect(PhotoMetadata.mimeOf(PhotoSamples.webpLossy), _webp);
      expect(PhotoMetadata.mimeOf(latin1.encode('GIF89a')), 'image/gif');
      for (final other in <List<int>>[
        <int>[], <int>[0xFF, 0xD8], latin1.encode('RIFF\x04\x00\x00\x00WAVE'), latin1.encode('RIFF'), latin1.encode('BM123456'), //
        latin1.encode('\x00\x00\x00\x18ftypheic'), latin1.encode('II*\x00'),
      ]) {
        expect(PhotoMetadata.mimeOf(Uint8List.fromList(other)), isNull, reason: '$other');
      }
    });

    test('die Endung wird nur geändert, wenn sie nicht passt', () {
      for (final (name, mime, want) in <(String, String, String)>[
        ('IMG_1.JPG', _jpeg, 'IMG_1.JPG'),
        ('a.jpeg', _jpeg, 'a.jpeg'),
        ('a.png', _jpeg, 'a.jpg'),
        ('IMG_0001.HEIC', _jpeg, 'IMG_0001.jpg'),
        ('content 4711', _png, 'content 4711.png'),
        ('foto.', _webp, 'foto.webp'),
        ('Ostern. Alle zusammen im Garten', _jpeg, 'Ostern. Alle zusammen im Garten.jpg'),
        ('a.jpg', 'image/gif', 'a.gif'),
      ]) {
        expect(PhotoMetadata.alignName(name, mime), want);
        expect(AttachmentPolicy.mimeForName(want), mime);
      }
    });

    test('prepare: Name bereinigt und angeglichen, Metadaten weg; Unbekanntes wird nicht gesendet', () {
      final r = PhotoMetadata.prepare('../x/foto\u202E.png', splice(PhotoSamples.jpegSequential, afterJfif, exifSegment()));
      expect(r.name, 'foto_.jpg');
      expect(r.bytes, PhotoSamples.jpegSequential);
      final long = PhotoMetadata.prepare('n' * 300, PhotoSamples.png).name;
      expect(AttachmentPolicy.mimeForName(AttachmentPolicy.sanitizeFileName(long)), _png, reason: 'das Kürzen im Gateway behält die Endung');
      expect(() => PhotoMetadata.prepare('a.jpg', latin1.encode('\x00\x00\x00\x18ftypheic')), _broken);
    });
  });
}

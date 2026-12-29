import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:family_nexus/data/matrix/background_image_work.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:matrix/matrix.dart';

import '../support/photo_builder.dart';

/// Unkomprimiertes 24-Bit-BMP: braucht keine Abhängigkeit und kostet beim Dekodieren spürbar Zeit.
Uint8List _bmp(int width, int height) {
  final rowSize = (width * 3 + 3) & ~3;
  final pixels = rowSize * height;
  final bytes = Uint8List(54 + pixels);
  final d = ByteData.sublistView(bytes)
    ..setUint8(0, 0x42)
    ..setUint8(1, 0x4D)
    ..setUint32(2, bytes.length, Endian.little)
    ..setUint32(10, 54, Endian.little)
    ..setUint32(14, 40, Endian.little)
    ..setInt32(18, width, Endian.little)
    ..setInt32(22, height, Endian.little)
    ..setUint16(26, 1, Endian.little)
    ..setUint16(28, 24, Endian.little)
    ..setUint32(34, pixels, Endian.little);
  assert(d.lengthInBytes == bytes.length);
  for (var i = 54; i < bytes.length; i++) {
    bytes[i] = i & 0xFF;
  }
  return bytes;
}

const _model = 'Modell-705';
const _comment = 'Geheimtext-705';
final Uint8List _miniature = cat(<List<int>>[<int>[0xFF, 0xD8], latin1.encode('Miniatur-705'), <int>[0xFF, 0xD9]]);
final Uint8List _profile = Uint8List.fromList(<int>[for (var i = 0; i < 200; i++) i * 7 & 255]);

/// Kamera, Ort und das kleine Vorschaubild (IFD1), wie sie eine Handykamera schreibt.
img.ExifData _exif({int? orientation}) {
  final exif = img.ExifData();
  exif.imageIfd[0x010F] = cameraText;
  exif.imageIfd[0x0110] = _model;
  if (orientation != null) exif.imageIfd.orientation = orientation;
  exif.gpsIfd[0x001D] = img.IfdValueAscii(gpsText);
  exif.thumbnailIfd[0x0103] = img.IfdValueShort(6);
  exif.thumbnailData = _miniature;
  return exif;
}

/// 40 × 20 Punkte, links rot, rechts blau.
img.Image _picture({bool blueFirst = false, img.ExifData? exif, Map<String, String>? text, bool icc = false}) {
  final image = img.Image(width: 40, height: 20, exif: exif, textData: text);
  for (final p in image) {
    final red = (p.x < 20) != blueFirst;
    p.setRgb(red ? 255 : 0, 0, red ? 0 : 255);
  }
  if (icc) image.iccProfile = img.IccProfile('Testprofil', img.IccProfileCompression.none, _profile);
  return image;
}

/// 160 × 120 Punkte Rauschen.
img.Image _noise({img.ExifData? exif}) {
  final random = Random(705);
  final image = img.Image(width: 160, height: 120, exif: exif);
  for (final p in image) {
    p.setRgb(random.nextInt(256), random.nextInt(256), random.nextInt(256));
  }
  return image;
}

img.Image _animation({img.ExifData? exif, Map<String, String>? text}) =>
    _picture(exif: exif, text: text)
      ..frameDuration = 120
      ..addFrame(_picture(blueFirst: true)..frameDuration = 240);

MatrixImageFileResizeArguments _args(Uint8List bytes, String name, {int maxDimension = 80}) =>
    MatrixImageFileResizeArguments(bytes: bytes, maxDimension: maxDimension, fileName: name, calcBlurhash: true);

/// Vorschaubild der App und das des SDK zum selben Anhang.
Future<({MatrixImageFileResizedResponse app, MatrixImageFileResizedResponse sdk})> _both(Uint8List bytes, String name) async => (
      app: (await resizeImageInBackground(_args(bytes, name)))!,
      sdk: MatrixImageFile.resizeImplementation(_args(bytes, name))!,
    );

/// JPEG, dessen EXIF-Einträge alle auf [data] zeigen: `package:image` schreibt [data] je Eintrag einmal, zusammen also mehr als
/// die 64 KiB, die in die Längenangabe passen.
Uint8List _sharedExif(Uint8List photo, Uint8List data, {int entries = 2}) {
  const tags = <int>[0x010E, 0x0131, 0x013B];
  final at = 8 + 2 + 12 * entries + 4;
  return splice(photo, 2, seg(0xE1, cat(<List<int>>[
    latin1.encode('Exif\x00\x00'),
    <int>[0x4D, 0x4D], be16(42), be32(8), be16(entries),
    for (final tag in tags.take(entries)) ...<List<int>>[be16(tag), be16(2), be32(data.length), be32(at)],
    be32(0), data,
  ])));
}

/// Ortstext, aufgefüllt auf [length] Byte, mit [insert] ab [at].
Uint8List _exifText(int length, {List<int> insert = const <int>[], int at = 0}) => Uint8List(length)
  ..fillRange(0, length, 0x41)
  ..setAll(0, latin1.encode(gpsText))
  ..setAll(at, insert);

final Matcher _throwsContradiction = throwsA(isA<StateError>().having((e) => e.message, 'message', 'Vorschaubild widersprüchlich'));

bool _contains(Uint8List bytes, String text) => latin1.decode(bytes).contains(text);

/// Weder Kamera noch Ort noch Vorschaubild noch Textblock; [sdk] belegt, dass die Spur ohne Fix da wäre.
void _expectNoTraces(Uint8List app, Uint8List sdk, List<String> traces) {
  for (final t in traces) {
    expect(_contains(sdk, t), isTrue, reason: 'Testbild ohne Spur „$t“ prüft nichts');
    expect(_contains(app, t), isFalse, reason: t);
  }
}

const _exifTraces = <String>[cameraText, _model, gpsText, 'Miniatur-705'];

void _expectSamePicture(Uint8List app, Uint8List sdk, {num tolerance = 0}) {
  final a = img.decodeImage(app)!;
  final b = img.decodeImage(sdk)!;
  expect(a.numFrames, b.numFrames);
  for (var f = 0; f < b.numFrames; f++) {
    final x = a.frames[f];
    final y = b.frames[f];
    expect((x.width, x.height, x.frameDuration), (y.width, y.height, y.frameDuration));
    num worst = 0;
    for (final p in y) {
      final q = x.getPixel(p.x, p.y);
      for (final d in <num>[p.r - q.r, p.g - q.g, p.b - q.b, p.a - q.a]) {
        if (d.abs() > worst) worst = d.abs();
      }
    }
    expect(worst, lessThanOrEqualTo(tolerance), reason: 'Bild $f');
  }
}

/// Alles außer den Bytes kommt unverändert vom SDK.
void _expectSameFields(MatrixImageFileResizedResponse app, MatrixImageFileResizedResponse sdk) {
  expect(
    (app.width, app.height, app.originalWidth, app.originalHeight, app.mimeType, app.blurhash),
    (sdk.width, sdk.height, sdk.originalWidth, sdk.originalHeight, sdk.mimeType, sdk.blurhash),
  );
}

/// Behaltenslisten: So fällt auch auf, wenn eine neue Fassung von `package:image` weitere Metadaten durchreicht.
void _expectOnlyPictureParts(Uint8List bytes, String name) {
  switch (name.split('.').last) {
    case 'jpg':
      for (final s in jpegSegments(bytes)) {
        expect(s.marker, isIn(const <int>[0xE0, 0xE2, 0xDB, 0xC0, 0xC4, 0xDA, 0, 0xD9]), reason: 'Segment ${s.marker.toRadixString(16)}');
        if (s.marker == 0xE2) expect(latin1.decode(s.data.sublist(0, 11)), 'ICC_PROFILE');
      }
    case 'png':
      const kept = <String>{'IHDR', 'iCCP', 'PLTE', 'tRNS', 'acTL', 'fcTL', 'fdAT', 'IDAT', 'IEND'};
      expect(pngChunks(bytes).map((c) => c.type), everyElement(isIn(kept)));
    case 'webp':
      const kept = <String>{'VP8 ', 'VP8L', 'VP8X', 'ALPH', 'ICCP', 'ANIM', 'ANMF'};
      expect(webpChunks(bytes).map((c) => c.type), everyElement(isIn(kept)));
  }
}

void main() {
  // `test` statt `testWidgets`: Der Timer muss in echter Zeit laufen.
  test('#129: die Oberfläche läuft weiter, während ein 12-MP-Bild verkleinert wird', () async {
    final args = MatrixImageFileResizeArguments(
      bytes: _bmp(4000, 3000),
      maxDimension: 800,
      fileName: 'foto.bmp',
      calcBlurhash: true,
    );
    var ticks = 0;
    final ticker = Timer.periodic(const Duration(milliseconds: 1), (_) => ticks++);
    addTearDown(ticker.cancel);

    final result = await resizeImageInBackground(args);

    ticker.cancel();
    // Über 1: Eine synchrone Ausführung kann nach dem Abgeben des Event-Loops einen Tick liefern.
    expect(ticks, greaterThan(10));
    expect((result!.width, result.height, result.originalWidth, result.originalHeight), (800, 600, 4000, 3000));
  });

  test('das Ergebnis gleicht der Berechnung des SDK', () async {
    final args = MatrixImageFileResizeArguments(
      bytes: _bmp(64, 48),
      maxDimension: 32,
      fileName: 'klein.bmp',
      calcBlurhash: true,
    );
    final background = (await resizeImageInBackground(args))!;
    final direct = MatrixImageFile.resizeImplementation(args)!;
    expect(background.bytes, direct.bytes);
    expect(background.blurhash, direct.blurhash);
    expect((background.width, background.height, background.mimeType), (direct.width, direct.height, direct.mimeType));
  });

  test('nicht dekodierbare Bytes kommen als Fehler beim Aufrufer an', () async {
    final args = MatrixImageFileResizeArguments(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      maxDimension: 32,
      fileName: 'kaputt.png',
      calcBlurhash: false,
    );
    await expectLater(resizeImageInBackground(args), throwsA(anything));
  });

  group('#705: Vorschaubild ohne EXIF und Textblöcke', () {
    test('JPEG hochkant mit Kamera, Ort und eingebettetem Vorschaubild: nichts davon bleibt, das Bild steht aufrecht', () async {
      final photo = img.encodeJpg(_picture(exif: _exif(orientation: 6)));
      final args = _args(photo, 'foto.jpg', maxDimension: Client.defaultThumbnailSize);
      final sdk = MatrixImageFile.resizeImplementation(args)!;
      final app = (await resizeImageInBackground(args))!;

      _expectNoTraces(app.bytes, sdk.bytes, <String>['Exif', ..._exifTraces]);
      expect(img.decodeJpgExif(app.bytes)?.isEmpty ?? true, isTrue);
      _expectOnlyPictureParts(app.bytes, 'foto.jpg');
      _expectSameFields(app, sdk);
      final shown = img.decodeJpg(app.bytes)!;
      expect((shown.width, shown.height), (400, 800));
      expect(shown.getPixel(200, 100).r, greaterThan(200), reason: 'oben rot');
      expect(shown.getPixel(200, 700).b, greaterThan(200), reason: 'unten blau');
    });

    for (var o = 1; o <= 8; o++) {
      test('JPEG mit Ausrichtung $o: gleiche Lage wie beim SDK, ohne EXIF', () async {
        final (:app, :sdk) = await _both(img.encodeJpg(_picture(exif: _exif(orientation: o))), 'foto.jpg');
        _expectNoTraces(app.bytes, sdk.bytes, <String>['Exif', ..._exifTraces]);
        _expectSameFields(app, sdk);
        _expectSamePicture(app.bytes, sdk.bytes, tolerance: 8);
      });
    }

    test('JPEG mit Farbprofil: Das Profil bleibt, EXIF nicht', () async {
      final (:app, :sdk) = await _both(img.encodeJpg(_picture(exif: _exif(), icc: true)), 'foto.jpg');
      _expectNoTraces(app.bytes, sdk.bytes, _exifTraces);
      _expectOnlyPictureParts(app.bytes, 'foto.jpg');
      expect(img.decodeJpg(app.bytes)!.iccProfile!.decompressed(), _profile);
    });

    test('PNG mit Textblock und Farbprofil: Text weg, Profil und Bildpunkte bleiben', () async {
      final (:app, :sdk) = await _both(img.encodePng(_picture(text: <String, String>{'Comment': _comment}, icc: true)), 'bild.png');
      _expectNoTraces(app.bytes, sdk.bytes, <String>['tEXt', _comment]);
      _expectOnlyPictureParts(app.bytes, 'bild.png');
      _expectSameFields(app, sdk);
      _expectSamePicture(app.bytes, sdk.bytes);
      expect(img.decodePng(app.bytes)!.iccProfile!.decompressed(), _profile);
    });

    test('WebP mit EXIF und Ausrichtung 3: EXIF weg, das Bild bleibt gedreht', () async {
      final (:app, :sdk) = await _both(img.encodeWebP(_picture(exif: _exif(orientation: 3))), 'bild.webp');
      _expectNoTraces(app.bytes, sdk.bytes, <String>['EXIF', ..._exifTraces]);
      _expectOnlyPictureParts(app.bytes, 'bild.webp');
      _expectSameFields(app, sdk);
      _expectSamePicture(app.bytes, sdk.bytes);
      expect(img.decodeWebP(app.bytes)!.getPixel(10, 20).b, 255, reason: 'links blau');
    });

    test('bewegtes WebP mit EXIF: EXIF weg, alle Bilder und Zeiten bleiben', () async {
      final (:app, :sdk) = await _both(img.encodeWebP(_animation(exif: _exif())..loopCount = 3), 'bild.webp');
      expect(img.decodeImage(sdk.bytes)!.numFrames, 2, reason: 'sonst prüft der Test keine Animation');
      _expectNoTraces(app.bytes, sdk.bytes, <String>['EXIF', ..._exifTraces]);
      _expectOnlyPictureParts(app.bytes, 'bild.webp');
      _expectSameFields(app, sdk);
      _expectSamePicture(app.bytes, sdk.bytes);
      expect(img.decodeWebP(app.bytes)!.loopCount, 3);
    });

    test('WebP mit EXIF und Farbprofil: Das Profil bleibt, EXIF nicht', () async {
      final (:app, :sdk) = await _both(img.encodeWebP(_picture(exif: _exif(), icc: true)), 'bild.webp');
      _expectNoTraces(app.bytes, sdk.bytes, <String>['EXIF', ..._exifTraces]);
      _expectOnlyPictureParts(app.bytes, 'bild.webp');
      expect(img.decodeWebP(app.bytes)!.iccProfile!.decompressed(), _profile);
    });

    test('bewegtes PNG mit Textblock: Text weg, alle Bilder und Zeiten bleiben', () async {
      final (:app, :sdk) = await _both(img.encodePng(_animation(text: <String, String>{'Comment': _comment})), 'bild.png');
      expect(img.decodeImage(sdk.bytes)!.numFrames, 2, reason: 'sonst prüft der Test keine Animation');
      _expectNoTraces(app.bytes, sdk.bytes, <String>['tEXt', _comment]);
      _expectOnlyPictureParts(app.bytes, 'bild.png');
      _expectSameFields(app, sdk);
      _expectSamePicture(app.bytes, sdk.bytes);
      Uint8List control(Uint8List b) => pngChunks(b).singleWhere((c) => c.type == 'acTL').raw;
      expect(control(app.bytes), control(sdk.bytes));
    });

    for (final (name, encode) in <(String, Uint8List Function(img.Image))>[
      ('foto.jpg', img.encodeJpg),
      ('bild.png', img.encodePng),
      ('bild.gif', img.encodeGif),
      ('bild.webp', img.encodeWebP),
    ]) {
      test('$name ohne Metadaten: Byte für Byte das Vorschaubild des SDK', () async {
        // Rauschen: Ein unnötiges zweites Kodieren als JPEG änderte die Bytes, beim zweifarbigen Bild fiele es nicht auf.
        final (:app, :sdk) = await _both(encode(_noise()), name);
        expect(app.bytes, sdk.bytes);
        _expectSameFields(app, sdk);
        _expectOnlyPictureParts(app.bytes, name);
      });
    }

    test('EXIF über 64 KiB beim Neuschreiben: kein Vorschaubild statt eines mit Ort', () {
      final args = _args(_sharedExif(img.encodeJpg(_picture()), _exifText(40000)), 'foto.jpg');
      expect(_contains(MatrixImageFile.resizeImplementation(args)!.bytes, gpsText), isTrue, reason: 'sonst prüft der Test nichts');
      expect(() => resizeImageWithoutMetadata(args), _throwsContradiction);
    });

    test('EXIF über 64 KiB mit eingebettetem Bild, Steuermarke oder Farbprofil: nie ein falsches Vorschaubild', () {
      final photo = img.encodeJpg(_picture());
      // So groß wie das Vorschaubild; ohne die ersten zwei Byte liest der Decoder es nach dem Überlauf als dessen Fortsetzung.
      final other = img.encodeJpg(img.Image(width: 80, height: 40)).sublist(2);
      // Bei 2 × 40 000 Byte führt die falsche Länge auf Byte 14 532 des Vorschaubilds, das ist Stelle 14 464 in den Daten. Das
      // echte `DQT` steht bei Byte 80 068.
      const target = 14532;
      const realDqt = 80068;
      final fakeProfile = seg(0xE2, latin1.encode('ICC_PROFILE\x00'));
      List<int> profileUpTo(int end, {int from = target}) => <int>[0xFF, 0xE2, ...be16(end - from - 2), ...latin1.encode('ICC_PROFILE\x00')];
      for (final (name, data) in <(String, Uint8List)>[
        ('Bild', _exifText(40000, insert: other, at: 24000)),
        ('Bild ab seinem DQT', _exifText(40000, insert: other.sublist(18), at: 14464)),
        ('Profil über das DQT hinaus', _exifText(40000, insert: profileUpTo(realDqt + 1), at: 14464)),
        (
          'zwei Profile bis zum DQT',
          _exifText(40000, insert: <int>[...fakeProfile, ...profileUpTo(realDqt, from: target + fakeProfile.length)], at: 14464),
        ),
        ('DRI', _exifText(33000, insert: <int>[0xFF, 0xDD, 0, 4, 0, 3], at: 20000)),
      ]) {
        expect(() => resizeImageWithoutMetadata(_args(_sharedExif(photo, data), 'foto.jpg')), _throwsContradiction, reason: name);
      }
    });

    test('EXIF mit einem großen Farbprofil: Vorschaubild und Profil bleiben', () async {
      final profile = Uint8List.fromList(<int>[for (var i = 0; i < 60000; i++) i * 31 & 255]);
      final picture = _picture(exif: _exif())..iccProfile = img.IccProfile('Testprofil', img.IccProfileCompression.none, profile);
      final (:app, :sdk) = await _both(img.encodeJpg(picture), 'foto.jpg');
      _expectNoTraces(app.bytes, sdk.bytes, _exifTraces);
      expect(img.decodeJpg(app.bytes)!.iccProfile!.decompressed(), profile);
    });

    for (final (name, mark) in <(String, String)>[('foto.jpg', 'Exif'), ('bild.webp', 'EXIF')]) {
      test('$name mit EXIF, das der Decoder als leer liest: Der Block fehlt trotzdem', () async {
        // Nur ein Verweis auf GPS-Daten, die es nicht gibt.
        final tiff = cat(<List<int>>[<int>[0x4D, 0x4D], be16(42), be32(8), be16(1), be16(0x8825), be16(4), be32(1), be32(0x7FFFFF00), be32(0)]);
        final Uint8List photo;
        if (name == 'foto.jpg') {
          photo = splice(img.encodeJpg(_picture()), 2, seg(0xE1, cat(<List<int>>[latin1.encode('Exif\x00\x00'), tiff])));
        } else {
          final plain = webpChunks(img.encodeWebP(_picture())).single;
          photo = webp(<List<int>>[vp8x(0x08, width: 40, height: 20), webpChunk(plain.type, plain.data), webpChunk('EXIF', tiff)]);
        }
        final (:app, :sdk) = await _both(photo, name);
        expect(img.decodeImage(sdk.bytes)!.exif.isEmpty, isTrue, reason: 'sonst prüft der Test nichts');
        _expectNoTraces(app.bytes, sdk.bytes, <String>[mark]);
        _expectSameFields(app, sdk);
        _expectSamePicture(app.bytes, sdk.bytes, tolerance: 8);
      });
    }

    test('verrauschtes JPEG mit EXIF: Das zweite Kodieren ändert die Farben kaum', () async {
      final (:app, :sdk) = await _both(img.encodeJpg(_noise(exif: _exif())), 'foto.jpg');
      _expectSamePicture(app.bytes, sdk.bytes, tolerance: 8);
    });

    test('der Anhang selbst bleibt unberührt', () {
      final photo = img.encodeJpg(_picture(exif: _exif(orientation: 6)));
      final before = Uint8List.fromList(photo);
      resizeImageWithoutMetadata(_args(photo, 'foto.jpg'));
      expect(photo, before);
    });
  });
}

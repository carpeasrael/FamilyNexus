import 'dart:typed_data';

import 'package:family_nexus/domain/receipt_photo_processing.dart';
import 'package:family_nexus/features/cashbook/cash_book_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/avatar_photo_fixtures.dart';

/// #654 (E-113 Teil 3a): Das Bon-Foto wird im Browser mit der Grenze von 4 MP aufbereitet, sonst mit 50 MP (#704).
/// `kIsWeb` ist im VM-Test immer `false`; die Naht `web:` macht beide Seiten prüfbar. Dass der Standardweg des
/// Controllers die Naht mit `kIsWeb` nutzt, belegt `cash_receipt_pixel_limit_guard_test.dart`.
Uint8List _png(int width, int height) => Uint8List.fromList(img.encodePng(img.Image(width: width, height: height)));

ReceiptPhotoProcessingError? _error(void Function() f) {
  try {
    f();
  } on ReceiptPhotoProcessingException catch (e) {
    return e.error;
  }
  return null;
}

void main() {
  group('Pixelgrenze des Bon-Fotos je Plattform (#654)', () {
    test('T1: 5 MP (2500×2000) scheitert im Web mit tooManyPixels und wird sonst zum JPEG', () {
      final png = _png(2500, 2000);

      expect(_error(() => prepareReceiptFor(png, web: true)), ReceiptPhotoProcessingError.tooManyPixels);

      final out = prepareReceiptFor(png, web: false);
      expect(out.sublist(0, 2), <int>[0xFF, 0xD8]);
    });

    test('#704: ein Handyfoto mit 12 MP (4032 × 3024) geht nativ durch und scheitert im Web', () {
      final png = _png(4032, 3024);
      expect(prepareReceiptFor(png, web: false).sublist(0, 2), <int>[0xFF, 0xD8]);
      expect(_error(() => prepareReceiptFor(png, web: true)), ReceiptPhotoProcessingError.tooManyPixels);
    });

    test('T2: Grenzwerte 4 MP (Web) und 50 MP; genau 4 MP (2000×2000) geht im Web durch', () {
      expect(receiptPixelLimit(web: true), 4000000);
      expect(receiptPixelLimit(web: false), 50000000);

      final out = prepareReceiptFor(_png(2000, 2000), web: true);
      expect(out.sublist(0, 2), <int>[0xFF, 0xD8]);
    });

    test('T4: knapp über der Grenze scheitert, genau an der Grenze besteht die Maßprüfung (Web 4 MP, sonst 50 MP, Seite 8192)', () {
      const tooMany = ReceiptPhotoProcessingError.tooManyPixels;
      expect(_error(() => prepareReceiptFor(_png(2001, 2000), web: true)), tooMany, reason: 'Web: 4 002 000 Pixel');
      expect(_error(() => prepareReceiptFor(_png(4000, 3000), web: false)), isNull, reason: 'nativ: 12 MP');
      expect(_error(() => prepareReceiptFor(webpHeader(8000, 6250), web: false)), ReceiptPhotoProcessingError.notDecodable,
          reason: 'nativ: genau 50 MP bestehen die Maßprüfung, die Bilddaten fehlen');
      expect(_error(() => prepareReceiptFor(webpHeader(8000, 6251), web: false)), tooMany, reason: 'nativ: 50 008 000 Pixel');
      for (final web in <bool>[true, false]) {
        expect(_error(() => prepareReceiptFor(_png(8193, 10), web: web)), tooMany, reason: 'Seite über 8192, web: $web');
      }
    });
  });
}

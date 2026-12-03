import 'dart:typed_data';

import 'package:family_nexus/domain/receipt_photo_processing.dart';
import 'package:family_nexus/features/cashbook/cash_book_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// #654 (E-113 Teil 3a): Das Bon-Foto wird im Browser mit der Grenze von 4 MP aufbereitet, sonst mit 12 MP.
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

    test('T2: Grenzwerte 4 MP (Web) und 12 MP; genau 4 MP (2000×2000) geht im Web durch', () {
      expect(receiptPixelLimit(web: true), 4000000);
      expect(receiptPixelLimit(web: false), 12000000);

      final out = prepareReceiptFor(_png(2000, 2000), web: true);
      expect(out.sublist(0, 2), <int>[0xFF, 0xD8]);
    });
  });
}

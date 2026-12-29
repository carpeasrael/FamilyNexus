import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #654 (E-113 Teil 3a), Quelltext-Wächter: Der Standardweg des Kassenbuch-Controllers bereitet das Bon-Foto mit der
/// Pixelgrenze der Plattform auf. Im VM-Test ist `kIsWeb` nicht umschaltbar, deshalb prüft dieser Test die Verdrahtung
/// am Quelltext. Er importiert die neuen Funktionen bewusst nicht: So scheitert er am Stand vor dem Fix an einer
/// Erwartung und nicht am Kompilieren.
void main() {
  group('Bon-Foto: Verdrahtung der Pixelgrenze (#654)', () {
    test('T3a: der Controller ruft die Aufbereitung mit kIsWeb auf', () {
      // Kommentare zählen nicht: sonst genügte die Zeichenkette in einem Kommentar neben einem Aufruf mit fester Grenze.
      final code = File('lib/features/cashbook/cash_book_controller.dart')
          .readAsLinesSync()
          .map((l) => l.replaceFirst(RegExp(r'\s*//.*$'), ''))
          .join('\n');
      // Die ganze Deklaration von `_prepareReceipt` (Ziel von `compute`): Sie reicht `kIsWeb` durch und tut sonst nichts.
      final declaration = RegExp(
        r'^Uint8List _prepareReceipt\(Uint8List input\) => prepareReceiptFor\(input, web: kIsWeb\);$',
        multiLine: true,
      );
      expect(declaration.allMatches(code), hasLength(1), reason: '_prepareReceipt muss prepareReceiptFor(input, web: kIsWeb) sein');
      expect(RegExp(r'\b_prepareReceipt\(Uint8List').allMatches(code), hasLength(1), reason: 'genau eine Deklaration');
      // Und `compute` nutzt genau diese Funktion.
      expect(code, contains('compute(_prepareReceipt, input)'));
    });

    test('T3b: kein Aufruf von ReceiptPhotoProcessing.prepare in lib/ ohne pixelLimit', () {
      // Der Aufruf bis zur ersten schließenden Klammer; `pixelLimit:` steht bei allen Aufrufern davor.
      final call = RegExp(r'ReceiptPhotoProcessing\.prepare\([^)]*\)');
      final offenders = <String>[];
      var calls = 0;
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        for (final m in call.allMatches(f.readAsStringSync())) {
          calls++;
          if (!m.group(0)!.contains('pixelLimit:')) offenders.add('${f.path}: ${m.group(0)}');
        }
      }
      expect(calls, greaterThan(0), reason: 'Der Wächter findet keinen Aufruf mehr; Muster anpassen.');
      expect(offenders, isEmpty);
    });
  });

  test('Avatar-Foto (#704): Vorschau und Foto nehmen im Browser die kleine Pixelgrenze, sonst die große', () {
    final code = File('lib/features/family/avatar_photo_crop_screen.dart')
        .readAsLinesSync()
        .map((l) => l.replaceFirst(RegExp(r'\s*//.*$'), ''))
        .join('\n');
    const limit = 'int get _pixelLimit => kIsWeb ? AvatarPhotoProcessing.maxPixelsWeb : AvatarPhotoProcessing.maxPixels;';
    expect(RegExp('^${RegExp.escape(limit)}\$', multiLine: true).allMatches(code), hasLength(1));
    final calls = RegExp(r'AvatarPhotoProcessing\.(preview|prepare)\([^)]*\)').allMatches(code).toList();
    expect(calls.map((m) => m.group(1)), unorderedEquals(<String>['preview', 'prepare']));
    expect(calls.map((m) => m.group(0)), everyElement(contains('pixelLimit: _pixelLimit')));
    // `compute` bekommt genau die beiden Funktionen mit der Grenze.
    final targets = RegExp(r'\bcompute\(([^,]+),').allMatches(code).map((m) => m.group(1));
    expect(targets, unorderedEquals(<String>['_previewIsolate', '_prepareIsolate']));
  });
}

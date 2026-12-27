import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #626: Die App greift nicht auf die Fotobibliothek zu, sie bekommt nur das Bild aus der Auswahl des Systems.
/// Android deckt `manifest_test.dart` ab (genaue Freigabeliste).
void main() {
  test('#626: iOS und macOS fordern keinen Zugriff auf die Fotobibliothek an', () {
    final files = <File>[
      for (final dir in <String>['ios/Runner', 'macos/Runner'])
        ...Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.plist') || f.path.endsWith('.entitlements')),
    ];
    expect(files.where((f) => f.path.endsWith('Info.plist')), hasLength(2));
    expect(files.where((f) => f.path.endsWith('.entitlements')), isNotEmpty);
    for (final f in files) {
      final text = f.readAsStringSync();
      expect(text, isNot(contains('NSPhotoLibrary')), reason: f.path);
      expect(text, isNot(contains('personal-information.photos-library')), reason: f.path);
      expect(text, isNot(contains('assets.pictures')), reason: f.path);
    }
  });
}

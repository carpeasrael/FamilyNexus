import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #664 (E-115): Das Flatpak lädt Flutter als eigenes Archiv. Weicht dessen Version von CI und Release ab, entsteht der
/// Linux-Build aus einer anderen Toolchain und einem anderen Abhängigkeitssatz als alle anderen Plattformen. Liegt neben
/// dem Gradle-Wächter unter `test/tool/`, weil er wie dieser Werkzeugversionen abgleicht.
String _read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');

final RegExp _archive = RegExp(r'releases/stable/linux/flutter_linux_([0-9.]+)-stable\.tar\.xz\n\s*sha256:\s*(\S+)');

RegExpMatch _manifestArchive() {
  final matches = _archive.allMatches(_read('flatpak/de.inneso.familynexus.yml')).toList();
  expect(matches, hasLength(1), reason: 'Manifest umgebaut? Dann diesen Test anpassen.');
  return matches.single;
}

void main() {
  test('das Flatpak baut mit derselben Flutter-Version wie CI und Release (#664)', () {
    final manifest = _manifestArchive().group(1);
    for (final workflow in <String>['.github/workflows/dart.yml', '.github/workflows/release.yml']) {
      final versions = RegExp('''flutter-version:\\s*["']?([0-9.]+)''').allMatches(_read(workflow)).map((m) => m.group(1)).toList();
      expect(versions, isNotEmpty, reason: '$workflow: keine flutter-version gefunden');
      expect(versions, everyElement(manifest), reason: workflow);
    }
  });

  test('das Flutter-Archiv trägt eine vollständige Prüfsumme', () {
    expect(_manifestArchive().group(2), matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  test('der Flatpak-Bau bricht ab, statt vom eingecheckten Lock abzuweichen (#664)', () {
    final calls = _read('flatpak/build-app.sh').split('\n').map((l) => l.trim()).where((l) => !l.startsWith('#') && l.contains('flutter pub get'));
    expect(calls, <String>['flutter pub get --enforce-lockfile']);
  });
}

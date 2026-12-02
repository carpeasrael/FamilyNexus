import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #666 (E-115): Das Flutter-SDK bricht den Android-Build ab, wenn Gradle, das Android Gradle Plugin oder das
/// Kotlin-Plugin unter seiner Mindestversion liegen. Das fiel beim Wechsel auf Flutter 3.50.1 erst im Job `android`
/// auf. Dieser Test liest die Abbruchschwellen aus dem verwendeten SDK und vergleicht sie mit dem Projekt, damit ein
/// solcher Bruch schon in `flutter test` sichtbar wird.
///
/// - `FLUTTER_ROOT` exportiert das Startskript von `flutter`; der Testprozess erbt es.
/// - Fehlen Variable, Datei oder Muster, ist der Test rot statt still grün: Dann hat Flutter die Prüfung umgebaut und
///   der Test muss angepasst werden.
/// - Der Vergleich des Kotlin-Plugins gilt, solange `android.builtInKotlin=false` ist. Mit eingebautem Kotlin prüft
///   Flutter die Version nicht.
const String _checker = 'packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt';

List<int> parseVersion(String text) => text.split('.').map(int.parse).toList();

int compareVersions(List<int> a, List<int> b) {
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// Liest z. B. `internal val errorAGPVersion: AndroidPluginVersion = AndroidPluginVersion(9, 1, 1)`.
List<int> threshold(String source, String name) {
  final match = RegExp('val $name\\b[^=\\n]*=\\s*\\w+\\((\\d+),\\s*(\\d+),\\s*(\\d+)\\)').firstMatch(source);
  if (match == null) {
    fail('Schwelle $name nicht in $_checker gefunden. Flutter hat die Prüfung umgebaut: Test anpassen (#666).');
  }
  return <int>[for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}

List<int> projectVersion(String path, RegExp pattern) {
  final match = pattern.firstMatch(File(path).readAsStringSync());
  if (match == null) fail('Version nicht in $path gefunden (Muster ${pattern.pattern}).');
  return parseVersion(match.group(1)!);
}

void main() {
  test('Hilfsfunktionen: Schwelle lesen und Versionen vergleichen', () {
    const source = '''
    @VisibleForTesting internal val warnAGPVersion: AndroidPluginVersion = AndroidPluginVersion(9, 3, 1)

    @VisibleForTesting internal val errorAGPVersion: AndroidPluginVersion = AndroidPluginVersion(9, 1, 1)
    @VisibleForTesting internal val errorGradleVersion: Version = Version(9, 3, 1)
''';
    expect(threshold(source, 'errorAGPVersion'), <int>[9, 1, 1]);
    expect(threshold(source, 'errorGradleVersion'), <int>[9, 3, 1]);
    expect(compareVersions(parseVersion('9.1.0'), <int>[9, 1, 1]), lessThan(0));
    expect(compareVersions(parseVersion('9.1.1'), <int>[9, 1, 1]), 0);
    expect(compareVersions(parseVersion('9.10.0'), <int>[9, 9, 9]), greaterThan(0));
    expect(compareVersions(parseVersion('2.4.10'), <int>[2, 4, 9]), greaterThan(0));
  });

  test('Android: Gradle, Android Gradle Plugin und Kotlin-Plugin erfüllen die Mindestversionen des Flutter-SDK', () {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null || root.isEmpty) {
      fail('FLUTTER_ROOT ist nicht gesetzt. Den Test über `flutter test` starten, nicht direkt mit `dart test`.');
    }
    final checker = File('$root/$_checker');
    if (!checker.existsSync()) {
      fail('${checker.path} fehlt. Flutter hat die Prüfung umgebaut: Test anpassen (#666).');
    }
    final source = checker.readAsStringSync();

    const settings = 'android/settings.gradle.kts';
    const wrapper = 'android/gradle/wrapper/gradle-wrapper.properties';
    final checks = <(String, String, List<int>, List<int>)>[
      (
        'Gradle',
        wrapper,
        projectVersion(wrapper, RegExp(r'distributionUrl=.*gradle-(\d+(?:\.\d+)+)-')),
        threshold(source, 'errorGradleVersion'),
      ),
      (
        'Android Gradle Plugin',
        settings,
        projectVersion(settings, RegExp(r'id\("com\.android\.application"\)\s+version\s+"(\d+(?:\.\d+)+)"')),
        threshold(source, 'errorAGPVersion'),
      ),
      (
        'Kotlin-Plugin',
        settings,
        projectVersion(settings, RegExp(r'id\("org\.jetbrains\.kotlin\.android"\)\s+version\s+"(\d+(?:\.\d+)+)"')),
        threshold(source, 'errorKGPVersion'),
      ),
    ];

    final tooOld = <String>[
      for (final (name, path, have, need) in checks)
        if (compareVersions(have, need) < 0) '$name ${have.join('.')} in $path liegt unter ${need.join('.')}',
    ];
    expect(tooOld, isEmpty, reason: 'Der Android-Build bricht mit diesem Flutter-SDK ab.');
  });
}

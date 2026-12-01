import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #663 (E-115): Seit Flutter 3.50 kommen Material und Cupertino aus den Paketen `material_ui` und `cupertino_ui`.
///
/// - Die alten Bibliotheken des SDK dürfen nicht mehr importiert werden: `flutter analyze` meldet sie als veraltet und
///   bricht die CI ab.
/// - Die von `flutter gen-l10n` erzeugte Delegatenliste nennt weiter die Klassen aus `flutter_localizations`. Mit ihr
///   finden die Widgets aus `material_ui` keine `MaterialLocalizations`. Stattdessen gilt `appLocalizationsDelegates`
///   (`lib/l10n/app_delegates.dart`).
///
/// Die Muster sind zusammengesetzt, damit diese Datei sich nicht selbst meldet.
final List<String> _forbidden = <String>[
  'package:flutter/' 'material.dart',
  'package:flutter/' 'cupertino.dart',
  'AppLocalizations.' 'localizationsDelegates',
];

List<String> violations(Iterable<File> files) {
  final out = <String>[];
  for (final f in files) {
    final lines = f.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final code = lines[i].trimLeft();
      // Erwähnungen in Kommentaren sind erlaubt (z. B. die Begründung in `app_delegates.dart`).
      if (code.startsWith('//')) continue;
      for (final p in _forbidden) {
        if (code.contains(p)) out.add('${f.path}:${i + 1}: $p');
      }
    }
  }
  return out;
}

Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart') && !f.path.replaceAll(r'\', '/').startsWith('lib/l10n/gen/'));

void main() {
  test('kein Import der alten Material-/Cupertino-Bibliothek, keine erzeugte Delegatenliste', () {
    final files = <File>[for (final d in <String>['lib', 'test', 'integration_test', 'tool']) ..._dartFiles(d)];
    expect(files.length, greaterThan(300), reason: 'Quelltext nicht gefunden (Arbeitsverzeichnis?)');
    expect(violations(files), isEmpty);
  });

  test('Kontrollfall: der Wächter erkennt die drei Muster, Kommentare nicht', () {
    final dir = Directory.systemTemp.createTempSync('fn_guard');
    addTearDown(() => dir.deleteSync(recursive: true));
    final bad = File('${dir.path}/bad.dart')
      ..writeAsStringSync(
        "import '${_forbidden[0]}';\nimport '${_forbidden[1]}';\n// ${_forbidden[0]}\nfinal x = ${_forbidden[2]};\n",
      );
    expect(violations(<File>[bad]), hasLength(3));
  });
}

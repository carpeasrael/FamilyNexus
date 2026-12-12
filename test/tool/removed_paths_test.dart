import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #709 (E-116): Die Ordner der Store-Texte, Release Notes, Review-Notizen, Datenschutzerklärung, Play-Bilder,
/// Kontakt-Entwürfe und der Exportunterlagen liegen seit dem 09.12.2026 nur noch lokal beim Herausgeber.
/// Kerntests:
/// - Test 1 verhindert, dass eine Testquelle wieder auf sie verweist: Ein Test, der dort liest, bräche `flutter test`
///   auf jedem frischen Checkout. Verweise auf frühere Dateien nur mit Dateinamen ohne Ordner schreiben.
/// - Test 2 verhindert, dass die Ordner versehentlich eingecheckt werden: `.gitignore` schließt beide aus.
/// Selbstprüfungen:
/// - Test 3 prüft, dass diese Datei keines der Muster und keine der erwarteten Zeilen als Literal enthält.
/// - Test 4 prüft die Trefferlogik von Test 1 an Zeichenketten und an einer Kontrolldatei im temporären Ordner des
///   Systems: ein fremder Pfad wird gemeldet, der eigene nicht, im Meldungsformat von Test 1.
///
/// Grenzen (bewusst, damit niemand mehr von ihm erwartet):
/// - Geprüft werden nur Dateien `*.dart` unter `test/` und `integration_test/`, nicht `lib/`, `tool/`, die Doku oder
///   andere Dateiarten. Symbolische Links werden nicht verfolgt.
/// - Gesucht werden die fünf Zeichenfolgen wörtlich; zur Laufzeit zusammengesetzte Pfade (Interpolation, `+`,
///   Rückwärtsschrägstrich) fallen nicht auf.
/// - Ein Vorkommen direkt hinter „test/“ zählt nicht (Unterordner „store“ des Testordners); damit geht jedes Vorkommen
///   durch, vor dem „test/“ steht, auch hinter „integration_test/“.
/// - Test 2 toleriert Leerraum am Zeilenrand und prüft weder die Wirkung der Zeilen noch ein bewusstes `git add -f`.
///   Wortlaut und Wirkung prüft removed_paths_state_test.dart. Ob die Ordner lokal vorhanden sind, prüft keiner.
///
/// Jedes Muster, jede erwartete Zeile und jedes Beispiel ist aus zwei Literalen zusammengesetzt: So enthält diese Datei
/// keine der gesuchten Zeichenfolgen und meldet sich auch ohne die Selbstausnahme nicht selbst (Test 3).
const List<String> _removed = <String>[
  'store/' 'privacy',
  'store/' 'metadata',
  'store/' 'drafts',
  'store/' 'screenshots',
  'docs/' 'export-compliance',
];

/// Zeilen, die `.gitignore` nach `trim()` genau so enthalten muss.
const List<String> _ignoreLines = <String>['/' 'store/', '/docs/' 'export-compliance/'];

/// Diese Datei (Pfad relativ zum Repository, mit „/“).
const String _self = 'test/tool/removed_paths_test.dart';

/// Eines der Muster, nicht unmittelbar hinter „test/“.
final RegExp _hit = RegExp('(?<!test/)(${_removed.map(RegExp.escape).join('|')})');

/// Dart-Dateien unter [dir] als (Pfad mit „/“, Datei).
List<(String, File)> _dartFiles(String dir) => <(String, File)>[
      for (final f in Directory(dir).listSync(recursive: true, followLinks: false).whereType<File>())
        if (f.path.endsWith('.dart')) (f.path.replaceAll(r'\', '/'), f),
    ];

/// Die in [text] getroffenen Muster, ohne Doppelte und sortiert (Trefferlogik von Test 1).
List<String> _patternsIn(String text) => _hit.allMatches(text).map((m) => m.group(1)!).toSet().toList()..sort();

/// Befunde je Datei: „Pfad: Muster, …“, Muster und Dateien sortiert; die eigene Datei ist ausgenommen.
/// Jede Datei wird einzeln gelesen, nur die Befundliste bleibt im Speicher.
List<String> _findings(Iterable<(String, File)> files) {
  final out = <String>[];
  for (final (path, file) in files) {
    if (path == _self) continue;
    final patterns = _patternsIn(file.readAsStringSync());
    if (patterns.isNotEmpty) out.add('$path: ${patterns.join(', ')}');
  }
  return out..sort();
}

void main() {
  test('#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)', () {
    final files = <(String, File)>[..._dartFiles('test'), ..._dartFiles('integration_test')];
    expect(files.length, greaterThan(200), reason: '#709: Testquellen nicht gefunden (Arbeitsverzeichnis?)');
    expect(files.map((e) => e.$1), contains(_self), reason: '#709: Selbstausnahme greift nicht, Pfad von _self prüfen');
    expect(
      _findings(files),
      isEmpty,
      reason: '#709: Diese Testquellen nennen einen Ordner, der nur noch lokal beim Herausgeber liegt (E-116). '
          'Verweise auf frühere Dateien nur mit Dateinamen ohne Ordner schreiben.',
    );
  });

  test('#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen (AC-002)', () {
    final lines = File('.gitignore').readAsLinesSync().map((l) => l.trim()).toSet();
    final missing = <String>[for (final l in _ignoreLines) if (!lines.contains(l)) l];
    expect(missing, isEmpty, reason: '#709: In .gitignore fehlen diese Zeilen: $missing (Ordner nur lokal, E-116)');
  });

  test('#709 der Wächter enthält keines der Muster als Literal (AC-003)', () {
    final source = File(_self).readAsStringSync();
    final literal = <String>[for (final s in <String>[..._removed, ..._ignoreLines]) if (source.contains(s)) s];
    expect(
      literal,
      isEmpty,
      reason: '#709: $_self enthält diese Zeichenfolgen als ein Literal: $literal. '
          'Muster, erwartete Zeilen und Beispiele aus zwei Literalen zusammensetzen.',
    );
  });

  test('#709 Grenzfälle des Musters (AC-005)', () {
    // Beispiele mit einem der Muster oder dem Ordner „store“ sind aus zwei Literalen zusammengesetzt (Test 3).
    const comment = '// ' 'store/' 'privacy' '/x.md';
    final cases = <String, List<String>>{
      'https://play.google.com/' 'store/apps/details?id=de.inneso.familynexus': <String>[],
      'test/' 'store/' 'privacy_policy_x_test.dart': <String>[],
      'test/' 'store/docs_consistency_test.dart': <String>[],
      'test/' 'store/': <String>[],
      comment: <String>['store/' 'privacy'],
    };
    for (final MapEntry(key: text, value: expected) in cases.entries) {
      expect(_patternsIn(text), expected, reason: '#709: Trefferlogik für „$text“');
    }

    // Kontrollfall: dieselbe Kontrolldatei einmal unter einem fremden Pfad, einmal unter dem eigenen Pfad.
    final dir = Directory.systemTemp.createTempSync('fn_removed_paths');
    addTearDown(() => dir.deleteSync(recursive: true));
    final control = File('${dir.path}/control.dart')..writeAsStringSync('$comment\n');
    expect(
      _findings(<(String, File)>[('test/x_test.dart', control), (_self, control)]),
      <String>['test/x_test.dart: ' 'store/' 'privacy'],
      reason: '#709: genau der fremde Pfad wird mit dem Muster gemeldet, der eigene nicht',
    );
  });
}

// #709: Ausnahme von STD-TEST-01, freigegeben vom Herausgeber am 12.12.2026. Diese AC haben keinen eigenen Test, ihr
// Nachweis steht im PR zu #709: AC-004, AC-011, AC-013, AC-014, AC-015, AC-016, AC-017, AC-018, AC-019, AC-020,
// AC-021, AC-022, AC-023, AC-029, AC-030, AC-031, AC-032, AC-033, AC-034, AC-035, AC-036, AC-037, AC-038, AC-039,
// AC-040.

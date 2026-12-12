import 'dart:io';

import 'package:family_nexus/domain/privacy_policy_links.dart';
import 'package:flutter_test/flutter_test.dart';

/// #709 (E-116): Zustand nach dem Entfernen der Ordner der Store-Texte und der Exportunterlagen aus dem Repository.
/// Die Ordner liegen nur lokal beim Herausgeber; nach außen maßgeblich ist die veröffentlichte Datenschutzerklärung.
/// Diese Tests binden, was dazu im Repository stehen muss:
/// - die acht mit den Ordnern entfallenen Testdateien gibt es nicht mehr;
/// - `.gitignore` enthält den Abschnitt zu den nur lokalen Ordnern wörtlich, und `git` wertet ihn so aus;
/// - E-116 steht in ENTSCHEIDUNGEN.md, STORE.md beginnt mit dem Hinweis, README.md verlinkt die veröffentlichte
///   Erklärung (Adressen aus privacy_policy_links.dart).
/// Den Wächter für die Testquellen enthält removed_paths_test.dart. Pfade, die einen der dort gesuchten Ordner nennen,
/// sind hier aus zwei Literalen zusammengesetzt.

/// Die acht entfernten Testdateien (Dateinamen ohne Ordner).
const List<String> _removedTests = <String>[
  'description_test.dart',
  'privacy_policy_contact_test.dart',
  'privacy_policy_notifications_test.dart',
  'privacy_policy_parity_test.dart',
  'release_notes_test.dart',
  'review_notes_test.dart',
  'store_wording_test.dart',
  'contacts_drafts_test.dart',
];

/// Die Zeile für den Ordner der Exportunterlagen in `.gitignore`.
const String _exportLine = '/docs/' 'export-compliance/';

/// Leerzeile und Abschnitt am Ende von `.gitignore`, Zeile für Zeile ohne Toleranz.
const List<String> _ignoreSection = <String>[
  '',
  '# Store-Texte, Release Notes, Datenschutzerklärung, Store-Grafiken und Exportunterlagen:',
  '# nur lokal beim Herausgeber, seit #709 nicht im Repository (Entscheidungen vom 10. und 11.12.2026)',
  '/store/',
  _exportLine,
];

/// Startindizes, an denen [block] zusammenhängend in [lines] steht.
List<int> _occurrences(List<String> lines, List<String> block) => <int>[
      for (var i = 0; i + block.length <= lines.length; i++)
        if (Iterable<int>.generate(block.length).every((j) => lines[i + j] == block[j])) i,
    ];

/// Erste Abweichung des Abschnitts in [lines], nur aufgerufen, wenn er nicht zusammenhängend dasteht.
/// Anker ist die erste Zeile, die nach `trim()` der ersten Kommentarzeile des Abschnitts gleicht; verglichen werden die
/// fünf Positionen ab der Zeile davor. Die Anführungszeichen machen Leerraum am Zeilenrand sichtbar.
String _firstDeviation(List<String> lines) {
  final anchor = lines.indexWhere((l) => l.trim() == _ignoreSection[1]);
  if (anchor < 0) return 'es fehlt die Zeile „${_ignoreSection[1]}“';
  for (var j = 0; j < _ignoreSection.length; j++) {
    final i = anchor - 1 + j;
    final inRange = i >= 0 && i < lines.length;
    if (!inRange || lines[i] != _ignoreSection[j]) {
      return '${j + 1}. Zeile des Abschnitts: erwartet „${_ignoreSection[j]}“, '
          'gefunden ${inRange ? '„${lines[i]}“' : 'nichts'}';
    }
  }
  return 'der Abschnitt steht zusammenhängend da, wurde aber nicht gefunden';
}

/// Führt `git` mit fester Argumentliste ohne Shell im Paketstamm aus. Fehlt `git`, schlägt der Test fehl.
ProcessResult _git(List<String> args) {
  try {
    return Process.runSync('git', args, workingDirectory: Directory.current.path);
  } on ProcessException catch (e) {
    fail('#709: git ist nicht aufrufbar (${e.message}); der Test braucht git und wird nicht übersprungen');
  }
}

void main() {
  test('#709 die acht entfernten Testdateien gibt es nicht mehr (AC-012)', () {
    final present = <String>[
      for (final name in _removedTests)
        if (File('test/store/$name').existsSync()) 'test/store/$name',
    ];
    expect(present, isEmpty, reason: '#709: Diese entfernten Testdateien sind wieder vorhanden: $present');
  });

  test('#709 .gitignore enthält den Abschnitt zu den nur lokalen Ordnern wörtlich (AC-024)', () {
    final lines = File('.gitignore').readAsLinesSync();
    final found = _occurrences(lines, _ignoreSection);
    if (found.isEmpty) {
      fail('#709: Der Abschnitt zu den nur lokalen Ordnern fehlt in .gitignore oder weicht ab; ${_firstDeviation(lines)}');
    }
    expect(found, hasLength(1), reason: '#709: Der Abschnitt steht ${found.length}-mal in .gitignore statt genau einmal');
    for (final line in <String>['/store/', _exportLine]) {
      expect(
        lines.where((l) => l == line).length,
        1,
        reason: '#709: Die Zeile „$line“ steht nicht genau einmal in .gitignore',
      );
    }
  });

  test('#709 git schließt beide Ordner über .gitignore aus, Testquellen und App-Code nicht (AC-025)', () {
    const exportPath = 'docs/' 'export-compliance/x.md';
    final positive = _git(<String>['check-ignore', '-v', '--no-index', 'store/graphics/x.png', exportPath]);
    expect(
      positive.exitCode,
      0,
      reason: '#709: git check-ignore -v --no-index schließt die Pfade nicht aus: ${positive.stdout}${positive.stderr}',
    );
    // Ausgabe je Pfad: „Quelle:Zeile:Muster<TAB>Pfad“.
    final entries = <String, (String, String)>{
      for (final l in (positive.stdout as String).split('\n').where((l) => l.contains('\t')))
        l.substring(l.indexOf('\t') + 1): (
          l.substring(0, l.indexOf(':')),
          l.substring(l.indexOf(':', l.indexOf(':') + 1) + 1, l.indexOf('\t')),
        ),
    };
    for (final (path, pattern) in <(String, String)>[('store/graphics/x.png', '/store/'), (exportPath, _exportLine)]) {
      expect(
        entries[path],
        ('.gitignore', pattern),
        reason: '#709: $path ist nicht durch die Zeile „$pattern“ in .gitignore ausgeschlossen: ${positive.stdout}',
      );
    }

    final negative = _git(<String>[
      'check-ignore',
      '--no-index',
      'test/store/play_screenshots_test.dart',
      'lib/data/platform/store_launcher.dart',
    ]);
    expect(negative.stdout, isEmpty, reason: '#709: Testquellen oder App-Code sind ausgeschlossen: ${negative.stdout}');
    expect(negative.exitCode, 1, reason: '#709: git check-ignore (negativ) endet nicht mit 1: ${negative.stderr}');

    final tracked = _git(<String>['ls-files', '-ci', '--exclude-standard']);
    expect(tracked.exitCode, 0, reason: '#709: git ls-files -ci scheitert: ${tracked.stderr}');
    expect(tracked.stdout, isEmpty, reason: '#709: Eingecheckte Dateien, die ausgeschlossen sein müssten: ${tracked.stdout}');
  });

  test('#709 E-116 steht genau einmal in ENTSCHEIDUNGEN.md und enthält keine Freigabemarke (AC-026)', () {
    final lines = File('docs/ENTSCHEIDUNGEN.md').readAsLinesSync();
    final heads = <int>[for (var i = 0; i < lines.length; i++) if (lines[i].startsWith('## E-116 ')) i];
    expect(heads, hasLength(1), reason: '#709: Statt genau einer Überschrift „## E-116 …“ stehen ${heads.length} da');
    final start = heads.single;
    expect(lines[start], contains('#709'), reason: '#709: Die Überschrift von E-116 nennt #709 nicht');
    var end = lines.length;
    for (var i = start + 1; i < lines.length; i++) {
      if (lines[i].startsWith('## ')) {
        end = i;
        break;
      }
    }
    final section = lines.sublist(start, end);
    final markers = <String>[for (final l in section) if (l.trimLeft().startsWith('MARKE:')) l];
    expect(markers, isEmpty, reason: '#709: E-116 enthält Freigabemarken: $markers');
    final text = section.join('\n');
    for (final needle in <String>['.gitignore', 'test/tool/removed_paths_test.dart']) {
      expect(text, contains(needle), reason: '#709: E-116 nennt „$needle“ nicht');
    }
  });

  test('#709 docs/STORE.md beginnt mit dem Hinweis auf die nur lokalen Ordner (AC-027)', () {
    final lines = File('docs/STORE.md').readAsLinesSync();
    expect(lines, isNotEmpty, reason: '#709: STORE.md ist leer');
    expect(lines.first, '# Veröffentlichung in Google Play und App Store', reason: '#709: erste Zeile geändert');
    final stand = lines.indexWhere((l) => l.startsWith('Stand: '));
    expect(stand, greaterThan(0), reason: '#709: Zeile „Stand: …“ fehlt in STORE.md');
    final note = lines.sublist(1, stand).join('\n');
    expect(note.trim(), isNotEmpty, reason: '#709: Zwischen Überschrift und „Stand: …“ steht kein Hinweis');
    for (final needle in <String>[
      '#709',
      'E-116',
      '.gitignore',
      'privacyPublisherBody',
      'tool/make_icons.py',
      'tool/preview/compose_store_images.py',
    ]) {
      expect(note, contains(needle), reason: '#709: Der Hinweis vor „Stand: …“ nennt „$needle“ nicht');
    }
  });

  test('#709 README verlinkt die veröffentlichte Datenschutzerklärung, keine Datei im Repository (AC-028)', () {
    final readme = File('README.md').readAsStringSync();
    final local = RegExp(r'\]\(\s*(\./|/)?store/').allMatches(readme).map((m) => m.group(0)).toList();
    expect(local, isEmpty, reason: '#709: README.md verlinkt Dateien unter dem nur lokalen Store-Ordner: $local');
    for (final target in <String>['](${PrivacyPolicyLinks.de})', '](${PrivacyPolicyLinks.en})']) {
      expect(readme, contains(target), reason: '#709: README.md enthält das Linkziel „$target“ nicht');
    }
  });
}

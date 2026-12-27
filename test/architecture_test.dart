import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/text_norm.dart';

List<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart') && !posix(f.path).contains('/l10n/gen/'))
    .toList();

List<String> _imports(File f) => f
    .readAsLinesSync()
    .where((l) => l.startsWith('import '))
    .toList();

void main() {
  test('Domäne ist reines Dart: kein Flutter, keine Daten-/UI-Schicht', () {
    for (final f in _dartFiles('lib/domain')) {
      for (final i in _imports(f)) {
        expect(i, isNot(contains('package:flutter/')), reason: f.path);
        expect(i, isNot(contains('../data/')), reason: f.path);
        expect(i, isNot(contains('family_nexus/data/')), reason: f.path);
        expect(i, isNot(contains('/features/')), reason: f.path);
        expect(i, isNot(contains('/ui/')), reason: f.path);
        expect(i, isNot(contains('package:matrix')), reason: f.path);
        expect(i, isNot(contains('sqflite')), reason: f.path);
      }
    }
  });

  test('Präsentation greift nicht direkt auf Datenbank, Schlüsselspeicher oder SDKs zu', () {
    const forbidden = <String>[
      'sqflite',
      'package:matrix',
      'flutter_secure_storage',
      'flutter_vodozemac',
      'file_picker',
      'flutter_local_notifications',
      'flutter_timezone',
      'package:http/',
      '/data/db/',
      '/data/platform/key_store.dart',
    ];
    for (final f in <File>[..._dartFiles('lib/features'), ..._dartFiles('lib/ui')]) {
      for (final i in _imports(f)) {
        for (final bad in forbidden) {
          expect(i, isNot(contains(bad)), reason: '${f.path}: $i');
        }
      }
    }
  });

  test('keine print/debugPrint-Aufrufe in lib/', () {
    final re = RegExp(r'\b(print|debugPrint)\(');
    for (final f in _dartFiles('lib')) {
      expect(re.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('Argon2id (package:hashlib) nur in der Verschlüsselung der Exportdatei (#563, E-120)', () {
    final users = <String>[
      for (final f in _dartFiles('lib'))
        if (f.readAsStringSync().contains(RegExp('[\'"]package:hashlib/'))) posix(f.path),
    ];
    expect(users, <String>['lib/data/crypto/export_cipher.dart']);
  });

  test('die App verschlüsselt Exporte mit dem Produktaufwand (#563)', () {
    // Niedriger Aufwand und eigene Ableitung sind nur für Tests; kein anderer Test fiele damit auf.
    final uses = <String>[
      for (final f in _dartFiles('lib'))
        if (!posix(f.path).endsWith('lib/data/crypto/export_cipher.dart'))
          for (final line in f.readAsLinesSync())
            if (line.contains('ExportCipher(') || line.contains('exportCipher:')) line.trim(),
    ];
    expect(uses, <String>['this.exportCipher = const ExportCipher(),']);
  });

  test('Zufall in lib/ kommt nur aus Random.secure() (#563)', () {
    // Salt und Nonce der Exportdatei: Mit dem einfachen Generator bliebe jeder andere Test grün.
    final plain = RegExp(r'\bRandom\s*(\(|\.\s*new\b)');
    expect(plain.hasMatch('final r = Random();'), isTrue);
    expect(plain.hasMatch('final r = Random.secure();'), isFalse);
    expect(<String>[
      for (final f in _dartFiles('lib'))
        if (plain.hasMatch(f.readAsStringSync())) posix(f.path),
    ], isEmpty);
  });

  test('numerische Daten nur über formatDateNumeric (#260, #460)', () {
    // E-20: Tag und Monat zweistellig. DateFormat.yMd lässt die führende Null weg
    // und kam schon einmal zurück (#260, #460), weil die Regel nur in der Doku stand.
    final re = RegExp(r'DateFormat\.yMd\(');
    for (final f in _dartFiles('lib')) {
      expect(re.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('Android-spezifische Dart-Brücken liegen nur in data/platform', () {
    for (final f in _dartFiles('lib')) {
      if (posix(f.path).contains('lib/data/platform/')) continue;
      expect(f.readAsStringSync(), isNot(contains('MethodChannel(')), reason: f.path);
    }
  });
}

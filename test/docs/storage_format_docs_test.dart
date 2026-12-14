import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../fixtures/storage/storage_vectors.dart';
import '../support/text_norm.dart';

// #715 PR 1 von 2 (Speicherformat v1, E-74): Abhängigkeit und Doku folgen der Anforderung.
// Geprüft wird der Inhalt der Dateien, nicht ihr Zeilenende (`readNormalized`, #325).
// Eingaben V und Erwartungswerte kommen aus `test/fixtures/storage/storage_vectors.dart` (eine Quelle, STD-CODE-08),
// damit FS 5.6 zeichengleich mit dem Vektortest bleibt.

/// Die sieben Pakete aus F5-3: Name → (Version, Art im Lock).
const Map<String, (String, String)> _lockChanges = <String, (String, String)>{
  'webcrypto': ('0.6.4', 'direct main'),
  'boring': ('0.6.0', 'transitive'),
  'native_toolchain_cmake': ('0.3.4', 'transitive'),
  'change_case': ('2.2.0', 'transitive'),
  'code_assets': ('2.2.0', 'transitive'),
  'native_toolchain_c': ('0.19.6', 'transitive'),
  'objective_c': ('9.6.4', 'transitive'),
};

/// Erwartungswerte aus AC-006 (F5-6) und Testfall 16, dazu die Länge des Zwei-Block-Vektors (65 601 Byte).
final List<String> _expectedValues = <String>[
  expectedEmptyHex,
  expectedFamilyNexusHex,
  '$expectedTwoBlockLength',
  expectedTwoBlockSha256,
  expectedManifestHex,
  expectedManifestSha256,
  tc16Expected,
];

/// Vektoreingaben V (F5-6). IDs, Länge und Manifest-Klartext aus den Fixtures; nur die Schreibweisen der Tabelle der
/// Anforderung („`00` bis `1f`“, „i mod 251“) stehen als Literale.
final List<String> _vectorInputs = <String>[
  vFamily,
  vBlob,
  vPerson,
  '`00` bis `1f`',
  '`a0` bis `a7`',
  '`40` bis `5f`',
  '`b0` bis `bb`',
  '`c0` bis `df`',
  '`d0` bis `d7`',
  '${vTwoBlockPlain().length}',
  'i mod 251',
  utf8.decode(vManifestPlain()),
];

const List<String> _errorKinds = <String>[
  'notFnx',
  'damaged',
  'unsupportedVersion',
  'wrongKind',
  'wrongArea',
  'tooLarge',
  'hashMismatch',
  'authFailed',
  'unknownEpoch',
];

/// Überschrift von E-74 auf `main` @ `acbf8d42` (`docs/ENTSCHEIDUNGEN.md:472`, Q-07: in PR 1 unverändert).
const String _e74Heading =
    '## E-74 Familienspeicher auf Nextcloud (2026-10-28, geplant, nicht umgesetzt) — ergänzt E-11, E-19 — '
    '**schwer rückholbar** (Ablage- und Ereignisformat)';

/// Erst jede Folge von Leerraum (auch Zeilenumbrüche der hart umbrochenen FS, geschützte und schmale Leerzeichen) zu
/// einem Leerzeichen, dann Tausendertrenner in Zahlen entfernen. So zählen „65 541“, „65541“ und eine über das
/// Zeilenende umbrochene „65\n541“ gleich. Hex-Werte dürfen in der FS nicht umbrochen oder gruppiert werden
/// (Entwurf, Dokumentationsplan Punkt 4); das Entfernen eines Trenners nimmt nie ein Zeichen aus einem Wert heraus.
String _flat(String s) => s
    .replaceAll(RegExp('[\\s${String.fromCharCodes(<int>[0x00A0, 0x2009, 0x202F])}]+'), ' ')
    .replaceAll(RegExp(r'(?<=\d) (?=\d{3}(?!\d))'), '');

/// Abschnitt ab der Zeile, die mit [start] beginnt, bis vor die nächste Überschrift, die [end] trifft.
String _section(String text, String start, RegExp end) {
  final lines = text.split('\n');
  final from = lines.indexWhere((l) => l.startsWith(start));
  expect(from, isNot(-1), reason: 'Abschnitt „$start“ fehlt');
  final rest = lines.sublist(from + 1);
  final to = rest.indexWhere(end.hasMatch);
  return <String>[lines[from], ...(to < 0 ? rest : rest.sublist(0, to))].join('\n');
}

/// Pakete aus `pubspec.lock`: Name → (Version, Art).
Map<String, (String, String)> _lockPackages(String lock) {
  final out = <String, (String, String)>{};
  String? name;
  String? kind;
  for (final line in lock.split('\n')) {
    if (line.startsWith('sdks:')) break;
    final head = RegExp(r'^  ([a-z0-9_]+):$').firstMatch(line);
    if (head != null) {
      name = head.group(1);
      kind = null;
      continue;
    }
    final dep = RegExp(r'^    dependency: "?([^"]+)"?$').firstMatch(line);
    if (dep != null) kind = dep.group(1);
    final ver = RegExp(r'^    version: "([^"]+)"$').firstMatch(line);
    if (ver != null && name != null && kind != null) out[name] = (ver.group(1)!, kind);
  }
  return out;
}

/// Zeile `| `name` | … |` aus `docs/ABHAENGIGKEITEN.md` als Spalten ohne Rand.
List<List<String>> _depRows(String doc, String name) => doc
    .split('\n')
    .where((l) => l.startsWith('| `$name` |'))
    .map((l) => l.substring(1, l.length - 1).split('|').map((c) => c.trim()).toList())
    .toList();

/// Version als Zahlenliste (`0.19.6` → [0, 19, 6]); Zusätze wie `-dev` zählen nicht.
List<int> _version(String v) =>
    RegExp(r'\d+').allMatches(v.split(RegExp(r'[-+]')).first).map((m) => int.parse(m.group(0)!)).toList();

int _compareVersions(String a, String b) {
  final x = _version(a);
  final y = _version(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

void main() {
  final pubspec = readNormalized('pubspec.yaml');
  final lock = readNormalized('pubspec.lock');
  final deps = readNormalized('docs/ABHAENGIGKEITEN.md');

  group('Abhängigkeit (#715)', () {
    test('AC-001: pubspec.yaml pinnt webcrypto 0.6.4 exakt mit Kommentar, ohne cryptography und ohne boring', () {
      final section = RegExp(r'^dependencies:\n((?:[ \t].*\n|\n)*)', multiLine: true).firstMatch(pubspec)!.group(1)!;
      final lines = section.split('\n');
      final pins = lines.where((l) => RegExp(r'^\s*webcrypto\s*:').hasMatch(l)).toList();
      expect(pins, <String>['  webcrypto: 0.6.4'], reason: 'genau eine Zeile, exakt gepinnt, ohne ^ und ohne Bereich');
      final at = lines.indexOf('  webcrypto: 0.6.4');
      final comment = <String>[];
      for (var i = at - 1; i >= 0 && lines[i].startsWith('  #'); i--) {
        comment.insert(0, lines[i]);
      }
      expect(comment, isNotEmpty, reason: 'Kommentar zu Zweck und Lizenz direkt über der Zeile (Stil der übrigen Einträge)');
      expect(comment.join(' '), contains('Apache-2.0'), reason: 'Lizenz im Kommentar');
      expect(comment.join(' '), contains('#715'), reason: 'Zweck (Familienspeicher, #715) im Kommentar');
      expect(comment.join(' '), contains('AES-256-GCM'), reason: 'Zweck (AES-256-GCM) im Kommentar');
      expect(RegExp(r'\bcryptography\b').hasMatch(pubspec), isFalse, reason: '`cryptography` steht nirgends');
      final direct = RegExp(r'^  ([a-z_0-9]+):', multiLine: true).allMatches(pubspec).map((m) => m.group(1)).toSet();
      expect(direct, isNot(contains('boring')), reason: '`boring` nicht als direkte Abhängigkeit');
    });

    test('AC-001: pubspec.lock hat die 7 Pakete aus F5-3 mit Version und Art, Block sdks unverändert', () {
      final packages = _lockPackages(lock);
      _lockChanges.forEach((name, expected) {
        expect(packages[name], expected, reason: '$name in pubspec.lock');
      });
      expect(packages.containsKey('cryptography'), isFalse);
      expect(lock, endsWith('sdks:\n  dart: ">=3.13.5 <4.0.0"\n  flutter: ">=3.47.0"\n'));
    });

    test('AC-002: ABHAENGIGKEITEN.md führt webcrypto als direct main mit Datum, Lizenz und Hinweis auf E-74', () {
      final rows = _depRows(deps, 'webcrypto');
      expect(rows, hasLength(1), reason: 'genau eine Zeile `webcrypto`');
      final r = rows.single;
      expect(r.sublist(1, 5), <String>['direct main', '0.6.4', '2026-12-10', 'apache-2.0']);
      expect(r[5], '—', reason: 'webcrypto: Pub-Punkte nicht geprüft (Entwurf, Dokumentationsplan Punkt 3)');
      final note = r.last;
      for (final term in <String>['AES-256-GCM', '#715', 'E-74', 'STD-SEC-09']) {
        expect(note, contains(term), reason: 'Hinweis der Zeile webcrypto nennt „$term“');
      }
    });

    test('AC-002: neue transitive Zeilen boring, native_toolchain_cmake und change_case (Festlegung 1, F17)', () {
      const expected = <String, (String, String, List<String>)>{
        'boring': ('0.6.0', 'bsd-3-clause', <String>['BoringSSL']),
        'native_toolchain_cmake': ('0.3.4', 'apache-2.0', <String>['Quellen']),
        'change_case': ('2.2.0', 'mit', <String>['nicht aktiv gepflegt', 'native_toolchain_cmake', 'F17', 'E-74']),
      };
      expected.forEach((name, e) {
        final rows = _depRows(deps, name);
        expect(rows, hasLength(1), reason: 'genau eine Zeile `$name`');
        final r = rows.single;
        expect(r[1], 'transitive', reason: name);
        expect(r[2], e.$1, reason: '$name Version');
        expect(r[4], e.$2, reason: '$name Lizenz');
        for (final term in e.$3) {
          expect(r.last, contains(term), reason: 'Hinweis der Zeile $name nennt „$term“');
        }
      });
    });

    test('AC-002: code_assets, native_toolchain_c und objective_c nachgezogen (Version, kein altes Datum, Pub-Punkte —)', () {
      const raised = <String, (String, String)>{
        'code_assets': ('2.2.0', '2026-06-01'),
        'native_toolchain_c': ('0.19.6', '2026-06-29'),
        'objective_c': ('9.6.4', '2026-07-27'),
      };
      raised.forEach((name, e) {
        final rows = _depRows(deps, name);
        expect(rows, hasLength(1), reason: 'genau eine Zeile `$name`');
        final r = rows.single;
        expect(r[1], 'transitive', reason: name);
        expect(r[2], e.$1, reason: '$name Version');
        expect(r[3], isNot(e.$2), reason: '$name: das Datum der alten Version steht nicht mehr da');
        expect(r[3], matches(RegExp(r'^(\d{4}-\d{2}-\d{2}|—)$')), reason: '$name: Datum oder „—“');
        expect(r[4], 'bsd-3-clause', reason: '$name Lizenz');
        expect(r[5], '—', reason: '$name: Pub-Punkte der neuen Version nicht geprüft (A-06)');
        for (final m in RegExp(r'neuer: ([0-9][^ ,;)]*)').allMatches(r.last)) {
          expect(
            _compareVersions(m.group(1)!, e.$1),
            greaterThan(0),
            reason: '$name: veraltetes „neuer: ${m.group(1)}“ im Hinweis',
          );
        }
      });
    });

    test('AC-002: Stand-Zeile 2026-12-13, jede der 7 Versionen gleich pubspec.lock', () {
      final stand = deps.split('\n').firstWhere((l) => l.startsWith('Stand:'), orElse: () => '');
      expect(stand, contains('2026-12-13'));
      final packages = _lockPackages(lock);
      for (final name in _lockChanges.keys) {
        final rows = _depRows(deps, name);
        expect(rows, hasLength(1), reason: 'genau eine Zeile `$name`');
        expect(rows.single[2], packages[name]?.$1, reason: '$name: Version in ABHAENGIGKEITEN.md gleich pubspec.lock');
        expect(rows.single[1], packages[name]?.$2, reason: '$name: Art in ABHAENGIGKEITEN.md gleich pubspec.lock');
      }
    });
  });

  group('Dokumentation (#715)', () {
    final fs = readNormalized('docs/NEXTCLOUD_FAMILIENSPEICHER.md');

    test('AC-025: FS 5.6 „Format v1“ nach 5.5 mit allen Eingaben V, allen Erwartungswerten und den Fehlerarten', () {
      expect(
        fs.split('\n').where((l) => l.startsWith('### 5.6 ')).toList(),
        <String>['### 5.6 Format v1'],
        reason: 'Überschrift „### 5.6 Format v1“ genau einmal',
      );
      final i55 = fs.indexOf('\n### 5.5 ');
      final i56 = fs.indexOf('\n### 5.6 Format v1');
      final i6 = fs.indexOf('\n## 6.');
      expect(i56, greaterThan(i55), reason: '### 5.6 Format v1 steht nach 5.5');
      expect(i6, greaterThan(i56), reason: '### 5.6 Format v1 steht vor Abschnitt 6');
      final section = _flat(_section(fs, '### 5.6 Format v1', RegExp(r'^#{2,3} ')));
      for (final v in <String>[..._vectorInputs, ..._expectedValues, ..._errorKinds, 'OperationError']) {
        expect(section, contains(_flat(v)), reason: 'FS 5.6 nennt „$v“ nicht wörtlich');
      }
      for (final v in <String>['webcrypto', '0.6.4', '32-Byte', '2147483647', '16777216']) {
        expect(section, contains(v), reason: 'FS 5.6 nennt „$v“ nicht (Bibliothek, Festlegung 5, Vorbedingungen AC-033)');
      }
    });

    test('AC-025: FS §5.1 „Algorithmen“ nennt webcrypto, BoringSSL und WebCrypto, nicht mehr die offene Prüfung', () {
      final s51 = _section(fs, '### 5.1 ', RegExp(r'^#{2,3} '));
      final m = RegExp(r'^- \*\*Algorithmen[^\n]*(?:\n  [^\n]*)*', multiLine: true).allMatches(s51).toList();
      expect(m, hasLength(1), reason: 'genau ein Punkt „Algorithmen“ in §5.1');
      final point = m.single.group(0)!.replaceAll(RegExp(r'\s+'), ' ');
      for (final term in <String>['webcrypto', 'BoringSSL', 'WebCrypto', 'AES-256-GCM']) {
        expect(point, contains(term), reason: 'Punkt „Algorithmen“ nennt „$term“ nicht');
      }
      expect(point, isNot(contains('wird in `ABHAENGIGKEITEN.md` geprüft')));
      expect(point, isNot(contains('(Vorschlag)')), reason: 'Algorithmus und Bibliothek sind festgelegt (F-4)');
    });

    test('AC-026: E-74-Nachtrag (S1, PR 1) mit Bibliothek, Paketen, Build und F13 bis F17, Überschrift unverändert', () {
      final decisions = readNormalized('docs/ENTSCHEIDUNGEN.md');
      final heads = decisions.split('\n').where((l) => l.startsWith('## E-74 ')).toList();
      expect(heads, <String>[_e74Heading], reason: 'Überschrift von E-74 zeichengleich zu main @ acbf8d42 (Q-07)');
      final e74 = _section(decisions, '## E-74 ', RegExp(r'^## E-75 '));
      for (final term in <String>[
        'webcrypto',
        '0.6.4',
        'boring',
        'native_toolchain_cmake',
        'change_case',
        'fetch',
        'checkout',
        'STD-SEC-09',
        'BoringSSL',
        '#684',
        'F13',
        'F14',
        'F15',
        'F16',
        'F17',
        '13.12.2026',
        '#715',
      ]) {
        expect(e74, contains(term), reason: 'E-74 nennt „$term“ nicht');
      }
      expect(e74, isNot(contains('Bestätigung durch den Herausgeber bei der Freigabe offen')));
    });

    test('AC-027: ARCHITEKTUR.md nennt die neuen Ordner, die Bezeichner und den einzigen Ort von package:webcrypto', () {
      final architecture = readNormalized('docs/ARCHITEKTUR.md');
      for (final term in <String>[
        'domain/storage/',
        'data/storage/',
        'FnxFormat',
        'StorageFormatV1',
        'StorageNames',
        'StorageCrypto',
        'package:webcrypto',
        'lib/data/storage/storage_crypto.dart',
        'test/architecture_storage_test.dart',
      ]) {
        expect(architecture, contains(term), reason: 'docs/ARCHITEKTUR.md nennt „$term“ nicht');
      }
    });

    test('AC-028: README „Requirements“ nennt webcrypto, glibc 2.34 und Windows ARM64', () {
      final readme = readNormalized('README.md');
      final section = _section(readme, '## Requirements', RegExp(r'^## ')).replaceAll(RegExp(r'\s+'), ' ');
      for (final term in <String>['webcrypto', '2.34', 'ARM64', 'dart-lang/tools']) {
        expect(section, contains(term), reason: 'README „Requirements“ nennt „$term“ nicht');
      }
    });

    test('AC-029: Codetestplan hat genau eine Zeile #715 mit den Chrome-Läufen, Stand 2026-12-13', () {
      final plan = readNormalized('User E2E Test/Codetestplan_Offene_Issues.md');
      final rows = plan.split('\n').where((l) => l.startsWith('| #715')).toList();
      expect(rows, hasLength(1), reason: 'genau eine Zeile, die mit „| #715“ beginnt');
      final row = rows.single;
      for (final term in <String>[
        '--platform chrome',
        '--wasm',
        'storage_crypto_vectors_test.dart',
        'fnx_format_test.dart',
        'storage_format_v1_test.dart',
        'Firefox',
        'Safari',
      ]) {
        expect(row, contains(term), reason: 'Zeile #715 nennt „$term“ nicht');
      }
      final stand = plan.split('\n').firstWhere((l) => l.startsWith('Stand:'), orElse: () => '');
      expect(stand, contains('2026-12-13'));
      expect(stand, contains('#715'));
    });

    test('AC-030: Checkliste hat den Plattform-Pflichtschritt zu #715 (bssl_dart im Paket, Folge für #684)', () {
      final list = readNormalized('User E2E Test/Checkliste_Geraetenachtests.md').split('\n');
      final points = <String>[];
      for (var i = 0; i < list.length; i++) {
        if (!list[i].startsWith('- [ ]') || !list[i].contains('#715')) continue;
        final buf = StringBuffer(list[i]);
        for (var j = i + 1; j < list.length && list[j].startsWith('  '); j++) {
          buf.write(' ${list[j].trim()}');
        }
        points.add(buf.toString());
      }
      final hits = points.where((p) => p.contains('bssl_dart')).toList();
      expect(hits, hasLength(1), reason: 'genau ein Punkt „- [ ]“ zu #715 mit bssl_dart');
      for (final term in <String>['#684', '1.3.0', 'libbssl_dart.so', 'Frameworks/', 'Release-Build', 'Firefox', 'Safari']) {
        expect(hits.single, contains(term), reason: 'Pflichtschritt #715 nennt „$term“ nicht');
      }
    });
  });
}

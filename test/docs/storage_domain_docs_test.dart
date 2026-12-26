import 'package:flutter_test/flutter_test.dart';

import '../support/text_norm.dart';

// #715 PR 2a (Domäne des Familienspeichers, E-74): Die Doku folgt der Anforderung von 2a (D-4). Geprüft wird der
// Inhalt der Dateien, nicht ihr Zeilenende (`readNormalized`, #325). Liest Dokumente über `dart:io` und ist darum
// von den Chrome-Läufen ausgenommen (D-5). `test/docs/storage_format_docs_test.dart` (PR 1) bleibt unverändert und
// grün; die Überschrift von E-74 prüft dort AC 026 (PR 1) zeichengleich.
//
// AC-093 (PR-Text) hat keinen Test; Nachweis per Durchsicht des PR-Texts nach Q-04 (Ausnahme bestätigt vom
// Herausgeber, 15.12.2026).

/// Datum der Doku von 2a (Tag der Teilungsentscheidung, bestätigt vom Herausgeber am 15.12.2026).
const String _docDate = '2026-12-15';

/// Satz zu D-1 im Nachtrag PR 2a, zeichengleich (Wortlaut bestätigt vom Herausgeber am 15.12.2026).
const String _d1Sentence = 'D-1 bestätigt (Herausgeber, 14.12.2026); in 2a nur der Teil zu '
    '`test/architecture_storage_test.dart`, der Teil zu `storage_format_docs_test.dart` folgt mit PR 2b';

/// Anfang des Nachtrags von 2a (eigener Aufzählungspunkt auf oberster Ebene in E-74).
const String _nachtrag2a = '- **Nachtrag 15.12.2026 (#715, S1 PR 2a):**';

/// Anfang des Nachtrags von PR 1 (bleibt zeichengleich).
const String _nachtrag1 = '- **Nachtrag 13.12.2026 (#715, S1 PR 1):**';

/// Jede Folge von Leerraum (auch Zeilenumbrüche der hart umbrochenen FS) zu einem Leerzeichen.
String _flat(String s) => s.replaceAll(RegExp(r'\s+'), ' ');

/// Abschnitt ab der Zeile, die mit [start] beginnt, bis vor die nächste Zeile, die [end] trifft.
String _section(String text, String start, RegExp end) {
  final lines = text.split('\n');
  final from = lines.indexWhere((l) => l.startsWith(start));
  expect(from, isNot(-1), reason: 'Abschnitt „$start“ fehlt');
  final rest = lines.sublist(from + 1);
  final to = rest.indexWhere(end.hasMatch);
  return <String>[lines[from], ...(to < 0 ? rest : rest.sublist(0, to))].join('\n');
}

/// Aufzählungspunkt auf oberster Ebene, der mit [start] beginnt, samt eingerückten Folgezeilen (bis zur nächsten
/// Zeile ohne Einrückung). Prüft, dass es genau einen solchen Punkt in [text] gibt.
String _topLevelPoint(String text, String start) {
  final lines = text.split('\n');
  final starts = <int>[
    for (var i = 0; i < lines.length; i++)
      if (lines[i].startsWith(start)) i,
  ];
  expect(starts, hasLength(1), reason: 'genau ein Punkt, der mit „$start“ beginnt');
  final buf = <String>[lines[starts.single]];
  for (var i = starts.single + 1; i < lines.length && lines[i].startsWith(' '); i++) {
    buf.add(lines[i].trim());
  }
  return buf.join(' ');
}

/// Prüft, dass [text] jeden Begriff aus [terms] enthält; [where] nennt die Stelle in der Meldung.
void _expectTerms(String text, List<String> terms, String where) {
  for (final term in terms) {
    expect(text, contains(term), reason: '$where nennt „$term“ nicht');
  }
}

/// Prüft, dass [text] keinen Begriff aus [terms] enthält.
void _expectNoTerms(String text, List<String> terms, String where) {
  for (final term in terms) {
    expect(text, isNot(contains(term)), reason: '$where nennt noch „$term“');
  }
}

void main() {
  final fs = readNormalized('docs/NEXTCLOUD_FAMILIENSPEICHER.md');
  final heading = RegExp(r'^#{2,3} ');

  group('FS §5.1 und §5.2 (#715 PR 2a)', () {
    test('AC-088: §5.1 nennt blobId und 5.6.3 (Kontext C, Kopf), nicht mehr „Datei-ID“; Verweis auf 5.6.7 und MDEK', () {
      final s51 = _flat(_section(fs, '### 5.1 ', heading));
      _expectTerms(s51, <String>['blobId', '5.6.3', '5.6.7', 'MDEK'], 'FS §5.1');
      _expectNoTerms(s51, <String>['Datei-ID'], 'FS §5.1');
    });

    test('AC-088: §5.2 verweist für den Kopf auf 5.6.2, ohne „Schlüssel-ID“', () {
      final s52 = _flat(_section(fs, '### 5.2 ', heading));
      _expectTerms(s52, <String>['5.6.2'], 'FS §5.2');
      _expectNoTerms(s52, <String>['Schlüssel-ID'], 'FS §5.2');
    });
  });

  group('FS §5.5, §6, §7, §9, §10, §11 (#715 PR 2a, Domänenteil)', () {
    test('AC-089: §5.5 nennt StorageItem, SharedArea, PrivateArea und ManifestArea statt SharedStorageItem/PrivateStorageItem', () {
      final s55 = _flat(_section(fs, '### 5.5 ', heading));
      _expectTerms(s55, <String>['SharedArea', 'PrivateArea', 'ManifestArea'], 'FS §5.5');
      // `StorageItem` als eigenes Wort: „SharedStorageItem“ zählt nicht als Treffer.
      expect(RegExp(r'(?<![A-Za-z])StorageItem\b').hasMatch(s55), isTrue, reason: 'FS §5.5 nennt „StorageItem“ nicht');
      _expectNoTerms(s55, <String>['SharedStorageItem', 'PrivateStorageItem'], 'FS §5.5');
    });

    test('AC-089: §6 nach 5.5 gefasst (Stichtag gesetzt und erreicht, nie benutzt, ab sofort privat)', () {
      final s6 = _flat(_section(fs, '## 6. ', RegExp(r'^## ')));
      _expectTerms(s6, <String>['Stichtag gesetzt und erreicht', 'nie benutzt', 'ab sofort privat'], 'FS §6');
      _expectNoTerms(s6, <String>['Ist ein Mitglied einmal privat'], 'FS §6');
    });

    test('AC-089: §7 nennt die sechs Rechte und actor == areaOwner, ohne die alten Signaturen', () {
      final s7 = _flat(_section(fs, '## 7. ', RegExp(r'^## ')));
      _expectTerms(
        s7,
        <String>[
          'canConfigureStorage',
          'canWriteArea',
          'canDeleteStorageItem',
          'canRenameStorageItem',
          'canReplaceStorageItem',
          'canReadPrivateArea',
          'actor == areaOwner',
        ],
        'FS §7',
      );
      _expectNoTerms(
        s7,
        <String>['canDeleteStorageItem(owner, me, isModerator)', 'canReadPrivateArea(target, me, today)'],
        'FS §7',
      );
    });

    test('AC-089: §9 nennt 507, S5 und 1 GB = 2^30 Byte', () {
      final s9 = _flat(_section(fs, '## 9. ', RegExp(r'^## ')));
      _expectTerms(s9, <String>['507', 'S5'], 'FS §9');
      final gb = <String>['2^30', '1 073 741 824', '1073741824'];
      expect(gb.any(s9.contains), isTrue, reason: 'FS §9 nennt 1 GB = 2^30 (bzw. 1 073 741 824) Byte nicht');
    });

    test('AC-089: §10 nennt expectedBlob, conflict, lastSeen, S4 und 5.6.6, nicht mehr die 24-Stunden-Regel', () {
      final s10 = _flat(_section(fs, '## 10. ', RegExp(r'^## ')));
      _expectTerms(s10, <String>['expectedBlob', 'conflict', 'lastSeen', 'S4', '5.6.6'], 'FS §10');
      _expectNoTerms(s10, <String>['älter als 24 h', 'räumt ein Moderator-Gerät auf'], 'FS §10');
    });

    test('AC-089: §11 nennt StorageTypesV1 und StorageNames statt der Namensbereinigung aus AttachmentPolicy', () {
      final s11 = _flat(_section(fs, '## 11. ', RegExp(r'^## ')));
      _expectTerms(s11, <String>['StorageTypesV1', 'StorageNames'], 'FS §11');
      _expectNoTerms(s11, <String>['Namensbereinigung aus `AttachmentPolicy`'], 'FS §11');
    });
  });

  group('FS 5.6.6, Tabelle der Operationen (#715 PR 2a)', () {
    List<String> rows(String start) => fs.split('\n').where((l) => l.startsWith(start)).toList();

    test('AC-096: Zeile create nennt invalid:enc auch für size außerhalb 0 bis 2^40', () {
      final create = rows('| `create(');
      expect(create, hasLength(1), reason: 'genau eine Tabellenzeile, die mit „| `create(“ beginnt');
      final row = create.single;
      expect(row, contains('invalid:enc'));
      expect(row.contains('1 099 511 627 776') || row.contains('2^40'), isTrue,
          reason: 'Zeile create nennt die Grenze 1 099 511 627 776 bzw. 2^40 nicht');
    });

    test('AC-096: Zeile replace nennt den Ordner bei notFound', () {
      final replace = rows('| `replace(');
      expect(replace, hasLength(1), reason: 'genau eine Tabellenzeile, die mit „| `replace(“ beginnt');
      final row = replace.single;
      expect(row, contains('Ordner'));
      expect(row, contains('notFound'));
    });

    test('#778: limit:version steht als letzte Prüfung bei rename und replace, delete nennt den Höchstwert', () {
      String row(String start) => rows(start).single;
      for (final start in <String>['| `rename(', '| `replace(']) {
        expect(row(start).split(' | ')[1], endsWith('→ `limit:version`'), reason: start);
      }
      expect(row('| `delete('), isNot(contains('limit:version')));
      expect(row('| `delete('), contains('höchstens 2 147 483 647'));
    });
  });

  group('E-74, Nachtrag PR 2a (#715)', () {
    final decisions = readNormalized('docs/ENTSCHEIDUNGEN.md');

    test('AC-097: genau eine Überschrift E-74; Nachtrag PR 1 bleibt, eigener Nachtrag PR 2a steht danach', () {
      expect(decisions.split('\n').where((l) => l.startsWith('## E-74 ')).toList(), hasLength(1));
      final e74 = _section(decisions, '## E-74 ', RegExp(r'^## E-75 '));
      expect(e74, contains('**Nachtrag 13.12.2026 (#715, S1 PR 1):**'));
      expect(e74, contains('(Bestätigung durch den Herausgeber erbeten)'));
      expect(e74, isNot(contains('Bestätigung durch den Herausgeber bei der Freigabe offen')));
      final lines = e74.split('\n');
      final at1 = lines.indexWhere((l) => l.startsWith(_nachtrag1));
      final at2a = lines.indexWhere((l) => l.startsWith(_nachtrag2a));
      expect(at1, isNot(-1), reason: 'Nachtrag PR 1 fehlt als Punkt auf oberster Ebene');
      expect(at2a, greaterThan(at1), reason: 'Nachtrag PR 2a fehlt oder steht nicht nach dem Nachtrag von PR 1');
    });

    test('AC-097: Nachtrag PR 2a nennt Dateien, Schalter, ManifestGuard, Teilung, D/K-Punkte und A-05', () {
      final e74 = _section(decisions, '## E-74 ', RegExp(r'^## E-75 '));
      final point = _topLevelPoint(e74, _nachtrag2a);
      _expectTerms(
        point,
        <String>[
          '15.12.2026',
          '#715',
          'PR 2a',
          'PR 2b',
          'lib/domain/storage/',
          'StorageFlags.enabled = false',
          'ManifestGuard',
          'lastSeen',
          'permissions.dart',
          'StorageRemote',
          'ManifestWriter',
          'BlobUploader',
          'FakeNextcloud',
          'D-1',
          'D-2',
          'D-4',
          'D-5',
          'K-2',
          'K-3',
          'K-4',
          'K-7',
          'K-8',
          'D-3',
          'K-1',
          'K-5',
          'K-6',
          'folgen mit PR 2b',
          'STD-CODE-04',
          'STD-CODE-06',
          'bestätigt (Herausgeber, 14.12.2026)',
        ],
        'Nachtrag PR 2a',
      );
    });

    test('AC-097: Nachtrag PR 2a enthält den Satz zu D-1 zeichengleich', () {
      final e74 = _section(decisions, '## E-74 ', RegExp(r'^## E-75 '));
      final point = _topLevelPoint(e74, _nachtrag2a);
      expect(point, contains(_d1Sentence));
    });
  });

  group('Codetestplan, Zeile #715 (#715 PR 2a)', () {
    final plan = readNormalized('User E2E Test/Codetestplan_Offene_Issues.md');

    test('AC-092: genau eine Zeile #715 mit Stand 2a: Testdateien, Chrome-Läufe, Ausnahmen, Pflichtläufe, Lücke', () {
      final rows = plan.split('\n').where((l) => l.startsWith('| #715')).toList();
      expect(rows, hasLength(1), reason: 'genau eine Zeile, die mit „| #715“ beginnt');
      final row = rows.single;
      final label = row.substring(1).split('|').first;
      expect(label, contains('2a'), reason: 'erste Spalte nennt PR 1 und PR 2a');
      _expectTerms(
        row,
        <String>[
          'manifest_codec_test.dart',
          'manifest_view_test.dart',
          'manifest_ops_test.dart',
          'storage_permissions_test.dart',
          'storage_key_ring_test.dart',
          'storage_quota_test.dart',
          'privacy_rule_test.dart',
          'storage_paths_test.dart',
          'manifest_benchmark_test.dart',
          'storage_domain_docs_test.dart',
          'architecture_storage_test.dart',
          '--platform chrome',
          '--wasm',
          'ausgenommen',
          'flutter analyze',
          'check_lib_size',
          'PR 2b',
          'S2 bis S5',
          'ManifestGuard',
          'Firefox',
          'Safari',
          'Release-Build',
          'Geräte',
        ],
        'Zeile #715',
      );
      _expectNoTerms(row, <String>['PR 1 von 2', 'Teile von PR 2:'], 'Zeile #715');
    });

    test('AC-092: Stand-Zeile beginnt mit „Stand: 2026-12-15 (Eintrag #715, PR 2a)“ und nennt weiter 2026-12-13', () {
      final stand = plan.split('\n').firstWhere((l) => l.startsWith('Stand:'), orElse: () => '');
      expect(stand, startsWith('Stand: $_docDate (Eintrag #715, PR 2a)'));
      expect(stand, contains('2026-12-13'));
    });
  });

  group('ARCHITEKTUR.md, Baum domain/storage/ (#715 PR 2a)', () {
    test('AC-095: ARCHITEKTUR.md nennt die neuen Typen der Domäne', () {
      final architecture = readNormalized('docs/ARCHITEKTUR.md');
      _expectTerms(
        architecture,
        <String>[
          'StorageFlags',
          'StorageItem',
          'ManifestGuard',
          'ManifestView',
          'StorageTree',
          'ManifestOps',
          'StorageKeyRing',
          'StoragePaths',
        ],
        'docs/ARCHITEKTUR.md',
      );
    });
  });
}

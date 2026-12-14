import 'dart:convert';

import 'package:family_nexus/domain/storage/storage_format_v1.dart';
import 'package:flutter_test/flutter_test.dart';

// #715 S1-AC8 (Teil Format): eingefrorene Konstanten v1, Zahlregel `readInt` und Formen von ID, Matrix-ID und MIME
// (Fassung 4, 4.1 und 4.5). Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`. Pflichtläufe auf der VM,
// mit `flutter test --platform chrome` und mit `--wasm`; die Zahlregel muss überall dasselbe ergeben
// (unter dart2js ist `1.0 is int` wahr, auf der VM falsch).

const int _maxRev = 4503599627370496;

/// U+0660 (arabisch-indische Null): Ziffer nach Unicode, aber nicht aus `[0-9]`. Über den Codepunkt gebildet, damit
/// kein Zeichen mit Schreibrichtung wörtlich im Quelltext steht.
final String _arabicZero = String.fromCharCode(0x0660);

void main() {
  group('AC-021 S1-AC8: Konstanten als Literale (4.1 bis 4.5)', () {
    test('AC-021 S1-AC8: Block, Tag und Kopflängen', () {
      expect(StorageFormatV1.blockSize, 65536);
      expect(StorageFormatV1.tagLength, 16);
      expect(StorageFormatV1.contentHeaderLength, 28);
      expect(StorageFormatV1.manifestHeaderLength, 88);
    });

    test('AC-021 S1-AC8: Größengrenzen Inhalt 2^40 und Manifest 16 MiB', () {
      expect(StorageFormatV1.maxContentLength, 1099511627776);
      expect(StorageFormatV1.maxManifestLength, 16777216);
    });

    test('AC-021 S1-AC8: Einträge, rev, Eintragsversion und Zeitstempel', () {
      expect(StorageFormatV1.maxEntries, 10000);
      expect(StorageFormatV1.minRev, 1);
      expect(StorageFormatV1.maxRev, 4503599627370496);
      expect(StorageFormatV1.minEntryVersion, 1);
      expect(StorageFormatV1.maxEntryVersion, 2147483647);
      expect(StorageFormatV1.minTimestamp, 946684800000);
      expect(StorageFormatV1.maxTimestamp, 4102444800000);
      expect(
        DateTime.fromMillisecondsSinceEpoch(StorageFormatV1.minTimestamp, isUtc: true),
        DateTime.utc(2000),
      );
      expect(
        DateTime.fromMillisecondsSinceEpoch(StorageFormatV1.maxTimestamp, isUtc: true),
        DateTime.utc(2100),
      );
    });

    test('AC-021 S1-AC8: Name, MIME, Matrix-ID, Tiefe und Kontextkennung', () {
      expect(StorageFormatV1.minNameLength, 1);
      expect(StorageFormatV1.maxNameLength, 100);
      expect(StorageFormatV1.minMimeLength, 1);
      expect(StorageFormatV1.maxMimeLength, 127);
      expect(StorageFormatV1.minMatrixIdLength, 3);
      expect(StorageFormatV1.maxMatrixIdLength, 255);
      expect(StorageFormatV1.maxDepth, 16);
      expect(StorageFormatV1.contextDomain, 'de.inneso.familynexus.storage.v1');
    });
  });

  group('AC-021 S1-AC8: Zahlregel readInt(x, 0, 2^52) mit x aus jsonDecode', () {
    int? read(String json) => StorageFormatV1.readInt(jsonDecode(json), 0, _maxRev);

    const cases = <String, int?>{
      '1': 1,
      '1.0': 1,
      '1e3': 1000,
      '1.5': null,
      '-0': 0,
      '9007199254740993': null,
      '4503599627370497': null,
      '"1"': null,
      'null': null,
      'true': null,
      '[1]': null,
      '{"v":1}': null,
    };
    cases.forEach((json, expected) {
      test('AC-021 S1-AC8: readInt($json) ergibt $expected', () {
        expect(read(json), expected);
      });
    });

    test('AC-021 S1-AC8: Unter- und Obergrenze angenommen, Grenze ± 1 abgelehnt', () {
      expect(read('0'), 0);
      expect(read('4503599627370496'), _maxRev);
      expect(read('-1'), isNull);
      expect(read('4503599627370497'), isNull);
      expect(StorageFormatV1.readInt(jsonDecode('946684800000'), 946684800000, 4102444800000), 946684800000);
      expect(StorageFormatV1.readInt(jsonDecode('946684799999'), 946684800000, 4102444800000), isNull);
      expect(StorageFormatV1.readInt(jsonDecode('4102444800000'), 946684800000, 4102444800000), 4102444800000);
      expect(StorageFormatV1.readInt(jsonDecode('4102444800001'), 946684800000, 4102444800000), isNull);
      expect(StorageFormatV1.readInt(jsonDecode('2147483647'), 1, 2147483647), 2147483647);
      expect(StorageFormatV1.readInt(jsonDecode('2147483648'), 1, 2147483647), isNull);
      expect(StorageFormatV1.readInt(jsonDecode('0'), 1, 2147483647), isNull);
    });

    test('AC-021: nicht endliche Zahlen werden abgelehnt', () {
      expect(StorageFormatV1.readInt(double.nan, 0, _maxRev), isNull);
      expect(StorageFormatV1.readInt(double.infinity, 0, _maxRev), isNull);
      expect(StorageFormatV1.readInt(double.negativeInfinity, 0, _maxRev), isNull);
    });

    test('AC-021: Ergebnis ist immer int (auch für 1.0 und 1e3)', () {
      expect(read('1.0'), isA<int>());
      expect(read('1e3'), isA<int>());
    });
  });

  group('AC-021 S1-AC8: Formen von ID, Matrix-ID und MIME', () {
    test('AC-021 S1-AC8: ID mit genau 32 Kleinbuchstaben-Hex', () {
      expect(StorageFormatV1.isId('0123456789abcdef0123456789abcdef'), isTrue);
      expect(StorageFormatV1.isId('ffeeddccbbaa99887766554433221100'), isTrue);
      for (final bad in <String>[
        '0123456789abcdef0123456789abcde',
        '0123456789abcdef0123456789abcdef0',
        '0123456789abcdef0123456789abcdeF',
        '0123456789abcdef0123456789abcdeg',
        '',
        ' 123456789abcdef0123456789abcdef',
        '0123456789abcdef0123456789abcdef\n', // gültige ID mit Zeilenumbruch (kein `$` vor `\n`)
        '${_arabicZero}123456789abcdef0123456789abcdef',
        '0123456789abcdef0123456789abcde$_arabicZero',
      ]) {
        expect(StorageFormatV1.isId(bad), isFalse, reason: jsonEncode(bad));
      }
    });

    test('AC-021 S1-AC8: Matrix-ID 3 bis 255 UTF-16-Einheiten, beginnt mit @, enthält :', () {
      expect(StorageFormatV1.isMatrixId('@a:'), isTrue);
      expect(StorageFormatV1.isMatrixId('@${'a' * 253}:'), isTrue, reason: '255 Einheiten');
      expect(StorageFormatV1.isMatrixId('@anna:example.org'), isTrue);
      expect(StorageFormatV1.isMatrixId('@:'), isFalse, reason: '2 Einheiten');
      expect(StorageFormatV1.isMatrixId('@${'a' * 254}:'), isFalse, reason: '256 Einheiten');
      expect(StorageFormatV1.isMatrixId('anna:example.org'), isFalse, reason: 'ohne führendes @');
      expect(StorageFormatV1.isMatrixId('@annaexample.org'), isFalse, reason: 'ohne :');
      expect(StorageFormatV1.isMatrixId(''), isFalse);
    });

    test('AC-021 S1-AC8: MIME 1 bis 127 Zeichen aus [a-z0-9.+/-]', () {
      expect(StorageFormatV1.isMime('application/pdf'), isTrue);
      expect(
        StorageFormatV1.isMime('application/vnd.openxmlformats-officedocument.wordprocessingml.document'),
        isTrue,
      );
      final mime127 = 'application/${'x' * 115}';
      expect(mime127.length, 127);
      expect(StorageFormatV1.isMime(mime127), isTrue);
      expect(StorageFormatV1.isMime('application/${'x' * 116}'), isFalse, reason: '128 Zeichen');
      expect(StorageFormatV1.isMime(''), isFalse);
      expect(StorageFormatV1.isMime('Text/Plain'), isFalse);
      expect(StorageFormatV1.isMime('a b'), isFalse);
      expect(StorageFormatV1.isMime('text/plain;charset=utf-8'), isFalse);
    });

    test('AC-021 AC-015 (b4): SHA-256-Hex mit genau 64 Zeichen [0-9a-f]', () {
      const sha = 'c9fc3f19cba0edefa80739500210a9a08f81481e894cc1ef05627125ab125bad';
      expect(StorageFormatV1.isSha256Hex(sha), isTrue);
      expect(StorageFormatV1.isSha256Hex('0' * 64), isTrue);
      for (final bad in <String>[
        '',
        sha.substring(0, 63),
        '${sha}0',
        '${sha.substring(0, 63)}D',
        '${sha.substring(0, 63)}g',
        ' ${sha.substring(1)}',
        '${sha.substring(0, 63)}\n',
        '$sha\n', // gültiger Hash mit Zeilenumbruch (kein `$` vor `\n`)
        '$_arabicZero${sha.substring(1)}',
        '${sha.substring(0, 63)}$_arabicZero',
      ]) {
        expect(StorageFormatV1.isSha256Hex(bad), isFalse, reason: jsonEncode(bad));
      }
    });
  });
}

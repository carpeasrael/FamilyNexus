import 'dart:typed_data';

import 'package:family_nexus/domain/encrypted_export.dart';
import 'package:flutter_test/flutter_test.dart';

/// Format v1 der Exportdatei (#563, E-120), ohne Kryptografie.
Matcher _fails(ExportError e) => throwsA(isA<ExportException>().having((x) => x.error, 'error', e));

void main() {
  final salt = Uint8List.fromList(List<int>.generate(16, (i) => 0x20 + i));
  final nonce = Uint8List.fromList(List<int>.generate(12, (i) => 0x80 + i));

  Uint8List file({int sealedLength = 16, void Function(Uint8List f)? edit}) {
    final head = ExportFormat.header(kind: ExportKind.localReport, cost: ExportKdfCost.standard, salt: salt, nonce: nonce);
    final out = Uint8List(head.length + sealedLength)..setAll(0, head);
    edit?.call(out);
    return out;
  }

  test('Kopf Byte für Byte', () {
    final head = ExportFormat.header(kind: ExportKind.onlineReport, cost: ExportKdfCost.standard, salt: salt, nonce: nonce);
    expect(head, <int>[
      ...'FNEXPORT'.codeUnits, 1, 2, 1, // Version, Art, Ableitung
      0, 0, 0x4c, 0, 2, 1, // 19 456 KiB, 2 Durchläufe, Parallelität 1
      ...salt, ...nonce,
    ]);
    expect(head, hasLength(ExportFormat.headerLength));
  });

  test('Kopf lehnt falsche Längen und Aufwand außerhalb der Lesegrenzen ab', () {
    Uint8List build({Uint8List? s, Uint8List? n, ExportKdfCost cost = ExportKdfCost.standard}) =>
        ExportFormat.header(kind: ExportKind.localReport, cost: cost, salt: s ?? salt, nonce: n ?? nonce);
    expect(() => build(s: Uint8List(15)), throwsArgumentError);
    expect(() => build(n: Uint8List(16)), throwsArgumentError);
    expect(() => build(cost: const ExportKdfCost(memoryKiB: 32769, iterations: 2)), throwsArgumentError);
  });

  test('Lesen liefert die Felder des Kopfs', () {
    final h = ExportFormat.parse(file(sealedLength: 20));
    expect(h.kindCode, ExportKind.localReport.code);
    expect((h.cost.memoryKiB, h.cost.iterations), (19456, 2));
    expect(h.salt, salt);
    expect(h.nonce, nonce);
    expect(h.bytes, hasLength(45));
    expect(h.sealed, hasLength(20));
  });

  group('Fehlerart je Fall, bevor abgeleitet wird', () {
    test('Größe', () {
      expect(() => ExportFormat.parse(Uint8List(ExportFormat.maxFileBytes + 1)), _fails(ExportError.tooLarge));
      expect(ExportFormat.parse(file(sealedLength: ExportFormat.maxPlainBytes + 16)).sealed, hasLength(ExportFormat.maxPlainBytes + 16));
    });

    test('Kennung: leer, zu kurz, fremd, gekipptes Bit', () {
      expect(() => ExportFormat.parse(Uint8List(0)), _fails(ExportError.notAnExport));
      expect(() => ExportFormat.parse(Uint8List.sublistView(file(), 0, 7)), _fails(ExportError.notAnExport));
      expect(() => ExportFormat.parse(Uint8List.fromList('FamilyNexus – lokal'.runes.toList())), _fails(ExportError.notAnExport));
      for (var i = 0; i < 8; i++) {
        expect(() => ExportFormat.parse(file(edit: (f) => f[i] ^= 1)), _fails(ExportError.notAnExport), reason: 'Byte $i');
      }
    });

    test('abgeschnitten: 8, 9, 44, 45 und 60 Byte sind beschädigt, 61 Byte sind vollständig', () {
      for (final n in <int>[8, 9, 44, 45, 60]) {
        expect(() => ExportFormat.parse(Uint8List.sublistView(file(), 0, n)), _fails(ExportError.damaged), reason: '$n Byte');
      }
      expect(ExportFormat.parse(file()).sealed, hasLength(16));
    });

    test('andere Version, auch bei kurzer Datei, und andere Ableitung', () {
      expect(() => ExportFormat.parse(file(edit: (f) => f[8] = 2)), _fails(ExportError.unsupportedVersion));
      expect(
        () => ExportFormat.parse(Uint8List.sublistView(file(edit: (f) => f[8] = 2), 0, 9)),
        _fails(ExportError.unsupportedVersion),
      );
      expect(() => ExportFormat.parse(file(edit: (f) => f[10] = 2)), _fails(ExportError.unsupportedVersion));
    });

    test('Aufwand an und außerhalb der Lesegrenzen', () {
      Uint8List cost(int m, int t, [int p = 1]) => file(edit: (f) {
            ByteData.sublistView(f).setUint32(11, m);
            f[15] = t;
            f[16] = p;
          });
      for (final (m, t) in <(int, int)>[(1024, 1), (32768, 3)]) {
        expect(ExportFormat.parse(cost(m, t)).cost.memoryKiB, m);
      }
      for (final (m, t, p) in <(int, int, int)>[
        (1023, 1, 1), (32769, 1, 1), (0xffffffff, 1, 1), (0, 2, 1), //
        (19456, 0, 1), (19456, 4, 1), (19456, 2, 0), (19456, 2, 2),
      ]) {
        expect(() => ExportFormat.parse(cost(m, t, p)), _fails(ExportError.damaged), reason: 'm=$m t=$t p=$p');
      }
    });

    test('unbekannte Art fällt vor der Authentifizierung nicht auf', () {
      expect(ExportFormat.parse(file(edit: (f) => f[9] = 0x77)).kindCode, 0x77);
      expect(ExportKind.fromCode(0x77), isNull);
    });
  });

  test('Fehlertext nennt nur die Fehlerart', () {
    expect(const ExportException(ExportError.damaged).toString(), 'ExportException(damaged)');
  });

  group('Passwortregeln', () {
    test('13 Zeichen abgelehnt, 14 angenommen; 512 angenommen, 513 abgelehnt', () {
      expect(ExportPassword.check('a' * 13), ExportPasswordProblem.tooShort);
      expect(ExportPassword.check('a' * 14), isNull);
      expect(ExportPassword.check('a' * 512), isNull);
      expect(ExportPassword.check('a' * 513), ExportPasswordProblem.tooLong);
    });

    test('gezählt werden Unicode-Zeichen, nicht UTF-16-Einheiten', () {
      expect(ExportPassword.check('👍' * 13), ExportPasswordProblem.tooShort);
      expect(ExportPassword.check('👍' * 14), isNull);
    });

    test('Wiederholung muss genau gleich sein, auch bei Leerzeichen am Rand', () {
      const pw = 'vierzehn-Zeichen';
      expect(ExportPassword.check(pw, repeated: pw), isNull);
      expect(ExportPassword.check(pw, repeated: '$pw '), ExportPasswordProblem.mismatch);
      expect(ExportPassword.check('kurz', repeated: 'anders'), ExportPasswordProblem.tooShort);
    });

    test('Öffnen: nur nicht leer und höchstens 512', () {
      expect(ExportPassword.canTry(''), isFalse);
      expect(ExportPassword.canTry('a'), isTrue);
      expect(ExportPassword.canTry('a' * 512), isTrue);
      expect(ExportPassword.canTry('a' * 513), isFalse);
    });
  });
}

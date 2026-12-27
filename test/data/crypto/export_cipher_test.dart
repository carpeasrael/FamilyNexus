import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:family_nexus/data/crypto/export_cipher.dart';
import 'package:family_nexus/domain/encrypted_export.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashlib/hashlib.dart' show Argon2, Argon2Type, Argon2Version;
import 'package:webcrypto/webcrypto.dart';

import 'export_vectors.dart';

/// Verschlüsselung der Exportdatei (#563, E-120).
Uint8List _hex(String s) =>
    Uint8List.fromList(<int>[for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);

Matcher _fails(ExportError e) => throwsA(isA<ExportException>().having((x) => x.error, 'error', e));

const String _password = 'ein-langes-Passwort';
const String _text = 'Familie Test\n@anna:fake.test\nÜbersicht für Zoë 👨‍👩‍👧';

void main() {
  var derivations = 0;
  // Zählt die Ableitungen und rechnet im selben Isolate: So ist belegt, wann nicht abgeleitet wird.
  final cipher = ExportCipher(
    cost: ExportKdfCost.minimum,
    derive: (input) async {
      derivations++;
      return ExportCipher.deriveKey(input);
    },
  );
  late Uint8List sealed;

  setUpAll(() async => sealed = await cipher.seal(_text, password: _password, kind: ExportKind.localReport));
  setUp(() => derivations = 0);

  Uint8List flipped(int at, [int bit = 1]) => Uint8List.fromList(sealed)..[at] ^= bit;

  Future<void> expectError(Uint8List file, ExportError error, {required bool derives, String? reason}) async {
    derivations = 0;
    await expectLater(cipher.open(file, password: _password), _fails(error), reason: reason);
    expect(derivations, derives ? 1 : 0, reason: '${reason ?? ''} Ableitungen');
  }

  /// Datei mit gültigem Tag, aber frei gewähltem Kopf-Byte Art und Klartext.
  Future<Uint8List> authentic({required int kind, required List<int> plain}) async {
    final head = Uint8List.fromList(Uint8List.sublistView(sealed, 0, ExportFormat.headerLength))..[9] = kind;
    final h = ExportFormat.parse(sealed);
    final key = await AesGcmSecretKey.importRawKey(
      ExportCipher.deriveKey((password: utf8.encode(_password), salt: h.salt, memoryKiB: 1024, iterations: 1)),
    );
    return Uint8List.fromList(<int>[...head, ...await key.encryptBytes(plain, h.nonce, additionalData: head)]);
  }

  group('Bibliotheken gegen veröffentlichte und fremde Vektoren', () {
    test('Argon2id: RFC 9106, Abschnitt 5.3', () {
      final key = Argon2(
        type: Argon2Type.argon2id,
        version: Argon2Version.v13,
        parallelism: 4,
        memorySizeKB: 32,
        iterations: 3,
        hashLength: 32,
        salt: List<int>.filled(16, 2),
        key: List<int>.filled(8, 3),
        personalization: List<int>.filled(12, 4),
      ).convert(List<int>.filled(32, 1)).bytes;
      expect(key, _hex('0d640df58d78766c08c037a34a8b53c9d01ef0452d75b65eb52520e96b01e659'));
    });

    for (final (i, v) in argon2idVectors.indexed) {
      test('Argon2id gegen die C-Referenz: Nr. $i, ${v.m} KiB, t = ${v.t}', () {
        expect(
          ExportCipher.deriveKey((password: _hex(v.password), salt: _hex(v.salt), memoryKiB: v.m, iterations: v.t)),
          _hex(v.key),
        );
      });
    }

    test('AES-256-GCM: Testfälle 14 und 16 (McGrew/Viega)', () async {
      final k14 = await AesGcmSecretKey.importRawKey(Uint8List(32));
      expect(
        await k14.encryptBytes(Uint8List(16), Uint8List(12)),
        _hex('cea7403d4d606b6e074ec5d3baf39d18d0d1c8a799996bf0265b98b5d48ab919'),
      );
      final k16 = await AesGcmSecretKey.importRawKey(_hex('feffe9928665731c6d6a8f9467308308' * 2));
      expect(
        await k16.encryptBytes(
          _hex('d9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a72'
              '1c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39'),
          _hex('cafebabefacedbaddecaf888'),
          additionalData: _hex('feedfacedeadbeeffeedfacedeadbeefabaddad2'),
        ),
        _hex('522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa'
            '8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f66276fc6ece0f4e1768cddf8853bb2d551b'),
      );
    });
  });

  test('eine mit Python (argon2-cffi, cryptography) erzeugte Datei mit Produktwerten lässt sich öffnen', () async {
    // salt = bytes(range(16)); nonce = bytes(range(100, 112))
    // head = b'FNEXPORT' + bytes([1, 1, 1]) + struct.pack('>I', 19456) + bytes([2, 1]) + salt + nonce
    // key = hash_secret_raw(password, salt, 2, 19456, 1, 32, Type.ID, 19)
    // head + AESGCM(key).encrypt(nonce, text, head)
    final file = File('test/fixtures/export/v1_local.fnexport').readAsBytesSync();
    // Ohne Testnaht: echte Ableitung im Hintergrund.
    final opened = await const ExportCipher().open(file, password: 'Geprüft-mit-Python-👍');
    expect(opened.kind, ExportKind.localReport);
    expect(opened.text, 'Übersicht für Zoë 👨‍👩‍👧\nZeile 2');
  });

  test('Standard: Produktwerte aus E-120 stehen im Kopf, Ableitung im Hintergrund', () async {
    const standard = ExportCipher();
    expect(standard.derive, ExportCipher.deriveInBackground);
    final file = await standard.seal('x', password: _password, kind: ExportKind.onlineReport);
    final h = ExportFormat.parse(file);
    expect((h.cost.memoryKiB, h.cost.iterations, h.kindCode), (19456, 2, 2));
    expect((await standard.open(file, password: _password)).text, 'x');
  });

  testWidgets('Ableitung im Hintergrund läuft auch in Widget-Tests, mit runAsync', (tester) async {
    final text = await tester.runAsync(() async {
      const standard = ExportCipher();
      final file = await standard.seal('x', password: _password, kind: ExportKind.localReport);
      return (await standard.open(file, password: _password)).text;
    });
    expect(text, 'x');
  });

  group('Rundlauf', () {
    for (final (name, text) in <(String, String)>[
      ('leer', ''),
      ('ein Zeichen', 'a'),
      ('Umlaute, Emoji, Zeilenumbrüche', _text),
    ]) {
      test(name, () async {
        final file = await cipher.seal(text, password: _password, kind: ExportKind.onlineReport);
        expect(file, hasLength(utf8.encode(text).length + 61));
        final opened = await cipher.open(file, password: _password);
        expect((opened.kind, opened.text), (ExportKind.onlineReport, text));
      });
    }

    test('genau 8 MiB geht, ein Byte mehr nicht (keine Ableitung); gezählt wird UTF-8', () async {
      final max = 'a' * ExportFormat.maxPlainBytes;
      final file = await cipher.seal(max, password: _password, kind: ExportKind.localReport);
      expect(file, hasLength(ExportFormat.maxFileBytes));
      expect((await cipher.open(file, password: _password)).text == max, isTrue);
      derivations = 0;
      await expectLater(cipher.seal('${max}a', password: _password, kind: ExportKind.localReport), _fails(ExportError.tooLarge));
      await expectLater(
        cipher.seal('ä${'a' * (ExportFormat.maxPlainBytes - 1)}', password: _password, kind: ExportKind.localReport),
        _fails(ExportError.tooLarge),
      );
      expect(derivations, 0);
    });
  });

  test('die Datei enthält keinen Klartext, zwei Versiegelungen desselben Texts sind verschieden', () async {
    final raw = latin1.decode(sealed);
    for (final secret in <String>['Familie Test', '@anna', 'fake.test', _password]) {
      expect(raw, isNot(contains(secret)));
    }
    final again = await cipher.seal(_text, password: _password, kind: ExportKind.localReport);
    final a = ExportFormat.parse(sealed);
    final b = ExportFormat.parse(again);
    expect(b.salt, isNot(a.salt));
    expect(b.nonce, isNot(a.nonce));
    expect(b.sealed, isNot(a.sealed));
  });

  group('Fehler beim Öffnen', () {
    test('ohne Ableitung: zu groß, fremd, andere Version, zu kurz, andere Ableitung, Aufwand außerhalb der Grenzen', () async {
      await expectError(Uint8List(ExportFormat.maxFileBytes + 1), ExportError.tooLarge, derives: false);
      await expectError(utf8.encode('FamilyNexus – lokale Daten'), ExportError.notAnExport, derives: false);
      await expectError(flipped(0), ExportError.notAnExport, derives: false);
      await expectError(flipped(8, 2), ExportError.unsupportedVersion, derives: false);
      await expectError(Uint8List.sublistView(sealed, 0, 60), ExportError.damaged, derives: false);
      await expectError(flipped(10, 2), ExportError.unsupportedVersion, derives: false);
      await expectError(flipped(11, 0x80), ExportError.damaged, derives: false, reason: 'Speicher');
      await expectError(flipped(15), ExportError.damaged, derives: false, reason: 'Durchläufe 0');
      await expectError(flipped(16, 2), ExportError.damaged, derives: false, reason: 'Parallelität 3');
    });

    test('falsches Passwort', () async {
      await expectLater(cipher.open(sealed, password: '$_password '), _fails(ExportError.wrongPasswordOrDamaged));
    });

    test('jedes Feld ist gebunden: ein gekipptes Bit fällt auf', () async {
      final last = sealed.length - 1;
      for (final (name, at, bit) in <(String, int, int)>[
        ('Art', 9, 3), // lokal wird online
        ('Speicher', 14, 1), // 1 025 KiB, innerhalb der Grenzen
        ('Durchläufe', 15, 2), // 3, innerhalb der Grenzen
        ('Salt, erstes Byte', 17, 1),
        ('Salt, letztes Byte', 32, 0x80),
        ('Nonce, erstes Byte', 33, 1),
        ('Nonce, letztes Byte', 44, 0x80),
        ('Chiffrat', 45, 1),
        ('Tag, erstes Byte', last - 15, 1),
        ('Tag, letztes Byte', last, 0x80),
      ]) {
        await expectError(flipped(at, bit), ExportError.wrongPasswordOrDamaged, derives: true, reason: name);
      }
    });

    test('abgeschnitten ab 61 Byte und verlängert', () async {
      for (final n in <int>[61, sealed.length - 1]) {
        await expectError(Uint8List.sublistView(sealed, 0, n), ExportError.wrongPasswordOrDamaged, derives: true, reason: '$n');
      }
      await expectError(Uint8List.fromList(<int>[...sealed, 0]), ExportError.wrongPasswordOrDamaged, derives: true);
    });

    test('authentifiziert, aber unbekannte Art bzw. kein gültiges UTF-8', () async {
      await expectError(await authentic(kind: 0x77, plain: utf8.encode('neu')), ExportError.unsupportedVersion, derives: true);
      await expectError(await authentic(kind: 1, plain: <int>[0x61, 0xff]), ExportError.damaged, derives: true);
    });
  });

  test('eine fremde Datei fällt vor dem Passwort auf, auch bei leerem Passwort', () async {
    await expectLater(cipher.open(Uint8List(100), password: ''), _fails(ExportError.notAnExport));
  });

  test('Umgebungsfehler werden nicht als falsches Passwort gemeldet', () async {
    // 32 Byte sind verlangt; ein Fehler der Ableitung selbst geht unverändert nach oben.
    final broken = ExportCipher(derive: (_) => throw UnsupportedError('kein Speicher'));
    await expectLater(broken.open(sealed, password: _password), throwsUnsupportedError);
    // Auch aus dem Entschlüsseln: nur `OperationError` heißt „falsches Passwort oder beschädigt“.
    final code = File('lib/data/crypto/export_cipher.dart').readAsStringSync();
    expect(RegExp(r'on \w+').allMatches(code.split('Future<OpenedExport> open(').last).map((m) => m.group(0)).toList(),
        <String>['on OperationError', 'on FormatException']);
    expect(code, isNot(contains('catch (')));
  });

  test('Vorbedingungen: Passwortregeln beim Versiegeln, leeres Passwort beim Öffnen, falsche Schlüssellänge', () async {
    await expectLater(cipher.seal('x', password: 'a' * 13, kind: ExportKind.localReport), throwsArgumentError);
    await expectLater(cipher.open(sealed, password: ''), throwsArgumentError);
    expect(derivations, 0);
    final short = ExportCipher(cost: ExportKdfCost.minimum, derive: (_) async => Uint8List(16));
    await expectLater(short.seal('x', password: _password, kind: ExportKind.localReport), throwsStateError);
  });
}

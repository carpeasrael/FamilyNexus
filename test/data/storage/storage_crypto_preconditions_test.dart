import 'dart:typed_data';

import 'package:family_nexus/data/storage/storage_crypto.dart';
import 'package:family_nexus/domain/storage/fnx_format.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_randoms.dart';
import '../../fixtures/storage/storage_test_helpers.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 S1-AC1: Vorbedingungen von `StorageCrypto`, fail-closed mit `ArgumentError` vor jedem Hash- und Kryptoaufruf.
// Nur 32-Byte-Schlüssel (Festlegung 5), gültige IDs und Hash-Form (Q-01, A-05), Wertebereiche beim Versiegeln
// (K-1, Q-06). Ohne `dart:io`; der 16-MiB-Fall ist für die VM gedacht (Chrome nicht Pflicht).

/// Ungültige IDs nach den Formen aus `StorageFormatV1` (AC-021), je mit Beschreibung für den Testnamen: 31 und
/// 33 Zeichen, Großbuchstabe, `g`; dazu Formfälle (Entwurf, `isId`): `\n` am Ende (mit 32 Zeichen Gesamtlänge und
/// nach 32 gültigen Zeichen, gegen ein `$`, das vor einem abschließenden Zeilenumbruch passt) und die arabisch-indische
/// Ziffer U+0660 an einer Stelle bei richtiger Länge (gegen `\d` oder eine Ziffernprüfung über Unicode).
final List<(String, String)> _badIds = <(String, String)>[
  ('31 Zeichen', '0123456789abcdef0123456789abcde'),
  ('33 Zeichen', '0123456789abcdef0123456789abcdef0'),
  ('mit Großbuchstabe', '0123456789Abcdef0123456789abcdef'),
  ('mit g', '0123456789abcdefg123456789abcdef'),
  (r'31 Zeichen + \n (Länge 32)', '0123456789abcdef0123456789abcde\n'),
  (r'32 Zeichen + \n', '0123456789abcdef0123456789abcdef\n'),
  ('mit U+0660 statt 0 (Länge 32)', '${String.fromCharCode(0x0660)}123456789abcdef0123456789abcdef'),
];

void main() {
  final crypto = StorageCrypto(random: CountingStorageRandom());
  final fn = fromHex(expectedFamilyNexusHex);
  final fnSha = sha256Hex(fn);
  final m = fromHex(expectedManifestHex);

  Uint8List? keyFor(int epoch) => epoch == 3 ? vAreaKeyEpoch3() : null;

  /// Schlüssel, Klartexte und Dateien aus V, die in den Vorbedingungsfällen übergeben werden, dazu [extra]. Keiner
  /// davon darf in der Textdarstellung des `ArgumentError` stehen (AC-014).
  Map<String, List<int>> secretsV([Map<String, List<int>> extra = const <String, List<int>>{}]) =>
      <String, List<int>>{
        'DEK': vDek(),
        'Bereichsschlüssel 3': vAreaKeyEpoch3(),
        'Klartext FamilyNexus': vFamilyNexusPlain(),
        'Klartext Manifest': vManifestPlain(),
        'Datei FamilyNexus': fn,
        'Datei Manifest': m,
        ...extra,
      };

  Future<Uint8List> openFn({Uint8List? dek, String familyId = vFamily, String blobId = vBlob, String? sha, Uint8List? file}) =>
      crypto.openContent(
        dek: dek ?? vDek(),
        familyId: familyId,
        area: const SharedArea(),
        blobId: blobId,
        file: file ?? fn,
        expectedSha256: sha ?? fnSha,
      );

  Future<Uint8List> openM({StorageKeyLookup? keys, String familyId = vFamily, Uint8List? file}) async =>
      (await crypto.openManifest(
        keyFor: keys ?? keyFor,
        familyId: familyId,
        area: PrivateArea(vPerson),
        file: file ?? m,
      ))
          .plain;

  test('AC-015 Gegenprobe: die gültigen Vektoren öffnen mit Schlüsseln und IDs aus V', () async {
    expect(await openFn(), vFamilyNexusPlain());
    expect(await openM(), vManifestPlain());
  });

  group('AC-015 (a) S1-AC1: nur 32-Byte-Schlüssel (Festlegung 5)', () {
    for (final n in <int>[0, 16, 31, 33]) {
      final key = byteRange(0x00, n); // Byte i = i: DEK aus V gekürzt bzw. verlängert
      Map<String, List<int>> secrets(Uint8List file, Uint8List plain) =>
          <String, List<int>>{'Schlüssel': key, 'Klartext': plain, 'Datei': file};

      test('AC-015 (a) S1-AC1: DEK mit $n Byte, sealContent ergibt ArgumentError ohne Ausgabe', () async {
        await expectArgumentError(
          crypto.sealContent(
            dek: key,
            familyId: vFamily,
            area: const SharedArea(),
            blobId: vBlob,
            plain: vFamilyNexusPlain(),
          ),
          secrets(Uint8List(0), vFamilyNexusPlain()),
        );
      });

      test('AC-015 (a) S1-AC1: DEK mit $n Byte, openContent mit dem gültigen Vektor und echtem Hash ergibt ArgumentError', () async {
        await expectArgumentError(openFn(dek: key), secrets(fn, vFamilyNexusPlain()));
      });

      test('AC-015 (a) S1-AC1: Bereichsschlüssel mit $n Byte, sealManifest ergibt ArgumentError ohne Ausgabe', () async {
        await expectArgumentError(
          crypto.sealManifest(
            areaKey: key,
            epoch: 3,
            familyId: vFamily,
            area: PrivateArea(vPerson),
            plain: vManifestPlain(),
          ),
          secrets(Uint8List(0), vManifestPlain()),
        );
      });

      test('AC-015 (a) S1-AC1: keyFor liefert $n Byte, openManifest ergibt ArgumentError, nicht unknownEpoch', () async {
        await expectArgumentError(openM(keys: (int e) => e == 3 ? key : null), secrets(m, vManifestPlain()));
      });
    }

    test('AC-015 (a) S1-AC1: 16-Byte-Schlüssel ergibt kein AES-128-Ergebnis, auch bei leerem Klartext', () async {
      await expectArgumentError(
        crypto.sealContent(
          dek: byteRange(0x00, 16),
          familyId: vFamily,
          area: const SharedArea(),
          blobId: vBlob,
          plain: Uint8List(0),
        ),
        secretsV(<String, List<int>>{'DEK 16 Byte': byteRange(0x00, 16)}),
      );
      await expectArgumentError(
        crypto.sealManifest(
          areaKey: byteRange(0x40, 16),
          epoch: 3,
          familyId: vFamily,
          area: const SharedArea(),
          plain: Uint8List(0),
        ),
        secretsV(<String, List<int>>{'Bereichsschlüssel 16 Byte': byteRange(0x40, 16)}),
      );
    });
  });

  group('AC-015 (b2) (b3) S1-AC1: ungültige familyId und blobId (Q-01)', () {
    for (final (label, id) in _badIds) {
      test('AC-015 (b2) S1-AC1: familyId $label ergibt ArgumentError bei sealContent, openContent, sealManifest, openManifest', () async {
        await expectArgumentError(
          crypto.sealContent(dek: vDek(), familyId: id, area: const SharedArea(), blobId: vBlob, plain: vFamilyNexusPlain()),
          secretsV(),
        );
        await expectArgumentError(openFn(familyId: id), secretsV());
        await expectArgumentError(
          crypto.sealManifest(
            areaKey: vAreaKeyEpoch3(),
            epoch: 3,
            familyId: id,
            area: PrivateArea(vPerson),
            plain: vManifestPlain(),
          ),
          secretsV(),
        );
        await expectArgumentError(openM(familyId: id), secretsV());
      });

      test('AC-015 (b3) S1-AC1: blobId $label ergibt ArgumentError bei sealContent und openContent', () async {
        await expectArgumentError(
          crypto.sealContent(dek: vDek(), familyId: vFamily, area: const SharedArea(), blobId: id, plain: vFamilyNexusPlain()),
          secretsV(),
        );
        await expectArgumentError(openFn(blobId: id), secretsV());
      });
    }

    test('AC-015 (b2) (b3) S1-AC1: leere familyId bzw. blobId ergibt ArgumentError', () async {
      await expectArgumentError(openFn(familyId: ''), secretsV());
      await expectArgumentError(openFn(blobId: ''), secretsV());
      await expectArgumentError(openM(familyId: ''), secretsV());
    });

    test('AC-015 (b2) (b3) S1-AC1: ungültige IDs werden vor der Kopfprüfung abgelehnt (leere Datei ergibt ArgumentError, nicht notFnx)', () async {
      for (final (_, id) in _badIds) {
        await expectArgumentError(openFn(familyId: id, file: Uint8List(0)), secretsV());
        await expectArgumentError(openFn(blobId: id, file: Uint8List(0)), secretsV());
        await expectArgumentError(openM(familyId: id, file: Uint8List(0)), secretsV());
      }
    });
  });

  group('AC-015 (b4) S1-AC1: expectedSha256 nicht in der Form 64 Zeichen [0-9a-f] (A-05)', () {
    final last = fnSha[63];
    final cases = <String, String>{
      'leer': '',
      'ein Hex-Zeichen zu kurz': fnSha.substring(0, 63),
      'ein Hex-Zeichen zu lang': '${fnSha}0',
      'mit Großbuchstabe': '${fnSha.substring(0, 63)}${RegExp('[a-f]').hasMatch(last) ? last.toUpperCase() : 'A'}',
      'mit Nicht-Hex-Zeichen': '${fnSha.substring(0, 63)}g',
      // Formfälle (Entwurf, `isSha256Hex`): `\n` am Ende bei Länge 64 (gegen ein `$` vor abschließendem
      // Zeilenumbruch) und U+0660 bei Länge 64 (gegen `\d` bzw. eine Ziffernprüfung über Unicode).
      r'63 Hex-Zeichen + \n (Länge 64)': '${fnSha.substring(0, 63)}\n',
      '63 Hex-Zeichen + U+0660 (Länge 64)': '${fnSha.substring(0, 63)}${String.fromCharCode(0x0660)}',
    };
    cases.forEach((label, bad) {
      test('AC-015 (b4) S1-AC1: $label ergibt ArgumentError, kein Klartext', () async {
        expect(bad, isNot(fnSha));
        await expectArgumentError(openFn(sha: bad), <String, List<int>>{
          'DEK': vDek(),
          'Klartext': vFamilyNexusPlain(),
          'Datei': fn,
        });
      });
    });

    test('AC-015 (b4) S1-AC1: falsche Hash-Form wird vor der Kopfprüfung abgelehnt (leere Datei ergibt ArgumentError)', () async {
      await expectArgumentError(openFn(sha: '', file: Uint8List(0)), secretsV());
    });
  });

  group('AC-033 S1-AC1: Vorbedingungen beim Versiegeln, fail-closed (K-1, Q-06)', () {
    Future<Uint8List> seal(int epoch, Uint8List plain) => crypto.sealManifest(
          areaKey: vAreaKeyEpoch3(),
          epoch: epoch,
          familyId: vFamily,
          area: PrivateArea(vPerson),
          plain: plain,
        );

    Future<OpenedManifest> openWith(int epoch, Uint8List file) => crypto.openManifest(
          keyFor: (int e) => e == epoch ? vAreaKeyEpoch3() : null,
          familyId: vFamily,
          area: PrivateArea(vPerson),
          file: file,
        );

    for (final epoch in <int>[2147483648, 0, -1, 4294967296]) {
      test('AC-033 S1-AC1: sealManifest mit Epoche $epoch ergibt ArgumentError ohne Ergebnis', () async {
        await expectArgumentError(seal(epoch, vManifestPlain()), <String, List<int>>{
          'Bereichsschlüssel': vAreaKeyEpoch3(),
          'Klartext': vManifestPlain(),
        });
      });
    }

    test('AC-033 S1-AC1: Epoche 1 wird angenommen, openManifest mit keyFor(1) liefert Kopf-Epoche 1', () async {
      final file = await seal(1, vManifestPlain());
      expect(file.sublist(8, 12), <int>[0, 0, 0, 1]);
      final opened = await openWith(1, file);
      expect(opened.plain, vManifestPlain());
      expect(opened.epoch, 1);
    });

    test('AC-033 S1-AC1: Epoche 2 147 483 647 wird angenommen, Kopf 7fffffff, Rundlauf mit keyFor(2147483647)', () async {
      final file = await seal(2147483647, vManifestPlain());
      expect(hexOf(file.sublist(8, 12)), '7fffffff');
      final opened = await openWith(2147483647, file);
      expect(opened.plain, vManifestPlain());
      expect(opened.epoch, 2147483647);
    });

    test('AC-033 S1-AC1: openManifest lässt jede Epoche ≥ 1 durch die Kopfprüfung, unbekannte ergibt unknownEpoch', () async {
      final file = await seal(2147483647, vManifestPlain());
      await expectFailure(openM(file: file), FnxFailure.unknownEpoch, secretsV(<String, List<int>>{'Datei': file}));
      final asked = <int>[];
      final high = withByte(withByte(withByte(withByte(m, 8, 0xff), 9, 0xff), 10, 0xff), 11, 0xff);
      final secrets = secretsV(<String, List<int>>{'Datei': high});
      await expectFailure(
        openM(
          file: high,
          keys: (int e) {
            asked.add(e);
            return null;
          },
        ),
        FnxFailure.unknownEpoch,
        secrets,
      );
      expect(asked, <int>[4294967295], reason: 'Kopf-Epoche ffffffff unverändert an keyFor');
    });

    test('AC-033 S1-AC1: 16 777 216 Byte Klartext ergibt 16 781 400 Byte, openManifest öffnet byte-gleich', () async {
      final plain = mod251(16777216);
      final file = await seal(3, plain);
      expect(file.length, 16781400);
      expect(file.length, 88 + 16777216 + 16 * 256);
      final opened = await openWith(3, file);
      expect(opened.epoch, 3);
      expect(opened.plain.length, plain.length);
      expect(sameBytes(opened.plain, plain), isNull);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('AC-033 S1-AC1: 16 777 217 Byte Klartext ergibt ArgumentError ohne Ergebnis', () async {
      final plain = mod251(16777217);
      await expectArgumentError(seal(3, plain), <String, List<int>>{
        'Bereichsschlüssel': vAreaKeyEpoch3(),
        'Klartext': plain,
      });
    });

    test('AC-033 S1-AC1: sealContent hat keine Epoche und schreibt in jedem Bereich 0', () async {
      for (final area in <StorageArea>[const SharedArea(), PrivateArea(vPerson), AttachmentArea(vPerson)]) {
        final file = await crypto.sealContent(
          dek: vDek(),
          familyId: vFamily,
          area: area,
          blobId: vBlob,
          plain: vFamilyNexusPlain(),
        );
        expect(file.sublist(8, 12), <int>[0, 0, 0, 0], reason: area.areaLabel);
      }
    });
  });
}

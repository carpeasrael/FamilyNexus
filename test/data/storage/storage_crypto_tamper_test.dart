import 'dart:convert';
import 'dart:typed_data';

import 'package:family_nexus/data/storage/storage_crypto.dart';
import 'package:family_nexus/domain/storage/fnx_format.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_randoms.dart';
import '../../fixtures/storage/storage_test_helpers.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 S1-AC1 (Krypto-Teil): Prüfungen beim Öffnen in der Reihenfolge von Fassung 4, 4.4, mit genau der Fehlerart;
// Inhalte mit beiden Schutzschichten (Hash vor AES-GCM); Fehlerabbildung nach Festlegung 2; frische Zufallswerte.
// Vorbedingungen (AC-015, AC-033) stehen in `storage_crypto_preconditions_test.dart`.
// Ohne `dart:io` (Chrome-Läufe empfohlen, nicht Pflicht).

const int _block = 65536;
const int _tag = 16;
const int _twoPow40 = 1099511627776;

/// Liefert stillschweigend ein Byte zu wenig; `StorageCrypto` muss die Länge selbst prüfen (Entwurf: `StateError`).
final class _ShortRandom implements StorageRandom {
  @override
  Uint8List nextBytes(int length) => Uint8List(length - 1);
}

void main() {
  final crypto = StorageCrypto(random: CountingStorageRandom());

  Uint8List? keyFor(int epoch) => switch (epoch) {
        3 => vAreaKeyEpoch3(),
        4 => areaKeyEpoch4(),
        _ => null,
      };

  Future<Uint8List> open(
    Uint8List file,
    String sha, {
    Uint8List? dek,
    String familyId = vFamily,
    StorageArea area = const SharedArea(),
    String blobId = vBlob,
  }) =>
      crypto.openContent(
        dek: dek ?? vDek(),
        familyId: familyId,
        area: area,
        blobId: blobId,
        file: file,
        expectedSha256: sha,
      );

  /// Öffnet ein Manifest, standardmäßig mit Kontext privat und Person aus V (F-3).
  Future<Uint8List> openM(
    Uint8List file, {
    StorageKeyLookup? keys,
    String familyId = vFamily,
    ManifestArea? area,
  }) async =>
      (await crypto.openManifest(
        keyFor: keys ?? keyFor,
        familyId: familyId,
        area: area ?? PrivateArea(vPerson),
        file: file,
      ))
          .plain;

  late Uint8List two; // Zwei-Block-Vektor, 65 601 Byte
  late String twoSha;
  late Uint8List full2; // zwei volle Blöcke, 131 132 Byte
  late Uint8List manifest2; // Manifest mit zwei vollen Blöcken, 131 192 Byte
  final empty = fromHex(expectedEmptyHex);
  final fn = fromHex(expectedFamilyNexusHex);
  final m = fromHex(expectedManifestHex);

  final plain2 = mod251(2 * _block); // Klartext von full2 und manifest2

  /// Werte, die nicht in der Textdarstellung der Ausnahme stehen dürfen (AC-014): DEK aus V, der tatsächlich
  /// übergebene [dek] (falls abweichend), alle Klartexte der Ausgangsdateien, die Datei selbst und [extra].
  Map<String, List<int>> contentSecrets(
    Uint8List file, {
    Uint8List? dek,
    Map<String, List<int>> extra = const <String, List<int>>{},
  }) =>
      <String, List<int>>{
        'DEK': vDek(),
        'übergebener DEK': ?dek,
        'Klartext FamilyNexus': vFamilyNexusPlain(),
        'Klartext zwei Blöcke': vTwoBlockPlain(),
        'Klartext zwei volle Blöcke': plain2,
        'Datei': file,
        ...extra,
      };

  /// Wie [contentSecrets] für Manifeste: beide Bereichsschlüssel, MDEK, die Klartexte der Manifeste, Datei, [extra].
  Map<String, List<int>> manifestSecrets(
    Uint8List file, {
    Map<String, List<int>> extra = const <String, List<int>>{},
  }) =>
      <String, List<int>>{
        'Bereichsschlüssel 3': vAreaKeyEpoch3(),
        'Bereichsschlüssel 4': areaKeyEpoch4(),
        'MDEK': vMdek(),
        'Klartext': vManifestPlain(),
        'Datei': file,
        ...extra,
      };

  setUpAll(() async {
    two = await StorageCrypto(random: QueueStorageRandom.content()).sealContent(
      dek: vDek(),
      familyId: vFamily,
      area: const SharedArea(),
      blobId: vBlob,
      plain: vTwoBlockPlain(),
    );
    twoSha = sha256Hex(two);
    expect(twoSha, expectedTwoBlockSha256, reason: 'Ausgangsdatei ist der Vektor');
    full2 = await StorageCrypto(random: QueueStorageRandom.content()).sealContent(
      dek: vDek(),
      familyId: vFamily,
      area: const SharedArea(),
      blobId: vBlob,
      plain: plain2,
    );
    manifest2 = await crypto.sealManifest(
      areaKey: vAreaKeyEpoch3(),
      epoch: 3,
      familyId: vFamily,
      area: PrivateArea(vPerson),
      plain: plain2,
    );
  });

  group('AC-009 S1-AC1: Kopf- und Längenprüfung von Inhalten in der Reihenfolge von 4.4', () {
    final cases = <(String, FnxFailure, Uint8List Function())>[
      ('leer (0 Byte)', FnxFailure.notFnx, () => Uint8List(0)),
      ('3 Byte FNX', FnxFailure.notFnx, () => asciiBytes('FNX')),
      ('Magic gekippt', FnxFailure.notFnx, () => flipBit(two, 0)),
      ('PNG-Signatur mit 20 weiteren Byte', FnxFailure.notFnx, () => pngBytes(20)),
      ('genau 4 Byte FNX1', FnxFailure.damaged, () => asciiBytes('FNX1')),
      ('5 Byte FNX1 01', FnxFailure.damaged, () => asciiBytes('FNX1', <int>[0x01])),
      ('die ersten 27 Byte eines gültigen Kopfs', FnxFailure.damaged, () => two.sublist(0, 27)),
      ('Version 0x00 (5 Byte)', FnxFailure.unsupportedVersion, () => asciiBytes('FNX1', <int>[0x00])),
      ('Version 0x02 (5 Byte)', FnxFailure.unsupportedVersion, () => asciiBytes('FNX1', <int>[0x02])),
      ('Version 0x00 (volle Länge)', FnxFailure.unsupportedVersion, () => withByte(two, 4, 0x00)),
      ('Version 0x02 (volle Länge)', FnxFailure.unsupportedVersion, () => withByte(two, 4, 0x02)),
      ('Art 0x01 (Manifest)', FnxFailure.wrongKind, () => withByte(two, 5, 0x01)),
      ('Art 0x00', FnxFailure.wrongKind, () => withByte(two, 5, 0x00)),
      ('Bereichsart 0x02 bei Erwartung shared', FnxFailure.wrongArea, () => withByte(two, 6, 0x02)),
      ('Bereichsart 0x03 bei Erwartung shared', FnxFailure.wrongArea, () => withByte(two, 6, 0x03)),
      ('Bereichsart 0x00 bei Erwartung shared', FnxFailure.wrongArea, () => withByte(two, 6, 0x00)),
      ('reserviertes Byte 0x01', FnxFailure.damaged, () => withByte(two, 7, 0x01)),
      ('Epoche 1', FnxFailure.damaged, () => withByte(two, 11, 0x01)),
      ('Längenfeld + 1', FnxFailure.damaged, () => withPlainLength(two, 65542)),
      ('Längenfeld − 1', FnxFailure.damaged, () => withPlainLength(two, 65540)),
      ('um 1 Byte abgeschnitten', FnxFailure.damaged, () => two.sublist(0, two.length - 1)),
      ('1 Byte angehängt', FnxFailure.damaged, () => Uint8List.fromList(<int>[...two, 0])),
      // Reihenfolge: die frühere Prüfung gewinnt.
      ('Version 0x02 und Art 0x01', FnxFailure.unsupportedVersion, () => withByte(withByte(two, 4, 0x02), 5, 0x01)),
      ('Art 0x01 und Bereichsart 0x03', FnxFailure.wrongKind, () => withByte(withByte(two, 5, 0x01), 6, 0x03)),
      ('Bereichsart 0x02 und reserviert 0x01', FnxFailure.wrongArea, () => withByte(withByte(two, 6, 0x02), 7, 0x01)),
      ('Version 0x02 bei 27 Byte (Version vor Länge)', FnxFailure.unsupportedVersion, () => withByte(two, 4, 0x02).sublist(0, 27)),
    ];
    for (final (label, failure, build) in cases) {
      test('AC-009 S1-AC1: $label ergibt ${failure.name}', () async {
        final file = build();
        await expectFailure(open(file, twoSha), failure, contentSecrets(file));
      });
    }

    test('AC-009 S1-AC1: Leer-Vektor mit Längenfeld + 1 ergibt damaged', () async {
      final file = withPlainLength(empty, 1);
      await expectFailure(open(file, sha256Hex(empty)), FnxFailure.damaged, contentSecrets(file));
    });

    test('AC-009 S1-AC1: privater Inhalt mit Kontext shared geöffnet ergibt wrongArea', () async {
      final file = await crypto.sealContent(
        dek: vDek(),
        familyId: vFamily,
        area: PrivateArea(vPerson),
        blobId: vBlob,
        plain: vFamilyNexusPlain(),
      );
      await expectFailure(open(file, sha256Hex(file)), FnxFailure.wrongArea, contentSecrets(file));
    });
  });

  group('AC-010 S1-AC1: zwei Schutzschichten für Inhalte, Hash vor AES-GCM', () {
    final cases = <(String, Uint8List Function(), String Function())>[
      ('Präfix', () => flipBit(two, 12), () => twoSha),
      ('Chiffrat in Block 0', () => flipBit(two, 28 + 100), () => twoSha),
      ('Chiffrat in Block 1', () => flipBit(two, 28 + _block + _tag + 2), () => twoSha),
      ('Tag', () => flipBit(two, two.length - 1, 0x80), () => twoSha),
      ('beide Blöcke vertauscht (131 072 Byte)', () => swapRanges(full2, 28, _block + _tag), () => sha256Hex(full2)),
      (
        'letzter Block entfernt, Längenfeld angepasst',
        () => withPlainLength(two.sublist(0, 28 + _block + _tag), _block),
        () => twoSha,
      ),
    ];
    for (final (label, build, realSha) in cases) {
      test('AC-010 S1-AC1: $label, mit echtem Hash hashMismatch', () async {
        final file = build();
        await expectFailure(open(file, realSha()), FnxFailure.hashMismatch, contentSecrets(file));
      });

      test('AC-010 S1-AC1: $label, mit dem Hash der Manipulation authFailed', () async {
        final file = build();
        await expectFailure(open(file, sha256Hex(file)), FnxFailure.authFailed, contentSecrets(file));
      });
    }

    test('AC-010 S1-AC1: Tausch und Entfernen ergeben je eine Gesamtlänge, die die Kopfprüfung besteht', () {
      expect(full2.length, FnxFormat.sealedLength(FnxKind.content, 2 * _block));
      expect(swapRanges(full2, 28, _block + _tag).length, full2.length);
      final cut = withPlainLength(two.sublist(0, 28 + _block + _tag), _block);
      expect(cut.length, 65580);
      expect(cut.length, FnxFormat.sealedLength(FnxKind.content, _block));
    });

    test('AC-010 S1-AC1: richtiger Hash, falscher DEK ergibt authFailed', () async {
      final wrongDek = byteRange(0x01, 32);
      await expectFailure(open(two, twoSha, dek: wrongDek), FnxFailure.authFailed, contentSecrets(two, dek: wrongDek));
    });

    test('AC-010 S1-AC1: richtiger Hash, andere Familie ergibt authFailed', () async {
      await expectFailure(open(two, twoSha, familyId: otherId), FnxFailure.authFailed, contentSecrets(two));
    });

    test('AC-010 S1-AC1: richtiger Hash, andere Blob-ID ergibt authFailed', () async {
      await expectFailure(open(two, twoSha, blobId: otherId), FnxFailure.authFailed, contentSecrets(two));
    });

    test('AC-010 S1-AC1: richtiger Hash, andere Person bei Kontext privat ergibt authFailed', () async {
      final file = await crypto.sealContent(
        dek: vDek(),
        familyId: vFamily,
        area: PrivateArea(vPerson),
        blobId: vBlob,
        plain: vTwoBlockPlain(),
      );
      await expectFailure(
        open(file, sha256Hex(file), area: PrivateArea(otherId)),
        FnxFailure.authFailed,
        contentSecrets(file),
      );
      expect(await open(file, sha256Hex(file), area: PrivateArea(vPerson)), vTwoBlockPlain(), reason: 'Gegenprobe');
    });

    test('AC-010 S1-AC1: unveränderte Datei, Hash nur in Byte 31 abweichend, ergibt hashMismatch', () async {
      final off = shaLastByteOff(twoSha);
      expect(off.substring(0, 62), twoSha.substring(0, 62));
      expect(off, isNot(twoSha));
      await expectFailure(open(two, off), FnxFailure.hashMismatch, contentSecrets(two));
    });
  });

  group('AC-011 S1-AC1: Fälschung mit bekanntem DEK wird erkannt (SA-9)', () {
    test('AC-011 S1-AC1: gültig neu versiegelt unter derselben Blob-ID, mit Original-Hash hashMismatch, sonst Klartext', () async {
      final forgedPlain = Uint8List.fromList(utf8.encode('Fälschung'));
      final forged = await StorageCrypto(random: CountingStorageRandom(100)).sealContent(
        dek: vDek(),
        familyId: vFamily,
        area: const SharedArea(),
        blobId: vBlob,
        plain: forgedPlain,
      );
      await expectFailure(
        open(forged, sha256Hex(fn)),
        FnxFailure.hashMismatch,
        contentSecrets(forged, extra: <String, List<int>>{'gefälschter Klartext': forgedPlain, 'Original-Datei': fn}),
      );
      expect(await open(forged, sha256Hex(forged)), forgedPlain, reason: 'nur der Hash fängt die Fälschung ab');
    });
  });

  group('AC-012 S1-AC1: Prüfungen von Manifesten (4.4, openManifest, Schritte 1 bis 11)', () {
    final cases = <(String, FnxFailure, Uint8List Function())>[
      ('leer (0 Byte)', FnxFailure.notFnx, () => Uint8List(0)),
      ('3 Byte FNX', FnxFailure.notFnx, () => asciiBytes('FNX')),
      ('Magic des Manifest-Vektors gekippt', FnxFailure.notFnx, () => flipBit(m, 0)),
      ('PNG-Signatur mit 80 weiteren Byte (88 Byte)', FnxFailure.notFnx, () => pngBytes(80)),
      ('genau 4 Byte FNX1', FnxFailure.damaged, () => asciiBytes('FNX1')),
      ('5 Byte FNX1 01', FnxFailure.damaged, () => asciiBytes('FNX1', <int>[0x01])),
      ('die ersten 27 Byte des Manifest-Vektors', FnxFailure.damaged, () => m.sublist(0, 27)),
      ('Version 0x00 (volle Länge)', FnxFailure.unsupportedVersion, () => withByte(m, 4, 0x00)),
      ('Version 0x02 (volle Länge)', FnxFailure.unsupportedVersion, () => withByte(m, 4, 0x02)),
      ('Art 0x02 (Inhalt) im Manifest-Kopf', FnxFailure.wrongKind, () => withByte(m, 5, 0x02)),
      ('Bereichsart 0x03, Kontext privat', FnxFailure.wrongArea, () => withByte(m, 6, 0x03)),
      ('reserviertes Byte 0x01', FnxFailure.damaged, () => withByte(m, 7, 0x01)),
      ('Epoche 0', FnxFailure.damaged, () => withByte(m, 11, 0x00)),
      ('Epoche 5 (unbekannt)', FnxFailure.unknownEpoch, () => withByte(m, 11, 0x05)),
      ('Epoche 3 auf 4 umgeschrieben (bekannt)', FnxFailure.authFailed, () => withByte(m, 11, 0x04)),
      ('Längenfeld + 1', FnxFailure.damaged, () => withPlainLength(m, 8)),
      ('Längenfeld − 1', FnxFailure.damaged, () => withPlainLength(m, 6)),
      ('um 1 Byte abgeschnitten', FnxFailure.damaged, () => m.sublist(0, m.length - 1)),
      ('1 Byte angehängt', FnxFailure.damaged, () => Uint8List.fromList(<int>[...m, 0])),
      ('Bit im Präfix', FnxFailure.authFailed, () => flipBit(m, 12)),
      ('Bit in der Umhüllungs-Nonce', FnxFailure.authFailed, () => flipBit(m, 28)),
      ('Bit im umhüllten MDEK', FnxFailure.authFailed, () => flipBit(m, 40)),
      ('Bit im Chiffrat', FnxFailure.authFailed, () => flipBit(m, 88)),
      ('Bit im Tag', FnxFailure.authFailed, () => flipBit(m, 110, 0x80)),
    ];
    for (final (label, failure, build) in cases) {
      test('AC-012 S1-AC1: $label ergibt ${failure.name}', () async {
        final file = build();
        await expectFailure(openM(file), failure, manifestSecrets(file));
      });
    }

    test('AC-012 S1-AC1: Gesamtlänge 28 bis 87 Byte ergibt damaged', () async {
      for (var n = 28; n <= 87; n++) {
        final file = m.sublist(0, n);
        await expectFailure(openM(file), FnxFailure.damaged, manifestSecrets(file));
      }
    });

    test('AC-012 S1-AC1: Inhalt (FamilyNexus-Vektor) als Manifest geöffnet ergibt wrongKind', () async {
      final secrets = manifestSecrets(fn, extra: <String, List<int>>{'Klartext FamilyNexus': vFamilyNexusPlain()});
      await expectFailure(openM(fn, area: const SharedArea()), FnxFailure.wrongKind, secrets);
      await expectFailure(openM(fn), FnxFailure.wrongKind, secrets);
    });

    test('AC-012 S1-AC1: privates Manifest mit Kontext shared ergibt wrongArea', () async {
      await expectFailure(openM(m, area: const SharedArea()), FnxFailure.wrongArea, manifestSecrets(m));
    });

    test('AC-012 S1-AC1: Kopf mit Bereichsart 0x03 ergibt bei beiden Kontexten wrongArea', () async {
      final file = withByte(m, 6, 0x03);
      await expectFailure(openM(file, area: const SharedArea()), FnxFailure.wrongArea, manifestSecrets(file));
      await expectFailure(openM(file, area: PrivateArea(vPerson)), FnxFailure.wrongArea, manifestSecrets(file));
    });

    test('AC-012 S1-AC1: Manifest mit zwei vollen Blöcken, Blöcke vertauscht, ergibt authFailed', () async {
      final file = swapRanges(manifest2, 88, _block + _tag);
      expect(file.length, manifest2.length);
      await expectFailure(
        openM(file),
        FnxFailure.authFailed,
        manifestSecrets(file, extra: <String, List<int>>{'Klartext zwei volle Blöcke': plain2}),
      );
    });

    test('AC-012 S1-AC1: Manifest mit zwei vollen Blöcken, letzter Block entfernt und Längenfeld angepasst, ergibt authFailed', () async {
      final file = withPlainLength(manifest2.sublist(0, 88 + _block + _tag), _block);
      expect(file.length, FnxFormat.sealedLength(FnxKind.manifest, _block));
      await expectFailure(
        openM(file),
        FnxFailure.authFailed,
        manifestSecrets(file, extra: <String, List<int>>{'Klartext zwei volle Blöcke': plain2}),
      );
      expect(await openM(manifest2), plain2, reason: 'Gegenprobe: das Original öffnet');
    });

    test('AC-012 S1-AC1: richtige Datei, andere Familie ergibt authFailed', () async {
      await expectFailure(openM(m, familyId: otherId), FnxFailure.authFailed, manifestSecrets(m));
    });

    test('AC-012 S1-AC1: richtige Datei, andere Person im Kontext ergibt authFailed', () async {
      await expectFailure(openM(m, area: PrivateArea(otherId)), FnxFailure.authFailed, manifestSecrets(m));
    });

    test('AC-012 S1-AC1: richtige Datei, anderer Bereichsschlüssel für Epoche 3 ergibt authFailed', () async {
      await expectFailure(
        openM(m, keys: (int e) => e == 3 ? areaKeyEpoch4() : null),
        FnxFailure.authFailed,
        manifestSecrets(m),
      );
    });

    test('AC-012 S1-AC1: Manifest als Inhalt mit openContent geöffnet ergibt wrongKind', () async {
      final secrets = contentSecrets(m, extra: <String, List<int>>{'Klartext Manifest': vManifestPlain()});
      await expectFailure(open(m, sha256Hex(m)), FnxFailure.wrongKind, secrets);
      await expectFailure(open(m, sha256Hex(m), area: PrivateArea(vPerson)), FnxFailure.wrongKind, secrets);
    });

    test('AC-012 S1-AC1: unbekannte Epoche fragt keyFor genau mit der Kopf-Epoche', () async {
      final asked = <int>[];
      final file = withByte(m, 11, 0x05);
      await expectFailure(
        openM(file, keys: (int e) {
          asked.add(e);
          return keyFor(e);
        }),
        FnxFailure.unknownEpoch,
        manifestSecrets(file),
      );
      expect(asked, <int>[5]);
    });
  });

  group('AC-013 S1-AC1: Größengrenzen vor jeder Entschlüsselung (STD-SEC-06)', () {
    final failingDek = byteRange(0x11, 32);
    final otherSha = sha256Hex(utf8.encode('ein anderer Inhalt'));

    test('AC-013 S1-AC1: Inhalt mit Längenfeld 2^40 in einer 28-Byte-Datei ergibt damaged (Grenze bestanden)', () async {
      final file = withPlainLength(two.sublist(0, 28), _twoPow40);
      await expectFailure(open(file, twoSha), FnxFailure.damaged, contentSecrets(file));
      await expectFailure(open(file, twoSha, dek: failingDek), FnxFailure.damaged, contentSecrets(file, dek: failingDek));
      await expectFailure(open(file, otherSha), FnxFailure.damaged, contentSecrets(file));
    });

    test('AC-013 S1-AC1: Inhalt mit Längenfeld 2^40 + 1 ergibt tooLarge, auch mit falschem DEK und fremdem Hash', () async {
      final file = withPlainLength(two.sublist(0, 28), _twoPow40 + 1);
      await expectFailure(open(file, twoSha), FnxFailure.tooLarge, contentSecrets(file));
      await expectFailure(open(file, twoSha, dek: failingDek), FnxFailure.tooLarge, contentSecrets(file, dek: failingDek));
      await expectFailure(open(file, otherSha), FnxFailure.tooLarge, contentSecrets(file));
    });

    test('AC-013 S1-AC1: Inhalt 2^40 + 1 in voller Vektorlänge ergibt tooLarge vor der Prüfung der Gesamtlänge', () async {
      final file = withPlainLength(two, _twoPow40 + 1);
      await expectFailure(open(file, otherSha), FnxFailure.tooLarge, contentSecrets(file));
    });

    test('AC-013 S1-AC1: Manifest mit Längenfeld 16 777 216 in 88 Byte ergibt damaged, ohne Aufruf von keyFor', () async {
      final file = withPlainLength(m.sublist(0, 88), 16777216);
      var calls = 0;
      await expectFailure(
        openM(file, keys: (int e) {
          calls++;
          return areaKeyEpoch4();
        }),
        FnxFailure.damaged,
        manifestSecrets(file),
      );
      expect(calls, 0, reason: 'keine Schlüsselsuche und keine Entschlüsselung vor der Längenprüfung (F-2)');
    });

    test('AC-013 S1-AC1: Manifest mit Längenfeld 16 777 217 ergibt tooLarge, ohne Aufruf von keyFor', () async {
      final file = withPlainLength(m.sublist(0, 88), 16777217);
      var calls = 0;
      await expectFailure(
        openM(file, keys: (int e) {
          calls++;
          return areaKeyEpoch4();
        }),
        FnxFailure.tooLarge,
        manifestSecrets(file),
      );
      expect(calls, 0);
    });
  });

  group('AC-014 S1-AC1: Fehlerabbildung fail-closed (Festlegung 2)', () {
    test('AC-014 S1-AC1: OperationError aus webcrypto wird authFailed, ohne Klartext in der Ausnahme', () async {
      final file = flipBit(fn, 30);
      await expectFailure(open(file, sha256Hex(file)), FnxFailure.authFailed, contentSecrets(file));
    });

    test('AC-014 S1-AC1: Ausnahme beim Versiegeln geht unverändert nach oben (StateError, kein Teil-Ergebnis)', () async {
      final failing = StorageCrypto(random: QueueStorageRandom(<Uint8List>[]));
      await expectLater(
        failing.sealContent(
          dek: vDek(),
          familyId: vFamily,
          area: const SharedArea(),
          blobId: vBlob,
          plain: vFamilyNexusPlain(),
        ),
        throwsStateError,
      );
      await expectLater(
        failing.sealManifest(
          areaKey: vAreaKeyEpoch3(),
          epoch: 3,
          familyId: vFamily,
          area: PrivateArea(vPerson),
          plain: vManifestPlain(),
        ),
        throwsStateError,
      );
    });

    test('AC-014 S1-AC1: Zufall mit falscher Länge geht als StateError nach oben, nicht als Fehlerart', () async {
      final wrong = StorageCrypto(random: _ShortRandom());
      await expectLater(
        wrong.sealContent(dek: vDek(), familyId: vFamily, area: const SharedArea(), blobId: vBlob, plain: Uint8List(1)),
        throwsStateError,
      );
    });

    test('AC-014: FnxException trägt genau eine der neun Fehlerarten, die Textdarstellung nur deren Namen', () {
      expect(FnxFailure.values.map((f) => f.name), <String>[
        'notFnx',
        'damaged',
        'unsupportedVersion',
        'wrongKind',
        'wrongArea',
        'tooLarge',
        'hashMismatch',
        'authFailed',
        'unknownEpoch',
      ]);
      for (final failure in FnxFailure.values) {
        final e = FnxException(failure);
        expect(e.failure, failure);
        expect(e.toString(), 'FnxException: ${failure.name}');
      }
    });
  });

  group('AC-016 S1-AC1: frische Zufallswerte je Versiegelung (4.3)', () {
    test('AC-016 S1-AC1: zwei Versiegelungen desselben Inhalts haben verschiedene Präfixe und Dateien', () async {
      final c = StorageCrypto(random: CountingStorageRandom());
      Future<Uint8List> seal() => c.sealContent(
            dek: vDek(),
            familyId: vFamily,
            area: const SharedArea(),
            blobId: vBlob,
            plain: vFamilyNexusPlain(),
          );
      final a = await seal();
      final b = await seal();
      expect(a.sublist(12, 20), isNot(b.sublist(12, 20)), reason: 'Präfix');
      expect(a, isNot(b));
    });

    test('AC-016 S1-AC1: zwei Versiegelungen desselben Manifests unterscheiden Präfix, Umhüllungs-Nonce und MDEK', () async {
      final c = StorageCrypto(random: CountingStorageRandom());
      Future<Uint8List> seal() => c.sealManifest(
            areaKey: vAreaKeyEpoch3(),
            epoch: 3,
            familyId: vFamily,
            area: PrivateArea(vPerson),
            plain: vManifestPlain(),
          );
      final a = await seal();
      final b = await seal();
      expect(a.sublist(12, 20), isNot(b.sublist(12, 20)), reason: 'Präfix');
      expect(a.sublist(28, 40), isNot(b.sublist(28, 40)), reason: 'Umhüllungs-Nonce');
      expect(a.sublist(40, 88), isNot(b.sublist(40, 88)), reason: 'umhüllter MDEK');
    });
  });
}

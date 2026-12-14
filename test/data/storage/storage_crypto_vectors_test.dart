import 'dart:async';
import 'dart:typed_data';

import 'package:family_nexus/data/storage/storage_crypto.dart';
import 'package:family_nexus/domain/storage/fnx_format.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webcrypto/webcrypto.dart';

import '../../fixtures/storage/storage_randoms.dart';
import '../../fixtures/storage/storage_test_helpers.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 S1-AC5: Testvektoren v1 byte-gleich zu Node/OpenSSL (F5-6), Rundlauf, Fehlerabbildung über WebCrypto.
// Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`. Pflichtläufe auf der VM, mit
// `flutter test --platform chrome` und mit `--wasm` (AC-007).

Future<Uint8List> _sealShared(Uint8List plain, {StorageRandom? random}) =>
    StorageCrypto(random: random ?? QueueStorageRandom.content()).sealContent(
      dek: vDek(),
      familyId: vFamily,
      area: const SharedArea(),
      blobId: vBlob,
      plain: plain,
    );

Future<Uint8List> _sealManifestPrivate({StorageRandom? random}) =>
    StorageCrypto(random: random ?? QueueStorageRandom.manifest()).sealManifest(
      areaKey: vAreaKeyEpoch3(),
      epoch: 3,
      familyId: vFamily,
      area: PrivateArea(vPerson),
      plain: vManifestPlain(),
    );

Uint8List? _keyFor(int epoch) => epoch == 3 ? vAreaKeyEpoch3() : null;

/// Öffnen zieht keinen Zufall: Die leere Folge meldet jede Ziehung als `StateError`.
StorageCrypto _reader() => StorageCrypto(random: QueueStorageRandom(<Uint8List>[]));

/// Öffnet einen Inhalt mit den Eingaben V (Bereich shared, sofern nicht anders angegeben).
Future<Uint8List> _openContent(
  Uint8List file,
  String sha, {
  String familyId = vFamily,
  StorageArea area = const SharedArea(),
  String blobId = vBlob,
}) =>
    _reader().openContent(
      dek: vDek(),
      familyId: familyId,
      area: area,
      blobId: blobId,
      file: file,
      expectedSha256: sha,
    );

void main() {
  group('AC-006 S1-AC5: Testvektoren byte-gleich zu Node/OpenSSL (F5-6)', () {
    test('AC-006 S1-AC5: leerer Inhalt, Bereich shared, genau 44 Byte', () async {
      final random = QueueStorageRandom.content();
      final file = await _sealShared(Uint8List(0), random: random);
      expect(hexOf(file), expectedEmptyHex);
      expect(file, hasLength(44));
      expect(random.requests, <int>[8], reason: 'Zufall nur das Präfix aus dem eingeschleusten StorageRandom');
    });

    test('AC-006 S1-AC5: FamilyNexus (11 Byte), Bereich shared, genau 55 Byte', () async {
      final file = await _sealShared(vFamilyNexusPlain());
      expect(hexOf(file), expectedFamilyNexusHex);
      expect(file, hasLength(55));
    });

    test('AC-006 S1-AC5: Zwei-Block-Inhalt (65 541 Byte), 65 601 Byte, SHA-256 c9fc3f19…ab125bad', () async {
      final file = await _sealShared(vTwoBlockPlain());
      expect(file, hasLength(expectedTwoBlockLength));
      expect(sha256Hex(file), expectedTwoBlockSha256);
    });

    test('AC-006 S1-AC5: Manifest privat, Person aus V, Epoche 3, genau 111 Byte, SHA-256 34b72e00…275063e9', () async {
      final random = QueueStorageRandom.manifest();
      final file = await _sealManifestPrivate(random: random);
      expect(hexOf(file), expectedManifestHex);
      expect(file, hasLength(111));
      expect(sha256Hex(file), expectedManifestSha256);
      expect(random.requests, <int>[8, 12, 32], reason: 'Präfix, Umhüllungs-Nonce, MDEK aus dem StorageRandom');
      expect(random.remaining, 0);
    });

    test('AC-006 S1-AC5: AES-GCM-Testfall 16 (McGrew/Viega) über importRawKey und encryptBytes mit Tag 128 Bit', () async {
      final key = await AesGcmSecretKey.importRawKey(fromHex(tc16Key));
      final out = await key.encryptBytes(
        fromHex(tc16Plain),
        fromHex(tc16Iv),
        additionalData: fromHex(tc16Aad),
        tagLength: 128,
      );
      expect(hexOf(out), tc16Expected);
    });
  });

  group('AC-007 S1-AC5 S1-AC1: Fehlerabbildung auch über WebCrypto (OperationError → authFailed)', () {
    test('AC-007 S1-AC1: Zwei-Block-Inhalt, Bit im Chiffrat von Block 1, echter Hash hashMismatch, Hash der Manipulation authFailed', () async {
      final file = await _sealShared(vTwoBlockPlain());
      final flipped = Uint8List.fromList(file)..[28 + 65536 + 16 + 2] ^= 0x01;
      await expectLater(_openContent(flipped, expectedTwoBlockSha256), throwsFailure(FnxFailure.hashMismatch));
      await expectLater(_openContent(flipped, sha256Hex(flipped)), throwsFailure(FnxFailure.authFailed));
    });

    test('AC-007 S1-AC1: Inhalt mit anderer Familie im Kontext ergibt authFailed', () async {
      final file = fromHex(expectedFamilyNexusHex);
      await expectLater(
        _openContent(file, sha256Hex(file), familyId: otherId),
        throwsFailure(FnxFailure.authFailed),
      );
    });

    test('AC-007 S1-AC1: Manifest-Vektor mit gekipptem Tag ergibt authFailed', () async {
      final file = fromHex(expectedManifestHex)..[110] ^= 0x80;
      await expectLater(
        _reader().openManifest(keyFor: _keyFor, familyId: vFamily, area: PrivateArea(vPerson), file: file),
        throwsFailure(FnxFailure.authFailed),
      );
    });
  });

  group('AC-008 S1-AC5: Rundlauf', () {
    test('AC-008 S1-AC5: openContent liefert leer, FamilyNexus und den Zwei-Block-Inhalt byte-gleich', () async {
      final empty = fromHex(expectedEmptyHex);
      expect(await _openContent(empty, sha256Hex(empty)), isEmpty);
      final fn = fromHex(expectedFamilyNexusHex);
      expect(await _openContent(fn, sha256Hex(fn)), vFamilyNexusPlain());
      final two = await _sealShared(vTwoBlockPlain());
      expect(await _openContent(two, expectedTwoBlockSha256), vTwoBlockPlain());
    });

    test('AC-008 S1-AC5: openManifest mit keyFor(3) liefert {"v":1} und Kopf-Epoche 3', () async {
      final opened = await _reader().openManifest(
        keyFor: _keyFor,
        familyId: vFamily,
        area: PrivateArea(vPerson),
        file: fromHex(expectedManifestHex),
      );
      expect(opened.plain, vManifestPlain());
      expect(opened.epoch, 3);
    });

    test('AC-008 S1-AC5 (TB1): FamilyNexus- und Manifest-Vektor als Sicht mit 7 Vorbytes (offsetInBytes 7) öffnen byte-gleich', () async {
      final fn = fromHex(expectedFamilyNexusHex);
      final m = fromHex(expectedManifestHex);
      for (final after in <int>[0, 5]) {
        final fnView = offsetView(fn, after: after);
        expect(fnView.offsetInBytes, 7);
        expect(fnView.buffer.lengthInBytes, 7 + fn.length + after);
        expect(fnView, fn, reason: 'Sicht zeigt genau den Vektor');
        expect(await _openContent(fnView, sha256Hex(fn)), vFamilyNexusPlain(), reason: 'Inhalt, Nachbytes $after');

        final mView = offsetView(m, after: after);
        expect(mView.offsetInBytes, 7);
        final opened = await _reader().openManifest(
          keyFor: _keyFor,
          familyId: vFamily,
          area: PrivateArea(vPerson),
          file: mView,
        );
        expect(opened.plain, vManifestPlain(), reason: 'Manifest, Nachbytes $after');
        expect(opened.epoch, 3);
      }
    });

    test('AC-008 S1-AC5 (TB1): Schlüssel als Sicht mit 7 Vorbytes ergeben denselben Klartext', () async {
      final fn = fromHex(expectedFamilyNexusHex);
      final back = await _reader().openContent(
        dek: offsetView(vDek()),
        familyId: vFamily,
        area: const SharedArea(),
        blobId: vBlob,
        file: offsetView(fn),
        expectedSha256: sha256Hex(fn),
      );
      expect(back, vFamilyNexusPlain());
      final opened = await _reader().openManifest(
        keyFor: (int e) => e == 3 ? offsetView(vAreaKeyEpoch3()) : null,
        familyId: vFamily,
        area: PrivateArea(vPerson),
        file: offsetView(fromHex(expectedManifestHex)),
      );
      expect(opened.plain, vManifestPlain());
    });

    test('AC-008 S1-AC5: Inhalte in private und attachments (Kopf 0x02 bzw. 0x03) im Rundlauf', () async {
      for (final area in <StorageArea>[PrivateArea(vPerson), AttachmentArea(vPerson)]) {
        final file = await StorageCrypto(random: CountingStorageRandom()).sealContent(
          dek: vDek(),
          familyId: vFamily,
          area: area,
          blobId: vBlob,
          plain: vFamilyNexusPlain(),
        );
        expect(file[6], area is PrivateArea ? 0x02 : 0x03, reason: area.areaLabel);
        expect(await _openContent(file, sha256Hex(file), area: area), vFamilyNexusPlain(), reason: area.areaLabel);
      }
    });

    test('AC-008 S1-AC5: gemeinsames Manifest im Rundlauf (Kopf 0x01, Epoche 3)', () async {
      final file = await StorageCrypto(random: CountingStorageRandom()).sealManifest(
        areaKey: vAreaKeyEpoch3(),
        epoch: 3,
        familyId: vFamily,
        area: const SharedArea(),
        plain: vManifestPlain(),
      );
      expect(file.sublist(4, 8), <int>[0x01, 0x01, 0x01, 0x00]);
      final opened = await _reader().openManifest(
        keyFor: _keyFor,
        familyId: vFamily,
        area: const SharedArea(),
        file: file,
      );
      expect(opened.plain, vManifestPlain());
      expect(opened.epoch, 3);
    });

    test('AC-008 AC-016: StorageCrypto() ohne random (Standard StorageRandom.secure()) versiegelt und öffnet FamilyNexus', () async {
      final file = await StorageCrypto().sealContent(
        dek: vDek(),
        familyId: vFamily,
        area: const SharedArea(),
        blobId: vBlob,
        plain: vFamilyNexusPlain(),
      );
      expect(file, hasLength(fromHex(expectedFamilyNexusHex).length));
      expect(hexOf(file.sublist(0, 12)), expectedFamilyNexusHex.substring(0, 24), reason: 'Kopf bis vor das Präfix');
      expect(hexOf(file.sublist(20, 28)), expectedFamilyNexusHex.substring(40, 56), reason: 'Längenfeld 11');
      final back = await StorageCrypto().openContent(
        dek: vDek(),
        familyId: vFamily,
        area: const SharedArea(),
        blobId: vBlob,
        file: file,
        expectedSha256: sha256Hex(file),
      );
      expect(back, vFamilyNexusPlain());
    });

    test('AC-016: StorageRandom.secure() liefert genau die angefragte Zahl Bytes (0, 8, 12, 32)', () {
      final random = StorageRandom.secure();
      for (final n in <int>[0, 8, 12, 32]) {
        expect(random.nextBytes(n), hasLength(n), reason: 'n = $n');
      }
    });

    // Verhaltensprüfung der Standardquelle (STD-TEST-06, Sicherheit): Eine konstante oder nullgefüllte Quelle würde
    // Nonces und Schlüssel wiederholen. Falsch-Rot-Wahrscheinlichkeit bei echtem Zufall ≈ 2^-256 je Vergleich
    // (32 Byte gleich bzw. alle null); im folgenden Test (zwei sealManifest) mindestens 2^-64 für das kürzeste Feld (Präfix, 8 Byte).
    test('AC-016: zwei Aufrufe StorageRandom.secure().nextBytes(32) sind verschieden und nicht alle null', () {
      final a = StorageRandom.secure().nextBytes(32);
      final b = StorageRandom.secure().nextBytes(32);
      expect(a, hasLength(32));
      expect(b, hasLength(32));
      expect(a, isNot(equals(b)), reason: 'zwei Ziehungen gleich');
      expect(a, isNot(everyElement(0)), reason: 'erste Ziehung nur Nullbytes');
      expect(b, isNot(everyElement(0)), reason: 'zweite Ziehung nur Nullbytes');
      final same = StorageRandom.secure();
      expect(same.nextBytes(32), isNot(equals(same.nextBytes(32))), reason: 'zwei Ziehungen derselben Instanz gleich');
    });

    test('AC-016: zwei sealManifest ohne random mit gleichen Eingaben unterscheiden sich in Präfix, Umhüllungs-Nonce und umhülltem MDEK', () async {
      Future<Uint8List> seal() => StorageCrypto().sealManifest(
            areaKey: vAreaKeyEpoch3(),
            epoch: 3,
            familyId: vFamily,
            area: PrivateArea(vPerson),
            plain: vManifestPlain(),
          );
      final first = await seal();
      final second = await seal();
      expect(first, hasLength(111));
      expect(second, hasLength(111));
      expect(first.sublist(0, 12), second.sublist(0, 12), reason: 'Kopf bis vor das Präfix ist fest');
      for (final (label, start, end) in <(String, int, int)>[
        ('Präfix 12..20', 12, 20),
        ('Umhüllungs-Nonce 28..40', 28, 40),
        ('umhüllter MDEK 40..88', 40, 88),
      ]) {
        expect(first.sublist(start, end), isNot(equals(second.sublist(start, end))), reason: label);
      }
      for (final f in <Uint8List>[first, second]) {
        final opened = await _reader().openManifest(
          keyFor: _keyFor,
          familyId: vFamily,
          area: PrivateArea(vPerson),
          file: f,
        );
        expect(opened.plain, vManifestPlain());
      }
    });

    test('AC-008 S1-AC5: Inhalt im privaten Bereich öffnet nicht als Anhang derselben Person (Bereichsart im Kopf)', () async {
      // Die direkte Prüfung der Kennungen `shared`, `private:<p>` und `attachments:<p>` steht in
      // test/domain/storage/storage_area_test.dart (Entwurf, AC-008).
      final file = await StorageCrypto(random: CountingStorageRandom()).sealContent(
        dek: vDek(),
        familyId: vFamily,
        area: PrivateArea(vPerson),
        blobId: vBlob,
        plain: vFamilyNexusPlain(),
      );
      await expectLater(
        _openContent(file, sha256Hex(file), area: AttachmentArea(vPerson)),
        throwsFailure(FnxFailure.wrongArea),
      );
    });
  });

  group('AC-017 S1-AC1: Eingaben bleiben unverändert, gleichzeitige Aufrufe sind unabhängig', () {
    test('AC-017 S1-AC1: Klartext, DEK und Datei sind nach sealContent und openContent byte-gleich zu vorher', () async {
      final dek = vDek();
      final plain = vTwoBlockPlain();
      final dekBefore = Uint8List.fromList(dek);
      final plainBefore = Uint8List.fromList(plain);
      final file = await StorageCrypto(random: QueueStorageRandom.content()).sealContent(
        dek: dek,
        familyId: vFamily,
        area: const SharedArea(),
        blobId: vBlob,
        plain: plain,
      );
      expect(dek, dekBefore);
      expect(plain, plainBefore);
      final fileBefore = Uint8List.fromList(file);
      final back = await _reader().openContent(
        dek: dek,
        familyId: vFamily,
        area: const SharedArea(),
        blobId: vBlob,
        file: file,
        expectedSha256: expectedTwoBlockSha256,
      );
      expect(back, plainBefore);
      expect(file, fileBefore);
      expect(dek, dekBefore);
    });

    test('AC-017 S1-AC1: Bereichsschlüssel, Klartext und Datei sind nach sealManifest und openManifest byte-gleich', () async {
      final key = vAreaKeyEpoch3();
      final plain = vManifestPlain();
      final keyBefore = Uint8List.fromList(key);
      final plainBefore = Uint8List.fromList(plain);
      final file = await StorageCrypto(random: QueueStorageRandom.manifest()).sealManifest(
        areaKey: key,
        epoch: 3,
        familyId: vFamily,
        area: PrivateArea(vPerson),
        plain: plain,
      );
      expect(key, keyBefore);
      expect(plain, plainBefore);
      final fileBefore = Uint8List.fromList(file);
      final opened = await _reader().openManifest(
        keyFor: (int e) => e == 3 ? key : null,
        familyId: vFamily,
        area: PrivateArea(vPerson),
        file: file,
      );
      expect(opened.plain, plainBefore);
      expect(file, fileBefore);
      expect(key, keyBefore);
    });

    test('AC-017 S1-AC1: die vier Vektoren gleichzeitig versiegelt (je eigener StorageRandom) sind je byte-gleich', () async {
      final results = await Future.wait(<Future<Uint8List>>[
        _sealShared(Uint8List(0)),
        _sealShared(vFamilyNexusPlain()),
        _sealShared(vTwoBlockPlain()),
        _sealManifestPrivate(),
      ]);
      expect(hexOf(results[0]), expectedEmptyHex);
      expect(hexOf(results[1]), expectedFamilyNexusHex);
      expect(sha256Hex(results[2]), expectedTwoBlockSha256);
      expect(hexOf(results[3]), expectedManifestHex);
    });

    test('AC-017 S1-AC1: die vier Vektoren gleichzeitig auf einer gemeinsamen Instanz geöffnet, je eigener Klartext', () async {
      final two = await _sealShared(vTwoBlockPlain());
      final empty = fromHex(expectedEmptyHex);
      final fn = fromHex(expectedFamilyNexusHex);
      final reader = _reader();
      Future<Uint8List> open(Uint8List f, String sha) => reader.openContent(
            dek: vDek(),
            familyId: vFamily,
            area: const SharedArea(),
            blobId: vBlob,
            file: f,
            expectedSha256: sha,
          );
      final manifest = reader.openManifest(
        keyFor: _keyFor,
        familyId: vFamily,
        area: PrivateArea(vPerson),
        file: fromHex(expectedManifestHex),
      );
      final contents = Future.wait(<Future<Uint8List>>[
        open(empty, sha256Hex(empty)),
        open(fn, sha256Hex(fn)),
        open(two, expectedTwoBlockSha256),
      ]);
      final (opened, plains) = await (manifest, contents).wait;
      expect(plains[0], isEmpty);
      expect(plains[1], vFamilyNexusPlain());
      expect(plains[2], vTwoBlockPlain());
      expect(opened.plain, vManifestPlain());
      expect(opened.epoch, 3);
    });
  });
}

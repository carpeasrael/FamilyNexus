import 'dart:convert';
import 'dart:typed_data';

import 'package:family_nexus/data/storage/storage_crypto.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:family_nexus/domain/storage/storage_key_ring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_randoms.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 PR 2a (S1-AC11, Lösung 5.2): Schlüsselring mit Epochen. Der Ring trägt in S1 keinen Bereich (A-06); die
// Vorbedingung „ein Ring je Bereich“ im Dart-Doc prüft das Code-Review, die geprüfte Bindung folgt mit S2.
// Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn` (`StorageCrypto` aus PR 1 läuft in Chrome, A-11).

Uint8List _key(int start) => byteRange(start, 32);

void main() {
  group('AC-056 S1-AC11: StorageKeyRing', () {
    test('AC-056 S1-AC11: add(1, K1) added, erneut duplicate, add(1, K2) conflict, danach keyFor(1) = K1', () {
      final ring = StorageKeyRing();
      final k1 = _key(0x40);
      final k2 = _key(0x60);
      expect(ring.add(1, k1), KeyRingAdd.added);
      expect(ring.add(1, Uint8List.fromList(k1)), KeyRingAdd.duplicate);
      expect(ring.add(1, k2), KeyRingAdd.conflict);
      expect(ring.keyFor(1), k1);
    });

    test('AC-056 S1-AC11: Epoche 0, −1 und 2 147 483 648 sind invalid, 2 147 483 647 ist added', () {
      final ring = StorageKeyRing();
      for (final epoch in <int>[0, -1, 2147483648]) {
        expect(ring.add(epoch, _key(0x40)), KeyRingAdd.invalid, reason: 'Epoche $epoch');
      }
      expect(ring.current, isNull, reason: 'abgelehnte Epochen kommen nicht in den Ring');
      expect(ring.add(2147483647, _key(0x40)), KeyRingAdd.added);
      expect(ring.current, 2147483647);
    });

    test('AC-056 S1-AC11: Schlüssel mit 31 bzw. 33 Byte ist invalid', () {
      final ring = StorageKeyRing();
      expect(ring.add(1, byteRange(0x40, 31)), KeyRingAdd.invalid);
      expect(ring.add(1, byteRange(0x40, 33)), KeyRingAdd.invalid);
      expect(ring.keyFor(1), isNull);
    });

    test('AC-056 S1-AC11: zwei Schlüssel, die nur im letzten Byte abweichen, ergeben conflict', () {
      final ring = StorageKeyRing();
      final k1 = _key(0x40);
      final k2 = Uint8List.fromList(k1)..[31] ^= 0x01;
      expect(ring.add(1, k1), KeyRingAdd.added);
      expect(ring.add(1, k2), KeyRingAdd.conflict);
      expect(ring.keyFor(1), k1);
    });

    test('AC-056 S1-AC11: Epochen {1, 3, 2} → current 3; leerer Ring → null; keyFor(7) → null', () {
      expect(StorageKeyRing().current, isNull);
      final ring = StorageKeyRing();
      for (final e in <int>[1, 3, 2]) {
        expect(ring.add(e, _key(e)), KeyRingAdd.added);
      }
      expect(ring.current, 3);
      expect(ring.keyFor(7), isNull);
      expect(ring.keyFor(2), _key(2));
    });

    test('AC-056 S1-AC11: 1 000 Epochen alle added, die 1 001. ergibt limit', () {
      final ring = StorageKeyRing();
      for (var e = 1; e <= 1000; e++) {
        expect(ring.add(e, _key(e % 200)), KeyRingAdd.added, reason: 'Epoche $e');
      }
      expect(ring.add(1001, _key(7)), KeyRingAdd.limit);
      expect(ring.keyFor(1001), isNull);
      expect(ring.current, 1000);
    });

    test('AC-056 S1-AC11: Verändern des übergebenen oder gelieferten Puffers verändert den Ring nicht', () {
      final ring = StorageKeyRing();
      final given = _key(0x40);
      expect(ring.add(1, given), KeyRingAdd.added);
      given.fillRange(0, 32, 0);
      expect(ring.keyFor(1), _key(0x40), reason: 'übergebener Puffer verändert');
      final out = ring.keyFor(1)!;
      out.fillRange(0, 32, 0xff);
      expect(ring.keyFor(1), _key(0x40), reason: 'gelieferter Puffer verändert');
      expect(ring.add(1, _key(0x40)), KeyRingAdd.duplicate);
    });

    test('AC-056 S1-AC11: keyFor passt als StorageKeyLookup an openManifest', () async {
      final ring = StorageKeyRing();
      expect(ring.add(3, vAreaKeyEpoch3()), KeyRingAdd.added);
      final StorageKeyLookup lookup = ring.keyFor;
      final crypto = StorageCrypto(random: CountingStorageRandom());
      final file = await crypto.sealManifest(
        areaKey: vAreaKeyEpoch3(),
        epoch: 3,
        familyId: vFamily,
        area: const SharedArea(),
        plain: vManifestPlain(),
      );
      final opened = await crypto.openManifest(keyFor: lookup, familyId: vFamily, area: const SharedArea(), file: file);
      expect(opened.epoch, 3);
      expect(opened.plain, vManifestPlain());
    });
  });

  // Kein Abnahmekriterium, sondern die Sicherheitsregel der Anforderung (STD-SEC-04: `StorageKeyRing` gibt keine
  // Schlüssel aus; Entwurf: `toString` ohne Schlüssel); darum ohne AC-Kennung im Namen, wie in manifest_ops_test.dart.
  group('Sicherheit (STD-SEC-04): StorageKeyRing ohne Schlüssel in toString()', () {
    test('Sicherheit (STD-SEC-04): toString() nach add enthält den Schlüssel weder als base64, base64url, hex noch als Byteliste', () {
      final ring = StorageKeyRing();
      final key = _key(0xa0);
      expect(ring.add(5, key), KeyRingAdd.added);
      final text = ring.toString();
      final hex = key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      final forms = <String, String>{
        'base64': base64.encode(key),
        'base64url': base64Url.encode(key),
        'base64url ohne Auffüllung': base64Url.encode(key).replaceAll('=', ''),
        'hex': hex,
        'HEX': hex.toUpperCase(),
        'Byteliste': key.toString(),
        'Byteliste ohne Klammern': key.join(', '),
      };
      forms.forEach((label, form) {
        expect(text, isNot(contains(form)), reason: 'toString() enthält den Schlüssel als $label');
      });
    });
  });
}

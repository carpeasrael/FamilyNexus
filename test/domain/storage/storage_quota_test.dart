import 'package:family_nexus/domain/storage/storage_item.dart';
import 'package:family_nexus/domain/storage/storage_quota.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_items.dart';

// #715 PR 2a (S1-AC4, Lösung 5.3, Kriterium 9): Kontingent, rein. Werte ab 2^32 (Festlegung 3); für die
// Verschiebungsfalle zählt der DDC-Lauf. Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`.

const int _gb = 1073741824;

void main() {
  group('AC-057 S1-AC4: appBytes', () {
    test('AC-057 S1-AC4: 1, 4, 10 (Standard) und 1024 GB in Byte (1 GB = 2^30, F2)', () {
      expect(StorageQuota.appBytes(1), 1073741824);
      expect(StorageQuota.appBytes(4), 4294967296);
      expect(StorageQuota.appBytes(10), 10737418240);
      expect(StorageQuota.appBytes(1024), 1099511627776);
    });

    test('AC-057 S1-AC4: 0 und 1025 GB werden mit ArgumentError abgelehnt, ohne Byte-Wert', () {
      expect(() => StorageQuota.appBytes(0), throwsArgumentError);
      expect(() => StorageQuota.appBytes(1025), throwsArgumentError);
    });
  });

  group('AC-057 S1-AC4: effectiveLimit', () {
    test('AC-057 S1-AC4: min aus App (10 GB) und Server (used + available)', () {
      expect(StorageQuota.effectiveLimit(10, 5000000000, 2000000000), 7000000000);
      expect(StorageQuota.effectiveLimit(10, 5000000000, 100000000000), 10737418240);
    });

    test('AC-057 S1-AC4: available 0 ergibt min(app, used)', () {
      expect(StorageQuota.effectiveLimit(10, 5000000000, 0), 5000000000);
      expect(StorageQuota.effectiveLimit(10, 20000000000, 0), 10737418240);
    });

    for (final available in <int>[-1, -2, -3]) {
      test('AC-057 S1-AC4: available $available gilt nur das App-Kontingent', () {
        expect(StorageQuota.effectiveLimit(10, 5000000000, available), 10737418240);
      });
    }

    test('AC-057 S1-AC4 (Q-01 c): available −4 ergibt ArgumentError (fail-closed)', () {
      expect(() => StorageQuota.effectiveLimit(10, 5000000000, -4), throwsArgumentError);
    });

    test('AC-057 S1-AC4 (Q-01 c): negatives used (−1) ergibt ArgumentError (fail-closed)', () {
      expect(() => StorageQuota.effectiveLimit(10, -1, 0), throwsArgumentError);
    });
  });

  group('AC-057 S1-AC4: checkUpload', () {
    // Je limit ein enc ≤ limit, damit used = limit − enc nicht negativ ist (negative Werte → ArgumentError, siehe
    // unten): bei 4 GB das enc einer 2-GiB-Datei, bei 1024 GB das enc einer Datei ab 2^32.
    for (final (limit, enc) in <(int, int)>[(4294967296, encFor(2147483648)), (1099511627776, 4296015900)]) {
      test('AC-057 S1-AC4: limit $limit, enc $enc: used + enc == limit erlaubt, limit + 1 abgelehnt', () {
        expect(limit - enc, greaterThanOrEqualTo(0), reason: 'Vorbedingung: used nicht negativ');
        expect(StorageQuota.checkUpload(limit - enc, enc, limit), isTrue);
        expect(StorageQuota.checkUpload(limit - enc + 1, enc, limit), isFalse);
        expect(StorageQuota.checkUpload(0, limit, limit), isTrue);
        expect(StorageQuota.checkUpload(0, limit + 1, limit), isFalse);
        expect(StorageQuota.checkUpload(1, limit, limit), isFalse);
      });
    }
  });

  group('AC-057 S1-AC4: serverBelowApp', () {
    test('AC-057 S1-AC4: wahr bei used + available < App-Kontingent, falsch bei Gleichheit', () {
      expect(StorageQuota.serverBelowApp(10, 5000000000, 2000000000), isTrue);
      expect(StorageQuota.serverBelowApp(10, 10 * _gb - 1, 0), isTrue);
      expect(StorageQuota.serverBelowApp(10, 5000000000, 10 * _gb - 5000000000), isFalse);
      expect(StorageQuota.serverBelowApp(10, 5000000000, 100000000000), isFalse);
    });

    for (final available in <int>[-1, -2, -3]) {
      test('AC-057 S1-AC4: serverBelowApp mit available $available ist falsch', () {
        expect(StorageQuota.serverBelowApp(10, 0, available), isFalse);
      });
    }

    test('AC-057 S1-AC4 (Q-01 c): serverBelowApp mit available −4 ergibt ArgumentError', () {
      expect(() => StorageQuota.serverBelowApp(10, 0, -4), throwsArgumentError);
    });

    test('AC-057 S1-AC4 (Q-01 c): serverBelowApp mit negativem used (−1) ergibt ArgumentError', () {
      expect(() => StorageQuota.serverBelowApp(10, -1, 0), throwsArgumentError);
    });
  });

  group('AC-058 S1-AC4: usageByArea', () {
    test('AC-058 S1-AC4: Summe von enc lebender Dateien; Löschmarken und Ordner zählen nicht', () {
      final m = manifestOf(<StorageItem>[
        fileItem(id: hexId(1), size: 100 - 44, enc: 100),
        fileItem(id: hexId(2), size: 4294967296, enc: 4296015900),
        fileMark(id: hexId(3), blob: hexId(0x33)),
        dirItem(id: hexId(4)),
        dirMark(id: hexId(5)),
      ]);
      expect(StorageQuota.usageByArea(m), 4296016000);
    });
  });

  // Keine Abnahmekriterien, sondern Festlegungen des Entwurfs (fail-closed nach STD-SEC-10 über Q-01 (c) hinaus,
  // überlauffreier Vergleich, Konstanten); darum ohne AC-Kennung im Namen.
  group('Entwurf (STD-SEC-10): checkUpload fail-closed und Konstanten', () {
    test('Entwurf (STD-SEC-10): checkUpload mit negativem Wert → ArgumentError', () {
      expect(() => StorageQuota.checkUpload(-1, 10, 100), throwsArgumentError);
      expect(() => StorageQuota.checkUpload(0, -1, 100), throwsArgumentError);
      expect(() => StorageQuota.checkUpload(0, 10, -1), throwsArgumentError);
    });

    // 2^53 ist in JS exakt darstellbar, liegt aber über der Grenze exakter Ganzzahlen (`ArgumentError` bei
    // Wert > 2^53 − 1, Meldung ohne Wert).
    test('Entwurf (STD-SEC-10): checkUpload mit einem Wert über 2^53 − 1 (used, enc oder limit) → ArgumentError ohne Wert', () {
      const over = 9007199254740992;
      const maxExact = 9007199254740991;
      final calls = <String, bool Function()>{
        'used': () => StorageQuota.checkUpload(over, 0, maxExact),
        'enc': () => StorageQuota.checkUpload(0, over, maxExact),
        'limit': () => StorageQuota.checkUpload(0, 0, over),
      };
      calls.forEach((label, call) {
        expect(
          call,
          throwsA(isA<ArgumentError>().having((e) => e.toString(), 'toString', isNot(contains('$over')))),
          reason: '$label = 2^53',
        );
      });
    });

    test('Entwurf (STD-SEC-10): Gegenprobe 2^53 − 1 ist kein ArgumentError; Vergleich an der Grenze überlauffrei', () {
      const maxExact = 9007199254740991;
      expect(StorageQuota.checkUpload(maxExact, 0, maxExact), isTrue);
      expect(StorageQuota.checkUpload(0, maxExact, maxExact), isTrue);
      expect(StorageQuota.checkUpload(maxExact - 1, 1, maxExact), isTrue);
      expect(StorageQuota.checkUpload(maxExact, 1, maxExact), isFalse);
      expect(StorageQuota.checkUpload(1, maxExact, maxExact), isFalse);
      expect(StorageQuota.checkUpload(maxExact, maxExact, maxExact), isFalse);
    });

    test('Entwurf: Konstanten 1 GB = 2^30 Byte, Standard 10 GB, 1 bis 1024 GB; App-Kontingent außerhalb → ArgumentError', () {
      expect(StorageQuota.bytesPerGb, 1073741824);
      expect(StorageQuota.defaultGb, 10);
      expect(StorageQuota.minGb, 1);
      expect(StorageQuota.maxGb, 1024);
      expect(() => StorageQuota.effectiveLimit(0, 0, 0), throwsArgumentError);
      expect(() => StorageQuota.effectiveLimit(1025, 0, 0), throwsArgumentError);
      expect(() => StorageQuota.serverBelowApp(0, 0, 0), throwsArgumentError);
    });
  });
}

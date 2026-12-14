@TestOn('vm')
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:family_nexus/data/storage/storage_crypto.dart';
import 'package:family_nexus/domain/storage/fnx_format.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_randoms.dart';
import '../../fixtures/storage/storage_test_helpers.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 (STD-PERF-01, STD-TEST-07): Laufzeit von `StorageCrypto` mit 8 MiB und Isolat-Fähigkeit (F5-4, Q-04).
// Nur VM. Keine harte Zeitschranke (STD-TEST-04): Die Zeiten stehen in der Ausgabe und werden im Testbericht gegen
// das Budget bewertet (8 MiB versiegeln ≤ 500 ms, öffnen einschließlich SHA-256 ≤ 1 000 ms; macOS arm64, VM/JIT).
// Ein Aufwärmlauf, dann 5 gemessene Läufe je Richtung; bewertet wird das Maximum (Entwurf, F-1).
// Große Puffer werden mit `sameBytes` (enge Schleife statt Deep-Matcher) und außerhalb der Stoppuhr verglichen.

const int _runs = 5;

Future<Uint8List> _sealShared(Uint8List plain, StorageRandom random) => StorageCrypto(random: random).sealContent(
      dek: vDek(),
      familyId: vFamily,
      area: const SharedArea(),
      blobId: vBlob,
      plain: plain,
    );

Future<Uint8List> _openShared(Uint8List file, String sha) =>
    StorageCrypto(random: QueueStorageRandom(<Uint8List>[])).openContent(
      dek: vDek(),
      familyId: vFamily,
      area: const SharedArea(),
      blobId: vBlob,
      file: file,
      expectedSha256: sha,
    );

int _median(List<int> values) => (List<int>.of(values)..sort())[values.length ~/ 2];

int _max(List<int> values) => values.reduce((a, b) => a > b ? a : b);

void main() {
  test('AC-032: 8 MiB versiegeln und mit Hashprüfung öffnen, Rundlauf byte-gleich, Zeiten in der Ausgabe', () async {
    final plain = mod251(8388608);
    // Aufwärmlauf (lädt das Native Asset, JIT), nicht gemessen.
    final warm = await _sealShared(plain, QueueStorageRandom.content());
    expect(sameBytes(await _openShared(warm, sha256Hex(warm)), plain), isNull);

    final sealMs = <int>[];
    final openMs = <int>[];
    final watch = Stopwatch();
    for (var run = 0; run < _runs; run++) {
      watch
        ..reset()
        ..start();
      final file = await _sealShared(plain, QueueStorageRandom.content());
      sealMs.add(watch.elapsedMilliseconds);
      expect(file.length, FnxFormat.sealedLength(FnxKind.content, 8388608));
      expect(sameBytes(file, warm), isNull, reason: 'gleiche Eingaben ergeben dieselben Bytes');
      final sha = sha256Hex(file);
      watch
        ..reset()
        ..start();
      final back = await _openShared(file, sha);
      openMs.add(watch.elapsedMilliseconds);
      expect(sameBytes(back, plain), isNull);
    }
    stdout.writeln('AC-032 #715 8 MiB: versiegeln $sealMs ms (Median ${_median(sealMs)}, Maximum ${_max(sealMs)}, Budget 500); '
        'öffnen mit SHA-256 $openMs ms (Median ${_median(openMs)}, Maximum ${_max(openMs)}, Budget 1000)');
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('AC-034: StorageCrypto in Isolate.run liefert dieselben Bytes wie im Haupt-Isolat (1 MiB, 1 048 860 Byte)', () async {
    final plain = mod251(1048576);
    final inMain = await _sealShared(plain, QueueStorageRandom.content());
    // Eigener StorageRandom mit derselben festen Folge, im Hintergrund-Isolat erzeugt.
    final inIsolate = await Isolate.run(() => _sealShared(plain, QueueStorageRandom.content()));
    expect(inMain.length, 1048860);
    expect(inMain.length, 28 + 1048576 + 16 * 16);
    expect(inIsolate.length, 1048860);
    expect(sameBytes(inIsolate, inMain), isNull);
  }, timeout: const Timeout(Duration(minutes: 3)));
}

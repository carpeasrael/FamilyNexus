/// #715: gemeinsame Hilfen der Speichertests (Domäne, Vektoren, Manipulation, Vorbedingungen, Messung): Bytes ändern,
/// große Puffer vergleichen, Fehler erwarten. Ohne `dart:io`.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:family_nexus/domain/storage/fnx_format.dart';
import 'package:flutter_test/flutter_test.dart';

import 'storage_vectors.dart';

/// ASCII-Text, optional mit weiteren Bytes.
Uint8List asciiBytes(String s, [List<int> tail = const <int>[]]) =>
    Uint8List.fromList(<int>[...ascii.encode(s), ...tail]);

/// Kopie mit gekipptem Bit [mask] an Offset [i].
Uint8List flipBit(Uint8List f, int i, [int mask = 0x01]) => Uint8List.fromList(f)..[i] ^= mask;

/// Kopie mit Byte [v] an Offset [i].
Uint8List withByte(Uint8List f, int i, int v) => Uint8List.fromList(f)..[i] = v;

/// Kopie mit Längenfeld (Offset 20 bis 27) [length] als zwei uint32 (hoch, niedrig), nur mit `~/` und `%`
/// zerlegt (Festlegung 3).
Uint8List withPlainLength(Uint8List f, int length) {
  final out = Uint8List.fromList(f);
  final hi = length ~/ 4294967296;
  final lo = length % 4294967296;
  const weights = <int>[16777216, 65536, 256, 1];
  for (var k = 0; k < 4; k++) {
    out[20 + k] = (hi ~/ weights[k]) % 256;
    out[24 + k] = (lo ~/ weights[k]) % 256;
  }
  return out;
}

/// Kopie, in der die zwei aufeinanderfolgenden Bereiche der Länge [len] ab [start] vertauscht sind.
Uint8List swapRanges(Uint8List f, int start, int len) {
  final out = Uint8List.fromList(f);
  out.setRange(start, start + len, f, start + len);
  out.setRange(start + len, start + 2 * len, f, start);
  return out;
}

/// PNG-Signatur `89504e470d0a1a0a` mit [tail] weiteren Null-Bytes.
Uint8List pngBytes(int tail) =>
    Uint8List.fromList(<int>[0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, ...List<int>.filled(tail, 0)]);

/// Hash, der nur im letzten Byte des Hashwerts (Byte 31) vom echten abweicht.
String shaLastByteOff(String sha) {
  final last = int.parse(sha.substring(62), radix: 16) ^ 0x01;
  return '${sha.substring(0, 62)}${last.toRadixString(16).padLeft(2, '0')}';
}

/// Vergleicht zwei Bytefolgen in einer engen Schleife, für große Puffer (≥ 1 MiB) statt des Deep-Matchers von
/// `expect(a, b)` (STD-TEST-04, Laufzeit). Liefert `null` bei Gleichheit, sonst eine Beschreibung mit beiden Längen
/// und der ersten abweichenden Stelle. Verwendung: `expect(sameBytes(actual, expected), isNull)`.
String? sameBytes(List<int> actual, List<int> expected) {
  final n = actual.length < expected.length ? actual.length : expected.length;
  for (var i = 0; i < n; i++) {
    if (actual[i] != expected[i]) {
      return 'Länge ${actual.length} (erwartet ${expected.length}), erste Abweichung an Offset $i: '
          '${actual[i]} statt ${expected[i]}';
    }
  }
  if (actual.length != expected.length) {
    return 'Länge ${actual.length} statt ${expected.length}, gleich bis Offset $n';
  }
  return null;
}

/// Matcher für `expect`/`expectLater`: eine [FnxException] mit genau [failure] (synchron oder über ein Future).
Matcher throwsFailure(FnxFailure failure) =>
    throwsA(isA<FnxException>().having((e) => e.failure, 'failure', failure));

/// Erwartet eine [FnxException] mit genau [failure]: kein Rückgabewert, keine Schlüssel-, Klartext- oder Dateibytes
/// in der Textdarstellung (AC-014). Andere Ausnahmen gehen durch und lassen den Test scheitern.
Future<void> expectFailure(Future<Object?> run, FnxFailure failure, Map<String, List<int>> secrets) async {
  Object? result;
  try {
    result = await run;
  } on FnxException catch (e) {
    expect(e.failure, failure);
    expect(leaksIn(e.toString(), secrets), isEmpty, reason: 'Textdarstellung: $e');
    return;
  }
  fail('erwartet ${failure.name}, aber Rückgabewert ${result.runtimeType}');
}

/// Erwartet einen [ArgumentError] ohne Ergebnis und ohne Bytes in der Textdarstellung (AC-014, AC-015, AC-033).
/// Eine [FnxException] (z. B. `unknownEpoch`) geht durch und lässt den Test scheitern.
Future<void> expectArgumentError(Future<Object?> run, Map<String, List<int>> secrets) async {
  Object? result;
  try {
    result = await run;
  } on ArgumentError catch (e) {
    expect(leaksIn(e.toString(), secrets), isEmpty, reason: 'Textdarstellung: $e');
    return;
  }
  fail('erwartet ArgumentError, aber Rückgabewert ${result.runtimeType}');
}

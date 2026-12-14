/// #715 (E-74): Vektoreingaben V und Erwartungswerte des Speicherformats v1 (F5-6, Anforderung AC-006).
/// Erzeugt mit Node/OpenSSL (`test/fixtures/storage/gen_vectors.mjs`). Ohne `dart:io` und ohne Bezug auf die
/// Datenschicht, damit Domänen- und Kryptotests sie auch in Chrome (DDC und Wasm) nutzen. Die Vektoren sind
/// öffentliche Konstanten, keine Geheimnisse (STD-SEC-04).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;

// --- Eingaben V ---

const String vFamily = '00112233445566778899aabbccddeeff';
const String vBlob = '0123456789abcdef0123456789abcdef';
const String vPerson = 'ffeeddccbbaa99887766554433221100';

/// Eine zweite gültige ID für Gegenproben (andere Familie, andere Blob-ID, andere Person).
const String otherId = 'fedcba9876543210fedcba9876543210';

/// Bytes `start` bis `start + n - 1`.
Uint8List byteRange(int start, int n) => Uint8List.fromList(List<int>.generate(n, (i) => start + i));

Uint8List vDek() => byteRange(0x00, 32);
Uint8List vContentPrefix() => byteRange(0xa0, 8);
Uint8List vAreaKeyEpoch3() => byteRange(0x40, 32);
Uint8List vWrapNonce() => byteRange(0xb0, 12);
Uint8List vMdek() => byteRange(0xc0, 32);
Uint8List vManifestPrefix() => byteRange(0xd0, 8);

/// Byte i = `i mod 251`, Länge [n] (Zwei-Block-Inhalt: 65 541).
Uint8List mod251(int n) {
  final out = Uint8List(n);
  for (var i = 0; i < n; i++) {
    out[i] = i % 251;
  }
  return out;
}
Uint8List vTwoBlockPlain() => mod251(65541);
Uint8List vFamilyNexusPlain() => Uint8List.fromList(utf8.encode('FamilyNexus'));
Uint8List vManifestPlain() => Uint8List.fromList(utf8.encode('{"v":1}'));

/// Ein anderer 32-Byte-Bereichsschlüssel (Epoche 4 in den Manipulationstests).
Uint8List areaKeyEpoch4() => byteRange(0x60, 32);

// --- Erwartungswerte (AC-006) ---

const String expectedEmptyHex =
    '464e58310102010000000000a0a1a2a3a4a5a6a70000000000000000ea40d036d9dce2d44c5ca67905f6b2e9';
const String expectedFamilyNexusHex =
    '464e58310102010000000000a0a1a2a3a4a5a6a7000000000000000bb83883c13d4b3c40af0aa923dc63b08826fc31a6dc80f262cb5d46';
const int expectedTwoBlockLength = 65601;
const String expectedTwoBlockSha256 = 'c9fc3f19cba0edefa80739500210a9a08f81481e894cc1ef05627125ab125bad';
const String expectedManifestHex =
    '464e58310101020000000003d0d1d2d3d4d5d6d70000000000000007b0b1b2b3b4b5b6b7b8b9babbc3c14246058f2d5ef327ed33213b82046ed956fb90c000482b1fbae0556d2c4f4f1299361b79bc5470b3cde6adc02f46aebbe7206d8f22d573932a13e4feb54e0df2bf51167ea3';
const String expectedManifestSha256 = '34b72e00cc688b8ef93111e63db6be40c98b22743d0de7b74b5eba11275063e9';

/// McGrew/Viega, Testfall 16 (AES-256-GCM, 96-Bit-IV, Tag 128 Bit). Der 32-Byte-Schlüssel des Testfalls ist
/// zweimal dieselbe 16-Byte-Hälfte; öffentlicher Testvektor (STD-SEC-04).
const String _tc16Half = 'feffe9928665731c6d6a8f9467308308';
const String tc16Key = '$_tc16Half$_tc16Half';
const String tc16Iv = 'cafebabefacedbaddecaf888';
const String tc16Aad = 'feedfacedeadbeeffeedfacedeadbeefabaddad2';
const String tc16Plain =
    'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39';
const String tc16Expected =
    '522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f66276fc6ece0f4e1768cddf8853bb2d551b';

// --- Hilfen ---

String hexOf(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List fromHex(String s) => Uint8List.fromList(<int>[
      for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16),
    ]);

/// Kopie von [bytes] als Sicht in einen größeren Puffer: [before] Vorbytes und [after] Nachbytes mit `0xee`, die
/// Sicht beginnt also bei `offsetInBytes == before`. Prüft, dass Eingaben als beliebige `Uint8List`-Sicht gelesen
/// werden (TB1), nicht ab Pufferanfang oder bis Pufferende. Mit `after == 0` gleich `Uint8List.sublistView(padded, 7)`.
Uint8List offsetView(List<int> bytes, {int before = 7, int after = 0}) {
  final padded = Uint8List(before + bytes.length + after)..fillRange(0, before + bytes.length + after, 0xee);
  padded.setRange(before, before + bytes.length, bytes);
  return after == 0 ? Uint8List.sublistView(padded, before) : Uint8List.sublistView(padded, before, before + bytes.length);
}

/// SHA-256 als 64 Kleinbuchstaben-Hex.
String sha256Hex(List<int> bytes) => hash.sha256.convert(bytes).toString();

/// Namen der Werte aus [values], die in [text] in Hex- oder Dezimaldarstellung (`List<int>.toString()`) vorkommen,
/// ganz oder mit ihrem Anfang (Hex der ersten 8 Byte, Dezimalliste der ersten 4 Byte ohne schließende Klammer).
/// Leere Werte zählen nicht (AC-014, AC-015, AC-033). Der Anfang genügt: Steht die ganze Darstellung im Text, dann
/// auch ihr Anfang. So bleibt die Prüfung auch für 16 MiB billig.
List<String> leaksIn(String text, Map<String, List<int>> values) {
  final leaks = <String>[];
  values.forEach((name, v) {
    if (v.isEmpty) return;
    final listHead = List<int>.of(v.take(4)).toString();
    final forms = <String>[hexOf(v.take(8).toList()), listHead.substring(0, listHead.length - 1)];
    if (forms.any(text.contains)) leaks.add(name);
  });
  return leaks;
}

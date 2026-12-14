import 'dart:typed_data';

import 'package:family_nexus/domain/storage/fnx_format.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:family_nexus/domain/storage/storage_format_v1.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_test_helpers.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 S1-AC8 (Teil Kopf): Kopf v1 Byte für Byte, Längen an den Blockgrenzen und ab 2^32 (Fassung 4, 4.2 und 4.3;
// Festlegung 3). Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`. Pflichtläufe auf der VM, mit
// `flutter test --platform chrome` (DDC, deckt die dart2js-Falle ab) und mit `--wasm`.

/// Hex mit Leerzeichen zur Lesbarkeit.
Uint8List _hex(String spaced) => fromHex(spaced.replaceAll(' ', ''));

/// 2^40 + 1 und 16 MiB + 1: je eins über der Grenze von 4.2 (Literale, Festlegung 3).
const int _contentOver = 1099511627777;
const int _manifestOver = 16777217;

/// Inhalts-Kopf mit gültigen Werten außer den übergebenen.
Uint8List _content({Uint8List? prefix, int plainLength = 0}) => FnxFormat.contentHeader(
      area: const SharedArea(),
      prefix: prefix ?? vContentPrefix(),
      plainLength: plainLength,
    );

/// Manifest-Kopf (Bytes 0 bis 39) mit gültigen Werten außer den übergebenen.
Uint8List _manifest({int epoch = 1, Uint8List? prefix, int plainLength = 0, Uint8List? wrapNonce}) =>
    FnxFormat.manifestHeaderStart(
      area: const SharedArea(),
      epoch: epoch,
      prefix: prefix ?? vManifestPrefix(),
      plainLength: plainLength,
      wrapNonce: wrapNonce ?? vWrapNonce(),
    );

void main() {
  group('AC-003 S1-AC8: Kopf v1 Byte für Byte (4.2)', () {
    test('AC-003 S1-AC8: Inhalts-Kopf shared, Epoche 0, Präfix a0..a7, Länge 0 ist genau 28 Byte', () {
      final head = FnxFormat.contentHeader(area: const SharedArea(), prefix: vContentPrefix(), plainLength: 0);
      expect(head, _hex('464e5831 01 02 01 00 00000000 a0a1a2a3a4a5a6a7 00000000 00000000'));
      expect(head, hasLength(28));
      expect(head, hasLength(StorageFormatV1.contentHeaderLength));
      expect(hexOf(head), expectedEmptyHex.substring(0, 56), reason: 'gleich dem Kopf des Leer-Vektors (AC-006)');
    });

    test('AC-003 S1-AC8: Inhalts-Kopf mit Länge 11 ist der Kopf des FamilyNexus-Vektors', () {
      final head = FnxFormat.contentHeader(area: const SharedArea(), prefix: vContentPrefix(), plainLength: 11);
      expect(hexOf(head), expectedFamilyNexusHex.substring(0, 56));
    });

    test('AC-003 S1-AC8: Manifest-Kopf privat, Epoche 3, Präfix d0..d7, Länge 7, Nonce b0..bb (Bytes 0 bis 39)', () {
      final head = FnxFormat.manifestHeaderStart(
        area: PrivateArea(vPerson),
        epoch: 3,
        prefix: vManifestPrefix(),
        plainLength: 7,
        wrapNonce: vWrapNonce(),
      );
      expect(head, _hex('464e5831 01 01 02 00 00000003 d0d1d2d3d4d5d6d7 00000000 00000007 b0b1b2b3b4b5b6b7b8b9babb'));
      expect(head, hasLength(40));
      expect(hexOf(head), expectedManifestHex.substring(0, 80), reason: 'gleich dem Manifest-Vektor (AC-006)');
    });

    test('AC-003 S1-AC8: der vollständige Manifest-Kopf ist 88 Byte (40 + umhüllter MDEK 48), die Prüfung liest ihn', () {
      expect(StorageFormatV1.manifestHeaderLength, 88);
      final file = fromHex(expectedManifestHex);
      final h = FnxFormat.checkHeader(file, kind: FnxKind.manifest, area: PrivateArea(vPerson));
      expect(h.kind, FnxKind.manifest);
      expect(h.epoch, 3);
      expect(h.plainLength, 7);
      expect(h.headerLength, 88);
      expect(h.blockCount, 1);
      expect(file.length, 88 + 7 + 16, reason: 'Kopf 88, Klartext 7, ein Tag');
    });

    test('AC-003 S1-AC8 (TB1): Kopfprüfung liest Inhalts- und Manifest-Vektor als Sicht mit 7 Vorbytes', () {
      for (final after in <int>[0, 5]) {
        final fn = offsetView(fromHex(expectedFamilyNexusHex), after: after);
        expect(fn.offsetInBytes, 7);
        final c = FnxFormat.checkHeader(fn, kind: FnxKind.content, area: const SharedArea());
        expect(c.kind, FnxKind.content, reason: 'Nachbytes $after');
        expect(c.epoch, 0);
        expect(c.plainLength, 11);
        expect(c.headerLength, 28);
        expect(c.blockCount, 1);
        expect(FnxFormat.readPlainLength(fn), 11);

        final m = offsetView(fromHex(expectedManifestHex), after: after);
        expect(m.offsetInBytes, 7);
        final h = FnxFormat.checkHeader(m, kind: FnxKind.manifest, area: PrivateArea(vPerson));
        expect(h.kind, FnxKind.manifest, reason: 'Nachbytes $after');
        expect(h.epoch, 3);
        expect(h.plainLength, 7);
        expect(h.headerLength, 88);
        expect(h.blockCount, 1);
        expect(FnxFormat.readPlainLength(m), 7);
      }
    });

    test('AC-003 S1-AC8: Bereichsart 0x01 shared, 0x02 private, 0x03 attachments, auch im Kopf (Offset 6)', () {
      expect(const SharedArea().kindByte, 0x01);
      expect(PrivateArea(vPerson).kindByte, 0x02);
      expect(AttachmentArea(vPerson).kindByte, 0x03);
      final areas = <StorageArea>[const SharedArea(), PrivateArea(vPerson), AttachmentArea(vPerson)];
      for (final area in areas) {
        final head = FnxFormat.contentHeader(area: area, prefix: vContentPrefix(), plainLength: 0);
        expect(head[6], area.kindByte, reason: area.areaLabel);
        expect(head[5], 0x02, reason: 'Art Inhalt');
        expect(head.sublist(8, 12), <int>[0, 0, 0, 0], reason: 'Inhalte tragen Epoche 0');
      }
      final shared = FnxFormat.manifestHeaderStart(
        area: const SharedArea(),
        epoch: 1,
        prefix: vManifestPrefix(),
        plainLength: 0,
        wrapNonce: vWrapNonce(),
      );
      expect(shared.sublist(4, 12), <int>[0x01, 0x01, 0x01, 0x00, 0, 0, 0, 1]);
    });

    test('AC-003 S1-AC8: Art-Byte 0x01 Manifest, 0x02 Inhalt', () {
      expect(FnxKind.manifest.byte, 0x01);
      expect(FnxKind.content.byte, 0x02);
    });
  });

  group('AC-004 S1-AC8: sealedLength und blocksFor an den Blockgrenzen (4.3)', () {
    const cases = <(int, int, int, int)>[
      // (L, Blöcke, Inhalt, Manifest)
      (0, 1, 44, 104),
      (1, 1, 45, 105),
      (65536, 1, 65580, 65640),
      (65537, 2, 65597, 65657),
    ];
    for (final (l, blocks, content, manifest) in cases) {
      test('AC-004 S1-AC8: L = $l ergibt $blocks Block/Blöcke, Inhalt $content, Manifest $manifest', () {
        expect(FnxFormat.blocksFor(l), blocks);
        expect(FnxFormat.sealedLength(FnxKind.content, l), content);
        expect(FnxFormat.sealedLength(FnxKind.manifest, l), manifest);
      });
    }

    test('AC-004 S1-AC8: Gegenprobe mit den Vektoren, Inhalt 65 541 ergibt 65 601, Manifest 7 ergibt 111', () {
      expect(FnxFormat.sealedLength(FnxKind.content, 65541), expectedTwoBlockLength);
      expect(FnxFormat.sealedLength(FnxKind.manifest, 7), fromHex(expectedManifestHex).length);
      expect(FnxFormat.sealedLength(FnxKind.content, 0), fromHex(expectedEmptyHex).length);
      expect(FnxFormat.sealedLength(FnxKind.content, 11), fromHex(expectedFamilyNexusHex).length);
    });
  });

  group('AC-005 S1-AC8: Grenzfälle ab 2^32, browserfähig (Festlegung 3)', () {
    const cases = <(int, int, int, String)>[
      // (L, Blöcke, sealedLength Inhalt, Längenfeld Bytes 20 bis 27)
      (4294967295, 65536, 4296015899, '00000000ffffffff'),
      (4294967296, 65536, 4296015900, '0000000100000000'),
      (1099511627776, 16777216, 1099780063260, '0000010000000000'),
    ];
    for (final (l, blocks, sealed, field) in cases) {
      test('AC-005 S1-AC8: L = $l, Blöcke $blocks, sealedLength $sealed, Längenfeld $field, Rundlauf', () {
        expect(FnxFormat.blocksFor(l), blocks);
        expect(FnxFormat.sealedLength(FnxKind.content, l), sealed);
        final head = FnxFormat.contentHeader(area: const SharedArea(), prefix: vContentPrefix(), plainLength: l);
        expect(hexOf(head.sublist(20, 28)), field);
        expect(FnxFormat.readPlainLength(head), l);
      });
    }

    test('AC-005 S1-AC8: Längenfeld 2^40 + 1 (00000100 00000001) ergibt bei der Kopfprüfung tooLarge', () {
      final head = FnxFormat.contentHeader(area: const SharedArea(), prefix: vContentPrefix(), plainLength: 1099511627776);
      head[27] = 0x01;
      expect(hexOf(head.sublist(20, 28)), '0000010000000001');
      expect(FnxFormat.readPlainLength(head), 1099511627777);
      expect(
        () => FnxFormat.checkHeader(head, kind: FnxKind.content, area: const SharedArea()),
        throwsFailure(FnxFailure.tooLarge),
      );
    });

    test('AC-005 S1-AC8: Längenfeld genau 2^40 besteht die Grenzprüfung (danach damaged wegen der Gesamtlänge)', () {
      final head = FnxFormat.contentHeader(area: const SharedArea(), prefix: vContentPrefix(), plainLength: 1099511627776);
      expect(
        () => FnxFormat.checkHeader(head, kind: FnxKind.content, area: const SharedArea()),
        throwsFailure(FnxFailure.damaged),
      );
    });

    test('AC-005 S1-AC8: hoher Teil des Längenfelds über jeder Grenze ergibt tooLarge, ohne Überlauf', () {
      final head = FnxFormat.contentHeader(area: const SharedArea(), prefix: vContentPrefix(), plainLength: 0);
      head.setRange(20, 28, <int>[0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff]);
      expect(
        () => FnxFormat.checkHeader(head, kind: FnxKind.content, area: const SharedArea()),
        throwsFailure(FnxFailure.tooLarge),
      );
    });

    test('AC-005 S1-AC8: Rundlauf des Längenfelds auch für Manifeste bis 16 MiB', () {
      for (final l in <int>[0, 7, 65536, 16777216]) {
        final head = FnxFormat.manifestHeaderStart(
          area: const SharedArea(),
          epoch: 1,
          prefix: vManifestPrefix(),
          plainLength: l,
          wrapNonce: vWrapNonce(),
        );
        expect(FnxFormat.readPlainLength(head), l, reason: 'L = $l');
      }
    });

    test('AC-005 S1-AC8: der gültige Leer-Vektor besteht die Kopfprüfung, Länge 0 und Epoche 0', () {
      final h = FnxFormat.checkHeader(fromHex(expectedEmptyHex), kind: FnxKind.content, area: const SharedArea());
      expect(h.kind, FnxKind.content);
      expect(h.plainLength, 0);
      expect(h.epoch, 0);
      expect(h.headerLength, 28);
      expect(h.blockCount, 1);
    });
  });

  group('AC-005 AC-033: ArgumentError-Verträge von FnxFormat außerhalb der Wertebereiche von 4.2 (Leitentscheidung 8)', () {
    test('AC-005: blocksFor lehnt L = -1 und L = 2^40 + 1 ab, L = 0 und L = 2^40 gelten', () {
      expect(() => FnxFormat.blocksFor(-1), throwsArgumentError);
      expect(() => FnxFormat.blocksFor(_contentOver), throwsArgumentError);
      expect(FnxFormat.blocksFor(0), 1);
      expect(FnxFormat.blocksFor(1099511627776), 16777216);
    });

    test('AC-005: sealedLength lehnt L = -1 (beide Arten), Inhalt 2^40 + 1 und Manifest 16 777 217 ab', () {
      for (final kind in FnxKind.values) {
        expect(() => FnxFormat.sealedLength(kind, -1), throwsArgumentError, reason: kind.name);
      }
      expect(() => FnxFormat.sealedLength(FnxKind.content, _contentOver), throwsArgumentError);
      expect(() => FnxFormat.sealedLength(FnxKind.manifest, _manifestOver), throwsArgumentError);
    });

    test('AC-005: Gegenprobe sealedLength an der Grenze, Inhalt 2^40 und Manifest 16 777 216 gelten', () {
      expect(FnxFormat.sealedLength(FnxKind.content, 1099511627776), 1099780063260);
      expect(FnxFormat.sealedLength(FnxKind.manifest, 16777216), 16781400, reason: '88 + 16 777 216 + 16 · 256');
    });

    test('AC-005: contentHeader lehnt L = 2^40 + 1, L = -1 und Präfix mit 7 bzw. 9 Byte ab', () {
      expect(() => _content(plainLength: _contentOver), throwsArgumentError);
      expect(() => _content(plainLength: -1), throwsArgumentError);
      expect(() => _content(prefix: byteRange(0xa0, 7)), throwsArgumentError);
      expect(() => _content(prefix: byteRange(0xa0, 9)), throwsArgumentError);
    });

    test('AC-005: Gegenprobe contentHeader, L = 2^40 und Präfix mit 8 Byte ergeben 28 Byte', () {
      final head = _content(plainLength: 1099511627776);
      expect(head, hasLength(28));
      expect(hexOf(head.sublist(12, 20)), 'a0a1a2a3a4a5a6a7');
      expect(_content(), hasLength(28));
    });

    test('AC-033: manifestHeaderStart lehnt Epoche 0 und 2 147 483 648 und L = 16 777 217 bzw. -1 ab', () {
      expect(() => _manifest(epoch: 0), throwsArgumentError);
      expect(() => _manifest(epoch: 2147483648), throwsArgumentError);
      expect(() => _manifest(plainLength: _manifestOver), throwsArgumentError);
      expect(() => _manifest(plainLength: -1), throwsArgumentError);
    });

    test('AC-033: manifestHeaderStart lehnt Präfix mit 7 bzw. 9 Byte und Umhüllungs-Nonce mit 11 bzw. 13 Byte ab', () {
      expect(() => _manifest(prefix: byteRange(0xd0, 7)), throwsArgumentError);
      expect(() => _manifest(prefix: byteRange(0xd0, 9)), throwsArgumentError);
      expect(() => _manifest(wrapNonce: byteRange(0xb0, 11)), throwsArgumentError);
      expect(() => _manifest(wrapNonce: byteRange(0xb0, 13)), throwsArgumentError);
    });

    test('AC-033: Gegenprobe manifestHeaderStart, Epoche 1 und 2 147 483 647 und L = 16 777 216 ergeben 40 Byte', () {
      final first = _manifest();
      expect(first, hasLength(40));
      expect(hexOf(first.sublist(8, 12)), '00000001');
      final last = _manifest(epoch: 2147483647);
      expect(last, hasLength(40));
      expect(hexOf(last.sublist(8, 12)), '7fffffff');
      final big = _manifest(plainLength: 16777216);
      expect(big, hasLength(40));
      expect(hexOf(big.sublist(20, 28)), '0000000001000000');
    });

    test('AC-005: readPlainLength lehnt weniger als 28 Byte ab (auch als Sicht in einen größeren Puffer), 28 Byte gelten', () {
      expect(() => FnxFormat.readPlainLength(Uint8List(27)), throwsArgumentError);
      expect(() => FnxFormat.readPlainLength(Uint8List(0)), throwsArgumentError);
      final view = offsetView(Uint8List(27), after: 5);
      expect(view.buffer.lengthInBytes, 39, reason: 'der Puffer selbst hat genug Bytes, die Sicht nicht');
      expect(() => FnxFormat.readPlainLength(view), throwsArgumentError);
      expect(FnxFormat.readPlainLength(Uint8List(28)), 0);
    });

    test('AC-005: checkHeader mit kind manifest und AttachmentArea endet mit ArgumentError vor jedem Lesezugriff '
        '(leere Datei, Manifest-Vektor, Manifestkopf mit Bereichsbyte 0x03)', () {
      final StorageArea attachment = AttachmentArea(vPerson);
      final empty = Uint8List(0);
      expect(
        () => FnxFormat.checkHeader(empty, kind: FnxKind.manifest, area: attachment),
        throwsArgumentError,
        reason: 'leere Datei: Vorbedingung vor Schritt 1, also kein notFnx',
      );
      expect(
        () => FnxFormat.checkHeader(empty, kind: FnxKind.manifest, area: PrivateArea(vPerson)),
        throwsFailure(FnxFailure.notFnx),
        reason: 'Gegenprobe: dieselbe leere Datei mit ManifestArea endet als Dateifehler notFnx',
      );
      final vector = fromHex(expectedManifestHex);
      expect(
        () => FnxFormat.checkHeader(vector, kind: FnxKind.manifest, area: attachment),
        throwsArgumentError,
        reason: 'gültiger Manifest-Vektor: Vorbedingung vor Schritt 5, also kein wrongArea',
      );
      final area03 = withByte(vector, 6, 0x03);
      expect(
        () => FnxFormat.checkHeader(area03, kind: FnxKind.manifest, area: attachment),
        throwsArgumentError,
        reason: 'Manifestkopf mit Bereichsbyte 0x03 würde Schritt 5 bestehen, kein FnxHeader (fail-closed)',
      );
    });

    test('AC-005: Gegenprobe checkHeader mit kind content und AttachmentArea prüft einen passenden Inhaltskopf normal', () {
      final StorageArea attachment = AttachmentArea(vPerson);
      final head = FnxFormat.contentHeader(area: attachment, prefix: vContentPrefix(), plainLength: 0);
      final file = Uint8List(FnxFormat.sealedLength(FnxKind.content, 0))..setRange(0, 28, head);
      expect(file, hasLength(44), reason: 'Kopf 28, Klartext 0, ein Tag 16');
      expect(file[6], 0x03, reason: 'Bereichsbyte Anhänge');
      final h = FnxFormat.checkHeader(file, kind: FnxKind.content, area: attachment);
      expect(h.kind, FnxKind.content);
      expect(h.epoch, 0);
      expect(h.plainLength, 0);
      expect(h.headerLength, 28);
      expect(h.blockCount, 1);
      expect(
        () => FnxFormat.checkHeader(Uint8List(0), kind: FnxKind.content, area: attachment),
        throwsFailure(FnxFailure.notFnx),
        reason: 'kein ArgumentError: Inhalt mit Anhängen ist zulässig, die Datei wird normal geprüft',
      );
      expect(
        () => FnxFormat.checkHeader(file, kind: FnxKind.content, area: const SharedArea()),
        throwsFailure(FnxFailure.wrongArea),
        reason: 'Anhangskopf gegen gemeinsamen Bereich: Schritt 5',
      );
    });
  });
}

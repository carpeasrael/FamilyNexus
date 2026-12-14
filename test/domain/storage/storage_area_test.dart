import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_vectors.dart';

// #715 PR 1 (D-4, Q-01): schlanke Bereichsdomäne. Bereichskennung für die AAD (Fassung 4, 4.1), Bereichsart-Byte und
// Prüfung der `personId` beim Anlegen. Browserfähig (ohne `dart:io`).

/// Ungültige IDs nach den Formen aus `StorageFormatV1` (AC-021), je mit Beschreibung für den Testnamen: 31 und
/// 33 Zeichen, Großbuchstabe, `g`; dazu Formfälle (Entwurf, `isId`): 31 Hex + `\n` (Länge 32, gegen ein `$`, das vor
/// einem abschließenden Zeilenumbruch passt) und die arabisch-indische Ziffer U+0660 an einer Stelle bei Länge 32
/// (gegen `\d` oder eine Ziffernprüfung über Unicode). U+0660 über den Codepunkt, nicht wörtlich im Quelltext.
final List<(String, String)> _badIds = <(String, String)>[
  ('31 Zeichen', 'ffeeddccbbaa9988776655443322110'),
  ('33 Zeichen', 'ffeeddccbbaa998877665544332211000'),
  ('mit Großbuchstabe', 'Ffeeddccbbaa99887766554433221100'),
  ('mit g', 'geeddccbbaa99887766554433221100f'),
  (r'31 Hex + \n (Länge 32)', 'ffeeddccbbaa9988776655443322110\n'),
  ('mit U+0660 statt 0 an Stelle 31 (Länge 32)', 'ffeeddccbbaa998877665544332211${String.fromCharCode(0x0660)}0'),
];

void main() {
  group('AC-008 S1-AC5: Bereichskennung für die AAD direkt gelesen (4.1)', () {
    test('AC-008 S1-AC5: SharedArea ist genau „shared“', () {
      expect(const SharedArea().areaLabel, 'shared');
    });

    test('AC-008 S1-AC5: PrivateArea(p) ist genau „private:<p>“', () {
      expect(PrivateArea(vPerson).areaLabel, 'private:ffeeddccbbaa99887766554433221100');
      expect(PrivateArea(vPerson).personId, vPerson);
    });

    test('AC-008 S1-AC5: AttachmentArea(p) ist genau „attachments:<p>“', () {
      expect(AttachmentArea(vPerson).areaLabel, 'attachments:ffeeddccbbaa99887766554433221100');
      expect(AttachmentArea(vPerson).personId, vPerson);
    });

    test('AC-008: gemeinsamer und privater Bereich sind ManifestArea, der Anhangsbereich nicht', () {
      expect(const SharedArea(), isA<ManifestArea>());
      expect(PrivateArea(vPerson), isA<ManifestArea>());
      expect(AttachmentArea(vPerson), isNot(isA<ManifestArea>()));
      final StorageArea a = AttachmentArea(vPerson);
      final kind = switch (a) {
        SharedArea() => 'shared',
        PrivateArea() => 'private',
        AttachmentArea() => 'attachments',
      };
      expect(kind, 'attachments', reason: 'sealed StorageArea mit genau drei Unterarten');
      final ManifestArea m = PrivateArea(vPerson);
      final manifestKind = switch (m) {
        SharedArea() => 'shared',
        PrivateArea() => 'private',
      };
      expect(manifestKind, 'private', reason: 'ManifestArea umfasst nur gemeinsam und privat');
    });
  });

  group('AC-015 (b1): ungültige personId beim Anlegen ergibt ArgumentError, kein Bereichsobjekt', () {
    for (final (label, id) in _badIds) {
      test('AC-015 (b1): PrivateArea, AttachmentArea und privater ManifestArea lehnen personId $label ab', () {
        expect(() => PrivateArea(id), throwsArgumentError);
        expect(() => AttachmentArea(id), throwsArgumentError);
        expect(() {
          final ManifestArea m = PrivateArea(id);
          return m;
        }, throwsArgumentError);
      });
    }

    test('AC-015 (b1): leere personId ergibt ArgumentError', () {
      expect(() => PrivateArea(''), throwsArgumentError);
      expect(() => AttachmentArea(''), throwsArgumentError);
    });

    test('AC-015 (b1): Gegenprobe, gültige 32 Kleinbuchstaben-Hex werden angenommen', () {
      expect(PrivateArea(otherId).areaLabel, 'private:$otherId');
      expect(AttachmentArea(otherId).areaLabel, 'attachments:$otherId');
    });
  });
}

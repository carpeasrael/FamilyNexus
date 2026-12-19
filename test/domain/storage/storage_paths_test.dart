import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:family_nexus/domain/storage/storage_paths.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_vectors.dart';

// #715 PR 2a (S1-AC12, Lösung 5.6): `root` und Pfadbauer mit geprüften IDs (STD-SEC-07).
// Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`.

const String _b = '0123456789abcdef0123456789abcdef';

/// Ungültige IDs (AC-062): 31 und 33 Zeichen, Großbuchstabe, `g`, Pfadsprung.
const List<(String, String)> _badIds = <(String, String)>[
  ('31 Zeichen', '0123456789abcdef0123456789abcde'),
  ('33 Zeichen', '0123456789abcdef0123456789abcdef0'),
  ('mit Großbuchstabe', '0123456789ABCDEF0123456789abcdef'),
  ('mit g', '0123456789abcdeg0123456789abcdef'),
  ('../x', '../x'),
];

/// Ungültige Formen von `root` (AC-061).
final List<String> _badRoots = <String>[
  'A/B/C/D/E',
  '',
  '/FamilyNexus',
  'FamilyNexus/',
  '..',
  'a/../b',
  '.',
  r'a\b',
  '%2e%2e',
  'a b',
  'ä',
  'a' * 65,
  '-a',
  'a//b',
];

/// `ArgumentError`, dessen Textdarstellung den abgelehnten Wert [value] nicht nennt (Meldung ohne Wert, STD-SEC-04).
/// Werte unter 4 Zeichen (`""`, `.`, `..`, `ä`, `-a`, `a b`, `a\b`) prüft der Test nicht als Teilzeichenkette: Sie
/// können in jeder festen Meldung vorkommen, ein Treffer belegte nichts.
Matcher _argumentErrorWithout(String value) => throwsA(
      isA<ArgumentError>().having(
        (e) => e.toString(),
        'toString()',
        value.length < 4 ? anything : isNot(contains(value)),
      ),
    );

void main() {
  final paths = StoragePaths(root: 'FamilyNexus', familyId: vFamily);
  const fam = 'FamilyNexus/$vFamily';

  group('AC-061 S1-AC12: root', () {
    test('AC-061 S1-AC12: gültig sind FamilyNexus, A/B/C/D und ein Segment mit 64 Zeichen', () {
      for (final root in <String>['FamilyNexus', 'A/B/C/D', 'a' * 64, 'a.b_c-d/E9']) {
        expect(StoragePaths.isValidRoot(root), isTrue, reason: 'abgelehnt: $root');
      }
    });

    for (final root in _badRoots) {
      test('AC-061 S1-AC12: ungültig ist „${root.length > 20 ? '${root.length} Zeichen' : root}“', () {
        expect(StoragePaths.isValidRoot(root), isFalse);
      });
    }
  });

  group('AC-062 S1-AC12: Pfadbauer Zeichen für Zeichen', () {
    test('AC-062 S1-AC12: Dateipfade gemeinsam, privat und Anhänge', () {
      expect(paths.sharedManifest, '$fam/shared/manifest.fnx');
      expect(paths.sharedBlob(_b), '$fam/shared/blobs/$_b.fnx');
      expect(paths.privateManifest(vPerson), '$fam/private/$vPerson/manifest.fnx');
      expect(paths.privateBlob(vPerson, _b), '$fam/private/$vPerson/blobs/$_b.fnx');
      expect(paths.attachment(vPerson, _b), '$fam/attachments/$vPerson/$_b.fnx');
    });

    test('AC-062 S1-AC12: Ordnerpfade für makeDirectory', () {
      expect(paths.familyDir, fam);
      expect(paths.sharedDir, '$fam/shared');
      expect(paths.sharedBlobsDir, '$fam/shared/blobs');
      expect(paths.privateRootDir, '$fam/private');
      expect(paths.privateDir(vPerson), '$fam/private/$vPerson');
      expect(paths.privateBlobsDir(vPerson), '$fam/private/$vPerson/blobs');
      expect(paths.attachmentsRootDir, '$fam/attachments');
      expect(paths.attachmentsDir(vPerson), '$fam/attachments/$vPerson');
    });

    test('AC-062 S1-AC12: mit root A/B/C/D beginnt jeder Pfad mit A/B/C/D/<fid>/', () {
      final deep = StoragePaths(root: 'A/B/C/D', familyId: vFamily);
      const prefix = 'A/B/C/D/$vFamily';
      expect(deep.familyDir, prefix);
      for (final p in <String>[
        deep.sharedManifest,
        deep.sharedBlob(_b),
        deep.privateManifest(vPerson),
        deep.privateBlob(vPerson, _b),
        deep.attachment(vPerson, _b),
        deep.sharedDir,
        deep.sharedBlobsDir,
        deep.privateRootDir,
        deep.privateDir(vPerson),
        deep.privateBlobsDir(vPerson),
        deep.attachmentsRootDir,
        deep.attachmentsDir(vPerson),
      ]) {
        expect(p, startsWith('$prefix/'));
      }
    });

    for (final (label, bad) in _badIds) {
      test('AC-062 S1-AC12: jeder Bauer mit ID-Parameter wirft ArgumentError bei einer ID $label, Meldung ohne den Wert', () {
        final builders = <String, String Function()>{
          'sharedBlob': () => paths.sharedBlob(bad),
          'privateManifest': () => paths.privateManifest(bad),
          'privateBlob (Person)': () => paths.privateBlob(bad, _b),
          'privateBlob (Blob)': () => paths.privateBlob(vPerson, bad),
          'attachment (Person)': () => paths.attachment(bad, _b),
          'attachment (Blob)': () => paths.attachment(vPerson, bad),
          'privateDir': () => paths.privateDir(bad),
          'privateBlobsDir': () => paths.privateBlobsDir(bad),
          'attachmentsDir': () => paths.attachmentsDir(bad),
        };
        builders.forEach((name, build) {
          expect(build, _argumentErrorWithout(bad), reason: '$name nahm „$bad“ an oder nennt den Wert');
        });
      });
    }

    test('AC-062 S1-AC12: ungültiges root (alle Formen aus AC-061) ergibt ArgumentError ohne den Wert, kein StoragePaths', () {
      for (final root in _badRoots) {
        expect(
          () => StoragePaths(root: root, familyId: vFamily),
          _argumentErrorWithout(root),
          reason: 'root „$root“ angenommen oder in der Meldung',
        );
      }
    });

    test('AC-062 S1-AC12: ungültige Familien-ID (31, 33 Zeichen, Großbuchstabe, g, ../x) ergibt ArgumentError ohne den Wert', () {
      for (final (label, bad) in _badIds) {
        expect(
          () => StoragePaths(root: 'FamilyNexus', familyId: bad),
          _argumentErrorWithout(bad),
          reason: 'Familien-ID $label angenommen oder in der Meldung',
        );
      }
    });
  });

  // Kein Abnahmekriterium, sondern Bequemlichkeit des Entwurfs (Pfad je Bereich, Standard-root); darum ohne
  // AC-Kennung im Namen.
  group('Entwurf: Pfade je Bereich und Standard-root', () {
    test('Entwurf: manifestFor und blobFor liefern dieselben Pfade wie die Einzelbauer; Standard-root FamilyNexus', () {
      final private = PrivateArea(vPerson);
      expect(paths.manifestFor(const SharedArea()), paths.sharedManifest);
      expect(paths.manifestFor(private), paths.privateManifest(vPerson));
      expect(paths.blobFor(const SharedArea(), _b), paths.sharedBlob(_b));
      expect(paths.blobFor(private, _b), paths.privateBlob(vPerson, _b));
      expect(paths.blobFor(AttachmentArea(vPerson), _b), paths.attachment(vPerson, _b));
      expect(() => paths.blobFor(const SharedArea(), '../x'), _argumentErrorWithout('../x'));
      final byDefault = StoragePaths(familyId: vFamily);
      expect(byDefault.root, StoragePaths.defaultRoot);
      expect(StoragePaths.defaultRoot, 'FamilyNexus');
      expect(byDefault.familyId, vFamily);
      expect(byDefault.sharedManifest, paths.sharedManifest);
    });
  });
}

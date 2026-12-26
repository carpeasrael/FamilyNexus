import 'package:family_nexus/domain/storage/manifest_codec.dart';
import 'package:family_nexus/domain/storage/manifest_ops.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:family_nexus/domain/storage/storage_format_v1.dart';
import 'package:family_nexus/domain/storage/storage_item.dart';
import 'package:family_nexus/domain/storage/storage_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_items.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 PR 2a (S1-AC2 rein, Lösung 4.6, K-7, K-8; dazu der Domänenteil von 4.7 Punkt 9): `ManifestOps.apply(Basis,
// ops, WriteContext)` mit `now` = 1 765 000 000 000 und Standard-`WriteRules`, sofern nicht anders genannt. Jede
// Operation prüft zuerst `canWriteArea`, dann die Spalte „Prüfungen“ der Tabelle 4.6 in dieser Reihenfolge; `apply`
// wirft bei keinem Formverstoß der Eingaben. Den Einbau in den Writer (genau ein PUT) prüft PR 2b.
// Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`. Fälle mit 10 000 Einträgen bzw. Ordnern haben ein
// höheres `timeout` (D-5), gleiche Erwartungen.

final PrivateArea _private = PrivateArea(vPerson);

const String _x = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String _blobA = 'a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1';
const String _blobB = 'b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2';

/// Langläufer mit 10 000 Einträgen (D-5): gleiche Erwartungen, höheres `timeout` für die Browserläufe.
const Timeout _long = Timeout(Duration(minutes: 5));

/// Kontext ohne Schreibrecht: `@mod:x` im privaten Bereich von `@kid:x`.
WriteContext _modInKidArea() => writeCtx(area: _private, actor: mod, moderator: true, areaOwner: kid);

ManifestApplyResult _apply(List<StorageItem> entries, List<ManifestOp> ops, [WriteContext? ctx]) {
  final c = ctx ?? writeCtx();
  return ManifestOps.apply(manifestOf(entries, area: c.area), ops, c);
}

List<StorageOpResult> _results(List<StorageItem> entries, List<ManifestOp> ops, [WriteContext? ctx]) =>
    _apply(entries, ops, ctx).results;

StorageOpResult _one(List<StorageItem> entries, ManifestOp op, [WriteContext? ctx]) => _results(entries, <ManifestOp>[op], ctx).single;

StorageItem _entry(ManifestApplyResult r, String id) => r.manifest.entries.singleWhere((e) => e.id == id);

/// Neue Datei `a.pdf` mit passenden Feldern.
CreateFile _file({
  String id = _x,
  String parent = '',
  String name = 'a.pdf',
  String mime = 'application/pdf',
  int size = 100,
  int? enc,
  String blob = _blobA,
  String? key,
  String? sha256,
}) =>
    CreateFile(
      id: id,
      parent: parent,
      name: name,
      mime: mime,
      size: size,
      enc: enc ?? encFor(size),
      blob: blob,
      key: key ?? keyB64(7),
      sha256: sha256 ?? shaHex(7),
    );

CreateFolder _folder({String id = _x, String parent = '', String name = 'Fotos'}) =>
    CreateFolder(id: id, parent: parent, name: name);

/// Neuer Inhalt für `replace` von [id] mit erwartetem Blob [expected].
Replace _replace({
  String id = _x,
  String expected = _blobA,
  String blob = _blobB,
  String mime = 'application/pdf',
  int size = 200,
  int? enc,
  String? key,
  String? sha256,
}) =>
    Replace(
      id: id,
      expectedBlob: expected,
      blob: blob,
      key: key ?? keyB64(8),
      sha256: sha256 ?? shaHex(8),
      size: size,
      enc: enc ?? encFor(size),
      mime: mime,
    );

/// Vorhandene Datei X (`a.pdf`, Blob A) von `@mem:x`, wie mit [_file] angelegt.
StorageItem _existingX({String owner = mem, String parent = ''}) => fileItem(
      id: _x,
      parent: parent,
      blob: _blobA,
      key: keyB64(7),
      sha256: shaHex(7),
      owner: owner,
      created: tOld,
      ts: tOld,
    );

/// MIME-Typ von `docx` aus `StorageTypesV1`.
const String _docxMime = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

/// Verschärfte Typregel (4.7 Punkt 9): `docx` ist nicht mehr erlaubt (`null`), sonst wie v1.
String? _typeWithoutDocx(String fileName) =>
    fileName.toLowerCase().endsWith('.docx') ? null : StorageTypesV1.mimeForName(fileName);

/// [n] Einträge (Hälfte Löschmarken), IDs ab 0x70000000.
List<StorageItem> _many(int n) => <StorageItem>[
      for (var i = 0; i < n; i++)
        i.isEven ? fileItem(id: hexId(0x70000000 + i)) : fileMark(id: hexId(0x70000000 + i), blob: hexId(0x71000000 + i)),
    ];

void main() {
  group('AC-047 S1-AC2: create, Prüfungen in der Reihenfolge der Tabelle 4.6', () {
    test('AC-047 S1-AC2 (1): ohne Schreibrecht denied, auch bei sonst ungültigen Eingaben', () {
      final invalid = <ManifestOp>[
        _file(name: ''),
        _file(size: -1, enc: 44),
        _file(parent: 'x'),
        _folder(name: '..'),
      ];
      for (final op in <ManifestOp>[_file(), _folder(), ...invalid]) {
        expect(_one(const <StorageItem>[], op, _modInKidArea()), StorageOpResult.denied);
        expect(_one(const <StorageItem>[], op, writeCtx(joined: false)), StorageOpResult.denied);
        expect(_one(const <StorageItem>[], op, writeCtx(area: _private, actor: kid)), StorageOpResult.denied,
            reason: 'areaOwner null');
      }
    });

    test('AC-047 S1-AC2 (1): Person im eigenen privaten Bereich darf anlegen', () {
      expect(_one(const <StorageItem>[], _file(), writeCtx(area: _private, actor: kid, areaOwner: kid)), StorageOpResult.ok);
    });

    test('AC-047 S1-AC2 (2): gleiche id lebend, owner == actor, gleiche Felder → alreadyDone, auch bei anderem created/ts', () {
      expect(_one(<StorageItem>[_existingX()], _file()), StorageOpResult.alreadyDone);
      final folder = dirItem(id: _x, name: 'Fotos', created: tOld, ts: tOld + 5);
      expect(_one(<StorageItem>[folder], _folder()), StorageOpResult.alreadyDone);
    });

    final existsCases = <String, (List<StorageItem>, ManifestOp)>{
      'kind': (<StorageItem>[dirItem(id: _x, name: 'a.pdf')], _file()),
      'parent': (<StorageItem>[dirItem(id: hexId(0x99)), _existingX(parent: hexId(0x99))], _file()),
      'name': (<StorageItem>[_existingX()], _file(name: 'b.pdf')),
      'blob': (<StorageItem>[_existingX()], _file(blob: _blobB)),
      'key': (<StorageItem>[_existingX()], _file(key: keyB64(9))),
      'sha256': (<StorageItem>[_existingX()], _file(sha256: shaHex(9))),
      'owner ≠ actor': (<StorageItem>[_existingX(owner: mod)], _file()),
      'Löschmarke mit dieser id': (<StorageItem>[fileMark(id: _x, blob: _blobA)], _file()),
    };
    existsCases.forEach((label, c) {
      test('AC-047 S1-AC2 (2): vorhandene id mit Abweichung in $label → exists', () {
        expect(_one(c.$1, c.$2), StorageOpResult.exists);
      });
    });

    final notFoundParents = <String, (List<StorageItem>, String)>{
      'Elternteil fehlt': (const <StorageItem>[], hexId(0x99)),
      'Elternteil gelöscht': (<StorageItem>[dirMark(id: hexId(0x99))], hexId(0x99)),
      'Elternteil ist eine Datei': (<StorageItem>[fileItem(id: hexId(0x99), name: 'b.pdf')], hexId(0x99)),
      'parent mit 31 Zeichen': (const <StorageItem>[], hexId(0x99).substring(1)),
      'parent mit Großbuchstaben': (<StorageItem>[dirItem(id: hexId(0xab))], hexId(0xab).toUpperCase()),
    };
    notFoundParents.forEach((label, c) {
      test('AC-047 S1-AC2 (3): $label → notFound', () {
        expect(_one(c.$1, _file(parent: c.$2)), StorageOpResult.notFound);
        expect(_one(c.$1, _folder(parent: c.$2)), StorageOpResult.notFound);
      });
    });

    for (final n in <int>[2, 17, 18]) {
      test('AC-047 S1-AC2 (3): Elternteil ist ein Ordner eines Zyklus aus $n Ordnern → notFound (K-8)', () {
        final cycle = folderCycle(n);
        expect(_one(cycle, _file(parent: cycle.last.id)), StorageOpResult.notFound);
      });
    }

    test('AC-047 S1-AC2 (3): Elternteil ist der unterste Ordner einer Kette aus 20 mit gelöschtem obersten Elternteil → notFound', () {
      final top = dirMark(id: hexId(0xdead));
      final entries = <StorageItem>[top, ...folderChain(20, firstParent: top.id)];
      expect(_one(entries, _file(parent: chainId(20))), StorageOpResult.notFound);
    });

    test('AC-047 S1-AC2 (4): Elternteil D15 → ok (Tiefe 16), D16 → invalid:depth', () {
      final chain = folderChain(16);
      expect(_one(chain, _file(parent: chainId(15))), StorageOpResult.ok);
      expect(_one(chain, _file(parent: chainId(16))), StorageOpResult.invalidDepth);
      expect(_one(chain, _folder(parent: chainId(16))), StorageOpResult.invalidDepth);
    });

    test('AC-047 S1-AC2 (4): Elternteil D10 000 einer Kette aus 10 000 Ordnern → invalid:depth (ohne Obergrenze)', () {
      expect(_one(folderChain(10000), _file(parent: chainId(10000))), StorageOpResult.invalidDepth);
    }, timeout: _long);

    final badNames = <String, String>{
      'leer': '',
      "'..'": '..',
      "' a.pdf' (kein Fixpunkt)": ' a.pdf',
      '101 UTF-16-Einheiten (normalizeV1 kürzt)': '${'a' * 97}.pdf',
      'mit U+200B': 'a${String.fromCharCode(0x200B)}b.pdf',
    };
    badNames.forEach((label, name) {
      test('AC-047 S1-AC2 (5): Name $label → invalid:name, nicht still normalisiert', () {
        expect(_one(const <StorageItem>[], _file(name: name)), StorageOpResult.invalidName);
      });
    });

    test('AC-047 S1-AC2 (5): Namensregeln gelten auch für Ordner', () {
      expect(_one(const <StorageItem>[], _folder(name: ' a')), StorageOpResult.invalidName);
      expect(_one(const <StorageItem>[], _folder(name: '')), StorageOpResult.invalidName);
    });

    final badTypes = <String, CreateFile>{
      'a.exe': _file(name: 'a.exe', mime: 'application/pdf'),
      'a.pdf mit image/png': _file(mime: 'image/png'),
      'a.pdf mit Application/PDF': _file(mime: 'Application/PDF'),
    };
    badTypes.forEach((label, op) {
      test('AC-047 S1-AC2 (6): Datei $label → invalid:type', () {
        expect(_one(const <StorageItem>[], op), StorageOpResult.invalidType);
      });
    });

    test('AC-047 S1-AC2 (6): für Ordner gibt es keine Typprüfung (Ordner „a.exe“ → ok)', () {
      expect(_one(const <StorageItem>[], _folder(name: 'a.exe')), StorageOpResult.ok);
    });

    test('AC-047 S1-AC2 (7): enc ≠ sealedLength → invalid:enc', () {
      expect(_one(const <StorageItem>[], _file(enc: encFor(100) + 1)), StorageOpResult.invalidEnc);
      expect(_one(const <StorageItem>[], _file(enc: encFor(100) - 1)), StorageOpResult.invalidEnc);
    });

    test('AC-047 S1-AC2 (7, K-7): size −1 und 1 099 511 627 777 → invalid:enc ohne Ausnahme', () {
      expect(() => _one(const <StorageItem>[], _file(size: -1, enc: 44)), returnsNormally);
      expect(_one(const <StorageItem>[], _file(size: -1, enc: 44)), StorageOpResult.invalidEnc);
      expect(_one(const <StorageItem>[], _file(size: 1099511627777, enc: 1099780063277)), StorageOpResult.invalidEnc);
    });

    test('AC-047 S1-AC2 (7): size 1 099 511 627 776 mit passendem enc → ok', () {
      expect(_one(const <StorageItem>[], _file(size: 1099511627776)), StorageOpResult.ok);
    });

    test('AC-047 S1-AC2 (8): 10 000 Einträge, Löschmarken mitgezählt → limit:entries; 9 999 → ok', () {
      expect(_one(_many(10000), _file()), StorageOpResult.limitEntries);
      expect(_one(_many(10000), _folder()), StorageOpResult.limitEntries);
      expect(_one(_many(9999), _file()), StorageOpResult.ok);
    }, timeout: _long);

    group('AC-047 S1-AC2: Reihenfolge bei genau zwei Verstößen', () {
      test('AC-047 S1-AC2: exists vor notFound', () {
        expect(_one(<StorageItem>[_existingX()], _file(parent: hexId(0x99))), StorageOpResult.exists);
      });
      test('AC-047 S1-AC2: exists vor invalid:name', () {
        expect(_one(<StorageItem>[_existingX()], _file(name: ' a.pdf')), StorageOpResult.exists);
      });
      test('AC-047 S1-AC2: notFound vor invalid:name', () {
        expect(_one(const <StorageItem>[], _file(parent: hexId(0x99), name: ' a.pdf')), StorageOpResult.notFound);
      });
      test('AC-047 S1-AC2: invalid:depth vor invalid:name', () {
        expect(_one(folderChain(16), _file(parent: chainId(16), name: ' a.pdf')), StorageOpResult.invalidDepth);
      });
      test('AC-047 S1-AC2: invalid:name vor invalid:type', () {
        expect(_one(const <StorageItem>[], _file(name: ' a.pdf', mime: 'image/png')), StorageOpResult.invalidName);
      });
      test('AC-047 S1-AC2: invalid:type vor invalid:enc', () {
        expect(_one(const <StorageItem>[], _file(mime: 'image/png', enc: 1)), StorageOpResult.invalidType);
      });
      test('AC-047 S1-AC2: invalid:enc vor limit:entries', () {
        expect(_one(_many(10000), _file(enc: 1)), StorageOpResult.invalidEnc);
      }, timeout: _long);
    });

    test('AC-047 S1-AC2: Wirkung von ok: owner = by = actor, v 1, created = ts = now, del false, Felder unverändert', () {
      final r = _apply(const <StorageItem>[], <ManifestOp>[_file(size: 4294967296)]);
      expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
      final e = _entry(r, _x);
      expect(e.kind, StorageKind.file);
      expect(e.owner, mem);
      expect(e.by, mem);
      expect(e.v, 1);
      expect(e.created, tNow);
      expect(e.ts, tNow);
      expect(e.del, isFalse);
      expect(e.parent, '');
      expect(e.name, 'a.pdf');
      expect(e.mime, 'application/pdf');
      expect(e.size, 4294967296);
      expect(e.enc, 4296015900);
      expect(e.blob, _blobA);
      expect(e.key, keyB64(7));
      expect(e.sha256, shaHex(7));
    });

    test('AC-047 S1-AC2: Wirkung von ok bei einem Ordner: Feldsatz ohne Dateifelder', () {
      final r = _apply(const <StorageItem>[], <ManifestOp>[_folder(name: 'Fotos')]);
      final e = _entry(r, _x);
      expect(e.kind, StorageKind.dir);
      expect(e.name, 'Fotos');
      expect(<Object?>[e.mime, e.size, e.enc, e.blob, e.key, e.sha256], everyElement(isNull));
      expect(e.owner, mem);
      expect(e.created, tNow);
    });

    test('AC-047 S1-AC2 (K-7): create mit blob aus 33 Zeichen bzw. actor @x wirft nicht; Ergebnis nach der Tabelle', () {
      expect(() => _one(const <StorageItem>[], _file(blob: '${_blobA}0')), returnsNormally);
      expect(_one(const <StorageItem>[], _file(blob: '${_blobA}0')), StorageOpResult.ok);
      expect(() => _one(const <StorageItem>[], _folder(), writeCtx(actor: '@x')), returnsNormally);
      expect(_one(const <StorageItem>[], _folder(), writeCtx(actor: '@x')), StorageOpResult.ok);
    });

    test('AC-047 S1-AC2 (K-7): now außerhalb 2000 bis 2100 prüft apply nicht und wirft nicht; Ergebnis nach der Tabelle', () {
      expect(() => _one(const <StorageItem>[], _file(), writeCtx(now: 0)), returnsNormally);
      expect(_one(const <StorageItem>[], _file(), writeCtx(now: 0)), StorageOpResult.ok);
    });
  });

  group('AC-048 S1-AC2: rename', () {
    test('AC-048 S1-AC2: ohne Schreibrecht denied', () {
      expect(_one(<StorageItem>[_existingX(owner: kid)], const Rename(id: _x, name: 'b.pdf'), _modInKidArea()), StorageOpResult.denied);
      expect(_one(<StorageItem>[_existingX()], const Rename(id: _x, name: 'b.pdf'), writeCtx(joined: false)), StorageOpResult.denied);
    });

    test('AC-048 S1-AC2: id fehlt, ist eine Löschmarke oder nicht 32 hex → notFound', () {
      expect(_one(const <StorageItem>[], const Rename(id: _x, name: 'b.pdf')), StorageOpResult.notFound);
      expect(_one(<StorageItem>[fileMark(id: _x, blob: _blobA)], const Rename(id: _x, name: 'b.pdf')), StorageOpResult.notFound);
      expect(_one(<StorageItem>[_existingX()], Rename(id: _x.substring(1), name: 'b.pdf')), StorageOpResult.notFound);
    });

    test('AC-048 S1-AC2: gleicher Name → alreadyDone', () {
      expect(_one(<StorageItem>[_existingX()], const Rename(id: _x, name: 'a.pdf')), StorageOpResult.alreadyDone);
    });

    test('AC-048 S1-AC2: canRenameStorageItem nein → denied (Mitglied, fremder Eintrag im gemeinsamen Bereich)', () {
      expect(_one(<StorageItem>[_existingX(owner: mod)], const Rename(id: _x, name: 'b.pdf')), StorageOpResult.denied);
      expect(
        _one(<StorageItem>[_existingX(owner: mem)], const Rename(id: _x, name: 'b.pdf'), writeCtx(actor: mod, moderator: true)),
        StorageOpResult.ok,
        reason: 'Moderator benennt fremd um',
      );
    });

    final badNames = <String, String>{
      'leer': '',
      "'..'": '..',
      "' b.pdf' (kein Fixpunkt)": ' b.pdf',
      '101 UTF-16-Einheiten': '${'b' * 97}.pdf',
    };
    badNames.forEach((label, name) {
      test('AC-048 S1-AC2: Name $label → invalid:name', () {
        expect(_one(<StorageItem>[_existingX()], Rename(id: _x, name: name)), StorageOpResult.invalidName);
      });
    });

    test('AC-048 S1-AC2: Datei a.pdf (application/pdf) nach a.png → invalid:type', () {
      expect(_one(<StorageItem>[_existingX()], const Rename(id: _x, name: 'a.png')), StorageOpResult.invalidType);
    });

    test('AC-048 S1-AC2: Ordner Fotos nach Urlaub.jpg → ok (keine Typprüfung für Ordner); Namensregeln gelten', () {
      final folder = dirItem(id: _x, name: 'Fotos');
      expect(_one(<StorageItem>[folder], const Rename(id: _x, name: 'Urlaub.jpg')), StorageOpResult.ok);
      expect(_one(<StorageItem>[folder], const Rename(id: _x, name: ' Urlaub')), StorageOpResult.invalidName);
    });

    test('AC-048 S1-AC2: Wirkung von ok: name neu, v + 1, by = actor, ts = now; owner, created, blob, key, sha256 bleiben', () {
      final before = fileItem(id: _x, blob: _blobA, key: keyB64(7), sha256: shaHex(7), owner: mem, by: mod, v: 4);
      final r = _apply(<StorageItem>[before], const <ManifestOp>[Rename(id: _x, name: 'b.pdf')], writeCtx(actor: mod, moderator: true));
      expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
      final e = _entry(r, _x);
      expect(e.name, 'b.pdf');
      expect(e.v, 5);
      expect(e.by, mod);
      expect(e.ts, tNow);
      expect(e.owner, mem);
      expect(e.created, before.created);
      expect(e.blob, _blobA);
      expect(e.key, keyB64(7));
      expect(e.sha256, shaHex(7));
      expect(e.mime, before.mime);
      expect(e.size, before.size);
    });

    test('AC-048 S1-AC2: Person benennt im eigenen privaten Bereich einen Eintrag mit fremdem owner um → ok', () {
      final ctx = writeCtx(area: _private, actor: kid, areaOwner: kid);
      expect(_one(<StorageItem>[_existingX(owner: mod)], const Rename(id: _x, name: 'b.pdf'), ctx), StorageOpResult.ok);
    });

    // Reihenfolge AC-048: denied (canWriteArea) → notFound → alreadyDone → denied (canRenameStorageItem) →
    // invalid:name → invalid:type. Je Paar benachbarter Schritte ein Fall mit genau zwei Verstößen. „notFound vor
    // alreadyDone“ ist nicht darstellbar: Eine Löschmarke hat keinen Namen, ein fehlender Eintrag auch nicht.
    group('AC-048 S1-AC2: Reihenfolge bei genau zwei Verstößen', () {
      test('AC-048 S1-AC2: denied (Schreibrecht) vor notFound', () {
        expect(_one(const <StorageItem>[], const Rename(id: _x, name: 'b.pdf'), writeCtx(joined: false)), StorageOpResult.denied);
      });
      test('AC-048 S1-AC2: alreadyDone vor denied (canRenameStorageItem)', () {
        // Mitglied, fremder Eintrag im gemeinsamen Bereich, gleicher Name.
        expect(_one(<StorageItem>[_existingX(owner: mod)], const Rename(id: _x, name: 'a.pdf')), StorageOpResult.alreadyDone);
      });
      test('AC-048 S1-AC2: denied (canRenameStorageItem) vor invalid:name', () {
        expect(_one(<StorageItem>[_existingX(owner: mod)], const Rename(id: _x, name: ' b.pdf')), StorageOpResult.denied);
      });
      test('AC-048 S1-AC2: invalid:name vor invalid:type', () {
        // ' a.png' ist kein Fixpunkt und hätte als Datei a.pdf (application/pdf) den falschen Typ.
        expect(_one(<StorageItem>[_existingX()], const Rename(id: _x, name: ' a.png')), StorageOpResult.invalidName);
      });
    });
  });

  group('AC-049 S1-AC2: replace(id, expectedBlob, …)', () {
    test('AC-049 S1-AC2: ohne Schreibrecht denied', () {
      expect(_one(<StorageItem>[_existingX(owner: kid)], _replace(), _modInKidArea()), StorageOpResult.denied);
      expect(_one(<StorageItem>[_existingX()], _replace(), writeCtx(joined: false)), StorageOpResult.denied);
    });

    test('AC-049 S1-AC2: id fehlt, Löschmarke, nicht 32 hex → notFound', () {
      expect(_one(const <StorageItem>[], _replace()), StorageOpResult.notFound);
      expect(_one(<StorageItem>[fileMark(id: _x, blob: _blobA)], _replace()), StorageOpResult.notFound);
      expect(_one(<StorageItem>[_existingX()], _replace(id: '${_x}0')), StorageOpResult.notFound);
    });

    test('AC-049 S1-AC2 (Q-01 d): replace auf einen Ordner → notFound', () {
      expect(_one(<StorageItem>[dirItem(id: _x, name: 'Fotos')], _replace()), StorageOpResult.notFound);
    });

    test('AC-049 S1-AC2: aktuelles blob gleich dem neuen blob → alreadyDone', () {
      expect(_one(<StorageItem>[_existingX()], _replace(blob: _blobA)), StorageOpResult.alreadyDone);
    });

    test('AC-049 S1-AC2: canReplaceStorageItem nein → denied (Moderator ersetzt fremd im gemeinsamen Bereich)', () {
      expect(_one(<StorageItem>[_existingX(owner: mem)], _replace(), writeCtx(actor: mod, moderator: true)), StorageOpResult.denied);
      expect(_one(<StorageItem>[_existingX(owner: mod)], _replace()), StorageOpResult.denied);
    });

    test('AC-049 S1-AC2: aktuelles blob ≠ expectedBlob → conflict, auch bei expectedBlob nicht 32 hex', () {
      expect(_one(<StorageItem>[_existingX()], _replace(expected: hexId(0x5))), StorageOpResult.conflict);
      expect(_one(<StorageItem>[_existingX()], _replace(expected: 'x')), StorageOpResult.conflict);
    });

    // Die Löschfunktion nach `conflict` (Uploader, PR 2b) prüft keine Rechte selbst; sie beruht darauf, dass `apply`
    // beim `Replace` `conflict` erst nach bestandener Rechteprüfung vergibt (Reihenfolge der Tabelle 4.6). Die übrigen
    // denied-Fälle nutzen das passende `expectedBlob` und decken diese Reihenfolge nicht ab.
    test('AC-049 S1-AC2: Reihenfolge denied vor conflict (Grundlage der Löschfunktion nach conflict)', () {
      const stale = 'c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3'; // veraltet: ≠ Blob A (aktuell) und ≠ Blob B (neu)
      final staleReplace = _replace(expected: stale);
      // Gegenprobe: Mit Schreib- und Ersetzungsrecht ergibt das veraltete expectedBlob conflict.
      expect(_one(<StorageItem>[_existingX()], staleReplace), StorageOpResult.conflict);
      // (a) ohne Schreibrecht im Bereich
      expect(_one(<StorageItem>[_existingX(owner: kid)], staleReplace, _modInKidArea()), StorageOpResult.denied,
          reason: 'Moderator im privaten Bereich eines Kindes');
      expect(_one(<StorageItem>[_existingX()], staleReplace, writeCtx(joined: false)), StorageOpResult.denied,
          reason: 'nicht beigetretenes Mitglied');
      // (b) mit Schreibrecht, aber ohne canReplaceStorageItem (fremder Besitzer im gemeinsamen Bereich)
      expect(_one(<StorageItem>[_existingX(owner: mod)], staleReplace), StorageOpResult.denied,
          reason: 'Mitglied ersetzt fremden Eintrag');
      expect(_one(<StorageItem>[_existingX(owner: mem)], staleReplace, writeCtx(actor: mod, moderator: true)),
          StorageOpResult.denied,
          reason: 'Moderator ersetzt fremden Eintrag');
    });

    test('AC-049 S1-AC2: neue mime ≠ writeRules.type(name) → invalid:type', () {
      expect(_one(<StorageItem>[_existingX()], _replace(mime: 'image/png')), StorageOpResult.invalidType);
    });

    test('AC-049 S1-AC2 (K-7): size −1 oder 1 099 511 627 777 → invalid:enc ohne Ausnahme; enc falsch → invalid:enc', () {
      expect(() => _one(<StorageItem>[_existingX()], _replace(size: -1, enc: 44)), returnsNormally);
      expect(_one(<StorageItem>[_existingX()], _replace(size: -1, enc: 44)), StorageOpResult.invalidEnc);
      expect(_one(<StorageItem>[_existingX()], _replace(size: 1099511627777, enc: 44)), StorageOpResult.invalidEnc);
      expect(_one(<StorageItem>[_existingX()], _replace(enc: encFor(200) + 1)), StorageOpResult.invalidEnc);
    });

    test('AC-049 S1-AC2: Reihenfolge conflict vor invalid:type, invalid:type vor invalid:enc', () {
      expect(_one(<StorageItem>[_existingX()], _replace(expected: hexId(5), mime: 'image/png')), StorageOpResult.conflict);
      expect(_one(<StorageItem>[_existingX()], _replace(mime: 'image/png', enc: 1)), StorageOpResult.invalidType);
    });

    test('AC-049 S1-AC2: Wirkung von ok: Inhaltsfelder neu, v + 1, by, ts; name, owner, created bleiben', () {
      final before = fileItem(id: _x, blob: _blobA, key: keyB64(7), sha256: shaHex(7), owner: mem, v: 2);
      final r = _apply(<StorageItem>[before], <ManifestOp>[_replace(size: 4294967296)]);
      expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
      final e = _entry(r, _x);
      expect(e.blob, _blobB);
      expect(e.key, keyB64(8));
      expect(e.sha256, shaHex(8));
      expect(e.size, 4294967296);
      expect(e.enc, 4296015900);
      expect(e.mime, 'application/pdf');
      expect(e.v, 3);
      expect(e.by, mem);
      expect(e.ts, tNow);
      expect(e.name, before.name);
      expect(e.owner, mem);
      expect(e.created, before.created);
    });

    test('AC-049 S1-AC2 (K-7): replace mit key aus 42 bzw. sha256 aus 63 Zeichen wirft nicht; Ergebnis nach der Tabelle', () {
      expect(() => _one(<StorageItem>[_existingX()], _replace(key: keyB64(8).substring(1))), returnsNormally);
      expect(_one(<StorageItem>[_existingX()], _replace(key: keyB64(8).substring(1))), StorageOpResult.ok);
      expect(_one(<StorageItem>[_existingX()], _replace(sha256: shaHex(8).substring(1))), StorageOpResult.ok);
    });

    // Reihenfolge AC-049: denied (canWriteArea) → notFound → alreadyDone → denied (canReplaceStorageItem) → conflict →
    // invalid:type → invalid:enc. „denied vor conflict“, „conflict vor invalid:type“ und „invalid:type vor invalid:enc“
    // stehen oben; hier die übrigen Paare mit genau zwei Verstößen.
    group('AC-049 S1-AC2: Reihenfolge bei genau zwei Verstößen', () {
      test('AC-049 S1-AC2: denied (Schreibrecht) vor notFound', () {
        expect(_one(const <StorageItem>[], _replace(), writeCtx(joined: false)), StorageOpResult.denied);
      });
      test('AC-049 S1-AC2: notFound (Löschmarke) vor alreadyDone (blob der Löschmarke = neues blob)', () {
        expect(_one(<StorageItem>[fileMark(id: _x, blob: _blobA)], _replace(blob: _blobA)), StorageOpResult.notFound);
      });
      test('AC-049 S1-AC2: notFound (Ordner) vor denied (canReplaceStorageItem)', () {
        // Mitglied, fremder Ordner im gemeinsamen Bereich. Ein Ordner hat kein `blob` und keinen Dateityp; die
        // späteren Schritte (conflict, invalid:type) liegen nach denied und ändern die Aussage nicht.
        expect(_one(<StorageItem>[dirItem(id: _x, name: 'Fotos', owner: mod)], _replace()), StorageOpResult.notFound);
      });
      test('AC-049 S1-AC2: alreadyDone vor denied (canReplaceStorageItem)', () {
        // Mitglied, fremder Eintrag im gemeinsamen Bereich, aktuelles blob = neues blob.
        expect(_one(<StorageItem>[_existingX(owner: mod)], _replace(blob: _blobA)), StorageOpResult.alreadyDone);
      });
    });
  });

  group('AC-050 S1-AC2: delete', () {
    test('AC-050 S1-AC2: ohne Schreibrecht denied', () {
      expect(_one(<StorageItem>[_existingX(owner: kid)], const Delete(id: _x), _modInKidArea()), StorageOpResult.denied);
      expect(_one(<StorageItem>[_existingX()], const Delete(id: _x), writeCtx(joined: false)), StorageOpResult.denied);
    });

    test('AC-050 S1-AC2: id fehlt oder nicht 32 hex → notFound', () {
      expect(_one(const <StorageItem>[], const Delete(id: _x)), StorageOpResult.notFound);
      expect(_one(<StorageItem>[_existingX()], const Delete(id: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA')), StorageOpResult.notFound);
    });

    test('AC-050 S1-AC2: schon Löschmarke → alreadyDone, auch wenn ein anderer gelöscht hat', () {
      final byOther = fileMark(id: _x, blob: _blobA, owner: mem, by: mod);
      expect(_one(<StorageItem>[byOther], const Delete(id: _x)), StorageOpResult.alreadyDone);
    });

    test('AC-050 S1-AC2: canDeleteStorageItem nein → denied (Mitglied löscht fremd im gemeinsamen Bereich)', () {
      expect(_one(<StorageItem>[_existingX(owner: mod)], const Delete(id: _x)), StorageOpResult.denied);
    });

    test('AC-050 S1-AC2: Ordner mit lebendem Kind → notEmpty; nur Löschmarken als Kinder → ok', () {
      final folder = dirItem(id: _x, name: 'Fotos');
      final child = fileItem(id: hexId(1), parent: _x);
      expect(_one(<StorageItem>[folder, child], const Delete(id: _x)), StorageOpResult.notEmpty);
      final deadChild = fileMark(id: hexId(1), blob: hexId(0x11), parent: _x);
      final deadDir = dirMark(id: hexId(2), parent: _x);
      expect(_one(<StorageItem>[folder, deadChild, deadDir], const Delete(id: _x)), StorageOpResult.ok);
    });

    // Die Prüfung auf lebende Kinder sieht den Stand nach den vorigen Operationen derselben Liste (AC-051: die
    // Operationen wirken nacheinander), in beide Richtungen: ein in der Liste angelegtes Kind sperrt das Löschen, ein
    // in der Liste gelöschtes Kind gibt es frei. Ein Stand nur aus der Basis bestünde keinen der beiden Fälle.
    test('AC-050 S1-AC2: create Ordner X, Datei unter X, delete X in einer Liste → [ok, ok, notEmpty]', () {
      final child = hexId(1);
      final r = _apply(const <StorageItem>[], <ManifestOp>[_folder(), _file(id: child, parent: _x), const Delete(id: _x)]);
      expect(r.results, <StorageOpResult>[StorageOpResult.ok, StorageOpResult.ok, StorageOpResult.notEmpty]);
      expect(_entry(r, _x).del, isFalse, reason: 'X bleibt ein lebender Ordner');
      expect(_entry(r, child).parent, _x, reason: 'die Datei liegt unter X');
      expect(_entry(r, child).del, isFalse);
    });

    test('AC-050 S1-AC2: delete Kind, dann delete Elternordner in einer Liste → [ok, ok]', () {
      final child = hexId(1);
      final base = <StorageItem>[dirItem(id: _x, name: 'Fotos'), fileItem(id: child, parent: _x)];
      final r = _apply(base, <ManifestOp>[Delete(id: child), const Delete(id: _x)]);
      expect(r.results, <StorageOpResult>[StorageOpResult.ok, StorageOpResult.ok]);
      expect(_entry(r, child).del, isTrue);
      expect(_entry(r, _x).del, isTrue);
      // Gegenprobe: in umgekehrter Reihenfolge hat X beim delete noch ein lebendes Kind.
      expect(
        _results(base, <ManifestOp>[const Delete(id: _x), Delete(id: child)]),
        <StorageOpResult>[StorageOpResult.notEmpty, StorageOpResult.ok],
        reason: 'umgekehrte Reihenfolge',
      );
    });

    test('AC-050 S1-AC2: abgelehnte oder wirkungslose Operationen auf ein Kind in derselben Liste ändern notEmpty nicht', () {
      final folder = dirItem(id: _x, name: 'Fotos');
      final c1 = hexId(1);
      final c2 = hexId(2);
      expect(
        _results(const <StorageItem>[], <ManifestOp>[_folder(), _file(id: c1, parent: _x, name: ' a.pdf'), const Delete(id: _x)]),
        <StorageOpResult>[StorageOpResult.ok, StorageOpResult.invalidName, StorageOpResult.ok],
        reason: 'abgelehntes create legt kein Kind an',
      );
      expect(
        _results(<StorageItem>[folder, fileItem(id: c1, parent: _x, owner: mod)], <ManifestOp>[Delete(id: c1), const Delete(id: _x)]),
        <StorageOpResult>[StorageOpResult.denied, StorageOpResult.notEmpty],
        reason: 'abgelehntes delete (fremder Eintrag) lässt das Kind lebend',
      );
      expect(
        _results(
          <StorageItem>[folder, fileItem(id: c1, parent: _x), fileMark(id: c2, blob: hexId(0x22), parent: _x)],
          <ManifestOp>[Delete(id: c2), const Delete(id: _x)],
        ),
        <StorageOpResult>[StorageOpResult.alreadyDone, StorageOpResult.notEmpty],
        reason: 'delete einer vorhandenen Löschmarke ändert die lebenden Kinder nicht',
      );
      expect(
        _results(
          <StorageItem>[folder, fileItem(id: c1, parent: _x), fileItem(id: c2, name: 'b.pdf', parent: _x)],
          <ManifestOp>[Delete(id: c1), Delete(id: c1), const Delete(id: _x)],
        ),
        <StorageOpResult>[StorageOpResult.ok, StorageOpResult.alreadyDone, StorageOpResult.notEmpty],
        reason: 'ein zweites delete desselben Kindes gibt X nicht frei, solange ein weiteres Kind lebt',
      );
    });

    test('AC-050 S1-AC2: Wirkung bei einer Datei: Löschmarke mit Feldsatz aus AC-038, blob bleibt, v + 1, by, ts', () {
      final before = fileItem(id: _x, blob: _blobA, owner: mem, by: mem, v: 3);
      final r = _apply(<StorageItem>[before], const <ManifestOp>[Delete(id: _x)], writeCtx(actor: mod, moderator: true));
      expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
      final e = _entry(r, _x);
      expect(e.del, isTrue);
      expect(e.blob, _blobA);
      expect(<Object?>[e.name, e.mime, e.size, e.enc, e.key, e.sha256], everyElement(isNull));
      expect(e.v, 4);
      expect(e.by, mod);
      expect(e.ts, tNow);
      expect(e.owner, mem);
      expect(e.created, before.created);
      expect(e.parent, before.parent);
    });

    test('AC-050 S1-AC2: Wirkung bei einem Ordner: Löschmarke ohne name und ohne blob', () {
      final r = _apply(<StorageItem>[dirItem(id: _x, name: 'Fotos')], const <ManifestOp>[Delete(id: _x)]);
      final e = _entry(r, _x);
      expect(e.del, isTrue);
      expect(<Object?>[e.name, e.blob, e.mime, e.size, e.enc, e.key, e.sha256], everyElement(isNull));
      expect(e.v, 2);
    });

    test('AC-050 S1-AC2: Ergebnis-Manifest kodiert mit genau dem Feldsatz der Löschmarke', () {
      final r = _apply(<StorageItem>[_existingX()], const <ManifestOp>[Delete(id: _x)]);
      final back = decodeIn(ManifestCodec.encode(r.manifest), headerEpoch: 1);
      expect(fieldsOf(back.entries.single), fieldsOf(_entry(r, _x)));
    });

    // Reihenfolge AC-050: denied (canWriteArea) → notFound → alreadyDone → denied (canDeleteStorageItem) → notEmpty.
    // Je Paar benachbarter Schritte ein Fall mit genau zwei Verstößen. „notFound vor alreadyDone“ ist nicht
    // darstellbar: Eine vorhandene Löschmarke ist gefunden.
    group('AC-050 S1-AC2: Reihenfolge bei genau zwei Verstößen', () {
      test('AC-050 S1-AC2: denied (Schreibrecht) vor notFound', () {
        expect(_one(const <StorageItem>[], const Delete(id: _x), writeCtx(joined: false)), StorageOpResult.denied);
      });
      test('AC-050 S1-AC2: alreadyDone vor denied (canDeleteStorageItem)', () {
        // Mitglied, Löschmarke eines fremden Eintrags im gemeinsamen Bereich.
        final foreignMark = fileMark(id: _x, blob: _blobA, owner: mod, by: mod);
        expect(_one(<StorageItem>[foreignMark], const Delete(id: _x)), StorageOpResult.alreadyDone);
      });
      test('AC-050 S1-AC2: denied (canDeleteStorageItem) vor notEmpty', () {
        // Mitglied, fremder Ordner mit lebendem Kind im gemeinsamen Bereich.
        final folder = dirItem(id: _x, name: 'Fotos', owner: mod);
        final child = fileItem(id: hexId(1), parent: _x);
        expect(_one(<StorageItem>[folder, child], const Delete(id: _x)), StorageOpResult.denied);
      });
    });
  });

  group('AC-051 S1-AC2: apply, Ergebnis je Operation, Kopie, Wiederholbarkeit', () {
    test('AC-051 S1-AC2: genau ein Ergebnis je Operation in der Reihenfolge der Liste', () {
      final r = _results(<StorageItem>[_existingX()], <ManifestOp>[
        const Rename(id: _x, name: 'a.pdf'),
        const Delete(id: 'ffffffffffffffffffffffffffffffff'),
        _folder(id: hexId(3)),
      ]);
      expect(r, <StorageOpResult>[StorageOpResult.alreadyDone, StorageOpResult.notFound, StorageOpResult.ok]);
    });

    test('AC-051 S1-AC2: Operationen wirken nacheinander: Ordner D, dann Datei unter D → [ok, ok]', () {
      final d = hexId(0xd);
      expect(_results(const <StorageItem>[], <ManifestOp>[_folder(id: d), _file(parent: d)]), <StorageOpResult>[StorageOpResult.ok, StorageOpResult.ok]);
    });

    test('AC-051 S1-AC2: eine abgelehnte Operation bricht die übrigen nicht ab → [invalid:name, ok]', () {
      expect(
        _results(const <StorageItem>[], <ManifestOp>[_file(id: hexId(1), name: ' a.pdf'), _file(id: hexId(2))]),
        <StorageOpResult>[StorageOpResult.invalidName, StorageOpResult.ok],
      );
    });

    test('AC-051 S1-AC2: die übergebene Basis ist danach unverändert', () {
      final base = manifestOf(<StorageItem>[_existingX(), dirItem(id: hexId(5))]);
      final before = base.entries.map(fieldsOf).toList();
      final r = ManifestOps.apply(base, <ManifestOp>[
        const Rename(id: _x, name: 'b.pdf'),
        _replace(expected: _blobA),
        const Delete(id: '00000000000000000000000000000005'),
        _file(id: hexId(9), blob: hexId(0x99)),
      ], writeCtx());
      expect(r.results.where((x) => x == StorageOpResult.ok), isNotEmpty);
      expect(base.entries.map(fieldsOf).toList(), before);
      expect(base.rev, 5);
      expect(base.entries, hasLength(2));
    });

    test('AC-051 S1-AC2: keine Operation ok → „nichts geändert“', () {
      expect(_apply(<StorageItem>[_existingX()], const <ManifestOp>[Rename(id: _x, name: 'a.pdf')]).hasChanges, isFalse);
      expect(_apply(const <StorageItem>[], const <ManifestOp>[]).hasChanges, isFalse);
      expect(_apply(const <StorageItem>[], <ManifestOp>[_file()]).hasChanges, isTrue);
    });

    test('AC-051 S1-AC2: Wiederholbarkeit: create, rename, replace, delete auf vier ids, erneut angewendet je alreadyDone', () {
      final entries = <StorageItem>[
        fileItem(id: hexId(2), name: 'r.pdf'),
        fileItem(id: hexId(3), blob: _blobA),
        fileItem(id: hexId(4), name: 'd.pdf'),
      ];
      final ops = <ManifestOp>[
        _file(id: hexId(1), blob: hexId(0x11)),
        Rename(id: hexId(2), name: 'neu.pdf'),
        _replace(id: hexId(3)),
        Delete(id: hexId(4)),
      ];
      final first = ManifestOps.apply(manifestOf(entries), ops, writeCtx());
      expect(first.results, everyElement(StorageOpResult.ok));
      final second = ManifestOps.apply(first.manifest, ops, writeCtx());
      expect(second.results, List<StorageOpResult>.filled(4, StorageOpResult.alreadyDone));
      expect(second.hasChanges, isFalse);
    });

    test('AC-051 S1-AC2: Grenze der Wiederholbarkeit: [create X, delete X] → [ok, ok], erneut → [exists, alreadyDone]', () {
      final ops = <ManifestOp>[_file(), const Delete(id: _x)];
      final first = ManifestOps.apply(manifestOf(const <StorageItem>[]), ops, writeCtx());
      expect(first.results, <StorageOpResult>[StorageOpResult.ok, StorageOpResult.ok]);
      final second = ManifestOps.apply(first.manifest, ops, writeCtx());
      expect(second.results, <StorageOpResult>[StorageOpResult.exists, StorageOpResult.alreadyDone]);
    });
  });

  group('AC-046 S1-AC8: verschärfte Schreibregeln sperren keinen Bereich (4.7 Punkt 9, Domänenteil)', () {
    final docx1 = fileItem(id: hexId(0x61), name: 'Brief.docx', mime: _docxMime, blob: hexId(0x71));
    final docx2 = fileItem(id: hexId(0x62), name: 'Bericht.docx', mime: _docxMime, blob: hexId(0x72));
    final pdf = fileItem(id: hexId(0x63), name: 'Zeugnis.pdf', blob: hexId(0x73));
    final newDocx = _file(id: hexId(0x64), name: 'Neu.docx', mime: _docxMime, blob: hexId(0x74));
    final strict = writeCtx(rules: const WriteRules(type: _typeWithoutDocx));

    // Gemeinsames Manifest mit zwei `docx` und einem `pdf`, mit dem Codec v1 kodiert und im Kontext dekodiert.
    StorageManifest decodedBase() =>
        decodeIn(ManifestCodec.encode(manifestOf(<StorageItem>[docx1, docx2, pdf], epoch: 3, rev: 17)));

    test('AC-046 S1-AC8: Manifest mit docx-Einträgen wird gelesen, der Codec hängt nicht an WriteRules', () {
      expect(_typeWithoutDocx('Brief.docx'), isNull, reason: 'Vorbedingung: Typregel liefert für docx null');
      expect(decodedBase, returnsNormally);
      expect(decodedBase().entries.map((e) => e.id), <String>[docx1.id, docx2.id, pdf.id]);
    });

    test('AC-046 S1-AC8: rename des pdf → ok, create eines neuen docx → invalid:type, Ergebnis meldet eine Änderung', () {
      final r = ManifestOps.apply(
        decodedBase(),
        <ManifestOp>[Rename(id: pdf.id, name: 'Zeugnis-2026.pdf'), newDocx],
        strict,
      );
      expect(r.results, <StorageOpResult>[StorageOpResult.ok, StorageOpResult.invalidType]);
      expect(r.hasChanges, isTrue, reason: 'nicht „nichts geändert“: der Writer würde schreiben');
      expect(_entry(r, pdf.id).name, 'Zeugnis-2026.pdf');
      expect(r.manifest.entries.where((e) => e.id == newDocx.id), isEmpty, reason: 'abgelehntes create legt nichts an');
    });

    test('AC-046 S1-AC8: die beiden docx-Einträge sind im Ergebnis von apply feldgleich zu vorher', () {
      final base = decodedBase();
      final r = ManifestOps.apply(base, <ManifestOp>[Rename(id: pdf.id, name: 'Zeugnis-2026.pdf'), newDocx], strict);
      for (final id in <String>[docx1.id, docx2.id]) {
        final before = base.entries.singleWhere((e) => e.id == id);
        expect(fieldsOf(_entry(r, id)), fieldsOf(before), reason: id);
      }
    });

    test('AC-046 S1-AC8: Gegenprobe, mit Standard-WriteRules ergibt dasselbe create eines docx ok', () {
      final r = ManifestOps.apply(decodedBase(), <ManifestOp>[newDocx], writeCtx());
      expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
    });
  });

  // #778: Der Codec nimmt `v` bis `maxEntryVersion` an. Löschen bleibt dort möglich (`v` bleibt stehen), Umbenennen und
  // Ersetzen enden mit `limit:version`; sonst entstünde ein Manifest, das der eigene Leser ablehnt.
  group('#778: Eintrag mit der höchsten Version', () {
    const max = StorageFormatV1.maxEntryVersion;
    final fileId = hexId(0x81);
    final dirId = hexId(0x82);
    final otherId = hexId(0x83);
    final asModerator = writeCtx(actor: mod, moderator: true);

    StorageItem file({int v = max, String? id}) => fileItem(id: id ?? fileId, v: v, blob: _blobA);
    StorageItem dir({int v = max}) => dirItem(id: dirId, v: v);

    /// Das Ergebnis geht durch den eigenen Leser: gültige Struktur, kodieren und dekodieren ohne Fehler.
    void expectReadable(ManifestApplyResult r) {
      expect(r.manifest.entries.map((e) => e.hasValidStructure), everyElement(isTrue));
      final decoded = decodeIn(ManifestCodec.encode(r.manifest), headerEpoch: r.manifest.epoch);
      expect(decoded.entries.map(fieldsOf).toList(), r.manifest.entries.map(fieldsOf).toList());
    }

    test('#778: Vorbedingung, der Codec nimmt Einträge mit der höchsten Version an', () {
      final base = manifestOf(<StorageItem>[file(), dir()]);
      expect(decodeIn(ManifestCodec.encode(base), headerEpoch: base.epoch).entries.map((e) => e.v), <int>[max, max]);
    });

    for (final (label, item) in <(String, StorageItem)>[('Datei', file()), ('Ordner', dir())]) {
      for (final (who, ctx) in <(String, WriteContext)>[('Besitzer', writeCtx()), ('Moderator', asModerator)]) {
        test('#778: Löschen ($label) durch $who → ok, Löschmarke behält die höchste Version und ist lesbar', () {
          final r = _apply(<StorageItem>[item], <ManifestOp>[Delete(id: item.id)], ctx);
          expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
          final mark = _entry(r, item.id);
          expect((mark.del, mark.v, mark.by, mark.ts), (true, max, ctx.actor, tNow));
          expectReadable(r);
        });
      }
    }

    for (final (label, item, op) in <(String, StorageItem, ManifestOp)>[
      ('Umbenennen einer Datei', file(), Rename(id: fileId, name: 'b.pdf')),
      ('Umbenennen eines Ordners', dir(), Rename(id: dirId, name: 'Urlaub')),
      ('Ersetzen', file(), _replace(id: fileId)),
    ]) {
      test('#778: $label → limit:version, Eintrag unverändert', () {
        final r = _apply(<StorageItem>[item], <ManifestOp>[op]);
        expect(r.results, <StorageOpResult>[StorageOpResult.limitVersion]);
        expect(r.hasChanges, isFalse);
        expect(fieldsOf(_entry(r, item.id)), fieldsOf(item));
      });
    }

    test('#778: die übrigen Operationen desselben Laufs wirken, das Ergebnis bleibt lesbar', () {
      final r = _apply(
        <StorageItem>[file(), dir(), file(id: otherId, v: 1)],
        <ManifestOp>[Rename(id: fileId, name: 'b.pdf'), Delete(id: dirId), Rename(id: otherId, name: 'c.pdf')],
      );
      expect(r.results, <StorageOpResult>[StorageOpResult.limitVersion, StorageOpResult.ok, StorageOpResult.ok]);
      expect((_entry(r, otherId).name, _entry(r, otherId).v), ('c.pdf', 2));
      expectReadable(r);
    });

    test('#778: zwei Umbenennungen ab der vorletzten Version → [ok, limit:version]', () {
      final r = _apply(
        <StorageItem>[file(v: max - 1)],
        <ManifestOp>[Rename(id: fileId, name: 'b.pdf'), Rename(id: fileId, name: 'c.pdf')],
      );
      expect(r.results, <StorageOpResult>[StorageOpResult.ok, StorageOpResult.limitVersion]);
      expect((_entry(r, fileId).name, _entry(r, fileId).v), ('b.pdf', max));
      expectReadable(r);
    });

    test('#778: direkt gebauter Eintrag über der höchsten Version: Löschen → höchste Version', () {
      final r = _apply(<StorageItem>[file(v: max + 5)], <ManifestOp>[Delete(id: fileId)]);
      expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
      expect(_entry(r, fileId).v, max);
    });

    test('#778: direkt gebauter Eintrag über der höchsten Version: Umbenennen → limit:version', () {
      expect(_one(<StorageItem>[file(v: max + 5)], Rename(id: fileId, name: 'b.pdf')), StorageOpResult.limitVersion);
    });

    test('#778: direkt gebauter Eintrag über der höchsten Version: Ersetzen → limit:version', () {
      expect(_one(<StorageItem>[file(v: max + 5)], _replace(id: fileId)), StorageOpResult.limitVersion);
    });

    // Absicherung der Grenze und der Reihenfolge; schon vor #778 grün, kein Regressionsbeleg.
    for (final (label, op) in <(String, ManifestOp)>[
      ('Umbenennen', Rename(id: fileId, name: 'b.pdf')),
      ('Ersetzen', _replace(id: fileId)),
      ('Löschen', Delete(id: fileId)),
    ]) {
      test('#778: $label ab der vorletzten Version → ok mit der höchsten Version', () {
        final r = _apply(<StorageItem>[file(v: max - 1)], <ManifestOp>[op]);
        expect(r.results, <StorageOpResult>[StorageOpResult.ok]);
        expect(_entry(r, fileId).v, max);
        expectReadable(r);
      });
    }

    final stranger = writeCtx(actor: kid);
    for (final (label, op, ctx, expected) in <(String, ManifestOp, WriteContext?, StorageOpResult)>[
      ('Umbenennen, gleicher Name', Rename(id: fileId, name: 'a.pdf'), null, StorageOpResult.alreadyDone),
      ('Umbenennen ohne Recht', Rename(id: fileId, name: 'b.pdf'), stranger, StorageOpResult.denied),
      ('Umbenennen, Name ungültig', Rename(id: fileId, name: ''), null, StorageOpResult.invalidName),
      ('Umbenennen, anderer Typ', Rename(id: fileId, name: 'a.png'), null, StorageOpResult.invalidType),
      ('Ersetzen, gleiches Blob', _replace(id: fileId, blob: _blobA), null, StorageOpResult.alreadyDone),
      ('Ersetzen ohne Recht', _replace(id: fileId), stranger, StorageOpResult.denied),
      ('Ersetzen, anderes Blob erwartet', _replace(id: fileId, expected: _blobB, blob: hexId(0x91)), null, StorageOpResult.conflict),
      ('Ersetzen, anderer Typ', _replace(id: fileId, mime: 'image/png'), null, StorageOpResult.invalidType),
      ('Ersetzen, enc falsch', _replace(id: fileId, enc: 1), null, StorageOpResult.invalidEnc),
    ]) {
      test('#778: $label → ${expected.name} vor limit:version', () {
        expect(_one(<StorageItem>[file()], op, ctx), expected);
      });
    }

    test('#778: Löschen ohne Recht → denied, Eintrag unverändert', () {
      final r = _apply(<StorageItem>[file()], <ManifestOp>[Delete(id: fileId)], stranger);
      expect(r.results, <StorageOpResult>[StorageOpResult.denied]);
      expect(fieldsOf(_entry(r, fileId)), fieldsOf(file()));
    });

    test('#778: Löschen eines Ordners mit lebendem Kind → notEmpty, Ordner unverändert', () {
      final child = fileItem(id: otherId, parent: dirId);
      final r = _apply(<StorageItem>[dir(), child], <ManifestOp>[Delete(id: dirId)]);
      expect(r.results, <StorageOpResult>[StorageOpResult.notEmpty]);
      expect(fieldsOf(_entry(r, dirId)), fieldsOf(dir()));
    });

    test('#778: wiederholtes Löschen → [ok, alreadyDone]', () {
      expect(
        _results(<StorageItem>[file()], <ManifestOp>[Delete(id: fileId), Delete(id: fileId)]),
        <StorageOpResult>[StorageOpResult.ok, StorageOpResult.alreadyDone],
      );
    });
  });

  // Kein Abnahmekriterium, sondern die Sicherheitsregel der Anforderung (STD-SEC-04: keine Geheimnisse in
  // `toString()`); darum ohne AC-Kennung im Namen.
  group('Sicherheit (STD-SEC-04): Operationen ohne Geheimnisse in toString()', () {
    test('Sicherheit (STD-SEC-04): CreateFile.toString() enthält weder key noch sha256', () {
      final text = _file(key: keyB64(0x1234), sha256: shaHex(0x1234)).toString();
      expect(text, isNot(contains(keyB64(0x1234))));
      expect(text, isNot(contains(shaHex(0x1234))));
    });

    test('Sicherheit (STD-SEC-04): Replace.toString() enthält weder key noch sha256', () {
      final text = _replace(key: keyB64(0x4321), sha256: shaHex(0x4321)).toString();
      expect(text, isNot(contains(keyB64(0x4321))));
      expect(text, isNot(contains(shaHex(0x4321))));
    });
  });
}

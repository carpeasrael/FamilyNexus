import 'package:family_nexus/domain/storage/manifest_codec.dart';
import 'package:family_nexus/domain/storage/manifest_view.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:family_nexus/domain/storage/storage_item.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_items.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 PR 2a (S1-AC8, Lösung 4.5, K-8, Q-05 der Vorlage): Anzeigeregeln ohne Dekodierfehler und
// `StorageTree.depthOf`, eine Definition für Operationen und Anzeige. Ketten aus 10 000 Ordnern und Zyklen enden ohne
// Stapelüberlauf. Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`. Fälle mit 10 000 Ordnern haben ein
// höheres `timeout` (D-5), gleiche Erwartungen.

final PrivateArea _private = PrivateArea(vPerson);

const Timeout _long = Timeout(Duration(minutes: 5));

/// Kodiert und dekodiert [m] (Kopf-Epoche 1): Jedes Manifest dieser Datei ist strukturell gültig und dekodiert
/// fehlerfrei; die Anzeigeregeln sind keine Dekodierfehler (AC-044, Lösung 4.5).
StorageManifest _roundTrip(StorageManifest m) => decodeIn(ManifestCodec.encode(m), area: m.area, headerEpoch: 1);

/// Anzeige eines privaten Manifests von `@kid:x`.
ManifestView _privateView(List<StorageItem> entries) =>
    ManifestView(_roundTrip(manifestOf(entries, area: _private)), areaOwner: kid);

/// Anzeige eines gemeinsamen Manifests.
ManifestView _sharedView(List<StorageItem> entries) => ManifestView(_roundTrip(manifestOf(entries)));

/// Tiefe einzeln (Einzelberechnung, wie bei `create`).
int? _single(List<StorageItem> entries, String id) => StorageTree.of(entries).depthOf(id);

/// Tiefen je Manifest (Berechnung für `ManifestView`, jeder Eintrag höchstens einmal).
Map<String, int?> _perManifest(List<StorageItem> entries) => StorageTree.of(entries).allDepths();

/// Prüft für jeden Eintrag von [entries], dass Einzel- und Gesamtberechnung gleich sind; gibt die Gesamtberechnung zurück.
Map<String, int?> _sameDepths(List<StorageItem> entries) {
  final all = _perManifest(entries);
  expect(all.keys.toSet(), entries.map((e) => e.id).toSet(), reason: 'allDepths liefert genau die IDs der Einträge');
  for (final e in entries) {
    expect(_single(entries, e.id), all[e.id], reason: 'Einzel- und Gesamtberechnung für ${e.id}');
  }
  return all;
}

/// Platz jedes angezeigten Eintrags: `''` = Wurzel, sonst die ID des Elternordners. Löschmarken und nirgends
/// angezeigte Einträge fehlen. Ein Durchlauf über `rootItems` und `childrenOf` (O(n)).
Map<String, String> _placement(ManifestView view) {
  final out = <String, String>{for (final e in view.rootItems) e.id: ''};
  final parents = <String>{for (final e in view.manifest.entries) if (e.parent.isNotEmpty) e.parent};
  for (final parent in parents) {
    for (final child in view.childrenOf(parent)) {
      expect(out.containsKey(child.id), isFalse, reason: '${child.id} an zwei Stellen angezeigt');
      out[child.id] = parent;
    }
  }
  return out;
}

/// Löschmarke des Ordners über der feindlichen Kette.
final StorageItem _deletedTop = dirMark(id: hexId(0xdead));

/// Stichprobe für die Einzelberechnung: erster, mittlerer, letzter und jeder 1000. Ordner von [folders]. Die
/// Einzelberechnung für alle 10 000 Ordner eines Zyklus kostete rund 10^8 Nachschläge (je Aufruf O(n)) und könnte in
/// Chrome (DDC, Wasm) das `timeout` reißen; AC-045 verlangt den Vergleich je Eintrag nur für die dort genannten Fälle.
/// Die Mitte liegt nie auf einem Tausenderschritt (Index ≡ 999 mod 1000), sonst fiele sie mit ihm zusammen und die
/// Stichprobe schrumpfte: bei 9 999 Ordnern ist `9999 ~/ 2` = 4 999 zugleich D5 000, daher Index 4 998.
/// Indizes bei 10 000 Ordnern: 0, 999, 1 999, 2 999, 3 999, 4 999, 5 000, 5 999, 6 999, 7 999, 8 999, 9 999 (12);
/// bei 9 999 Ordnern: 0, 999, 1 999, 2 999, 3 999, 4 998, 4 999, 5 999, 6 999, 7 999, 8 999, 9 998 (12).
List<StorageItem> _sample(List<StorageItem> folders) {
  final half = folders.length ~/ 2;
  final indices = <int>{
    0,
    if (half % 1000 == 999) half - 1 else half,
    folders.length - 1,
    for (var i = 999; i < folders.length; i += 1000) i,
  }.toList()
    ..sort();
  return <StorageItem>[for (final i in indices) folders[i]];
}

/// Prüft an einem Baum über [entries]: `allDepths` liefert genau die IDs aller Einträge und für jeden Ordner aus
/// [folders] „keine Tiefe“; `depthOf` ergibt für die Stichprobe ([_sample]) ebenfalls „keine Tiefe“ (beide
/// Berechnungen gleich). Iterativ, ohne Stapelüberlauf.
void _noDepthForFolders(List<StorageItem> entries, List<StorageItem> folders) {
  final tree = StorageTree.of(entries);
  final all = tree.allDepths();
  expect(all.keys.toSet(), entries.map((e) => e.id).toSet(), reason: 'allDepths liefert genau die IDs der Einträge');
  final withDepthAll = <String>[
    for (final e in folders)
      if (all[e.id] != null) e.name!,
  ];
  expect(withDepthAll, isEmpty, reason: 'allDepths: Ordner mit Tiefe');
  final sample = _sample(folders);
  expect(sample.length, greaterThanOrEqualTo(12), reason: 'Stichprobe: erster, mittlerer, letzter, jeder 1000.');
  for (final e in sample) {
    final single = tree.depthOf(e.id);
    expect(single, isNull, reason: 'depthOf ${e.name}');
    expect(single, all[e.id], reason: 'Einzel- und Gesamtberechnung für ${e.name}');
  }
}

/// Prüft an der Anzeige: jeder lebende Eintrag von [entries] steht an der Wurzel, ohne Tiefe, in Manifest-Reihenfolge;
/// Löschmarken stehen nicht in `rootItems`. Gibt die Anzeige zurück.
ManifestView _allLiveAtRoot(List<StorageItem> entries) {
  final view = _sharedView(entries);
  final live = <String>[
    for (final e in entries)
      if (!e.del) e.id,
  ];
  expect(view.rootItems.map((e) => e.id).toList(), live);
  final placement = _placement(view);
  expect(placement, hasLength(live.length));
  final notAtRoot = <String>[
    for (final id in live)
      if (placement[id] != '') id,
  ];
  expect(notAtRoot, isEmpty);
  final withDepth = <String>[
    for (final id in live)
      if (view.depthOf(id) != null) id,
  ];
  expect(withDepth, isEmpty);
  return view;
}

/// Eintrag [id] aus dem ausgewerteten Manifest der Anzeige.
StorageItem _item(ManifestView view, String id) => view.manifest.entries.singleWhere((e) => e.id == id);

void main() {
  group('AC-044 S1-AC8: Anzeigeregeln, dekodiert fehlerfrei, Eintrag „nicht nutzbar“', () {
    final notUsable = <String, (StorageItem, StorageItemIssue)>{
      'Name „ a.pdf“ (kein Fixpunkt)': (fileItem(id: hexId(1), name: ' a.pdf', owner: kid), StorageItemIssue.name),
      'Name mit U+200B zwischen a und b': (
        fileItem(id: hexId(1), name: 'a${String.fromCharCode(0x200B)}b.pdf', owner: kid),
        StorageItemIssue.name,
      ),
      'mime application/x-foo bei a.foo': (
        fileItem(id: hexId(1), name: 'a.foo', mime: 'application/x-foo', owner: kid),
        StorageItemIssue.type,
      ),
      'setup.exe mit application/pdf': (fileItem(id: hexId(1), name: 'setup.exe', owner: kid), StorageItemIssue.type),
      'a.pdf mit image/png': (fileItem(id: hexId(1), mime: 'image/png', owner: kid), StorageItemIssue.type),
      'privater Bereich, owner @mod:x': (fileItem(id: hexId(1), owner: mod), StorageItemIssue.owner),
      'Ordner „ a“ (kein Fixpunkt)': (dirItem(id: hexId(1), name: ' a', owner: kid), StorageItemIssue.name),
      'Ordner mit owner @mod:x im privaten Bereich': (dirItem(id: hexId(1), name: 'Fotos', owner: mod), StorageItemIssue.owner),
    };
    notUsable.forEach((label, c) {
      test('AC-044 S1-AC8: nicht nutzbar: $label', () {
        final view = _privateView(<StorageItem>[c.$1]);
        final item = _item(view, c.$1.id);
        expect(view.isUsable(item), isFalse);
        expect(view.issuesOf(item), <StorageItemIssue>{c.$2});
        expect(_placement(view)[item.id], '', reason: 'bleibt sichtbar (an der Wurzel), nur nicht nutzbar');
      });
    });

    test('AC-044 S1-AC8: a.pdf mit application/pdf und owner @kid:x ist nutzbar', () {
      final view = _privateView(<StorageItem>[fileItem(id: hexId(1), owner: kid)]);
      expect(view.isUsable(_item(view, hexId(1))), isTrue);
      expect(view.issuesOf(_item(view, hexId(1))), isEmpty);
    });

    test('AC-044 S1-AC8: lebender Ordner „a.pdf“ mit owner @kid:x ist nutzbar (keine Typprüfung für Ordner)', () {
      final view = _privateView(<StorageItem>[dirItem(id: hexId(1), name: 'a.pdf', owner: kid)]);
      expect(view.isUsable(_item(view, hexId(1))), isTrue);
    });

    test('AC-044 S1-AC8: im gemeinsamen Bereich zählt fremder owner nicht für die Nutzbarkeit', () {
      final view = _sharedView(<StorageItem>[fileItem(id: hexId(1), owner: mod)]);
      expect(view.isUsable(_item(view, hexId(1))), isTrue);
    });

    test('AC-044 S1-AC8: issuesFor liefert die verletzten Regeln, owner nur im privaten Bereich, Löschmarke keine', () {
      final bad = fileItem(id: hexId(1), name: ' a.exe', mime: 'application/pdf', owner: mod);
      expect(
        ManifestView.issuesFor(bad, area: _private, areaOwner: kid),
        <StorageItemIssue>{StorageItemIssue.name, StorageItemIssue.type, StorageItemIssue.owner},
      );
      expect(ManifestView.issuesFor(bad, area: const SharedArea()), <StorageItemIssue>{StorageItemIssue.name, StorageItemIssue.type});
      expect(ManifestView.issuesFor(fileMark(id: hexId(2), blob: hexId(3), owner: mod), area: _private, areaOwner: kid), isEmpty);
    });

    test('AC-044 S1-AC8: Löschmarken einer Datei und eines Ordners erscheinen nicht (Q-05)', () {
      final view = _sharedView(<StorageItem>[
        fileMark(id: hexId(1), blob: hexId(0x11)),
        dirMark(id: hexId(2)),
        fileItem(id: hexId(3)),
      ]);
      expect(_placement(view), <String, String>{hexId(3): ''});
      expect(view.rootItems.map((e) => e.id), <String>[hexId(3)]);
    });

    test('AC-044 S1-AC8: Löschmarke unter einem lebenden Ordner erscheint nicht unter dem Ordner', () {
      final view = _sharedView(<StorageItem>[
        dirItem(id: hexId(1)),
        fileMark(id: hexId(2), blob: hexId(0x22), parent: hexId(1)),
        fileItem(id: hexId(3), parent: hexId(1)),
      ]);
      expect(view.childrenOf(hexId(1)).map((e) => e.id), <String>[hexId(3)]);
    });
  });

  // Keine Abnahmekriterien, sondern Sicherheitsregel bzw. Vertrag des Entwurfs; darum ohne AC-Kennung im Namen.
  group('Anzeige: deny by default und unveränderliche Sammlungen', () {
    test('Sicherheit (STD-SEC-02): ohne areaOwner ist im privaten Bereich jeder lebende Eintrag nicht nutzbar', () {
      final view = ManifestView(_roundTrip(manifestOf(<StorageItem>[fileItem(id: hexId(1), owner: kid)], area: _private)));
      expect(view.isUsable(_item(view, hexId(1))), isFalse);
      expect(view.issuesOf(_item(view, hexId(1))), <StorageItemIssue>{StorageItemIssue.owner});
    });

    test(
        'Entwurf (STD-CODE-07): rootItems und childrenOf (mit und ohne Kinder) sind unveränderlich (add und '
        'Indexzuweisung werfen UnsupportedError), rootItems ist bei jedem Aufruf dieselbe Liste', () {
      final view = _sharedView(<StorageItem>[
        dirItem(id: hexId(1)),
        fileItem(id: hexId(2), parent: hexId(1)),
        fileItem(id: hexId(3)),
      ]);
      final extra = fileItem(id: hexId(4));
      // `rootItems` und `childrenOf` liefern die Einträge in Manifest-Reihenfolge (Vertrag beider Getter).
      expect(view.rootItems.map((e) => e.id), <String>[hexId(1), hexId(3)]);
      expect(view.childrenOf(hexId(1)).map((e) => e.id), <String>[hexId(2)]);
      expect(view.childrenOf(hexId(3)), isEmpty);
      expect(view.rootItems, same(view.rootItems), reason: 'rootItems einmal im Konstruktor eingefroren');
      expect(() => view.rootItems.add(extra), throwsUnsupportedError, reason: 'rootItems.add');
      expect(() => view.rootItems[0] = extra, throwsUnsupportedError, reason: 'rootItems[0] = …');
      expect(() => view.childrenOf(hexId(1)).add(extra), throwsUnsupportedError, reason: 'childrenOf mit Kindern, add');
      expect(() => view.childrenOf(hexId(1))[0] = extra, throwsUnsupportedError, reason: 'childrenOf mit Kindern, [0] = …');
      expect(() => view.childrenOf(hexId(3)).add(extra), throwsUnsupportedError, reason: 'childrenOf ohne Kinder');
      expect(() => view.childrenOf(hexId(0x7f)).add(extra), throwsUnsupportedError, reason: 'childrenOf unbekannte Id');
      expect(view.rootItems.map((e) => e.id), <String>[hexId(1), hexId(3)], reason: 'Anzeige unverändert');
      expect(view.childrenOf(hexId(1)).map((e) => e.id), <String>[hexId(2)], reason: 'Anzeige unverändert');
    });
  });

  group('AC-044 S1-AC8: Einträge ohne Tiefe oder mit Tiefe über 16 an der Wurzel (K-8)', () {
    test('AC-044 S1-AC8: Elternteil fehlt → Wurzel', () {
      final view = _sharedView(<StorageItem>[fileItem(id: hexId(1), parent: hexId(99))]);
      expect(_placement(view)[hexId(1)], '');
    });

    test('AC-044 S1-AC8: Elternteil gelöscht → Wurzel', () {
      final view = _sharedView(<StorageItem>[dirMark(id: hexId(2)), fileItem(id: hexId(1), parent: hexId(2))]);
      expect(_placement(view), <String, String>{hexId(1): ''});
    });

    test('AC-044 S1-AC8: Elternteil ist eine Datei → Wurzel', () {
      final view = _sharedView(<StorageItem>[fileItem(id: hexId(2), name: 'b.pdf'), fileItem(id: hexId(1), parent: hexId(2))]);
      expect(_placement(view), <String, String>{hexId(1): '', hexId(2): ''});
      expect(view.childrenOf(hexId(2)), isEmpty);
    });

    test('AC-044 S1-AC8: Ordner A und B eines Zyklus A↔B → Wurzel', () {
      final cycle = folderCycle(2);
      final placement = _placement(_sharedView(cycle));
      for (final e in cycle) {
        expect(placement[e.id], '', reason: e.name);
      }
    });

    test('AC-044 S1-AC8: jeder Ordner eines Zyklus aus 18 Ordnern → Wurzel', () {
      final cycle = folderCycle(18);
      final placement = _placement(_sharedView(cycle));
      for (final e in cycle) {
        expect(placement[e.id], '', reason: e.name);
      }
    });

    test('AC-044 S1-AC8: Datei unter einem Ordner eines Zyklus → Wurzel', () {
      final cycle = folderCycle(2);
      final file = fileItem(id: hexId(1), parent: cycle.first.id);
      expect(_placement(_sharedView(<StorageItem>[...cycle, file]))[file.id], '');
    });

    test('AC-044 S1-AC8: Eintrag in Tiefe 17 → Wurzel; Eintrag in Tiefe 16 bleibt unter seinem Elternordner', () {
      final chain = folderChain(16);
      final at17 = fileItem(id: hexId(1), parent: chainId(16));
      final at16 = fileItem(id: hexId(2), name: 'b.pdf', parent: chainId(15));
      final view = _sharedView(<StorageItem>[...chain, at17, at16]);
      final placement = _placement(view);
      expect(placement[at17.id], '');
      expect(placement[at16.id], chainId(15));
      expect(placement[chainId(16)], chainId(15), reason: 'D16 hat Tiefe 16');
      expect(view.depthOf(at17.id), 17);
      expect(view.depthOf(at16.id), 16);
    });

    test('AC-044 S1-AC8: Kette aus 10 000 Ordnern: D1 bis D16 verschachtelt, D17 bis D10 000 an der Wurzel', () {
      final view = _sharedView(folderChain(10000));
      final placement = _placement(view);
      expect(placement, hasLength(10000));
      expect(placement[chainId(1)], '');
      for (var k = 2; k <= 16; k++) {
        expect(placement[chainId(k)], chainId(k - 1), reason: 'D$k');
      }
      final notAtRoot = <int>[
        for (var k = 17; k <= 10000; k++)
          if (placement[chainId(k)] != '') k,
      ];
      expect(notAtRoot, isEmpty);
    }, timeout: _long);
  });

  group('AC-045 S1-AC8: StorageTree.depthOf, eine Definition für Writer und Anzeige (K-8)', () {
    test('AC-045 S1-AC8: Kette D1 bis D20: Tiefe k ohne Obergrenze; Einzel- und Gesamtberechnung gleich', () {
      final all = _sameDepths(folderChain(20));
      expect(all[chainId(1)], 1);
      expect(all[chainId(16)], 16);
      expect(all[chainId(17)], 17);
      expect(all[chainId(18)], 18);
      expect(all[chainId(20)], 20);
    });

    test('AC-045 S1-AC8: Eintrag an der Wurzel hat Tiefe 1', () {
      final all = _sameDepths(<StorageItem>[fileItem(id: hexId(1)), dirItem(id: hexId(2))]);
      expect(all[hexId(1)], 1);
      expect(all[hexId(2)], 1);
    });

    test('AC-045 S1-AC8: unbekannte id → keine Tiefe', () {
      expect(_single(<StorageItem>[fileItem(id: hexId(1))], hexId(2)), isNull);
    });

    test('AC-045 S1-AC8: Kette aus 10 000 Ordnern: unterster Ordner hat Tiefe 10 000, ohne Stapelüberlauf', () {
      final chain = folderChain(10000);
      final all = _perManifest(chain);
      expect(all, hasLength(10000));
      expect(all[chainId(10000)], 10000);
      expect(_single(chain, chainId(10000)), 10000);
      expect(_single(chain, chainId(5000)), 5000);
      for (var k = 1; k <= 10000; k += 999) {
        expect(all[chainId(k)], k, reason: 'D$k');
      }
    }, timeout: _long);

    test('AC-045 S1-AC8: Kette aus 10 000 Ordnern: Einzel- und Gesamtberechnung gleich für jeden Eintrag', () {
      final chain = folderChain(10000);
      final tree = StorageTree.of(chain);
      final all = tree.allDepths();
      final differing = <String>[
        for (final e in chain)
          if (tree.depthOf(e.id) != all[e.id]) e.name!,
      ];
      expect(differing, isEmpty);
    }, timeout: _long);

    test('AC-045 S1-AC8: Elternteil fehlt, ist gelöscht oder ist eine Datei → keine Tiefe', () {
      final all = _sameDepths(<StorageItem>[
        fileItem(id: hexId(1), parent: hexId(99)),
        dirMark(id: hexId(2)),
        fileItem(id: hexId(3), parent: hexId(2)),
        fileItem(id: hexId(4), name: 'b.pdf'),
        fileItem(id: hexId(5), parent: hexId(4)),
      ]);
      expect(all[hexId(1)], isNull);
      expect(all[hexId(3)], isNull);
      expect(all[hexId(5)], isNull);
      expect(all[hexId(4)], 1);
    });

    for (final n in <int>[2, 17, 18]) {
      test('AC-045 S1-AC8: Zyklus aus $n Ordnern → keine Tiefe für jeden Ordner und die Datei darunter', () {
        final cycle = folderCycle(n);
        final file = fileItem(id: hexId(1), parent: cycle[n ~/ 2].id);
        final entries = <StorageItem>[...cycle, file];
        final all = _sameDepths(entries);
        for (final e in entries) {
          expect(all[e.id], isNull, reason: '${e.name} hat eine Tiefe');
        }
      });
    }

    test('AC-045 S1-AC8: Kette aus 20 Ordnern mit gelöschtem Elternteil des obersten → keine Tiefe, auch der unterste', () {
      final top = dirMark(id: hexId(0xdead));
      final chain = folderChain(20, firstParent: top.id);
      final all = _sameDepths(<StorageItem>[top, ...chain]);
      for (var k = 1; k <= 20; k++) {
        expect(all[chainId(k)], isNull, reason: 'D$k');
      }
    });

    test('AC-045 S1-AC8: Kette aus 10 000 Ordnern und Zyklus aus 2 Ordnern im selben Manifest: beide Berechnungen enden', () {
      final entries = <StorageItem>[...folderChain(10000), ...folderCycle(2)];
      final all = _perManifest(entries);
      expect(all[folderCycle(2).first.id], isNull);
      expect(all[chainId(10000)], 10000);
      expect(_single(entries, folderCycle(2).last.id), isNull);
    }, timeout: _long);

    test('AC-045 S1-AC8 (K-8): Zyklus aus 10 000 Ordnern → keine Tiefe für jeden Ordner, beide Berechnungen gleich, alle an der Wurzel', () {
      final cycle = folderCycle(10000);
      expect(cycle.first.parent, cycle.last.id, reason: 'D1.parent = D10 000');
      _noDepthForFolders(cycle, cycle);
      _allLiveAtRoot(cycle);
    }, timeout: _long);

    // 9 999 Ordner und die Löschmarke ergeben genau 10 000 Einträge, die Höchstzahl eines dekodierbaren Manifests
    // (`_roundTrip` in `_allLiveAtRoot`; 10 001 Einträge wären `tooLarge`, AC-039).
    test('AC-045 S1-AC8 (K-8): Kette aus 9 999 Ordnern unter gelöschtem Elternteil (10 000 Einträge) → keine Tiefe für jeden Ordner, beide Berechnungen gleich, alle an der Wurzel', () {
      final chain = folderChain(9999, firstParent: _deletedTop.id);
      final entries = <StorageItem>[_deletedTop, ...chain];
      _noDepthForFolders(entries, chain);
      final view = _allLiveAtRoot(entries);
      expect(_placement(view).containsKey(_deletedTop.id), isFalse, reason: 'Löschmarke erscheint nirgends (Q-05)');
      expect(view.childrenOf(_deletedTop.id), isEmpty, reason: 'D1 hat keine Tiefe und steht an der Wurzel');
    }, timeout: _long);

    test('AC-045 S1-AC8: StorageTree über eine Map liest dieselbe Definition wie StorageTree.of', () {
      final chain = folderChain(5);
      final tree = StorageTree(<String, StorageItem>{for (final e in chain) e.id: e});
      expect(tree.depthOf(chainId(5)), 5);
      expect(tree.allDepths()[chainId(3)], 3);
    });
  });
}

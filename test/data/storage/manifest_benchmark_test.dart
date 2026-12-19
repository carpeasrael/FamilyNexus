@TestOn('vm')
library;

import 'dart:io';

import 'package:family_nexus/domain/storage/manifest_ops.dart';
import 'package:family_nexus/domain/storage/manifest_view.dart';
import 'package:family_nexus/domain/storage/storage_item.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_items.dart';

// #715 PR 2a (STD-PERF-01, STD-TEST-07; Fassung 4, Risiko 3): Laufzeit von `ManifestOps.apply` und `ManifestView`
// (Domänenteil von AC-086). Nur VM (D-5): Browserwerte wären kein Maß für das VM-Budget. Keine harte Zeitschranke
// (STD-TEST-04): Die Zeiten stehen in der Ausgabe und werden im Testbericht gegen das Budget bewertet; bewertet wird
// das Maximum über 5 gemessene Läufe nach 1 Aufwärmlauf, nur im Einzellauf dieser Datei (Pflicht-Nachweis 7).
// Reihenfolge: zuerst `apply`, dann `ManifestView`. PR 2b stellt die Writer-Runde als erste Messung davor (D-4).
// Budgets (macOS arm64, VM/JIT): `apply` mit 4 Operationen auf 1 000 Einträge < 100 ms, auf 9 999 Einträge
// < 1 000 ms, `create` unter D10 000 < 100 ms; `ManifestView` über 10 000 typische Einträge bzw. die Kette je < 100 ms.

const int _runs = 5;

/// Zeitlimit je Messung (Entwurf EN-5): Aufbau der Basen und 6 Läufe mit bis zu 10 000 Einträgen. Es begrenzt nur
/// den Testlauf, nicht die Messwerte (keine harte Schranke, STD-TEST-04).
const Timeout _long = Timeout(Duration(minutes: 5));

/// Besitzer und `by` der typischen Einträge, zugleich der Handelnde der Operationen.
const String _member = '@mitglied1:example.org';

/// Typischer Eintrag (AC-086): lebende Datei `Dokument-NNNNN.pdf`, `application/pdf`, 1 MiB (`enc` 1 048 860), `v` 1,
/// `created` = `ts` = 1 765 000 000 000, an der Wurzel.
StorageItem _typical(int i) => fileItem(
      id: hexId(0x50000000 + i),
      name: 'Dokument-${i.toString().padLeft(5, '0')}.pdf',
      size: 1048576,
      enc: 1048860,
      blob: hexId(0x51000000 + i),
      key: keyB64(i + 1),
      sha256: shaHex(i + 1),
      owner: _member,
      by: _member,
      created: tNow,
      ts: tNow,
    );

List<StorageItem> _typicalEntries(int n) => <StorageItem>[for (var i = 0; i < n; i++) _typical(i)];

/// Vier Operationen auf verschiedene Einträge: `create` (neue Datei), `rename` (Eintrag 0), `replace` (Eintrag 1,
/// `expectedBlob` = aktuelles `blob`), `delete` (Eintrag 2).
List<ManifestOp> _fourOps(List<StorageItem> base) => <ManifestOp>[
      CreateFile(
        id: hexId(0x5fffffff),
        parent: '',
        name: 'Neu.pdf',
        mime: 'application/pdf',
        size: 1048576,
        enc: 1048860,
        blob: hexId(0x5effffff),
        key: keyB64(0xabcdef),
        sha256: shaHex(0xabcdef),
      ),
      Rename(id: base[0].id, name: 'Umbenannt.pdf'),
      Replace(
        id: base[1].id,
        expectedBlob: base[1].blob!,
        blob: hexId(0x5dffffff),
        key: keyB64(0xfedcba),
        sha256: shaHex(0xfedcba),
        size: 2048,
        enc: encFor(2048),
        mime: 'application/pdf',
      ),
      Delete(id: base[2].id),
    ];

WriteContext _ctx() => writeCtx(actor: _member);

/// Gemessene Arbeit der Anzeige (AC-086, „alle Einträge ausgewertet“): Aufbau von `ManifestView` und Nutzbarkeit
/// jedes Eintrags. Liefert die Anzeige und die Zahl nutzbarer Einträge; geprüft wird außerhalb der Stoppuhr.
(ManifestView, int) _viewAndEvaluate(StorageManifest base) {
  final view = ManifestView(base);
  var usable = 0;
  for (final e in base.entries) {
    if (view.isUsable(e)) usable++;
  }
  return (view, usable);
}

double _median(List<double> values) => (List<double>.of(values)..sort())[values.length ~/ 2];

double _max(List<double> values) => values.reduce((a, b) => a > b ? a : b);

/// Misst [run] nach einem Aufwärmlauf [_runs]-mal und gibt die Werte in ms aus; [check] prüft jedes Ergebnis
/// außerhalb der Stoppuhr.
void _measure<T>(String label, int budgetMs, T Function() run, void Function(T result) check) {
  check(run()); // Aufwärmlauf, nicht gemessen.
  final ms = <double>[];
  final watch = Stopwatch();
  for (var i = 0; i < _runs; i++) {
    watch
      ..reset()
      ..start();
    final result = run();
    watch.stop();
    ms.add(watch.elapsedMicroseconds / 1000);
    check(result);
  }
  final values = ms.map((v) => v.toStringAsFixed(1)).join(', ');
  stdout.writeln('AC-086 #715 $label: [$values] ms (Median ${_median(ms).toStringAsFixed(1)}, Maximum ${_max(ms).toStringAsFixed(1)}, '
      'Budget $budgetMs)');
}

void main() {
  setUpAll(() {
    stdout.writeln('AC-086 #715 Dart ${Platform.version}, ${Platform.operatingSystem}');
  });

  for (final (n, budget) in <(int, int)>[(1000, 100), (9999, 1000)]) {
    test('AC-086: apply mit create, rename, replace und delete auf $n typische Einträge ergibt je ok, Zeiten in der Ausgabe',
        () {
      final entries = _typicalEntries(n);
      final base = manifestOf(entries);
      final ops = _fourOps(entries);
      _measure<ManifestApplyResult>('apply, 4 Operationen auf $n Einträge', budget, () => ManifestOps.apply(base, ops, _ctx()), (r) {
        expect(r.results, List<StorageOpResult>.filled(4, StorageOpResult.ok));
        expect(r.manifest.entries, hasLength(n + 1));
      });
    }, timeout: _long);
  }

  test('AC-086: apply mit create unter D10 000 einer Kette aus 10 000 Ordnern ergibt invalid:depth, Zeiten in der Ausgabe',
      () {
    final base = manifestOf(folderChain(10000));
    final ops = <ManifestOp>[CreateFolder(id: hexId(0x5fffffff), parent: chainId(10000), name: 'Neu')];
    _measure<ManifestApplyResult>('apply, create unter D10 000', 100, () => ManifestOps.apply(base, ops, writeCtx()), (r) {
      expect(r.results, <StorageOpResult>[StorageOpResult.invalidDepth]);
      expect(r.hasChanges, isFalse);
    });
  }, timeout: _long);

  test('AC-086: ManifestView über 10 000 typische Einträge, alle ausgewertet: alle nutzbar und an der Wurzel, Zeiten in der Ausgabe',
      () {
    final base = manifestOf(_typicalEntries(10000));
    _measure<(ManifestView, int)>('ManifestView, 10 000 typische Einträge', 100, () => _viewAndEvaluate(base), (r) {
      final (view, usable) = r;
      expect(usable, 10000, reason: 'jeder typische Eintrag ist nutzbar (Name Fixpunkt, PDF, gemeinsamer Bereich)');
      expect(view.rootItems, hasLength(10000));
    });
  }, timeout: _long);

  test('AC-086: ManifestView über eine Kette aus 10 000 Ordnern, alle ausgewertet: D1 bis D16 verschachtelt, D17 bis D10 000 an der Wurzel',
      () {
    final base = manifestOf(folderChain(10000));
    _measure<(ManifestView, int)>('ManifestView, Kette aus 10 000 Ordnern', 100, () => _viewAndEvaluate(base), (r) {
      final (view, usable) = r;
      expect(usable, 10000, reason: 'jeder Ordner D1 bis D10 000 ist nutzbar (Name Fixpunkt, keine Typprüfung)');
      final rootIds = view.rootItems.map((e) => e.id).toList();
      expect(rootIds, <String>[chainId(1), for (var k = 17; k <= 10000; k++) chainId(k)]);
      for (var k = 2; k <= 16; k++) {
        expect(view.childrenOf(chainId(k - 1)).map((e) => e.id), <String>[chainId(k)], reason: 'D$k unter D${k - 1}');
      }
      expect(view.childrenOf(chainId(16)), isEmpty, reason: 'D17 steht an der Wurzel, nicht unter D16');
    });
  }, timeout: _long);
}

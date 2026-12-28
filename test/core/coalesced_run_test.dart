import 'dart:async';

import 'package:family_nexus/core/coalesced_run.dart';
import 'package:flutter_test/flutter_test.dart';

/// #800: ein Lauf zur Zeit, Anstöße fassen zusammen, ein vorgemerkter Durchlauf überlebt einen Fehler.
void main() {
  late int runs;
  late List<Object> errors;
  late bool stopped;

  setUp(() {
    runs = 0;
    errors = <Object>[];
    stopped = false;
  });

  CoalescedRun make(Future<void> Function(int run) once, {bool reportsError = false}) =>
      CoalescedRun(() => once(++runs), onError: errors.add, stopped: () => stopped, reportsError: reportsError);

  test('Viele Anstöße während eines Durchlaufs ergeben genau einen weiteren; alle warten auf dessen Ende', () async {
    final gates = <Completer<void>>[Completer<void>(), Completer<void>()];
    final r = make((run) => gates[run - 1].future);
    final all = <Future<void>>[for (var i = 0; i < 10; i++) r.trigger()];
    var ended = 0;
    for (final f in all) {
      f.then((_) => ended++).ignore();
    }
    expect((runs, r.running), (1, true));
    gates[0].complete();
    await pumpEventQueue();
    expect((runs, ended, r.running), (2, 0, true));
    gates[1].complete();
    await r.idle;
    await pumpEventQueue();
    expect((runs, ended, r.running), (2, 10, false));
    expect(errors, isEmpty);
  });

  test('Ein vorgemerkter Durchlauf läuft, auch wenn der laufende scheitert', () async {
    late CoalescedRun r;
    r = make((run) async {
      if (run > 1) return;
      r.trigger().ignore();
      throw StateError('1');
    }, reportsError: true);
    await r.trigger(); // endet ohne Fehler: Der letzte Durchlauf gelang
    expect((runs, errors.length), (2, 1));
  });

  test('Ohne Vormerkung kein neuer Versuch', () async {
    final r = make((_) async => throw StateError('1'));
    await r.trigger();
    expect((runs, errors.length, r.running), (1, 1, false));
  });

  test('Scheitert jeder Durchlauf und merkt den nächsten vor, ist nach zweien Schluss; ein neuer Anstoß läuft wieder', () async {
    late CoalescedRun r;
    r = make((run) async {
      if (run < 10) r.trigger().ignore();
      throw StateError('$run');
    });
    await r.trigger();
    expect((runs, errors.length, r.running), (2, 2, false));
    await r.trigger();
    expect(runs, 4);
  });

  test('Ein gelungener Durchlauf setzt den Zähler zurück', () async {
    late CoalescedRun r;
    r = make((run) async {
      if (run <= 3) r.trigger().ignore();
      if (run.isOdd) throw StateError('$run');
    });
    await r.trigger();
    expect((runs, errors.length), (4, 2));
  });

  test('reportsError: Der Aufrufer erhält den Fehler des letzten Durchlaufs samt Stacktrace, sonst keinen', () async {
    late CoalescedRun r;
    Future<void> once(int run) async {
      if (run == 1) r.trigger().ignore();
      throw StateError('$run');
    }

    r = make(once, reportsError: true);
    Object? error;
    StackTrace? trace;
    try {
      await r.trigger();
    } catch (e, st) {
      error = e;
      trace = st;
    }
    expect((error! as StateError).message, '2');
    expect('$trace', contains('coalesced_run_test.dart'));

    runs = 0;
    r = make(once);
    await r.trigger();
    expect(runs, 2);
  });

  test('Ein Fehler, auf den niemand wartet, bleibt nicht unbehandelt', () async {
    final r = make((_) async => throw StateError('1'), reportsError: true);
    // Bewusst weder abgewartet noch `ignore()`: Die Testzone meldete einen unbehandelten Fehler.
    // ignore: unawaited_futures
    r.trigger();
    await pumpEventQueue();
    expect(errors, hasLength(1));
  });

  test('Ein Anstoß aus dem synchronen Anfang eines Durchlaufs startet keinen zweiten daneben', () async {
    late CoalescedRun r;
    var active = 0;
    var most = 0;
    r = make((run) async {
      active++;
      if (active > most) most = active;
      if (run == 1) r.trigger().ignore();
      await pumpEventQueue();
      active--;
    });
    await r.trigger();
    expect((runs, most), (2, 1));
  });

  group('stopped', () {
    test('vor dem Anstoß: kein Durchlauf', () async {
      final r = make((_) async {});
      stopped = true;
      await r.trigger();
      expect((runs, r.running), (0, false));
    });

    for (final fails in <bool>[false, true]) {
      test('während eines ${fails ? 'scheiternden' : 'gelingenden'} Durchlaufs: der vorgemerkte entfällt, ein Fehler bleibt still', () async {
        final gate = Completer<void>();
        final r = make((_) async {
          await gate.future;
          if (fails) throw StateError('1');
        }, reportsError: true);
        final first = r.trigger();
        r.trigger().ignore();
        stopped = true;
        var ended = false;
        final late_ = r.trigger().then((_) => ended = true);
        await pumpEventQueue();
        expect(ended, isFalse, reason: 'auch ein Anstoß nach dem Abbau wartet auf den laufenden Durchlauf');
        gate.complete();
        await first;
        await late_;
        expect((runs, errors.length, r.running), (1, 0, false));
      });
    }

    test('wieder aufgenommen, während der alte Durchlauf noch läuft: der neue Anstoß geht nicht verloren', () async {
      final gate = Completer<void>();
      final r = make((run) => run == 1 ? gate.future : Future<void>.value());
      final first = r.trigger();
      stopped = true;
      stopped = false;
      r.trigger().ignore();
      gate.complete();
      await first;
      expect(runs, 2);
    });
  });
}

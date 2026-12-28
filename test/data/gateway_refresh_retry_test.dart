import 'dart:async';
import 'dart:io';

import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/memory_stores.dart';
import '../support/session_server.dart';

/// #797: Scheitert ein Abgleich, läuft ein schon vorgemerkter weiterer Durchlauf trotzdem. Ohne vodozemac, läuft in der CI.

/// `refreshReadStates()` merkt über einen Zeitgeber von 150 ms vor. Beide Zeitgeber laufen in derselben Ereignisschleife, der
/// kürzere feuert auch unter Last zuerst.
const Duration _marked = Duration(milliseconds: 300);

/// Ein Durchlauf: [fails] wirft am Ende, [marks] merkt währenddessen einen weiteren vor.
typedef _Run = ({bool fails, bool marks});

Future<void> _mark(SdkMatrixGateway g) {
  g.refreshReadStates();
  return Future<void>.delayed(_marked);
}

Future<void> _quiet(SdkMatrixGateway g) async {
  await until(() => g.debugQuiet, 'das Ende des Abgleichs');
  await settle();
  expect(g.debugQuiet, isTrue, reason: 'danach läuft nichts mehr nach');
}

/// Stößt ohne Client einen Abgleich an und liefert die Zahl der Durchläufe und der Meldungen. Nach [plan] gilt [rest]. Das
/// Gateway ohne Client meldet auch in jedem gelungenen Durchlauf genau einmal.
Future<({int runs, int notes})> _play(List<_Run> plan, {_Run rest = (fails: false, marks: false)}) async {
  final g = SdkMatrixGateway(keyStore: MemoryKeyStore());
  addTearDown(g.dispose);
  var runs = 0;
  var notes = 0;
  g.addListener(() => notes++);
  g.debugBeforeRefresh = () async {
    final run = runs < plan.length ? plan[runs] : rest;
    runs++;
    // Notbremse: Ohne Obergrenze liefe der Dauerfehler endlos.
    if (runs > 10) return;
    if (run.marks) await _mark(g);
    if (run.fails) throw StateError('Test');
  };
  g.refreshReadStates();
  await _quiet(g);
  return (runs: runs, notes: notes);
}

void main() {
  setUpAll(sqfliteFfiInit);

  const _Run failsMarked = (fails: true, marks: true);

  test('Ein vorgemerkter Durchlauf läuft, auch wenn der laufende scheitert', () async {
    expect(await _play(<_Run>[failsMarked]), (runs: 2, notes: 2));
  });

  test('Scheitert jeder Durchlauf und merkt den nächsten vor, ist nach zwei Fehlern Schluss', () async {
    expect(await _play(const <_Run>[], rest: failsMarked), (runs: 2, notes: 2));
  });

  test('Ein gelungener Durchlauf setzt den Zähler zurück', () async {
    expect(await _play(<_Run>[failsMarked, (fails: false, marks: true), failsMarked]), (runs: 4, notes: 4));
  });

  test('Ohne Vormerkung kein neuer Versuch, der Fehler wird wie bisher einmal gemeldet (#77)', () async {
    expect(await _play(<_Run>[(fails: true, marks: false)]), (runs: 1, notes: 1));
  });

  test('dispose während des scheiternden Durchlaufs: der vorgemerkte entfällt, keine Meldung (#744)', () async {
    final g = SdkMatrixGateway(keyStore: MemoryKeyStore());
    var runs = 0;
    var notes = 0;
    g.addListener(() => notes++);
    g.debugBeforeRefresh = () async {
      runs++;
      await _mark(g);
      g.dispose();
      throw StateError('Test');
    };
    g.refreshReadStates();
    await until(() => runs > 0, 'der Durchlauf');
    await settle(const Duration(milliseconds: 800));
    expect((runs, notes), (1, 0));
  });

  /// Gateway mit Datenbank, ohne Anmeldung: `restore()` reicht den Fehler des Abgleichs durch, `login()` verschluckt ihn (#28).
  /// [disposedByTest]: Der Test baut selbst ab, ein zweites `dispose()` löste die Assertion aus.
  Future<SdkMatrixGateway> restored({bool disposedByTest = false}) async {
    final dir = await Directory.systemTemp.createTemp('fn_refresh_retry');
    final g = SdkMatrixGateway(keyStore: MemoryKeyStore(), dbDirectory: dir.path, databaseOpener: (path, key) => databaseFactoryFfi.openDatabase(path));
    addTearDown(() async {
      if (!disposedByTest) g.dispose();
      await dir.delete(recursive: true);
    });
    await g.restore();
    await _quiet(g);
    return g;
  }

  for (final (what, plan, fails) in <(String, List<_Run>, bool)>[
    ('endet ohne Fehler, wenn der vorgemerkte Durchlauf gelingt', <_Run>[failsMarked], false),
    ('erhält den Fehler, wenn auch der vorgemerkte Durchlauf scheitert', <_Run>[failsMarked, (fails: true, marks: false)], true),
    ('erhält den Fehler, wenn nichts vorgemerkt ist', <_Run>[(fails: true, marks: false)], true),
  ]) {
    test('Der Aufrufer $what', () async {
      final g = await restored();
      var runs = 0;
      g.debugBeforeRefresh = () async {
        final run = runs < plan.length ? plan[runs] : (fails: false, marks: false);
        runs++;
        if (run.marks) await _mark(g);
        if (run.fails) throw StateError('Test');
      };
      final call = Running(g.restore);
      await call.finished;
      // Sofort gezählt: Ohne Anmeldung plant `restore()` über das Anmeldeereignis des SDK noch einen eigenen Abgleich.
      expect(runs, plan.length == 1 && plan.first.marks ? 2 : plan.length);
      expect(call.error, fails ? isNotNull : isNull);
    });
  }

  for (final both in <bool>[false, true]) {
    test('Zwei Aufrufer, der zweite kommt während des scheiternden Durchlaufs: ${both ? 'scheitert auch seiner, erhalten beide den Fehler' : 'gelingt seiner, enden beide ohne Fehler'}', () async {
      final g = await restored();
      final reached = Completer<void>();
      final gate = Completer<void>();
      var runs = 0;
      g.debugBeforeRefresh = () async {
        if (++runs == 1) {
          reached.complete();
          await gate.future;
        }
        if (runs == 1 || both) throw StateError('Test');
      };
      final first = Running(g.restore);
      await reached.future;
      final second = Running(g.restore);
      await settle();
      expect((runs, first.done, second.done), (1, false, false), reason: 'Vorbedingung: beide warten auf den ersten Durchlauf');
      gate.complete();
      await Future.wait(<Future<void>>[first.finished, second.finished]);
      await _quiet(g);
      expect(runs, 2);
      expect((first.error != null, second.error != null), (both, both));
    });
  }

  test('dispose erst im vorgemerkten Durchlauf: kein dritter, keine weitere Meldung, der Aufrufer endet ohne Fehler (#744)', () async {
    final g = await restored(disposedByTest: true);
    var runs = 0;
    var notes = 0;
    g.addListener(() => notes++);
    g.debugBeforeRefresh = () async {
      runs++;
      await _mark(g);
      if (runs == 2) g.dispose();
      throw StateError('Test');
    };
    final call = Running(g.restore);
    await call.finished;
    await settle(const Duration(milliseconds: 800));
    expect((runs, notes), (2, 1), reason: 'nur der erste Fehler wird gemeldet');
    expect(call.error, isNull);
  });

  test('Eine Einladung, die während eines scheiternden Abgleichs eintrifft, ist danach ohne weiteren Anlass sichtbar', () async {
    const room = '!inv:hs.example';
    final rig = await SessionRig.open(encryptionAvailable: true);
    await rig.login('a');
    rig.g.setContactPolicy(const ContactPolicy(enabled: true));
    await _quiet(rig.g);

    final reached = Completer<void>();
    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    var runs = 0;
    rig.g.debugBeforeRefresh = () async {
      if (++runs > 1) return;
      reached.complete();
      await gate.future;
      throw StateError('Test');
    };
    rig.g.refreshReadStates();
    await reached.future;
    rig.hs.push(
      rig.token,
      syncOf(
        invite: <String, List<Object?>>{
          room: <Object?>[
            stateEvent('m.room.create', uid('x'), <String, Object?>{'room_version': '10'}),
            stateEvent('m.room.member', uid('x'), <String, Object?>{'membership': 'join', 'displayname': 'Oma x'}, key: uid('x')),
            stateEvent('m.room.encryption', uid('x'), <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'}),
            stateEvent('m.room.join_rules', uid('x'), <String, Object?>{'join_rule': 'invite'}),
            stateEvent('m.room.member', uid('x'), <String, Object?>{'membership': 'invite', 'is_direct': true}, key: uid('a')),
          ],
        },
      ),
    );
    await until(() => rig.knows(room), 'die Einladung');
    // Die Sync-Antwort merkt den weiteren Durchlauf entprellt vor; erst danach scheitert der laufende.
    await settle();
    expect(runs, 1, reason: 'Vorbedingung: der erste Durchlauf hält noch');
    gate.complete();
    await _quiet(rig.g);

    expect(rig.g.contactRequests.map((r) => r.fromUserId), <String>[uid('x')]);
    expect(runs, 2);
  });
}

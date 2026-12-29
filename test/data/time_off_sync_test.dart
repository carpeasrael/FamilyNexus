import 'dart:async';

import 'package:family_nexus/domain/calendar_signal.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_matrix.dart';
import '../support/memory_time_off_store.dart';
import '../support/time_off_fixtures.dart';
import '../support/time_off_peer.dart';

/// Ablage, die einen einzelnen Vorgang scheitern lässt.
class _FailingStore extends MemoryTimeOffStore {
  bool failPending = false;

  @override
  Future<List<TimeOff>> pending() async {
    if (failPending) throw StateError('Ablage');
    return super.pending();
  }
}

/// #604, E-121: Sendeschleife, Empfang und Resync.
void main() {
  late FakeMatrixServer server;
  late TimeOffPeer anna; // Moderatorin
  late TimeOffPeer ben;
  late TimeOffPeer cara;
  late FakeRoom room;

  final from = DateTime.utc(2026, 7, 10);
  final to = DateTime.utc(2026, 7, 20);

  setUp(() async {
    server = FakeMatrixServer()
      ..addAccount('anna', 'pw1', displayName: 'Anna')
      ..addAccount('ben', 'pw2', displayName: 'Ben')
      ..addAccount('cara', 'pw3', displayName: 'Cara')
      ..addAccount('dora', 'pw4', displayName: 'Dora');
    anna = await TimeOffPeer.create(server, 'anna', 'pw1', createFamily: 'Familie');
    room = anna.gateway.familyRoom!;
    server
      ..addMember(room, timeOffBen)
      ..addMember(room, timeOffCara);
    ben = await TimeOffPeer.create(server, 'ben', 'pw2', familyRoomId: room.id);
    cara = await TimeOffPeer.create(server, 'cara', 'pw3', familyRoomId: room.id);
  });

  tearDown(() {
    anna.dispose();
    ben.dispose();
    cara.dispose();
  });

  List<TimeOffPeer> others(TimeOffPeer me) => <TimeOffPeer>[anna, ben, cara].where((p) => p != me).toList();
  List<FakeEvent> sent() => server.log.where((e) => e.type == TimeOffCodec.type).toList();
  void setModerator(String user, bool on) {
    room.power[user] = on ? PowerLevels.moderator : 0;
    server.notifyAll();
  }

  Future<TimeOff?> at(TimeOffPeer p, TimeOff t) => p.store.get(t.kind, t.owner, t.id);

  group('Empfang', () {
    test('Ferien, Urlaub und Entfernen erreichen alle, verschlüsselt im Familienraum', () async {
      final h = await anna.service.createHoliday(name: 'Sommerferien', from: from, to: to);
      final l = await ben.service.createLeave(from: from, to: to, name: 'Ostsee');
      await anna.flush(others(anna));
      await ben.flush(others(ben));
      for (final p in <TimeOffPeer>[anna, ben, cara]) {
        expect(await at(p, h), h);
        expect(await at(p, l), l);
        expect(await p.store.pending(), isEmpty, reason: 'Empfangenes wird nicht zurückgesendet');
      }
      await anna.service.removeLeave(timeOffBen, l.id);
      await anna.flush(others(anna));
      expect(await ben.service.isRemoved(timeOffBen, l.id), isTrue);
      expect(await cara.service.isRemoved(timeOffBen, l.id), isTrue);
      expect(sent(), hasLength(3));
      expect(sent().map((e) => e.roomId).toSet(), <String>{room.id});
    });

    test('Ferien und Entfernen eines Mitglieds, fremder Urlaub und Müll werden verworfen; onChanged nur bei Änderung', () async {
      var changes = 0;
      cara.sync.onChanged = () => changes++;
      for (final t in <TimeOff>[holiday(by: timeOffBen), removal(owner: timeOffCara, by: timeOffBen), leave(owner: timeOffAnna, by: timeOffBen)]) {
        server.post(room, timeOffBen, TimeOffCodec.type, TimeOffCodec.encode(t));
      }
      server
        ..post(room, timeOffAnna, TimeOffCodec.type, TimeOffCodec.encode(leave()))
        ..post(room, timeOffAnna, TimeOffCodec.type, <String, Object?>{'v': 'eins'});
      await TimeOffPeer.pumpAll(<TimeOffPeer>[anna, ben, cara]);
      expect(await cara.store.all(), isEmpty);
      expect(cara.sync.rejected, 2, reason: 'gefälschtes by und Müll');
      expect(changes, 0);
      server.post(room, timeOffBen, TimeOffCodec.type, TimeOffCodec.encode(leave()));
      await TimeOffPeer.pumpAll(<TimeOffPeer>[anna, ben, cara]);
      expect(await cara.store.all(), <TimeOff>[leave()]);
      expect(changes, 1);
    });

    test('ohne Familienstand und nach einem Familienwechsel wird nichts gebucht', () async {
      cara.gateway.injectSignal(TimeOffSignal(timeOffBen, server.now(), TimeOffCodec.encode(leave())));
      await cara.sync.idle();
      expect(await cara.store.all(), hasLength(1), reason: 'Kontrolle');
      cara.gateway.detachFamilyRoom();
      cara.gateway.injectSignal(TimeOffSignal(timeOffBen, server.now(), TimeOffCodec.encode(leave(id: timeOffId(2)))));
      await TimeOffPeer.pumpAll(<TimeOffPeer>[cara]);
      final second = server.addFamilyRoom('Zwei', timeOffCara);
      cara.gateway.attachFamilyRoom(second.id);
      cara.gateway.injectSignal(TimeOffSignal(timeOffBen, server.now(), TimeOffCodec.encode(leave(id: timeOffId(3)))));
      await TimeOffPeer.pumpAll(<TimeOffPeer>[cara]);
      expect(await cara.store.all(), hasLength(1));
    });

    test('benannte Grenze: ein leeres Gerät verwirft nach der Herabstufung die Ferien des früheren Moderators', () async {
      setModerator(timeOffAnna, false);
      server.post(room, timeOffAnna, TimeOffCodec.type, TimeOffCodec.encode(holiday()));
      await TimeOffPeer.pumpAll(<TimeOffPeer>[anna, ben, cara]);
      expect(await cara.store.all(), isEmpty);
    });
  });

  group('Senden', () {
    test('Fehler: bleibt in der Warteschlange, zählt als Fehlversuch, geht später hinaus', () async {
      anna.gateway.failPublishes = true;
      final h = await anna.service.createHoliday(name: 'x', from: from, to: to);
      await anna.sync.publishPending();
      expect(await anna.store.pending(), <TimeOff>[h]);
      expect(anna.sync.backoff.blocked, isTrue);
      anna.gateway.failPublishes = false;
      await anna.flush(others(anna));
      expect(await anna.store.pending(), isEmpty);
      expect(await at(ben, h), h);
    });

    test('ein Fehler der Ablage beendet nur den Durchlauf und zählt als Fehlversuch', () async {
      final store = _FailingStore();
      final dora = await TimeOffPeer.create(server, 'dora', 'pw4', createFamily: 'Dora', store: store);
      addTearDown(dora.dispose);
      await dora.service.createLeave(from: from, to: to);
      store.failPending = true;
      await dora.sync.publishPending();
      expect(dora.sync.backoff.blocked, isTrue);
      store.failPending = false;
      await dora.sync.publishPending();
      expect(await store.pending(), isEmpty);
    });

    test('notAllowed aus dem Gateway ist ein Fehlversuch, invalidInput nimmt die Zeile heraus', () async {
      // Der Dienst hält Ben noch für einen Moderator, das Gateway nicht mehr.
      ben.roleOverride = (_) => Role.moderator;
      final h = await ben.service.createHoliday(name: 'x', from: from, to: to);
      await ben.sync.publishPending();
      expect(await ben.store.pending(), <TimeOff>[h]);
      expect(ben.sync.backoff.blocked, isTrue);
      expect(sent(), isEmpty);
      // Fremder Urlaub mit eigenem Bearbeiter kann nur aus einem beschädigten Bestand stammen.
      final broken = leave(owner: timeOffCara, by: timeOffAnna);
      await anna.store.put(broken, publishedVersion: 0);
      await anna.sync.publishPending();
      expect(await anna.store.pending(), isEmpty);
      expect(anna.sync.backoff.blocked, isFalse);
      expect(sent(), isEmpty);
    });

    test('eigener Urlaub geht vor Ferien und Entfernen hinaus, auch wenn er jünger ist', () async {
      await anna.store.put(holiday(at: DateTime.utc(2026, 7, 1)), publishedVersion: 0);
      await anna.store.put(removal(at: DateTime.utc(2026, 7, 2)), publishedVersion: 0);
      await anna.store.put(leave(owner: timeOffAnna, at: DateTime.utc(2026, 7, 3)), publishedVersion: 0);
      await anna.sync.publishPending();
      expect(sent().map((e) => e.content['kind']), <String>['leave', 'holiday', 'removal']);
    });

    test('Zeilen anderer Bearbeiter gehen nie hinaus', () async {
      await anna.store.put(leave(), publishedVersion: 0);
      await anna.sync.publishPending();
      expect(sent(), isEmpty);
      expect(await anna.store.pending(), hasLength(1));
    });

    test('herabgestuft: wartende Ferien und Entfernungen gelten als erledigt, bleiben gespeichert, eigener Urlaub geht hinaus', () async {
      await ben.service.createLeave(from: from, to: to);
      await ben.flush(others(ben));
      final theirs = (await anna.store.all()).single;
      final h = await anna.service.createHoliday(name: 'x', from: from, to: to);
      await anna.service.removeLeave(timeOffBen, theirs.id);
      final own = await anna.service.createLeave(from: from, to: to);
      setModerator(timeOffBen, true);
      setModerator(timeOffAnna, false);
      await anna.flush(others(anna));
      expect(sent().map((e) => (e.sender, e.content['kind'])), <Object?>[(timeOffBen, 'leave'), (timeOffAnna, 'leave')]);
      expect(await at(ben, own), own);
      expect(await anna.store.pending(), isEmpty);
      expect(await anna.store.all(), hasLength(4), reason: 'keine Zeile wird gelöscht');
      expect(await at(anna, h), h);
      expect(await anna.service.isRemoved(timeOffBen, theirs.id), isTrue);

      // Benannte Grenze: wieder Moderatorin, die Ferien gehen erst mit dem nächsten Resync hinaus.
      setModerator(timeOffAnna, true);
      await anna.flush(others(anna));
      expect(await at(ben, h), isNull);
      server.addMember(room, '@dora:fake.test');
      await TimeOffPeer.pumpAll(<TimeOffPeer>[anna]);
      await anna.flush(others(anna));
      expect(await at(ben, h), h);
    });

    test('Rolle unbekannt: Ferien warten weiter, eigener Urlaub geht trotzdem hinaus', () async {
      final h = await anna.service.createHoliday(name: 'x', from: from, to: to);
      final own = await anna.service.createLeave(from: from, to: to);
      anna.roleOverride = (_) => null;
      await anna.flush(others(anna));
      expect(await anna.store.pending(), <TimeOff>[h]);
      expect(sent().single.content['id'], own.id);
      anna.roleOverride = null;
      await anna.flush(others(anna));
      expect(await at(ben, h), h);
    });

    test('vor dem ersten Sync wird nichts gesendet und nichts als erledigt vermerkt', () async {
      await anna.service.createHoliday(name: 'x', from: from, to: to);
      await anna.service.createLeave(from: from, to: to);
      setModerator(timeOffBen, true);
      setModerator(timeOffAnna, false);
      anna.gateway.syncDone = false;
      await anna.sync.publishPending();
      expect(await anna.store.pending(), hasLength(2));
      expect(sent(), isEmpty);
      anna.gateway.syncDone = true;
      await anna.sync.publishPending();
      expect(await anna.store.pending(), isEmpty);
      expect(sent(), hasLength(1));
    });

    test('eine andere Familie: der alte Bestand ruht', () async {
      await anna.service.createLeave(from: from, to: to);
      final second = server.addFamilyRoom('Zwei', timeOffAnna);
      anna.gateway.attachFamilyRoom(second.id);
      await anna.sync.publishPending();
      expect(sent(), isEmpty);
      expect(await anna.store.pending(), hasLength(1));
    });

    test('entfernter eigener Urlaub geht nicht hinaus, ob das Entfernen vor oder nach dem Vormerken kam; seine Löschmarke schon', () async {
      final l = await ben.service.createLeave(from: from, to: to);
      await ben.flush(others(ben));
      final v2 = await ben.service.updateLeave(l.id, from: from, to: to, name: 'Ostsee');
      await anna.service.removeLeave(timeOffBen, l.id);
      await anna.flush(others(anna));
      final before = sent().length;
      await ben.sync.publishPending();
      expect(sent(), hasLength(before), reason: 'v2 wartete, dann kam das Entfernen');
      expect(await ben.store.pending(), isEmpty);
      expect(await at(ben, v2), v2);

      await ben.store.requeueLastEditedBy(timeOffBen);
      await ben.sync.publishPending();
      expect(sent(), hasLength(before), reason: 'auch nicht im Resync');
      expect(await ben.store.pending(), isEmpty);

      await ben.service.deleteLeave(l.id);
      await ben.flush(others(ben));
      expect(sent(), hasLength(before + 1));
      expect((sent().last.content['version'], sent().last.content['deleted'], sent().last.content['name']), (3, true, ''));
      expect((await at(cara, l))!.deleted, isTrue);
    });

    test('eine wartende Löschmarke geht auch hinaus, wenn danach das Entfernen eintrifft', () async {
      final l = await ben.service.createLeave(from: from, to: to);
      await ben.flush(others(ben));
      await ben.service.deleteLeave(l.id);
      await anna.service.removeLeave(timeOffBen, l.id);
      await anna.flush(others(anna));
      await ben.flush(others(ben));
      expect(await ben.store.pending(), isEmpty);
      expect((await at(cara, l))!.deleted, isTrue);
    });

    test('eine Löschmarke, die während des Sendens entsteht, bleibt wartend', () async {
      final l = await ben.service.createLeave(from: from, to: to);
      final gate = ben.gateway.publishGate = Completer<void>();
      final run = ben.sync.publishPending();
      while (ben.gateway.heldPublishes == 0) {
        await Future<void>.delayed(Duration.zero);
      }
      await ben.service.deleteLeave(l.id);
      ben.gateway.publishGate = null;
      gate.complete();
      await run;
      expect((await ben.store.pending()).single.deleted, isTrue);
    });

    test('ein Anstoß während des Sendens löst einen weiteren Durchlauf aus', () async {
      await ben.service.createLeave(from: from, to: to);
      final gate = ben.gateway.publishGate = Completer<void>();
      final run = ben.sync.publishPending();
      while (ben.gateway.heldPublishes == 0) {
        await Future<void>.delayed(Duration.zero);
      }
      await ben.service.createLeave(from: from, to: to, name: 'Zweiter');
      await ben.sync.publishPending();
      ben.gateway.publishGate = null;
      gate.complete();
      await run;
      expect(sent(), hasLength(2));
    });
  });

  group('Resync beim Beitritt', () {
    test('jeder sendet genau, was er zuletzt bearbeitet hat, auch Löschmarken und Entfernungen; dann ist Ruhe', () async {
      setModerator(timeOffCara, true);
      final all = <TimeOffPeer>[anna, ben, cara];
      final h1 = await anna.service.createHoliday(name: 'Von Anna', from: from, to: to);
      final gone = await anna.service.createHoliday(name: 'Weg', from: from, to: to);
      await anna.service.deleteHoliday(gone.id);
      final l1 = await ben.service.createLeave(from: from, to: to);
      final l2 = await ben.service.createLeave(from: from, to: to, name: 'Bleibt');
      for (final p in all) {
        await p.flush(others(p));
      }
      await cara.service.updateHoliday(h1.id, name: 'Von Cara', from: from, to: to);
      await anna.service.removeLeave(timeOffBen, l1.id);
      for (final p in all) {
        await p.flush(others(p));
      }
      final before = sent().length;

      server.addMember(room, '@dora:fake.test');
      final dora = await TimeOffPeer.create(server, 'dora', 'pw4', familyRoomId: room.id);
      addTearDown(dora.dispose);
      for (var round = 0; round < 3; round++) {
        await TimeOffPeer.pumpAll(<TimeOffPeer>[...all, dora]);
        for (final p in all) {
          await p.flush(<TimeOffPeer>[...others(p), dora]);
        }
      }
      final again = sent().skip(before).map((e) => (e.sender, e.content['kind'], e.content['id'], e.content['deleted'])).toList();
      expect(again.toSet(), <Object?>{
        (timeOffAnna, 'holiday', gone.id, true),
        (timeOffAnna, 'removal', l1.id, false),
        (timeOffCara, 'holiday', h1.id, false),
        (timeOffBen, 'leave', l2.id, false),
      });
      expect(again, hasLength(4), reason: 'endlich, kein Hin und Her; der entfernte Urlaub l1 geht nicht hinaus');
      expect((await dora.store.get(TimeOffKind.holiday, '', h1.id))!.name, 'Von Cara');
      expect(await dora.service.isRemoved(timeOffBen, l1.id), isTrue);
    });

    test('Resync, dann herabgestuft: eigene Ferien bleiben gespeichert und gehen nicht hinaus, Fremdes ist nie vorgemerkt', () async {
      final h = await anna.service.createHoliday(name: 'x', from: from, to: to);
      final l = await ben.service.createLeave(from: from, to: to);
      await anna.flush(others(anna));
      await ben.flush(others(ben));
      server.addMember(room, '@dora:fake.test');
      await TimeOffPeer.pumpAll(<TimeOffPeer>[anna]);
      expect(await anna.store.pending(), <TimeOff>[h]);
      setModerator(timeOffBen, true);
      setModerator(timeOffAnna, false);
      final before = sent().length;
      await anna.sync.publishPending();
      expect(sent(), hasLength(before));
      expect((await anna.store.all()).toSet(), <TimeOff>{h, l});
    });
  });

  test('nach dispose sendet weder kick() noch publishPending()', () async {
    await ben.service.createLeave(from: from, to: to);
    ben.dispose();
    ben.sync.kick();
    await ben.sync.publishPending();
    expect(sent(), isEmpty);
  });
}

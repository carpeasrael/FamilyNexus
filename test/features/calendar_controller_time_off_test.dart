import 'dart:async';

import 'package:family_nexus/app/calendar_factory.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/permissions.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:family_nexus/domain/time_off_service.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:family_nexus/features/calendar/calendar_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_matrix.dart';
import '../support/memory_event_store.dart';
import '../support/memory_time_off_store.dart';
import '../support/time_off_fixtures.dart';

/// Ablage, die das Schreiben anhält, solange [gate] offen ist.
class _HoldingStore extends MemoryTimeOffStore {
  Completer<void>? gate;

  @override
  Future<void> put(TimeOff entry, {int? publishedVersion}) async {
    await gate?.future;
    return super.put(entry, publishedVersion: publishedVersion);
  }
}

/// #604, E-121: Factory (eine einzige Bedingung für „freigeschaltet“) und Controller ohne Oberfläche.
void main() {
  setUpAll(TimeZones.ensureInitialized);

  late FakeMatrixServer server;
  late FakeMatrixGateway gateway;
  late FakeRoom room;
  late MemoryTimeOffStore store;

  final from = DateTime.utc(2026, 7, 10);
  final to = DateTime.utc(2026, 7, 12);
  final monthStart = DateTime.utc(2026, 7, 1);
  final monthEnd = DateTime.utc(2026, 7, 31);

  setUp(() async {
    server = FakeMatrixServer()
      ..addAccount('anna', 'pw1', displayName: 'Anna')
      ..addAccount('ben', 'pw2', displayName: 'Ben');
    gateway = server.newDevice();
    await gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'anna', password: 'pw1');
    await gateway.createFamily('Familie');
    room = gateway.familyRoom!;
    server.addMember(room, timeOffBen);
    store = MemoryTimeOffStore();
  });

  CalendarController build({bool? enabled = true, bool withStore = true, bool autoDispose = true, String zone = 'UTC', DateTime? now, Duration? kick}) {
    final c = buildCalendarController(
      store: MemoryEventStore(),
      gateway: gateway,
      userId: gateway.userId!,
      zoneName: zone,
      clock: () => now ?? DateTime.utc(2026, 7, 1, 12),
      retryInterval: const Duration(hours: 1),
      familyRoom: room.id,
      timeOffStore: withStore ? store : null,
      timeOffEnabled: enabled ?? TimeOffFlags.enabled,
      timeOffKickDelay: kick ?? const Duration(hours: 1),
      roleOf: (id) => Permissions.roleOf(gateway.family, id),
    );
    if (autoDispose) addTearDown(c.dispose);
    return c;
  }

  /// Wartet, bis [reached] gilt, höchstens rund eine Sekunde.
  Future<void> until(FutureOr<bool> Function() reached) async {
    for (var i = 0; i < 200 && !await reached(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Set<(DateTime, TimeOffKind, String)> shown(CalendarController c, {Set<String> persons = const <String>{}}) => <(DateTime, TimeOffKind, String)>{
        for (final e in c.timeOffBetween(monthStart, monthEnd, persons: persons).entries)
          for (final h in e.value) (h.day, h.entry.kind, h.entry.owner),
      };

  group('Factory', () {
    test('Schalter aus: kein Dienst, kein Sync, kein Zugriff auf die Ablage, auch nicht beim Laden, Empfangen und Schließen', () async {
      store.entries[(TimeOffKind.holiday, '', timeOffId(1))] = holiday();
      final c = build(enabled: false)..start(familyRoom: room.id);
      expect(c.timeOff, isNull);
      expect(c.timeOffSync, isNull);
      await c.load();
      server.post(room, timeOffBen, TimeOffCodec.type, TimeOffCodec.encode(leave()));
      await Future<void>.delayed(Duration.zero);
      await c.idle();
      expect(c.timeOffBetween(monthStart, monthEnd), isEmpty);
      expect(c.ownRemovedLeaves(), isEmpty);
      expect(store.calls, 0);
    });

    test('ohne Ablage gibt es die Funktion auch mit Schalter nicht', () => expect(build(withStore: false).timeOff, isNull));

    test('die Funktion ist im Standard freigegeben (PR 3)', () {
      expect(TimeOffFlags.enabled, isTrue);
      final c = build(enabled: null);
      expect(c.timeOff, isNotNull);
      expect(c.timeOffSync, isNotNull);
    });

    test('Dienst und Controller rechnen mit demselben „heute“', () {
      final c = build(zone: 'Pacific/Auckland', now: DateTime.utc(2026, 7, 1, 23));
      expect(c.timeOff!.today(), DateTime.utc(2026, 7, 2));
      expect(c.timeOff!.today(), c.today);
    });
  });

  test('anlegen, ändern, löschen: der Kalender zeigt sofort den neuen Stand', () async {
    final c = build()..start(familyRoom: room.id);
    var notified = 0;
    c.addListener(() => notified++);
    final h = await c.createHoliday(name: 'Sommerferien', from: from, to: to);
    final l = await c.createLeave(from: from, to: from);
    expect(shown(c), hasLength(4));
    expect(notified, greaterThan(0));
    await c.updateHoliday(h.id, name: 'Sommer', from: from, to: from);
    await c.updateLeave(l.id, from: to, to: to, name: 'Ostsee');
    expect(shown(c), <Object?>{(from, TimeOffKind.holiday, ''), (to, TimeOffKind.leave, timeOffAnna)});
    await c.deleteHoliday(h.id);
    await c.deleteLeave(l.id);
    expect(shown(c), isEmpty);
  });

  test('jede Änderung stößt das Senden selbst an, ohne eine Meldung des Gateways', () async {
    final c = build(kick: Duration.zero)..start(familyRoom: room.id);
    // Erst Ruhe: Der Anstoß beim Start ist verbraucht, das Gateway meldet nichts mehr.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(server.log.where((e) => e.type == TimeOffCodec.type), isEmpty);
    await c.createLeave(from: from, to: to);
    await until(() async => (await store.pending()).isEmpty);
    expect(server.log.where((e) => e.type == TimeOffCodec.type), hasLength(1));
  });

  test('idle() wartet auf eingegangene Ferien und Urlaube', () async {
    final holding = _HoldingStore();
    store = holding;
    final c = build()..start(familyRoom: room.id);
    await c.load();
    final gate = holding.gate = Completer<void>();
    server.post(room, timeOffBen, TimeOffCodec.type, TimeOffCodec.encode(leave()));
    await Future<void>.delayed(Duration.zero);
    var idle = false;
    final waiting = c.idle().then((_) => idle = true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(idle, isFalse, reason: 'das Schreiben hängt noch');
    gate.complete();
    await waiting;
    expect(holding.entries, hasLength(1));
  });

  test('nach dispose verarbeitet und sendet der Sync nichts mehr', () async {
    final c = build(kick: Duration.zero, autoDispose: false)..start(familyRoom: room.id);
    await c.load();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    c.dispose();
    await store.put(leave(owner: timeOffAnna), publishedVersion: 0);
    final calls = store.calls;
    server.post(room, timeOffBen, TimeOffCodec.type, TimeOffCodec.encode(leave()));
    server.notifyAll();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(store.calls, calls);
    expect(store.entries, hasLength(1));
  });

  test('empfangener Urlaub erscheint ohne eigenes Zutun', () async {
    final c = build()..start(familyRoom: room.id);
    await c.load();
    server.post(room, timeOffBen, TimeOffCodec.type, TimeOffCodec.encode(leave(from: from, to: from)));
    await until(() => shown(c).isNotEmpty);
    expect(shown(c), <Object?>{(from, TimeOffKind.leave, timeOffBen)});
  });

  test('Urlaub nur von Beigetretenen: verschwindet beim Austritt und kommt beim Wiedereintritt ohne Neuladen', () async {
    final c = build();
    await c.timeOff!.applyIncoming(leave(from: from, to: from));
    await c.timeOff!.applyIncoming(holiday(from: from, to: from));
    await c.load();
    final calls = store.calls;
    expect(shown(c), hasLength(2));
    for (final s in <MemberStatus>[MemberStatus.invited, MemberStatus.requested]) {
      room.membership[timeOffBen] = s;
      server.notifyAll();
      expect(shown(c), <Object?>{(from, TimeOffKind.holiday, '')}, reason: '$s');
    }
    room.membership.remove(timeOffBen);
    server.notifyAll();
    expect(shown(c), <Object?>{(from, TimeOffKind.holiday, '')});
    expect(shown(c, persons: <String>{timeOffBen}), <Object?>{(from, TimeOffKind.holiday, '')}, reason: 'auch nicht über den Personenfilter');
    room.membership[timeOffBen] = MemberStatus.joined;
    server.notifyAll();
    expect(shown(c), hasLength(2));
    expect(store.calls, calls);
  });

  test('Personenfilter blendet Urlaub anderer aus, Ferien nie; gleiche Anfrage liefert dieselbe Map', () async {
    final c = build();
    await c.createHoliday(name: 'x', from: from, to: from);
    await c.createLeave(from: from, to: from);
    await c.timeOff!.applyIncoming(leave(from: from, to: from));
    await c.load();
    expect(shown(c), hasLength(3));
    expect(shown(c, persons: <String>{timeOffBen}), <Object?>{(from, TimeOffKind.holiday, ''), (from, TimeOffKind.leave, timeOffBen)});
    expect(shown(c, persons: <String>{'@fremd:fake.test'}), <Object?>{(from, TimeOffKind.holiday, '')});
    expect(identical(c.timeOffBetween(monthStart, monthEnd), c.timeOffBetween(monthStart, monthEnd)), isTrue);
  });

  test('ownRemovedLeaves: nur eigener, entfernter, nicht gelöschter Urlaub; danach löschbar, nicht änderbar, nie im Kalender', () async {
    final c = build();
    final removedLate = await c.createLeave(from: to, to: to, name: 'B');
    final removedEarly = await c.createLeave(from: from, to: from, name: 'A');
    await c.createLeave(from: from, to: from, name: 'bleibt');
    final deleted = await c.createLeave(from: from, to: from, name: 'gelöscht');
    await c.deleteLeave(deleted.id);
    room.power[timeOffBen] = PowerLevels.moderator;
    server.notifyAll();
    for (final id in <String>[removedLate.id, removedEarly.id, deleted.id]) {
      await c.timeOff!.applyIncoming(removal(owner: timeOffAnna, id: id, by: timeOffBen));
    }
    await c.timeOff!.applyIncoming(leave());
    await c.load();
    await c.removeLeave(timeOffBen, timeOffId(1));
    expect(c.ownRemovedLeaves().map((t) => t.name), <String>['A', 'B']);
    expect(shown(c), <Object?>{(from, TimeOffKind.leave, timeOffAnna)}, reason: 'nur „bleibt“');
    await expectLater(
      c.updateLeave(removedLate.id, from: from, to: from),
      throwsA(isA<TimeOffException>().having((e) => e.error, 'error', TimeOffError.notFound)),
    );
    await c.deleteLeave(removedEarly.id);
    await c.deleteLeave(removedLate.id);
    expect(c.ownRemovedLeaves(), isEmpty);
    expect(shown(c), hasLength(1));
  });

  test('nach einer Herabstufung gilt weiter, was gespeichert ist: Ferien sichtbar, entfernter Urlaub ausgeblendet', () async {
    final c = build();
    await c.timeOff!.applyIncoming(leave(from: from, to: from));
    await c.createHoliday(name: 'nie gesendet', from: from, to: from);
    final sent = await c.createHoliday(name: 'verteilt', from: from, to: from);
    await store.markPublished(sent);
    await c.removeLeave(timeOffBen, timeOffId(1));
    room.power[timeOffAnna] = 0;
    server.notifyAll();
    await c.load();
    expect(<String>{for (final h in c.timeOffBetween(from, from)[from]!) h.entry.name}, <String>{'nie gesendet', 'verteilt'});
    expect(shown(c), <Object?>{(from, TimeOffKind.holiday, '')}, reason: 'der entfernte Urlaub bleibt ausgeblendet');
    await expectLater(c.createHoliday(name: 'x', from: from, to: to), throwsA(isA<TimeOffException>()));
  });
}

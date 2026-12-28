import 'dart:async';
import 'dart:ui';

import 'package:family_nexus/core/app_log.dart';
import 'package:family_nexus/data/platform/reminder_scheduler.dart';
import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/reminder_planner.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:family_nexus/features/calendar/calendar_controller.dart';
import 'package:family_nexus/features/reminders/reminder_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_scheduler.dart';
import '../support/test_app.dart';

/// Planer, dessen Abfrage der Berechtigung am Tor hält und danach scheitern kann (#800).
class _GatedScheduler extends FakeReminderScheduler {
  Completer<void>? gate;
  Completer<void>? planGate;
  bool failNext = false;
  bool failAlways = false;
  int calls = 0;
  void Function()? onPermission;

  @override
  Future<void> replaceAll(List<PlannedReminder> planned, {required String title, required String Function(int) bodyFor}) async {
    await planGate?.future;
    return super.replaceAll(planned, title: title, bodyFor: bodyFor);
  }

  @override
  Future<ReminderPermission> permission() async {
    if (++calls < 9) onPermission?.call();
    final fail = failNext || failAlways;
    failNext = false;
    await gate?.future;
    if (fail) throw StateError('Geheimer Titel');
    return super.permission();
  }
}

void main() {
  setUpAll(TimeZones.ensureInitialized);

  final now = DateTime.utc(2026, 3, 20, 10);
  late TestApp app;
  late CalendarController cal;
  late FakeReminderScheduler sched;
  late ReminderCoordinator coord;

  Future<void> setUpApp({String? lang = 'de'}) async {
    app = await buildTestApp(lang: lang, clock: () => now);
    cal = await app.services.calendarBuilder!('@anna:fake.test', null);
    sched = FakeReminderScheduler();
    coord = ReminderCoordinator(
      calendar: cal,
      scheduler: sched,
      settings: app.services.settings,
      deviceLocale: () => const Locale('fr'),
      clock: () => now,
    );
  }

  tearDown(() {
    coord.dispose();
    cal.dispose();
  });

  Future<CalendarEvent> make(String title, {DateTime? start, List<int>? reminders}) => cal.create(
        title: title,
        start: start ?? DateTime.utc(2026, 3, 21, 9),
        end: (start ?? DateTime.utc(2026, 3, 21, 9)).add(const Duration(hours: 1)),
        visibility: EventVisibility.private,
        reminders: reminders,
      );

  test('plant die Standard-Erinnerung mit generischem Text (de)', () async {
    await setUpApp();
    await make('Zahnarzt Dr. Müller, Praxis am Markt');
    await coord.reschedule();
    expect(sched.last, hasLength(1));
    expect(sched.texts.single.title, 'Erinnerung');
    expect(sched.texts.single.body, 'Termin in 10 Minuten');
  });

  test('Datenschutz: kein Titel, Ort oder Notiz in irgendeinem Benachrichtigungstext', () async {
    await setUpApp();
    final e = await cal.create(
      title: 'GEHEIMER-TITEL',
      start: DateTime.utc(2026, 3, 23, 9),
      end: DateTime.utc(2026, 3, 23, 10),
      visibility: EventVisibility.shared,
      location: 'GEHEIMER-ORT',
      note: 'GEHEIME-NOTIZ',
      reminders: <int>[0, 10, 60, 1440],
    );
    await coord.reschedule();
    expect(sched.last, hasLength(4));
    final all = sched.texts.map((t) => '${t.title}|${t.body}').join('\n');
    for (final secret in <String>['GEHEIM', e.title, e.location, e.note, e.id]) {
      expect(all, isNot(contains(secret)));
    }
    expect(sched.texts.map((t) => t.body).toSet(), <String>{
      'Der Termin beginnt jetzt',
      'Termin in 10 Minuten',
      'Termin in 1 Stunde',
      'Termin in 1 Tag',
    });
  });

  test('englische Texte, wenn die App-Sprache Englisch ist; sonst Gerätesprache (fr → en)', () async {
    await setUpApp(lang: 'en');
    await make('x', reminders: <int>[60]);
    await coord.reschedule();
    expect(sched.texts.single.body, 'Event in 1 hour');
    expect(sched.texts.single.title, 'Reminder');
    await app.services.settings.update((s) => s.copyWith(languageCode: null));
    await coord.reschedule();
    expect(sched.texts.single.body, 'Event in 1 hour');
  });

  test('persönliche Erinnerungen ersetzen den Standard; Löschen leert die Planung', () async {
    await setUpApp();
    final e = await make('A', start: DateTime.utc(2026, 3, 23, 9));
    await cal.setReminders(e.id, <int>[1440, 60]);
    await coord.reschedule();
    expect(sched.last.map((r) => r.minutesBefore), <int>[1440, 60]);
    await cal.delete(e.id);
    await coord.reschedule();
    expect(sched.last, isEmpty);
  });

  test('Änderung des Standards in den Einstellungen plant neu', () async {
    await setUpApp();
    await make('A');
    coord.start();
    await app.services.settings.update((s) => s.copyWith(defaultReminderMinutes: <int>[5, 30]));
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(sched.last.map((r) => r.minutesBefore).toSet(), <int>{5, 30});
  });

  test('Serie: jedes Vorkommen wird geplant, vergangene nicht', () async {
    await setUpApp();
    await cal.create(
      title: 'Serie',
      start: DateTime.utc(2026, 3, 1, 9),
      end: DateTime.utc(2026, 3, 1, 10),
      visibility: EventVisibility.private,
    );
    await coord.reschedule();
    expect(sched.last, isEmpty, reason: 'einmaliger Termin in der Vergangenheit');
  });

  test('Berechtigungsstatus wird weitergegeben und kann angefragt werden', () async {
    await setUpApp();
    sched.current = ReminderPermission.notificationsDenied;
    await coord.reschedule();
    expect(coord.permission, ReminderPermission.notificationsDenied);
    await coord.requestPermission();
    expect(coord.permission, ReminderPermission.granted);
    expect(sched.requested, 1);
  });

  test('Neuplanung nach Neustart: frischer Koordinator plant aus dem gespeicherten Bestand', () async {
    await setUpApp();
    await make('A', reminders: <int>[10]);
    coord.dispose();
    final sched2 = FakeReminderScheduler();
    final coord2 = ReminderCoordinator(
      calendar: cal,
      scheduler: sched2,
      settings: app.services.settings,
      deviceLocale: () => const Locale('de'),
      clock: () => now,
    );
    await coord2.reschedule();
    expect(sched2.last, hasLength(1));
    coord2.dispose();
    coord = ReminderCoordinator(calendar: cal, scheduler: sched, settings: app.services.settings, clock: () => now);
  });

  group('#800: vorgemerkte Planung', () {
    late _GatedScheduler gated;

    Future<ReminderCoordinator> open() async {
      await setUpApp();
      gated = _GatedScheduler();
      return ReminderCoordinator(calendar: cal, scheduler: gated, settings: app.services.settings, clock: () => now);
    }

    test('Scheitert die laufende Planung, ist ein inzwischen angelegter Termin danach geplant', () async {
      final c = await open();
      addTearDown(c.dispose);
      gated
        ..gate = Completer<void>()
        ..failNext = true;
      final running = c.reschedule();
      await pumpEventQueue();
      await make('A');
      await c.reschedule(); // kehrt sofort zurück, der Lauf hält noch
      expect(gated.calls, 1);
      gated.gate!.complete();
      await running;
      expect(gated.last, hasLength(1));
      expect(gated.calls, 2);
    });

    test('Ein Fehler ohne Vormerkung erreicht den Aufrufer', () async {
      final c = await open();
      addTearDown(c.dispose);
      gated.failNext = true;
      await expectLater(c.reschedule(), throwsStateError);
      expect(gated.calls, 1);
    });

    test('dispose während der Planung: Es wird nichts mehr geplant, auch nicht das Vorgemerkte', () async {
      final c = await open();
      await make('A');
      gated.gate = Completer<void>();
      final running = c.reschedule();
      await pumpEventQueue();
      await c.reschedule();
      c.dispose();
      gated.gate!.complete();
      await running;
      expect((gated.calls, gated.plans.length), (1, 0));
      await c.reschedule();
      expect(gated.calls, 1, reason: 'auch ein neuer Aufruf beginnt nichts mehr');
    });

    test('Scheitert jede Planung, ist nach zweien Schluss: protokolliert nur der Typ, danach plant ein neuer Auftrag', () async {
      final c = await open();
      addTearDown(c.dispose);
      AppLog.capture = true;
      addTearDown(() {
        AppLog.capture = false;
        AppLog.captured.clear();
      });
      gated
        ..failAlways = true
        ..onPermission = () => c.reschedule().ignore();
      await expectLater(c.reschedule(), throwsStateError);
      expect(gated.calls, 2);
      final lines = AppLog.captured.where((l) => l.contains('reminders')).toList();
      expect(lines, hasLength(2));
      expect(lines.join(), allOf(contains('StateError'), isNot(contains('Geheim'))));
      gated
        ..failAlways = false
        ..onPermission = null;
      await c.reschedule();
      expect(gated.plans, hasLength(1));
    });

    test('dispose, während die Erinnerungen übergeben werden: kein Fehler, kein weiterer Lauf', () async {
      final c = await open();
      gated.planGate = Completer<void>();
      final running = c.reschedule();
      await pumpEventQueue();
      await c.reschedule();
      c.dispose();
      gated.planGate!.complete();
      await running;
      expect(gated.calls, 1);
    });
  });
}

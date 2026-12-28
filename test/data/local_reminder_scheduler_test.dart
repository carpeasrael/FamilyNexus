import 'dart:async';

import 'package:family_nexus/data/platform/reminder_scheduler.dart';
import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/reminder_planner.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

import '../support/test_app.dart';

/// Nachgebautes Plugin: zeichnet Anzeige und Entfernen auf (Linux/Windows halten Erinnerungen selbst).
class _Plugin implements FlutterLocalNotificationsPlugin {
  final List<int> shown = <int>[];
  final List<int> cancelled = <int>[];

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback? onDidReceiveBackgroundNotificationResponse,
  }) async =>
      true;

  @override
  Future<void> show({required int id, String? title, String? body, NotificationDetails? notificationDetails, String? payload}) async =>
      shown.add(id);

  @override
  Future<void> cancel({required int id, String? tag}) async => cancelled.add(id);

  @override
  T? resolvePlatformSpecificImplementation<T extends FlutterLocalNotificationsPlatform>() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Plugin mit Planung im System (Android, iOS, macOS): Mit [manual] hält jede Übergabe an ihrem Eintrag in [calls] und wirkt
/// erst beim Freigeben, also nach einem Löschen, das sie inzwischen überholt hat (ungünstigster Fall, #802).
class _SystemPlugin extends _Plugin {
  bool manual = false;
  final List<({int id, Completer<void> gate})> calls = <({int id, Completer<void> gate})>[];

  /// Hält das Löschen der geplanten vor einer Übergabe an.
  Completer<void>? clearGate;

  /// Hält das Zurücknehmen einer einzelnen an.
  Completer<void>? cancelGate;

  /// Geplant: ID → Titel. Der Titel unterscheidet die Übergaben, die IDs sind bei beiden gleich.
  final Map<int, String?> pending = <int, String?>{};

  @override
  Future<void> cancel({required int id, String? tag}) async {
    await super.cancel(id: id, tag: tag);
    await cancelGate?.future;
    pending.remove(id);
  }

  @override
  Future<void> cancelAll() async => pending.clear();

  @override
  Future<void> cancelAllPendingNotifications() async {
    await clearGate?.future;
    pending.clear();
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    final gate = Completer<void>();
    calls.add((id: id, gate: gate));
    if (!manual) gate.complete();
    await gate.future;
    pending[id] = title;
  }

  /// Gibt alle wartenden und folgenden Übergaben frei.
  void release() {
    manual = false;
    for (final c in calls) {
      if (!c.gate.isCompleted) c.gate.complete();
    }
  }
}

/// #218: Bestätigen entfernt unter Linux/Windows auch die noch nicht gezeigte In-App-Erinnerung.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(TimeZones.ensureInitialized);

  test('dismiss entfernt die gehaltene Erinnerung und die angezeigte Benachrichtigung', () async {
    final plugin = _Plugin();
    final s = LocalReminderScheduler(plugin, true);
    await s.initialize(channelName: 'Erinnerungen', channelDescription: '');
    final fire = DateTime.now().toUtc().add(const Duration(hours: 1));
    PlannedReminder r(int id) => PlannedReminder(id: id, fireAt: fire, eventId: 'e$id', occurrenceStart: fire, minutesBefore: 0);
    await s.replaceAll(<PlannedReminder>[r(1), r(2)], title: 'Erinnerung', bodyFor: (_) => 'jetzt');
    await s.dismiss(1);
    expect(plugin.cancelled, <int>[1]);
    await s.fireDue(fire.add(const Duration(minutes: 1)));
    expect(plugin.shown, <int>[2], reason: 'die bestätigte erscheint nicht mehr');
    await s.cancelAll();
  });

  test('#802: cancelAll leert auch die von der App gehaltenen Erinnerungen (Linux, Windows)', () async {
    final plugin = _SystemPlugin();
    final s = LocalReminderScheduler(plugin, true);
    await s.initialize(channelName: 'Erinnerungen', channelDescription: '');
    final fire = DateTime.now().toUtc().add(const Duration(hours: 1));
    await s.replaceAll(
      <PlannedReminder>[PlannedReminder(id: 1, fireAt: fire, eventId: 'e1', occurrenceStart: fire, minutesBefore: 0)],
      title: 'Erinnerung',
      bodyFor: (_) => 'jetzt',
    );
    await s.cancelAll();
    await s.fireDue(fire.add(const Duration(minutes: 1)));
    expect(plugin.shown, isEmpty);
  });

  group('#802: Löschen während einer Übergabe an das System', () {
    late _SystemPlugin plugin;
    late LocalReminderScheduler s;

    setUp(() async {
      plugin = _SystemPlugin();
      s = LocalReminderScheduler(plugin, false);
      await s.initialize(channelName: 'Erinnerungen', channelDescription: '');
    });

    final fire = DateTime.now().toUtc().add(const Duration(hours: 1));
    Future<void> plan(String title, [List<int> ids = const <int>[1, 2, 3]]) => s.replaceAll(
          <PlannedReminder>[
            for (final id in ids) PlannedReminder(id: id, fireAt: fire, eventId: 'e$id', occurrenceStart: fire, minutesBefore: 0),
          ],
          title: title,
          bodyFor: (_) => 'jetzt',
        );

    test('cancelAll während der ersten Übergabe: keine weitere, auch die laufende bleibt nicht stehen', () async {
      plugin.manual = true;
      final running = plan('alt');
      await pumpEventQueue();
      expect(plugin.calls.map((c) => c.id), <int>[1]);
      final cancelled = s.cancelAll();
      await pumpEventQueue();
      plugin.release();
      await running;
      await cancelled;
      expect(plugin.pending, isEmpty);
      expect(plugin.calls.map((c) => c.id), <int>[1]);
    });

    test('cancelAll während der letzten Übergabe: die geplanten sofort weg, zurückgenommen wird genau die laufende', () async {
      plugin.manual = true;
      final running = plan('alt');
      for (var i = 0; i < 2; i++) {
        await pumpEventQueue();
        plugin.calls[i].gate.complete();
      }
      await pumpEventQueue();
      expect(plugin.pending.keys, <int>[1, 2]);
      s.cancelAll().ignore();
      await pumpEventQueue();
      expect(plugin.pending, isEmpty, reason: 'ohne auf die laufende zu warten');
      plugin.release();
      await running;
      expect(plugin.pending, isEmpty);
      expect(plugin.cancelled, <int>[3]);
    });

    test('cancelAll vor der ersten Übergabe: es beginnt keine', () async {
      final gate = plugin.clearGate = Completer<void>();
      final running = plan('alt');
      await pumpEventQueue();
      final cancelled = s.cancelAll();
      gate.complete();
      await running;
      await cancelled;
      expect(plugin.calls, isEmpty);
      expect(plugin.pending, isEmpty);
    });

    test('cancelAll endet erst, wenn die laufende Übergabe aufgeräumt ist', () async {
      plugin.manual = true;
      final running = plan('alt');
      await pumpEventQueue();
      var done = false;
      final cancelled = s.cancelAll().then((_) => done = true);
      await pumpEventQueue();
      expect(done, isFalse);
      plugin.release();
      await cancelled;
      expect(plugin.pending, isEmpty);
      await running;
    });

    test('neue Übergabe mit denselben IDs, während die alte noch läuft: vollständig neu geplant', () async {
      plugin.manual = true;
      final old = plan('alt');
      await pumpEventQueue();
      s.cancelAll().ignore();
      final fresh = plan('neu');
      await pumpEventQueue();
      // Die jüngste zuerst: Begänne die neue vor dem Ende der alten, räumte die alte sie danach weg.
      for (final c in plugin.calls.reversed.toList()) {
        c.gate.complete();
        await pumpEventQueue();
      }
      plugin.release();
      await old;
      await fresh;
      expect(plugin.pending, <int, String>{1: 'neu', 2: 'neu', 3: 'neu'});
    });

    test('neue Übergabe und Ende von cancelAll warten, bis die alte Erinnerung zurückgenommen ist', () async {
      plugin.manual = true;
      final gate = plugin.cancelGate = Completer<void>();
      final old = plan('alt');
      await pumpEventQueue();
      var done = false;
      final cancelled = s.cancelAll().then((_) => done = true);
      final fresh = plan('neu');
      plugin.release();
      await pumpEventQueue();
      expect(plugin.cancelled, <int>[1]);
      expect(plugin.calls, hasLength(1));
      expect(done, isFalse);
      gate.complete();
      await Future.wait(<Future<void>>[old, cancelled, fresh]);
      expect(plugin.pending, <int, String>{1: 'neu', 2: 'neu', 3: 'neu'});
    });

    test('cancelAll wartet nicht auf eine danach begonnene Übergabe', () async {
      plugin.manual = true;
      var done = false;
      final cancelled = s.cancelAll().then((_) => done = true);
      final fresh = plan('neu');
      await pumpEventQueue();
      expect(plugin.calls, hasLength(1), reason: 'die neue läuft noch');
      expect(done, isTrue);
      plugin.release();
      await cancelled;
      await fresh;
      expect(plugin.pending, <int, String>{1: 'neu', 2: 'neu', 3: 'neu'});
    });

    test('eine noch wartende Übergabe von vor cancelAll plant nichts, die danach schon', () async {
      plugin.manual = true;
      final all = <Future<void>>[plan('eins'), plan('zwei', <int>[4, 5])];
      await pumpEventQueue();
      s.cancelAll().ignore();
      all.add(plan('drei', <int>[6]));
      plugin.release();
      await Future.wait(all);
      expect(plugin.pending, <int, String>{6: 'drei'});
      expect(plugin.calls.map((c) => c.id), <int>[1, 6]);
    });

    test('die laufende Übergabe scheitert nach cancelAll: zurückgenommen, die nächste plant vollständig', () async {
      plugin.manual = true;
      final old = plan('alt');
      await pumpEventQueue();
      s.cancelAll().ignore();
      final fresh = plan('neu');
      plugin.calls.single.gate.completeError(StateError('System'));
      await pumpEventQueue();
      expect(plugin.cancelled, <int>[1]);
      plugin.release();
      await old;
      await fresh;
      expect(plugin.pending, <int, String>{1: 'neu', 2: 'neu', 3: 'neu'});
    });

    test('ein Fehler ohne cancelAll nimmt nichts zurück und hält die nächste Übergabe nicht auf', () async {
      plugin.manual = true;
      final failed = plan('alt');
      await pumpEventQueue();
      plugin.calls.single.gate.completeError(StateError('System'));
      await failed;
      expect(plugin.cancelled, isEmpty);
      plugin.release();
      await plan('neu');
      expect(plugin.pending, <int, String>{1: 'neu', 2: 'neu', 3: 'neu'});
    });

    test('zwei überlappende Übergaben ohne cancelAll: Es gilt der zweite Plan', () async {
      plugin.manual = true;
      final all = <Future<void>>[plan('eins'), plan('zwei', <int>[3, 4])];
      await pumpEventQueue();
      plugin.release();
      await Future.wait(all);
      expect(plugin.pending, <int, String>{3: 'zwei', 4: 'zwei'});
    });

    /// App mit offenen Familiendiensten, deren erste von drei Übergaben gerade läuft.
    Future<TestApp> handingOver() async {
      final now = DateTime.now().toUtc();
      final app = await buildTestApp(clock: () => now, reminderScheduler: s);
      await app.services.openCalendar();
      await app.services.calendar!.create(
        title: 'Termin',
        start: now.add(const Duration(days: 1)),
        end: now.add(const Duration(days: 1, hours: 1)),
        visibility: EventVisibility.private,
        reminders: <int>[0, 10, 60],
      );
      plugin.manual = true;
      app.services.reminders!.reschedule().ignore();
      await pumpEventQueue();
      expect(plugin.calls, hasLength(1));
      return app;
    }

    test('Abmelden während der Übergabe: keine Erinnerung bleibt geplant', () async {
      final app = await handingOver();
      app.services.closeCalendar(cancelReminders: true);
      await pumpEventQueue();
      plugin.release();
      await pumpEventQueue();
      expect(plugin.pending, isEmpty);
      expect(plugin.calls, hasLength(1));
    });

    test('bloßes Schließen während der Übergabe: alle Erinnerungen bleiben geplant', () async {
      final app = await handingOver();
      app.services.closeCalendar();
      await pumpEventQueue();
      plugin.release();
      await pumpEventQueue();
      expect(plugin.pending, hasLength(3));
    });
  });
}

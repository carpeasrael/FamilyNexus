import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/data/platform/reminder_scheduler.dart';
import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/recurrence.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/features/calendar/event_editor_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import '../support/fake_matrix.dart';
import '../support/memory_event_store.dart';
import '../support/test_app.dart';

final DateTime _now = DateTime.utc(2026, 3, 20, 10); // 11:00 in Berlin

/// Ablage, die auf Wunsch beim Schreiben scheitert (#409), wie ein voller oder gesperrter Speicher.
class _FailingEventStore extends MemoryEventStore {
  bool failing = false;

  @override
  Future<void> put(CalendarEvent event, {CalendarEvent? replaced, int? publishedVersion}) {
    if (failing) throw StateError('Ablage nicht beschreibbar');
    return super.put(event, replaced: replaced, publishedVersion: publishedVersion);
  }
}

Future<TestApp> _app() => buildTestApp(clock: () => _now);

Future<void> _start(WidgetTester tester, TestApp app, {String? tab}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FamilyNexusApp(services: app.services));
  await tester.pumpAndSettle();
  if (tab != null) {
    await tester.tap(navTab(tab));
    await tester.pumpAndSettle();
  }
}

Future<FakeMatrixGateway> _joinBen(TestApp app) async {
  final ben = app.server.newDevice();
  await ben.login(server: ServerUrl.tryParse(app.server.host)!, username: 'ben', password: 'geheim456');
  final room = app.gateway.familyRoom!;
  app.server.addMember(room, '@ben:fake.test');
  ben.attachFamilyRoom(room.id);
  return ben;
}

void main() {
  testWidgets('Schließen der Oberfläche entfernt geplante Erinnerungen NICHT (nur Abmeldung)', (tester) async {
    final app = await _app();
    await _start(tester, app);
    await app.services.calendar!.create(
      title: 'Bleibt',
      start: DateTime.utc(2026, 3, 22, 9),
      end: DateTime.utc(2026, 3, 22, 10),
      visibility: EventVisibility.private,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(app.scheduler.cancelled, 0);
    expect(app.scheduler.last, isNotEmpty);
  });

  group('Termin anlegen über das Formular', () {
    testWidgets('geteilter Termin erscheint im Kalender und wird in den Familienraum gesendet', (tester) async {
      final app = await _app();
      await _start(tester, app, tab: 'Kalender');
      await tester.tap(find.byTooltip('Neuer Termin'));
      await tester.pumpAndSettle();
      expect(find.text('Neuer Termin'), findsWidgets);
      await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Elternabend');
      // Standard ist privat; Teilen ist eine bewusste Entscheidung.
      expect(find.text('Nur für dich, verschlüsselt zwischen deinen eigenen Geräten. Wird nie an die Familie gesendet.'), findsOneWidget);
      await tester.tap(find.text('Geteilt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      expect(find.text('Elternabend'), findsOneWidget);
      expect(find.text('Geteilt'), findsWidgets, reason: 'Sichtbarkeit als Text, nicht nur Farbe');
      final stored = (await app.events.all()).single;
      expect(stored.title, 'Elternabend');
      expect(stored.isShared, isTrue);
      expect(stored.start, DateTime.utc(2026, 3, 20, 11)); // 12:00 Berlin = 11:00Z
      await tester.pump(const Duration(seconds: 1));
      await app.services.calendar!.sync.publishPending();
      expect(app.server.log.where((e) => e.type == 'de.inneso.familynexus.event'), hasLength(1));
    });

    testWidgets('privater Termin wird nur in den privaten Raum gesendet', (tester) async {
      final app = await _app();
      await _start(tester, app, tab: 'Kalender');
      await tester.tap(find.byTooltip('Neuer Termin'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Arzt');
      expect(find.text('Nur für dich, verschlüsselt zwischen deinen eigenen Geräten. Wird nie an die Familie gesendet.'), findsOneWidget);
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      await app.services.calendar!.sync.publishPending();
      expect(app.server.log.where((e) => e.type == 'de.inneso.familynexus.event'), isEmpty);
      expect(app.server.log.where((e) => e.type == 'de.inneso.familynexus.private_event'), hasLength(1));
      expect(find.text('Privat'), findsWidgets);
    });

    testWidgets('#409: Scheitert die Ablage, zeigt der Editor eine Meldung und bleibt bedienbar', (tester) async {
      final store = _FailingEventStore();
      final app = await buildTestApp(clock: () => _now, eventStore: store);
      await _start(tester, app, tab: 'Kalender');
      await tester.tap(find.byTooltip('Neuer Termin'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Elternabend');
      store.failing = true;
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'keine unbehandelte Ausnahme aus dem Speichern-Knopf');
      expect(find.text('Der Termin konnte nicht gespeichert werden.'), findsOneWidget);
      expect(find.byType(EventEditorScreen), findsOneWidget, reason: 'Eingaben bleiben erhalten');
      expect(await app.events.all(), isEmpty);

      // Der Knopf ist wieder bedienbar; ein zweiter Versuch ohne Fehler speichert.
      store.failing = false;
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(find.byType(EventEditorScreen), findsNothing);
      expect((await app.events.all()).single.title, 'Elternabend');
    });

    testWidgets('leerer Titel und Ende vor Beginn werden abgelehnt', (tester) async {
      final app = await _app();
      await _start(tester, app, tab: 'Kalender');
      await tester.tap(find.byTooltip('Neuer Termin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(find.text('Bitte einen Titel eingeben.'), findsOneWidget);
      expect(await app.events.all(), isEmpty);
    });

    group('#34: Ende wandert mit dem Beginn; Fehler am Zeitfeld', () {
      /// Uhrzeit über die Tastatureingabe des Zeitwählers setzen.
      Future<void> pickTime(WidgetTester tester, String current, int hour, int minute) async {
        await tester.tap(find.widgetWithText(OutlinedButton, current));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.keyboard_outlined));
        await tester.pumpAndSettle();
        final fields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
        await tester.enterText(fields.at(0), hour.toString().padLeft(2, '0'));
        await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }

      /// 24-Stunden-Anzeige wie auf deutsch eingestellten Geräten (sonst arbeitet der Zeitwähler mit AM/PM).
      void use24h(WidgetTester tester) {
        tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
        addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
      }

      testWidgets('Beginn verschoben: Dauer bleibt, auch über Mitternacht hinweg', (tester) async {
        use24h(tester);
        final app = await _app();
        await _start(tester, app, tab: 'Kalender');
        await tester.tap(find.byTooltip('Neuer Termin'));
        await tester.pumpAndSettle();
        await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Spieleabend');
        // Vorschlag 12:00–13:00 (jetzt 11:00 Berlin).
        await pickTime(tester, '12:00', 23, 0);
        expect(find.widgetWithText(OutlinedButton, '00:00'), findsOneWidget, reason: 'Ende 00:00 am Folgetag');
        await pickTime(tester, '23:00', 21, 0);
        expect(find.widgetWithText(OutlinedButton, '22:00'), findsOneWidget);
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        final e = (await app.events.all()).single;
        expect((e.start, e.end), (DateTime.utc(2026, 3, 20, 20), DateTime.utc(2026, 3, 20, 21)), reason: '21–22 Uhr, nicht bis Mitternacht');
      });

      testWidgets('#64: 12-Stunden-Gerät, App deutsch: Texteingabe nimmt 21 an', (tester) async {
        tester.platformDispatcher.alwaysUse24HourFormatTestValue = false;
        addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
        final app = await _app();
        await _start(tester, app, tab: 'Kalender');
        await tester.tap(find.byTooltip('Neuer Termin'));
        await tester.pumpAndSettle();
        await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Abends');
        await pickTime(tester, '12:00', 21, 0);
        expect(find.text('Geben Sie eine gültige Uhrzeit ein'), findsNothing);
        expect(find.widgetWithText(OutlinedButton, '21:00'), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, '22:00'), findsOneWidget);
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        final e = (await app.events.all()).single;
        expect(e.start, DateTime.utc(2026, 3, 20, 20), reason: '21:00 Berlin');
      });

      testWidgets('#56: Ende = Beginn wird nicht gespeichert; danach wandert das Ende mit einer Stunde', (tester) async {
        use24h(tester);
        final app = await _app();
        await _start(tester, app, tab: 'Kalender');
        await tester.tap(find.byTooltip('Neuer Termin'));
        await tester.pumpAndSettle();
        await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Ohne Dauer');
        await pickTime(tester, '13:00', 12, 0); // Ende = Beginn 12:00
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        expect(find.text('Das Ende muss nach dem Beginn liegen.'), findsOneWidget);
        expect(await app.events.all(), isEmpty);
        // Beginn und Ende zeigen jetzt beide 12:00; das erste Feld ist der Beginn.
        await tester.tap(find.widgetWithText(OutlinedButton, '12:00').first);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.keyboard_outlined));
        await tester.pumpAndSettle();
        final fields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
        await tester.enterText(fields.at(0), '15');
        await tester.enterText(fields.at(1), '00');
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(OutlinedButton, '16:00'), findsOneWidget, reason: 'Ende wandert mit, eine Stunde');
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        final e = (await app.events.all()).single;
        expect(e.end.difference(e.start), const Duration(hours: 1));
      });

      testWidgets('#63: Detailseite zeigt nach dem Bearbeiten die neue Uhrzeit', (tester) async {
        use24h(tester);
        final app = await _app();
        await _start(tester, app, tab: 'Kalender');
        await app.services.calendar!.create(
          title: 'Sport',
          start: DateTime.utc(2026, 3, 20, 17), // 18:00 Berlin
          end: DateTime.utc(2026, 3, 20, 18),
          visibility: EventVisibility.private,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sport'));
        await tester.pumpAndSettle();
        expect(find.text('18:00 – 19:00'), findsOneWidget);
        await tester.tap(find.byTooltip('Termin bearbeiten'));
        await tester.pumpAndSettle();
        await pickTime(tester, '18:00', 20, 0);
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        expect(find.text('20:00 – 21:00'), findsOneWidget);
        expect(find.text('18:00 – 19:00'), findsNothing);
        // Ganztägig: Detail zeigt „Ganztägig“ statt der Uhrzeit.
        await tester.tap(find.byTooltip('Termin bearbeiten'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ganztägig'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        expect(find.text('20:00 – 21:00'), findsNothing);
        expect(find.text('Ganztägig'), findsWidgets);
      });

      testWidgets('Ende vor Beginn: Meldung direkt bei den Zeitfeldern', (tester) async {
        use24h(tester);
        final app = await _app();
        await _start(tester, app, tab: 'Kalender');
        await tester.tap(find.byTooltip('Neuer Termin'));
        await tester.pumpAndSettle();
        await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Falsch herum');
        await pickTime(tester, '13:00', 10, 0);
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        final msg = find.text('Das Ende muss nach dem Beginn liegen.');
        expect(msg, findsOneWidget);
        expect(await app.events.all(), isEmpty);
        expect(tester.getTopLeft(msg).dy, lessThan(tester.getTopLeft(find.text('Sichtbarkeit')).dy),
            reason: 'nicht erst am Formularende');
      });

      group('#264: Ganztägig nach 22 Uhr endet am selben Tag', () {
        final DateTime late = DateTime.utc(2026, 3, 20, 21, 30); // 22:30 in Berlin

        /// Neuer Termin um 22:30: Vorschlag 23:00–00:00 (Ende am Folgetag).
        Future<TestApp> openLate(WidgetTester tester, String title) async {
          use24h(tester);
          final app = await buildTestApp(clock: () => late);
          await _start(tester, app, tab: 'Kalender');
          await tester.tap(find.byTooltip('Neuer Termin'));
          await tester.pumpAndSettle();
          await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), title);
          expect(find.widgetWithText(OutlinedButton, '23:00'), findsOneWidget);
          expect(find.widgetWithText(OutlinedButton, '00:00'), findsOneWidget);
          return app;
        }

        Future<void> toggleAllDay(WidgetTester tester) async {
          await tester.tap(find.text('Ganztägig'));
          await tester.pumpAndSettle();
        }

        Future<void> save(WidgetTester tester) async {
          await tester.tap(find.text('Speichern'));
          await tester.pumpAndSettle();
        }

        testWidgets('Ganztägig an: Beginn und Ende am selben Tag', (tester) async {
          final app = await openLate(tester, 'Ausflug');
          await toggleAllDay(tester);
          await save(tester);
          final e = (await app.events.all()).single;
          expect(e.allDay, isTrue);
          expect((e.start, e.end), (DateTime.utc(2026, 3, 20), DateTime.utc(2026, 3, 20)), reason: 'ein Tag, nicht zwei');
        });

        testWidgets('Ganztägig an und wieder aus: 23:00–00:00 bleibt gültig', (tester) async {
          final app = await openLate(tester, 'Hin und her');
          await toggleAllDay(tester);
          await toggleAllDay(tester);
          expect(find.widgetWithText(OutlinedButton, '23:00'), findsOneWidget);
          expect(find.widgetWithText(OutlinedButton, '00:00'), findsOneWidget);
          await save(tester);
          expect(find.text('Das Ende muss nach dem Beginn liegen.'), findsNothing);
          final e = (await app.events.all()).single;
          expect(e.allDay, isFalse);
          expect((e.start, e.end), (DateTime.utc(2026, 3, 20, 22), DateTime.utc(2026, 3, 20, 23)));
        });

        testWidgets('Ende selbst gewählt: Ganztägig behält das Enddatum', (tester) async {
          final app = await openLate(tester, 'Bewusst bis morgen');
          await pickTime(tester, '00:00', 0, 0); // Ende von Hand bestätigt
          await toggleAllDay(tester);
          await save(tester);
          final e = (await app.events.all()).single;
          expect((e.start, e.end), (DateTime.utc(2026, 3, 20), DateTime.utc(2026, 3, 21)));
        });

        testWidgets('bestehender mehrtägiger Termin wird durch Ganztägig nicht verkürzt', (tester) async {
          use24h(tester);
          final app = await buildTestApp(clock: () => late);
          await _start(tester, app, tab: 'Kalender');
          await app.services.calendar!.create(
            title: 'Reise',
            start: DateTime.utc(2026, 3, 20, 17),
            end: DateTime.utc(2026, 3, 22, 9),
            visibility: EventVisibility.private,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Reise').first);
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Termin bearbeiten'));
          await tester.pumpAndSettle();
          await toggleAllDay(tester);
          await save(tester);
          final e = (await app.events.all()).single;
          expect(e.allDay, isTrue);
          expect((e.start, e.end), (DateTime.utc(2026, 3, 20), DateTime.utc(2026, 3, 22)));
        });

        testWidgets('Weg aus dem Issue: Beginn auf übermorgen, dann Ganztägig', (tester) async {
          final app = await openLate(tester, 'Übermorgen');
          // Erstes OutlinedButton im Formular ist das Datum des Beginns.
          await tester.tap(find.byType(OutlinedButton).first);
          await tester.pumpAndSettle();
          await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.text('22')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();
          await toggleAllDay(tester);
          await save(tester);
          final e = (await app.events.all()).single;
          expect(e.allDay, isTrue);
          expect((e.start, e.end), (DateTime.utc(2026, 3, 22), DateTime.utc(2026, 3, 22)), reason: 'ein Tag, nicht zwei');
        });
      });
    });

    group('#263: Zeitwähler markiert beim Fokus den Wert (Desktop)', () {
      final desktop = const TargetPlatformVariant(<TargetPlatform>{TargetPlatform.windows, TargetPlatform.linux, TargetPlatform.macOS});

      /// Editor öffnen, Zeitwähler für den Beginn (Vorschlag 12:00) in der Texteingabe; liefert die beiden Felder.
      Future<Finder> openTimeInput(WidgetTester tester) async {
        tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
        addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
        final app = await _app();
        await _start(tester, app, tab: 'Kalender');
        await tester.tap(find.byTooltip('Neuer Termin'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(OutlinedButton, '12:00'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.keyboard_outlined));
        await tester.pumpAndSettle();
        return find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
      }

      /// Das Eingabefeld mit dem Fokus, jedes Mal neu gesucht (nach dem Sprung ins Minutenfeld ist es ein anderes).
      EditableText focused(WidgetTester tester) => tester.widget<EditableText>(
          find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasPrimaryFocus));

      /// Tippen wie über die Tastatur: ersetzt nur die Auswahl, die Eingabefilter des Felds greifen (anders als enterText).
      Future<void> type(WidgetTester tester, String digits) async {
        for (final d in digits.split('')) {
          final v = focused(tester).controller.value;
          final sel = v.selection;
          tester.testTextInput.updateEditingValue(TextEditingValue(
            text: sel.textBefore(v.text) + d + sel.textAfter(v.text),
            selection: TextSelection.collapsed(offset: sel.start + d.length),
          ));
          await tester.pump();
        }
      }

      bool allSelected(TextEditingValue v) =>
          v.text.isNotEmpty && v.selection.start == 0 && v.selection.end == v.text.length;

      String text(WidgetTester tester, Finder field) => tester.widget<TextField>(field).controller!.text;

      testWidgets('Klick ins Stundenfeld markiert; 2,1 ergibt 21, Minuten 3,0 ergeben 30', (tester) async {
        final fields = await openTimeInput(tester);
        await tester.tap(fields.at(0), kind: PointerDeviceKind.mouse);
        await tester.pump();
        expect(allSelected(focused(tester).controller.value), isTrue, reason: 'Wert „12“ markiert');
        await type(tester, '21');
        expect(text(tester, fields.at(0)), '21');
        // Nach zwei Ziffern springt der Fokus ins Minutenfeld; auch dort ist der Wert markiert.
        final minute = focused(tester);
        expect(minute.controller, same(tester.widget<TextField>(fields.at(1)).controller));
        expect(allSelected(minute.controller.value), isTrue, reason: 'Wert „00“ markiert');
        await type(tester, '30');
        expect(text(tester, fields.at(1)), '30');
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(OutlinedButton, '21:30'), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, '22:30'), findsOneWidget, reason: 'Ende wandert mit');
      }, variant: desktop);

      testWidgets('Rückkehr ins Fenster markiert nicht', (tester) async {
        final fields = await openTimeInput(tester);
        await tester.tap(fields.at(0), kind: PointerDeviceKind.mouse);
        await tester.pump();
        await type(tester, '2');
        expect(text(tester, fields.at(0)), '2');
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        final v = focused(tester).controller.value;
        expect(v.selection, const TextSelection.collapsed(offset: 1), reason: 'Cursor hinter der 2, nicht markiert');
        await type(tester, '1');
        expect(text(tester, fields.at(0)), '21');
      }, variant: desktop);

      testWidgets('erneuter Klick ins schon aktive Feld markiert nicht', (tester) async {
        final fields = await openTimeInput(tester);
        await tester.tap(fields.at(0), kind: PointerDeviceKind.mouse);
        await tester.pump();
        expect(allSelected(focused(tester).controller.value), isTrue);
        await tester.pump(const Duration(seconds: 1)); // kein Doppelklick
        await tester.tap(fields.at(0), kind: PointerDeviceKind.mouse);
        await tester.pump();
        expect(allSelected(focused(tester).controller.value), isFalse, reason: 'kein Fokuswechsel');
      }, variant: desktop);

      testWidgets('Android: Fokus markiert nicht (bekannte Grenze, E-20)', (tester) async {
        final fields = await openTimeInput(tester);
        await tester.tap(fields.at(0));
        await tester.pump();
        expect(allSelected(focused(tester).controller.value), isFalse);
      }, variant: TargetPlatformVariant.only(TargetPlatform.android));

      test('Plattformwahl: nur Desktop, nicht im Web', () {
        for (final p in TargetPlatform.values) {
          final desktopPlatform = p == TargetPlatform.windows || p == TargetPlatform.linux || p == TargetPlatform.macOS;
          expect(selectAllOnTimeFieldFocus(p, isWeb: false), desktopPlatform, reason: '$p');
          expect(selectAllOnTimeFieldFocus(p, isWeb: true), isFalse, reason: 'Web: $p');
        }
      });
    });

    testWidgets('Wiederholung: wöchentlich mit Anzahl', (tester) async {
      final app = await _app();
      await _start(tester, app, tab: 'Kalender');
      await tester.tap(find.byTooltip('Neuer Termin'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Turnen');
      await tester.ensureVisible(find.text('Wöchentlich'));
      await tester.tap(find.text('Wöchentlich'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Nach Anzahl'));
      await tester.tap(find.text('Nach Anzahl'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Anzahl'), '3');
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      final e = (await app.events.all()).single;
      expect(e.recurrence.frequency, Frequency.weekly);
      expect(e.recurrence.count, 3);
    });
  });

  group('Ansichten', () {
    Future<CalendarEvent> seed(TestApp app) => app.services.calendarBuilder!('@anna:fake.test', null).then((c) async {
          final e = await c.service.create(
            title: 'Zahnarzt',
            start: DateTime.utc(2026, 3, 20, 13),
            end: DateTime.utc(2026, 3, 20, 14),
            timeZone: 'Europe/Berlin',
            visibility: EventVisibility.shared,
          );
          c.dispose();
          return e;
        });

    for (final view in <String>['Tag', 'Woche', 'Monat', 'Agenda']) {
      testWidgets('Ansicht „$view“ zeigt den Termin von heute', (tester) async {
        final app = await _app();
        await seed(app);
        await _start(tester, app, tab: 'Kalender');
        await tester.tap(find.widgetWithText(ButtonSegment<Object?>, view).evaluate().isEmpty ? find.text(view).first : find.text(view).first);
        await tester.pumpAndSettle();
        expect(find.text('Zahnarzt'), findsOneWidget, reason: view);
        expect(find.textContaining('14:00 – 15:00'), findsOneWidget);
      });
    }

    testWidgets('Personenfilter blendet Termine anderer aus', (tester) async {
      final app = await _app();
      final ben = await _joinBen(app);
      await seed(app);
      final room = app.gateway.familyRoom!;
      expect(room.membership['@ben:fake.test'], MemberStatus.joined);
      // Bens Termin per Signal-Pfad einspielen
      final c = await app.services.calendarBuilder!('@anna:fake.test', null);
      c.dispose();
      await _start(tester, app, tab: 'Kalender');
      final cal = app.services.calendar!;
      await cal.service.applyIncoming(CalendarEvent(
        id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        ownerId: '@ben:fake.test',
        title: 'Fußball',
        start: DateTime.utc(2026, 3, 20, 15),
        end: DateTime.utc(2026, 3, 20, 16),
        timeZone: 'Europe/Berlin',
        updatedAt: DateTime.utc(2026, 3, 1),
        visibility: EventVisibility.shared,
      ));
      await cal.load();
      await tester.pumpAndSettle();
      expect(find.text('Zahnarzt'), findsOneWidget);
      expect(find.text('Fußball'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, 'Ben'));
      await tester.pumpAndSettle();
      expect(find.text('Zahnarzt'), findsNothing);
      expect(find.text('Fußball'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, 'Alle'));
      await tester.pumpAndSettle();
      expect(find.text('Zahnarzt'), findsOneWidget);
      expect(ben.userId, '@ben:fake.test');
    });
  });

  group('Personenfilter nach Wegfall des Mitglieds (#155)', () {
    Future<void> seedBenFilter(WidgetTester tester, TestApp app) async {
      await _joinBen(app);
      final c = await app.services.calendarBuilder!('@anna:fake.test', null);
      c.dispose();
      await _start(tester, app, tab: 'Kalender');
      await app.services.calendar!.create(
        title: 'Zahnarzt',
        start: DateTime.utc(2026, 3, 20, 13),
        end: DateTime.utc(2026, 3, 20, 14),
        visibility: EventVisibility.shared,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Ben'));
      await tester.pumpAndSettle();
      expect(find.text('Zahnarzt'), findsNothing, reason: 'gefiltert auf Ben');
    }

    for (final view in <String>['Tag', 'Woche', 'Monat', 'Agenda']) {
      testWidgets('$view: nach dem Entfernen von Ben sind eigene Termine wieder sichtbar', (tester) async {
        final app = await _app();
        await seedBenFilter(tester, app);
        await tester.tap(find.text(view).first);
        await tester.pumpAndSettle();
        expect(find.text('Zahnarzt'), findsNothing, reason: '$view: Filter wirkt bei zwei Mitgliedern');

        await app.gateway.removeMember('@ben:fake.test');
        await tester.pumpAndSettle();
        expect(find.byType(FilterChip), findsNothing, reason: 'keine Filterleiste bei einem Mitglied');
        expect(find.text('Zahnarzt'), findsOneWidget, reason: '$view: Filter wirkt nicht mehr');
        // Die Wochenansicht nennt leere Tage einzeln „Keine Termine“; sonst darf es keine Leermeldung geben.
        if (view != 'Woche') expect(find.text('Keine Termine'), findsNothing);
      });
    }

    testWidgets('drei Mitglieder, nur das ausgeschiedene gewählt: Leiste bleibt, „Alle“ ist markiert', (tester) async {
      final app = await _app();
      app.server.addAccount('carl', 'geheim789', displayName: 'Carl');
      await seedBenFilter(tester, app);
      final carl = app.server.newDevice();
      await carl.login(server: ServerUrl.tryParse(app.server.host)!, username: 'carl', password: 'geheim789');
      final room = app.gateway.familyRoom!;
      app.server.addMember(room, '@carl:fake.test');
      carl.attachFamilyRoom(room.id);
      await tester.pumpAndSettle();
      expect(find.text('Zahnarzt'), findsNothing, reason: 'Auswahl {Ben} gilt bei drei Mitgliedern');

      await app.gateway.removeMember('@ben:fake.test');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilterChip, 'Carl'), findsOneWidget, reason: 'zwei Mitglieder: Leiste bleibt');
      expect(tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Alle')).selected, isTrue);
      expect(find.text('Zahnarzt'), findsOneWidget);
    });

    testWidgets('tritt Ben wieder bei, gilt die frühere Auswahl wieder', (tester) async {
      final app = await _app();
      await seedBenFilter(tester, app);
      await app.gateway.removeMember('@ben:fake.test');
      await tester.pumpAndSettle();
      expect(find.text('Zahnarzt'), findsOneWidget);

      await _joinBen(app);
      await tester.pumpAndSettle();
      expect(find.text('Zahnarzt'), findsNothing, reason: 'Auswahl {Ben} gilt wieder');
      expect(find.widgetWithText(FilterChip, 'Alle'), findsOneWidget);
    });
  });

  group('Detail, Zusage, Löschen', () {
    testWidgets('Zusage wird lokal gespeichert und an die Familie gesendet', (tester) async {
      final app = await _app();
      await _joinBen(app);
      await _start(tester, app, tab: 'Kalender');
      final cal = app.services.calendar!;
      final e = await cal.create(
        title: 'Grillen',
        start: DateTime.utc(2026, 3, 20, 16),
        end: DateTime.utc(2026, 3, 20, 18),
        visibility: EventVisibility.shared,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Grillen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zusagen'));
      await tester.pumpAndSettle();
      expect(cal.myRsvp(e.id), RsvpStatus.accepted);
      await cal.sync.publishPending();
      expect(app.server.log.where((x) => x.type == 'de.inneso.familynexus.rsvp'), hasLength(1));
      await tester.tap(find.text('Vielleicht'));
      await tester.pumpAndSettle();
      expect(cal.myRsvp(e.id), RsvpStatus.maybe);
    });

    testWidgets('Fremde Termine sind schreibgeschützt', (tester) async {
      final app = await _app();
      await _start(tester, app, tab: 'Kalender');
      final cal = app.services.calendar!;
      await cal.service.applyIncoming(CalendarEvent(
        id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        ownerId: '@ben:fake.test',
        title: 'Bens Termin',
        start: DateTime.utc(2026, 3, 20, 15),
        end: DateTime.utc(2026, 3, 20, 16),
        timeZone: 'Europe/Berlin',
        updatedAt: DateTime.utc(2026, 3, 1),
        visibility: EventVisibility.shared,
      ));
      await cal.load();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bens Termin'));
      await tester.pumpAndSettle();
      expect(find.text('Nur der Ersteller und Moderatoren können diesen Termin ändern.'), findsOneWidget);
      expect(find.byTooltip('Termin bearbeiten'), findsNothing);
      expect(find.byTooltip('Termin löschen'), findsNothing);
    });

    testWidgets('Einzelnes Vorkommen einer Serie löschen erzeugt eine Ausnahme', (tester) async {
      final app = await _app();
      await _start(tester, app, tab: 'Kalender');
      final cal = app.services.calendar!;
      final e = await cal.create(
        title: 'Chor',
        start: DateTime.utc(2026, 3, 20, 17),
        end: DateTime.utc(2026, 3, 20, 18),
        visibility: EventVisibility.private,
        recurrence: const Recurrence(frequency: Frequency.weekly, count: 3),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chor'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Termin löschen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nur dieses'));
      await tester.pumpAndSettle();
      final after = (await app.events.get(e.id))!;
      expect(after.deleted, isFalse);
      expect(after.recurrence.exdates, <String>{'2026-03-20'});
      expect(after.version, 2);
    });

    testWidgets('Löschen entfernt den Termin und bietet Rückmeldung', (tester) async {
      final app = await _app();
      await _start(tester, app, tab: 'Kalender');
      final cal = app.services.calendar!;
      await cal.create(
        title: 'Einmalig',
        start: DateTime.utc(2026, 3, 20, 17),
        end: DateTime.utc(2026, 3, 20, 18),
        visibility: EventVisibility.shared,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Einmalig'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Termin löschen'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Löschen'));
      await tester.pumpAndSettle();
      expect(find.text('Einmalig'), findsNothing);
      expect((await app.events.all()).single.deleted, isTrue);
    });
  });

  group('Chat-Karte', () {
    testWidgets('geteilter Termin als Karte im Chat mit direkter Zu-/Absage', (tester) async {
      final app = await _app();
      await _start(tester, app);
      final cal = app.services.calendar!;
      final e = await cal.create(
        title: 'Pizzaabend',
        start: DateTime.utc(2026, 3, 21, 17),
        end: DateTime.utc(2026, 3, 21, 19),
        visibility: EventVisibility.shared,
      );
      await cal.shareInChat(e);
      await tester.tap(navTab('Chat'));
      await tester.pumpAndSettle();
      expect(find.text('Pizzaabend'), findsWidgets);
      await tester.tap(find.text('Absagen').last);
      await tester.pumpAndSettle();
      expect(cal.myRsvp(e.id), RsvpStatus.declined);
    });

    testWidgets('private Termine lassen sich nicht im Chat teilen', (tester) async {
      final app = await _app();
      await _start(tester, app);
      final cal = app.services.calendar!;
      final e = await cal.create(
        title: 'Geheim',
        start: DateTime.utc(2026, 3, 21, 17),
        end: DateTime.utc(2026, 3, 21, 19),
        visibility: EventVisibility.private,
      );
      await expectLater(cal.shareInChat(e), throwsA(anything));
      expect(app.gateway.messages, isEmpty);
    });
  });

  group('Heute', () {
    testWidgets('#119 B7: die Karte zählt nur den Bereich Familie (familyUnreadCount), nicht alle Gespräche', (tester) async {
      final app = await _app();
      final ben = await _joinBen(app);
      await _start(tester, app);
      await ben.sendMessage('Hallo');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(app.gateway.unreadCount, 1);
      expect(app.gateway.familyUnreadCount, 1, reason: 'ohne Kontakte gleich');
      app.gateway.familyUnreadOverride = 3;
      app.gateway.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('3 ungelesene Nachrichten'), findsOneWidget, reason: 'Heute liest familyUnreadCount');
      expect(find.text('1 ungelesene Nachricht'), findsNothing);
    });

    testWidgets('zeigt nächste Termine, geplante Erinnerungen und ungelesene Nachrichten', (tester) async {
      final app = await _app();
      final ben = await _joinBen(app);
      await _start(tester, app);
      final cal = app.services.calendar!;
      await cal.create(
        title: 'Schwimmen',
        start: DateTime.utc(2026, 3, 21, 8),
        end: DateTime.utc(2026, 3, 21, 9),
        visibility: EventVisibility.shared,
      );
      await ben.sendMessage('Hallo');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Schwimmen'), findsOneWidget);
      expect(find.text('1 ungelesene Nachricht'), findsOneWidget);
      expect(find.text('1 Erinnerung geplant'), findsOneWidget);
      await tester.tap(find.text('Chat öffnen'));
      await tester.pumpAndSettle();
      expect(app.gateway.unreadCount, 0);
    });

    testWidgets('Hinweis und „Erlauben“, wenn Benachrichtigungen blockiert sind', (tester) async {
      final app = await _app();
      app.scheduler.current = ReminderPermission.notificationsDenied;
      await _start(tester, app);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Benachrichtigungen sind blockiert. Ohne sie erscheinen keine Erinnerungen.'), findsOneWidget);
      await tester.tap(find.text('Erlauben'));
      await tester.pumpAndSettle();
      expect(app.scheduler.requested, 1);
    });

    testWidgets('#317: Hinweis-Karte hat eigene Überschrift, „Erinnerungen“ steht auf „Heute“ nur einmal', (tester) async {
      final app = await _app();
      app.scheduler.current = ReminderPermission.notificationsDenied;
      await _start(tester, app);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Erinnerungen'), findsOneWidget);
      expect(find.text('Berechtigung fehlt'), findsOneWidget);
      await tester.tap(find.text('Übersicht'));
      await tester.pumpAndSettle();
      // Übersicht: „Erinnerungen“ nur in der AppBar, die Hinweis-Karte heißt „Berechtigung fehlt“.
      expect(find.text('Erinnerungen'), findsOneWidget);
      expect(find.text('Berechtigung fehlt'), findsOneWidget);
    });

    testWidgets('#57: „Erlauben“ ohne Wirkung → „Einstellungen öffnen“; nach der Rückkehr verschwindet der Hinweis', (tester) async {
      final app = await _app();
      app.scheduler
        ..current = ReminderPermission.notificationsDenied
        ..grantOnRequest = false; // System zeigt keinen Dialog
      await _start(tester, app);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Erlauben'));
      await tester.pumpAndSettle();
      expect(find.textContaining('in den Geräteeinstellungen ausgeschaltet'), findsOneWidget);
      await tester.tap(find.text('Einstellungen öffnen'));
      await tester.pumpAndSettle();
      expect(app.scheduler.settingsOpened, 1);

      app.scheduler.current = ReminderPermission.granted; // dort erlaubt
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Einstellungen öffnen'), findsNothing);
      expect(find.text('Erlauben'), findsNothing);
    });

    testWidgets('#57: ohne Weg in die Einstellungen (z. B. Android) bleibt „Erlauben“', (tester) async {
      final app = await _app();
      app.scheduler
        ..current = ReminderPermission.notificationsDenied
        ..grantOnRequest = false
        ..settingsAvailable = false;
      await _start(tester, app);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Erlauben'));
      await tester.pumpAndSettle();
      expect(find.text('Erlauben'), findsOneWidget);
      expect(find.text('Einstellungen öffnen'), findsNothing);
    });
  });
}

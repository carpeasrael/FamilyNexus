import 'dart:async';

import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:family_nexus/features/calendar/time_off_dialog.dart';
import 'package:family_nexus/features/calendar/time_off_screen.dart';
import 'package:family_nexus/l10n/app_delegates.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/semantics_snapshot.dart';
import '../support/time_off_app.dart';
import '../support/time_off_fixtures.dart';

DateTime july(int day) => DateTime.utc(2026, 7, day);

Future<void> openScreen(WidgetTester tester) async {
  await openSettings(tester);
  await tester.tap(find.widgetWithText(ListTile, 'Ferien und Urlaub'));
  await tester.pumpAndSettle();
  expect(find.byType(TimeOffScreen), findsOneWidget);
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Wählt im Datumsdialog einen Tag des angezeigten Monats.
Future<void> pickDay(WidgetTester tester, String field, int day) async {
  await tapAndSettle(tester, find.widgetWithText(ListTile, field));
  await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.text('$day')));
  await tapAndSettle(tester, find.text('OK'));
}

Finder inDialog(Finder what) => find.descendant(of: find.byType(AlertDialog), matching: what);

/// Datum am Feld [field] des Dialogs.
String dateOf(WidgetTester tester, String field) =>
    ((tester.widget<ListTile>(inDialog(find.widgetWithText(ListTile, field)))).subtitle! as Text).data!;

/// #604, E-121: Pflege von Ferien und Urlaub unter „Einstellungen“. Heute ist der 3. Juli 2026.
void main() {
  setUpAll(TimeZones.ensureInitialized);

  group('Eingabeprüfung', () {
    TimeOffFormError? check(TimeOffKind kind, String name, DateTime from, DateTime to) => checkTimeOffForm(kind: kind, name: name, from: from, to: to);

    test('Name: bei Ferien Pflicht, bei Urlaub optional, keine Steuerzeichen', () {
      expect(check(TimeOffKind.holiday, ' ', july(1), july(1)), TimeOffFormError.nameEmpty);
      expect(check(TimeOffKind.leave, '', july(1), july(1)), isNull);
      expect(check(TimeOffKind.leave, 'a\u202Eb', july(1), july(1)), TimeOffFormError.nameInvalid);
    });

    test('Zeitraum: Ende nicht vor Anfang, höchstens 366 Tage', () {
      expect(check(TimeOffKind.leave, '', july(2), july(1)), TimeOffFormError.order);
      expect(check(TimeOffKind.leave, '', july(1), july(1).add(const Duration(days: 365))), isNull);
      expect(check(TimeOffKind.leave, '', july(1), july(1).add(const Duration(days: 366))), TimeOffFormError.tooLong);
    });
  });

  group('Speichern im Dialog', () {
    // Seite über der Startseite, darauf der Dialog; [save] endet erst, wenn der Test es sagt.
    Future<Completer<void>> openDialog(WidgetTester tester) async {
      final done = Completer<void>();
      await tester.pumpWidget(const MaterialApp(
        locale: Locale('de'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Text('Start'),
      ));
      tester.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showTimeOffDialog(context, kind: TimeOffKind.leave, today: july(3), save: (_, _, _) => done.future),
                child: const Text('Seite'),
              ),
            ),
          ));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Seite'));
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'wartet auf das Speichern');
      return done;
    }

    testWidgets('schließt sich nach dem Speichern; bis dahin sind Speichern und Datum gesperrt', (tester) async {
      final done = await openDialog(tester);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Von')).onTap, isNull);
      done.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Seite'), findsOneWidget);
    });

    testWidgets('„Abbrechen“ während des Speicherns schließt nur den Dialog, nicht die Seite darunter', (tester) async {
      final done = await openDialog(tester);
      await tester.tap(find.text('Abbrechen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'blendet noch aus');
      done.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Seite'), findsOneWidget);
    });
  });

  group('Einstieg', () {
    timeOffTest('Kachel unter „Kalender“ in den Einstellungen, kein Knopf im Kalender', (tester) async {
      await openTimeOffApp(tester);
      await openCalendarTab(tester);
      expect(find.byTooltip('Ferien und Urlaub'), findsNothing);
      expect(find.byIcon(Icons.beach_access), findsNothing);
      await openSettings(tester);
      expect(find.byType(TimeOffSettingsTile), findsOneWidget);
    });

    timeOffTest('ohne Freigabe weder Abschnitt noch Kachel', (tester) async {
      await openTimeOffApp(tester, enabled: false);
      await openSettings(tester);
      expect(find.byType(TimeOffSettingsTile), findsNothing);
      expect(find.text('Ferien und Urlaub'), findsNothing);
    });
  });

  group('Ferien', () {
    timeOffTest('Moderator: anlegen, ändern, löschen', (tester) async {
      final app = await openTimeOffApp(tester);
      await openScreen(tester);
      expect(find.text('Ferien pflegen die Moderatoren.'), findsNothing);
      expect(find.text('Noch keine Ferien eingetragen.'), findsOneWidget);

      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Ferien anlegen'));
      expect(find.text('Alle Familienmitglieder sehen deinen Urlaub.'), findsOneWidget, reason: 'nur im Bildschirm, nicht im Dialog der Ferien');
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.text('Bitte einen Namen eingeben.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Sommerferien');
      await tester.pump();
      expect(find.text('Bitte einen Namen eingeben.'), findsNothing);
      expect(dateOf(tester, 'Von'), '03.07.2026');
      expect(dateOf(tester, 'Bis'), '03.07.2026');
      await pickDay(tester, 'Von', 6);
      expect(dateOf(tester, 'Bis'), '06.07.2026', reason: '„bis“ folgt „von“, solange es nicht gewählt ist');
      await pickDay(tester, 'Bis', 20);
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.text('Eintrag gespeichert.'), findsOneWidget);
      expect(find.text('06.07.2026 – 20.07.2026'), findsOneWidget);
      final created = app.timeOffStore.entries.values.single;
      expect((created.kind, created.name, created.from, created.to), (TimeOffKind.holiday, 'Sommerferien', july(6), july(20)));

      await tapAndSettle(tester, find.byTooltip('Ferien ändern'));
      expect(find.widgetWithText(TextField, 'Sommerferien'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Große Ferien');
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.text('Große Ferien'), findsOneWidget);
      expect(app.timeOffStore.entries.values.single.version, 2);

      await tapAndSettle(tester, find.byTooltip('Ferien löschen'));
      expect(find.text('„Große Ferien“ (06.07.2026 – 20.07.2026) für alle Familienmitglieder löschen?'), findsOneWidget);
      await tapAndSettle(tester, find.text('Abbrechen'));
      expect(find.text('Große Ferien'), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip('Ferien löschen'));
      await tapAndSettle(tester, inDialog(find.text('Löschen')));
      expect(find.text('Große Ferien'), findsNothing);
      expect(app.timeOffStore.entries.values.single.deleted, isTrue);
    });

    timeOffTest('Mitglied: nur lesen, mit Hinweis; nach Ernennung erscheinen die Aktionen', (tester) async {
      final app = await openTimeOffApp(tester, moderator: false, entries: <TimeOff>[holiday(by: timeOffBen)]);
      await openScreen(tester);
      expect(find.text('Sommerferien'), findsOneWidget);
      expect(find.text('Ferien pflegen die Moderatoren.'), findsOneWidget);
      expect(find.text('Ferien anlegen'), findsNothing);
      expect(find.byTooltip('Ferien ändern'), findsNothing);
      expect(find.byTooltip('Ferien löschen'), findsNothing);
      app.gateway.familyRoom!.power[timeOffAnna] = 50;
      app.server.notifyAll();
      await tester.pumpAndSettle();
      expect(find.text('Ferien anlegen'), findsOneWidget);
      expect(find.byTooltip('Ferien ändern'), findsOneWidget);
      expect(find.byTooltip('Ferien löschen'), findsOneWidget);
    });

    timeOffTest('nach Beginn sortiert, Vergangenes eingeklappt; heute endend gilt als laufend', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[
        holiday(id: timeOffId(1), name: 'Herbst', from: DateTime.utc(2026, 10, 1), to: DateTime.utc(2026, 10, 9)),
        holiday(id: timeOffId(2), name: 'Endet heute', from: july(1), to: july(3)),
        holiday(id: timeOffId(3), name: 'Ostern', from: DateTime.utc(2026, 4, 1), to: DateTime.utc(2026, 4, 9)),
      ]);
      await openScreen(tester);
      expect(tester.getTopLeft(find.text('Endet heute')).dy, lessThan(tester.getTopLeft(find.text('Herbst')).dy));
      expect(find.text('Ostern'), findsNothing);
      await tapAndSettle(tester, find.text('Vergangen (1)'));
      expect(find.text('Ostern'), findsOneWidget);
    });

    timeOffTest('Dialogfehler: Ende vor Anfang', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: july(10), to: july(12))]);
      await openScreen(tester);
      await tapAndSettle(tester, find.byTooltip('Ferien ändern'));
      await pickDay(tester, 'Von', 20);
      expect(dateOf(tester, 'Bis'), '12.07.2026', reason: 'beim Ändern bleibt „bis“ stehen');
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.text('Das Ende darf nicht vor dem Anfang liegen.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(app.timeOffStore.entries.values.single.version, 1);
    });

    timeOffTest('Dialogfehler: unzulässige Zeichen, mehr als 366 Tage', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: DateTime.utc(2025, 7, 1), to: july(1).add(const Duration(days: 20)))]);
      await openScreen(tester);
      await tapAndSettle(tester, find.byTooltip('Ferien ändern'));
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.text('Höchstens 366 Tage sind möglich.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'a\u202Eb');
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.text('Der Name enthält unzulässige Zeichen.'), findsOneWidget);
    });

    timeOffTest('Herabstufung bei offenem Dialog: Meldung im Dialog, danach keine Aktionen mehr', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[holiday()]);
      await openScreen(tester);
      await tapAndSettle(tester, find.byTooltip('Ferien ändern'));
      app.gateway.familyRoom!.power[timeOffAnna] = 0;
      app.server.notifyAll();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Eintrag gespeichert.'), findsNothing);
      expect(app.timeOffStore.entries.values.single.version, 1);
      await tapAndSettle(tester, find.text('Abbrechen'));
      expect(find.byTooltip('Ferien ändern'), findsNothing);
      expect(find.text('Ferien anlegen'), findsNothing);
      expect(find.text('Ferien pflegen die Moderatoren.'), findsOneWidget);
    });

    timeOffTest('Datumsdialog öffnet sich auch an den Rändern des gültigen Bereichs', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[
        leave(owner: timeOffAnna, id: timeOffId(1), name: 'spät', from: DateTime.utc(2099, 12, 31), to: DateTime.utc(2100)),
        leave(owner: timeOffAnna, id: timeOffId(2), name: 'früh', from: DateTime.utc(2000), to: DateTime.utc(2000)),
      ]);
      await openScreen(tester);
      Future<void> expectPicker(String field) async {
        await tapAndSettle(tester, find.widgetWithText(ListTile, field));
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tapAndSettle(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('Abbrechen')));
      }

      await tapAndSettle(tester, find.byTooltip('Urlaub ändern'));
      await expectPicker('Bis');
      await tapAndSettle(tester, find.text('Abbrechen'));
      await tapAndSettle(tester, find.text('Vergangen (1)'));
      await tapAndSettle(tester, find.byTooltip('Urlaub ändern').last);
      expect(dateOf(tester, 'Von'), '01.01.2000');
      await expectPicker('Von');
    });

    timeOffTest('Grenze erreicht: Meldung im Dialog, Eingabe bleibt, nichts gespeichert', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[
        for (var i = 1; i <= TimeOff.maxActiveLeaves; i++) leave(owner: timeOffAnna, id: timeOffId(i)),
      ], size: const Size(900, 9000));
      await openScreen(tester);
      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Urlaub anlegen'));
      await tester.enterText(find.byType(TextField), 'Einer zu viel');
      await tapAndSettle(tester, find.text('Speichern'));
      expect(inDialog(find.text('Es sind keine weiteren Einträge möglich.')), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Einer zu viel'), findsOneWidget);
      expect(app.timeOffStore.entries, hasLength(TimeOff.maxActiveLeaves));
    });
  });

  group('Urlaub', () {
    timeOffTest('Mitglied: eigenen anlegen (Hinweis nur beim ersten), ändern, löschen; fremder nur lesbar', (tester) async {
      final app = await openTimeOffApp(tester, moderator: false, entries: <TimeOff>[leave(name: 'Ostsee')]);
      await openScreen(tester);
      expect(find.text('Ben · Ostsee'), findsOneWidget);
      expect(find.text('Entfernen'), findsNothing);
      expect(find.byTooltip('Urlaub ändern'), findsNothing);
      expect(find.byTooltip('Urlaub löschen'), findsNothing);

      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Urlaub anlegen'));
      expect(inDialog(find.text('Alle Familienmitglieder sehen deinen Urlaub.')), findsOneWidget);
      await tapAndSettle(tester, find.text('Speichern'));
      final own = app.timeOffStore.entries.values.singleWhere((t) => t.owner == timeOffAnna);
      expect((own.name, own.from, own.to), ('', july(3), july(3)), reason: 'ohne Namen erlaubt');
      expect(find.text('03.07.2026'), findsOneWidget);

      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Urlaub anlegen'));
      expect(inDialog(find.text('Alle Familienmitglieder sehen deinen Urlaub.')), findsNothing);
      await tapAndSettle(tester, find.text('Abbrechen'));

      await tapAndSettle(tester, find.byTooltip('Urlaub ändern'));
      await tester.enterText(find.byType(TextField), 'Balkon');
      await tapAndSettle(tester, find.text('Speichern'));
      expect(find.text('Balkon'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Urlaub löschen'));
      await tapAndSettle(tester, inDialog(find.text('Löschen')));
      expect(find.text('Balkon'), findsNothing);
      expect(find.text('Du hast noch keinen Urlaub eingetragen.'), findsOneWidget);
      expect(find.text('Ben · Ostsee'), findsOneWidget, reason: 'der fremde bleibt');
    });

    timeOffTest('Moderator: fremden Urlaub nur entfernen, mit Bestätigung', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[leave(from: july(10), to: july(12))]);
      await openScreen(tester);
      expect(find.byTooltip('Urlaub ändern'), findsNothing);
      expect(find.byTooltip('Urlaub löschen'), findsNothing);
      await tapAndSettle(tester, find.text('Entfernen'));
      expect(find.text('Urlaub von Ben (10.07.2026 – 12.07.2026) in der Familie ausblenden? Das lässt sich nicht rückgängig machen.'), findsOneWidget);
      await tapAndSettle(tester, inDialog(find.text('Abbrechen')));
      expect(find.text('Ben'), findsOneWidget);
      expect(app.timeOffStore.entries, hasLength(1));
      await tapAndSettle(tester, find.text('Entfernen'));
      await tapAndSettle(tester, inDialog(find.text('Entfernen')));
      expect(find.text('Urlaub entfernt.'), findsOneWidget);
      expect(find.text('Ben'), findsNothing);
      expect(app.timeOffStore.entries[(TimeOffKind.removal, timeOffBen, timeOffId(1))], isNotNull);
      expect(find.text('Von einem Moderator ausgeblendet'), findsNothing, reason: 'fremder Urlaub steht dort nie');
    });

    timeOffTest('entfernter eigener Urlaub: eingeklappter Abschnitt, nur „Löschen“', (tester) async {
      final app = await openTimeOffApp(tester, moderator: false, entries: <TimeOff>[
        leave(owner: timeOffAnna, name: 'Ostsee'),
        removal(owner: timeOffAnna, by: timeOffBen),
      ]);
      await openScreen(tester);
      expect(find.text('Ostsee'), findsNothing, reason: 'eingeklappt');
      expect(find.text('1 Eintrag'), findsOneWidget);
      await tapAndSettle(tester, find.text('Von einem Moderator ausgeblendet'));
      expect(find.text('Ostsee'), findsOneWidget);
      expect(find.text('In der Familie ausgeblendet. Löschen entfernt ihn auch auf Geräten, die ihn noch zeigen.'), findsOneWidget);
      expect(find.byTooltip('Urlaub ändern'), findsNothing);
      await tapAndSettle(tester, find.byTooltip('Urlaub löschen'));
      await tapAndSettle(tester, inDialog(find.text('Löschen')));
      expect(find.text('Von einem Moderator ausgeblendet'), findsNothing);
      expect(app.timeOffStore.entries[(TimeOffKind.leave, timeOffAnna, timeOffId(1))]!.deleted, isTrue);
    });

    timeOffTest('Hinweis „alle sehen“ im Dialog nicht, wenn es schon einen ausgeblendeten Urlaub gibt', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[leave(owner: timeOffAnna), removal(owner: timeOffAnna, by: timeOffBen)]);
      await openScreen(tester);
      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Urlaub anlegen'));
      expect(inDialog(find.text('Alle Familienmitglieder sehen deinen Urlaub.')), findsNothing);
    });

    timeOffTest('Austritt bei offenem Bildschirm: Urlaub wandert zu den Ausgetretenen', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[leave(name: 'Ostsee')]);
      await openScreen(tester);
      expect(find.text('Ben · Ostsee'), findsOneWidget);
      await app.gateway.removeMember(timeOffBen);
      await tester.pumpAndSettle();
      expect(find.text('Ben · Ostsee'), findsNothing);
      expect(find.text('Urlaub der anderen'), findsNothing);
      expect(find.text('Ausgetretene (1 Eintrag)'), findsOneWidget);
    });

    // E-115: Neben einem ExpansionTile dürfen Texte nicht zusammenlaufen; je Eintrag ein Knoten, direkt danach seine Aktion.
    for (final platform in <TargetPlatform>[TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS]) {
      timeOffTest('Vorlesestruktur: Aktionen stehen direkt hinter ihrem Eintrag (${platform.name})', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        final handle = tester.ensureSemantics();
        try {
          await openTimeOffApp(tester, entries: <TimeOff>[
            for (var i = 1; i <= 2; i++) ...<TimeOff>[
              leave(owner: timeOffCara, id: timeOffId(i), name: 'Berge $i', from: july(10 + i), to: july(10 + i)),
              leave(owner: timeOffAnna, id: timeOffId(i), name: 'See $i', from: july(20 + i), to: july(20 + i)),
              removal(owner: timeOffAnna, id: timeOffId(i), by: timeOffBen),
            ],
          ]);
          await openScreen(tester);
          await tapAndSettle(tester, find.text('Von einem Moderator ausgeblendet'));
          await tapAndSettle(tester, find.text('Ausgetretene (2 Einträge)'));
          // Ohne die Ansage des Zustands („Maximiert“), die material_ui je Plattform anders einbaut.
          final snap = <String>[
            for (final s in semanticsSnapshot(tester, find.byType(TimeOffScreen)))
              if (!s.endsWith(' live')) s.replaceFirst(RegExp(r' H=[\s\S]* tap$'), ' tap'),
          ];
          final start = snap.indexWhere((s) => s.contains('Von einem Moderator ausgeblendet'));
          expect(start, isNonNegative);
          // Danach folgt nur noch die Titelleiste.
          expect(snap.sublist(start + 1, snap.indexWhere((s) => s.contains('Zurück'))), <String>[
            'L=In der Familie ausgeblendet. Löschen entfernt ihn auch auf Geräten, die ihn noch zeigen.',
            'L=See 1 | 21.07.2026',
            'T=Urlaub löschen button tap',
            'L=See 2 | 22.07.2026',
            'T=Urlaub löschen button tap',
            'L=Ausgetretene (2 Einträge) tap',
            'L=$timeOffCara · Berge 1 | 11.07.2026',
            'L=Entfernen button tap',
            'L=$timeOffCara · Berge 2 | 12.07.2026',
            'L=Entfernen button tap',
          ]);
        } finally {
          handle.dispose();
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }

    timeOffTest('en: Pflege mit Datumsformat der Sprache', (tester) async {
      await openTimeOffApp(tester, lang: 'en', entries: <TimeOff>[leave(from: july(10), to: july(12)), holiday(name: 'Summer')]);
      await openSettings(tester, menu: 'Open menu', label: 'Settings');
      await tapAndSettle(tester, find.widgetWithText(ListTile, 'Holidays and leave'));
      expect(find.text('07/10/2026 – 07/12/2026'), findsOneWidget);
      await tapAndSettle(tester, find.text('Remove'));
      expect(find.text('Hide Ben’s leave (07/10/2026 – 07/12/2026) in the family? This cannot be undone.'), findsOneWidget);
    });

    timeOffTest('ohne entfernten eigenen Urlaub kein Abschnitt', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[leave(owner: timeOffAnna), leave(), removal()]);
      await openScreen(tester);
      expect(find.text('Von einem Moderator ausgeblendet'), findsNothing);
      expect(find.text('Ben'), findsNothing, reason: 'entfernter fremder Urlaub steht in keiner Liste');
    });

    timeOffTest('Ausgetretene: nur für Moderatoren, nur nicht entfernte, Benutzer-ID statt Name', (tester) async {
      final app = await openTimeOffApp(tester, members: const <String>[timeOffBen], entries: <TimeOff>[
        leave(owner: timeOffCara, id: timeOffId(1), name: 'Berge'),
        leave(owner: timeOffCara, id: timeOffId(2), name: 'schon entfernt'),
        removal(owner: timeOffCara, id: timeOffId(2)),
      ]);
      await openScreen(tester);
      expect(find.textContaining('Berge'), findsNothing, reason: 'eingeklappt');
      await tapAndSettle(tester, find.text('Ausgetretene (1 Eintrag)'));
      expect(find.text('$timeOffCara · Berge'), findsOneWidget);
      expect(find.textContaining('schon entfernt'), findsNothing);
      expect(find.byTooltip('Urlaub ändern'), findsNothing);
      await tapAndSettle(tester, find.text('Entfernen'));
      await tapAndSettle(tester, inDialog(find.text('Entfernen')));
      expect(find.textContaining('Ausgetretene'), findsNothing);
      expect(app.timeOffStore.entries[(TimeOffKind.removal, timeOffCara, timeOffId(1))], isNotNull);
    });

    timeOffTest('Ausgetretene: Mitglied sieht den Abschnitt nicht', (tester) async {
      await openTimeOffApp(tester, moderator: false, entries: <TimeOff>[leave(owner: timeOffCara)]);
      await openScreen(tester);
      expect(find.textContaining('Ausgetretene'), findsNothing);
      expect(find.textContaining(timeOffCara), findsNothing);
    });

    timeOffTest('320 px und 200 % Schrift: nichts läuft über', (tester) async {
      await openTimeOffApp(tester, size: const Size(320, 6000), textScale: 2, entries: <TimeOff>[
        holiday(name: 'Ein sehr langer Name für die Sommerferien der Familie'),
        leave(owner: timeOffAnna, name: 'Ein sehr langer Name für den eigenen Urlaub an der See'),
        leave(name: 'Ein sehr langer Name für den Urlaub von Ben an der See'),
      ]);
      await openScreen(tester);
      expect(find.byTooltip('Ferien löschen').hitTestable(), findsOneWidget);
      expect(find.text('Entfernen').hitTestable(), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip('Urlaub ändern'));
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });
}

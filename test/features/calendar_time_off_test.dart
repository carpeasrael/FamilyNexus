import 'package:family_nexus/domain/anniversaries.dart';
import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:family_nexus/features/calendar/widgets/time_off_marks.dart';
import 'package:family_nexus/ui/theme/tokens.dart';
import 'package:flutter/foundation.dart' show describeIdentity;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';
import '../support/time_off_app.dart';
import '../support/time_off_fixtures.dart';

DateTime july(int day) => DateTime.utc(2026, 7, day);

const List<String> _weekdays = <String>['Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag'];

/// Monatszelle zum [day]. Juli 2026.
Finder cell(int day) => dateCell('${_weekdays[july(day).weekday - 1]}, $day. Juli 2026');

/// Monatszelle, deren Beschriftung mit [date] beginnt.
Finder dateCell(String date) => find.descendant(
      of: find.byType(GridView),
      matching: find.byWidgetPredicate((w) => w is Semantics && (w.properties.label?.startsWith('$date,') ?? false)),
    );

String labelOf(WidgetTester tester, Finder cell) => tester.widget<Semantics>(cell).properties.label!;

Finder inCell(Finder cell, Finder what) => find.descendant(of: cell, matching: what);

Finder iconIn(Finder cell, IconData icon) => inCell(cell, find.byIcon(icon));

Finder barIn(Finder cell) => inCell(cell, find.byKey(TimeOffStrip.selectionKey));

Container frameOf(WidgetTester tester, Finder cell) =>
    tester.widget<Container>(inCell(cell, find.byWidgetPredicate((w) => w is Container && w.margin == const EdgeInsets.all(2))));

BoxDecoration decorationOf(WidgetTester tester, Finder cell) => frameOf(tester, cell).decoration! as BoxDecoration;

AuroraTokens tokensOf(WidgetTester tester) => AuroraTokens.of(tester.element(find.byType(GridView)));

/// Texte der Zeilen von oben nach unten.
List<String> bannerTexts(WidgetTester tester) => <String>[
      for (final e in find.descendant(of: find.byType(TimeOffBanner), matching: find.byType(Text)).evaluate()) (e.widget as Text).data!,
    ];

AnniversaryPerson person(String n, {AnniversaryDate? birth, AnniversaryDate? death}) => AnniversaryPerson(
      id: '00000000-0000-4000-8000-00000000000$n',
      name: 'Person $n',
      birth: birth,
      death: death,
      by: timeOffBen,
      updatedAt: DateTime.utc(2026, 3, 1),
    );

/// Vier Termine am 10. Juli in drei Farben: drei Punkte und „+“.
Future<void> seedFourEvents(TestApp app) async {
  for (var i = 0; i < 4; i++) {
    await app.services.calendar!.service.create(
      title: 'Termin $i',
      start: DateTime.utc(2026, 7, 10, 8 + i),
      end: DateTime.utc(2026, 7, 10, 9 + i),
      timeZone: 'Europe/Berlin',
      visibility: EventVisibility.shared,
      colorIndex: <int>[0, 1, 2, 0][i],
    );
  }
}

/// Kopfzeile des Kalenders: Zeile mit den Pfeilen.
Finder get _toolbarRow => find.ancestor(of: find.byIcon(Icons.chevron_right), matching: find.byType(Row));

/// Die Testschrift zeichnet jedes Zeichen so breit wie hoch; bei 320 px und 200 % ragt damit „Heute“ in der Kopfzeile des
/// Kalenders um wenige Pixel nach rechts hinaus. Nur dieser seitliche Überlauf zählt hier nicht, jeder andere Fehler schon.
void _allowToolbarOverflow() {
  final report = FlutterError.onError!;
  FlutterError.onError = (details) {
    final rows = _toolbarRow.evaluate();
    final inToolbar = rows.isNotEmpty && details.toString().contains(describeIdentity(rows.first.renderObject));
    if (!inToolbar || !details.exceptionAsString().contains('pixels on the right')) report(details);
  };
  addTearDown(() => FlutterError.onError = report);
}

/// #604, E-121: Ferien und Urlaub in Monat, Woche und Tag. Heute ist Freitag, der 3. Juli 2026.
void main() {
  setUpAll(TimeZones.ensureInitialized);

  group('Monatsraster', () {
    timeOffTest('Tönung und Symbol je Art; an einem Tag mit beidem die Tönung der Ferien', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[
        holiday(from: july(6), to: july(8)),
        leave(from: july(8), to: july(10)),
      ]);
      await openCalendarTab(tester);
      final t = tokensOf(tester);

      expect(decorationOf(tester, cell(5)).color, isNull);
      expect(iconIn(cell(5), Icons.beach_access), findsNothing);
      expect(iconIn(cell(5), Icons.luggage), findsNothing);

      expect(decorationOf(tester, cell(6)).color, t.success.withValues(alpha: 0.16));
      expect(iconIn(cell(6), Icons.beach_access), findsOneWidget);
      expect(iconIn(cell(6), Icons.luggage), findsNothing);

      expect(decorationOf(tester, cell(8)).color, t.success.withValues(alpha: 0.16));
      expect(iconIn(cell(8), Icons.beach_access), findsOneWidget);
      expect(iconIn(cell(8), Icons.luggage), findsOneWidget);

      expect(decorationOf(tester, cell(10)).color, t.info.withValues(alpha: 0.16));
      expect(iconIn(cell(10), Icons.beach_access), findsNothing);
      expect(iconIn(cell(10), Icons.luggage), findsOneWidget);
      expect(decorationOf(tester, cell(11)).color, isNull);
    });

    timeOffTest('mehrere Einträge derselben Art zeigen nur ein Symbol', (tester) async {
      await openTimeOffApp(tester, members: <String>[timeOffBen, timeOffCara], entries: <TimeOff>[
        holiday(from: july(8), to: july(8)),
        holiday(id: timeOffId(2), name: 'Brückentag', from: july(8), to: july(8)),
        leave(from: july(8), to: july(8)),
        leave(owner: timeOffCara, from: july(8), to: july(8)),
      ]);
      await openCalendarTab(tester);
      expect(iconIn(cell(8), Icons.beach_access), findsOneWidget);
      expect(iconIn(cell(8), Icons.luggage), findsOneWidget);
    });

    timeOffTest('Tag des Nachbarmonats: Symbol, aber keine Tönung', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: DateTime.utc(2026, 6, 30), to: july(1))]);
      await openCalendarTab(tester);
      final june = dateCell('Dienstag, 30. Juni 2026');
      expect(iconIn(june, Icons.beach_access), findsOneWidget);
      expect(decorationOf(tester, june).color, isNull);
      expect(decorationOf(tester, cell(1)).color, isNotNull, reason: 'Gegenprobe im selben Eintrag');
    });

    for (final tinted in <bool>[false, true]) {
      timeOffTest('„heute“ und „gewählt“ sind an Rahmen und Balken erkennbar (${tinted ? 'getönt' : 'ungetönt'})', (tester) async {
        await openTimeOffApp(tester, entries: <TimeOff>[if (tinted) holiday(from: july(1), to: july(31))]);
        await openCalendarTab(tester);
        final t = tokensOf(tester);
        final tint = tinted ? t.success.withValues(alpha: 0.16) : null;
        final selection = t.primary.withValues(alpha: 0.22);
        final selectedColor = tint == null ? selection : Color.alphaBlend(selection, tint);
        void expectCell(int day, {required bool today, required bool selected}) {
          final d = decorationOf(tester, cell(day));
          expect((d.border! as Border).top.color, today ? t.primary : Colors.transparent, reason: 'Rahmen am $day.');
          expect(barIn(cell(day)), selected ? findsOneWidget : findsNothing, reason: 'Balken am $day.');
          expect(d.color, selected ? selectedColor : tint, reason: 'Farbe am $day.');
        }

        expectCell(3, today: true, selected: true);
        expectCell(10, today: false, selected: false);
        await tester.tap(cell(10));
        await tester.pumpAndSettle();
        expectCell(3, today: true, selected: false);
        expectCell(10, today: false, selected: true);
        expect(find.byKey(TimeOffStrip.selectionKey), findsOneWidget);
      });
    }

    for (final scale in <double>[1, 2]) {
      for (final full in <bool>[false, true]) {
        timeOffTest('320 px, Schrift ${(scale * 100).round()} %, Zelle ${full ? 'voll' : 'leer'}: Zahl gleich groß, nichts überdeckt', (tester) async {
          if (scale > 1) _allowToolbarOverflow();
          final people = <AnniversaryPerson>[
            if (full) person('1', birth: const AnniversaryDate(month: 7, day: 10, year: 1970), death: const AnniversaryDate(month: 7, day: 10, year: 2000)),
          ];
          Future<Rect> numberRect(List<TimeOff> entries) async {
            final app = await openTimeOffApp(tester, entries: entries, people: people, size: const Size(320, 4000), textScale: scale);
            if (full) await seedFourEvents(app);
            await reloadTimeOff(tester, app);
            await openCalendarTab(tester);
            await tester.tap(cell(10));
            await tester.pumpAndSettle();
            if (full) {
              expect(inCell(cell(10), find.text('+')), findsOneWidget);
              expect(iconIn(cell(10), Icons.cake), findsOneWidget);
              expect(iconIn(cell(10), Icons.local_florist), findsOneWidget);
            }
            return tester.getRect(inCell(cell(10), find.text('10')));
          }

          final without = await numberRect(const <TimeOff>[]);
          final number = await numberRect(<TimeOff>[holiday(from: july(10), to: july(10)), leave(from: july(10), to: july(10))]);
          expect(number, without);

          final sun = tester.getRect(iconIn(cell(10), Icons.beach_access));
          final bag = tester.getRect(iconIn(cell(10), Icons.luggage));
          final bar = tester.getRect(barIn(cell(10)));
          final frame = tester.getRect(cell(10));
          for (final r in <Rect>[sun, bag, bar]) {
            expect(r.overlaps(number), isFalse, reason: '$r überdeckt die Zahl $number');
            expect(frame.contains(r.topLeft) && frame.contains(r.bottomRight), isTrue, reason: '$r ragt aus der Zelle $frame');
          }
          expect(bar.overlaps(sun), isFalse);
          expect(bar.overlaps(bag), isFalse);
          expect(sun.overlaps(bag), isFalse);
          expect(bag.center.dx, lessThan(bar.center.dx), reason: 'Urlaub links');
          expect(sun.center.dx, greaterThan(bar.center.dx), reason: 'Ferien rechts');
        });
      }
    }

    timeOffTest('Beschriftung: Gedenktag, Ferien, Urlaub, Heute in dieser Reihenfolge; Überschrift bleibt', (tester) async {
      await openTimeOffApp(
        tester,
        people: <AnniversaryPerson>[person('1', birth: const AnniversaryDate(month: 7, day: 3, year: 1970))],
        entries: <TimeOff>[holiday(from: july(3), to: july(3)), leave(owner: timeOffAnna, from: july(3), to: july(3))],
      );
      await openCalendarTab(tester);
      expect(labelOf(tester, cell(3)), 'Freitag, 3. Juli 2026, Keine Termine, 1 Geburts- oder Gedenktag, Ferien: Sommerferien, Urlaub: Anna, Heute');
      expect(find.text('Freitag, 3. Juli 2026 · Keine Termine'), findsOneWidget);
      expect(bannerTexts(tester), <String>['Ferien: Sommerferien', 'Urlaub: Anna'], reason: 'Zeilen des gewählten Tages');
      expect(
        tester.getTopLeft(find.byType(TimeOffBanner).last).dy,
        lessThan(tester.getTopLeft(find.text('Geburtstag von Person 1')).dy),
        reason: 'vor den Gedenktagen',
      );
    });

    timeOffTest('Beschriftung nennt Überzählige', (tester) async {
      await openTimeOffApp(tester, members: <String>[timeOffBen, timeOffCara], entries: <TimeOff>[
        for (var i = 1; i <= 3; i++) holiday(id: timeOffId(i), name: 'F$i', from: july(10), to: july(10)),
        for (final o in <String>[timeOffAnna, timeOffBen, timeOffCara]) leave(owner: o, from: july(10), to: july(10)),
      ]);
      await openCalendarTab(tester);
      expect(labelOf(tester, cell(10)), 'Freitag, 10. Juli 2026, Keine Termine, Ferien: F1, Ferien: F2, Ferien: F3, Urlaub: Anna, und 2 weitere');
    });

    timeOffTest('Personenfilter im Monat: Urlaub anderer verschwindet ganz, Ferien bleiben', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[leave(from: july(3), to: july(3))]);
      await openCalendarTab(tester);
      expect(iconIn(cell(3), Icons.luggage), findsOneWidget);
      expect(find.text('Urlaub: Ben'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, 'Anna ✓'));
      await tester.pumpAndSettle();
      expect(iconIn(cell(3), Icons.luggage), findsNothing);
      expect(decorationOf(tester, cell(3)).color, tokensOf(tester).primary.withValues(alpha: 0.22), reason: 'keine Tönung');
      expect(labelOf(tester, cell(3)), 'Freitag, 3. Juli 2026, Keine Termine, Heute');
      expect(find.byType(TimeOffBanner), findsNothing);
      expect(find.byType(TimeOffLegend), findsNothing);
    });

    timeOffTest('en: Beschriftung, Zeilen und Legende', (tester) async {
      await openTimeOffApp(tester, lang: 'en', entries: <TimeOff>[
        holiday(name: 'Summer', from: july(3), to: july(3)),
        leave(name: 'Beach', from: july(3), to: july(3)),
      ]);
      await openCalendarTab(tester, label: 'Calendar');
      expect(labelOf(tester, dateCell('Friday, July 3, 2026')), 'Friday, July 3, 2026, No events, Holidays: Summer, Leave: Ben, Today');
      expect(bannerTexts(tester), <String>['Holidays: Summer', 'Leave: Ben · Beach']);
      expect(find.descendant(of: find.byType(TimeOffLegend), matching: find.text('Holidays')), findsOneWidget);
      expect(find.descendant(of: find.byType(TimeOffLegend), matching: find.text('Leave')), findsOneWidget);
    });
  });

  group('Zeilen', () {
    timeOffTest('höchstens vier: Ferien nach Beginn und id, dann Personen nach Anzeigename; danach „und n weitere“', (tester) async {
      await openTimeOffApp(tester, members: <String>[timeOffBen, timeOffCara], caraName: 'Adam', entries: <TimeOff>[
        holiday(id: timeOffId(3), name: 'Später', from: july(3), to: july(4)),
        holiday(id: timeOffId(9), name: 'Früher', from: july(1), to: july(4)),
        for (final o in <String>[timeOffBen, timeOffAnna, timeOffCara]) leave(owner: o, from: july(3), to: july(3)),
      ]);
      await openCalendarTab(tester, view: 'Tag');
      expect(bannerTexts(tester), <String>['Ferien: Früher', 'Ferien: Später', 'Urlaub: Adam', 'Urlaub: Anna']);
      expect(find.text('und 1 weitere'), findsOneWidget);
    });

    timeOffTest('gleicher Anzeigename: nach Benutzer-ID, unabhängig vom Beginn', (tester) async {
      await openTimeOffApp(tester, members: <String>[timeOffBen, timeOffCara], caraName: 'Ben', entries: <TimeOff>[
        leave(name: 'von ben', from: july(3), to: july(3)),
        leave(owner: timeOffCara, name: 'von cara', from: july(1), to: july(3)),
      ]);
      await openCalendarTab(tester, view: 'Tag');
      expect(bannerTexts(tester), <String>['Urlaub: Ben · von ben', 'Urlaub: Ben · von cara']);
    });

    timeOffTest('genau vier Zeilen: kein „weitere“', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[
        holiday(id: timeOffId(1), name: 'A', from: july(3), to: july(3)),
        holiday(id: timeOffId(2), name: 'B', from: july(3), to: july(3)),
        leave(owner: timeOffAnna, from: july(3), to: july(3)),
        leave(from: july(3), to: july(3)),
      ]);
      await openCalendarTab(tester, view: 'Tag');
      expect(bannerTexts(tester), <String>['Ferien: A', 'Ferien: B', 'Urlaub: Anna', 'Urlaub: Ben']);
      expect(find.textContaining('weitere'), findsNothing);
    });

    timeOffTest('überlappende Urlaube einer Person: eine Zeile, frühester Beginn, dann kleinste id', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[
        leave(id: timeOffId(1), name: 'spät', from: july(3), to: july(5)),
        leave(id: timeOffId(3), name: 'früh, große id', from: july(2), to: july(5)),
        leave(id: timeOffId(2), name: 'früh, kleine id', from: july(2), to: july(5)),
      ]);
      await openCalendarTab(tester, view: 'Tag');
      expect(bannerTexts(tester), <String>['Urlaub: Ben · früh, kleine id']);
      expect(find.textContaining('weitere'), findsNothing, reason: 'gezählt werden Zeilen, nicht Urlaube');
      await app.timeOffStore.put(tombstoneOf(leave(id: timeOffId(2))), publishedVersion: 2);
      await reloadTimeOff(tester, app);
      expect(bannerTexts(tester), <String>['Urlaub: Ben · früh, große id']);
    });

    timeOffTest('Urlaub Ausgetretener und entfernter Urlaub erscheinen nirgends', (tester) async {
      final app = await openTimeOffApp(tester, members: <String>[timeOffBen, timeOffCara], entries: <TimeOff>[
        leave(from: july(3), to: july(3)),
        leave(owner: timeOffCara, from: july(3), to: july(3)),
        removal(owner: timeOffCara),
      ]);
      await openCalendarTab(tester);
      expect(bannerTexts(tester), <String>['Urlaub: Ben']);
      await app.gateway.removeMember(timeOffBen);
      await tester.pumpAndSettle();
      expect(find.byType(TimeOffBanner), findsNothing);
      expect(iconIn(cell(3), Icons.luggage), findsNothing);
      expect(find.byType(TimeOffLegend), findsNothing);
      expect(labelOf(tester, cell(3)), 'Freitag, 3. Juli 2026, Keine Termine, Heute');
    });
  });

  group('Woche und Tag', () {
    // Die Woche vom 29. Juni bis 5. Juli; die Testfläche ist so hoch, dass alle Tage gebaut werden.
    timeOffTest('Woche: „Keine Termine“ nur an Tagen ohne Ferien; Zeilen und Legende', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: july(1), to: july(2))]);
      await openCalendarTab(tester, view: 'Woche');
      expect(find.text('Keine Termine'), findsNWidgets(5));
      expect(find.text('Ferien: Sommerferien'), findsNWidgets(2));
      expect(find.byType(TimeOffLegend), findsOneWidget);
    });

    timeOffTest('Woche ganz in Ferien: kein „Keine Termine“', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: DateTime.utc(2026, 6, 29), to: july(5))]);
      await openCalendarTab(tester, view: 'Woche');
      expect(find.text('Keine Termine'), findsNothing);
      expect(find.text('Ferien: Sommerferien'), findsNWidgets(7));
    });

    timeOffTest('Personenfilter blendet Urlaub aus, Ferien nicht', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[leave(from: july(1), to: july(1))]);
      await openCalendarTab(tester, view: 'Woche');
      expect(find.text('Urlaub: Ben'), findsOneWidget);
      expect(find.text('Keine Termine'), findsNWidgets(6));

      await tester.tap(find.widgetWithText(FilterChip, 'Anna ✓'));
      await tester.pumpAndSettle();
      expect(find.byType(TimeOffBanner), findsNothing);
      expect(find.text('Keine Termine'), findsNWidgets(7));
      expect(find.byType(TimeOffLegend), findsNothing);

      await app.timeOffStore.put(holiday(from: july(1), to: july(1)), publishedVersion: 1);
      await reloadTimeOff(tester, app);
      expect(bannerTexts(tester), <String>['Ferien: Sommerferien']);
      expect(find.text('Keine Termine'), findsNWidgets(6));
    });

    timeOffTest('Tag nur mit Urlaub: Zeile statt „Keine Termine“, keine Legende', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[leave(from: july(3), to: july(3))]);
      await openCalendarTab(tester, view: 'Tag');
      expect(find.text('Urlaub: Ben'), findsOneWidget);
      expect(find.text('Keine Termine'), findsNothing);
      expect(find.byType(TimeOffLegend), findsNothing);
    });

    timeOffTest('Tag ohne Treffer: „Keine Termine“ wie bisher', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[leave(from: july(4), to: july(4))]);
      await openCalendarTab(tester, view: 'Tag');
      expect(find.text('Keine Termine'), findsOneWidget);
      expect(find.byType(TimeOffBanner), findsNothing);
    });

    timeOffTest('Tag: Zeilen vor den Terminen', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: july(10), to: july(10))]);
      await seedFourEvents(app);
      await reloadTimeOff(tester, app);
      await openCalendarTab(tester);
      await tester.tap(cell(10));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tag'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(TimeOffBanner)).dy, lessThan(tester.getTopLeft(find.text('Termin 0')).dy));
    });

    timeOffTest('Agenda unverändert: keine Zeilen, keine zusätzlichen Tage, keine Legende', (tester) async {
      await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: july(1), to: july(31)), leave(from: july(3), to: july(3))]);
      await openCalendarTab(tester, view: 'Agenda');
      expect(find.text('Keine Termine'), findsOneWidget);
      expect(find.byType(TimeOffBanner), findsNothing);
      expect(find.byType(TimeOffLegend), findsNothing);
    });

    timeOffTest('Agenda: auch an einem Tag mit Termin keine Zeile', (tester) async {
      final app = await openTimeOffApp(tester, entries: <TimeOff>[holiday(from: july(10), to: july(10))]);
      await seedFourEvents(app);
      await reloadTimeOff(tester, app);
      await openCalendarTab(tester, view: 'Agenda');
      expect(find.text('Termin 0'), findsOneWidget);
      expect(find.byType(TimeOffBanner), findsNothing);
    });
  });

  group('Schalter', () {
    timeOffTest('ohne den Dienst: weder Streifen noch Balken, Aufbau der Zelle wie bisher', (tester) async {
      await openTimeOffApp(tester, enabled: false, entries: <TimeOff>[holiday(from: july(1), to: july(31)), leave(from: july(3), to: july(3))]);
      await openCalendarTab(tester);
      expect(find.byType(TimeOffStrip), findsNothing);
      expect(find.byKey(TimeOffStrip.selectionKey), findsNothing);
      expect(find.byType(TimeOffLegend), findsNothing);
      expect(find.byType(TimeOffBanner), findsNothing);
      expect(frameOf(tester, cell(10)).child, isA<FittedBox>());
      expect(decorationOf(tester, cell(10)).color, isNull);
      expect(decorationOf(tester, cell(3)).color, tokensOf(tester).primary.withValues(alpha: 0.22));
      expect(labelOf(tester, cell(3)), 'Freitag, 3. Juli 2026, Keine Termine, Heute');
      expect(find.byTooltip('Ferien und Urlaub'), findsNothing);
    });

    timeOffTest('freigeschaltet, aber ohne Einträge: Streifen reserviert, Texte wie bisher', (tester) async {
      await openTimeOffApp(tester);
      await openCalendarTab(tester);
      final cells = find.descendant(of: find.byType(GridView), matching: find.byType(InkWell)).evaluate().length;
      expect(cells, greaterThanOrEqualTo(28));
      expect(find.byType(TimeOffStrip), findsNWidgets(cells), reason: 'in jeder Zelle');
      expect(labelOf(tester, cell(3)), 'Freitag, 3. Juli 2026, Keine Termine, Heute');
      expect(find.byType(TimeOffLegend), findsNothing);
      await tester.tap(find.text('Woche'));
      await tester.pumpAndSettle();
      expect(find.text('Keine Termine'), findsNWidgets(7));
      await tester.tap(find.text('Tag'));
      await tester.pumpAndSettle();
      expect(find.text('Keine Termine'), findsOneWidget);
    });
  });
}

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/domain/anniversaries.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import 'fake_matrix.dart';
import 'test_app.dart';
import 'time_off_fixtures.dart';

/// Ganze App mit Ferien und Urlaub (#604, E-121) für die Oberflächentests. Feste Uhr: Freitag, 3. Juli 2026, 12 Uhr in Berlin.
final DateTime timeOffNow = DateTime.utc(2026, 7, 3, 10);

TestApp? _open;

/// Baut die App als Anna (Administratorin) auf. [members] sind weitere beigetretene Mitglieder (Konten `ben` und `cara`).
Future<TestApp> openTimeOffApp(
  WidgetTester tester, {
  List<TimeOff> entries = const <TimeOff>[],
  List<AnniversaryPerson> people = const <AnniversaryPerson>[],
  List<String> members = const <String>[timeOffBen],
  bool enabled = true,
  bool moderator = true,
  String caraName = 'Cara',
  String lang = 'de',
  Size size = const Size(900, 4000),
  double textScale = 1,
}) async {
  await closeTimeOffApp(tester);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final server = FakeMatrixServer()
    ..addAccount('anna', 'geheim123', displayName: 'Anna')
    ..addAccount('ben', 'geheim456', displayName: 'Ben')
    ..addAccount('cara', 'geheim789', displayName: caraName);
  final app = await buildTestApp(clock: () => timeOffNow, lang: lang, server: server, roleFromFamily: true, timeOffEnabled: enabled);
  _open = app;
  final room = app.gateway.familyRoom!;
  for (final m in members) {
    server.addMember(room, m);
  }
  if (!moderator) {
    room.power[timeOffAnna] = 0;
    server.notifyAll();
  }
  for (final p in people) {
    await app.anniversaryStore.put(p, publishedVersion: p.version);
  }
  for (final t in entries) {
    await app.timeOffStore.put(t, publishedVersion: t.version);
  }
  await tester.pumpWidget(FamilyNexusApp(services: app.services));
  await tester.pumpAndSettle();
  await reloadTimeOff(tester, app);
  return app;
}

/// Lädt den Kalender neu, nachdem ein Test die Ablage direkt geändert hat.
Future<void> reloadTimeOff(WidgetTester tester, TestApp app) async {
  await app.services.calendar!.load();
  await tester.pumpAndSettle();
}

Future<void> closeTimeOffApp(WidgetTester tester) async {
  final app = _open;
  if (app == null) return;
  _open = null;
  await tester.pumpWidget(const SizedBox());
  app.services.closeCalendar();
}

/// `testWidgets`, das die App auch nach einem Fehlschlag abräumt.
void timeOffTest(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(name, (tester) async {
      try {
        await body(tester);
      } finally {
        await closeTimeOffApp(tester);
      }
    });

Future<void> openCalendarTab(WidgetTester tester, {String label = 'Kalender', String? view}) async {
  await tester.tap(navTab(label));
  await tester.pumpAndSettle();
  if (view != null) {
    await tester.tap(find.text(view).first);
    await tester.pumpAndSettle();
  }
}

Future<void> openSettings(WidgetTester tester, {String menu = 'Menü öffnen', String label = 'Einstellungen'}) async {
  await tester.tap(find.byTooltip(menu));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, label));
  await tester.pumpAndSettle();
}

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/features/settings/settings_screen.dart';
import 'package:family_nexus/ui/widgets/glass.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// #686: Die Konto-Kachel der Einstellungen zeigt die volle Matrix-ID (`@anna:fake.test`). Sie heißt „Benutzer-ID“ / “User
/// ID”, wie überall sonst seit #659. „Benutzername“ / “Username” bleibt dem kurzen Namen im Anmeldefeld vorbehalten.
void main() {
  /// Öffnet die Einstellungen (Tooltip und Eintrag des Menüs in der Sprache [lang]) und liefert die Kachel des Abschnitts
  /// [heading]. Große Testfläche: Der Abschnitt „Konto“ liegt weit unten und muss gebaut sein; `ensureVisible` holt ihn
  /// zusätzlich in den sichtbaren Bereich, falls die Fläche in einer Umgebung nicht reicht.
  Future<Finder> openSettings(
    WidgetTester tester, {
    required String lang,
    required String menu,
    required String settings,
    required String heading,
  }) async {
    tester.view.physicalSize = const Size(900, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: lang);
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(menu));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, settings));
    await tester.pumpAndSettle();
    final section = find.ancestor(of: find.text(heading), matching: find.byType(GlassCard));
    expect(section, findsOneWidget, reason: 'Abschnitt „$heading“ der Einstellungen');
    await tester.ensureVisible(section);
    await tester.pumpAndSettle();
    return section;
  }

  /// Der Text eines `Text`-Widgets; für alles andere (auch `null`) `null`.
  String? textOf(Widget? w) => switch (w) {
        Text(:final data) => data,
        _ => null,
      };

  /// Titel und Untertitel der Kacheln (`ListTile`) im Abschnitt [section] als „Titel | Untertitel“.
  List<String> tiles(Finder section) => <String>[
        for (final tile in find.descendant(of: section, matching: find.byType(ListTile)).evaluate().map((e) => e.widget).whereType<ListTile>())
          '${textOf(tile.title)} | ${textOf(tile.subtitle)}',
      ];

  void expectNoUsername(String username) {
    expect(
      find.descendant(of: find.byType(SettingsScreen), matching: find.textContaining(username), skipOffstage: false),
      findsNothing,
      reason: '„$username“ ist der kurze Name im Anmeldefeld, nicht die volle ID',
    );
  }

  testWidgets('#686 AC-002: Konto-Kachel nennt die volle ID „Benutzer-ID“ (de)', (tester) async {
    final section = await openSettings(tester, lang: 'de', menu: 'Menü öffnen', settings: 'Einstellungen', heading: 'Konto');
    final rows = tiles(section);
    expect(rows.where((r) => r == 'Benutzer-ID | @anna:fake.test'), hasLength(1), reason: '$rows');
    expect(rows.where((r) => r.startsWith('Benutzer-ID')), hasLength(1), reason: '$rows');
    expectNoUsername('Benutzername');
  });

  testWidgets('#686 AC-002: Konto-Kachel nennt die volle ID “User ID” (en)', (tester) async {
    final section = await openSettings(tester, lang: 'en', menu: 'Open menu', settings: 'Settings', heading: 'Account');
    final rows = tiles(section);
    expect(rows.where((r) => r == 'User ID | @anna:fake.test'), hasLength(1), reason: '$rows');
    expect(rows.where((r) => r.startsWith('User ID')), hasLength(1), reason: '$rows');
    expectNoUsername('Username');
  });
}

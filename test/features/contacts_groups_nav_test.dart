import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/features/contacts/contacts_screen.dart';
import 'package:family_nexus/features/contacts/group_info_screen.dart';
import 'package:family_nexus/features/shell/home_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import '../support/test_app.dart';

/// #119, K4-4, N7: Navigation der Gruppen. Öffnen eines Gruppengesprächs aus der Kontaktliste oder der Gruppeninfo setzt zuerst die
/// Anfrage und schließt dann alle Routen über der ersten (`ChatScreen` ist nie gepusht); Verlassen schließt genau die Info-Route.
void main() {
  const carla = '@carla:fake.test';

  Future<(TestApp, String)> setup(WidgetTester tester, {bool noFamily = false}) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(contactsEnabled: true);
    if (noFamily) {
      app.gateway.detachFamilyRoom();
      await app.services.settings.update((c) => c.copyWith(contactsOnly: true));
    }
    addTearDown(() {
      app.services.closeCalendar();
      app.services.closeContacts();
    });
    app.server.addAccount('carla', 'pw-carla', displayName: 'Carla');
    final me = app.gateway.userId!;
    final room = app.server.createGroupRoom(carla, 'Skat', joined: <String>[], invited: <String>[me], inviter: carla);
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    final c = app.services.contacts!.controller;
    await c.setEnabled(true);
    await tester.pumpAndSettle();
    await c.acceptGroup(room.id);
    app.server.groupRooms[room.id]!.power[me] = 100;
    app.server.notifyAll();
    await tester.pumpAndSettle();
    return (app, room.id);
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> pushContacts(WidgetTester tester, TestApp app) async {
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    nav.push(MaterialPageRoute<void>(builder: (_) => ContactsScreen(controller: app.services.contacts!.controller)));
    await tester.pumpAndSettle();
  }

  testWidgetsApp('aus der Kontaktliste (Shell): Anfrage gesetzt, ContactsScreen zu, Gruppengespräch im Chat-Tab sichtbar', (tester) async {
    final (app, id) = await setup(tester);
    await pushContacts(tester, app);
    expect(find.byType(ContactsScreen), findsOneWidget);
    await tester.tap(find.byKey(ValueKey<String>('group-$id')));
    await tester.pumpAndSettle();
    expect(find.byType(ContactsScreen), findsNothing, reason: 'popUntil: alle Routen über der ersten sind zu');
    expect(find.byType(HomeShell), findsOneWidget);
    expect(app.services.chatRequest.value, isNull, reason: 'der Chat hat die Anfrage übernommen');
    expect(find.byType(TextField), findsOneWidget, reason: 'das Gruppengespräch ist offen (Eingabeleiste)');
    expect(find.textContaining('Skat'), findsWidgets);
    await end(tester);
  });

  testWidgetsApp('aus der Kontaktliste unter weiteren Routen: alle Routen über der ersten sind zu (nicht nur die oberste)', (tester) async {
    final (app, id) = await setup(tester);
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Zwischenseite'))));
    await tester.pumpAndSettle();
    await pushContacts(tester, app);
    expect(find.byType(ContactsScreen), findsOneWidget);
    await tester.tap(find.byKey(ValueKey<String>('group-$id')));
    await tester.pumpAndSettle();
    expect(find.byType(ContactsScreen), findsNothing);
    expect(find.text('Zwischenseite'), findsNothing, reason: 'popUntil schließt auch die Route unter der Kontaktliste');
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget, reason: 'das Gruppengespräch ist offen');
    await end(tester);
  });

  testWidgetsApp('aus der Gruppeninfo: „Gespräch öffnen“ schließt Info und Kontaktliste', (tester) async {
    final (app, id) = await setup(tester);
    await pushContacts(tester, app);
    await tester.tap(find.text('Gruppeninfo'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupInfoScreen), findsOneWidget);
    await tester.tap(find.text('Gespräch öffnen'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupInfoScreen), findsNothing);
    expect(find.byType(ContactsScreen), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(id, isNotEmpty);
    await end(tester);
  });

  testWidgetsApp('Verlassen schließt genau die Info-Route: die Kontaktliste darunter bleibt, die Gruppe ist weg', (tester) async {
    final (app, id) = await setup(tester);
    await pushContacts(tester, app);
    await tester.tap(find.text('Gruppeninfo'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Gruppe verlassen'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Gruppe verlassen'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Gruppe verlassen')));
    await tester.pumpAndSettle();
    expect(find.byType(GroupInfoScreen), findsNothing);
    expect(find.byType(ContactsScreen), findsOneWidget, reason: 'genau ein Pop');
    expect(find.byKey(ValueKey<String>('group-$id')), findsNothing);
    expect(await app.services.contacts!.sync.service.groups(), isEmpty);
    await end(tester);
  });

  testWidgetsApp('eingebettet in ContactsHome (nur Kontakte): das Gruppengespräch öffnet im eingebetteten Chat', (tester) async {
    final (app, id) = await setup(tester, noFamily: true);
    expect(find.byType(ContactsHome), findsOneWidget);
    await tester.tap(find.byTooltip('Kontakte verwalten'));
    await tester.pumpAndSettle();
    expect(find.byType(ContactsScreen), findsOneWidget);
    await tester.tap(find.byKey(ValueKey<String>('group-$id')));
    await tester.pumpAndSettle();
    expect(find.byType(ContactsScreen), findsNothing);
    expect(find.byType(ContactsHome), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(navTab('Chat'), findsNothing);
    await end(tester);
  });
}

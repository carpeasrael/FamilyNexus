import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import '../support/nav.dart';
import '../support/registration_form.dart';
import '../support/test_app.dart';

/// #663: Der Abschnitt „Ohne Familie fortfahren (nur Kontakte)“ liegt seit der Umstellung auf `material_ui` als
/// `footer` im Familien-Schritt statt in einer äußeren Spalte. Das darf den Ablauf nicht ändern: Bisher entstand der
/// Schritt neu, sobald es eine Familie gab (Wechsel zwischen Spalte und Schritt), und die Einrichtung endete nach dem
/// Gründen direkt in der Hauptansicht. Der Schlüssel am Schritt mit Abschnitt hält genau das. Ohne ihn bliebe der
/// Schritt stehen und zeigte die Erfolgsansicht.
///
/// Der Test hält den Ist-Zustand fest, nicht das Wunschverhalten: Dass mit freigeschalteten Kontakten die Erfolgsansicht
/// („Jetzt einladen“) nach dem Gründen ausbleibt, ist vermutlich ein Bestandsfehler und ein eigenes Issue.
Future<void> _tap(WidgetTester tester, String text) async {
  var finder = find.widgetWithText(FilledButton, text);
  if (finder.evaluate().isEmpty) finder = find.text(text);
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  // Eine Einladung trifft ein und verschwindet, während der Fokus auf dem Abschnitt liegt: Der Schritt wechselt zur
  // Ansicht „Du wurdest eingeladen“ und zurück. Der Abschnitt bleibt dasselbe Element und behält den Fokus, wie zuvor
  // in der äußeren Spalte. Ohne die gemeinsame Widget-Kette in `_withFooter` entstünde er neu.
  testWidgets('Kontakte freigeschaltet: Abschnitt und Fokus bleiben, wenn eine Einladung kommt und geht', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final annaApp = await buildTestApp();
    final server = annaApp.server;
    final ben = await buildTestApp(loggedIn: false, server: server, contactsEnabled: true);
    await ben.gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
    await ben.gateway.setUpSecurity();
    await tester.pumpWidget(FamilyNexusApp(services: ben.services));
    await tester.pumpAndSettle();
    const label = 'Ohne Familie fortfahren (nur Kontakte)';
    final button = find.widgetWithText(OutlinedButton, label);
    expect(button, findsOneWidget);
    final before = tester.element(button);
    bool focused() => Focus.of(tester.element(find.text(label))).hasPrimaryFocus;
    Focus.of(tester.element(find.text(label))).requestFocus();
    await tester.pump();
    expect(focused(), isTrue);

    await annaApp.gateway.inviteUser('@ben:fake.test');
    await tester.pumpAndSettle();
    expect(find.text('Du wurdest eingeladen'), findsOneWidget);
    expect(identical(tester.element(button), before), isTrue, reason: 'Abschnitt neu aufgebaut, als die Einladung eintraf');
    expect(focused(), isTrue, reason: 'Fokus verloren, als die Einladung eintraf');

    await ben.gateway.declineInvitation(ben.gateway.invitations.single.roomId);
    await tester.pumpAndSettle();
    expect(find.text('Du wurdest eingeladen'), findsNothing);
    expect(identical(tester.element(button), before), isTrue, reason: 'Abschnitt neu aufgebaut, als die Einladung verschwand');
    expect(focused(), isTrue, reason: 'Fokus verloren, als die Einladung verschwand');
  }, variant: const TargetPlatformVariant(<TargetPlatform>{TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS}));

  testWidgets('Kontakte freigeschaltet: nach „Familie gründen“ direkt die Hauptansicht, wie vor der Verlegung', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(loggedIn: false, contactsEnabled: true);
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await _tap(tester, 'Neue Familie gründen');
    await continueFromServerStep(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Wie heißt du?'), 'Carla Groß');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    await enterNewPassword(tester, 'sicher-genug');
    await _tap(tester, 'Konto erstellen');
    await _tap(tester, 'Notfall-Schlüssel erstellen');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await _tap(tester, 'Weiter');
    expect(find.text('Ohne Familie fortfahren (nur Kontakte)'), findsOneWidget, reason: 'Abschnitt sichtbar, solange es keine Familie gibt');
    await tester.enterText(find.widgetWithText(TextField, 'Name der Familie'), 'Familie Groß');
    await tester.pumpAndSettle();
    await _tap(tester, 'Familie gründen');
    expect(app.services.settings.settings.onboardingDone, isTrue);
    expect(findNavigation(), findsOneWidget);
    expect(find.text('Jetzt einladen'), findsNothing);
    expect(find.text('Ohne Familie fortfahren (nur Kontakte)'), findsNothing);
  });
}

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/app/app_version.dart';
import 'package:family_nexus/app/bootstrap.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/platform/reminder_scheduler.dart';
import 'package:family_nexus/domain/app_settings.dart';
import 'package:family_nexus/features/onboarding/onboarding_screen.dart';
import 'package:family_nexus/features/settings/saved_report_screen.dart';
import 'package:family_nexus/ui/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import '../support/memory_stores.dart';
import '../support/nav.dart';
import '../support/test_app.dart';

Future<(AppServices, NoopScreenProtection)> _services({String? lang}) async {
  final app = await buildTestApp(lang: lang);
  return (app.services, app.protection);
}

void main() {
  testWidgets('fünf Tabs und Burger-Menü auf Deutsch', (tester) async {
    final (services, _) = await _services(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    for (final t in <String>['Heute', 'Kalender', 'Chat', 'Einkauf', 'Aufgaben']) {
      expect(navTab(t), findsOneWidget, reason: t);
    }
    expect(navTab('Familie'), findsNothing, reason: 'Familie liegt im Menü oben rechts (E-105)');
    expect(navTab('Einstellungen'), findsNothing, reason: 'Einstellungen liegen im Menü oben rechts');
    expect(find.byTooltip('Menü öffnen'), findsOneWidget);
  });

  testWidgets('Sprachumschaltung wirkt sofort', (tester) async {
    final (services, _) = await _services(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    expect(find.text('Sprache'), findsOneWidget);
    await services.settings.update((s) => s.copyWith(languageCode: 'en'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Reduce effects'), findsOneWidget);
  });

  testWidgets('„Effekte reduzieren“ wird übernommen', (tester) async {
    final (services, _) = await _services(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.tap(find.text('Effekte reduzieren'));
    await tester.pumpAndSettle();
    expect(services.settings.settings.reduceEffects, isTrue);
  });

  testWidgets('„Letztes Gespräch wieder öffnen“ (#516): Standard aus, einschalten, ausschalten verwirft die Kennung', (tester) async {
    tester.view.physicalSize = const Size(900, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (services, _) = await _services(lang: 'de');
    expect(services.settings.settings.restoreLastChat, isFalse);
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.tap(find.text('Letztes Gespräch wieder öffnen'));
    await tester.pumpAndSettle();
    expect(services.settings.settings.restoreLastChat, isTrue);
    await services.settings.update((c) => c.copyWith(lastChatThread: '!dm:fake.test'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Letztes Gespräch wieder öffnen'));
    await tester.pumpAndSettle();
    expect(services.settings.settings.restoreLastChat, isFalse);
    expect(services.settings.settings.lastChatThread, isNull);
  });

  testWidgets('Bildschirmschutz ist standardmäßig aktiv und schaltbar', (tester) async {
    final (services, protection) = await _services(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    expect(protection.last, isTrue);
    await services.settings.update((s) => s.copyWith(secureScreen: false));
    await tester.pump();
    expect(protection.last, isFalse);
  });

  testWidgets('Konto: zeigt Server und Benutzer, Abmelden führt zur Einrichtung', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    expect(find.text('fake.test'), findsOneWidget);
    expect(find.text('@anna:fake.test'), findsOneWidget);
    await tester.ensureVisible(find.text('Abmelden'));
    await tester.tap(find.widgetWithText(ListTile, 'Abmelden'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Abmelden'));
    await tester.pumpAndSettle();
    expect(app.gateway.session.name, 'loggedOut');
    expect(app.scheduler.cancelled, greaterThan(0), reason: 'geplante Erinnerungen werden bei Abmeldung entfernt');
    expect(find.textContaining('Schritt 1 von 3'), findsOneWidget, reason: 'Abgemeldet: zurück zu „Anmelden“');
  });

  testWidgets('#117 Konto: „Passwort ändern“ steht vor „Abmelden“ und öffnet den Dialog', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    final change = find.widgetWithText(ListTile, 'Passwort ändern');
    await tester.ensureVisible(change);
    expect(tester.getTopLeft(change).dy, lessThan(tester.getTopLeft(find.widgetWithText(ListTile, 'Abmelden')).dy));
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Aktuelles Passwort'), findsOneWidget);
  });

  testWidgets('Version mit Build-Nummer im Menü, unter „Über die App“ und im Datenbericht (#14)', (tester) async {
    tester.view.physicalSize = const Size(900, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (services, _) = await _services(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    final label = 'Version $appVersion ($appBuild)';
    await tester.tap(find.byTooltip('Menü öffnen'));
    await tester.pumpAndSettle();
    expect(find.text(label), findsOneWidget, reason: 'Menü');
    await tester.tap(find.widgetWithText(ListTile, 'Einstellungen'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(label));
    expect(find.widgetWithText(ListTile, label), findsOneWidget, reason: 'Einstellungen → Über die App');

    await tester.ensureVisible(find.text('Datenübersicht: alle lokal gespeicherten Daten zeigen'));
    await tester.tap(find.text('Datenübersicht: alle lokal gespeicherten Daten zeigen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('App-Version $appVersion ($appBuild)', findRichText: true), findsOneWidget, reason: 'Datenbericht');
  });

  testWidgets('Datenschutzerklärung ist erreichbar (de)', (tester) async {
    tester.view.physicalSize = const Size(900, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.ensureVisible(find.text('Datenschutzerklärung'));
    await tester.tap(find.text('Datenschutzerklärung'));
    await tester.pumpAndSettle();
    expect(find.text('Wer verarbeitet deine Daten?'), findsOneWidget);
    expect(find.textContaining('keine Telemetrie'), findsOneWidget);
  });

  testWidgets('Alle lokalen Daten löschen: nur nach Bestätigung', (tester) async {
    tester.view.physicalSize = const Size(900, 3700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    var resets = 0;
    app.services.onFullReset = () async => resets++;
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.ensureVisible(find.text('Alle lokalen Daten löschen'));
    await tester.tap(find.text('Alle lokalen Daten löschen'));
    await tester.pumpAndSettle();
    expect(find.text('Alle lokalen Daten löschen?'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(resets, 0);
    await tester.tap(find.text('Alle lokalen Daten löschen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Endgültig löschen'));
    await tester.pumpAndSettle();
    expect(resets, 1);
  });

  testWidgets('#272 Alle lokalen Daten löschen zeigt keine Anmeldung und prüft keinen Anbieter', (tester) async {
    tester.view.physicalSize = const Size(900, 3700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de', matrixOrgDefault: true);
    var wipes = 0;
    app.services.onFullReset = () => fullLocalReset(app.services, wipe: () async => wipes++);
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.ensureVisible(find.text('Alle lokalen Daten löschen'));
    await tester.tap(find.text('Alle lokalen Daten löschen'));
    await tester.pumpAndSettle();
    app.gateway.probeCalls = 0;
    await tester.tap(find.text('Endgültig löschen'));
    // Kein pumpAndSettle: Bis zum Neustart (im Test keiner) läuft der Ladekreis.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(OnboardingScreen), findsNothing, reason: 'keine Anmeldung während des Löschens (Pump $i)');
      expect(find.text('Anmelden'), findsNothing);
      expect(app.gateway.probeCalls, 0, reason: 'keine Prüfung des Standard-Anbieters (Pump $i)');
    }
    expect(wipes, 1);
    expect(app.gateway.session, SessionState.loggedOut);
    expect(app.services.resetting.value, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Endgültig löschen'), findsNothing, reason: 'Einstellungen und Dialog geschlossen');
  });

  testWidgets('Burger-Menü: Einstellungen und Datenschutz öffnen als eigene Seiten mit Zurück', (tester) async {
    final (services, _) = await _services(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menü öffnen'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Einstellungen'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Datenschutzerklärung'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Datenschutzerklärung'));
    await tester.pumpAndSettle();
    expect(find.text('Wer verarbeitet deine Daten?'), findsOneWidget);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    await openSettings(tester);
    expect(find.text('Sprache'), findsOneWidget);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    expect(findNavigation(), findsOneWidget);
  });

  testWidgets('Akzentfarbe wählbar: Standard Türkis, Wechsel färbt die Oberfläche und bleibt gespeichert', (tester) async {
    tester.view.physicalSize = const Size(900, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (services, _) = await _services(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: services));
    await tester.pumpAndSettle();
    expect(services.settings.settings.accent, AccentChoice.teal);
    await openSettings(tester);
    expect(find.text('Akzentfarbe'), findsOneWidget);
    for (final n in <String>['Türkis', 'Magenta', 'Violett', 'Himmelblau', 'Limette', 'Orange', 'Rosé', 'Grün']) {
      expect(find.text(n), findsOneWidget, reason: n);
    }
    Color primary() => AuroraTokens.of(tester.element(find.text('Akzentfarbe'))).primary;
    final before = primary();
    await tester.tap(find.text('Magenta'));
    await tester.pumpAndSettle();
    expect(services.settings.settings.accent, AccentChoice.magenta);
    expect(primary(), isNot(before));
    expect(primary(), AccentPalette.of(AccentChoice.magenta).neon, reason: 'dunkles Design (Standard) nutzt die leuchtende Variante');
    expect(find.byIcon(Icons.check), findsWidgets, reason: 'Auswahl zusätzlich zur Farbe mit Häkchen');
  });

  testWidgets('Über die App: Speicherorte und Protokoll der lokal gespeicherten Daten', (tester) async {
    tester.view.physicalSize = const Size(900, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.ensureVisible(find.text('Speicherorte'));
    expect(find.text('/home/test/.local/share/de.inneso.familynexus/databases'), findsOneWidget);
    expect(find.text('/home/test/.local/share/de.inneso.familynexus/databases/familynexus_app.db'), findsOneWidget);
    expect(find.text('Schlüsselbund des Systems (Secret Service)'), findsOneWidget);
    expect(find.text('Online beim Matrix-Anbieter'), findsOneWidget);
    expect(find.text('https://fake.test'), findsOneWidget);

    await tester.ensureVisible(find.text('Datenübersicht: alle lokal gespeicherten Daten zeigen'));
    await tester.tap(find.text('Datenübersicht: alle lokal gespeicherten Daten zeigen'));
    await tester.pumpAndSettle();
    expect(find.text('Lokal gespeicherte Daten'), findsOneWidget);
    final report = tester.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(report, contains('Datei: /home/test/.local/share/de.inneso.familynexus/databases/familynexus_app.db'));
    expect(report, isNot(contains(') (')), reason: 'keine doppelten Klammern in Überschriften');
    expect(report, contains('key=language'));
    expect(report, contains('db.app: vorhanden (Wert wird nicht angezeigt)'));
    expect(report, contains('@anna:fake.test'), reason: 'Matrix-Zwischenspeicher des angemeldeten Kontos');
    expect(report, contains('Familie „Familie Test“'));
    expect(report, contains('Anzeigename: Anna'), reason: '#261: eigener Anzeigename aus dem Matrix-Zwischenspeicher');

    // #563: Die Datei ist verschlüsselt; mit dem vorgeschlagenen Passwort kommt genau der angezeigte Text zurück.
    await tester.tap(find.byTooltip('Als Datei speichern'));
    await tester.pumpAndSettle();
    final password = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').singleWhere(RegExp(r'^[a-z]+(-[a-z]+){6}$').hasMatch);
    await tester.tap(find.text('Ich habe das Passwort notiert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await pumpExport(tester);
    final files = app.services.files as FakeFileAccess;
    expect(files.saved.single, startsWith('familynexus-local-'));
    final opened = await testExportCipher.open(files.contents[files.saved.single]!, password: password);
    expect(opened.text, report);
  });

  testWidgets('#563: der Eintrag „gespeicherte Datei öffnen“ führt zur gespeicherten Übersicht', (tester) async {
    tester.view.physicalSize = const Size(900, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.ensureVisible(find.text('Datenübersicht: gespeicherte Datei öffnen'));
    await tester.tap(find.text('Datenübersicht: gespeicherte Datei öffnen'));
    await tester.pumpAndSettle();
    expect(find.byType(SavedReportScreen), findsOneWidget);
    expect(find.text('Datei wählen'), findsOneWidget);
  });

  testWidgets('Datenübersicht der online gespeicherten Daten: Konto, Geräte, Räume, Hinweis zur Verschlüsselung', (tester) async {
    tester.view.physicalSize = const Size(900, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.ensureVisible(find.text('Datenübersicht: alle online gespeicherten Daten zeigen'));
    await tester.tap(find.text('Datenübersicht: alle online gespeicherten Daten zeigen'));
    await tester.pumpAndSettle();
    expect(find.text('Online gespeicherte Daten'), findsOneWidget);
    final report = tester.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(report, contains('Server: https://fake.test'));
    expect(report, contains('Anzeigename: Anna'));
    expect(report, contains('Gerät DEV1 (DEV1)'));
    expect(report, contains('Schlüssel-Backup (mit deinem Notfall-Schlüssel verschlüsselt): eingerichtet'));
    expect(report, contains('Ende-zu-Ende-verschlüsselt: ja'));
    expect(report, contains('Anna (@anna:fake.test) – Moderator – beigetreten'));
    expect(report, contains('Eigene Mitgliedschaft: beigetreten'));
    expect(report, contains('nur Ende-zu-Ende-verschlüsselt'));
  });

  testWidgets('#97: Hinweis „in den Geräteeinstellungen ausgeschaltet“ nutzt die Breite, Schaltfläche sichtbar', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp(lang: 'de');
    app.scheduler
      ..current = ReminderPermission.notificationsDenied
      ..grantOnRequest = false;
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await app.services.reminders!.reschedule();
    await app.services.reminders!.requestPermission();
    await openSettings(tester);
    final hint = find.textContaining('in den Geräteeinstellungen ausgeschaltet');
    await tester.scrollUntilVisible(hint, 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(hint, findsOneWidget);
    // Vorher stand der Text in einer Spalte von ca. 12 Zeichen; er muss fast die volle Breite nutzen.
    expect(tester.getSize(hint).width, greaterThan(250));
    expect(find.widgetWithText(TextButton, 'Einstellungen öffnen'), findsOneWidget);
  });
}

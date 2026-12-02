import 'dart:async';

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/app/app_scope.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/platform/mail_launcher.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/invite_link.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/features/contacts/contact_text.dart';
import 'package:family_nexus/features/family/family_screen.dart';
import 'package:family_nexus/l10n/app_delegates.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:family_nexus/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/nav.dart';
import '../support/test_app.dart';

Future<void> _openFamily(WidgetTester tester, TestApp app) async {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FamilyNexusApp(services: app.services));
  await tester.pumpAndSettle();
  await openFamily(tester);
}

void main() {
  testWidgetsApp('Moderator sieht Mitglieder mit Rolle als Text, Anfragen getrennt und die Moderator-Empfehlung', (tester) async {
    final app = await buildTestApp();
    final room = app.gateway.familyRoom!;
    room.membership['@ben:fake.test'] = MemberStatus.joined;
    room.membership['@cara:fake.test'] = MemberStatus.requested;
    await _openFamily(tester, app);

    expect(find.text('Familie Test'), findsOneWidget);
    expect(find.text('Moderator'), findsOneWidget);
    expect(find.text('Mitglied'), findsOneWidget, reason: 'Rolle nie nur über Farbe');
    expect(find.text('Beitrittsanfragen'), findsOneWidget);
    expect(find.text('Bestätigen'), findsOneWidget);
    expect(find.text('Empfehlung: Ernenne einen zweiten Moderator.'), findsOneWidget);
    expect(find.text('Mitglied einladen'), findsOneWidget);
  });

  testWidgetsApp('Mitglied sieht keine Verwaltung', (tester) async {
    final app = await buildTestApp();
    final room = app.gateway.familyRoom!;
    // Anna wird zum einfachen Mitglied (Rolle zurückgestuft, z. B. durch einen anderen Moderator).
    room.power['@anna:fake.test'] = 0;
    room.membership['@ben:fake.test'] = MemberStatus.joined;
    room.power['@ben:fake.test'] = 50;
    await _openFamily(tester, app);
    expect(find.text('Mitglied einladen'), findsNothing);
    expect(find.text('Beitrittsanfragen'), findsNothing);
    expect(find.byTooltip('Familienname ändern'), findsNothing);
    expect(find.text('Nur Moderatoren verwalten die Familie.'), findsOneWidget);
    expect(find.byType(PopupMenuButton<String>), findsWidgets, reason: 'Verifizieren bleibt für alle möglich');
  });

  testWidgetsApp('Einladungslink als QR-Code: gültiger Link, Gültigkeit wählbar (Standard 3 Tage)', (tester) async {
    final app = await buildTestApp();
    await _openFamily(tester, app);
    await tester.tap(find.text('Jemanden einladen'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('Jemanden einladen')), findsOneWidget);
    expect(find.bySemanticsLabel('QR-Code anzeigen'), findsWidgets);
    expect(find.textContaining('3 Tage gültig'), findsOneWidget);
    expect(find.text('Per E-Mail senden'), findsOneWidget);
    expect(find.text('Link kopieren'), findsOneWidget);
    // #66: Die Bestätigung steht im Dialog, nicht in einem SnackBar dahinter.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(find.text('Link kopieren'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('Link kopiert.')), findsOneWidget);
    expect(find.descendant(of: find.byType(SnackBar), matching: find.text('Link kopiert.')), findsNothing);
    final link = await app.gateway.createInviteLink();
    expect(link, startsWith('familynexus://join?'));
  });

  testWidgetsApp('Einladungsdialog: Konto-Server für Neue wählbar, Gültigkeit bleibt erhalten', (tester) async {
    final app = await buildTestApp();
    await _openFamily(tester, app);
    await tester.tap(find.text('Jemanden einladen'));
    await tester.pumpAndSettle();
    String mailedLink() => RegExp(r'https://carpeasrael\.github\.io/FamilyNexus/join/#\S+').firstMatch(app.mail.drafts.last.body)!.group(0)!;
    Future<void> mail() async {
      await tester.ensureVisible(find.text('Per E-Mail senden'));
      await tester.tap(find.text('Per E-Mail senden'));
      await tester.pumpAndSettle();
    }

    await mail();
    expect(InviteLink.check(mailedLink(), now: app.server.now()).link!.accountServer, 'fake.test', reason: 'Standard: Server des Einladenden');

    await tester.tap(find.text('7 Tage'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Erweitert')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Konto-Server für Neue'), 'not a server!');
    await tester.tap(find.text('Neuen Link erzeugen'));
    await tester.pumpAndSettle();
    expect(find.text('Das ist keine gültige Server-Adresse.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Konto-Server für Neue'), 'https://Matrix.org');
    await tester.tap(find.text('Neuen Link erzeugen'));
    await tester.pumpAndSettle();
    await mail();
    final link = InviteLink.check(mailedLink(), now: app.server.now()).link!;
    expect(link.accountServer, 'matrix.org');
    expect(link.via, 'fake.test', reason: 'der Familienraum bleibt auf dem Server des Einladenden');
    expect(link.expires.difference(app.server.now()), const Duration(days: 7), reason: 'Gültigkeit bleibt');

    await tester.tap(find.text('1 Tag'));
    await tester.pumpAndSettle();
    await mail();
    expect(InviteLink.check(mailedLink(), now: app.server.now()).link!.accountServer, 'matrix.org', reason: 'Server bleibt bei neuer Gültigkeit');
  });

  testWidgetsApp('E-78: Einladungsdialog ohne Umschalter, der Hinweis nennt die Bestätigung und behält die Mahnung', (tester) async {
    final app = await buildTestApp();
    await _openFamily(tester, app);
    await tester.tap(find.text('Jemanden einladen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ein Moderator bestätigt die Anfrage'), findsOneWidget);
    expect(find.textContaining('auch die Bestätigung muss in diese Zeit fallen'), findsOneWidget);
    expect(find.textContaining('Gib ihn nur der Person, die du einladen willst.'), findsOneWidget);
    expect(find.textContaining('automatisch'), findsNothing);

    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Erweitert')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.byType(Switch)), findsNothing);
    expect(find.text('Anfragen selbst bestätigen'), findsNothing);
  });

  test('E-78: Texte zum Beitritt sagen in beiden Sprachen nichts Automatisches zu', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final en = lookupAppLocalizations(const Locale('en'));
    for (final text in <String>[de.familyInviteLinkHint('7 Tage'), de.joinCardNote('Anna'), de.inviteMailBody('L', '7 Tage')]) {
      expect(text, isNot(contains('automatisch')));
      expect(text, contains('bestätig'));
    }
    for (final text in <String>[en.familyInviteLinkHint('7 days'), en.joinCardNote('Anna'), en.inviteMailBody('L', '7 days')]) {
      expect(text, isNot(contains('automatic')));
      expect(text, contains('confirm'));
    }
    expect(de.familyRequestCheckUnknown, 'Unbekannter oder bereits verwendeter Link');
    expect(en.familyRequestCheckUnknown, 'Unknown or already used link');
    expect(de.familyRequestCheckExpired, contains('neuen Link'));
    expect(en.familyRequestCheckExpired, contains('new link'));
  });

  test('E-79: Beitrittskarte ohne Familiennamen in beiden Sprachen', () {
    expect(lookupAppLocalizations(const Locale('de')).joinCardBodyNoName('Anna', 'fake.test'), 'Du trittst einer Familie bei. Eingeladen hat dich Anna (Konto bei fake.test).');
    expect(lookupAppLocalizations(const Locale('en')).joinCardBodyNoName('Anna', 'fake.test'), 'You are joining a family. You were invited by Anna (account at fake.test).');
  });

  test('E-78: Mailtext passt auch mit längstem Link in den Entwurf', () {
    final link = InviteLink.toWebLink('familynexus://join?${'x' * (InviteLink.maxLength - 'familynexus://join?'.length)}')!;
    final de = lookupAppLocalizations(const Locale('de')).inviteMailBody(link, 'einen Tag');
    final en = lookupAppLocalizations(const Locale('en')).inviteMailBody(link, 'one day');
    expect(de.length, lessThan(SystemMailLauncher.maxBodyLength));
    expect(en.length, lessThan(SystemMailLauncher.maxBodyLength));
  });

  testWidgetsApp('Einladungslink per E-Mail: Entwurf mit Anleitung und Link, ohne Mailprogramm wird kopiert', (tester) async {
    final app = await buildTestApp();
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _openFamily(tester, app);
    await tester.tap(find.text('Jemanden einladen'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Per E-Mail senden'));
    await tester.pumpAndSettle();
    final draft = app.mail.drafts.single;
    expect(draft.subject, 'Einladung zu FamilyNexus');
    expect(draft.body, isNot(contains('Familie Test')), reason: 'E-79: Familienname weder in der Mail noch im Link');
    expect(draft.body, contains('https://carpeasrael.github.io/FamilyNexus/join/#v=4&d='), reason: 'anklickbarer https-Link (E-68)');
    expect(draft.body, contains('3 Tage gültig'));
    expect(draft.body, contains('„Ich wurde eingeladen“'), reason: 'Anleitung nennt den Weg in der App');
    expect(draft.body, contains('Ein Moderator muss deine Anfrage bestätigen'));
    expect(draft.body, contains('Bescheid'), reason: 'Moderatoren werden nicht benachrichtigt');
    expect(draft.body, contains('Auch die Bestätigung muss in diese Zeit fallen.'));
    expect(draft.body, isNot(contains('automatisch')));
    expect(draft.body, isNot(contains('Matrix')), reason: 'keine Fachbegriffe');
    final link = RegExp(r'https://carpeasrael\.github\.io/FamilyNexus/join/#\S+').firstMatch(draft.body)!.group(0)!;
    // Issue #6: andere Gültigkeit wählen → neuer Link, Text im Entwurf passt.
    await tester.tap(find.text('7 Tage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Per E-Mail senden'));
    await tester.pumpAndSettle();
    expect(app.mail.drafts.last.body, contains('7 Tage gültig'));
    final link7 = RegExp(r'https://carpeasrael\.github\.io/FamilyNexus/join/#\S+').firstMatch(app.mail.drafts.last.body)!.group(0)!;
    expect(link7, isNot(link), reason: 'neuer Link mit neuer Gültigkeit');
    // Der Fake-Server erzeugt Links mit seiner festen Test-Uhr.
    final t = app.server.now();
    expect(InviteLink.check(link7, now: t).link!.expires.difference(t), const Duration(days: 7));
    app.mail.drafts.removeLast();
    expect(InviteLink.check(link, now: DateTime.now()).link, isNotNull, reason: 'der Link im Entwurf ist gültig');

    app.mail.available = false;
    await tester.tap(find.text('Per E-Mail senden'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(app.mail.drafts, hasLength(1));
    expect(find.text('Kein Mailprogramm gefunden. Der Link wurde stattdessen kopiert.'), findsOneWidget);
    expect(clipboard, startsWith('https://carpeasrael.github.io/FamilyNexus/join/#'), reason: 'Fallback kopiert den Link');
  });

  testWidgetsApp('Anfrage bestätigen und ablehnen', (tester) async {
    final app = await buildTestApp();
    final room = app.gateway.familyRoom!;
    room.membership['@ben:fake.test'] = MemberStatus.requested;
    room.membership['@cara:fake.test'] = MemberStatus.requested;
    // Ben nennt einen gültigen, ausgegebenen Link; Cara einen unbekannten (S2).
    room.issued['0' * 32] = DateTime.now().add(const Duration(days: 1));
    room.knockNonce['@ben:fake.test'] = '0' * 32;
    room.knockNonce['@cara:fake.test'] = 'f' * 32;
    await _openFamily(tester, app);
    expect(find.text('Gültiger Einladungslink'), findsOneWidget);
    expect(find.text('Unbekannter oder bereits verwendeter Link'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Bestätigen').last).onPressed, isNull, reason: 'unbekannter Link nicht bestätigbar');
    await tester.tap(find.text('Bestätigen').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('@ben:fake.test in die Familie aufnehmen'), findsOneWidget, reason: 'Rückfrage mit voller ID');
    expect(room.membership['@ben:fake.test'], MemberStatus.requested);
    await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen').last);
    await tester.pumpAndSettle();
    expect(room.membership['@ben:fake.test'], MemberStatus.invited);
    await tester.tap(find.text('Ablehnen').first);
    await tester.pumpAndSettle();
    expect(room.membership.containsKey('@cara:fake.test'), isFalse);
  });

  testWidgetsApp('E-78: Anfrage mit abgelaufenem Link nennt den Ausweg und ist nur noch ablehnbar', (tester) async {
    final app = await buildTestApp();
    final room = app.gateway.familyRoom!;
    room.membership['@ben:fake.test'] = MemberStatus.requested;
    room.issued['0' * 32] = app.server.now().subtract(const Duration(minutes: 1));
    room.knockNonce['@ben:fake.test'] = '0' * 32;
    await _openFamily(tester, app);
    expect(find.text('Link abgelaufen – lehne die Anfrage ab und schicke einen neuen Link'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Bestätigen')).onPressed, isNull);
    await tester.tap(find.text('Ablehnen'));
    await tester.pumpAndSettle();
    expect(room.membership.containsKey('@ben:fake.test'), isFalse);
  });

  testWidgetsApp('Ernennen und Entfernen verlangen Bestätigung', (tester) async {
    final app = await buildTestApp();
    final room = app.gateway.familyRoom!;
    room.membership['@ben:fake.test'] = MemberStatus.joined;
    await _openFamily(tester, app);

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zum Moderator ernennen').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Moderatoren können einladen'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(room.power['@ben:fake.test'], isNot(50), reason: 'ohne Bestätigung nichts geändert');

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entfernen').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Raumschlüssel werden erneuert'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Entfernen'));
    await tester.pumpAndSettle();
    expect(room.membership.containsKey('@ben:fake.test'), isFalse);
    expect(room.keyEpoch, 1);
  });

  testWidgetsApp('Einladen per Matrix-ID prüft die Eingabe', (tester) async {
    final app = await buildTestApp();
    await _openFamily(tester, app);
    expect(find.widgetWithText(TextField, 'Per Benutzer-ID einladen'), findsNothing, reason: 'nur unter „Erweitert“');
    await tester.ensureVisible(find.text('Erweitert'));
    await tester.tap(find.text('Erweitert'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Per Benutzer-ID einladen'), 'kein-mxid');
    await tester.ensureVisible(find.text('Einladen'));
    await tester.tap(find.text('Einladen'));
    await tester.pumpAndSettle();
    expect(find.text('Bitte eine gültige Benutzer-ID eingeben, z. B. @anna:beispiel.de.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Per Benutzer-ID einladen'), '@ben:fake.test');
    await tester.tap(find.text('Einladen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nachrichtenschlüssel der Familie'), findsOneWidget, reason: 'Rückfrage vor dem Einladen');
    expect(app.gateway.familyRoom!.membership['@ben:fake.test'], isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Einladen').last);
    await tester.pumpAndSettle();
    expect(app.gateway.familyRoom!.membership['@ben:fake.test'], MemberStatus.invited);
  });

  group('Einladen per Matrix-ID: Feld nach Ergebnis (#156)', () {
    Future<TestApp> open(WidgetTester tester) async {
      final app = await buildTestApp();
      await _openFamily(tester, app);
      await tester.ensureVisible(find.text('Erweitert'));
      await tester.tap(find.text('Erweitert'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Per Benutzer-ID einladen'), '@ben:fake.test');
      await tester.ensureVisible(find.text('Einladen'));
      await tester.tap(find.text('Einladen'));
      await tester.pumpAndSettle();
      return app;
    }

    String field(WidgetTester tester) => tester.widget<TextField>(find.widgetWithText(TextField, 'Per Benutzer-ID einladen')).controller!.text;

    testWidgetsApp('Fehlschlag: Meldung, die ID bleibt für den Neuversuch stehen', (tester) async {
      final app = await open(tester);
      app.gateway.inviteError = const GatewayException(GatewayError.serverUnreachable);
      await tester.tap(find.widgetWithText(FilledButton, 'Einladen').last);
      await tester.pumpAndSettle();
      expect(find.text('Einladung gesendet.'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(field(tester), '@ben:fake.test');
      expect(app.gateway.familyRoom!.membership['@ben:fake.test'], isNull);

      // Neuversuch ohne erneutes Tippen gelingt.
      app.gateway.inviteError = null;
      await tester.ensureVisible(find.text('Einladen').first);
      await tester.tap(find.text('Einladen').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Einladen').last);
      await tester.pumpAndSettle();
      expect(app.gateway.familyRoom!.membership['@ben:fake.test'], MemberStatus.invited);
      expect(field(tester), isEmpty);
    });

    testWidgetsApp('Erfolg: Meldung und leeres Feld', (tester) async {
      final app = await open(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Einladen').last);
      await tester.pumpAndSettle();
      expect(find.text('Einladung gesendet.'), findsOneWidget);
      expect(field(tester), isEmpty);
      expect(app.gateway.familyRoom!.membership['@ben:fake.test'], MemberStatus.invited);
    });

    testWidgetsApp('Abbruch der Rückfrage: die ID bleibt stehen', (tester) async {
      final app = await open(tester);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(field(tester), '@ben:fake.test');
      expect(app.gateway.familyRoom!.membership['@ben:fake.test'], isNull);
    });
  });

  testWidgetsApp('Geänderte Identität: Warnung, Badge mit Text, Akzeptieren nur nach Rückfrage', (tester) async {
    final app = await buildTestApp();
    final room = app.gateway.familyRoom!;
    room.membership['@ben:fake.test'] = MemberStatus.joined;
    room.identityChanged.add('@ben:fake.test');
    await _openFamily(tester, app);
    expect(find.text('Identität geändert'), findsOneWidget);
    expect(find.textContaining('Sicherheitsschlüssel von Ben'), findsOneWidget);
    await tester.tap(find.byTooltip('Aktionen für Ben'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Änderung akzeptieren').last);
    await tester.pumpAndSettle();
    expect(room.identityChanged, isNotEmpty, reason: 'ohne Bestätigung unverändert');
    await tester.tap(find.widgetWithText(FilledButton, 'Änderung akzeptieren'));
    await tester.pumpAndSettle();
    expect(room.identityChanged, isEmpty);
    expect(find.text('Identität geändert'), findsNothing);
  });

  testWidgetsApp('Familie umbenennen (Moderator)', (tester) async {
    final app = await buildTestApp();
    await _openFamily(tester, app);
    await tester.tap(find.byTooltip('Familienname ändern'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name der Familie'), 'Neue Familie');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(app.gateway.family!.name, 'Neue Familie');
  });

  testWidgetsApp('E-99: Moderator sieht den Eintrag „Kalender-Themen“ und öffnet den Themenbildschirm', (tester) async {
    final app = await buildTestApp();
    await _openFamily(tester, app);
    expect(find.text('Kalender-Themen'), findsOneWidget);
    await tester.ensureVisible(find.text('Kalender-Themen'));
    await tester.tap(find.text('Kalender-Themen'));
    await tester.pumpAndSettle();
    expect(find.text('Thema anlegen'), findsOneWidget);
    expect(find.text('Noch keine Themen. Lege das erste an.'), findsOneWidget);
  });

  testWidgetsApp('E-99: Mitglied sieht den Eintrag „Kalender-Themen“ nicht', (tester) async {
    final app = await buildTestApp();
    final room = app.gateway.familyRoom!;
    room.power['@anna:fake.test'] = 0;
    room.membership['@ben:fake.test'] = MemberStatus.joined;
    room.power['@ben:fake.test'] = 50;
    await _openFamily(tester, app);
    expect(find.text('Nur Moderatoren verwalten die Familie.'), findsOneWidget);
    expect(find.text('Kalender-Themen'), findsNothing);
    expect(find.byIcon(Icons.palette_outlined), findsNothing);
  });

  testWidgetsApp('E-99: ohne Kalender-Controller ist der Eintrag ausgeblendet, nicht deaktiviert', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await buildTestApp();
    expect(app.services.calendar, isNull, reason: 'der Kalender wurde nicht geöffnet');
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('de'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: buildTheme(Brightness.light),
      home: AppScope(services: app.services, child: const Scaffold(body: FamilyScreen())),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Mitglied einladen'), findsOneWidget, reason: 'Kontrolle: Moderator, Verwaltung sichtbar');
    expect(find.text('Kalender-Themen'), findsNothing);
    expect(find.byIcon(Icons.palette_outlined), findsNothing);
  });

  group('#574: „Nachricht schreiben“ schließt nur die eigene Route', () {
    Widget overBase(TestApp app) => AppScope(
          services: app.services,
          child: MaterialApp(
            locale: const Locale('de'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            theme: buildTheme(Brightness.light),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: FamilyScreen()))),
                  child: const Text('Basis-Öffnen'),
                ),
              ),
            ),
          ),
        );

    Future<void> join(TestApp app, String name) async {
      app.server.addAccount(name, 'geheim456');
      final dev = app.server.newDevice();
      await dev.login(server: ServerUrl.tryParse(app.server.host)!, username: name, password: 'geheim456');
      final room = app.gateway.familyRoom!;
      room.membership['@$name:fake.test'] = MemberStatus.joined;
      dev.attachFamilyRoom(room.id);
    }

    Future<TestApp> start(WidgetTester tester, List<String> names) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await buildTestApp();
      for (final n in names) {
        await join(app, n);
      }
      app.gateway.holdDirectChat = Completer<void>();
      await tester.pumpWidget(overBase(app));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Basis-Öffnen'));
      await tester.pumpAndSettle();
      expect(find.byType(FamilyScreen), findsOneWidget);
      return app;
    }

    Future<void> write(WidgetTester tester, String name) async {
      await tester.tap(find.byTooltip('Nachricht schreiben: $name'));
      await tester.pump();
    }

    Future<void> finish(WidgetTester tester, TestApp app) async {
      app.gateway.holdDirectChat!.complete();
      await tester.pumpAndSettle();
    }

    testWidgetsApp('(a) Dialog darüber: Dialog bleibt, Familienseite schließt, Chat wird angefordert', (tester) async {
      final app = await start(tester, <String>['ben']);
      await write(tester, 'ben');
      unawaited(showDialog<void>(
        context: tester.element(find.byType(FamilyScreen)),
        useRootNavigator: false,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(title: Text('Verifizierung-Dialog')),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Verifizierung-Dialog'), findsOneWidget);
      await finish(tester, app);
      expect(find.byType(FamilyScreen), findsNothing, reason: 'die eigene Seite ist zu');
      expect(find.text('Verifizierung-Dialog'), findsOneWidget, reason: 'der fremde Dialog bleibt');
      expect(app.services.chatRequest.value, isNotNull);
    });

    testWidgetsApp('(b) Aktionsmenü eines zweiten Mitglieds offen: Menü bleibt, Seite schließt, Chat angefordert', (tester) async {
      final app = await start(tester, <String>['ben', 'cara']);
      await write(tester, 'ben');
      await tester.tap(find.byTooltip('Aktionen für cara'));
      await tester.pumpAndSettle();
      expect(find.text('Verifizieren'), findsOneWidget);
      await finish(tester, app);
      expect(find.byType(FamilyScreen), findsNothing);
      expect(find.text('Verifizieren'), findsOneWidget, reason: 'das fremde Menü bleibt');
      expect(app.services.chatRequest.value, isNotNull);
    });

    testWidgetsApp('(c) Standardfall: Seite schließt, Chat angefordert', (tester) async {
      final app = await start(tester, <String>['ben']);
      await write(tester, 'ben');
      await finish(tester, app);
      expect(find.byType(FamilyScreen), findsNothing);
      expect(find.text('Basis-Öffnen'), findsOneWidget);
      expect(app.services.chatRequest.value, isNotNull);
    });

    testWidgetsApp('(d) Kachel ungemountet: eigene Seite schließt, Chat angefordert', (tester) async {
      final app = await start(tester, <String>['ben', 'cara']);
      await write(tester, 'cara');
      app.gateway.familyRoom!.membership.remove('@ben:fake.test');
      app.server.notifyAll();
      await tester.pumpAndSettle();
      await finish(tester, app);
      expect(find.byType(FamilyScreen), findsNothing);
      expect(find.text('Basis-Öffnen'), findsOneWidget);
      expect(app.services.chatRequest.value, isNotNull);
    });

    testWidgetsApp('(e) Seite schon geschlossen: kein zweites pop, Chat angefordert', (tester) async {
      final app = await start(tester, <String>['ben']);
      await write(tester, 'ben');
      Navigator.of(tester.element(find.byType(FamilyScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Basis-Öffnen'), findsOneWidget);
      await finish(tester, app);
      expect(find.text('Basis-Öffnen'), findsOneWidget, reason: 'die Basisroute blieb offen');
      expect(app.services.chatRequest.value, isNotNull);
    });
  });

  group('#119 K5: Sperre der Kontakte durch Moderatoren (Familienkarte)', () {
  const String blockMenu = 'Kontakte außerhalb der Familie sperren';
  const String allowMenu = 'Kontakte außerhalb der Familie erlauben';
  const String lockBadge = 'Kontakte gesperrt';
    Future<TestApp> open(WidgetTester tester, {bool contacts = true, bool moderator = true}) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await buildTestApp(contactsEnabled: contacts);
      final room = app.gateway.familyRoom!;
      room.membership['@ben:fake.test'] = MemberStatus.joined;
      room.membership['@cara:fake.test'] = MemberStatus.joined;
      room.power['@cara:fake.test'] = 50;
      room.membership['@emil:fake.test'] = MemberStatus.invited;
      if (!moderator) {
        room.power['@anna:fake.test'] = 0;
        room.power['@cara:fake.test'] = 50;
      }
      await tester.pumpWidget(FamilyNexusApp(services: app.services));
      await tester.pumpAndSettle();
      await openFamily(tester);
      return app;
    }

    Future<void> menu(WidgetTester tester, String name) async {
      await tester.tap(find.byTooltip('Aktionen für $name'));
      await tester.pumpAndSettle();
    }

    testWidgetsApp('Menüeintrag nur für Mitglieder (beigetreten oder eingeladen), nie für mich oder einen Moderator', (tester) async {
      await open(tester);
      await menu(tester, 'Ben');
      expect(find.text(blockMenu), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await menu(tester, '@cara:fake.test');
      expect(find.text(blockMenu), findsNothing, reason: 'Moderatoren sind nie sperrbar');
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await menu(tester, '@emil:fake.test');
      expect(find.text(blockMenu), findsOneWidget, reason: 'auch ein eingeladenes Mitglied');
    });

    testWidgetsApp('ohne Kontakt-Controller (Freigabe aus) und als Mitglied gibt es den Eintrag nicht', (tester) async {
      await open(tester, contacts: false);
      await menu(tester, 'Ben');
      expect(find.text(blockMenu), findsNothing);
      expect(find.text(lockBadge), findsNothing);
    });

    testWidgetsApp('als Mitglied (kein Moderator) gibt es den Eintrag nicht', (tester) async {
      await open(tester, moderator: false);
      await menu(tester, 'Ben');
      expect(find.text(blockMenu), findsNothing);
    });

    testWidgetsApp('Sperren: Bestätigung nennt Folgen, Grenzen und „App prüft kein Alter“; ohne Bestätigung nichts gesendet', (tester) async {
      final app = await open(tester);
      await menu(tester, 'Ben');
      await tester.tap(find.text(blockMenu));
      await tester.pumpAndSettle();
      expect(find.text('Kontakte für ${isolateText('Ben')} sperren?'), findsOneWidget);
      expect(find.textContaining('Nichts wird gelöscht'), findsOneWidget);
      expect(find.textContaining('nur in dieser App'), findsOneWidget);
      expect(find.textContaining('Die App prüft kein Alter'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(app.gateway.publishedMemberPolicies, isEmpty);
      expect(find.text(lockBadge), findsNothing);

      await menu(tester, 'Ben');
      await tester.tap(find.text(blockMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, blockMenu));
      await tester.pumpAndSettle();
      expect(app.gateway.publishedMemberPolicies.single.userId, '@ben:fake.test');
      expect(app.gateway.publishedMemberPolicies.single.blocked, isTrue);
      expect(find.text(lockBadge), findsOneWidget, reason: 'Kennzeichen als Text');
      expect(find.byIcon(Icons.lock_outline), findsOneWidget, reason: 'und als Symbol, nie nur Farbe');
      expect(find.bySemanticsLabel(lockBadge), findsWidgets);

      await menu(tester, 'Ben');
      expect(find.text(allowMenu), findsOneWidget);
      expect(find.text(blockMenu), findsNothing);
      await tester.tap(find.text(allowMenu));
      await tester.pumpAndSettle();
      expect(find.text('Kontakte für ${isolateText('Ben')} erlauben?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, allowMenu));
      await tester.pumpAndSettle();
      expect(app.gateway.publishedMemberPolicies.last.blocked, isFalse);
      expect(find.text(lockBadge), findsNothing);
    });

    testWidgetsApp('Fehler beim Senden erscheint als Fehlertext, nie als Erfolg, ohne Kennzeichen', (tester) async {
      final app = await open(tester);
      app.gateway.failPublishes = true;
      await menu(tester, 'Ben');
      await tester.tap(find.text(blockMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, blockMenu));
      await tester.pumpAndSettle();
      expect(find.text('Erledigt.'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(lockBadge), findsNothing);
      expect(app.gateway.publishedMemberPolicies, isEmpty);
    });

    testWidgetsApp('Englisch: Texte und Semantik', (tester) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await buildTestApp(contactsEnabled: true, lang: 'en');
      final room = app.gateway.familyRoom!;
      room.membership['@ben:fake.test'] = MemberStatus.joined;
      await tester.pumpWidget(FamilyNexusApp(services: app.services));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Family'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Actions for Ben'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block contacts outside the family'));
      await tester.pumpAndSettle();
      expect(find.textContaining('The app does not check age'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Block contacts outside the family'));
      await tester.pumpAndSettle();
      expect(find.text('Contacts blocked'), findsOneWidget);
      expect(find.bySemanticsLabel('Contacts blocked'), findsWidgets);
    });
  });
}

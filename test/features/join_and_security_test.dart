import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/invite_link.dart';
import 'package:family_nexus/domain/security.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/features/security/security_panel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import '../support/fake_matrix.dart';
import '../support/invite_links.dart';
import '../support/nav.dart';
import '../support/semantics_snapshot.dart';
import '../support/test_app.dart';

Future<void> _pump(WidgetTester tester, TestApp app) async {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FamilyNexusApp(services: app.services));
  await tester.pumpAndSettle();
}

/// Zwei Bilder: Dialog-Route öffnen (Post-Frame) und aufbauen. `pumpAndSettle` wäre wegen
/// laufender Fortschrittsanzeigen nie fertig.
Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _tap(WidgetTester tester, String text) async {
  var f = find.widgetWithText(FilledButton, text);
  if (f.evaluate().isEmpty) f = find.widgetWithText(OutlinedButton, text);
  if (f.evaluate().isEmpty) f = find.widgetWithText(TextButton, text);
  if (f.evaluate().isEmpty) f = find.text(text);
  await tester.ensureVisible(f.first);
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

/// Anna (Moderatorin) hat eine Familie; Ben meldet sich neu an und hat keine.
Future<({TestApp ben, FakeMatrixGateway anna, String link})> _benWithoutFamily({bool securityReady = true}) async {
  final annaApp = await buildTestApp();
  final server = annaApp.server;
  // Die App prüft Links gegen die echte Uhr; eine feste Test-Uhr ließe sie nach 24 h ablaufen.
  server.now = () => DateTime.now().toUtc();
  final link = await annaApp.gateway.createInviteLink();
  final ben = await buildTestApp(loggedIn: false, server: server);
  await ben.gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
  if (securityReady) await ben.gateway.setUpSecurity();
  return (ben: ben, anna: annaApp.gateway, link: link);
}

void main() {
  group('Beitreten per Link', () {
    testWidgets('Link einfügen → Beitrittskarte → Anfrage wartet → Moderator bestätigt → Einladung annehmen', (tester) async {
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      expect(find.text('Schritt 3 von 3'), findsOneWidget);
      await _tap(tester, 'Beitreten');
      await tester.enterText(find.widgetWithText(TextField, 'Einladungslink'), s.link);
      await _tap(tester, 'Weiter');
      expect(find.text('Du trittst einer Familie bei. Eingeladen hat dich Anna (Konto bei fake.test).'), findsOneWidget,
          reason: 'Namen statt technischer IDs');
      expect(find.textContaining('@anna:fake.test'), findsNothing, reason: 'ID nur unter „Details“');
      await _tap(tester, 'Details');
      expect(find.text('@anna:fake.test'), findsOneWidget);
      await _tap(tester, 'Beitritt anfragen');
      expect(find.textContaining('Fast geschafft! Anna muss dich noch bestätigen.'), findsOneWidget);
      expect(s.anna.family!.requests.single.userId, '@ben:fake.test');

      await s.anna.approveRequest('@ben:fake.test');
      await tester.pumpAndSettle();
      // Die eigene, bestätigte Anfrage wird ohne weiteren Tipp angenommen (E-49).
      expect(s.ben.gateway.family!.myRole, Role.member);
      expect(s.ben.store.data['onboardingDone'], 'true');
      expect(findNavigation(), findsOneWidget, reason: 'Hauptansicht');
    });

    testWidgets('Familien-Code statt Link: Anfrage wartet, Moderator bestätigt ausdrücklich, Beitritt', (tester) async {
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      await _tap(tester, 'Beitreten');
      await _tap(tester, 'Ohne Link beitreten (Familien-Code)');
      await tester.enterText(find.widgetWithText(TextField, 'Familien-Code'), 'kein code');
      await _tap(tester, 'Beitritt anfragen');
      expect(find.textContaining('kein gültiger Familien-Code'), findsOneWidget);
      expect(s.anna.family!.requests, isEmpty);

      await tester.enterText(find.widgetWithText(TextField, 'Familien-Code'), s.anna.family!.roomId);
      await _tap(tester, 'Beitritt anfragen');
      expect(find.textContaining('Fast geschafft!'), findsOneWidget);
      final req = s.anna.family!.requests.single;
      expect(req.userId, '@ben:fake.test');
      expect(req.request, RequestCheck.code, reason: 'ohne Link nie automatisch bestätigt');
      await tester.pumpAndSettle();
      expect(s.anna.family!.member('@ben:fake.test')!.status, MemberStatus.requested);

      await s.anna.approveRequest('@ben:fake.test');
      await tester.pumpAndSettle();
      expect(s.ben.gateway.family!.myRole, Role.member);
    });

    testWidgets('Ablehnung wird der anfragenden Person angezeigt; danach geht es neu los', (tester) async {
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      await _tap(tester, 'Beitreten');
      await tester.enterText(find.widgetWithText(TextField, 'Einladungslink'), s.link);
      await _tap(tester, 'Weiter');
      await _tap(tester, 'Beitritt anfragen');
      expect(find.textContaining('Fast geschafft!'), findsOneWidget);
      await s.anna.rejectRequest('@ben:fake.test');
      await tester.pumpAndSettle();
      expect(find.textContaining('Deine Anfrage wurde abgelehnt'), findsOneWidget);
      expect(find.textContaining('Fast geschafft!'), findsNothing);
      await _tap(tester, 'Verstanden');
      expect(find.textContaining('Deine Anfrage wurde abgelehnt'), findsNothing);
      expect(find.text('Einladungslink'), findsOneWidget);
    });

    testWidgets('Details zeigen in Warte- und Ablehnungsansicht den aktuellen Stand; Kopieren übernimmt ihn (#116)', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      await _tap(tester, 'Beitreten');
      await tester.enterText(find.widgetWithText(TextField, 'Einladungslink'), s.link);
      await _tap(tester, 'Weiter');
      await _tap(tester, 'Beitritt anfragen');

      s.ben.gateway.joinRequestDiagnostic = 'Zustand: knock';
      await _tap(tester, 'Details');
      expect(find.text('Zustand: knock'), findsOneWidget);
      await _tap(tester, 'Kopieren');
      expect(copied, 'Zustand: knock');
      expect(find.text('Kopiert'), findsOneWidget);
      await _tap(tester, 'Schließen');

      s.ben.gateway.joinRequestDiagnostic = 'Zustand: timeout(body)';
      await _tap(tester, 'Details');
      expect(find.text('Zustand: timeout(body)'), findsOneWidget);
      await _tap(tester, 'Schließen');

      await s.anna.rejectRequest('@ben:fake.test');
      await tester.pumpAndSettle();
      expect(find.textContaining('Deine Anfrage wurde abgelehnt'), findsOneWidget);
      s.ben.gateway.joinRequestDiagnostic = 'Zustand: leaveRejected';
      await _tap(tester, 'Details');
      expect(find.text('Zustand: leaveRejected'), findsOneWidget);
      await _tap(tester, 'Kopieren');
      expect(copied, 'Zustand: leaveRejected');
    });

    testWidgets('Moderator-Abzeichen am Menüknopf und Menüeintrag „Familie“ zählt offene Anfragen', (tester) async {
      final annaApp = await buildTestApp();
      annaApp.server.now = () => DateTime.now().toUtc();
      final link = await annaApp.gateway.createInviteLink();
      final ben = await buildTestApp(loggedIn: false, server: annaApp.server);
      await ben.gateway.login(server: ServerUrl.tryParse(annaApp.server.host)!, username: 'ben', password: 'geheim456');
      await ben.gateway.setUpSecurity();
      await ben.gateway.requestToJoin(InviteLink.tryParse(link, now: DateTime.now(), ownHost: 'fake.test')!);
      final semantics = tester.ensureSemantics();
      await _pump(tester, annaApp);
      final menuBadge = find.descendant(of: find.byType(AppBar), matching: find.text('1'));
      expect(menuBadge, findsOneWidget, reason: 'Abzeichen am Menüknopf (seit E-105 nicht mehr am Tab)');
      expect(navTab('1'), findsNothing);
      // #326: Screenreader-Hinweis im Singular („1 offene Anfrage“, nicht „1 offene Anfragen“).
      final bar = semanticsSnapshot(tester, find.byType(AppBar));
      expect(bar, contains('H=Familie – 1 offene Anfrage T=Menü öffnen button tap'), reason: 'Label und Tooltip bleiben, der Hinweis kommt dazu: $bar');
      await tester.tap(find.byTooltip('Menü öffnen'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('Familie – 1 offene Anfrage')), findsWidgets, reason: 'Menüeintrag Familie');
      expect(find.bySemanticsLabel(RegExp('1 offene Anfragen')), findsNothing);
      await annaApp.gateway.rejectRequest('@ben:fake.test');
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(Drawer), matching: find.byType(Badge)).evaluate().where((e) => (e.widget as Badge).isLabelVisible), isEmpty,
          reason: 'der offene Drawer aktualisiert sich');
      await tester.tapAt(const Offset(20, 300)); // Menü schließen
      await tester.pumpAndSettle();
      expect(menuBadge, findsNothing);
      semantics.dispose();
    });

    testWidgets('E-79: Link der Version 3 zeigt die Karte weiter mit Familienname', (tester) async {
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      await _tap(tester, 'Beitreten');
      final invite = InviteLink.tryParse(s.link, now: DateTime.now(), ownHost: 'fake.test')!;
      final old = v3Link(inviteFields(
        room: invite.roomId,
        via: invite.via,
        srv: invite.accountServer,
        inv: invite.inviter,
        exp: invite.expires.millisecondsSinceEpoch ~/ 1000,
        family: 'Familie Test',
        by: invite.inviterName,
        n: invite.nonce,
      ));
      await tester.enterText(find.widgetWithText(TextField, 'Einladungslink'), old);
      await _tap(tester, 'Weiter');
      expect(find.text('Du trittst der Familie „Familie Test“ bei. Eingeladen hat dich Anna (Konto bei fake.test).'), findsOneWidget);
    });

    testWidgets('abgelaufener oder manipulierter Link wird abgelehnt, nichts wird gesendet', (tester) async {
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      await _tap(tester, 'Beitreten');
      final expired = InviteLink.create(
        roomId: s.anna.family!.roomId,
        via: 'fake.test',
        inviter: '@anna:fake.test',
        now: DateTime.now().subtract(const Duration(days: 3)),
        validity: const Duration(hours: 1),
        nonce: '0123456789abcdef0123456789abcdef',
      );
      // Issue #6: je Ursache eine eigene, verständliche Meldung.
      final cases = <String, String>{
        expired: 'Dieser Einladungslink ist abgelaufen. Bitte die Person, die dich einlädt, um einen neuen Link.',
        'familynexus://join?v=1&room=x': 'Der Link ist unvollständig oder beschädigt – oft passiert das beim Weiterleiten. Bitte kopiere ihn noch einmal vollständig oder scanne den QR-Code.',
        'hallo': 'Das ist kein Einladungslink. Ein Einladungslink beginnt mit „https://carpeasrael.github.io/FamilyNexus/join/“ oder „familynexus://join“.',
        s.link.replaceFirst('familynexus', 'https'): 'Das ist kein Einladungslink. Ein Einladungslink beginnt mit „https://carpeasrael.github.io/FamilyNexus/join/“ oder „familynexus://join“.',
        s.link.replaceFirst('v=4', 'v=9'): 'Dieser Link stammt aus einer neueren Version von FamilyNexus. Bitte aktualisiere die App und versuche es noch einmal.',
      };
      for (final c in cases.entries) {
        await tester.enterText(find.widgetWithText(TextField, 'Einladungslink'), c.key);
        await _tap(tester, 'Weiter');
        expect(find.text(c.value), findsOneWidget, reason: c.key);
      }
      expect(s.anna.family!.requests, isEmpty);
    });

    testWidgets('Anfrage zurückziehen', (tester) async {
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      await _tap(tester, 'Beitreten');
      await tester.enterText(find.widgetWithText(TextField, 'Einladungslink'), s.link);
      await _tap(tester, 'Weiter');
      await _tap(tester, 'Beitritt anfragen');
      await _tap(tester, 'Anfrage zurückziehen');
      expect(s.anna.family!.requests, isEmpty);
      expect(find.text('Einladungslink'), findsOneWidget);
    });

    testWidgets('Deep Link/QR aus der Kamera-App: Beitrittskarte erscheint im Familienschritt', (tester) async {
      final s = await _benWithoutFamily();
      s.ben.links.initial = s.link;
      await _pump(tester, s.ben);
      expect(find.widgetWithText(FilledButton, 'Beitritt anfragen'), findsOneWidget);
      await _tap(tester, 'Verwerfen');
      expect(s.anna.family!.requests, isEmpty, reason: 'ohne Bestätigung wird nie gesendet');
      expect(s.ben.services.settings.settings.pendingInvite, isNull, reason: 'verworfener Link wird nicht aufbewahrt');
    });

    testWidgets('ungültiger Deep Link zeigt Hinweis und löst nichts aus', (tester) async {
      final s = await _benWithoutFamily();
      await _pump(tester, s.ben);
      s.ben.links.controller.add('familynexus://join?v=1&room=!x:y&evil=1');
      await tester.pumpAndSettle();
      expect(find.text('Der Link ist unvollständig oder beschädigt – oft passiert das beim Weiterleiten. Bitte kopiere ihn noch einmal vollständig oder scanne den QR-Code.'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Beitritt anfragen'), findsNothing);
    });

    testWidgets('Per Matrix-ID eingeladenes Konto: Einladungskarte statt „Gründen oder Beitreten“, ein Tipp genügt', (tester) async {
      final s = await _benWithoutFamily();
      await s.anna.inviteUser('@ben:fake.test');
      await _pump(tester, s.ben);
      expect(find.text('Du wurdest eingeladen'), findsOneWidget);
      expect(find.text('Familie Test'), findsOneWidget);
      expect(find.text('Einladung von Anna'), findsOneWidget, reason: 'Name statt ID');
      expect(find.textContaining('zu keiner Beitrittsanfrage'), findsOneWidget, reason: 'Warnung bei unerwarteter Einladung');
      expect(find.textContaining('@anna:fake.test'), findsOneWidget, reason: 'die Warnung nennt die vollständige ID (E-37)');
      expect(find.byType(SegmentedButton<bool>), findsNothing, reason: 'keine Frage nach Gründen/Beitreten');
      expect(find.text('Gründe eine neue Familie oder tritt einer bestehenden bei.'), findsNothing);
      expect(s.ben.gateway.family, isNull, reason: 'ohne Tipp kein Beitritt');

      await _tap(tester, '„Familie Test“ beitreten');
      expect(s.ben.gateway.family!.myRole, Role.member);
      expect(s.ben.store.data['onboardingDone'], 'true');
      expect(findNavigation(), findsOneWidget);
    });

    testWidgets('Trotz Einladung: „andere Familie gründen oder beitreten“ zeigt die Auswahl', (tester) async {
      final s = await _benWithoutFamily();
      await s.anna.inviteUser('@ben:fake.test');
      await _pump(tester, s.ben);
      await _tap(tester, 'Stattdessen eine neue Familie gründen oder einer anderen beitreten');
      expect(find.byType(SegmentedButton<bool>), findsOneWidget);
      expect(find.text('Gründe eine neue Familie oder tritt einer bestehenden bei.'), findsOneWidget);
      expect(s.ben.gateway.family, isNull);
    });

    testWidgets('Einladung ablehnen', (tester) async {
      final s = await _benWithoutFamily();
      await s.anna.inviteUser('@ben:fake.test');
      await _pump(tester, s.ben);
      await _tap(tester, 'Ablehnen');
      expect(s.ben.gateway.invitations, isEmpty);
      expect(s.ben.gateway.family, isNull);
    });
  });

  group('Schlüsselsicherung', () {
    testWidgets('Ersteinrichtung: Schlüssel wird einmalig gezeigt, ohne Bestätigung kein Weiter', (tester) async {
      final app = await buildTestApp(loggedIn: false);
      await app.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await _pump(tester, app);
      await _tap(tester, 'Notfall-Schlüssel erstellen');
      expect(find.textContaining('Er wird nur jetzt angezeigt.'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Weiter').first).onPressed, isNull);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await _tap(tester, 'Weiter');
      expect(find.textContaining('Er wird nur jetzt angezeigt.'), findsNothing, reason: 'Schlüssel verschwindet nach Bestätigung');
      expect(app.gateway.securityState, SecurityState.ready);
      expect(find.byType(SegmentedButton<bool>), findsOneWidget, reason: 'automatisch weiter zum Familienschritt');
    });

    testWidgets('Zustand ist schon „bereit“, bevor der Schlüssel zurückkommt: Schlüssel wird trotzdem gezeigt (#10)', (tester) async {
      final app = await buildTestApp(loggedIn: false);
      app.server.securityKeyDelay = const Duration(seconds: 2);
      await app.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await _pump(tester, app);
      final create = find.widgetWithText(FilledButton, 'Notfall-Schlüssel erstellen');
      await tester.ensureVisible(create);
      await tester.tap(create);
      await _pumpFrames(tester);
      expect(app.gateway.securityState, SecurityState.ready);
      expect(find.byType(SegmentedButton<bool>), findsNothing, reason: 'nicht weiter, solange der Schlüssel aussteht');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.textContaining('Er wird nur jetzt angezeigt.'), findsOneWidget);
      expect(find.byType(SegmentedButton<bool>), findsNothing);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await _tap(tester, 'Weiter');
      expect(find.byType(SegmentedButton<bool>), findsOneWidget, reason: 'erst nach Bestätigung zum Familienschritt');
    });

    testWidgets('Server verlangt Passwort: Dialog, falsches Passwort scheitert, richtiges gelingt', (tester) async {
      final app = await buildTestApp(loggedIn: false);
      app.server.requirePasswordForSecurity = true;
      await app.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await _pump(tester, app);
      await _tap(tester, 'Notfall-Schlüssel erstellen');
      expect(find.text('Passwort bestätigen'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Passwort'), 'falsch');
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Weiter')));
      await tester.pumpAndSettle();
      expect(find.text('Benutzername oder Passwort stimmen nicht.'), findsOneWidget);
      expect(app.gateway.securityState, SecurityState.needsSetup);
      await _tap(tester, 'Notfall-Schlüssel erstellen');
      await tester.enterText(find.widgetWithText(TextField, 'Passwort'), 'geheim123');
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Weiter')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Er wird nur jetzt angezeigt.'), findsOneWidget);
    });

    testWidgets('Einstellungen: neuer Notfall-Schlüssel ersetzt den alten (#11)', (tester) async {
      final first = await buildTestApp();
      final oldKey = first.server.recoveryKeys['@anna:fake.test']!;
      await _pump(tester, first);
      await openSettings(tester);
      await _tap(tester, 'Neuen Notfall-Schlüssel erstellen');
      expect(find.byType(RecoveryKeyRenewScreen), findsOneWidget);
      expect(find.textContaining('Danach gilt in der App nur noch der neue'), findsOneWidget);
      await _tap(tester, 'Neuen Notfall-Schlüssel erstellen');
      final newKey = first.server.recoveryKeys['@anna:fake.test']!;
      expect(newKey, isNot(oldKey));
      expect(find.textContaining('Er wird nur jetzt angezeigt.'), findsOneWidget);
      expect(first.protection.last, isTrue, reason: 'Bildschirmschutz, solange der Schlüssel zu sehen ist');
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Weiter').first).onPressed, isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('Er wird nur jetzt angezeigt.'), findsOneWidget, reason: 'kein Zurück, solange der neue Schlüssel nicht bestätigt ist');
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await _tap(tester, 'Weiter');
      expect(find.byType(RecoveryKeyRenewScreen), findsNothing, reason: 'zurück zu den Einstellungen');
      expect(first.gateway.securityState, SecurityState.ready);

      // Zweites Gerät: nur noch der neue Schlüssel schaltet frei.
      final second = await buildTestApp(loggedIn: false, server: first.server);
      await second.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await expectLater(second.gateway.restoreSecurity(oldKey), throwsA(isA<GatewayException>()));
      await second.gateway.restoreSecurity(newKey);
      expect(second.gateway.securityState, SecurityState.ready);
    });

    testWidgets('neuer Notfall-Schlüssel nur auf verifiziertem Gerät', (tester) async {
      final first = await buildTestApp();
      final second = await buildTestApp(loggedIn: false, server: first.server);
      await second.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await expectLater(second.gateway.resetRecoveryKey(), throwsA(isA<GatewayException>()));
    });

    testWidgets('zweites Gerät: Wiederherstellung mit Schlüssel (falscher, dann richtiger)', (tester) async {
      final first = await buildTestApp();
      final key = first.server.recoveryKeys['@anna:fake.test']!;
      final second = await buildTestApp(loggedIn: false, server: first.server);
      await second.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await _pump(tester, second);
      expect(find.text('Dieses Gerät freischalten'), findsWidgets);
      expect(find.text('Mit „Gerät DEV1“ bestätigen'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Notfall-Schlüssel'), 'falsch');
      await _tap(tester, 'Freischalten');
      expect(find.text('Der Notfall-Schlüssel passt nicht. Bitte prüfe ihn noch einmal.'), findsOneWidget);
      expect(second.gateway.securityState, SecurityState.needsRestore);
      await tester.enterText(find.widgetWithText(TextField, 'Notfall-Schlüssel'), key);
      await _tap(tester, 'Freischalten');
      expect(second.gateway.securityState, SecurityState.ready);
    });

    testWidgets('zweites Gerät: Emoji-Verifizierung über beide Geräte', (tester) async {
      final first = await buildTestApp();
      final second = await buildTestApp(loggedIn: false, server: first.server);
      await second.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await _pump(tester, second);

      // Gerät 2 startet die Verifizierung mit Gerät 1.
      await tester.tap(find.text('Mit „Gerät DEV1“ bestätigen'));
      await _pumpFrames(tester);
      expect(find.text('Warte auf die Gegenseite …'), findsOneWidget);
      // Gerät 1 erhält die Anfrage (eigene App-Instanz) und nimmt an.
      expect(first.gateway.verification!.phase, VerificationPhase.incomingRequest);
      await first.gateway.acceptVerification();
      await _pumpFrames(tester);
      expect(find.textContaining('Vergleiche diese Symbole'), findsOneWidget);
      expect(find.text('🐶'), findsOneWidget);
      await tester.tap(find.text('Sie stimmen überein'));
      await _pumpFrames(tester);
      expect(find.text('Warte auf Bestätigung der Gegenseite …'), findsOneWidget);
      await first.gateway.confirmEmojiMatch(true);
      await _pumpFrames(tester);
      expect(find.text('Verifiziert.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Schließen'));
      await tester.pumpAndSettle();
      expect(second.gateway.securityState, SecurityState.ready);
    });

    testWidgets('eingehende Verifizierungsanfrage erscheint als Dialog (Gerät 1) und lässt sich ablehnen', (tester) async {
      final first = await buildTestApp();
      await _pump(tester, first);
      final second = first.server.newDevice();
      await second.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await second.startVerification(userId: '@anna:fake.test', deviceId: 'DEV1');
      await tester.pumpAndSettle();
      expect(find.textContaining('möchte die Verifizierung starten'), findsOneWidget);
      await tester.tap(find.text('Ablehnen'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(second.securityState, SecurityState.needsRestore);
    });

    testWidgets('abweichende Emoji: Verifizierung wird abgebrochen, Gerät bleibt unverifiziert', (tester) async {
      final first = await buildTestApp();
      await _pump(tester, first);
      final second = first.server.newDevice();
      await second.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
      await second.startVerification(userId: '@anna:fake.test', deviceId: 'DEV1');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annehmen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sie stimmen nicht überein'));
      await tester.pumpAndSettle();
      expect(find.text('Die Verifizierung wurde abgebrochen.'), findsOneWidget);
      expect(second.securityState, SecurityState.needsRestore);
    });
  });

  testWidgets('ohne verifiziertes Gerät keine Hauptansicht (SA-1), auch wenn Familie vorhanden', (tester) async {
    final first = await buildTestApp();
    final second = await buildTestApp(loggedIn: false, server: first.server);
    await second.gateway.login(server: ServerUrl.tryParse('fake.test')!, username: 'anna', password: 'geheim123');
    second.gateway.attachFamilyRoom(first.gateway.familyRoom!.id);
    second.store.data['onboardingDone'] = 'true';
    final services = (await buildTestApp(loggedIn: false, server: first.server));
    expect(second.gateway.family, isNotNull);
    expect(services.gateway.session.name, 'loggedOut');
    await _pump(tester, second);
    expect(findNavigation(), findsNothing);
    expect(find.text('Dieses Gerät freischalten'), findsWidgets);
  });
}

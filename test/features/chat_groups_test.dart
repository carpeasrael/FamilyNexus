import 'dart:io';

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/domain/chat.dart';
import 'package:family_nexus/domain/family.dart' show MemberStatus;
import 'package:family_nexus/features/chat/chat_view_model.dart' show ChatScope;
import 'package:family_nexus/features/contacts/contact_text.dart' show isolateText;
import 'package:family_nexus/features/contacts/group_info_screen.dart';
import 'package:family_nexus/features/contacts/not_your_family_warning.dart';
import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import '../support/fake_matrix.dart';
import '../support/test_app.dart';

/// #119, K4-4, N8: Gruppen in Chatliste und Chatansicht: Symbol, Beschriftung, Zahl (nur wenn bekannt), Banner ohne Blockieren der
/// Gruppe, Sperrtexte im Composer, Familienbereich ohne Gruppen; Charakterisierung: Senden und Antworten ohne Sperre.
void main() {
  const carla = '@carla:fake.test';

  late TestApp app;
  late String id;
  late FakeRoom room;

  Future<void> setup(WidgetTester tester, {List<String> members = const <String>[]}) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    app = await buildTestApp(contactsEnabled: true);
    addTearDown(() {
      app.services.closeCalendar();
      app.services.closeContacts();
    });
    app.server.addAccount('carla', 'pw-carla', displayName: 'Carla');
    final me = app.gateway.userId!;
    room = app.server.createGroupRoom(carla, 'Skat', joined: <String>[], invited: <String>[me], inviter: carla);
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    final c = app.services.contacts!.controller;
    await c.setEnabled(true);
    await tester.pumpAndSettle();
    await c.acceptGroup(room.id);
    id = room.id;
    room.dmMembers.addAll(members);
    app.server.notifyAll();
    await tester.pumpAndSettle();
    await tester.tap(navTab('Chat'));
    await tester.pumpAndSettle();
  }

  Future<void> toContacts(WidgetTester tester) async {
    await tester.tap(find.descendant(of: find.byType(SegmentedButton<ChatScope>), matching: find.textContaining('Kontakte')));
    await tester.pumpAndSettle();
  }

  Future<void> openGroup(WidgetTester tester) async {
    await toContacts(tester);
    await tester.tap(find.byKey(ValueKey<String>('thread-$id')));
    await tester.pumpAndSettle();
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Finder inTile(Finder f) => find.descendant(of: find.byKey(ValueKey<String>('thread-$id')), matching: f);

  testWidgetsApp('Chatliste: Gruppen-Symbol, Beschriftung, Zahl; keine Sperrangabe; der Familienbereich zeigt keine Gruppe', (tester) async {
    await setup(tester);
    final handle = tester.ensureSemantics();
    app.gateway.groupThreadTweak = (t) => ChatThread(id: t.id, kind: t.kind, title: t.title, memberCount: 2, sendLock: GroupSendLock.zuGross);
    app.server.notifyAll();
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey<String>('thread-$id')), findsNothing, reason: 'Familienbereich: keine Gruppe');
    await toContacts(tester);
    expect(inTile(find.byIcon(Icons.groups_2_outlined)), findsOneWidget);
    expect(inTile(find.byIcon(Icons.public)), findsNothing);
    expect(inTile(find.text('2 Mitglieder')), findsOneWidget);
    expect(inTile(find.textContaining('Senden gesperrt')), findsNothing, reason: 'keine Sperrangabe in der Liste');
    expect(find.bySemanticsLabel(RegExp('Gruppe außerhalb der Familie: Skat')), findsOneWidget);
    handle.dispose();
    await end(tester);
  });

  testWidgetsApp('Chatliste: unbekannte Zahl (0) zeigt keinen Zähler', (tester) async {
    await setup(tester);
    app.gateway.groupThreadTweak = (t) => ChatThread(id: t.id, kind: t.kind, title: t.title, memberCount: 0);
    app.server.notifyAll();
    await tester.pumpAndSettle();
    await toContacts(tester);
    expect(inTile(find.textContaining('Mitglied')), findsNothing);
    expect(inTile(find.text('Noch keine Nachrichten.')), findsOneWidget);
    await end(tester);
  });

  testWidgetsApp('Banner: Gruppe außerhalb der Familie, kein Blockieren der Gruppe, kein „Person prüfen“, keine leere Kennung; Gruppeninfo öffnet', (tester) async {
    await setup(tester, members: <String>[carla]);
    await openGroup(tester);
    expect(find.textContaining('Gruppe außerhalb der Familie: ${isolateText('Skat')}'), findsOneWidget);
    expect(find.byIcon(Icons.groups_2_outlined), findsWidgets);
    expect(find.text('2 Mitglieder'), findsOneWidget);
    await tester.tap(find.byTooltip('Gruppeninfo'));
    await tester.pumpAndSettle();
    expect(find.text('Gruppeninfo'), findsOneWidget, reason: 'nur dieser Menüpunkt');
    expect(find.text('Blockieren'), findsNothing);
    expect(find.text('Person prüfen'), findsNothing);
    expect(find.text('Kontakte verwalten'), findsNothing);
    expect(find.textContaining('Noch keine Schlüssel bekannt'), findsNothing);
    await tester.tap(find.text('Gruppeninfo'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupInfoScreen), findsOneWidget);
    await end(tester);
  });

  testWidgetsApp('Banner: Ausgelassene und Schlüsselwechsel mit Symbol und Text (Plural); unbekannte Zahl ⇒ Sperrzeile statt Zähler', (tester) async {
    await setup(tester);
    app.gateway.groupThreadTweak = (t) => ChatThread(
          id: t.id,
          kind: t.kind,
          title: t.title,
          memberCount: 0,
          unreachableCount: 1,
          identityChangedCount: 2,
          sendLock: GroupSendLock.groesseUnbekannt,
        );
    app.server.notifyAll();
    await tester.pumpAndSettle();
    await openGroup(tester);
    expect(find.text('1 Mitglied liest neue Nachrichten nicht mit'), findsOneWidget);
    expect(find.text('Bei 2 Mitgliedern hat sich der Sicherheitsschlüssel geändert'), findsOneWidget);
    expect(find.byIcon(Icons.gpp_maybe_outlined), findsOneWidget);
    expect(find.textContaining('Mitglieder'), findsOneWidget, reason: 'kein Zähler, nur der Text zu den Schlüsseln');
    expect(find.text('Senden gesperrt: Die Größe der Gruppe ist noch nicht bekannt.'), findsNWidgets(2), reason: 'Sperrzeile im Banner und Hinweis im Composer');
    await end(tester);
  });

  testWidgetsApp('Composer bei Sperre: Sperrtext statt Eingabe; kein Textfeld, kein Anhängen, kein Senden', (tester) async {
    await setup(tester, members: <String>[for (var i = 0; i < 50; i++) '@u$i:fake.test']);
    await openGroup(tester);
    expect(find.text('Senden gesperrt: Die Gruppe hat mehr als 50 Mitglieder.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('Datei anhängen'), findsNothing);
    expect(find.byTooltip('Foto senden'), findsNothing);
    expect(find.byTooltip('Senden'), findsNothing);
    await end(tester);
  });

  testWidgetsApp('Charakterisierung: ohne Sperre gehen Text und Antwort über den vorhandenen Composer', (tester) async {
    await setup(tester, members: <String>[carla]);
    app.server.post(room, carla, 'm.room.message', <String, Object?>{'body': 'Hallo Gruppe'});
    app.server.notifyAll();
    await tester.pumpAndSettle();
    await openGroup(tester);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip('Datei anhängen'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Servus');
    await tester.tap(find.byTooltip('Senden'));
    await tester.pumpAndSettle();
    final sent = room.events.where((e) => e.type == 'm.room.message' && e.content['body'] == 'Servus').single;
    expect(sent.content['reply_to'], isNull);
    await tester.longPress(find.textContaining('Hallo Gruppe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Antworten'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Antwort');
    await tester.tap(find.byTooltip('Senden'));
    await tester.pumpAndSettle();
    final reply = room.events.where((e) => e.type == 'm.room.message' && e.content['body'] == 'Antwort').single;
    expect(reply.content['reply_to'], isNotNull);
    await end(tester);
  });

  testWidgetsApp('Melden und Blockieren je Nachricht bleiben in Gruppen verfügbar; der Dialog sagt, dass man in der Gruppe bleibt', (tester) async {
    await setup(tester, members: <String>[carla]);
    app.server.post(room, carla, 'm.room.message', <String, Object?>{'body': 'Hallo Gruppe'});
    app.server.notifyAll();
    await tester.pumpAndSettle();
    await openGroup(tester);
    await tester.longPress(find.textContaining('Hallo Gruppe'));
    await tester.pumpAndSettle();
    expect(find.text('Nachricht melden'), findsOneWidget);
    await tester.tap(find.textContaining('blockieren'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Du bleibst in der Gruppe'), findsOneWidget);
    expect(find.textContaining('Die Blockierung gilt in der ganzen App'), findsNothing, reason: 'Carla ist keine Familie');
    await tester.tap(find.widgetWithText(FilledButton, 'Blockieren'));
    await tester.pumpAndSettle();
    expect(room.dmMembers, contains(app.gateway.userId), reason: 'die Gruppe wird nie verlassen');
    await end(tester);
  });

  testWidgetsApp('Offene Gruppe wird verlassen: Rückfall auf die Kontaktliste, Entwurf verworfen', (tester) async {
    await setup(tester, members: <String>[carla]);
    await openGroup(tester);
    await tester.enterText(find.byType(TextField), 'Entwurf');
    await tester.pump();
    room.dmMembers.remove(app.gateway.userId);
    app.server.notifyAll();
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey<String>('thread-$id')), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await end(tester);
  });

  testWidgetsApp('Blockieren eines Familienmitglieds in der Gruppe: der Dialog nennt die app-weite Wirkung; nur die lokale Liste, kein Datensatz', (tester) async {
    await setup(tester, members: <String>[carla]);
    const emil = '@emil:fake.test';
    app.server.addAccount('emil', 'pw-emil', displayName: 'Emil');
    app.server.rooms.values.first.membership[emil] = MemberStatus.joined;
    room.dmMembers.add(emil);
    app.server.post(room, emil, 'm.room.message', <String, Object?>{'body': 'Hallo von Emil'});
    app.server.notifyAll();
    await tester.pumpAndSettle();
    await openGroup(tester);
    await tester.longPress(find.textContaining('Hallo von Emil'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('blockieren'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Du bleibst in der Gruppe'), findsOneWidget);
    expect(find.textContaining('Die Blockierung gilt in der ganzen App'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Blockieren'));
    await tester.pumpAndSettle();
    expect(app.contactBlockedList!.list, contains(emil));
    expect(await app.services.contacts!.sync.service.contact(emil), isNull, reason: 'Familie: nur die lokale Liste');
    await end(tester);
  });

  testWidgetsApp('#675: Nachricht eines beigetretenen Familienmitglieds in der Gruppe ohne „Nicht deine Familie“; ein Fremder mit seinem Namen mit', (tester) async {
    await setup(tester, members: <String>[carla]);
    const emil = '@emil:fake.test';
    const dora = '@dora:fake.test';
    app.server.addAccount('emil', 'pw-emil', displayName: 'Emil');
    app.server.addAccount('dora', 'pw-dora', displayName: 'Emil');
    app.server.rooms.values.first.membership[emil] = MemberStatus.joined;
    room.dmMembers.addAll(<String>[emil, dora]);
    app.server.post(room, emil, 'm.room.message', <String, Object?>{'body': 'Hallo von Emil'});
    app.server.post(room, dora, 'm.room.message', <String, Object?>{'body': 'Hallo von Dora'});
    app.server.notifyAll();
    await tester.pumpAndSettle();
    await openGroup(tester);
    expect(find.textContaining('Hallo von Emil'), findsOneWidget);
    expect(find.textContaining('Hallo von Dora'), findsOneWidget);
    final warnings = tester.widgetList<NotYourFamilyWarning>(find.byType(NotYourFamilyWarning)).toList();
    expect(warnings, hasLength(1), reason: 'nur der Fremde namens Emil, nicht das beigetretene Mitglied');
    expect(find.descendant(of: find.byType(NotYourFamilyWarning), matching: find.textContaining(dora)), findsOneWidget);
    await end(tester);
  });

  for (final (label, status) in <(String, MemberStatus)>[('angeklopft', MemberStatus.requested), ('eingeladen', MemberStatus.invited)]) {
    testWidgetsApp('#653: Blockieren in der Gruppe, Absender nur $label in der Familie: neutraler Hinweis, nie „gehört zu deiner Familie“; nur die lokale Liste', (tester) async {
      await setup(tester, members: <String>[carla]);
      const klopf = '@klopf:fake.test';
      app.server.addAccount('klopf', 'pw-klopf', displayName: 'Klopf');
      app.server.rooms.values.first.membership[klopf] = status;
      room.dmMembers.add(klopf);
      app.server.post(room, klopf, 'm.room.message', <String, Object?>{'body': 'Hallo von Klopf'});
      app.server.notifyAll();
      await tester.pumpAndSettle();
      await openGroup(tester);
      await tester.longPress(find.textContaining('Hallo von Klopf'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('blockieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Du bleibst in der Gruppe'), findsOneWidget);
      expect(find.textContaining(AppLocalizationsDe().groupBlockLocalHint), findsOneWidget, reason: 'die Wirkung (lokale Liste, app-weit) wird genannt');
      expect(find.textContaining('gehört zu deiner Familie'), findsNothing, reason: '$label ist nicht Familie');
      await tester.tap(find.widgetWithText(FilledButton, 'Blockieren'));
      await tester.pumpAndSettle();
      expect(app.contactBlockedList!.list, contains(klopf), reason: 'Weiche unverändert: lokale Liste');
      expect(await app.services.contacts!.sync.service.contact(klopf), isNull, reason: 'kein Kontakt-Datensatz');
      await end(tester);
    });
  }

  group('#119 K5, Abnahme 11: Kennzeichnung außerhalb der Familie (de und en, Semantik)', () {
    const carla = '@carla:fake.test';

    test('Hinweis „Die App prüft kein Alter“ steht beim Einschalten in beiden Sprachen (rot, wenn der Satz entfiele)', () {
      expect(AppLocalizationsDe().contactsIntroBody, contains('Die App prüft kein Alter.'));
      expect(AppLocalizationsEn().contactsIntroBody, contains('The app does not check age.'));
    });

    test('Wächter (nur Quelltext, kein Verhaltensbeleg; der Verhalten steht im Widget-Test darunter): _switchDraft läuft im build beider Ansichten', () {
      final t = File('lib/features/chat/chat_screen.dart').readAsStringSync();
      expect('_switchDraft(view.shownId);'.allMatches(t).length, 2);
      expect(File('test/features/chat_send_race_test.dart').existsSync(), isTrue);
    });

    testWidgetsApp('Entwürfe je Gespräch (Verhalten): Kontakt und Gruppe tauschen nie Entwürfe, Rückwechsel bringt jeweils den eigenen', (tester) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await buildTestApp(contactsEnabled: true);
      addTearDown(() {
        app.services.closeCalendar();
        app.services.closeContacts();
      });
      app.server.addAccount('carla', 'pw-carla', displayName: 'Carla');
      final me = app.gateway.userId!;
      final person = app.server.createContactRoom(carla, me, toJoined: true);
      final group = app.server.createGroupRoom(carla, 'Skat', joined: <String>[], invited: <String>[me], inviter: carla);
      await tester.pumpWidget(FamilyNexusApp(services: app.services));
      await tester.pumpAndSettle();
      final c = app.services.contacts!.controller;
      await c.setEnabled(true);
      await app.services.contacts!.sync.service.addAccepted(carla);
      await app.services.contacts!.sync.pushPolicyNow();
      await tester.pumpAndSettle();
      await c.acceptGroup(group.id);
      group.dmMembers.add(carla);
      app.server.notifyAll();
      await tester.pumpAndSettle();
      await tester.tap(navTab('Chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(SegmentedButton<ChatScope>), matching: find.textContaining('Kontakte')));
      await tester.pumpAndSettle();
      String field() => tester.widget<TextField>(find.byType(TextField)).controller!.text;
      Future<void> open(String id) async {
        await tester.tap(find.byKey(ValueKey<String>('thread-$id')));
        await tester.pumpAndSettle();
      }

      Future<void> back() async {
        await tester.tap(find.byTooltip('Zurück zu den Gesprächen'));
        await tester.pumpAndSettle();
      }

      await open(person.id);
      expect(field(), isEmpty);
      await tester.enterText(find.byType(TextField), 'Person-Entwurf');
      await back();
      await open(group.id);
      expect(field(), isEmpty, reason: 'der Entwurf der Person gelangt nie in die Gruppe');
      await tester.enterText(find.byType(TextField), 'Gruppen-Entwurf');
      await back();
      await open(person.id);
      expect(field(), 'Person-Entwurf', reason: 'der eigene Entwurf der Person ist wieder da, nicht der der Gruppe');
      await back();
      await open(group.id);
      expect(field(), 'Gruppen-Entwurf');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    for (final lang in <String>['de', 'en']) {
      final de = lang == 'de';
      testWidgetsApp('$lang: Personen- und Gruppeneintrag und beide Banner tragen die Kennzeichnung als Text, Symbol und Semantik', (tester) async {
        tester.view.physicalSize = const Size(900, 3000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final handle = tester.ensureSemantics();
        final app = await buildTestApp(contactsEnabled: true, lang: lang);
        addTearDown(() {
          app.services.closeCalendar();
          app.services.closeContacts();
        });
        app.server.addAccount('carla', 'pw-carla', displayName: 'Carla');
        final me = app.gateway.userId!;
        final person = app.server.createContactRoom(carla, me, toJoined: true);
        final group = app.server.createGroupRoom(carla, 'Skat', joined: <String>[], invited: <String>[me], inviter: carla);
        await tester.pumpWidget(FamilyNexusApp(services: app.services));
        await tester.pumpAndSettle();
        final c = app.services.contacts!.controller;
        await c.setEnabled(true);
        await app.services.contacts!.sync.service.addAccepted(carla);
        await app.services.contacts!.sync.pushPolicyNow();
        await tester.pumpAndSettle();
        await c.acceptGroup(group.id);
        group.dmMembers.add(carla);
        app.server.notifyAll();
        await tester.pumpAndSettle();
        await tester.tap(navTab('Chat'));
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(of: find.byType(SegmentedButton<ChatScope>), matching: find.textContaining(de ? 'Kontakte' : 'Contacts')));
        await tester.pumpAndSettle();

        // Listeneinträge tragen die Kennzeichnung ohne Isolierzeichen, die Banner mit (Fremdtexte, §8.6).
        final personLabel = de ? 'Außerhalb der Familie: Carla · fake.test' : 'Outside the family: Carla · fake.test';
        final groupLabel = de ? 'Gruppe außerhalb der Familie: Skat' : 'Group outside the family: Skat';
        final groupBanner = de ? 'Gruppe außerhalb der Familie: ${isolateText('Skat')}' : 'Group outside the family: ${isolateText('Skat')}';
        // Listeneinträge: Semantik-Label mit der Kennzeichnung, Symbol vorhanden (nie nur Farbe).
        final personRow = find.byKey(ValueKey<String>('thread-${person.id}'));
        final groupRow = find.byKey(ValueKey<String>('thread-${group.id}'));
        expect(tester.getSemantics(personRow).label, contains(personLabel));
        expect(tester.getSemantics(groupRow).label, contains(groupLabel));
        expect(find.descendant(of: personRow, matching: find.byIcon(Icons.public)), findsOneWidget);
        expect(find.descendant(of: groupRow, matching: find.byIcon(Icons.groups_2_outlined)), findsOneWidget);

        // Personen-Banner.
        await tester.tap(personRow);
        await tester.pumpAndSettle();
        final personBanner = de ? 'Außerhalb der Familie: ${isolateText('Carla · fake.test')}' : 'Outside the family: ${isolateText('Carla · fake.test')}';
        expect(find.textContaining(personBanner), findsOneWidget, reason: 'Text sichtbar');
        expect(find.bySemanticsLabel(RegExp(RegExp.escape(personBanner))), findsWidgets, reason: 'Semantik-Label enthält die Kennzeichnung');
        expect(find.byIcon(Icons.public), findsWidgets, reason: 'Symbol');
        await tester.tap(find.byTooltip(de ? 'Zurück zu den Gesprächen' : 'Back to conversations'));
        await tester.pumpAndSettle();

        // Gruppen-Banner.
        await tester.tap(groupRow);
        await tester.pumpAndSettle();
        expect(find.textContaining(groupBanner), findsWidgets, reason: 'Text sichtbar');
        expect(find.bySemanticsLabel(RegExp(RegExp.escape(groupBanner))), findsWidgets);
        expect(find.byIcon(Icons.groups_2_outlined), findsWidgets);
        handle.dispose();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  });
}

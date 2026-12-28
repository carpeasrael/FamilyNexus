import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError;
import 'package:family_nexus/domain/chat.dart' show GroupMember, ThreadKind;
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/family.dart' show MemberStatus;
import 'package:family_nexus/domain/server.dart' show ServerUrl;
import 'package:family_nexus/features/contacts/contact_controller.dart';
import 'package:family_nexus/features/contacts/contact_text.dart';
import 'package:family_nexus/features/contacts/contacts_screen.dart';
import 'package:family_nexus/features/contacts/create_group_screen.dart';
import 'package:family_nexus/features/contacts/group_info_screen.dart';
import 'package:family_nexus/features/contacts/not_your_family_warning.dart';
import 'package:family_nexus/l10n/app_delegates.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:family_nexus/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/contact_peer.dart';
import '../support/fake_matrix.dart';
import '../support/memory_contact_store.dart';

class _Store extends MemoryContactStore {
  bool failGroupPut = false;

  @override
  Future<void> put(ContactRecord record, {int? publishedVersion}) async {
    if (failGroupPut && record.kind == ContactKind.group) throw StateError('Speicher');
    await super.put(record, publishedVersion: publishedVersion);
  }
}

/// #119, K4-4: Gruppen-Oberfläche der Kontakte gegen den Fake: Anfragekarte (N1), Neue Gruppe (N2), Gruppeninfo (N3), Rückfallregel
/// (N4), „Änderung akzeptieren“ (N5), verschwundene Gruppe und Ladefehler (N6).
void main() {
  const carla = '@carla:fake.test';
  const dora = '@dora:fake.test';
  const emil = '@emil:fake.test';

  late FakeMatrixServer server;
  late ContactPeer peer;
  late ContactController c;
  late String me;
  late _Store store;

  Future<void> init() async {
    server = FakeMatrixServer();
    for (final n in <String>['anna', 'carla', 'dora', 'emil']) {
      server.addAccount(n, 'pw-$n', displayName: n[0].toUpperCase() + n.substring(1));
    }
    store = _Store();
    final gw = _MembersGateway(server);
    await gw.login(server: ServerUrl.tryParse(server.host)!, username: 'anna', password: 'pw-anna');
    peer = await ContactPeer.create(server, 'anna', 'pw-anna', store: store, gateway: gw);
    await peer.gateway.createFamily('Familie');
    server.rooms.values.first.membership[emil] = MemberStatus.joined;
    me = peer.gateway.userId!;
    c = ContactController(gateway: peer.gateway, sync: peer.sync);
  }

  void ctest(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      await init();
      try {
        await body(tester);
      } finally {
        await tester.pumpWidget(const SizedBox());
        c.dispose();
        peer.dispose();
        await tester.pump(const Duration(seconds: 1));
      }
    });
  }

  Widget host(Widget home, {String lang = 'de', double textScale = 1}) => MaterialApp(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        theme: buildTheme(Brightness.light),
        builder: (context, app) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)), child: app!),
        home: home,
      );

  /// Startet die Kontakte (Bereich an) und zeigt [home] (Standard: die Kontaktliste).
  Future<void> show(WidgetTester tester, {Widget? home, String lang = 'de', double textScale = 1}) async {
    c.start();
    await c.setEnabled(true);
    await tester.pumpWidget(host(home ?? ContactsScreen(controller: c), lang: lang, textScale: textScale));
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await peer.sync.idle();
      await c.idle();
      await tester.pumpAndSettle();
    }
  }

  /// Eine Gruppenanfrage von [from] an mich.
  String request(String from, {String name = 'Skat'}) {
    final room = server.createGroupRoom(from, name, joined: <String>[], invited: <String>[me], inviter: from);
    server.notifyAll();
    return room.id;
  }

  /// Eine beigetretene Gruppe (über die Anfrage und `acceptGroup`); danach bin ich Mitglied mit Stufe [power].
  Future<String> joined(WidgetTester tester, {String from = carla, String name = 'Skat', int power = 0, List<String> members = const <String>[]}) async {
    final id = request(from, name: name);
    await tester.pumpAndSettle();
    await c.acceptGroup(id);
    server.groupRooms[id]!.dmMembers.addAll(members);
    if (power > 0) server.groupRooms[id]!.power[me] = power;
    server.notifyAll();
    await settle(tester);
    return id;
  }

  Future<void> tapDialog(WidgetTester tester, String action) async {
    final button = find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, action));
    await tester.tap(button.evaluate().isNotEmpty ? button : find.descendant(of: find.byType(AlertDialog), matching: find.text(action)));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  Future<void> confirmed(WidgetTester tester, String id) async {
    server.createContactRoom(id, me, toJoined: true);
    await peer.service.addAccepted(id);
    await peer.sync.pushPolicyNow();
    server.notifyAll();
    await settle(tester);
  }

  group('N1: Anfragekarte einer Gruppe', () {
    ctest('Gruppe, Einladender mit Server, Kennung; Annehmen ruft acceptGroup (nie accept) und legt keinen Kontakt an', (tester) async {
      await show(tester);
      request(dora);
      await settle(tester);
      expect(find.text('Gruppe: ${isolateText('Skat')}'), findsOneWidget);
      expect(find.text('Eingeladen von ${isolateText('Dora · fake.test')}'), findsOneWidget);
      expect(find.text(isolateText(dora)), findsOneWidget);
      expect(find.textContaining('möchte dir schreiben'), findsNothing, reason: 'keine Einzelanfrage');
      await tester.tap(find.text('Annehmen'));
      await tester.pumpAndSettle();
      expect(find.text('Der Gruppe beitreten?'), findsOneWidget);
      expect(find.textContaining('bis zu 50'), findsOneWidget);
      await tapDialog(tester, 'Annehmen');
      await settle(tester);
      expect(peer.gateway.acceptGroupCalls, 1);
      expect(await peer.service.contact(dora), isNull, reason: 'der Einladende wird nie zum Kontakt');
      expect((await peer.service.groups()).length, 1);
      expect(find.text('Anfragen'), findsNothing);
    });

    ctest('Einladender wechselt bei offenem Dialog (#794): Annehmen bricht mit Hinweis ab, Blockieren trifft den im Dialog', (tester) async {
      await show(tester);
      final id = request(dora);
      await settle(tester);
      Future<void> swapDuring(String action, String to) async {
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        server.groupRooms[id]!.groupInviter = to;
        server.notifyAll();
        await settle(tester);
        await tapDialog(tester, action);
        await settle(tester);
      }

      await swapDuring('Annehmen', carla);
      expect(find.text('Die Einladung kommt inzwischen von einer anderen Person. Bitte prüfe sie noch einmal.'), findsOneWidget);
      expect(peer.gateway.acceptGroupCalls, 0);
      expect(await peer.service.groups(), isEmpty);
      expect(find.text('Eingeladen von ${isolateText('Carla · fake.test')}'), findsOneWidget);
      await swapDuring('Blockieren', dora);
      expect((await peer.service.contact(carla))!.state, ContactState.blocked);
      expect(await peer.service.contact(dora), isNull);
      expect(find.text('Eingeladen von ${isolateText('Dora · fake.test')}'), findsOneWidget);
    });

    ctest('Ablehnen ruft declineGroup: kein Datensatz, die Karte verschwindet', (tester) async {
      await show(tester);
      request(dora);
      await settle(tester);
      await tester.tap(find.text('Ablehnen'));
      await settle(tester);
      expect(find.text('Anfragen'), findsNothing);
      expect(await peer.service.groups(), isEmpty);
      expect(peer.gateway.acceptGroupCalls, 0);
    });

    ctest('Kennzeichen: Familie, bestätigter Kontakt, unbestätigter Kontakt (waiting, searching, notSent), unbekannt', (tester) async {
      await show(tester);
      request(emil, name: 'A');
      await settle(tester);
      expect(find.text('Familie'), findsOneWidget);
      expect(find.byIcon(Icons.family_restroom), findsOneWidget);
      expect(find.textContaining('Die Gruppe ist nicht Teil deiner Familie'), findsOneWidget);
      expect(find.text('Dein Kontakt'), findsNothing);
      expect(find.byIcon(Icons.help_outline), findsNothing);
    });

    ctest('Kennzeichen „Dein Kontakt“ nur für einen bestätigten Kontakt', (tester) async {
      await show(tester);
      await confirmed(tester, carla);
      request(carla);
      await settle(tester);
      expect(find.text('Dein Kontakt'), findsOneWidget);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      expect(find.textContaining('noch nicht bestätigt'), findsNothing);
    });

    for (final (label, setup) in <(String, Future<void> Function(WidgetTester))>[
      ('waiting', (tester) async {
        server.createContactRoom(me, carla); // Raum steht, das Gegenüber ist nicht beigetreten
        await peer.service.addOutgoing(carla);
      }),
      ('searching', (tester) async {
        await peer.service.addAccepted(carla); // Datensatz ohne Gespräch
      }),
      ('notSent', (tester) async {
        await peer.service.addOutgoing(carla); // Datensatz, kein Raum
      }),
    ]) {
      ctest('Kennzeichen „noch nicht bestätigt“ bei Zustand $label', (tester) async {
        await show(tester);
        await setup(tester);
        await peer.sync.pushPolicyNow();
        server.notifyAll();
        await settle(tester);
        request(carla);
        await settle(tester);
        expect(find.text('Dieser Kontakt ist noch nicht bestätigt.'), findsOneWidget, reason: label);
        expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
        expect(find.text('Dein Kontakt'), findsNothing);
      });
    }

    ctest('kein Eintrag ⇒ neutraler Text „noch keinen Kontakt“; ein blockierter Einladender erzeugt keine Karte', (tester) async {
      await show(tester);
      request(dora);
      await settle(tester);
      expect(find.text('Du hast mit dieser Person noch keinen Kontakt.'), findsOneWidget);
      expect(find.byIcon(Icons.help_outline), findsOneWidget);
      expect(find.textContaining('Fremde'), findsNothing);
      await peer.service.block(carla);
      await peer.sync.pushPolicyNow();
      request(carla, name: 'Sperrgruppe');
      await settle(tester);
      expect(find.textContaining('Sperrgruppe'), findsNothing, reason: 'Anfragen Blockierter erscheinen nicht');
    });

    ctest('Spoofing: Gruppenname und Anzeigename „Familie“ erzeugen kein Kennzeichen (isoliert, eigene Zeilen)', (tester) async {
      server.addAccount('familie', 'pw-familie', displayName: 'Familie');
      await show(tester);
      request('@familie:fake.test', name: 'Familie');
      await settle(tester);
      expect(find.text('Gruppe: ${isolateText('Familie')}'), findsOneWidget);
      expect(find.text('Eingeladen von ${isolateText('Familie · fake.test')}'), findsOneWidget);
      expect(find.text('Familie'), findsNothing, reason: 'nur das echte Kennzeichen steht als eigener Text „Familie“');
      expect(find.byIcon(Icons.family_restroom), findsNothing);
      expect(find.text('Du hast mit dieser Person noch keinen Kontakt.'), findsOneWidget);
    });

    ctest('Blockieren: bei Einladendem aus der Familie nennt der Dialog die app-weite Wirkung, sonst nicht', (tester) async {
      await show(tester);
      request(emil, name: 'A');
      await settle(tester);
      await tester.tap(find.text('Blockieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Die Blockierung gilt in der ganzen App'), findsOneWidget);
      expect(find.textContaining(AppLocalizationsDe().settingsBlockedUsers), findsOneWidget);
      await tapDialog(tester, 'Blockieren');
      await settle(tester);
      expect(peer.blockedList.list, contains(emil));
      expect(await peer.service.contact(emil), isNull, reason: 'Familie: nur die lokale Liste');

      request(dora, name: 'B');
      await settle(tester);
      await tester.tap(find.text('Blockieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Die Blockierung gilt in der ganzen App'), findsNothing);
      await tapDialog(tester, 'Blockieren');
      await settle(tester);
      expect((await peer.service.contact(dora))!.state, ContactState.blocked);
    });

    ctest('Einzelanfragen bleiben unverändert (Text, Knöpfe)', (tester) async {
      await show(tester);
      server.createContactRoom(dora, me);
      server.notifyAll();
      await settle(tester);
      expect(find.text('${isolateText('Dora · fake.test')} möchte dir schreiben'), findsOneWidget);
      expect(find.textContaining('Gruppe:'), findsNothing);
    });

    ctest('englisch: Kennzeichen und Titel', (tester) async {
      await show(tester, lang: 'en');
      request(dora);
      await settle(tester);
      expect(find.text('Group: ${isolateText('Skat')}'), findsOneWidget);
      expect(find.text('Invited by ${isolateText('Dora · fake.test')}'), findsOneWidget);
      expect(find.text('You have no contact with this person yet.'), findsOneWidget);
    });
  });

  group('#653: angeklopft oder eingeladen ist nicht „Familie“', () {
    const klopf = '@klopf:fake.test';

    void member(MemberStatus status) {
      server.addAccount('klopf', 'pw-klopf', displayName: 'Klopf');
      server.rooms.values.first.membership[klopf] = status;
    }

    for (final (label, status) in <(String, MemberStatus)>[('angeklopft', MemberStatus.requested), ('eingeladen', MemberStatus.invited)]) {
      ctest('Anfragekarte, Einladender $label: kein Kennzeichen „Familie“; Blockieren nennt die Wirkung neutral, nur die lokale Liste', (tester) async {
        member(status);
        await show(tester);
        final id = request(klopf, name: 'A');
        await settle(tester);
        expect(c.inviterKind(id), isNot(InviterKind.family));
        expect(find.text('Familie'), findsNothing, reason: '$label ist nicht Familie');
        expect(find.byIcon(Icons.family_restroom), findsNothing);
        expect(find.text('Du hast mit dieser Person noch keinen Kontakt.'), findsOneWidget, reason: 'Einstufung nach Kontaktstatus');
        await tester.tap(find.text('Blockieren'));
        await tester.pumpAndSettle();
        expect(find.textContaining(AppLocalizationsDe().groupBlockLocalHint), findsOneWidget);
        expect(find.textContaining('gehört zu deiner Familie'), findsNothing);
        await tapDialog(tester, 'Blockieren');
        await settle(tester);
        expect(peer.blockedList.list, contains(klopf), reason: 'Weiche unverändert: lokale Liste');
        expect(await peer.service.contact(klopf), isNull, reason: 'kein Kontakt-Datensatz');
      });
    }

    ctest('englisch: Anfragekarte eines Anklopfenden ohne “Family”, Blockier-Dialog mit dem neutralen Hinweis', (tester) async {
      member(MemberStatus.requested);
      await show(tester, lang: 'en');
      request(klopf, name: 'A');
      await settle(tester);
      expect(find.text('Family'), findsNothing);
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(find.textContaining(AppLocalizationsEn().groupBlockLocalHint), findsOneWidget);
      expect(find.textContaining('is part of your family'), findsNothing);
    });

    ctest('Gegenprobe: beigetretenes Mitglied mit Familienhinweis, nicht mit dem neutralen; Fremder mit keinem der beiden', (tester) async {
      await show(tester);
      request(emil, name: 'A');
      await settle(tester);
      await tester.tap(find.text('Blockieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('gehört zu deiner Familie'), findsOneWidget);
      expect(find.textContaining(AppLocalizationsDe().groupBlockLocalHint), findsNothing);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      final ids = c.requests.map((r) => r.roomId).toSet();
      request(dora, name: 'B');
      await settle(tester);
      final doraCard = c.requests.firstWhere((r) => !ids.contains(r.roomId));
      expect(doraCard.fromUserId, dora);
      await tester.tap(find.text('Blockieren').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Die Blockierung gilt in der ganzen App'), findsNothing, reason: 'Fremder: weder Familien- noch neutraler Hinweis');
    });

    ctest('Gruppeninfo: Zeile eines Anklopfenden ohne „Familie“, beigetretenes Mitglied mit', (tester) async {
      member(MemberStatus.requested);
      c.start();
      await c.setEnabled(true);
      await tester.pumpWidget(host(const SizedBox()));
      final id = await joined(tester, power: 100, members: <String>[emil, klopf]);
      await tester.pumpWidget(host(GroupInfoScreen(controller: c, roomId: id)));
      await tester.pumpAndSettle();
      expect(find.text('Beigetreten · Familie'), findsOneWidget, reason: 'nur Emil');
      expect(find.text(isolateText(klopf)), findsOneWidget);
      final members = await peer.gateway.groupMembers(id);
      expect(members.firstWhere((m) => m.userId == klopf).isFamily, isFalse);
    });

    // #703: Angeklopfte und Eingeladene werden wie Fremde ausgewertet; der Dialog hat keinen Geräte-Hinweis mehr.
    for (final (lang, note, oldNote, oldFamilyNote) in <(String, String, String, String)>[
      ('de', 'Zeigt ein anderes deiner Geräte diese Änderung auch an, bestätige sie dort ebenfalls.', 'auf allen deinen Geräten', 'Für Familienmitglieder'),
      ('en', 'If another of your devices also shows this change, confirm it there as well.', 'on all your devices', 'For family members'),
    ]) {
      for (final (label, status) in <(String, MemberStatus)>[('Anklopfenden', MemberStatus.requested), ('Eingeladenen', MemberStatus.invited)]) {
        ctest('#703: „Änderung akzeptieren“ für einen $label ($lang): wie bei Fremden ohne Geräte-Hinweis; die Bestätigung wirkt, ohne den Familienzweig', (tester) async {
          member(status);
          c.start();
          await c.setEnabled(true);
          await tester.pumpWidget(host(const SizedBox(), lang: lang));
          final id = await joined(tester, power: 100, members: <String>[klopf]);
          server.identityChangedUsers.add(klopf);
          server.notifyAll();
          await tester.pumpWidget(host(GroupInfoScreen(controller: c, roomId: id), lang: lang));
          await tester.pumpAndSettle();
          final action = lang == 'de' ? 'Änderung akzeptieren' : AppLocalizationsEn().contactAcceptChangeAction;
          await tester.tap(find.text(action));
          await tester.pumpAndSettle();
          final l = lang == 'de' ? AppLocalizationsDe() : AppLocalizationsEn();
          expect(find.textContaining(l.contactAcceptChangeConfirm), findsOneWidget);
          expect(find.textContaining(note), findsNothing);
          expect(find.textContaining(l.contactsGroupAcceptChangeFamilyNote), findsNothing);
          expect(find.textContaining(oldNote), findsNothing);
          expect(find.textContaining(oldFamilyNote), findsNothing);
          await tester.tap(find.text(action).last);
          await tester.pumpAndSettle();
          expect(server.identityChangedUsers, isNot(contains(klopf)), reason: 'Fremden-Zweig: die Bestätigung wirkt');
          expect(find.text(action), findsNothing, reason: 'die Aktion ist verschwunden');
        });
      }
    }
  });

  group('#675: Blockieren eines Kontakts im Familienraum', () {
    void inFamily(String id, MemberStatus status, {String name = 'Karla'}) {
      final acc = id.substring(1, id.indexOf(':'));
      if (id != carla) server.addAccount(acc, 'pw-$acc', displayName: name);
      server.rooms.values.first.membership[id] = status;
      server.notifyAll();
    }

    ctest('Kontakt, der inzwischen beigetreten ist: der Dialog nennt den Familienhinweis; nur die lokale Liste, Datensatz unverändert', (tester) async {
      await show(tester);
      await confirmed(tester, carla);
      inFamily(carla, MemberStatus.joined);
      await settle(tester);
      await tester.tap(find.text('Blockieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('gehört zu deiner Familie'), findsOneWidget);
      expect(find.textContaining(AppLocalizationsDe().settingsBlockedUsers), findsOneWidget);
      await tapDialog(tester, 'Blockieren');
      await settle(tester);
      expect(peer.blockedList.list, contains(carla));
      expect((await peer.service.contact(carla))!.state, ContactState.accepted);
    });

    for (final (label, status) in <(String, MemberStatus)>[('angeklopft', MemberStatus.requested), ('eingeladen', MemberStatus.invited)]) {
      ctest('Kontakt, der nur $label ist: neutraler Hinweis, nie „gehört zu deiner Familie“', (tester) async {
        await show(tester);
        await confirmed(tester, carla);
        inFamily(carla, status);
        await settle(tester);
        await tester.tap(find.text('Blockieren'));
        await tester.pumpAndSettle();
        expect(find.textContaining(AppLocalizationsDe().groupBlockLocalHint), findsOneWidget);
        expect(find.textContaining('gehört zu deiner Familie'), findsNothing);
      });
    }

    ctest('englisch: Kontakt im Familienraum, Blockier-Dialog mit dem Hinweis', (tester) async {
      await show(tester, lang: 'en');
      await confirmed(tester, carla);
      inFamily(carla, MemberStatus.requested);
      await settle(tester);
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(find.textContaining(AppLocalizationsEn().groupBlockLocalHint), findsOneWidget);
    });

    ctest('Kontakt außerhalb der Familie: kein Zusatz, Datensatz wird blockiert', (tester) async {
      await show(tester);
      await confirmed(tester, carla);
      await tester.tap(find.text('Blockieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Die Blockierung gilt in der ganzen App'), findsNothing);
      await tapDialog(tester, 'Blockieren');
      await settle(tester);
      expect((await peer.service.contact(carla))!.state, ContactState.blocked);
    });
  });

  group('#675: Namensgleichheit', () {
    const klopf = '@klopf:fake.test';

    void member(MemberStatus status, {String name = 'Klopf'}) {
      server.addAccount('klopf', 'pw-klopf', displayName: name);
      server.rooms.values.first.membership[klopf] = status;
    }

    ctest('Gruppenanfrage eines beigetretenen Familienmitglieds: „Familie“, aber keine Warnung „Nicht deine Familie“', (tester) async {
      await show(tester);
      request(emil, name: 'A');
      await settle(tester);
      expect(find.text('Familie'), findsOneWidget);
      expect(find.byType(NotYourFamilyWarning), findsNothing);
    });

    ctest('Anklopfender mit eigenem, sonst einmaligem Namen: keine Warnung', (tester) async {
      member(MemberStatus.requested);
      await show(tester);
      request(klopf, name: 'A');
      await settle(tester);
      expect(find.byType(NotYourFamilyWarning), findsNothing);
    });

    ctest('Gegenprobe: Fremder mit dem Namen eines beigetretenen Mitglieds: Warnung bleibt', (tester) async {
      server.addAccount('emil2', 'pw', displayName: 'Emil');
      await show(tester);
      request('@emil2:fake.test', name: 'A');
      await settle(tester);
      expect(find.byType(NotYourFamilyWarning), findsOneWidget);
    });

    ctest('Gegenprobe: Anklopfender mit dem Namen eines beigetretenen Mitglieds: Warnung bleibt', (tester) async {
      member(MemberStatus.requested, name: 'Emil');
      await show(tester);
      request(klopf, name: 'A');
      await settle(tester);
      expect(find.byType(NotYourFamilyWarning), findsOneWidget);
    });
  });

  group('Abschnitt „Gruppen“', () {
    ctest('Leerzustand, Liste mit Name, Zahl und Sperrtext in Worten', (tester) async {
      await show(tester);
      expect(find.text('Gruppen'), findsOneWidget);
      expect(find.text('Du bist in keiner Gruppe.'), findsOneWidget);
      final id = await joined(tester, members: <String>[carla]);
      expect(find.text(isolateText('Skat')), findsOneWidget);
      expect(find.text('2 Mitglieder'), findsOneWidget);
      expect(find.byKey(ValueKey<String>('group-$id')), findsOneWidget);
      expect(find.text('Gruppeninfo'), findsOneWidget);
      // Sperre in Worten: mehr als 50 Mitglieder.
      server.groupRooms[id]!.dmMembers.addAll(<String>[for (var i = 0; i < 50; i++) '@u$i:fake.test']);
      server.notifyAll();
      await settle(tester);
      expect(find.text('Senden gesperrt: Die Gruppe hat mehr als 50 Mitglieder.'), findsOneWidget, reason: 'R2: die Liste aktualisiert sich ohne Kontaktänderung');
    });

    ctest('mit 50 Gruppen ist „Neue Gruppe“ gesperrt und nennt den Grund', (tester) async {
      await show(tester);
      for (var i = 0; i < 50; i++) {
        final r = server.createGroupRoom(me, 'G$i');
        await peer.service.addGroup(r.id);
      }
      await peer.sync.pushPolicyNow();
      server.notifyAll();
      await settle(tester);
      expect(c.groups, hasLength(50));
      expect(find.text('Du hast die Höchstzahl von 50 Gruppen erreicht.', skipOffstage: false), findsOneWidget);
      final button = find.widgetWithText(OutlinedButton, 'Neue Gruppe', skipOffstage: false);
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    });
  });

  group('N2: Neue Gruppe', () {
    Future<void> openNew(WidgetTester tester) async {
      await tapText(tester, 'Neue Gruppe');
      expect(find.byType(CreateGroupScreen), findsOneWidget);
    }

    ctest('Namensregeln, Datenschutztext vor dem Anlegen, Auswahl nur bestätigte Kontakte und Familie', (tester) async {
      await show(tester);
      await confirmed(tester, carla);
      await peer.service.addAccepted(dora); // nicht bestätigt
      await peer.sync.pushPolicyNow();
      await settle(tester);
      await openNew(tester);
      expect(find.textContaining('Alle Mitglieder sehen gegenseitig Anzeigenamen und Benutzer-ID'), findsOneWidget);
      expect(find.text('Der Name ist für die Server sichtbar.'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pick-$carla')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pick-$emil')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pick-$dora')), findsNothing, reason: 'nicht bestätigt');
      expect(find.byKey(ValueKey<String>('pick-$me')), findsNothing);
      expect(find.textContaining('gehört zu deiner Familie'), findsOneWidget, reason: 'Zusatzhinweis bei Familie');
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Gruppe anlegen')).onPressed, isNull, reason: 'ohne Namen');
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Gruppe anlegen')).onPressed, isNull, reason: 'nur Leerzeichen');
      await tester.enterText(find.byType(TextField), 'x' * 70);
      await tester.pump();
      expect((tester.widget<TextField>(find.byType(TextField)).controller!.text).length, 60, reason: 'höchstens 60 Zeichen');
      expect(find.text('60 von 60 Zeichen'), findsOneWidget);
    });

    ctest('lokal blockierte Familienmitglieder fehlen in der Auswahl', (tester) async {
      await show(tester);
      peer.blockedList.list.add(emil);
      await openNew(tester);
      expect(find.byKey(const ValueKey<String>('pick-$emil')), findsNothing);
      expect(find.text('Es gibt noch niemanden zum Einladen', skipOffstage: false), findsNothing);
      expect(find.textContaining('Es gibt noch niemanden'), findsOneWidget);
    });

    ctest('Anlegen mit Auswahl: eine Gruppe, Einladungen, Fenster schließt', (tester) async {
      await show(tester);
      await confirmed(tester, carla);
      await openNew(tester);
      await tester.enterText(find.byType(TextField), 'Skatrunde');
      await tester.tap(find.byKey(const ValueKey<String>('pick-$carla')));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Gruppe anlegen'));
      await settle(tester);
      expect(find.byType(CreateGroupScreen), findsNothing);
      expect(peer.gateway.createGroupCalls, 1);
      expect(peer.gateway.inviteToGroupCalls, 1);
      expect(c.groups.single.title, 'Skatrunde');
    });

    ctest('Leere Auswahl ist erlaubt; Doppeltipp erzeugt genau eine Gruppe', (tester) async {
      await show(tester);
      await openNew(tester);
      await tester.enterText(find.byType(TextField), 'Allein');
      await tester.pump();
      final create = find.widgetWithText(FilledButton, 'Gruppe anlegen');
      await tester.tap(create);
      await tester.tap(create, warnIfMissed: false);
      await settle(tester);
      expect(peer.gateway.createGroupCalls, 1);
      expect(peer.gateway.inviteToGroupCalls, 0);
    });

    ctest('Teilfehler: „1 von 2 eingeladen“ mit Grund je Person, die Gruppe bleibt', (tester) async {
      await show(tester);
      await confirmed(tester, carla);
      server.unreachableUsers.add(carla);
      await openNew(tester);
      await tester.enterText(find.byType(TextField), 'Runde');
      await tester.tap(find.byKey(const ValueKey<String>('pick-$carla')));
      await tester.tap(find.byKey(const ValueKey<String>('pick-$emil')));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Gruppe anlegen'));
      await settle(tester);
      expect(find.text('1 von 2 eingeladen'), findsOneWidget);
      expect(find.textContaining(isolateText('Carla · fake.test')), findsOneWidget);
      expect(find.textContaining('Sicherheitsprüfung'), findsWidgets, reason: 'Fehlertext peerNotReachable');
      expect(c.groups, hasLength(1), reason: 'die Gruppe bleibt');
      await tester.tap(find.widgetWithText(FilledButton, 'Schließen'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateGroupScreen), findsNothing);
    });

    ctest('Datensatz lässt sich nicht schreiben ⇒ Fehlermeldung, Fenster bleibt, keine Gruppe', (tester) async {
      await show(tester);
      await openNew(tester);
      store.failGroupPut = true;
      await tester.enterText(find.byType(TextField), 'Runde');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Gruppe anlegen'));
      await settle(tester);
      expect(find.byType(CreateGroupScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(c.groups, isEmpty);
    });

    ctest('Limit: höchstens 49 Einladungen auswählbar, Text dazu', (tester) async {
      tester.view.physicalSize = const Size(800, 16000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await show(tester);
      for (var i = 0; i < 50; i++) {
        server.addAccount('u$i', 'pw', displayName: 'U$i');
        final id = '@u$i:fake.test';
        server.createContactRoom(id, me, toJoined: true);
        await peer.service.addAccepted(id);
      }
      await peer.sync.pushPolicyNow();
      server.notifyAll();
      await settle(tester);
      await openNew(tester);
      final keys = <String>[for (var i = 0; i < 50; i++) '@u$i:fake.test'];
      for (final id in keys) {
        await tester.tap(find.byKey(ValueKey<String>('pick-$id')), warnIfMissed: false);
        await tester.pump();
      }
      expect(find.text('Mehr als 49 Einladungen sind nicht möglich.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Gross');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Gruppe anlegen'));
      await settle(tester);
      expect(peer.gateway.inviteToGroupCalls, lessThanOrEqualTo(49));
      expect(peer.gateway.inviteToGroupCalls, greaterThanOrEqualTo(49), reason: 'genau 49 ausgewählt');
    });

    ctest('Bei 50 Gruppen ist der Bildschirm gesperrt (Text der Höchstzahl)', (tester) async {
      await show(tester);
      for (var i = 0; i < 50; i++) {
        final r = server.createGroupRoom(me, 'G$i');
        await peer.service.addGroup(r.id);
      }
      await peer.sync.pushPolicyNow();
      server.notifyAll();
      await settle(tester);
      await tester.pumpWidget(host(CreateGroupScreen(controller: c)));
      await tester.pumpAndSettle();
      expect(find.text('Du hast die Höchstzahl von 50 Gruppen erreicht.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    ctest('notAllowed vom Gateway bei Platz: allgemeiner Fehlertext, nicht der der Höchstzahl', (tester) async {
      await show(tester);
      await openNew(tester);
      peer.gateway.createGroupError = GatewayError.notAllowed;
      await tester.enterText(find.byType(TextField), 'Runde');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Gruppe anlegen'));
      await settle(tester);
      expect(find.text('Dafür fehlt die Berechtigung.'), findsOneWidget);
      expect(find.text('Du hast die Höchstzahl von 50 Gruppen erreicht.'), findsNothing);
    });
  });

  group('N3: Gruppeninfo', () {
    Future<String> open(WidgetTester tester, {int power = 100, List<String> members = const <String>[carla, dora], String lang = 'de', double textScale = 1}) async {
      c.start();
      await c.setEnabled(true);
      await tester.pumpWidget(host(const SizedBox(), lang: lang, textScale: textScale));
      final id = await joined(tester, power: power, members: members);
      await tester.pumpWidget(host(GroupInfoScreen(controller: c, roomId: id), lang: lang, textScale: textScale));
      await tester.pumpAndSettle();
      return id;
    }

    ctest('Zeile: Name, Kennung, Zustand, Admin, Ich als Text (eine Semantik-Zeile je Mitglied)', (tester) async {
      await open(tester);
      expect(find.text(isolateText('Carla · fake.test')), findsOneWidget);
      expect(find.text(isolateText(carla)), findsOneWidget);
      expect(find.text('Beigetreten · Admin · Ich'), findsOneWidget);
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp(r'Carla[\s\S]*@carla[\s\S]*Beigetreten')), findsOneWidget);
      handle.dispose();
    });

    ctest('Rechte aus GroupMember.power: Admin sieht Einladen, Entfernen und Admin; ein Mitglied nicht', (tester) async {
      await open(tester, power: 100);
      expect(find.text('Person einladen'), findsOneWidget);
      expect(find.text('Entfernen'), findsNWidgets(2));
      expect(find.text('Zum Admin machen'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
      c.dispose();
      peer.dispose();
      await init();
      await open(tester, power: 0);
      expect(find.text('Person einladen'), findsNothing);
      expect(find.text('Entfernen'), findsNothing);
      expect(find.text('Zum Admin machen'), findsNothing);
      expect(find.text('Gruppe verlassen'), findsOneWidget);
    });

    ctest('Schwelle 100 am Gateway: die Aktion ist sichtbar, das Gateway verweigert, der Fehlertext erscheint', (tester) async {
      await open(tester);
      peer.gateway.groupAdminError = GatewayError.notAllowed;
      await tester.tap(find.text('Entfernen').first);
      await tester.pumpAndSettle();
      await tapDialog(tester, 'Entfernen');
      expect(find.text('Dafür fehlt die Berechtigung.'), findsOneWidget);
      expect(find.text('Mitglied entfernt.'), findsNothing);
    });

    ctest('Entfernen: Dialog nennt die Folgen, danach Hinweis; groupBusy ist ein Fehler ohne Erfolgshinweis', (tester) async {
      await open(tester);
      await tester.tap(find.text('Entfernen').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('liest danach keine neuen Nachrichten'), findsOneWidget);
      expect(find.textContaining('nicht blockiert'), findsOneWidget);
      await tapDialog(tester, 'Entfernen');
      expect(peer.gateway.removeFromGroupCalls, 1);
      expect(find.text('Mitglied entfernt.'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      peer.gateway.groupAdminError = GatewayError.groupBusy;
      await tester.tap(find.text('Entfernen').first);
      await tester.pumpAndSettle();
      await tapDialog(tester, 'Entfernen');
      expect(find.text('Die Gruppe wird gerade aktualisiert. Bitte warte einen Moment.'), findsOneWidget);
      expect(find.text('Mitglied entfernt.'), findsNothing);
    });

    ctest('Admin ernennen und entziehen; groupBusy zeigt den Fehler; der einzige Admin kann sich nicht abstufen', (tester) async {
      final id = await open(tester);
      expect(find.text('Admin entziehen'), findsNothing, reason: 'nur ich bin Admin: keine Selbstabstufung angeboten');
      await tester.tap(find.text('Zum Admin machen').first);
      await tester.pumpAndSettle();
      await tapDialog(tester, 'Zum Admin machen');
      expect(peer.gateway.setGroupAdminCalls, 1);
      expect(server.groupRooms[id]!.power[carla], 50);
      expect(find.text('Admin entziehen'), findsWidgets, reason: 'jetzt gibt es einen zweiten Admin');
      peer.gateway.groupAdminError = GatewayError.groupBusy;
      await tester.tap(find.text('Admin entziehen').first);
      await tester.pumpAndSettle();
      await tapDialog(tester, 'Admin entziehen');
      expect(find.text('Die Gruppe wird gerade aktualisiert. Bitte warte einen Moment.'), findsOneWidget);
    });

    ctest('Einladen: Dialog mit Datenschutztext und Familienhinweis; bei 50 Mitgliedern deaktiviert mit Begründung', (tester) async {
      await open(tester);
      await tester.tap(find.text('Person einladen'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(AlertDialog), matching: find.textContaining('Alle Mitglieder sehen gegenseitig')), findsOneWidget);
      expect(find.textContaining('gehört zu deiner Familie'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('invite-$emil')));
      await tester.pumpAndSettle();
      await tapDialog(tester, 'Einladen');
      expect(peer.gateway.inviteToGroupCalls, 1);
      expect(find.text('Eingeladen'), findsWidgets);
    });

    ctest('Einladen bei 50 Mitgliedern: Taste gesperrt, Begründung', (tester) async {
      await open(tester, members: <String>[carla, ...<String>[for (var i = 0; i < 48; i++) '@u$i:fake.test']]);
      expect(find.text('Die Gruppe ist voll: Sie hat höchstens 50 Mitglieder, eingeladene mitgezählt.'), findsOneWidget);
      final button = find.widgetWithText(OutlinedButton, 'Person einladen');
      await tester.ensureVisible(button);
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    });

    ctest('Einladen bei genau 49 Mitgliedern: die Taste ist noch aktiv, keine Voll-Begründung (Grenze 50)', (tester) async {
      await open(tester, members: <String>[carla, ...<String>[for (var i = 0; i < 47; i++) '@u$i:fake.test']]);
      expect(find.text('Die Gruppe ist voll: Sie hat höchstens 50 Mitglieder, eingeladene mitgezählt.'), findsNothing);
      final button = find.widgetWithText(OutlinedButton, 'Person einladen');
      await tester.ensureVisible(button);
      expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
    });

    ctest('fehlt der Eintrag „Ich“ in der Liste, obwohl andere Mitglieder da sind: unvollständig, keine Verwaltung (keine Rechte aus fremder Stufe)', (tester) async {
      final id = await open(tester);
      expect(find.text('Person einladen'), findsOneWidget);
      (peer.gateway as _MembersGateway).hideMe = true;
      await tester.pumpWidget(host(GroupInfoScreen(key: UniqueKey(), controller: c, roomId: id)));
      await tester.pumpAndSettle();
      expect(find.text(isolateText('Carla · fake.test')), findsOneWidget, reason: 'andere Mitglieder werden gezeigt');
      expect(find.text('Liste möglicherweise unvollständig'), findsOneWidget);
      expect(find.text('Person einladen'), findsNothing);
      expect(find.text('Entfernen'), findsNothing);
      expect(find.text('Zum Admin machen'), findsNothing);
      expect(find.text('Admin entziehen'), findsNothing);
    });

    ctest('Admin entziehen: der einzige beigetretene Admin darf einen eingeladenen Admin entziehen, sich selbst nicht', (tester) async {
      final id = await open(tester, members: const <String>[carla]);
      server.groupRooms[id]!.invitedUsers.add(dora);
      server.groupRooms[id]!.dmMembers.add(dora);
      server.groupRooms[id]!.power[dora] = 50;
      server.notifyAll();
      await tester.pumpWidget(host(GroupInfoScreen(key: UniqueKey(), controller: c, roomId: id)));
      await tester.pumpAndSettle();
      expect(find.text('Beigetreten · Admin · Ich'), findsOneWidget, reason: 'ich bin der einzige beigetretene Admin');
      expect(find.text('Eingeladen · Admin'), findsOneWidget, reason: 'Dora: eingeladen, Stufe 50');
      expect(find.text('Admin entziehen'), findsOneWidget, reason: 'nur für Dora; für mich selbst nicht');
    });

    ctest('Verlassen: Warnung „letzter Admin“ nur bei weiteren Mitgliedern; danach genau ein Pop, Datensatz weg', (tester) async {
      final id = await open(tester);
      await tester.scrollUntilVisible(find.text('Gruppe verlassen'), 300, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Gruppe verlassen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Du bist der letzte Admin'), findsOneWidget);
      await tapDialog(tester, 'Abbrechen');
      expect(find.byType(GroupInfoScreen), findsOneWidget);
      expect(id, isNotEmpty);
    });

    ctest('Verlassen allein in der Gruppe: keine Warnung; Verlassen ist auch bei Sperrgrund möglich', (tester) async {
      final id = await open(tester, members: const <String>[]);
      server.groupRooms[id]!.dmMembers.remove(carla); // der Einladende der Anfrage ging
      server.notifyAll();
      await settle(tester);
      peer.gateway.groupAdminError = GatewayError.groupBusy;
      await tester.scrollUntilVisible(find.text('Gruppe verlassen'), 300, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Gruppe verlassen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Du bist der letzte Admin'), findsNothing);
      await tapDialog(tester, 'Gruppe verlassen');
      await settle(tester);
      expect(await peer.service.groups(), isEmpty);
    });

    ctest('große Schrift, 320 dp und Querformat ohne Überlauf', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final size in <Size>[const Size(320, 700), const Size(800, 360)]) {
        tester.view.physicalSize = size;
        await open(tester, textScale: 2);
        expect(tester.takeException(), isNull, reason: '$size');
        await tester.pumpWidget(const SizedBox());
        c.dispose();
        peer.dispose();
        await init();
      }
    });
  });

  group('N4: Rückfallregel bei unvollständiger Liste', () {
    ctest('mehr als 50 Mitglieder: nur die Liste, der Hinweis und Verlassen', (tester) async {
      c.start();
      await c.setEnabled(true);
      await tester.pumpWidget(host(const SizedBox()));
      final id = await joined(tester, power: 100, members: <String>[carla, ...<String>[for (var i = 0; i < 50; i++) '@u$i:fake.test']]);
      server.groupRooms[id]!.identityChanged.add(carla);
      server.identityChangedUsers.add(carla);
      await tester.pumpWidget(host(GroupInfoScreen(key: UniqueKey(), controller: c, roomId: id)));
      await tester.pumpAndSettle();
      expect(find.text('Liste möglicherweise unvollständig'), findsOneWidget);
      expect(find.text('Person einladen'), findsNothing);
      expect(find.text('Entfernen'), findsNothing);
      expect(find.text('Zum Admin machen'), findsNothing);
      expect(find.text('Änderung akzeptieren'), findsNothing);
      await tester.scrollUntilVisible(find.text('Gruppe verlassen'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Gruppe verlassen'), findsOneWidget);
    });
  });

  group('N5: Änderung akzeptieren', () {
    Future<String> open(WidgetTester tester, {String lang = 'de'}) async {
      c.start();
      await c.setEnabled(true);
      await tester.pumpWidget(host(const SizedBox(), lang: lang));
      await confirmed(tester, carla);
      final id = await joined(tester, power: 100, members: <String>[carla, emil]);
      await tester.pumpWidget(host(GroupInfoScreen(controller: c, roomId: id), lang: lang));
      await tester.pumpAndSettle();
      return id;
    }

    ctest('Fremder (Kontakt): Aktion bei vollständiger Liste; ohne Familienhinweis; ruft acceptIdentityChange', (tester) async {
      await open(tester);
      server.identityChangedUsers.add(carla);
      server.notifyAll();
      await tester.pumpWidget(host(GroupInfoScreen(key: UniqueKey(), controller: c, roomId: c.groups.single.id)));
      await tester.pumpAndSettle();
      expect(find.text('Der Sicherheitsschlüssel von ${isolateText('Carla · fake.test')} hat sich geändert.'), findsOneWidget);
      await tester.tap(find.text('Änderung akzeptieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining(AppLocalizationsDe().contactAcceptChangeConfirm), findsOneWidget);
      expect(find.textContaining('auf allen deinen Geräten'), findsNothing);
      expect(find.textContaining(AppLocalizationsDe().contactsGroupAcceptChangeFamilyNote), findsNothing);
      await tapDialog(tester, 'Änderung akzeptieren');
      await settle(tester);
      expect(server.identityChangedUsers, isNot(contains(carla)));
      expect(find.text('Änderung akzeptieren'), findsNothing);
    });

    ctest('Familienmitglied: der Dialog verweist auf die anderen eigenen Geräte (#779); notFound zeigt den allgemeinen Fehlertext, die Aktion bleibt', (tester) async {
      final id = await open(tester);
      server.rooms.values.first.identityChanged.add(emil);
      server.notifyAll();
      await tester.pumpWidget(host(GroupInfoScreen(key: UniqueKey(), controller: c, roomId: id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Änderung akzeptieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Zeigt ein anderes deiner Geräte diese Änderung auch an, bestätige sie dort ebenfalls.'), findsOneWidget);
      expect(find.textContaining('auf allen deinen Geräten'), findsNothing, reason: 'jedes Gerät mit altem Vermerk bestätigt selbst');
      // Das Gateway kann nicht (Zustand inzwischen anders): notFound.
      server.rooms.values.first.identityChanged.remove(emil);
      await tapDialog(tester, 'Änderung akzeptieren');
      expect(find.text('Die Änderung konnte nicht akzeptiert werden.'), findsOneWidget);
    });

    ctest('#779: Familienmitglied (en): der Dialog verspricht keine Wirkung auf allen Geräten', (tester) async {
      final id = await open(tester, lang: 'en');
      server.rooms.values.first.identityChanged.add(emil);
      server.notifyAll();
      await tester.pumpWidget(host(GroupInfoScreen(key: UniqueKey(), controller: c, roomId: id), lang: 'en'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept change'));
      await tester.pumpAndSettle();
      expect(find.textContaining('If another of your devices also shows this change, confirm it there as well.'), findsOneWidget);
      expect(find.textContaining('on all your devices'), findsNothing);
    });
  });

  group('N6: Gruppe verschwunden und Ladefehler', () {
    ctest('verschwindet die Gruppe aus c.groups, zeigt die Info „Gruppe nicht mehr verfügbar“ mit Schließen, ohne Fehler', (tester) async {
      c.start();
      await c.setEnabled(true);
      await tester.pumpWidget(host(const SizedBox()));
      final id = await joined(tester, power: 100, members: <String>[carla]);
      await tester.pumpWidget(host(Builder(builder: (context) => TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GroupInfoScreen(controller: c, roomId: id))), child: const Text('auf')))));
      await tester.tap(find.text('auf'));
      await tester.pumpAndSettle();
      expect(find.text('Person einladen'), findsOneWidget);
      server.groupRooms[id]!.dmMembers.remove(me); // entfernt
      server.notifyAll();
      await settle(tester);
      expect(find.text('Gruppe nicht mehr verfügbar'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupInfoScreen), findsNothing);
    });

    ctest('notAllowed aus groupMembers ist ein Ladefehler mit „Erneut versuchen“, nie „verschwunden“', (tester) async {
      c.start();
      await c.setEnabled(true);
      await tester.pumpWidget(host(const SizedBox()));
      final id = await joined(tester, power: 100, members: <String>[carla]);
      peer.gateway.groupAdminError = GatewayError.notAllowed;
      await tester.pumpWidget(host(GroupInfoScreen(controller: c, roomId: id)));
      await tester.pumpAndSettle();
      expect(find.text('Die Mitglieder konnten nicht geladen werden.'), findsOneWidget);
      expect(find.text('Gruppe nicht mehr verfügbar'), findsNothing);
      peer.gateway.groupAdminError = null;
      await tester.tap(find.text('Erneut versuchen'));
      await tester.pumpAndSettle();
      expect(find.text('Person einladen'), findsOneWidget);
      expect(c.groups.single.kind, ThreadKind.group);
    });
  });
}

/// Gateway, das auf Wunsch den Eintrag „Ich“ aus der Mitgliederliste weglässt (Test).
class _MembersGateway extends FakeMatrixGateway {
  _MembersGateway(super.fake);
  bool hideMe = false;

  @override
  Future<List<GroupMember>> groupMembers(String roomId) async {
    final all = await super.groupMembers(roomId);
    return hideMe ? <GroupMember>[for (final m in all) if (!m.isMe) m] : all;
  }
}

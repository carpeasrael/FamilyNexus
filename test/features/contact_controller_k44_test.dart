import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import 'package:family_nexus/data/sync/contact_sync.dart' show ContactSync;
import 'package:family_nexus/domain/chat.dart' show ContactRequest, GroupMember, GroupMembership;
import 'package:family_nexus/domain/contact_service.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/family.dart' show MemberStatus;
import 'package:family_nexus/domain/server.dart' show ServerUrl;
import 'package:family_nexus/features/contacts/contact_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contact_peer.dart';
import '../support/fake_matrix.dart';

/// #119, K4-4: Controller-Fassade für die Gruppen-Oberfläche. Regressionstests (rot ohne die jeweilige Änderung): R1 (`_reload`
/// vergleicht `isGroup`/`groupName`/`inviterIsFamily`), R2 (Gruppen-Signatur), R3 (Familien-Weiche beim Blockieren, je Einstieg).
void main() {
  const carla = '@carla:fake.test';
  const dora = '@dora:fake.test';
  const emil = '@emil:fake.test';
  const fritz = '@fritz:fake.test'; // ohne Anzeigenamen: keine Namensgleichheit, die die Änderung anderweitig meldete

  late FakeMatrixServer server;
  late ContactPeer peer;
  late ContactController c;
  late String me;
  var notifications = 0;

  Matcher fails(ContactError e) => throwsA(isA<ContactException>().having((x) => x.error, 'error', e));

  setUp(() async {
    server = FakeMatrixServer();
    for (final n in <String>['anna', 'carla', 'dora', 'emil']) {
      server.addAccount(n, 'pw-$n', displayName: n[0].toUpperCase() + n.substring(1));
    }
    server.addAccount('fritz', 'pw-fritz', displayName: '');
    peer = await ContactPeer.create(server, 'anna', 'pw-anna');
    await peer.gateway.createFamily('Familie');
    server.rooms.values.first.membership[emil] = MemberStatus.joined;
    me = peer.gateway.userId!;
    c = ContactController(gateway: peer.gateway, sync: peer.sync);
    c.start();
    await c.idle();
    await c.setEnabled(true);
    await c.idle();
    notifications = 0;
    c.addListener(() => notifications++);
  });

  tearDown(() {
    c.dispose();
    peer.dispose();
  });

  Future<String> groupRequest(String from, [String name = 'Skat']) async {
    final room = server.createGroupRoom(from, name, joined: <String>[], invited: <String>[me], inviter: from);
    await c.idle();
    return room.id;
  }

  Future<String> joinedGroup() async {
    final id = await groupRequest(carla);
    await c.acceptGroup(id);
    await c.idle();
    return id;
  }

  group('R1: Anfragen werden auch nach isGroup, groupName und inviterIsFamily verglichen', () {
    test('der Einladende wird später Familienmitglied (Raum und Name gleich) ⇒ der Controller meldet die Änderung', () async {
      final id = await groupRequest(fritz);
      expect(c.inviterKind(id), InviterKind.unknown);
      expect(c.requests.single.inviterIsFamily, isFalse);
      final before = notifications;
      server.rooms.values.first.membership[fritz] = MemberStatus.joined;
      server.notifyAll();
      await c.idle();
      expect(c.requests.single.inviterIsFamily, isTrue);
      expect(c.inviterKind(id), InviterKind.family);
      expect(notifications, greaterThan(before), reason: 'ohne den Vergleich von inviterIsFamily bliebe die Karte veraltet');
    });
  });

  group('R1 (einzeln): jedes Merkmal der Anfrage löst für sich die Meldung aus', () {
    /// Der Fake kann `isGroup` und `groupName` nicht getrennt ändern; ein Gateway mit vorgegebener Anfrageliste kann es.
    Future<void> changes(ContactRequest first, ContactRequest second, String reason) async {
      server.addAccount('gerda', 'pw-gerda', displayName: 'Gerda');
      final gw = _RequestsGateway(server);
      await gw.login(server: ServerUrl.tryParse(server.host)!, username: 'gerda', password: 'pw-gerda');
      final p = await ContactPeer.create(server, 'gerda', 'pw-gerda', gateway: gw);
      await gw.createFamily('Familie2');
      final ctrl = ContactController(gateway: gw, sync: p.sync);
      var n = 0;
      try {
        gw.forced = <ContactRequest>[first];
        ctrl.start();
        await ctrl.setEnabled(true);
        await ctrl.idle();
        expect(ctrl.requests.single.roomId, first.roomId);
        ctrl.addListener(() => n++);
        gw.forced = <ContactRequest>[second];
        gw.poke();
        await ctrl.idle();
        expect(n, greaterThan(0), reason: reason);
        expect(ctrl.requests.single.isGroup, second.isGroup);
        expect(ctrl.requests.single.groupName, second.groupName);
      } finally {
        ctrl.dispose();
        p.dispose();
      }
    }

    test('nur der Gruppenname ändert sich (Raum, Absender, isGroup gleich)', () async {
      await changes(
        const ContactRequest(roomId: '!r:fake.test', fromUserId: fritz, fromName: 'fritz', isGroup: true, groupName: 'Skat'),
        const ContactRequest(roomId: '!r:fake.test', fromUserId: fritz, fromName: 'fritz', isGroup: true, groupName: 'Doppelkopf'),
        'ohne den Vergleich von groupName bliebe der alte Name auf der Karte',
      );
    });

    test('nur isGroup ändert sich (Raum, Absender, groupName gleich)', () async {
      await changes(
        const ContactRequest(roomId: '!r:fake.test', fromUserId: fritz, fromName: 'fritz'),
        const ContactRequest(roomId: '!r:fake.test', fromUserId: fritz, fromName: 'fritz', isGroup: true),
        'ohne den Vergleich von isGroup bliebe die Einzelanfrage-Karte stehen',
      );
    });
  });

  group('R2: Gruppen-Signatur', () {
    test('Mitgliederzahl und Ungelesenes ändern sich ohne Kontaktänderung ⇒ der Controller meldet', () async {
      final id = await joinedGroup();
      expect(c.groups.single.id, id);
      final before = notifications;
      server.groupRooms[id]!.dmMembers.addAll(<String>[carla, dora]);
      server.notifyAll();
      await c.idle();
      expect(c.groups.single.memberCount, 3);
      expect(notifications, greaterThan(before), reason: 'ohne Signatur bliebe die Gruppenliste stehen');
    });

    test('gleiche Merkmale ⇒ keine Meldung', () async {
      await joinedGroup();
      final before = notifications;
      server.notifyAll();
      await c.idle();
      expect(notifications, before);
    });

    test('eine neue Gruppe taucht auf; bei ausgeschaltetem Bereich ist die Liste leer; canCreateGroup folgt der Zahl', () async {
      expect(c.groups, isEmpty);
      expect(c.canCreateGroup, isTrue);
      await joinedGroup();
      expect(c.groups, hasLength(1));
      await c.setEnabled(false);
      await c.idle();
      expect(c.groups, isEmpty);
    });
  });

  group('R3: Familien-Weiche beim Blockieren', () {
    test('(a)/(b) block(Familie): nur die lokale Liste, kein Kontakt-Datensatz, Richtlinie neu gebaut', () async {
      await c.block(emil);
      await c.idle();
      expect(await peer.service.contact(emil), isNull, reason: 'Familie bekommt nie einen Kontakt-Datensatz');
      expect(peer.blockedList.list, contains(emil));
      expect(peer.gateway.contactPolicy.blocked, contains(emil));
    });

    test('(c) blockRequest einer Gruppenanfrage eines Familienmitglieds: nur die lokale Liste, kein Datensatz', () async {
      final id = await groupRequest(emil, 'Ausflug');
      expect(c.inviterKind(id), InviterKind.family);
      await c.blockRequest(id);
      await c.idle();
      expect(await peer.service.contact(emil), isNull);
      expect(peer.blockedList.list, contains(emil));
    });

    test('Fremde und Kontakte schreiben den Datensatz wie bisher', () async {
      await c.block(carla);
      expect((await peer.service.contact(carla))!.state, ContactState.blocked);
      final id = await groupRequest(dora);
      await c.blockRequest(id);
      expect((await peer.service.contact(dora))!.state, ContactState.blocked);
      expect(peer.blockedList.list, containsAll(<String>[carla, dora]));
    });

    test('ein blockiertes Familienmitglied bleibt im Kontakte-Bereich nicht entsperrbar', () async {
      await c.block(emil);
      await expectLater(c.unblockLocal(emil), fails(ContactError.notAllowed));
      expect(peer.blockedList.list, contains(emil));
    });
  });

  group('ContactSync.blockLocal', () {
    test('ungültige Kennung ⇒ invalid', () async {
      await expectLater(peer.sync.blockLocal('kein-konto'), fails(ContactError.invalid));
      expect(peer.blockedList.adds, 0);
    });

    test('ohne Blockierliste ⇒ notAllowed (kein stilles Gelingen)', () async {
      final bare = ContactSync(gateway: peer.gateway, service: peer.service, store: peer.store);
      await expectLater(bare.blockLocal(emil), fails(ContactError.notAllowed));
      bare.dispose();
    });

    test('schon enthalten ⇒ Erfolg ohne Wirkung', () async {
      peer.blockedList.list.add(emil);
      await peer.sync.blockLocal(emil);
      expect(peer.blockedList.adds, 0);
    });

    test('200 Einträge ⇒ limit', () async {
      peer.blockedList.list.addAll(<String>[for (var i = 0; i < 200; i++) '@x$i:fake.test']);
      await expectLater(peer.sync.blockLocal(emil), fails(ContactError.limit));
      expect(peer.blockedList.list, isNot(contains(emil)));
    });

    test('add wirft ⇒ der Fehler wird durchgereicht', () async {
      final failing = _FailingList();
      final p = ContactPeer.create(server, 'carla', 'pw-carla', blockedList: failing);
      final peer2 = await p;
      await expectLater(peer2.sync.blockLocal(emil), throwsA(isA<StateError>()));
      peer2.dispose();
    });

    test('add ohne Wirkung (Obergrenze der Liste) ⇒ notAllowed', () async {
      final tiny = MemoryBlockedList(const <String>[], 0);
      final peer2 = await ContactPeer.create(server, 'dora', 'pw-dora', blockedList: tiny);
      await expectLater(peer2.sync.blockLocal(emil), fails(ContactError.notAllowed));
      peer2.dispose();
    });
  });

  group('Fassade der Gruppen', () {
    test('inviteCandidates: bestätigte Kontakte und Familie, ohne Mitglieder, ohne lokal Blockierte, nie ich', () async {
      await peer.service.addAccepted(carla);
      await peer.sync.pushPolicyNow();
      await peer.service.addAccepted(dora); // nicht bestätigt (kein Raum)
      server.rooms.values.first.membership[me] = MemberStatus.joined;
      server.createContactRoom(carla, me);
      await c.idle();
      final all = c.inviteCandidates(const <GroupMember>[]);
      expect(all.map((x) => x.id), containsAll(<String>[emil, carla]), reason: 'Familie und bestätigter Kontakt');
      expect(all.firstWhere((x) => x.id == carla).isFamily, isFalse);
      expect(all.map((x) => x.id), isNot(contains(me)));
      expect(all.map((x) => x.id), isNot(contains(dora)), reason: 'nicht bestätigt');
      expect(all.firstWhere((x) => x.id == emil).isFamily, isTrue);
      final withMember = c.inviteCandidates(<GroupMember>[const GroupMember(userId: emil, displayName: 'Emil', membership: GroupMembership.invite)]);
      expect(withMember.map((x) => x.id), isNot(contains(emil)));
      peer.blockedList.list.add(emil);
      expect(c.inviteCandidates(const <GroupMember>[]).map((x) => x.id), isNot(contains(emil)), reason: 'lokal blockierte Familie fehlt');
    });

    test('block eines Familienmitglieds ohne Blockierliste ⇒ notAllowed, kein Datensatz (die Weiche greift, kein stilles Gelingen)', () async {
      final bare = ContactSync(gateway: peer.gateway, service: peer.service, store: peer.store);
      final ctrl = ContactController(gateway: peer.gateway, sync: bare);
      try {
        ctrl.start();
        await ctrl.setEnabled(true);
        await ctrl.idle();
        expect(ctrl.isFamily(emil), isTrue);
        await expectLater(ctrl.block(emil), fails(ContactError.notAllowed));
        expect(await peer.service.contacts(), isEmpty, reason: 'ein Familienmitglied bekommt nie einen Datensatz');
      } finally {
        ctrl.dispose();
        bare.dispose();
      }
    });

    test('inviterKind: je Zustand des Einladenden', () async {
      final unknown = await groupRequest(dora, 'A');
      expect(c.inviterKind(unknown), InviterKind.unknown);
      expect(c.inviterKind('!nix:fake.test'), InviterKind.unknown);
      final family = await groupRequest(emil, 'B');
      expect(c.inviterKind(family), InviterKind.family);
      await peer.service.addAccepted(carla); // Datensatz ohne Gespräch: „searching“
      await peer.sync.pushPolicyNow();
      final pending = await groupRequest(carla, 'C');
      expect(c.inviterKind(pending), InviterKind.pendingContact);
    });

    test('acceptMemberChange ruft acceptIdentityChange des Gateways; Fehler (notFound) werden nicht verschluckt', () async {
      final family = server.rooms.values.first;
      family.identityChanged.add(emil);
      await c.acceptMemberChange(emil);
      expect(family.identityChanged, isNot(contains(emil)));
      await expectLater(c.acceptMemberChange(emil), throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notFound)));
    });
  });
}

class _FailingList extends MemoryBlockedList {
  @override
  Future<void> add(Iterable<String> ids) async => throw StateError('Speicher');
}

/// Gateway mit vorgegebener Anfrageliste (Test): lässt `isGroup` und `groupName` getrennt variieren.
class _RequestsGateway extends FakeMatrixGateway {
  _RequestsGateway(super.fake);
  List<ContactRequest>? forced;

  @override
  List<ContactRequest> get contactRequests => forced ?? super.contactRequests;

  void poke() => notifyListeners();
}

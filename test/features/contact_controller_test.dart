import 'dart:async';

import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/domain/contact_service.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/features/contacts/contact_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contact_peer.dart';
import '../support/fake_matrix.dart';
import '../support/memory_contact_store.dart';

/// Ablage, die beim Lesen der Einstellung [onPrefs] aufruft. Nur die Neuladung des Controllers liest sie (`isEnabled`); ein Fehler
/// beim Lesen der Kontakte träfe zuerst den Abgleich in `ContactSync`.
class _PrefsHookStore extends MemoryContactStore {
  Future<void> Function()? onPrefs;

  @override
  Future<ContactRecord?> get(ContactKind kind, String id) async {
    if (kind == ContactKind.prefs) await onPrefs?.call();
    return super.get(kind, id);
  }
}

/// #119, K3b-1 (E-114): Abläufe des Kontakt-Controllers gegen den Fake: Datensatz zuerst, Rücknahme, Entfernen, Blockieren
/// und Entsperren, Anfragen, lokale Prüfungen vor jeder Netzabfrage.
void main() {
  const carla = '@carla:fake.test';
  const dora = '@dora:fake.test';
  const emil = '@emil:fake.test'; // Familienmitglied

  late FakeMatrixServer server;
  late ContactPeer peer;
  late ContactController c;
  late String me;

  Matcher fails(ContactError e) => throwsA(isA<ContactException>().having((x) => x.error, 'error', e));

  setUp(() async {
    server = FakeMatrixServer();
    for (final n in <String>['anna', 'carla', 'dora', 'emil']) {
      server.addAccount(n, 'pw-$n', displayName: n[0].toUpperCase() + n.substring(1));
    }
    peer = await ContactPeer.create(server, 'anna', 'pw-anna');
    await peer.gateway.createFamily('Familie');
    server.rooms.values.first.membership[emil] = MemberStatus.joined;
    me = peer.gateway.userId!;
    c = ContactController(gateway: peer.gateway, sync: peer.sync);
    c.start();
    await c.idle();
  });

  tearDown(() {
    c.dispose();
    peer.dispose();
  });

  Future<void> on() async {
    await c.setEnabled(true);
    await c.idle();
  }

  test('Start: geladen, Standard aus, keine Netzabfrage, nichts gesendet', () async {
    expect(c.loaded, isTrue);
    expect(c.enabled, isFalse);
    expect(c.contacts, isEmpty);
    expect(c.requests, isEmpty);
    expect(server.probeNetworkCalls, 0);
    expect(peer.gateway.contactPolicy, ContactPolicy.off);
    expect(c.myContactId, me);
  });

  test('Einschalten schreibt die Einstellung und schiebt die Richtlinie; Ausschalten löscht nichts', () async {
    await on();
    expect(c.enabled, isTrue);
    expect(peer.gateway.contactPolicy.enabled, isTrue);
    await c.add(carla);
    await c.setEnabled(false);
    await c.idle();
    expect(c.enabled, isFalse);
    expect(c.requests, isEmpty);
    final kept = (await peer.service.contact(carla))!;
    expect((kept.deleted, kept.version), (false, 1), reason: 'nichts gelöscht, nichts verändert');
    expect(server.contactRooms, hasLength(1), reason: 'der Raum bleibt');
    expect(peer.gateway.contactPolicy.enabled, isFalse);
  });

  group('check', () {
    test('lokale Prüfungen vor jeder Netzabfrage: ungültig, eigene Kennung, schon Kontakt, blockiert (Datensatz und lokale Liste)', () async {
      await on();
      await c.add(carla);
      await peer.service.block(dora);
      peer.blockedList.list.add('@frank:fake.test');
      final calls = server.probeNetworkCalls;
      expect((await c.check('kein-konto')).outcome, ContactCheckOutcome.invalid);
      expect((await c.check(me)).outcome, ContactCheckOutcome.self);
      expect((await c.check(carla)).outcome, ContactCheckOutcome.duplicate);
      expect((await c.check(dora)).outcome, ContactCheckOutcome.blockedRecord);
      expect((await c.check('@frank:fake.test')).outcome, ContactCheckOutcome.blockedLocal);
      expect(server.probeNetworkCalls, calls, reason: 'alles lokal, kein Abfluss');
    });

    test('Ergebnisse: bereit, Familienmitglied, nicht gefunden, nicht erreichbar, unbekannt', () async {
      await on();
      final ready = await c.check(carla);
      expect((ready.outcome, ready.userId, ready.title), (ContactCheckOutcome.ready, carla, 'Carla · fake.test'));
      expect((await c.check(emil)).outcome, ContactCheckOutcome.familyMember);
      expect((await c.check('@niemand:fake.test')).outcome, ContactCheckOutcome.notFound);
      server.unreachableUsers.add(dora);
      expect((await c.check(dora)).outcome, ContactCheckOutcome.notReachable);
      server.addAccount('gina', 'pw-gina', displayName: 'Gina');
      server.keyQueryFailures.add('@gina:fake.test');
      expect((await c.check('@gina:fake.test')).outcome, ContactCheckOutcome.unknown);
    });

    test('rateLimited sperrt „Prüfen“ für 60 s, danach wieder möglich; notAllowed ⇒ notReady', () async {
      var now = DateTime.utc(2026, 11, 25, 12);
      c.dispose();
      c = ContactController(gateway: peer.gateway, sync: peer.sync, clock: () => now)..start();
      await c.idle();
      await on();
      server.probeError = GatewayError.rateLimited;
      expect((await c.check(carla)).outcome, ContactCheckOutcome.rateLimited);
      expect(c.checkBlockedUntil, isNotNull);
      server.probeError = null;
      final calls = server.probeNetworkCalls;
      expect((await c.check(carla)).outcome, ContactCheckOutcome.rateLimited, reason: 'gesperrt, ohne Netz');
      expect(server.probeNetworkCalls, calls);
      now = now.add(const Duration(seconds: 61));
      expect((await c.check(carla)).outcome, ContactCheckOutcome.ready);
      server.probeError = GatewayError.notAllowed;
      expect((await c.check(dora)).outcome, ContactCheckOutcome.notReady);
    });
  });

  group('add', () {
    test('Datensatz zuerst, dann Richtlinie, dann Raum; der Kontakt wartet auf Annahme', () async {
      await on();
      await c.add(carla);
      await c.idle();
      expect((await peer.service.contact(carla))!.state, ContactState.outgoing);
      expect(peer.gateway.contactPolicy.contacts[carla], ContactState.outgoing);
      expect(server.contactRooms, hasLength(1));
      expect(c.contacts.single.state, ContactStateView.waiting);
      expect(c.contacts.single.title, 'Carla · fake.test');
    });

    test('Familienmitglied, ausgeschaltet, eigene Kennung, blockiert: verweigert, **kein** Datensatz', () async {
      await expectLater(c.add(carla), fails(ContactError.notAllowed), reason: 'Bereich aus');
      await on();
      await expectLater(c.add(emil), fails(ContactError.notAllowed));
      await expectLater(c.add(me), fails(ContactError.notAllowed));
      peer.blockedList.list.add(dora);
      await expectLater(c.add(dora), fails(ContactError.notAllowed));
      await expectLater(c.add('kein-konto'), fails(ContactError.invalid));
      expect(await peer.store.all(), hasLength(1), reason: 'nur die Einstellung');
      expect(server.contactRooms, isEmpty);
    });

    test('nicht erreichbar: Fehler, Datensatz zurückgenommen (Löschmarke), keine Richtlinie mehr, kein Raum', () async {
      await on();
      server.unreachableUsers.add(carla);
      await expectLater(c.add(carla), throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.peerNotReachable)));
      await c.idle();
      final rec = (await peer.store.get(ContactKind.contact, carla))!;
      expect((rec.deleted, rec.version), (true, 2));
      expect(c.contacts, isEmpty);
      expect(peer.gateway.contactPolicy.contacts, isEmpty);
      expect(server.contactRooms, isEmpty);
    });

    test('Rücknahme nur bei gleicher Version: ein zwischenzeitlicher Stand bleibt', () async {
      await on();
      server.keyQueryFailures.add(carla);
      // `startContactChat` scheitert; dazwischen wird der Datensatz bestätigt (Empfang/Abgleich): nie löschen.
      final f = c.add(carla);
      await peer.service.markAccepted(carla);
      await expectLater(f, throwsA(isA<GatewayException>()));
      final rec = (await peer.store.get(ContactKind.contact, carla))!;
      expect(((rec as Contact).state, rec.deleted), (ContactState.accepted, false));
    });

    test('Doppeltipp: nur ein Raum', () async {
      await on();
      await Future.wait<void>(<Future<void>>[c.add(carla), c.add(carla)]);
      expect(server.contactRooms, hasLength(1));
    });

    test('„Erneut senden“: outgoing ohne Raum; ohne Datensatz notFound; Familie/Blockierte verweigert', () async {
      await on();
      await peer.service.addOutgoing(carla); // z. B. nach Abbruch der App
      await c.idle();
      expect(c.contacts.single.state, ContactStateView.notSent);
      await c.retry(carla);
      await c.idle();
      expect(server.contactRooms, hasLength(1));
      expect(c.contacts.single.state, ContactStateView.waiting);
      await c.retry(carla); // idempotent: derselbe Raum
      expect(server.contactRooms, hasLength(1));
      await expectLater(c.retry(dora), fails(ContactError.notFound));
      await expectLater(c.retry(emil), fails(ContactError.notAllowed));
    });
  });

  group('Anfragen', () {
    test('Anfrage erscheint mit Namen und Kennung; „weitere Anfragen“ folgt dem Gateway', () async {
      await on();
      final room = server.createContactRoom(carla, me);
      peer.gateway.hiddenRequests = 3;
      peer.gateway.setContactPolicy(peer.gateway.contactPolicy); // Gateway meldet
      server.notifyAll();
      await c.idle();
      expect(c.requests.map((r) => (r.roomId, r.fromUserId, r.fromName)), <(String, String, String)>[(room.id, carla, 'Carla · fake.test')]);
      expect(c.requestsHidden, 3);
    });

    test('annehmen: Datensatz accepted, Richtlinie, die Auto-Annahme betritt den Raum; bestätigt', () async {
      await on();
      final room = server.createContactRoom(carla, me);
      server.notifyAll();
      await c.idle();
      await c.accept(room.id);
      for (var i = 0; i < 3; i++) {
        await peer.sync.idle();
        await c.idle();
      }
      expect((await peer.service.contact(carla))!.state, ContactState.accepted);
      expect(c.requests, isEmpty);
      expect(c.contacts.single.state, ContactStateView.confirmed);
      expect(room.invitedUsers, isNot(contains(me)));
    });

    test('ablehnen: Raum verlassen, kein Datensatz; erneutes Ablehnen ist kein Fehler', () async {
      await on();
      final room = server.createContactRoom(carla, me);
      server.notifyAll();
      await c.idle();
      await c.decline(room.id);
      await c.decline(room.id);
      await c.idle();
      expect(c.requests, isEmpty);
      expect(room.dmMembers, isNot(contains(me)));
      expect(await peer.service.contact(carla), isNull);
    });

    test('blockieren: nur der Datensatz; die Einladung bleibt unbeantwortet (der Absender erfährt nichts)', () async {
      await on();
      final room = server.createContactRoom(carla, me);
      server.notifyAll();
      await c.idle();
      await c.blockRequest(room.id);
      await c.idle();
      expect((await peer.service.contact(carla))!.state, ContactState.blocked);
      expect(peer.blockedList.list, contains(carla));
      expect(c.requests, isEmpty);
      expect(room.invitedUsers, contains(me), reason: 'nicht abgelehnt, nicht verlassen');
      expect(room.dmMembers, contains(me));
    });

    // #794: Eine zweite Person kann in denselben Raum einladen, während die Anfrage der ersten angezeigt wird.
    group('Absender wechselt (gleicher Name, gleicher Server)', () {
      late FakeRoom room;
      late int notified;

      setUp(() async {
        server = FakeMatrixServer();
        for (final n in <String>['anna', 'carla', 'dora']) {
          server.addAccount(n, 'pw-$n', displayName: n == 'anna' ? 'Anna' : 'Oma');
        }
        c.dispose();
        peer.dispose();
        peer = await ContactPeer.create(server, 'anna', 'pw-anna');
        me = peer.gateway.userId!;
        c = ContactController(gateway: peer.gateway, sync: peer.sync)..start();
        await on();
        room = server.createContactRoom(carla, me);
        server.notifyAll();
        await c.idle();
        expect(c.requests.single.fromUserId, carla);
        notified = 0;
        c.addListener(() => notified++);
        room.dmMembers
          ..remove(carla)
          ..add(dora);
        server.notifyAll();
        await c.idle();
      });

      test('die Ansicht erfährt es und nennt die neue Person', () {
        expect(notified, greaterThan(0));
        expect(c.requests.single.fromUserId, dora);
      });

      test('annehmen für die erste Person ⇒ senderChanged, kein Datensatz, kein Beitritt; für die neue geht es', () async {
        await expectLater(c.accept(room.id, from: carla), fails(ContactError.senderChanged));
        expect(await peer.service.contacts(), isEmpty);
        expect(room.invitedUsers, contains(me));
        await c.accept(room.id, from: dora);
        expect((await peer.service.contact(dora))!.state, ContactState.accepted);
        expect(await peer.service.contact(carla), isNull);
      });

      test('blockieren trifft die bestätigte Person, nie die neue; auch nach Rücknahme der Einladung', () async {
        await c.blockRequest(room.id, from: carla);
        await c.idle();
        expect((await peer.service.contact(carla))!.state, ContactState.blocked);
        expect(await peer.service.contact(dora), isNull);
        expect(c.requests.single.fromUserId, dora);
        server.contactRooms.remove(room.id);
        server.notifyAll();
        await c.idle();
        expect(c.requests, isEmpty);
        await c.blockRequest(room.id, from: dora);
        expect((await peer.service.contact(dora))!.state, ContactState.blocked);
      });

      test('Bereich inzwischen aus: Blockieren wirkt trotzdem, Annehmen schreibt nichts', () async {
        await c.setEnabled(false);
        await c.idle();
        await expectLater(c.accept(room.id, from: dora), fails(ContactError.notFound));
        expect(await peer.service.contacts(), isEmpty);
        await c.blockRequest(room.id, from: dora);
        await c.idle();
        expect((await peer.service.contact(dora))!.state, ContactState.blocked);
        expect(c.enabled, isFalse);
        expect(room.invitedUsers, contains(me), reason: 'unbeantwortet');
      });
    });
  });

  group('#675: Namensgleichheit', () {
    test('collides schließt die eigene Kennung aus, beigetretene Mitglieder kollidieren nie', () async {
      const klopf = '@klopf:fake.test';
      server.addAccount('klopf', 'pw-klopf', displayName: 'Klopf');
      server.rooms.values.first.membership[klopf] = MemberStatus.requested;
      server.notifyAll();
      await c.idle();
      expect(c.collides(emil, 'Emil'), isFalse, reason: 'beigetreten: nie, auch nicht mit dem eigenen Eintrag');
      expect(c.collides(emil, 'Klopf'), isFalse, reason: 'beigetreten: auch nicht mit dem Namen eines anderen Eintrags (#675)');
      expect(c.collides(dora, 'Emil'), isTrue, reason: 'Fremder mit dem Namen eines Mitglieds');
      expect(c.collides(klopf, 'Klopf'), isFalse, reason: 'Anklopfender: nicht mit dem eigenen Eintrag');
      expect(c.collides(klopf, 'Emil'), isTrue, reason: 'Anklopfender mit dem Namen eines Mitglieds');
      final other = await ContactPeer.create(server, 'carla', 'pw-carla');
      final noFamily = ContactController(gateway: other.gateway, sync: other.sync);
      addTearDown(() {
        noFamily.dispose();
        other.dispose();
      });
      expect(noFamily.collides(emil, 'Emil'), isFalse, reason: 'ohne Familie');
    });
  });

  group('weitere Fälle (Lücken der Mutationsprobe)', () {
    test('Schlüssel geändert: nicht „bereit“, add scheitert ohne Raum', () async {
      await on();
      server.identityChangedUsers.add(carla);
      expect((await c.check(carla)).outcome, ContactCheckOutcome.identityChanged);
      await expectLater(c.add(carla), throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)));
      expect(server.contactRooms, isEmpty);
    });

    test('Fake wie das Gateway seit K3c-1: bei geändertem Schlüssel legt startContactChat den Raum an, Senden bleibt gesperrt', () async {
      await on();
      server.identityChangedUsers.add(carla);
      await c.check(carla);
      await c.addAnyway(carla);
      await c.idle();
      expect(server.contactRooms, hasLength(1));
    });

    test('Fake: Kontakte brauchen keine Familie (Prüfen und Anlegen ohne Familie)', () async {
      peer.gateway.detachFamilyRoom();
      await on();
      expect((await c.check(carla)).outcome, ContactCheckOutcome.ready);
      await c.add(carla);
      await c.idle();
      expect(server.contactRooms, hasLength(1));
    });

    test('#653: angeklopft oder eingeladen ⇒ familyPending (kein Hinzufügen, nicht „Familienmitglied“); beigetreten familyMember', () async {
      await on();
      const klopf = '@klopf:fake.test';
      const geladen = '@geladen:fake.test';
      server.addAccount('klopf', 'pw-klopf', displayName: 'Klopf');
      server.addAccount('geladen', 'pw-geladen', displayName: 'Geladen');
      final family = server.rooms.values.first;
      family.membership[klopf] = MemberStatus.requested;
      family.membership[geladen] = MemberStatus.invited;
      expect((await c.check(klopf)).outcome, ContactCheckOutcome.familyPending);
      expect((await c.check(geladen)).outcome, ContactCheckOutcome.familyPending);
      expect((await c.check(emil)).outcome, ContactCheckOutcome.familyMember);
      expect((c.isFamily(klopf), c.isJoinedFamily(klopf)), (true, false), reason: 'Weiche breit, Anzeige nur beigetreten');
      expect((c.isFamily(emil), c.isJoinedFamily(emil)), (true, true));
      expect((c.isFamily(carla), c.isJoinedFamily(carla)), (false, false));
      await expectLater(c.add(klopf), fails(ContactError.notAllowed), reason: 'der Ausschluss gilt weiter');
      // Weiche beim Blockieren unverändert: nur die lokale Liste, kein Kontakt-Datensatz.
      await c.block(klopf);
      await c.idle();
      expect(await peer.service.contact(klopf), isNull);
      expect(peer.blockedList.list, contains(klopf));
      family.membership[geladen] = MemberStatus.joined;
      expect((await c.check(geladen)).outcome, ContactCheckOutcome.familyMember, reason: 'nach dem Beitritt');
    });

    test('lokal blockiertes Familienmitglied: „Familienmitglied“, nicht „lokal blockiert“', () async {
      await on();
      peer.blockedList.list.add(emil);
      expect((await c.check(emil)).outcome, ContactCheckOutcome.familyMember);
    });

    test('Rücknahme unterbleibt, wenn der Raum schon existiert (Fehler nach dem Anlegen)', () async {
      await on();
      peer.gateway.startError = GatewayError.serverUnreachable;
      peer.gateway.startFailsAfterCreate = true;
      await expectLater(c.add(carla), throwsA(isA<GatewayException>()));
      await c.idle();
      final rec = (await peer.store.get(ContactKind.contact, carla))!;
      expect(rec.deleted, isFalse, reason: 'der Raum existiert: Datensatz bleibt, „Erneut senden“ findet ihn');
      expect(server.contactRooms, hasLength(1));
    });

    test('Rücknahme unterbleibt bei alreadyExists (paralleles Anlegen)', () async {
      await on();
      peer.gateway.startError = GatewayError.alreadyExists;
      await expectLater(c.add(carla), throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.alreadyExists)));
      expect((await peer.store.get(ContactKind.contact, carla))!.deleted, isFalse);
    });

    test('nach einem Fehler ist ein erneutes add und retry möglich (die Sperre je Kennung wird frei)', () async {
      await on();
      server.unreachableUsers.add(carla);
      await expectLater(c.add(carla), throwsA(isA<GatewayException>()));
      server.unreachableUsers.clear();
      await c.add(carla);
      expect(server.contactRooms, hasLength(1));
      await c.retry(carla); // der Raum ist da: Wiederverwendung, kein zweiter Raum
      expect(server.contactRooms, hasLength(1));
    });

    test('retry nur für outgoing: bestätigte Kontakte ⇒ notFound', () async {
      await on();
      await peer.service.addAccepted(carla);
      await expectLater(c.retry(carla), fails(ContactError.notFound));
    });

    test('Entfernen eines Kontakts ohne Raum (nicht gesendet): kein Verlassen nötig, Datensatz wird gelöscht', () async {
      await on();
      await peer.service.addOutgoing(carla);
      await c.idle();
      expect(c.contacts.single.state, ContactStateView.notSent);
      await c.remove(carla);
      expect((await peer.service.contact(carla))!.deleted, isTrue);
    });

    test('annehmen: unbekannter Raum ⇒ notFound; blockierter Absender ⇒ notAllowed', () async {
      await on();
      await expectLater(c.accept('!nix:fake.test'), fails(ContactError.notFound));
      await expectLater(c.blockRequest('!nix:fake.test'), fails(ContactError.notFound));
      final room = server.createContactRoom(carla, me);
      server.notifyAll();
      await c.idle();
      await peer.service.block(carla); // zwischenzeitlich blockiert
      await expectLater(c.accept(room.id), fails(ContactError.notAllowed));
    });

    test('ablehnen: andere Fehler als „schon weg“ werden gemeldet', () async {
      await on();
      peer.gateway.declineError = GatewayError.serverUnreachable;
      await expectLater(c.decline('!x:fake.test'), throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.serverUnreachable)));
      peer.gateway.declineError = GatewayError.notAllowed;
      await c.decline('!x:fake.test'); // kein Fehler
    });

    test('die Sperre nach rateLimited dauert 60 s: nach 30 s noch gesperrt', () async {
      var now = DateTime.utc(2026, 11, 25, 12);
      c.dispose();
      c = ContactController(gateway: peer.gateway, sync: peer.sync, clock: () => now)..start();
      await c.idle();
      await on();
      peer.gateway.hiddenRequests = 0;
      server.probeError = GatewayError.rateLimited;
      expect((await c.check(carla)).outcome, ContactCheckOutcome.rateLimited);
      server.probeError = null;
      now = now.add(const Duration(seconds: 30));
      expect((await c.check(carla)).outcome, ContactCheckOutcome.rateLimited);
      now = now.add(const Duration(seconds: 31));
      expect((await c.check(carla)).outcome, ContactCheckOutcome.ready);
    });
  });

  group('verwalten', () {
    test('entfernen: erst den Raum verlassen, dann den Datensatz löschen', () async {
      await on();
      final room = server.createContactRoom(carla, me, toJoined: true);
      await c.add(dora); // zweiter Kontakt, bleibt
      server.notifyAll();
      await peer.service.addAccepted(carla);
      await peer.sync.pushPolicyNow();
      await c.idle();
      expect(c.contacts.map((e) => e.id), containsAll(<String>[carla, dora]));
      await c.remove(carla);
      await c.idle();
      expect(room.dmMembers, isNot(contains(me)));
      expect(c.contacts.map((e) => e.id), <String>[dora]);
    });

    test('entfernen scheitert beim Verlassen: Datensatz bleibt, alles unverändert', () async {
      await on();
      server.createContactRoom(carla, me, toJoined: true);
      await peer.service.addAccepted(carla);
      await peer.sync.pushPolicyNow();
      await c.idle();
      peer.gateway.failLeaveConversation = true;
      await expectLater(c.remove(carla), throwsA(isA<GatewayException>()));
      expect((await peer.service.contact(carla))!.deleted, isFalse);
      peer.gateway.failLeaveConversation = false;
      await c.remove(carla);
      expect((await peer.service.contact(carla))!.deleted, isTrue);
    });

    test('blockieren verlässt keinen Raum; entsperren löscht auch die lokale Blockierung; erneut hinzufügen funktioniert', () async {
      await on();
      final room = server.createContactRoom(carla, me, toJoined: true);
      await peer.service.addAccepted(carla);
      await peer.sync.pushPolicyNow();
      await c.idle();
      await c.block(carla);
      await c.idle();
      expect(c.contacts.single.state, ContactStateView.blocked);
      expect(peer.blockedList.list, contains(carla));
      expect(room.dmMembers, contains(me), reason: 'der Raum bleibt');
      await expectLater(c.remove(carla), fails(ContactError.notAllowed), reason: 'blockierte nur entsperren');
      await c.unblock(carla);
      await c.idle();
      expect(peer.blockedList.list, isNot(contains(carla)));
      expect(c.contacts, isEmpty);
      await c.add(carla);
      await c.idle();
      expect(c.contacts.single.id, carla);
    });

    test('unblockLocal: ohne Datensatz freigeben; ein Familienmitglied bleibt blockiert (E-48)', () async {
      await on();
      peer.blockedList.list.addAll(<String>[dora, emil]);
      await c.unblockLocal(dora);
      expect(peer.blockedList.list, isNot(contains(dora)));
      await expectLater(c.unblockLocal(emil), fails(ContactError.notAllowed));
      expect(peer.blockedList.list, contains(emil));
      await expectLater(c.unblockLocal('kein-konto'), fails(ContactError.invalid));
    });
  });

  test('die Ansicht folgt dem Abgleich: tritt die Gegenseite bei, wechselt der Zustand ohne weiteren Anstoß', () async {
    await on();
    final room = server.createContactRoom(me, carla);
    await peer.service.addOutgoing(carla);
    await peer.sync.pushPolicyNow();
    await c.idle();
    expect(c.contacts.single.state, ContactStateView.waiting);
    var notified = 0;
    c.addListener(() => notified++);
    room.invitedUsers.clear();
    server.notifyAll();
    for (var i = 0; i < 4; i++) {
      await peer.sync.idle();
      await c.idle();
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(c.contacts.single.state, ContactStateView.confirmed);
    expect((await peer.service.contact(carla))!.state, ContactState.accepted);
    expect(notified, greaterThan(0));
  });

  test('accepted ohne Gespräch: „Gespräch wird gesucht“ (nicht stumm bestätigt)', () async {
    await on();
    await peer.service.addAccepted(carla);
    await c.idle();
    expect(c.contacts.single.state, ContactStateView.searching);
  });

  test('keine Benachrichtigung ohne Änderung der Ansicht', () async {
    await on();
    await c.idle();
    var n = 0;
    c.addListener(() => n++);
    server.notifyAll();
    server.notifyAll();
    await c.idle();
    expect(n, 0);
  });

  test('nach dispose kein Zugriff mehr', () async {
    c.dispose();
    server.notifyAll();
    await peer.service.setEnabled(true);
    await peer.sync.idle();
    // kein Fehler (kein Aufruf nach dispose); tearDown ruft dispose erneut nicht auf
    c = ContactController(gateway: peer.gateway, sync: peer.sync);
  });

  group('Trotzdem hinzufügen (K3c-3, Pin-Sackgasse)', () {
    Future<void> changed(String id) async {
      await on();
      server.identityChangedUsers.add(id);
      expect((await c.check(id)).outcome, ContactCheckOutcome.identityChanged);
    }

    test('nach der Prüfung identityChanged: addAnyway legt Datensatz und Raum an; der normale Weg bleibt gesperrt', () async {
      await changed(carla);
      await expectLater(c.add(carla), throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)));
      expect(server.contactRooms, isEmpty, reason: 'ohne ausdrückliches „Trotzdem“ entsteht nichts');
      expect(await peer.service.contact(carla), isNull);
      await c.addAnyway(carla);
      await c.idle();
      expect(server.contactRooms, hasLength(1));
      expect((await peer.service.contact(carla))!.state, ContactState.outgoing);
    });

    test('ohne vorherige Prüfung oder nach anderem Ergebnis: notAllowed, nichts angelegt', () async {
      await on();
      await expectLater(c.addAnyway(carla), fails(ContactError.notAllowed));
      // bereit
      expect((await c.check(carla)).outcome, ContactCheckOutcome.ready);
      await expectLater(c.addAnyway(carla), fails(ContactError.notAllowed));
      // nicht erreichbar
      server.unreachableUsers.add(dora);
      expect((await c.check(dora)).outcome, ContactCheckOutcome.notReachable);
      await expectLater(c.addAnyway(dora), fails(ContactError.notAllowed));
      // Familienmitglied
      expect((await c.check(emil)).outcome, ContactCheckOutcome.familyMember);
      await expectLater(c.addAnyway(emil), fails(ContactError.notAllowed));
      // nicht gefunden
      expect((await c.check('@niemand:fake.test')).outcome, ContactCheckOutcome.notFound);
      await expectLater(c.addAnyway('@niemand:fake.test'), fails(ContactError.notAllowed));
      expect(server.contactRooms, isEmpty);
      expect((await peer.store.all()).whereType<Contact>(), isEmpty, reason: 'kein Datensatz');
    });

    test('eine neue Prüfung mit anderem Ergebnis nimmt die Erlaubnis zurück; nach dem Hinzufügen gilt sie nicht noch einmal', () async {
      await changed(carla);
      server.identityChangedUsers.remove(carla);
      expect((await c.check(carla)).outcome, ContactCheckOutcome.ready);
      await expectLater(c.addAnyway(carla), fails(ContactError.notAllowed));
      server.identityChangedUsers.add(carla);
      await c.check(carla);
      await c.addAnyway(carla);
      await expectLater(c.addAnyway(carla), fails(ContactError.notAllowed), reason: 'verbraucht');
    });

    test('ungültige Kennung: invalid', () async {
      await on();
      await expectLater(c.addAnyway('kein-konto'), fails(ContactError.invalid));
    });

    test('Fehler beim Anlegen: Datensatz wird zurückgenommen (wie bei add)', () async {
      await changed(carla);
      peer.gateway.startError = GatewayError.serverUnreachable;
      await expectLater(c.addAnyway(carla), throwsA(isA<GatewayException>()));
      await c.idle();
      final rec = await peer.store.get(ContactKind.contact, carla);
      expect(rec == null || rec.deleted, isTrue, reason: 'zurückgenommen über removeIfVersion');
      expect(server.contactRooms, isEmpty);
    });

    test('blockierte Kennung und eigener Bereich aus: notAllowed vor jedem Datensatz', () async {
      await changed(carla);
      peer.blockedList.list.add(carla);
      await expectLater(c.addAnyway(carla), fails(ContactError.notAllowed));
      expect(server.contactRooms, isEmpty);
    });
  });

  group('#797: Neuladung scheitert, während eine weitere vorgemerkt ist', () {
    late _PrefsHookStore store;
    late ContactPeer own;
    late ContactController ctl;
    var disposed = false;

    setUp(() async {
      disposed = false;
      store = _PrefsHookStore();
      own = await ContactPeer.create(server, 'dora', 'pw-dora', store: store);
      ctl = ContactController(gateway: own.gateway, sync: own.sync)..start();
      await ctl.idle();
      await ctl.setEnabled(true);
      await own.sync.idle();
      await ctl.idle();
    });

    tearDown(() {
      store.onPrefs = null;
      if (!disposed) ctl.dispose();
      own.dispose();
    });

    Future<void> settled() async {
      for (var i = 0; i < 5; i++) {
        await own.sync.idle();
        await ctl.idle();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    test('Lesefehler und neue Anfrage zugleich: die Anfrage ist ohne weiteren Anlass sichtbar', () async {
      final reached = Completer<void>();
      final gate = Completer<void>();
      var runs = 0;
      store.onPrefs = () async {
        if (++runs > 1) return;
        reached.complete();
        await gate.future;
        throw StateError('Test');
      };
      server.notifyAll();
      await reached.future;
      server.createContactRoom(carla, dora);
      server.notifyAll();
      await own.sync.idle();
      expect(ctl.requests, isEmpty, reason: 'Vorbedingung: die Neuladung hält noch');
      gate.complete();
      await settled();
      expect(ctl.requests.map((r) => r.fromUserId), <String>[carla]);
      expect(runs, 2);
    });

    test('Scheitert jede Neuladung, ist nach zwei Fehlern Schluss; die nächste Änderung lädt wieder', () async {
      var runs = 0;
      store.onPrefs = () async {
        // Notbremse: Ohne Obergrenze liefe die Schleife endlos.
        if (++runs < 10) server.notifyAll();
        throw StateError('Test');
      };
      server.notifyAll();
      await settled();
      expect(runs, 2);
      store.onPrefs = null;
      server.createContactRoom(carla, dora);
      server.notifyAll();
      await settled();
      expect(ctl.requests, hasLength(1));
    });

    test('Eine gelungene Neuladung setzt den Zähler zurück', () async {
      var runs = 0;
      store.onPrefs = () async {
        final run = ++runs;
        if (run <= 3) server.notifyAll();
        if (run == 1 || run == 3) throw StateError('Test');
      };
      server.notifyAll();
      await settled();
      expect(runs, 4);
    });

    test('Ohne Vormerkung kein neuer Versuch, die nächste Änderung lädt wieder', () async {
      var runs = 0;
      store.onPrefs = () async {
        if (++runs == 1) throw StateError('Test');
      };
      server.notifyAll();
      await settled();
      expect(runs, 1);
      server.createContactRoom(carla, dora);
      server.notifyAll();
      await settled();
      expect(ctl.requests.map((r) => r.fromUserId), <String>[carla]);
    });

    test('dispose erst in der vorgemerkten Neuladung: keine dritte', () async {
      var runs = 0;
      store.onPrefs = () async {
        if (++runs > 2) return;
        server.notifyAll();
        if (runs == 1) throw StateError('Test');
        ctl.dispose();
        disposed = true;
      };
      server.notifyAll();
      await settled();
      expect(runs, 2);
    });

    test('dispose während der scheiternden Neuladung: die vorgemerkte entfällt', () async {
      var runs = 0;
      store.onPrefs = () async {
        runs++;
        server.notifyAll();
        ctl.dispose();
        disposed = true;
        throw StateError('Test');
      };
      server.notifyAll();
      await settled();
      expect(runs, 1);
    });
  });
}

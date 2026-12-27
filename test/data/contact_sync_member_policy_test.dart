import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/domain/calendar_signal.dart';
import 'package:family_nexus/domain/contact_service.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/member_policy_service.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contact_peer.dart';
import '../support/fake_matrix.dart';
import '../support/memory_member_policy_store.dart';

/// Ein Service, dessen `next` eine zu kleine Fassung rechnet (Race: inzwischen liegt eine neuere vor).
class _LowService extends MemberPolicyService {
  _LowService({required super.store, super.clock});

  @override
  Future<MemberPolicy> next({required String roomId, required String me, required String target, required bool blocked}) async =>
      MemberPolicy(userId: target, blocked: blocked, version: 1, updatedAt: DateTime.utc(2026, 10, 21, 12), sender: me);
}

/// Gateway, das nach dem Senden einer Sperre noch einen Schritt einschiebt (Abmelden während des Sendens, #757).
class _HoldGateway extends FakeMatrixGateway {
  _HoldGateway(super.fake);
  Future<void> Function()? afterPublish;

  @override
  Future<void> publishMemberPolicy(MemberPolicy policy) async {
    await super.publishMemberPolicy(policy);
    await afterPublish?.call();
  }
}

/// #119, K5 (E-114): Sperre durch Moderatoren in `ContactSync` gegen den Fake: Senden zuerst, Wirkung über `ContactPolicy`,
/// Puffer vor bekannter Familie, Rollenwechsel, Kaltstart, Wiederholung (D5, D6, D9, D10, D10a).
void main() {
  late FakeMatrixServer server;
  late DateTime clockNow;
  late ContactPeer mod;
  late ContactPeer kid;
  late String kidId;
  late String modId;
  const ben = '@ben:fake.test';

  Matcher fails(ContactError e) => throwsA(isA<ContactException>().having((x) => x.error, 'error', e));

  Future<void> settle(List<ContactPeer> peers) async {
    for (var i = 0; i < 4; i++) {
      for (final p in peers) {
        await p.sync.idle();
      }
      await Future<void>.delayed(const Duration(milliseconds: 15));
    }
  }

  Future<void> joinFamily(ContactPeer from, ContactPeer who) async {
    await from.gateway.inviteUser(who.gateway.userId!);
    await who.gateway.acceptInvitation(from.gateway.familyRoom!.id);
    await settle(<ContactPeer>[from, who]);
  }

  setUp(() async {
    server = FakeMatrixServer();
    for (final n in <String>['anna', 'dora', 'ben']) {
      server.addAccount(n, 'pw-$n', displayName: n);
    }
    clockNow = DateTime.utc(2026, 10, 21, 12);
    server.now = () => clockNow;
    mod = await ContactPeer.create(server, 'anna', 'pw-anna', memberPolicies: true);
    await mod.gateway.createFamily('Familie');
    kid = await ContactPeer.create(server, 'dora', 'pw-dora', memberPolicies: true);
    modId = mod.gateway.userId!;
    kidId = kid.gateway.userId!;
    await joinFamily(mod, kid);
  });

  tearDown(() {
    mod.dispose();
    kid.dispose();
  });

  MemberPolicy policy(String target, {String sender = '', int ver = 1, bool blocked = true, DateTime? at}) =>
      MemberPolicy(userId: target, blocked: blocked, version: ver, updatedAt: at ?? clockNow, sender: sender);

  MemberPolicySignal signal(String sender, MemberPolicy p, {String? room}) => MemberPolicySignal(
        sender,
        clockNow,
        MemberPolicyCodec.encode(p),
        roomId: room ?? mod.gateway.familyRoom!.id,
      );

  test('Sperre: Senden ⇒ Gerät des Mitglieds gesperrt (enabled false trotz Einstellung), Aufheben stellt alles her', () async {
    await kid.service.setEnabled(true);
    await settle(<ContactPeer>[kid]);
    expect(kid.gateway.contactPolicy.enabled, isTrue);

    await mod.sync.setMemberContacts(kidId, blocked: true);
    await settle(<ContactPeer>[mod, kid]);
    expect(mod.gateway.publishedMemberPolicies, hasLength(1));
    expect(mod.sync.memberContactsBlocked(kidId), isTrue);
    expect(kid.sync.moderatorLocked, isTrue);
    expect(kid.gateway.contactPolicy.moderatorLocked, isTrue);
    expect(kid.gateway.contactPolicy.enabled, isFalse);
    expect(await kid.service.isEnabled(), isTrue, reason: 'die Einstellung der Person bleibt unberührt');
    expect(mod.sync.moderatorLocked, isFalse);

    await mod.sync.setMemberContacts(kidId, blocked: false);
    await settle(<ContactPeer>[mod, kid]);
    expect(mod.gateway.publishedMemberPolicies.map((p) => p.version), <int>[1, 2]);
    expect(kid.sync.moderatorLocked, isFalse);
    expect(kid.gateway.contactPolicy.enabled, isTrue, reason: 'Aufheben stellt den Zustand vor der Sperre her');
    expect(mod.sync.memberContactsBlocked(kidId), isFalse);
  });

  for (final resend in <bool>[false, true]) {
    test('${resend ? 'Wiederholung' : 'Sperre'}: Schließen und Leeren, während gesendet wird: nichts landet danach in der Ablage (#757)', () async {
      var now = DateTime.utc(2026, 10, 21, 12);
      final server = FakeMatrixServer()..now = () => now;
      for (final n in <String>['anna', 'dora']) {
        server.addAccount(n, 'pw-$n', displayName: n);
      }
      final gw = _HoldGateway(server);
      await gw.login(server: ServerUrl.tryParse(server.host)!, username: 'anna', password: 'pw-anna');
      final mod = await ContactPeer.create(server, 'anna', 'pw-anna', memberPolicies: true, gateway: gw);
      await gw.createFamily('Familie');
      final kid = await ContactPeer.create(server, 'dora', 'pw-dora', memberPolicies: true);
      final kidId = kid.gateway.userId!;
      await gw.inviteUser(kidId);
      await kid.gateway.acceptInvitation(gw.familyRoom!.id);
      await settle(<ContactPeer>[mod, kid]);
      addTearDown(mod.dispose);
      addTearDown(kid.dispose);
      if (resend) {
        await mod.sync.setMemberContacts(kidId, blocked: true);
        now = now.add(const Duration(hours: 2));
      }
      var closed = 0;
      gw.afterPublish = () async {
        closed++;
        mod.sync.dispose();
        await mod.sync.idle();
        await mod.service.close();
        await mod.policyStore!.wipe(); // wie `wipeAccountData`
      };
      Object? error;
      try {
        await (resend ? mod.sync.runResend() : mod.sync.setMemberContacts(kidId, blocked: true));
      } catch (e) {
        error = e;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(closed, 1, reason: 'Vorbedingung: es wurde gesendet und dabei geschlossen');
      expect(mod.policyStore!.rows, isEmpty);
      if (!resend) expect(error, isA<ContactException>().having((e) => e.error, 'error', ContactError.notAllowed));
    });
  }

  test('nach dem Schließen wird keine Sperre mehr gesendet, auch keine eingereihte (#757)', () async {
    final queued = expectLater(mod.sync.setMemberContacts(kidId, blocked: true), fails(ContactError.notAllowed));
    mod.sync.dispose();
    await queued;
    await expectLater(mod.sync.setMemberContacts(kidId, blocked: true), fails(ContactError.notAllowed));
    expect(mod.gateway.publishedMemberPolicies, isEmpty);
  });

  test('Familienwechsel eines Mitglieds hebt die Wirkung auf (Entfernen), die Rückkehr stellt sie wieder her (D9)', () async {
    await mod.sync.setMemberContacts(kidId, blocked: true);
    await settle(<ContactPeer>[mod, kid]);
    expect(kid.sync.moderatorLocked, isTrue);
    await mod.gateway.removeMember(kidId);
    await settle(<ContactPeer>[mod, kid]);
    expect(kid.gateway.family, isNull);
    expect(kid.sync.moderatorLocked, isFalse, reason: 'gesichert keine Familie ⇒ keine Sperre');
    await joinFamily(mod, kid);
    expect(kid.sync.moderatorLocked, isTrue, reason: 'Zeile (Raum, Ziel) gilt in derselben Familie weiter');
  });

  test('Senden zuerst: Fehler des Gateways ⇒ keine lokale Änderung, nichts in einer Warteschlange', () async {
    mod.gateway.failPublishes = true;
    await expectLater(mod.sync.setMemberContacts(kidId, blocked: true), throwsA(isA<GatewayException>()));
    expect(await mod.policyStore!.get(mod.gateway.familyRoom!.id, kidId), isNull);
    expect(mod.sync.memberContactsBlocked(kidId), isFalse);
    mod.gateway.failPublishes = false;
    await settle(<ContactPeer>[mod, kid]);
    expect(mod.gateway.publishedMemberPolicies, isEmpty, reason: 'keine Warteschlange');
  });

  test('canSet: Mitglied, eigenes Konto und Moderator ⇒ notAllowed ohne Gateway-Aufruf', () async {
    await expectLater(kid.sync.setMemberContacts(modId, blocked: true), fails(ContactError.notAllowed));
    await expectLater(mod.sync.setMemberContacts(modId, blocked: true), fails(ContactError.notAllowed));
    await mod.gateway.promote(kidId);
    await settle(<ContactPeer>[mod, kid]);
    await expectLater(mod.sync.setMemberContacts(kidId, blocked: true), fails(ContactError.notAllowed));
    await expectLater(mod.sync.setMemberContacts('kein-id', blocked: true), fails(ContactError.invalid));
    expect(mod.gateway.memberPolicyAttempts, 0);
    expect(kid.gateway.memberPolicyAttempts, 0);
  });

  test('Doppeltipp erzeugt genau ein Ereignis (serialisiert)', () async {
    final a = mod.sync.setMemberContacts(kidId, blocked: true);
    final b = mod.sync.setMemberContacts(kidId, blocked: true);
    await Future.wait(<Future<void>>[a, b]);
    expect(mod.gateway.publishedMemberPolicies.map((p) => p.version), <int>[1], reason: 'der zweite Aufruf sieht den Stand des ersten (serialisiert) und sendet nichts');
    await mod.sync.setMemberContacts(kidId, blocked: false);
    expect(mod.gateway.publishedMemberPolicies.map((p) => p.version), <int>[1, 2]);
  });

  test('stale: inzwischen liegt eine neuere Fassung vor ⇒ ContactError.stale', () async {
    final low = await ContactPeer.create(server, 'anna', 'pw-anna', memberPolicies: true, policyFactory: (s, c) => _LowService(store: s, clock: c));
    addTearDown(low.dispose);
    final room = low.gateway.familyRoom!.id;
    await low.policyStore!.put(room, policy(kidId, ver: 5, sender: modId));
    await expectLater(low.sync.setMemberContacts(kidId, blocked: false), fails(ContactError.stale));
  });

  test('Empfang: Absender Mitglied wird verworfen (Zähler), Replay und ältere Fassung ändern nichts', () async {
    await kid.sync.debugDeliver(signal(ben, policy(kidId, sender: ben)));
    await kid.sync.debugDeliver(signal(kidId, policy(kidId, sender: kidId)));
    expect(kid.sync.moderatorLocked, isFalse);
    // ben ist kein Familienmitglied (Rolle unbekannt) ⇒ gepuffert, nicht verworfen; kidId ist Mitglied ⇒ verworfen.
    expect(kid.sync.rejectedMemberPolicies, 1);

    await kid.sync.debugDeliver(signal(modId, policy(kidId, ver: 3, sender: modId)));
    await settle(<ContactPeer>[kid]);
    expect(kid.sync.moderatorLocked, isTrue);
    await kid.sync.debugDeliver(signal(modId, policy(kidId, ver: 2, blocked: false, sender: modId)));
    await kid.sync.debugDeliver(signal(modId, policy(kidId, ver: 3, sender: modId)));
    await settle(<ContactPeer>[kid]);
    expect(kid.sync.moderatorLocked, isTrue, reason: 'Replay einer älteren Fassung ändert nichts');
  });

  test('Signal aus einem anderen Raum wird verworfen und nie auf die Familie angewandt (otherFamily)', () async {
    await kid.sync.debugDeliver(signal(modId, policy(kidId, sender: modId), room: '!andere:fake.test'));
    await settle(<ContactPeer>[kid]);
    expect(kid.sync.moderatorLocked, isFalse);
    expect(kid.sync.rejectedMemberPolicies, 1);
  });

  test('ungültiger Inhalt (fremdes Feld, falsche Version) wird gezählt und verworfen, ohne Inhalt im Log', () async {
    final c = MemberPolicyCodec.encode(policy(kidId));
    await kid.sync.debugDeliver(MemberPolicySignal(modId, clockNow, <String, Object?>{...c, 'extra': 1}, roomId: mod.gateway.familyRoom!.id));
    await kid.sync.debugDeliver(MemberPolicySignal(modId, clockNow, <String, Object?>{...c, 'v': 2}, roomId: mod.gateway.familyRoom!.id));
    expect(kid.sync.rejectedMemberPolicies, 2);
    expect(kid.sync.moderatorLocked, isFalse);
  });

  test('Signal vor bekannter Familie wird gehalten und nach dem Beitritt angewandt; ein Signal einer anderen Familie verfällt', () async {
    final late = await ContactPeer.create(server, 'ben', 'pw-ben', memberPolicies: true);
    addTearDown(late.dispose);
    final benId = late.gateway.userId!;
    expect(late.gateway.family, isNull);
    final room = mod.gateway.familyRoom!.id;
    await late.sync.debugDeliver(signal(modId, policy(benId, sender: modId)));
    await late.sync.debugDeliver(signal(modId, policy(benId, ver: 2, sender: modId), room: '!fremd:fake.test'));
    await settle(<ContactPeer>[late]);
    expect(late.sync.moderatorLocked, isFalse);
    expect(await late.policyStore!.get(room, benId), isNull, reason: 'noch nicht gespeichert, nur gepuffert');
    await joinFamily(mod, late);
    expect(late.sync.moderatorLocked, isTrue, reason: 'der Puffer wurde mit dem Familienstand neu bewertet');
    expect(late.sync.rejectedMemberPolicies, 1, reason: 'das Signal der anderen Familie ist verfallen');
  });

  test('Absender noch nicht in der Mitgliederliste: bleibt gepuffert, wirkt sobald die Liste ihn als Moderator zeigt', () async {
    final room = mod.gateway.familyRoom!.id;
    const eve = '@eve:fake.test';
    await kid.sync.debugDeliver(signal(eve, policy(kidId, sender: eve)));
    await settle(<ContactPeer>[kid]);
    expect(kid.sync.moderatorLocked, isFalse);
    expect(kid.sync.rejectedMemberPolicies, 0, reason: 'nicht endgültig verworfen');
    server.rooms[room]!.membership[eve] = MemberStatus.joined;
    server.rooms[room]!.power[eve] = PowerLevels.moderator;
    server.notifyAll();
    await settle(<ContactPeer>[kid]);
    expect(kid.sync.moderatorLocked, isTrue);
  });

  test('Rollenwechsel von me stößt die Richtlinie neu an: Ernennung ⇒ frei, Herabstufung ⇒ wieder gesperrt (Zeile ruht)', () async {
    await mod.sync.setMemberContacts(kidId, blocked: true);
    await settle(<ContactPeer>[mod, kid]);
    expect(kid.sync.moderatorLocked, isTrue);
    final changesBefore = kid.gateway.contactPolicyChanges;
    await mod.gateway.promote(kidId);
    await settle(<ContactPeer>[mod, kid]);
    expect(kid.sync.moderatorLocked, isFalse, reason: 'Moderatoren sind nie gesperrt');
    expect(kid.gateway.contactPolicyChanges, greaterThan(changesBefore));
    mod.gateway.familyRoom!.power[kidId] = 0;
    server.notifyAll();
    await settle(<ContactPeer>[mod, kid]);
    expect(kid.sync.moderatorLocked, isTrue, reason: 'der Datensatz ruhte und wirkt nach der Herabstufung wieder');
  });

  test('Kaltstart: gespeicherter Datensatz, Familie unbekannt und nicht gesichert ⇒ gesperrt; gesichert keine Familie ⇒ frei', () async {
    final benId = '@ben:fake.test';
    for (final confirmed in <bool>[false, true]) {
      final store = MemoryMemberPolicyStore();
      await store.put('!alt:fake.test', policy(benId, sender: modId));
      final gw = server.newDevice();
      gw.coldStartUnconfirmed = !confirmed;
      await gw.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'pw-ben');
      expect(gw.family, isNull);
      final cold = await ContactPeer.create(server, 'ben', 'pw-ben', gateway: gw, memberPolicyStore: store);
      addTearDown(cold.dispose);
      await settle(<ContactPeer>[cold]);
      expect(cold.sync.moderatorLocked, !confirmed, reason: confirmed ? 'gesichert keine Familie' : 'Fenster zwischen Start und Familienstand');
      expect(cold.gateway.contactPolicy.moderatorLocked, !confirmed);
    }
  });

  test('Wiederholung (D10): drei Beitritte in 10 s ⇒ ein Lauf; frisches ts mit gleicher ver; zweiter Lauf innerhalb einer Stunde sendet nichts', () async {
    await mod.sync.setMemberContacts(kidId, blocked: true);
    await settle(<ContactPeer>[mod, kid]);
    expect(mod.gateway.publishedMemberPolicies, hasLength(1));
    final first = mod.gateway.publishedMemberPolicies.single;

    for (var i = 0; i < 3; i++) {
      mod.gateway.injectSignal(MemberJoinedSignal('@neu$i:fake.test', clockNow));
      clockNow = clockNow.add(const Duration(seconds: 3));
    }
    await settle(<ContactPeer>[mod]);
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(1), reason: 'noch keine 30 Sekunden zusammengefasst');

    clockNow = clockNow.add(const Duration(seconds: 31));
    server.nextTime = clockNow;
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(2), reason: 'drei Anlässe, ein Ereignis je Ziel');
    final again = mod.gateway.publishedMemberPolicies.last;
    expect(again.version, first.version);
    expect(again.tsMs, greaterThan(first.tsMs));

    mod.gateway.injectSignal(MemberJoinedSignal('@spaeter:fake.test', clockNow));
    clockNow = clockNow.add(const Duration(seconds: 31));
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(2), reason: 'je Ziel höchstens ein Ereignis je Stunde');

    mod.gateway.injectSignal(MemberJoinedSignal('@spaeter2:fake.test', clockNow));
    clockNow = clockNow.add(const Duration(hours: 1, seconds: 31));
    server.nextTime = clockNow;
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(3));
  });

  test('Wiederholung: Sperre älter als drei Tage wird nach dem Resync angenommen (frisches ts), mit unverändertem ts würde decode sie verwerfen', () async {
    await mod.sync.setMemberContacts(kidId, blocked: true);
    await settle(<ContactPeer>[mod, kid]);
    final old = mod.gateway.publishedMemberPolicies.single;
    clockNow = clockNow.add(const Duration(days: 3, seconds: 40));
    final stale = MemberPolicyCodec.decode(MemberPolicyCodec.encode(old), sender: modId, serverTime: clockNow);
    expect(stale, isNull, reason: 'unveränderte alte Kopie: verworfen');
    mod.gateway.injectSignal(MemberJoinedSignal('@neu:fake.test', clockNow));
    clockNow = clockNow.add(const Duration(seconds: 31));
    server.nextTime = clockNow;
    await mod.sync.runResend();
    final fresh = mod.gateway.publishedMemberPolicies.last;
    expect(MemberPolicyCodec.decode(MemberPolicyCodec.encode(fresh), sender: modId, serverTime: clockNow), isNotNull);
  });

  test('Wiederholung: ein herabgestufter Moderator sendet nicht; ein Fehler lässt das Ziel vorgemerkt (Wiederholung ohne Doppelsenden)', () async {
    await mod.sync.setMemberContacts(kidId, blocked: true);
    await settle(<ContactPeer>[mod, kid]);
    mod.gateway.injectSignal(MemberJoinedSignal('@neu:fake.test', clockNow));
    clockNow = clockNow.add(const Duration(seconds: 31));
    mod.gateway.failPublishes = true;
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(1));
    mod.gateway.failPublishes = false;
    mod.sync.backoff.changed(Object()); // Fehlerpause beenden (Gateway-Anstoß)
    clockNow = clockNow.add(const Duration(minutes: 5));
    server.nextTime = clockNow;
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(2), reason: 'Wiederholung nach dem Fehler');
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(2), reason: 'kein Doppelsenden');

    mod.gateway.injectSignal(MemberJoinedSignal('@neu2:fake.test', clockNow));
    clockNow = clockNow.add(const Duration(hours: 2));
    mod.gateway.familyRoom!.power[modId] = 0; // herabgestuft
    server.notifyAll();
    await mod.sync.runResend();
    expect(mod.gateway.publishedMemberPolicies, hasLength(2), reason: 'ein herabgestufter Moderator sendet nicht');
  });

  test('ohne MemberPolicyService (Verhalten wie vor K5): Signale wirkungslos, Senden notAllowed', () async {
    final plain = await ContactPeer.create(server, 'ben', 'pw-ben');
    addTearDown(plain.dispose);
    await plain.sync.debugDeliver(signal(modId, policy(plain.gateway.userId!, sender: modId)));
    expect(plain.sync.moderatorLocked, isFalse);
    await expectLater(plain.sync.setMemberContacts(kidId, blocked: true), fails(ContactError.notAllowed));
  });

  test('der Familienstand-Schlüssel hebt das Sendefenster des Backoffs nicht auf (P8)', () async {
    mod.sync.backoff.failure();
    expect(mod.sync.backoff.blocked, isTrue);
    await mod.gateway.promote(kidId);
    await settle(<ContactPeer>[mod, kid]);
    expect(mod.sync.backoff.blocked, isTrue, reason: 'Rollenwechsel ändert _gatewayState nicht');
  });
}

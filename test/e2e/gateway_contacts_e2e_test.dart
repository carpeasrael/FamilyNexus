import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/domain/calendar_signal.dart';
import 'package:family_nexus/domain/chat.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/invite_link.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/security.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show EventTypes, Membership;

import '../support/events.dart';
import 'e2e_support.dart';

/// #119, K6 (E-114, §13): Kontakte und Gruppen gegen einen **echten, lokalen Synapse** (`tool/e2e.sh`, nur Testkonten, nie
/// matrix.org). Ohne `FN_E2E=1` übersprungen (Muster `e2e_support.dart`), damit `flutter test` ohne Docker grün bleibt.
///
/// Der Test treibt das Gateway direkt (ohne `ContactSync`/Oberfläche): Die Kontaktrichtlinie setzt der Test mit
/// `setContactPolicy`, so wie `ContactSync` es täte. Nicht abgedeckt: zwei **föderierte** Homeserver (ein Synapse, F5), Geräte,
/// Element-Interop (Beschreibung im Testplan `docs/TESTPLAN_KONTAKTE.md`).
///
/// Umfang: Kontakt ohne Familie; Einzelchat und Gruppe verschlüsselt (der Server liefert nur `m.room.encrypted`); Status und
/// Termine erreichen Kontakte nie; Kontakt ohne Cross-Signing; Entfernen aus der Gruppe sperrt neue Nachrichten aus; Gruppenanfrage
/// im Einladungszustand (`join_rules`, K0, Abnahme 9); Sperre durch Moderatoren erreicht das Mitglied (Abnahme 10).
const ContactPolicy _on = ContactPolicy(enabled: true);

Future<SdkMatrixGateway> _login(String prefix, {bool secure = true, E2eDevice? device}) async {
  final a = await E2e.loggedIn(prefix, device: device);
  await E2e.until(() => a.gateway.initialSyncDone, what: 'Sync $prefix');
  if (secure) {
    await a.gateway.setUpSecurity();
    await E2e.until(() => a.gateway.securityState == SecurityState.ready, what: 'Sicherung $prefix');
  }
  return a.gateway;
}

Future<void> _join(SdkMatrixGateway mod, SdkMatrixGateway user) async {
  final link = InviteLink.tryParse(await mod.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
  await user.requestToJoin(link);
  await E2e.until(() => mod.family?.member(user.userId!)?.status == MemberStatus.requested, what: 'Moderator sieht Anfrage');
  await mod.approveRequest(user.userId!);
  await E2e.until(() => user.invitations.isNotEmpty, what: 'Einladung eingetroffen');
  await user.acceptInvitation(user.invitations.single.roomId);
  await E2e.until(() => user.family != null, what: 'Familie beim neuen Mitglied');
  await E2e.until(() => mod.family?.member(user.userId!)?.status == MemberStatus.joined, what: 'Mitglied beigetreten');
}

/// [a] legt den Kontakt [b] an und startet den Einzelchat; [b] nimmt an (Richtlinie `accepted`). Liefert die Raum-ID.
Future<String> _connect(SdkMatrixGateway a, SdkMatrixGateway b) async {
  final ida = a.userId!;
  final idb = b.userId!;
  a.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{idb: ContactState.outgoing}));
  final room = await a.startContactChat(idb);
  b.setContactPolicy(_on);
  await E2e.until(() => b.contactRequests.any((r) => r.fromUserId == ida && !r.isGroup), what: 'Anfrage bei B');
  b.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{ida: ContactState.accepted}));
  a.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{idb: ContactState.accepted}));
  await E2e.until(() => b.threads.any((t) => t.id == room && t.kind == ThreadKind.contact), what: 'Kontakt-Thread bei B');
  await E2e.until(() => a.threads.any((t) => t.id == room && t.kind == ThreadKind.contact), what: 'Kontakt-Thread bei A');
  await a.openThread(room);
  await b.openThread(room);
  return room;
}

void main() {
  group('Kontakte und Gruppen gegen echten Synapse', skip: E2e.enabled ? false : E2e.skipReason, () {
    test('Kontakt ohne Familie: Anfrage, Annahme, Einzelchat verschlüsselt in beide Richtungen; der Server liefert nur Geheimtext', () async {
      final a = await _login('kta');
      final b = await _login('ktb');
      expect(a.family, isNull);
      expect(b.family, isNull, reason: 'beide Konten ohne Familie');
      final room = await _connect(a, b);

      await a.sendMessage('Hallo von A', threadId: room);
      await E2e.until(() => b.messagesIn(room).any((m) => m.body == 'Hallo von A'), what: 'B liest A');
      await b.sendMessage('Antwort von B', threadId: room);
      await E2e.until(() => a.messagesIn(room).any((m) => m.body == 'Antwort von B'), what: 'A liest B');

      // Der Server kennt nur `m.room.encrypted`: die vom Server gelieferte Quelle ist verschlüsselt, der Klartext nur lokal.
      final events = (await a.sdkClient!.getRoomById(room)!.getTimeline()).events.where((e) => e.type != EventTypes.RoomMember && e.content['body'] == 'Hallo von A');
      expect(events, isNotEmpty);
      for (final e in events) {
        expect(e.originalSource?.type, EventTypes.Encrypted, reason: 'auf dem Server liegt nur Geheimtext');
        expect(e.originalSource?.content.containsKey('body'), isFalse);
      }
    });

    test('Neustart bei offenen Einladungen (#796): Anfrage und Familieneinladung mit Absender wieder da, beide annehmbar', () async {
      final a = await _login('nsa');
      final device = await E2e.newDevice();
      final b = await _login('nsb', device: device);
      final ida = a.userId!;
      final idb = b.userId!;

      // Familieneinladung von A an B (angefragt über den Link), dazu eine Kontaktanfrage von C.
      await a.createFamily('Neustart');
      final link = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
      await b.requestToJoin(link);
      await E2e.until(() => a.family?.member(idb)?.status == MemberStatus.requested, what: 'Moderator sieht Anfrage');
      await a.approveRequest(idb);
      await E2e.until(() => b.invitations.isNotEmpty, what: 'Familieneinladung bei B');
      final c = await _login('nsc');
      final idc = c.userId!;
      c.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{idb: ContactState.outgoing}));
      final chat = await c.startContactChat(idb);
      b.setContactPolicy(_on);
      await E2e.until(() => b.contactRequests.any((r) => r.fromUserId == idc), what: 'Anfrage bei B');
      final name = b.contactRequests.single.fromName;
      final inviter = b.invitations.single.inviterName;
      await b.close();

      final again = await E2e.newGateway(device: device);
      await again.restore();
      again.setContactPolicy(_on);
      await E2e.until(() => again.contactRequests.isNotEmpty, what: 'Anfrage nach dem Neustart');
      expect(again.contactRequests.map((r) => (r.roomId, r.fromUserId, r.fromName, r.isGroup)), <(String, String, String, bool)>[(chat, idc, name, false)]);
      expect(again.invitations.map((i) => (i.inviterId, i.inviterName)), <(String, String?)>[(ida, inviter)]);

      again.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{idc: ContactState.accepted}));
      await E2e.until(() => again.threads.any((t) => t.id == chat && t.kind == ThreadKind.contact), what: 'Kontakt-Thread nach dem Neustart');
      await again.acceptInvitation(again.invitations.single.roomId);
      await E2e.until(() => again.family != null, what: 'Familie nach dem Neustart');
    });

    test('Kontakt ohne Cross-Signing ist nicht erreichbar (B5): kein Raum', () async {
      final a = await _login('ktc');
      final x = await _login('ktx', secure: false);
      a.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{x.userId!: ContactState.outgoing}));
      await expectLater(
        a.startContactChat(x.userId!),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.peerNotReachable)),
      );
    });

    test('Wiederhinzufügen nach Weggang des Gegenübers (#647): neuer Raum, neue Anfrage bei B, der alte Raum wird verlassen', () async {
      final a = await _login('ktwa');
      final b = await _login('ktwb');
      final ida = a.userId!;
      final idb = b.userId!;
      final room = await _connect(a, b);

      // B entfernt A: Raum verlassen, Datensatz weg. Bei A zeigt `m.direct` weiter auf B, der Raum ist aber kein Thread mehr.
      await b.leaveConversation(room);
      b.setContactPolicy(_on);
      await E2e.until(() => !a.threads.any((t) => t.id == room), what: 'Thread bei A verschwunden');

      // A entfernt B (ohne Thread wird nichts verlassen) und fügt B wieder hinzu.
      a.setContactPolicy(_on);
      a.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{idb: ContactState.outgoing}));
      final neu = await a.startContactChat(idb);
      expect(neu, isNot(room), reason: 'nie der Raum, den B verlassen hat');

      await E2e.until(() => b.contactRequests.any((r) => r.fromUserId == ida && !r.isGroup && r.roomId == neu), what: 'neue Anfrage bei B');
      await E2e.until(() => a.sdkClient!.getRoomById(room)?.membership != Membership.join, what: 'A hat den alten Raum verlassen');
    });

    test('Familiendaten erreichen Kontakte nie: Online-Status, Termine und Familienchat bleiben beim Kontakt leer (I3/I4)', () async {
      final mod = await _login('ktm');
      await mod.createFamily('Kontakt-Familie');
      await E2e.until(() => mod.family != null);
      final contact = await _login('ktf');
      final room = await _connect(mod, contact);

      final seen = <CalendarSignal>[];
      final sub = contact.calendarSignals.listen(seen.add);
      addTearDown(sub.cancel);
      await mod.announcePresence(online: true);
      await mod.publishSharedEvent(ev(owner: mod.userId!, title: 'NUR-FAMILIE'));
      await mod.sendMessage('Nur fuer die Familie');
      await mod.sendMessage('Hallo Kontakt', threadId: room);
      await E2e.until(() => contact.messagesIn(room).any((m) => m.body == 'Hallo Kontakt'), what: 'Kontakt liest im Kontaktraum');
      await Future<void>.delayed(const Duration(seconds: 3)); // Zeit für einen (unzulässigen) Eingang
      expect(contact.presence, isEmpty, reason: 'kein Online-Status von Nicht-Mitgliedern');
      expect(seen.whereType<SharedEventSignal>(), isEmpty, reason: 'kein Termin');
      expect(contact.messagesIn(ChatThread.familyId), isEmpty, reason: 'kein Familienchat');
      expect(contact.messagesIn(room).any((m) => m.body == 'Nur fuer die Familie'), isFalse);
      expect(contact.family, isNull);
    });

    test('Gruppe: Anfrage im Einladungszustand (join_rules), verschlüsselt; Entfernen sperrt neue Nachrichten aus', () async {
      final a = await _login('gra');
      final b = await _login('grb');
      final c = await _login('grc');
      final ida = a.userId!;
      final idb = b.userId!;
      final idc = c.userId!;
      a.setContactPolicy(const ContactPolicy(enabled: true));
      final group = await a.createGroup('E2E-Gruppe');
      // Wechsel, Wisch und Schlüsselerneuerung sperren das Senden kurz (`groupBusy`): die Oberfläche zeigt dafür `sendLock`,
      // das als Momentaufnahme nachlaufen kann; der Test wartet auf den Zustand im Gateway selbst.
      Future<void> idle() => E2e.until(
            () => !a.debugGroupOps.contains(group) && !a.debugPendingWipe.contains(group) && a.threads.firstWhere((t) => t.id == group).sendLock == GroupSendLock.keiner,
            what: 'Senden in der Gruppe frei',
            timeout: const Duration(seconds: 60),
          );
      a.setContactPolicy(ContactPolicy(
        enabled: true,
        contacts: <String, ContactState>{idb: ContactState.accepted, idc: ContactState.accepted},
        groups: <String>{group},
      ));
      await E2e.until(() => a.threads.any((t) => t.id == group && t.kind == ThreadKind.group), what: 'Gruppe bei A');
      b.setContactPolicy(_on);
      c.setContactPolicy(_on);
      await a.inviteToGroup(group, idb);
      await a.inviteToGroup(group, idc);
      // Einladungszustand: join_rule invite sichtbar, daher eine Gruppenanfrage (nie eine Familieneinladung, B1).
      await E2e.until(() => b.contactRequests.any((r) => r.roomId == group && r.isGroup && r.fromUserId == ida), what: 'Gruppenanfrage bei B');
      await E2e.until(() => c.contactRequests.any((r) => r.roomId == group && r.isGroup), what: 'Gruppenanfrage bei C');
      expect(b.invitations.where((i) => i.roomId == group), isEmpty, reason: 'keine Familieneinladung');
      await b.acceptGroupInvite(group);
      await c.acceptGroupInvite(group);
      b.setContactPolicy(ContactPolicy(enabled: true, groups: <String>{group}));
      c.setContactPolicy(ContactPolicy(enabled: true, groups: <String>{group}));
      await E2e.until(() => b.threads.any((t) => t.id == group), what: 'Gruppe bei B');
      await E2e.until(() => c.threads.any((t) => t.id == group), what: 'Gruppe bei C');
      for (final g in <SdkMatrixGateway>[a, b, c]) {
        await g.openThread(group);
      }

      await idle();
      await a.sendMessage('Vor dem Entfernen', threadId: group);
      await E2e.until(() => b.messagesIn(group).any((m) => m.body == 'Vor dem Entfernen'), what: 'B liest');
      await E2e.until(() => c.messagesIn(group).any((m) => m.body == 'Vor dem Entfernen'), what: 'C liest');

      await a.removeFromGroup(group, idc);
      await E2e.until(() => a.threads.firstWhere((t) => t.id == group).sendLock == GroupSendLock.keiner, what: 'Weggang sichtbar, Senden frei', timeout: const Duration(seconds: 60));
      // Nach dem Entfernen hält das Gateway das Senden, bis der Weggang im Raum sichtbar ist (`groupBusy`, `removing`); die
      // Momentaufnahme der Liste kann vorher schon „frei“ zeigen. Daher wiederholen, bis das Senden gelingt.
      await E2e.untilAsync(() async {
        try {
          await a.sendMessage('Nach dem Entfernen', threadId: group);
          return true;
        } on GatewayException catch (e) {
          if (e.error != GatewayError.groupBusy) rethrow;
          return false;
        }
      }, what: 'Senden nach dem Entfernen', timeout: const Duration(seconds: 60));
      await E2e.until(() => b.messagesIn(group).any((m) => m.body == 'Nach dem Entfernen'), what: 'B liest die neue Nachricht');
      await Future<void>.delayed(const Duration(seconds: 3));
      expect(c.messagesIn(group).any((m) => m.body == 'Nach dem Entfernen'), isFalse, reason: 'C ist nicht mehr im Raum, die Sitzung wurde erneuert');
    });

    test('#703: Gruppenmitglied klopft an der Familie an: Pin nur lokal; nach der Freigabe und dem Beitritt steht er im Spiegel', () async {
      const pinsType = SdkMatrixGateway.pinsAccountData;
      final a = await _login('p703a');
      await a.createFamily('Pin-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final c = await _login('p703c');
      final idc = c.userId!;
      // C ist Mitglied einer Gruppe von A (Aufbau wie im Gruppen-Test) und bekommt dabei einen Gruppen-Pin bei A.
      a.setContactPolicy(const ContactPolicy(enabled: true));
      final group = await a.createGroup('Pin-Gruppe');
      a.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{idc: ContactState.accepted}, groups: <String>{group}));
      await E2e.until(() => a.threads.any((t) => t.id == group && t.kind == ThreadKind.group), what: 'Gruppe bei A');
      c.setContactPolicy(_on);
      await a.inviteToGroup(group, idc);
      await E2e.until(() => c.contactRequests.any((r) => r.roomId == group && r.isGroup), what: 'Gruppenanfrage bei C');
      await c.acceptGroupInvite(group);
      c.setContactPolicy(ContactPolicy(enabled: true, groups: <String>{group}));
      await E2e.until(() => c.threads.any((t) => t.id == group), what: 'Gruppe bei C');
      await E2e.until(() => a.debugContactSessionPinIds.contains(idc), what: 'Gruppen-Pin für C bei A', timeout: const Duration(seconds: 60));

      // C klopft mit dem Link an der Familie an: bleibt ein Gruppenmitglied mit Pin, der Pin steht nicht in den Kontodaten.
      final link = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
      await c.requestToJoin(link);
      await E2e.until(() => a.family?.member(idc)?.status == MemberStatus.requested, what: 'A sieht die Anfrage');
      expect(a.debugContactSessionPinIds, contains(idc), reason: 'der Gruppen-Pin bleibt, auch als Anklopfender');
      // Regel #703: Ein Anklopfender wird in der Gruppe wie ein Fremder ausgewertet (vorher `unknown`: Familienzweig ohne Grundlinie).
      await E2e.untilAsync(
        () async {
          final m = (await a.groupMembers(group)).where((x) => x.userId == idc).firstOrNull;
          return m != null && m.inFamilyRoom && (m.identity == IdentityStatus.pinned || m.identity == IdentityStatus.verified);
        },
        what: 'Gruppen-Pin des Anklopfenden in der Gruppenliste',
        timeout: const Duration(seconds: 15),
      );
      Map<String, Object?> pins() => a.sdkClient!.accountData[pinsType]?.content ?? const <String, Object?>{};
      expect(pins().containsKey(idc), isFalse, reason: 'ein Pin eines Anklopfenden gehört nicht in die Kontodaten');

      // Freigabe und Beitritt: C ist Familienmitglied, sein Pin steht im Spiegel.
      await a.approveRequest(idc);
      await E2e.until(() => c.invitations.isNotEmpty, what: 'Einladung bei C');
      await c.acceptInvitation(c.invitations.single.roomId);
      await E2e.until(() => a.family?.member(idc)?.status == MemberStatus.joined, what: 'C beigetreten');
      await E2e.until(
        () => <IdentityStatus>[IdentityStatus.pinned, IdentityStatus.verified].contains(a.family?.member(idc)?.identity),
        what: 'Identität von C im Familienzweig',
        timeout: const Duration(seconds: 60),
      );
      await E2e.until(() => pins().containsKey(idc), what: 'Pin von C im Spiegel der Kontodaten', timeout: const Duration(seconds: 60));
      expect(pins()[idc], isA<String>());
    });

    test('Sperre durch Moderatoren (Abnahme 10): das gesperrte Mitglied erhält den Datensatz, ein Mitglied ohne Sperre nicht fälschlich', () async {
      final mod = await _login('ktmod');
      await mod.createFamily('Sperr-Familie');
      await E2e.until(() => mod.family != null);
      final kid = await _login('ktkid');
      await _join(mod, kid);
      final signals = <MemberPolicySignal>[];
      final sub = kid.calendarSignals.listen((s) {
        if (s is MemberPolicySignal) signals.add(s);
      });
      addTearDown(sub.cancel);
      final policy = MemberPolicy(userId: kid.userId!, blocked: true, version: 1, updatedAt: DateTime.now().toUtc());
      await mod.publishMemberPolicy(policy);
      await E2e.until(() => signals.any((s) => s.content['userId'] == kid.userId && s.content['contacts'] == 'blocked'), what: 'Sperre erreicht das Mitglied');
      expect(signals.every((s) => s.sender == mod.userId), isTrue, reason: 'Absender ist der Moderator');
    });
  });
}

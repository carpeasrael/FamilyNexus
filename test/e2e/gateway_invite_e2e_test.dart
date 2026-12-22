import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/invite_link.dart';
import 'package:family_nexus/domain/invite_ticket.dart';
import 'package:family_nexus/domain/security.dart';
import 'package:flutter_test/flutter_test.dart';

import 'e2e_support.dart';

Future<SdkMatrixGateway> _login(String prefix) async {
  final a = await E2e.loggedIn(prefix);
  await E2e.until(() => a.gateway.initialSyncDone, what: 'Sync $prefix');
  await a.gateway.setUpSecurity();
  await E2e.until(() => a.gateway.securityState == SecurityState.ready, what: 'Sicherung $prefix');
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

void main() {
  group('Einladungen gegen echten Synapse', skip: E2e.enabled ? false : E2e.skipReason, () {
    test('Link eines Moderators: ein zweiter Moderator prüft und bestätigt die Anfrage', () async {
      final a = await _login('inva');
      await a.createFamily('Einladungs-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final b = await _login('invb');
      await _join(a, b);
      await a.promote(b.userId!);
      await E2e.until(() => b.family?.myRole == Role.moderator, what: 'B ist Moderator');

      // A gibt den Link aus; die Anfrage trifft ein.
      final link = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
      final c = await _login('invc');
      await c.requestToJoin(link);
      await E2e.until(() => b.family?.member(c.userId!)?.status == MemberStatus.requested, what: 'B sieht die Anfrage');

      // B kennt den Link nur über den verschlüsselten Vermerk im Familienraum.
      await E2e.until(() => b.family?.member(c.userId!)?.request == RequestCheck.valid, what: 'B erkennt den Link von A als gültig');
      await b.approveRequest(c.userId!);
      await E2e.until(() => c.invitations.isNotEmpty, what: 'C erhält die Einladung');
      await c.acceptInvitation(c.invitations.single.roomId);
      await E2e.until(() => c.family != null, what: 'C ist in der Familie');
      expect(c.family!.myRole, Role.member);

      // Der Link ist verbraucht: ein zweiter Anfrager mit demselben Link wird von beiden Moderatoren nicht bestätigt.
      final d = await _login('invd');
      await d.requestToJoin(link);
      await E2e.until(() => b.family?.member(d.userId!)?.status == MemberStatus.requested, what: 'B sieht die zweite Anfrage');
      await E2e.until(() => b.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'verbrauchter Link gilt nicht mehr');
      await E2e.until(() => a.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'A sieht den verbrauchten Link ebenso');
    });

    test(
      '#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)',
      skip: 'Deaktiviert auf Anweisung des Herausgebers (#701, 2026-12-21)',
      () async {
        // Auf Anweisung des Herausgebers (2026-12-21, #701) deaktiviert: Der Test bleibt als Entwurf im Baum und gilt als nicht getestet. Er
        // schreibt jede Bedingung null-sicher und wäre deshalb auch gegen den Stand vor #701 grün; die sieben Bedingungen der Datei schützt er
        // nicht, er zeigt nur, dass die Bedingung auf A in dieser Lage wartet, statt zu werfen. Reaktivieren heißt: die Angabe zum Überspringen
        // entfernen und die zurückgestellten Belege nachholen (Lauf gegen den lokalen Synapse, Rot-Gegenprobe mit der letzten Bedingung im alten Wortlaut).

        // Aufbau wie im Test davor: A gründet, B wird zweiter Moderator, C verbraucht den Link von A.
        final a = await _login('insa');
        await a.createFamily('Spät-Familie');
        await E2e.until(() => a.family != null, what: 'Familie bei A');
        final b = await _login('insb');
        await _join(a, b);
        await a.promote(b.userId!);
        await E2e.until(() => b.family?.myRole == Role.moderator, what: 'B ist Moderator');
        final link = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
        final c = await _login('insc');
        await c.requestToJoin(link);
        await E2e.until(() => b.family?.member(c.userId!)?.status == MemberStatus.requested, what: 'B sieht die Anfrage');
        await E2e.until(() => b.family?.member(c.userId!)?.request == RequestCheck.valid, what: 'B erkennt den Link von A als gültig');
        await b.approveRequest(c.userId!);
        await E2e.until(() => c.invitations.isNotEmpty, what: 'C erhält die Einladung');
        await c.acceptInvitation(c.invitations.single.roomId);
        await E2e.until(() => c.family != null, what: 'C ist in der Familie');

        // D meldet sich an, bevor A's Sync angehalten wird: Nur die Anfrage selbst soll an A vorbeigehen, nicht die Anmeldung.
        final d = await _login('insd');

        // Die Lage „A kennt D noch nicht, B schon“ entsteht durch den angehaltenen Sync von A, nicht durch eine Wartezeit; so ist sie
        // unabhängig von Last und Zeit. Das Teardown schaltet den Sync nur ein, solange er noch angehalten ist (Abbruch zwischen Anhalten und
        // Wiedereinschalten); danach tut es nichts, damit nie zweimal eingeschaltet wird (die Wirkung eines zweiten `true` ist am SDK nicht belegt).
        final client = a.sdkClient!;
        var syncPaused = false;
        addTearDown(() {
          if (syncPaused) client.backgroundSync = true;
        });
        client.backgroundSync = false;
        syncPaused = true;
        await client.abortSync();
        await d.requestToJoin(link);
        await E2e.until(() => b.family?.member(d.userId!)?.status == MemberStatus.requested, what: 'B sieht die zweite Anfrage');
        await E2e.until(() => b.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'verbrauchter Link gilt nicht mehr');
        expect(a.family!.member(d.userId!), isNull, reason: 'Voraussetzung: A synchronisiert nicht und kennt die Anfrage von D noch nicht, B schon');

        // A holt auf, ohne dass der Test darauf wartet: Die Bedingung trifft zuerst auf ein fehlendes Mitglied und muss warten, nicht werfen.
        client.backgroundSync = true;
        syncPaused = false;
        await E2e.until(() => a.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'A sieht den verbrauchten Link ebenso');
      },
    );

    test('E-78: Anfrage mit gültigem Link wartet auf den Moderator, obwohl dessen App online ist', () async {
      final a = await _login('inaa');
      await a.createFamily('Warte-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      await a.sendMessage('Nur für die Familie');
      final link = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
      final c = await _login('inac');
      await c.requestToJoin(link);
      await E2e.until(() => a.family?.member(c.userId!)?.request == RequestCheck.valid, what: 'A sieht die gültige Anfrage');
      await a.sendMessage('Der Sync von A läuft weiter');
      await Future<void>.delayed(const Duration(seconds: 8));
      expect(a.family!.member(c.userId!)!.status, MemberStatus.requested, reason: 'ohne Moderator keine Aufnahme');
      expect(c.invitations, isEmpty);
      expect(c.family, isNull, reason: 'Anfragende sehen die Familie nicht');
      expect(c.messages, isEmpty, reason: 'Anfragende sehen keine Inhalte');

      await a.approveRequest(c.userId!);
      await E2e.until(() => c.invitations.isNotEmpty, what: 'C erhält die Einladung');
      await c.acceptInvitation(c.invitations.single.roomId);
      await E2e.until(() => c.family != null, what: 'C ist in der Familie');
      expect(c.family!.myRole, Role.member);

      // Einmalig: ein zweiter Anfrager mit demselben Link bleibt unbestätigt.
      final d = await _login('inad');
      await d.requestToJoin(link);
      await E2e.until(() => a.family?.member(d.userId!)?.status == MemberStatus.requested, what: 'A sieht die zweite Anfrage');
      await E2e.until(() => a.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'verbrauchter Link gilt nicht mehr');
      expect(d.invitations, isEmpty);
    });

    test('E-78: Vermerk einer alten App mit `auto` bestätigt nichts, die Anfrage bleibt manuell bestätigbar', () async {
      final a = await _login('inoa');
      await a.createFamily('Alt-Vermerk-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      // Genau das Ereignis, das eine alte App für einen automatischen Link sendet.
      const nonce = 'feedfacefeedfacefeedfacefeedface';
      final exp = DateTime.now().toUtc().add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
      await a.sdkClient!.getRoomById(a.family!.roomId)!.sendEvent(<String, Object?>{'v': 1, 'n': nonce, 'exp': exp, 'auto': true}, type: InviteTicket.type);
      final c = await _login('inoc');
      final link = InviteLink.tryParse(
        InviteLink.create(roomId: a.family!.roomId, via: 'localhost', inviter: a.userId!, now: DateTime.now(), nonce: nonce, ownHost: 'localhost'),
        now: DateTime.now(),
        ownHost: 'localhost',
      )!;
      await c.requestToJoin(link);
      await E2e.until(() => a.family?.member(c.userId!)?.request == RequestCheck.valid, what: 'A erkennt den alten Vermerk als gültig');
      await Future<void>.delayed(const Duration(seconds: 8));
      expect(a.family!.member(c.userId!)!.status, MemberStatus.requested);
      expect(c.invitations, isEmpty, reason: 'alter Vermerk bestätigt nicht von selbst');

      await a.approveRequest(c.userId!);
      await E2e.until(() => c.invitations.isNotEmpty, what: 'C erhält die Einladung');
      await c.acceptInvitation(c.invitations.single.roomId);
      await E2e.until(() => c.family != null, what: 'C ist in der Familie');
    });

    test('E-78: Link läuft während des Wartens ab: nur noch ablehnbar, ein neuer Link führt zum Beitritt', () async {
      final a = await _login('inxa');
      await a.createFamily('Ablauf-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final c = await _login('inxc');
      final short = InviteLink.tryParse(await a.createInviteLink(validity: const Duration(seconds: 5)), now: DateTime.now(), ownHost: 'localhost')!;
      await c.requestToJoin(short);
      await E2e.until(() => a.family?.member(c.userId!)?.status == MemberStatus.requested, what: 'A sieht die rechtzeitige Anfrage');
      await Future<void>.delayed(const Duration(seconds: 6));

      final fresh = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
      await E2e.until(() => a.family?.member(c.userId!)?.request == RequestCheck.expired, what: 'A sieht den abgelaufenen Link');
      await expectLater(a.approveRequest(c.userId!), throwsA(isA<GatewayException>()));
      expect(c.invitations, isEmpty);

      await a.rejectRequest(c.userId!);
      await E2e.until(() => c.joinRequestRejected, what: 'Ablehnung beim Anfragenden sichtbar');
      await c.cancelJoinRequest();
      await c.requestToJoin(fresh);
      await E2e.until(() => a.family?.member(c.userId!)?.request == RequestCheck.valid, what: 'A sieht die neue Anfrage');
      await a.approveRequest(c.userId!);
      await E2e.until(() => c.invitations.isNotEmpty, what: 'C erhält die Einladung');
      await c.acceptInvitation(c.invitations.single.roomId);
      await E2e.until(() => c.family != null, what: 'C ist in der Familie');
    });

    test('Pen-Test F-01: zwei Anfragen mit demselben Link, gleichzeitig bestätigt: genau eine Einladung', () async {
      final a = await _login('inra');
      await a.createFamily('Race-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final link = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
      final c = await _login('inrc');
      final d = await _login('inrd');
      // Das Gerät des Moderators synchronisiert kurz nicht (Hintergrund, Funkloch); beide Anfragen kommen zusammen an.
      final client = a.sdkClient!;
      client.backgroundSync = false;
      await client.abortSync();
      await Future.wait(<Future<void>>[c.requestToJoin(link), d.requestToJoin(link)]);
      client.backgroundSync = true;
      await E2e.until(
        () => a.family?.member(c.userId!)?.request == RequestCheck.valid && a.family?.member(d.userId!)?.request == RequestCheck.valid,
        what: 'A sieht beide Anfragen',
      );
      await Future<void>.delayed(const Duration(seconds: 8));
      expect(c.invitations, isEmpty, reason: 'jede Anfrage entscheidet ein Moderator (E-78)');
      expect(d.invitations, isEmpty, reason: 'jede Anfrage entscheidet ein Moderator (E-78)');

      // Der Moderator bestätigt beide fast gleichzeitig: nur eine Einladung, der Link ist danach verbraucht.
      final results = await Future.wait(<Future<bool>>[
        a.approveRequest(c.userId!).then((_) => true, onError: (Object _) => false),
        a.approveRequest(d.userId!).then((_) => true, onError: (Object _) => false),
      ]);
      expect(results.where((ok) => ok), hasLength(1));
      final invited = results.first ? c : d;
      final other = results.first ? d : c;
      await E2e.until(() => invited.invitations.isNotEmpty, what: 'eine Einladung');
      await E2e.until(() => a.family?.member(other.userId!)?.request == RequestCheck.unknown, what: 'Link verbraucht');
      await expectLater(a.approveRequest(other.userId!), throwsA(isA<GatewayException>()));
      expect(other.invitations, isEmpty);
    });

    test('Familien-Code ohne Link: Moderator sieht die Anfrage als „Code“, nichts geschieht von allein, Bestätigung führt zum Beitritt', () async {
      final a = await _login('incda');
      await a.createFamily('Code-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final c = await _login('incdc');
      await expectLater(c.requestToJoinByCode('kein code'), throwsA(isA<GatewayException>()));
      await c.requestToJoinByCode(a.family!.roomId);
      await E2e.until(() => a.family?.member(c.userId!)?.status == MemberStatus.requested, what: 'A sieht die Anfrage');
      await E2e.until(() => a.family?.member(c.userId!)?.request == RequestCheck.code, what: 'Anfrage per Code erkannt');
      await Future<void>.delayed(const Duration(seconds: 3));
      expect(c.invitations, isEmpty, reason: 'keine automatische Bestätigung ohne Link');
      await a.approveRequest(c.userId!);
      await E2e.until(() => c.invitations.isNotEmpty, what: 'C erhält die Einladung');
      await c.acceptInvitation(c.invitations.single.roomId);
      await E2e.until(() => c.family != null, what: 'C ist in der Familie');
    });

    test('Familien-Code ohne Link: Ablehnung erreicht den Anfragenden (#43)', () async {
      final a = await _login('rejca');
      await a.createFamily('Code-Ablehnung');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final c = await _login('rejcc');
      await c.requestToJoinByCode(a.family!.roomId);
      await E2e.until(() => a.family?.member(c.userId!)?.status == MemberStatus.requested, what: 'A sieht die Anfrage');
      await E2e.until(() => c.joinRequestPending, what: 'C wartet');
      await a.rejectRequest(c.userId!);
      await E2e.until(() => a.family?.member(c.userId!) == null, what: 'Anfrage entfernt');
      await E2e.until(() => c.joinRequestRejected, what: 'Ablehnung beim Anfragenden sichtbar');
      expect(c.joinRequestPending, isFalse);
      await c.cancelJoinRequest();
      expect(c.joinRequestRejected, isFalse);
    });

    test('Konto-Server im Link: frei wählbar, Heimnetz-Fremdserver und Unsinn werden abgelehnt', () async {
      final a = await _login('insrv');
      await a.createFamily('Server-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final link = InviteLink.tryParse(await a.createInviteLink(accountServer: 'matrix.org'), now: DateTime.now(), ownHost: 'localhost')!;
      expect(link.accountServer, 'matrix.org');
      expect(link.via, 'localhost', reason: 'Familienraum bleibt beim Einladenden');
      await expectLater(a.createInviteLink(accountServer: '192.168.0.5'), throwsA(isA<GatewayException>()));
      await expectLater(a.createInviteLink(accountServer: 'kein server'), throwsA(isA<GatewayException>()));
    });

    test('Per Matrix-ID eingeladenes Konto findet die Einladung nach der Anmeldung', () async {
      final a = await _login('invm');
      await a.createFamily('ID-Familie');
      await E2e.until(() => a.family != null, what: 'Familie bei A');
      final c = await _login('invn');
      expect(c.invitations, isEmpty);
      await a.inviteUser(c.userId!);
      await E2e.until(() => c.invitations.isNotEmpty, what: 'C sieht die Einladung');
      final inv = c.invitations.single;
      expect(inv.inviterId, a.userId);
      expect(inv.requested, isFalse);
      await c.acceptInvitation(inv.roomId);
      await E2e.until(() => c.family != null, what: 'C ist in der Familie');
    });
  });
}

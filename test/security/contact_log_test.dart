import 'package:family_nexus/core/app_log.dart';
import 'package:family_nexus/domain/calendar_signal.dart';
import 'package:family_nexus/features/contacts/contact_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contact_peer.dart';
import '../support/fake_matrix.dart';

/// #119, K5, Abnahme 12 (E-114): Laufzeitbeleg „kein Log mit Inhalt“. Ablauf: Kontakt hinzufügen, Nachricht senden und empfangen,
/// Gruppe anlegen, Sperre setzen und aufheben, ungültige Ereignisse. Danach enthält kein Eintrag Nachrichtentext, Anzeigenamen,
/// Spitznamen oder Gruppennamen. **Grenze:** `AppLog.captured` hält schon redigierte Zeilen; Matrix-IDs sind damit nur durch den
/// Quelltextwächter (`architecture_contacts_test.dart`, K5) belegt, dieser Test belegt die Inhalte.
void main() {
  const secrets = <String>['Geheimtext-4711', 'Antwort-Geheim', 'Geheimnick', 'Geheimgruppe', 'GeheimerAnzeigename'];

  late FakeMatrixServer server;
  late ContactPeer mod;
  late ContactPeer kid;
  late ContactController kidC;

  setUp(() async {
    AppLog.captured.clear();
    AppLog.capture = true;
    server = FakeMatrixServer();
    server.addAccount('anna', 'pw-anna', displayName: 'Anna');
    server.addAccount('dora', 'pw-dora', displayName: 'Dora');
    server.addAccount('carla', 'pw-carla', displayName: 'GeheimerAnzeigename');
    mod = await ContactPeer.create(server, 'anna', 'pw-anna', memberPolicies: true);
    await mod.gateway.createFamily('Familie');
    kid = await ContactPeer.create(server, 'dora', 'pw-dora', memberPolicies: true);
    await mod.gateway.inviteUser(kid.gateway.userId!);
    await kid.gateway.acceptInvitation(mod.gateway.familyRoom!.id);
    kidC = ContactController(gateway: kid.gateway, sync: kid.sync)..start();
    await kidC.idle();
  });

  tearDown(() {
    AppLog.capture = false;
    AppLog.captured.clear();
    kidC.dispose();
    mod.dispose();
    kid.dispose();
  });

  test('Kontakt, Nachricht, Gruppe, Sperre setzen und aufheben: kein Log-Eintrag enthält Texte, Namen oder Spitznamen', () async {
    const carla = '@carla:fake.test';
    final me = kid.gateway.userId!;
    await kidC.setEnabled(true);
    await kidC.idle();
    final room = server.createContactRoom(carla, me, toJoined: true);
    await kid.service.addAccepted(carla, nick: 'Geheimnick');
    await kid.sync.pushPolicyNow();
    await kid.gateway.openThread(room.id);
    await kid.gateway.sendMessage('Geheimtext-4711', threadId: room.id);
    server.post(room, carla, 'm.room.message', <String, Object?>{'msgtype': 'm.text', 'body': 'Antwort-Geheim'});
    await kidC.add('@emil:fake.test', nick: 'Geheimnick').catchError((Object _) {});
    await kidC.createGroup('Geheimgruppe');

    await mod.sync.setMemberContacts(me, blocked: true);
    await kid.sync.idle();
    await mod.sync.setMemberContacts(me, blocked: false);
    // Ungültige und fremde Ereignisse: sie müssen etwas protokollieren, aber nie Inhalte.
    await kid.sync.debugDeliver(MemberPolicySignal('@fremd:fake.test', DateTime.utc(2026, 10, 21, 12), <String, Object?>{'v': 2, 'Geheimnick': 'Geheimtext-4711'}, roomId: mod.gateway.familyRoom!.id));
    await kid.sync.debugDeliver(ContactSignal(me, DateTime.utc(2026, 10, 21, 12), <String, Object?>{'v': 1, 'nick': 'Geheimnick', 'rec': 'kaputt'}));
    await kid.sync.idle();
    await mod.sync.idle();

    expect(AppLog.captured, isNotEmpty, reason: 'der Test prüft etwas: ungültige Ereignisse werden protokolliert');
    final log = AppLog.captured.join('\n');
    for (final s in secrets) {
      expect(log.toLowerCase(), isNot(contains(s.toLowerCase())), reason: s);
    }
    expect(log, isNot(contains(carla)), reason: 'auch die (redigierte) Kennung steht nicht im Log');
  });
}

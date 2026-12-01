import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/domain/contact_service.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/member_policy_service.dart';
import 'package:family_nexus/features/contacts/contact_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contact_peer.dart';
import '../support/fake_matrix.dart';

/// #119, K5 (E-114): Sperre durch Moderatoren im Kontakt-Controller. `enabled` ist bei einer Sperre `false`, jede Änderung
/// wirft `notAllowed`; die Moderator-Seite meldet Fehler unverändert.
void main() {
  late FakeMatrixServer server;
  late ContactPeer mod;
  late ContactPeer kid;
  late ContactController modC;
  late ContactController kidC;
  late String kidId;

  Matcher fails(ContactError e) => throwsA(isA<ContactException>().having((x) => x.error, 'error', e));

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await mod.sync.idle();
      await kid.sync.idle();
      await modC.idle();
      await kidC.idle();
      await Future<void>.delayed(const Duration(milliseconds: 15));
    }
  }

  setUp(() async {
    server = FakeMatrixServer();
    for (final n in <String>['anna', 'dora']) {
      server.addAccount(n, 'pw-$n', displayName: n);
    }
    mod = await ContactPeer.create(server, 'anna', 'pw-anna', memberPolicies: true);
    await mod.gateway.createFamily('Familie');
    kid = await ContactPeer.create(server, 'dora', 'pw-dora', memberPolicies: true);
    await mod.gateway.inviteUser(kid.gateway.userId!);
    await kid.gateway.acceptInvitation(mod.gateway.familyRoom!.id);
    kidId = kid.gateway.userId!;
    modC = ContactController(gateway: mod.gateway, sync: mod.sync)..start();
    kidC = ContactController(gateway: kid.gateway, sync: kid.sync)..start();
    await settle();
  });

  tearDown(() {
    modC.dispose();
    kidC.dispose();
    mod.dispose();
    kid.dispose();
  });

  test('Sperre: enabled ist false, moderatorLocked true; setEnabled(true) und alle Mutationen werfen notAllowed', () async {
    await kidC.setEnabled(true);
    await settle();
    expect(kidC.enabled, isTrue);
    expect(kidC.moderatorLocked, isFalse);

    await modC.setMemberContacts(kidId, blocked: true);
    await settle();
    expect(modC.memberContactsBlocked(kidId), isTrue);
    expect(kidC.moderatorLocked, isTrue);
    expect(kidC.enabled, isFalse);
    expect(kid.gateway.contactPolicy.enabled, isFalse);

    await expectLater(kidC.setEnabled(true), fails(ContactError.notAllowed));
    await expectLater(kidC.check('@carla:fake.test'), fails(ContactError.notAllowed));
    await expectLater(kidC.add('@carla:fake.test'), fails(ContactError.notAllowed));
    await expectLater(kidC.createGroup('Gruppe'), fails(ContactError.notAllowed));
    await expectLater(kidC.accept('!r:fake.test'), fails(ContactError.notAllowed));
    await expectLater(kidC.acceptGroup('!r:fake.test'), fails(ContactError.notAllowed));
    expect(await kid.service.isEnabled(), isTrue, reason: 'die Einstellung bleibt, der Schalter wurde nicht berührt');
  });

  test('Aufheben stellt den Zustand wieder her; die Oberfläche erfährt es', () async {
    await kidC.setEnabled(true);
    await modC.setMemberContacts(kidId, blocked: true);
    await settle();
    var notified = 0;
    kidC.addListener(() => notified++);
    await modC.setMemberContacts(kidId, blocked: false);
    await settle();
    expect(kidC.moderatorLocked, isFalse);
    expect(kidC.enabled, isTrue);
    expect(notified, greaterThan(0));
    expect(modC.memberContactsBlocked(kidId), isFalse);
  });

  test('Moderator-Seite: Fehler gehen unverändert durch (nie Erfolg), bei Fehler keine lokale Änderung', () async {
    mod.gateway.failPublishes = true;
    await expectLater(modC.setMemberContacts(kidId, blocked: true), throwsA(isA<GatewayException>()));
    expect(modC.memberContactsBlocked(kidId), isFalse);
    mod.gateway.failPublishes = false;
    await expectLater(kidC.setMemberContacts(mod.gateway.userId!, blocked: true), fails(ContactError.notAllowed));
    await expectLater(modC.setMemberContacts(mod.gateway.userId!, blocked: true), fails(ContactError.notAllowed));
  });

  test('stale wird als ContactError.stale gemeldet', () async {
    final low = await ContactPeer.create(
      server,
      'anna',
      'pw-anna',
      memberPolicies: true,
      policyFactory: (s, c) => _LowService(store: s, clock: c),
    );
    addTearDown(low.dispose);
    final c = ContactController(gateway: low.gateway, sync: low.sync)..start();
    addTearDown(c.dispose);
    await low.policyStore!.put(low.gateway.familyRoom!.id, MemberPolicy(userId: kidId, blocked: true, version: 5, updatedAt: DateTime.utc(2026, 10, 21, 12), sender: low.gateway.userId!));
    await expectLater(c.setMemberContacts(kidId, blocked: false), fails(ContactError.stale));
  });
}

class _LowService extends MemberPolicyService {
  _LowService({required super.store, super.clock});

  @override
  Future<MemberPolicy> next({required String roomId, required String me, required String target, required bool blocked}) async =>
      MemberPolicy(userId: target, blocked: blocked, version: 1, updatedAt: DateTime.utc(2026, 10, 21, 12), sender: me);
}

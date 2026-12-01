import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/member_policy_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_member_policy_store.dart';

/// #119, K5 (E-114): Dienst der Sperre (Ablage, Fassungen, Wirkung, Wiederholung).
void main() {
  const room = '!fam:example.org';
  const me = '@kind:example.org';
  const mod = '@mod:example.org';
  const other = '@other:example.org';
  var now = DateTime.utc(2026, 11, 29, 12);

  FamilyMember m(String id, Role r) => FamilyMember(userId: id, displayName: id, role: r);
  Family fam({String my = me, List<FamilyMember>? members}) =>
      Family(roomId: room, name: 'F', myUserId: my, members: members ?? <FamilyMember>[m(mod, Role.moderator), m(me, Role.member), m(other, Role.member)]);

  late MemoryMemberPolicyStore store;
  late MemberPolicyService svc;

  MemberPolicy pol(String target, {bool blocked = true, int ver = 1, int? ts, String sender = mod}) =>
      MemberPolicy(userId: target, blocked: blocked, version: ver, updatedAt: DateTime.fromMillisecondsSinceEpoch(ts ?? now.millisecondsSinceEpoch, isUtc: true), sender: sender);

  setUp(() {
    now = DateTime.utc(2026, 11, 29, 12);
    store = MemoryMemberPolicyStore();
    svc = MemberPolicyService(store: store, clock: () => now);
  });

  test('apply speichert bei apply, sonst nichts', () async {
    expect(await svc.apply(incoming: pol(me), sender: mod, signalRoomId: room, family: fam()), MemberPolicyVerdict.apply);
    expect((await store.get(room, me))!.sender, mod);
    expect(await svc.apply(incoming: pol(me), sender: mod, signalRoomId: room, family: fam()), MemberPolicyVerdict.stale);
    expect(await svc.apply(incoming: pol(other), sender: other, signalRoomId: room, family: fam()), MemberPolicyVerdict.notModerator);
    expect(await store.get(room, other), isNull);
    expect(await svc.apply(incoming: pol(me, ver: 9), sender: mod, signalRoomId: room, family: null), MemberPolicyVerdict.deferred);
    expect((await store.get(room, me))!.version, 1);
  });

  test('Limit: die 201. Zeile wird abgewiesen, eine bestehende aktualisiert', () async {
    final members = <FamilyMember>[m(mod, Role.moderator), m(me, Role.member)];
    for (var i = 0; i < 200; i++) {
      final id = '@u$i:example.org';
      members.add(m(id, Role.member));
      await store.put(room, pol(id));
    }
    members.add(m('@extra:example.org', Role.member));
    final f = fam(members: members);
    expect(await svc.apply(incoming: pol('@extra:example.org'), sender: mod, signalRoomId: room, family: f), MemberPolicyVerdict.limit);
    expect(await svc.apply(incoming: pol('@u1:example.org', ver: 2), sender: mod, signalRoomId: room, family: f), MemberPolicyVerdict.apply);
  });

  test('next rechnet ver = alt + 1 und ts = max(jetzt, alt + 1), schreibt nichts', () async {
    final first = await svc.next(roomId: room, me: mod, target: me, blocked: true);
    expect((first.version, first.tsMs), (1, now.millisecondsSinceEpoch));
    expect(await store.get(room, me), isNull);
    final future = now.millisecondsSinceEpoch + 5000;
    await store.put(room, pol(me, ver: 4, ts: future));
    final n = await svc.next(roomId: room, me: mod, target: me, blocked: false);
    expect((n.version, n.tsMs, n.blocked, n.sender), (5, future + 1, false, mod));
  });

  test('applyLocal schreibt nur eine neuere Fassung', () async {
    expect(await svc.applyLocal(room, pol(me, ver: 2)), isTrue);
    expect(await svc.applyLocal(room, pol(me, ver: 1)), isFalse);
    expect(await svc.applyLocal(room, pol(me, ver: 2)), isTrue, reason: 'genau diese Fassung ist schon da (Echo)');
    expect((await store.get(room, me))!.version, 2);
  });

  test('locked: Dreizustand, Rolle, andere Familie', () async {
    await store.put(room, pol(me));
    expect(await svc.locked(knowledge: FamilyKnowledge.known, family: fam(), me: me), isTrue);
    expect(await svc.locked(knowledge: FamilyKnowledge.known, family: fam(members: <FamilyMember>[m(mod, Role.moderator), m(me, Role.moderator)]), me: me), isFalse);
    expect(await svc.locked(knowledge: FamilyKnowledge.known, family: Family(roomId: '!b:example.org', name: 'B', myUserId: me, members: <FamilyMember>[m(me, Role.member)]), me: me), isFalse);
    expect(await svc.locked(knowledge: FamilyKnowledge.unconfirmed, family: null, me: me), isTrue);
    expect(await svc.locked(knowledge: FamilyKnowledge.confirmedNone, family: null, me: me), isFalse);
    expect(await svc.blockedForMe(me), isTrue);
    expect(await svc.blockedForMe(other), isFalse);
    await store.put(room, pol(me, blocked: false, ver: 2));
    expect(await svc.locked(knowledge: FamilyKnowledge.known, family: fam(), me: me), isFalse);
    expect(await svc.locked(knowledge: FamilyKnowledge.unconfirmed, family: null, me: me), isFalse);
  });

  test('resendable: nur eigene, noch gesperrte Ziele, solange ich Moderator bin und das Ziel Mitglied ist', () async {
    await store.put(room, pol(me));
    await store.put(room, pol(other, blocked: false));
    await store.put(room, pol('@fremd:example.org', ver: 1));
    final f = fam(my: mod);
    expect((await svc.resendable(me: mod, family: f)).map((p) => p.userId), <String>[me]);
    expect(await svc.resendable(me: '@mod2:example.org', family: f), isEmpty, reason: 'fremde Sperren sendet nur der Absender');
    final demoted = fam(my: mod, members: <FamilyMember>[m(mod, Role.member), m(me, Role.member)]);
    expect(await svc.resendable(me: mod, family: demoted), isEmpty, reason: 'herabgestuft');
    expect(await svc.resendable(me: mod, family: null), isEmpty);
  });
}

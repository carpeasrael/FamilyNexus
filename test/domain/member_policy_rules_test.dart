import 'dart:io';

import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:flutter_test/flutter_test.dart';

/// #119, K5 (E-114): Entscheidung über empfangene Sperren (D2) und Wirkung (D3, D10a), jede Zeile ein Testfall.
void main() {
  const room = '!fam:example.org';
  const me = '@kind:example.org';
  const mod = '@mod:example.org';
  const mod2 = '@mod2:example.org';
  const other = '@other:example.org';
  const eve = '@eve:example.org';

  FamilyMember m(String id, Role r, [MemberStatus s = MemberStatus.joined]) => FamilyMember(userId: id, displayName: id, role: r, status: s);

  Family fam({List<FamilyMember>? members, String roomId = room, String my = me}) => Family(
    roomId: roomId,
    name: 'F',
    myUserId: my,
    members: members ?? <FamilyMember>[m(mod, Role.moderator), m(mod2, Role.moderator), m(me, Role.member), m(other, Role.member), m(eve, Role.member)],
  );

  MemberPolicy p(String target, {bool blocked = true, int ver = 1, int ts = 1000}) =>
      MemberPolicy(userId: target, blocked: blocked, version: ver, updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true), sender: mod);

  MemberPolicyVerdict decide(MemberPolicy inc, {String sender = mod, String signalRoom = room, Family? family, MemberPolicy? stored, int count = 0, bool nullFamily = false}) =>
      MemberPolicyRules.decide(
        incoming: inc,
        sender: sender,
        signalRoomId: signalRoom,
        family: nullFamily ? null : (family ?? fam()),
        stored: stored,
        countInRoom: count,
      );

  group('decide', () {
    test('D2.1 Familie unbekannt ⇒ deferred; anderer Raum ⇒ otherFamily; gleicher Raum geht weiter', () {
      expect(decide(p(me), nullFamily: true), MemberPolicyVerdict.deferred);
      expect(decide(p(me), signalRoom: '!andere:example.org'), MemberPolicyVerdict.otherFamily);
      expect(decide(p(me)), MemberPolicyVerdict.apply);
    });

    test('D2.2 Absender: Moderator geht weiter, Mitglied ⇒ notModerator, nicht in der Liste ⇒ deferred, eingeladen ⇒ deferred', () {
      expect(decide(p(me), sender: mod2), MemberPolicyVerdict.apply);
      expect(decide(p(me), sender: other), MemberPolicyVerdict.notModerator);
      expect(decide(p(me), sender: '@fremd:example.org'), MemberPolicyVerdict.deferred);
      final invited = fam(members: <FamilyMember>[m(mod, Role.moderator, MemberStatus.invited), m(me, Role.member)]);
      expect(decide(p(me), family: invited), MemberPolicyVerdict.deferred);
    });

    test('D2.3 Ziel: ich selbst als Absender ⇒ badSender, Moderator ⇒ badTarget, unbekannt ⇒ deferred, eingeladenes Mitglied ⇒ apply', () {
      expect(decide(p(mod), sender: mod), MemberPolicyVerdict.badSender);
      expect(decide(p(mod2)), MemberPolicyVerdict.badTarget);
      expect(decide(p('@nobody:example.org')), MemberPolicyVerdict.deferred);
      final invited = fam(members: <FamilyMember>[m(mod, Role.moderator), m(me, Role.member, MemberStatus.invited)]);
      expect(decide(p(me), family: invited), MemberPolicyVerdict.apply);
    });

    test('D2.4 Version: gleich/älter ⇒ stale, neuer ⇒ apply, Sprung über 1000 ⇒ badVersion, unbekannter Schlüssel nimmt jede Version', () {
      final stored = p(me, ver: 5, ts: 5000);
      expect(decide(p(me, ver: 5, ts: 5000), stored: stored), MemberPolicyVerdict.stale);
      expect(decide(p(me, ver: 4, ts: 9000), stored: stored), MemberPolicyVerdict.stale);
      expect(decide(p(me, ver: 5, ts: 4000), stored: stored), MemberPolicyVerdict.stale);
      expect(decide(p(me, ver: 5, ts: 5001), stored: stored), MemberPolicyVerdict.apply);
      expect(decide(p(me, ver: 6, ts: 1), stored: stored), MemberPolicyVerdict.apply);
      expect(decide(p(me, ver: 5 + ContactLimits.maxVersionStep), stored: stored), MemberPolicyVerdict.apply);
      expect(decide(p(me, ver: 5 + ContactLimits.maxVersionStep + 1), stored: stored), MemberPolicyVerdict.badVersion);
      expect(decide(p(me, ver: 100000)), MemberPolicyVerdict.apply);
    });

    test('D2.4 Gleichstand (ver, ts): kanonische Ordnung entscheidet, beide Reihenfolgen konvergieren', () {
      final a = p(me, ver: 2, ts: 7);
      final b = p(me, ver: 2, ts: 7, blocked: false);
      final winner = MemberPolicy.compare(a, b) > 0 ? a : b;
      final loser = identical(winner, a) ? b : a;
      expect(decide(winner, stored: loser), MemberPolicyVerdict.apply);
      expect(decide(loser, stored: winner), MemberPolicyVerdict.stale);
    });

    test('D2.5 Limit: ab 200 Zeilen im Raum werden neue Ziele abgewiesen, vorhandene aktualisiert', () {
      expect(decide(p(me), count: MemberPolicyLimits.maxPerRoom - 1), MemberPolicyVerdict.apply);
      expect(decide(p(me), count: MemberPolicyLimits.maxPerRoom), MemberPolicyVerdict.limit);
      expect(decide(p(me, ver: 2), stored: p(me), count: MemberPolicyLimits.maxPerRoom), MemberPolicyVerdict.apply);
    });

    test('Reihenfolge der Regeln: Familie vor Absender vor Ziel vor Version vor Limit', () {
      expect(decide(p(mod2), sender: other), MemberPolicyVerdict.notModerator);
      expect(decide(p(mod2), sender: mod, stored: p(mod2, ver: 9)), MemberPolicyVerdict.badTarget);
      expect(decide(p(me, ver: 1), stored: p(me, ver: 9), count: 999), MemberPolicyVerdict.stale);
    });
  });

  group('canSet', () {
    test('nur Moderator, nie für mich selbst, nie für einen Moderator, nie ohne Familie', () {
      final f = fam(my: mod);
      expect(MemberPolicyRules.canSet(f, me, mod), isTrue);
      expect(MemberPolicyRules.canSet(f, mod, mod), isFalse);
      expect(MemberPolicyRules.canSet(f, mod2, mod), isFalse);
      expect(MemberPolicyRules.canSet(f, me, other), isFalse, reason: 'ich bin kein Moderator');
      expect(MemberPolicyRules.canSet(null, me, mod), isFalse);
    });
  });

  group('locksContacts, Wahrheitstafel', () {
    final roles = <String, Family?>{
      'member': fam(),
      'moderator': fam(members: <FamilyMember>[m(mod, Role.moderator), m(me, Role.moderator)]),
      'unbekannt': fam(members: <FamilyMember>[m(mod, Role.moderator), m(me, Role.member, MemberStatus.invited)]),
    };
    for (final k in FamilyKnowledge.values) {
      for (final rec in <String>['blocked', 'allowed', 'keiner']) {
        for (final any in <bool>[true, false]) {
          for (final r in roles.entries) {
            test('${k.name}, Zeile $rec, irgendein blocked $any, Rolle ${r.key}', () {
              final record = rec == 'keiner' ? null : p(me, blocked: rec == 'blocked');
              final expected = switch (k) {
                FamilyKnowledge.confirmedNone => false,
                FamilyKnowledge.unconfirmed => any,
                FamilyKnowledge.known => rec == 'blocked' && r.key != 'moderator',
              };
              final got = MemberPolicyRules.locksContacts(
                knowledge: k,
                family: k == FamilyKnowledge.known ? r.value : null,
                me: me,
                roomRecord: record,
                anyBlockedRecord: any,
              );
              expect(got, expected);
            });
          }
        }
      }
    }

    test('Ziel zunächst unbekannt (deferred), später gespeichert, dann Moderator ⇒ frei, Herabstufung ⇒ wieder gesperrt', () {
      final unknown = fam(members: <FamilyMember>[m(mod, Role.moderator)]);
      expect(decide(p(me), family: unknown), MemberPolicyVerdict.deferred);
      final record = p(me);
      expect(MemberPolicyRules.locksContacts(knowledge: FamilyKnowledge.known, family: fam(), me: me, roomRecord: record, anyBlockedRecord: true), isTrue);
      final promoted = fam(members: <FamilyMember>[m(mod, Role.moderator), m(me, Role.moderator)]);
      expect(MemberPolicyRules.locksContacts(knowledge: FamilyKnowledge.known, family: promoted, me: me, roomRecord: record, anyBlockedRecord: true), isFalse);
      expect(MemberPolicyRules.locksContacts(knowledge: FamilyKnowledge.known, family: fam(), me: me, roomRecord: record, anyBlockedRecord: true), isTrue);
    });

    test('Moderator mit Zeile, Familie unbestätigt ⇒ gesperrt (Restrisiko Kaltstart, D10a)', () {
      expect(MemberPolicyRules.locksContacts(knowledge: FamilyKnowledge.unconfirmed, me: me, roomRecord: null, anyBlockedRecord: true), isTrue);
    });

    test('andere Familie (keine Zeile für den Raum, aber blocked anderswo) ⇒ frei', () {
      expect(MemberPolicyRules.locksContacts(knowledge: FamilyKnowledge.known, family: fam(), me: me, roomRecord: null, anyBlockedRecord: true), isFalse);
    });
  });

  test('Wächter: member_policy*.dart importiert kein SDK und nichts aus data/', () {
    final files = Directory('lib/domain').listSync().whereType<File>().where((f) => f.path.contains('member_policy'));
    expect(files, isNotEmpty);
    for (final f in files) {
      final src = f.readAsStringSync();
      expect(RegExp(r'''import\s+['"](package:(matrix|flutter|sqflite)|\.\./data|package:family_nexus/data)''').hasMatch(src), isFalse, reason: f.path);
    }
  });
}

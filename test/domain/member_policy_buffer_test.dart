import 'dart:io';

import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/member_policy_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

/// #119, K5-2a (E-114): Puffer der nicht entscheidbaren Sperren (D5) und Drosselung der Wiederholung (D10).
void main() {
  const room = '!fam:example.org';
  const me = '@kind:example.org';
  const mod = '@mod:example.org';
  var now = DateTime.utc(2026, 11, 29, 12);

  FamilyMember m(String id, Role r) => FamilyMember(userId: id, displayName: id, role: r);
  Family fam(Iterable<FamilyMember> members) => Family(roomId: room, name: 'F', myUserId: me, members: members.toList());

  MemberPolicy pol(String target, {int ver = 1, int ts = 1000, bool blocked = true}) =>
      MemberPolicy(userId: target, blocked: blocked, version: ver, updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true));

  late MemberPolicyBuffer buf;

  setUp(() {
    now = DateTime.utc(2026, 11, 29, 12);
    buf = MemberPolicyBuffer(clock: () => now);
  });

  group('Puffer', () {
    test('je (Raum, Absender, Ziel) bleibt nur die neueste Fassung; ältere und gleiche ändern nichts', () {
      expect(buf.add(sender: mod, policy: pol(me, ver: 2), roomId: room), isTrue);
      expect(buf.add(sender: mod, policy: pol(me, ver: 1), roomId: room), isTrue);
      expect(buf.add(sender: mod, policy: pol(me, ver: 2), roomId: room), isTrue);
      expect(buf.length, 1);
      expect(buf.entries.single.policy.version, 2);
      buf.add(sender: mod, policy: pol(me, ver: 3), roomId: room);
      expect(buf.entries.single.policy.version, 3);
      buf.add(sender: '@mod2:example.org', policy: pol(me, ver: 1), roomId: room);
      expect(buf.length, 2, reason: 'anderer Absender, eigener Eintrag');
    });

    test('ein Moderator mit 30 Zielen verliert keinen Eintrag', () {
      for (var i = 0; i < 30; i++) {
        buf.add(sender: mod, policy: pol('@u$i:example.org'), roomId: room);
      }
      expect(buf.countFor(room, mod), 30);
      expect(buf.rejected, 0);
    });

    test('Absender-Grenze: der 201. Eintrag verdrängt den ältesten desselben Absenders, fremde bleiben', () {
      buf.add(sender: '@fremd:example.org', policy: pol('@x:example.org'), roomId: room);
      for (var i = 0; i < MemberPolicyLimits.maxPendingPerSender + 1; i++) {
        buf.add(sender: mod, policy: pol('@u$i:example.org'), roomId: room);
      }
      expect(buf.countFor(room, mod), MemberPolicyLimits.maxPendingPerSender);
      expect(buf.countFor(room, '@fremd:example.org'), 1);
      expect(buf.entries.any((e) => e.sender == mod && e.target == '@u0:example.org'), isFalse, reason: 'ältester fiel');
      expect(buf.entries.any((e) => e.sender == mod && e.target == '@u200:example.org'), isTrue);
    });

    test('zwei Spammer füllen die Raumgrenze 400; danach fällt zuerst bei ihnen der älteste Eintrag, nie ein Absender mit wenigen', () {
      buf.add(sender: mod, policy: pol('@echt:example.org'), roomId: room);
      for (var i = 0; i < 200; i++) {
        buf.add(sender: '@s1:example.org', policy: pol('@a$i:example.org'), roomId: room);
        buf.add(sender: '@s2:example.org', policy: pol('@b$i:example.org'), roomId: room);
      }
      expect(buf.length, lessThanOrEqualTo(MemberPolicyLimits.maxPendingPerRoom));
      expect(buf.countFor(room, mod), 1, reason: 'der echte Moderator verliert nichts');
      expect(buf.countFor(room, '@s1:example.org') + buf.countFor(room, '@s2:example.org'), buf.length - 1);
      buf.add(sender: mod, policy: pol('@echt2:example.org'), roomId: room);
      expect(buf.length, lessThanOrEqualTo(MemberPolicyLimits.maxPendingPerRoom));
      expect(buf.countFor(room, mod), 2, reason: 'ein späteres echtes Signal wird aufgenommen');
    });

    test('der 21. Absender wird abgewiesen und gezählt, die ersten 20 bleiben', () {
      for (var i = 0; i < MemberPolicyLimits.maxPendingSenders; i++) {
        expect(buf.add(sender: '@s$i:example.org', policy: pol(me), roomId: room), isTrue);
      }
      expect(buf.add(sender: '@s20:example.org', policy: pol(me), roomId: room), isFalse);
      expect(buf.rejected, 1);
      expect(buf.length, MemberPolicyLimits.maxPendingSenders);
      expect(buf.add(sender: '@s0:example.org', policy: pol(me, ver: 2), roomId: room), isTrue, reason: 'bekannter Absender geht');
    });

    test('Neubewertung ohne Familie ändert nichts, nichts verfällt beliebig lange', () {
      buf.add(sender: mod, policy: pol(me), roomId: room);
      now = now.add(const Duration(days: 30));
      for (var i = 0; i < 10; i++) {
        expect(buf.reevaluate(null), isEmpty);
      }
      expect(buf.length, 1);
      expect(buf.expired, 0);
    });

    test('Familie bekannt, Absender Moderator, Ziel Mitglied ⇒ entscheidbar und entfernt', () {
      buf.add(sender: mod, policy: pol(me), roomId: room);
      final ready = buf.reevaluate(fam(<FamilyMember>[m(mod, Role.moderator), m(me, Role.member)]));
      expect(ready.single.target, me);
      expect(buf.length, 0);
    });

    test('Absender noch nicht in der Liste ⇒ bleibt; sobald die Liste ihn zeigt ⇒ entscheidbar', () {
      buf.add(sender: mod, policy: pol(me), roomId: room);
      expect(buf.reevaluate(fam(<FamilyMember>[m(me, Role.member)])), isEmpty);
      expect(buf.length, 1);
      expect(buf.reevaluate(fam(<FamilyMember>[m(mod, Role.moderator), m(me, Role.member)])), hasLength(1));
    });

    test('endgültig entscheidbare Fälle (Absender Mitglied, anderer Raum) werden geliefert, nicht gehalten', () {
      buf.add(sender: '@mitglied:example.org', policy: pol(me), roomId: room);
      buf.add(sender: mod, policy: pol(me), roomId: '!andere:example.org');
      final ready = buf.reevaluate(fam(<FamilyMember>[m('@mitglied:example.org', Role.member), m(mod, Role.moderator), m(me, Role.member)]));
      expect(ready, hasLength(2));
      expect(buf.length, 0);
    });

    test('Ziel unbekannt: verfällt nach drei Neubewertungen bei bekannter Familie', () {
      buf.add(sender: mod, policy: pol(me), roomId: room);
      final f = fam(<FamilyMember>[m(mod, Role.moderator)]);
      expect(buf.reevaluate(f), isEmpty);
      expect(buf.reevaluate(f), isEmpty);
      expect(buf.length, 1);
      expect(buf.reevaluate(f), isEmpty);
      expect(buf.length, 0);
      expect(buf.expired, 1);
    });

    test('Ziel unbekannt: verfällt nach 10 Minuten (ab Bekanntwerden der Familie, nicht ab Eingang)', () {
      buf.add(sender: mod, policy: pol(me), roomId: room);
      now = now.add(const Duration(hours: 5)); // ohne Familie: nichts
      expect(buf.reevaluate(null), isEmpty);
      final f = fam(<FamilyMember>[m(mod, Role.moderator)]);
      expect(buf.reevaluate(f), isEmpty);
      expect(buf.length, 1, reason: 'Frist beginnt erst jetzt');
      now = now.add(MemberPolicyLimits.pendingExpiry + const Duration(seconds: 1));
      expect(buf.reevaluate(f), isEmpty);
      expect(buf.length, 0);
      expect(buf.expired, 1);
    });

    test('der Ablauf nach Zeit beträgt hartkodiert 10 Minuten (nicht über die Konstante, nur zwei Neubewertungen, damit nicht der Zähler greift)', () {
      final f = fam(<FamilyMember>[m(mod, Role.moderator)]);
      final start = now;
      for (final (offset, remains) in <(Duration, int)>[(const Duration(minutes: 9, seconds: 59), 1), (const Duration(minutes: 10, seconds: 1), 0)]) {
        now = start;
        final b = MemberPolicyBuffer(clock: () => now);
        b.add(sender: mod, policy: pol(me), roomId: room);
        expect(b.reevaluate(f), isEmpty); // Familie wird bekannt, Frist beginnt
        now = start.add(offset);
        expect(b.reevaluate(f), isEmpty);
        expect(b.length, remains, reason: 'nach $offset');
        expect(b.expired, 1 - remains);
      }
    });

    test('Ziel unbekannt, dann trifft die Einladung ein ⇒ entscheidbar (nicht verfallen)', () {
      buf.add(sender: mod, policy: pol(me), roomId: room);
      expect(buf.reevaluate(fam(<FamilyMember>[m(mod, Role.moderator)])), isEmpty);
      expect(buf.reevaluate(fam(<FamilyMember>[m(mod, Role.moderator), m(me, Role.member)])), hasLength(1));
    });

    test('Absender entfernt ⇒ verfällt', () {
      buf.add(sender: mod, policy: pol(me), roomId: room);
      final f = fam(<FamilyMember>[m(me, Role.member)]);
      for (var i = 0; i < MemberPolicyLimits.maxUndecided; i++) {
        buf.reevaluate(f);
      }
      expect(buf.length, 0);
      expect(buf.expired, 1);
    });
  });

  group('Wiederholung', () {
    late MemberPolicyResender r;
    setUp(() => r = MemberPolicyResender(clock: () => now));

    test('mehrere Anlässe in 10 Sekunden ergeben einen Lauf, erst nach 30 Sekunden fällig', () {
      expect(r.due, isFalse);
      r.trigger();
      now = now.add(const Duration(seconds: 5));
      r.trigger();
      now = now.add(const Duration(seconds: 5));
      r.trigger();
      expect(r.due, isFalse);
      now = now.add(const Duration(seconds: 21));
      expect(r.due, isTrue);
      expect(r.plan(<String>[me]), <String>[me]);
      expect(r.pending, isTrue, reason: 'Warteschlange offen');
      r.sent(me);
      expect(r.due, isFalse);
      expect(r.pending, isFalse);
    });

    test('je Ziel höchstens ein Ereignis je Stunde; zweiter Sitzungsstart sendet nichts', () {
      r.plan(<String>[me]);
      r.sent(me);
      now = now.add(const Duration(minutes: 30));
      r.trigger();
      expect(r.plan(<String>[me]), isEmpty);
      now = now.add(const Duration(minutes: 31));
      expect(r.plan(<String>[me]), <String>[me]);
    });

    test('Fehler: das Ziel bleibt vorgemerkt, Lauf bleibt fällig; nach Erfolg kein Doppelsenden', () {
      r.plan(<String>[me, '@zwei:example.org']);
      r.sent(me);
      expect(r.due, isTrue);
      expect(r.plan(<String>[me, '@zwei:example.org']), <String>['@zwei:example.org']);
      r.sent('@zwei:example.org');
      expect(r.due, isFalse);
    });

    test('reset leert Anlass, Warteschlange und Sendezeiten', () {
      r.trigger();
      r.plan(<String>[me]);
      r.sent(me);
      r.reset();
      expect(r.pending, isFalse);
      expect(r.plan(<String>[me]), <String>[me]);
    });

    test('dueAt: ohne Anlass null, sonst Beginn plus Zusammenfassungsfrist', () {
      expect(r.dueAt, isNull);
      r.trigger();
      expect(r.dueAt, now.add(MemberPolicyLimits.resendCoalesce));
    });
  });

  test('Wächter: der Puffer importiert weder SDK noch data/ noch dart:async', () {
    final src = File('lib/domain/member_policy_buffer.dart').readAsStringSync();
    expect(RegExp(r'''import\s+['"](dart:async|dart:io|package:(matrix|flutter|sqflite)|\.\./data)''').hasMatch(src), isFalse);
  });
}

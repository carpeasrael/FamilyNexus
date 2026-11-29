import 'dart:convert';

import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:flutter_test/flutter_test.dart';

/// #119, K5 (E-114): Ereignisformat der Sperre durch Moderatoren, Strenge des Codecs (D1).
void main() {
  const mod = '@mod:example.org';
  final server = DateTime.utc(2026, 11, 29, 12);

  Map<String, Object?> good({Object? v = 1, Object? user = '@kind:example.org', Object? contacts = 'blocked', Object? ver = 3, Object? ts}) =>
      <String, Object?>{'v': v, 'userId': user, 'contacts': contacts, 'ver': ver, 'ts': ts ?? server.millisecondsSinceEpoch};

  MemberPolicy? decode(Map<String, Object?> c, {String sender = mod}) => MemberPolicyCodec.decode(c, sender: sender, serverTime: server);

  test('gültig: Werte, Absender kommt aus dem Ereignis, nicht aus dem Inhalt', () {
    final p = decode(good())!;
    expect(p.userId, '@kind:example.org');
    expect(p.blocked, isTrue);
    expect(p.version, 3);
    expect(p.sender, mod);
    expect(decode(good(contacts: 'allowed'))!.blocked, isFalse);
  });

  test('encode ⇒ decode ist verlustfrei und enthält genau fünf Felder', () {
    final p = MemberPolicy(userId: '@kind:example.org', blocked: true, version: 7, updatedAt: server, sender: mod);
    final c = MemberPolicyCodec.encode(p);
    expect(c.keys.toSet(), <String>{'v', 'userId', 'contacts', 'ver', 'ts'});
    expect(decode(c), p);
  });

  test('encode wirft bei ungültigem Wert', () {
    expect(() => MemberPolicyCodec.encode(MemberPolicy(userId: 'kind', blocked: true, version: 1, updatedAt: server)), throwsStateError);
    expect(() => MemberPolicyCodec.encode(MemberPolicy(userId: '@k:example.org', blocked: true, version: 0, updatedAt: server)), throwsStateError);
  });

  test('jedes Feld fehlt oder hat den falschen Typ', () {
    for (final k in <String>['v', 'userId', 'contacts', 'ver', 'ts']) {
      expect(decode(good()..remove(k)), isNull, reason: 'fehlt $k');
    }
    expect(decode(good(user: 5)), isNull);
    expect(decode(good(contacts: true)), isNull);
    expect(decode(good(ver: '3')), isNull);
    expect(decode(good(ver: 3.5)), isNull);
    expect(decode(good(ts: '1')), isNull);
  });

  test('fremdes Feld ⇒ verworfen', () {
    expect(decode(good()..['extra'] = 1), isNull);
  });

  test('Version v: 0, 2 und „1“ werden verworfen', () {
    expect(decode(good(v: 0)), isNull);
    expect(decode(good(v: 2)), isNull);
    expect(decode(good(v: '1')), isNull);
  });

  test('contacts: unbekannter Wert ⇒ verworfen', () {
    expect(decode(good(contacts: 'maybe')), isNull);
    expect(decode(good(contacts: 'BLOCKED')), isNull);
  });

  test('userId und Absender müssen gültige Matrix-IDs sein', () {
    expect(decode(good(user: 'kind')), isNull);
    expect(decode(good(user: '@Kind:example.org')), isNull);
    expect(decode(good(), sender: 'mod'), isNull);
    expect(decode(good(), sender: ''), isNull);
  });

  test('ver: 0, negativ und über der Höchstversion ⇒ verworfen; Höchstversion gilt', () {
    expect(decode(good(ver: 0)), isNull);
    expect(decode(good(ver: -1)), isNull);
    expect(decode(good(ver: ContactLimits.maxVersion + 1)), isNull);
    expect(decode(good(ver: ContactLimits.maxVersion)), isNotNull);
  });

  test('ts: genau ±2 Tage gelten, darüber verworfen; unsinnig große Werte verworfen', () {
    final edge = ContactLimits.maxSkew.inMilliseconds;
    expect(decode(good(ts: server.millisecondsSinceEpoch + edge)), isNotNull);
    expect(decode(good(ts: server.millisecondsSinceEpoch - edge)), isNotNull);
    expect(decode(good(ts: server.millisecondsSinceEpoch + edge + 1)), isNull);
    expect(decode(good(ts: server.millisecondsSinceEpoch - edge - 1)), isNull);
    expect(decode(good(ts: 9000000000000000)), isNull);
  });

  test('Inhalt über 2 KiB und nicht als JSON darstellbarer Inhalt ⇒ verworfen', () {
    expect(decode(good(user: '@${'a' * 2100}:example.org')), isNull);
    expect(utf8.encode(json.encode(good())).length, lessThan(ContactLimits.maxContentBytes));
    expect(decode(good()..['x'] = Object()), isNull);
  });

  test('fromStored: nur gültige Zeilen', () {
    expect(MemberPolicyCodec.fromStored(userId: '@k:example.org', contacts: 'blocked', version: 1, updatedMs: 1, sender: mod), isNotNull);
    expect(MemberPolicyCodec.fromStored(userId: '@k:example.org', contacts: 'x', version: 1, updatedMs: 1, sender: mod), isNull);
    expect(MemberPolicyCodec.fromStored(userId: 'k', contacts: 'blocked', version: 1, updatedMs: 1, sender: mod), isNull);
    expect(MemberPolicyCodec.fromStored(userId: '@k:example.org', contacts: 'blocked', version: 0, updatedMs: 1, sender: mod), isNull);
  });

  test('Ordnung: (ver, ts, kanonisch); beide Reihenfolgen konvergieren', () {
    MemberPolicy p(int ver, int ts, bool blocked) => MemberPolicy(userId: '@k:example.org', blocked: blocked, version: ver, updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true));
    expect(MemberPolicy.compare(p(2, 1, false), p(1, 9, true)), greaterThan(0));
    expect(MemberPolicy.compare(p(1, 2, false), p(1, 1, true)), greaterThan(0));
    final a = p(1, 1, true);
    final b = p(1, 1, false);
    expect(MemberPolicy.compare(a, b), -MemberPolicy.compare(b, a));
    expect(MemberPolicy.compare(a, b), isNot(0));
    expect(MemberPolicy.compare(a, p(1, 1, true)), 0);
  });

  test('Gleichheit: Instanzen, die sich nur in userId, blocked, version, ts oder sender unterscheiden, sind ungleich; hashCode ist mit == konsistent', () {
    MemberPolicy p({String user = '@k:example.org', bool blocked = true, int ver = 1, int ts = 5, String sender = mod}) =>
        MemberPolicy(userId: user, blocked: blocked, version: ver, updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true), sender: sender);
    expect(p(), p());
    expect(p().hashCode, p().hashCode);
    for (final other in <MemberPolicy>[p(user: '@x:example.org'), p(blocked: false), p(ver: 2), p(ts: 6), p(sender: '@mod2:example.org')]) {
      expect(p() == other, isFalse);
      expect(p().hashCode == other.hashCode, isFalse);
    }
  });
}

import 'dart:async';

import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/domain/book_room.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show EventTypes;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/session_server.dart';

/// #796: Offene Einladungen nach einem Neustart der App. Das SDK speichert Mitgliedsereignisse, lädt sie beim Start aber nicht;
/// der Server schickt eine unveränderte Einladung nicht erneut. Ohne vodozemac, läuft in der CI.
const String _room = '!inv:hs.example';
const ContactPolicy _on = ContactPolicy(enabled: true);

/// Einladungszustand von [from] an [to], wie ihn der Server schickt: ohne `event_id` und Zeit.
/// [rule] `null` lässt `m.room.join_rules` weg, [own] `false` das Mitgliedsereignis des Eingeladenen.
List<Object?> _invite(String from, {String to = 'a', bool direct = true, String? rule = 'invite', bool own = true, Map<String, Object?>? create}) => <Object?>[
      for (final e in <Map<String, Object?>>[
        stateEvent('m.room.create', uid(from), create ?? <String, Object?>{'room_version': '10'}),
        stateEvent('m.room.member', uid(from), <String, Object?>{'membership': 'join', 'displayname': 'Oma $from'}, key: uid(from)),
        stateEvent('m.room.name', uid(from), <String, Object?>{'name': 'Raum'}),
        stateEvent('m.room.encryption', uid(from), <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'}),
        if (rule != null) stateEvent('m.room.join_rules', uid(from), <String, Object?>{'join_rule': rule}),
        if (own) stateEvent('m.room.member', uid(from), <String, Object?>{'membership': 'invite', if (direct) 'is_direct': true}, key: uid(to)),
      ])
        <String, Object?>{...e}
          ..remove('event_id')
          ..remove('origin_server_ts'),
    ];

Map<String, Object?> _inviteSync(List<Object?> state) => syncOf(invite: <String, List<Object?>>{_room: state});

/// Der Server nimmt die Einladung zurück.
Map<String, Object?> _withdrawn() => <String, Object?>{
      'rooms': <String, Object?>{
        'leave': <String, Object?>{
          _room: <String, Object?>{
            'state': <String, Object?>{'events': <Object?>[]},
            'timeline': <String, Object?>{'events': <Object?>[], 'limited': false},
          },
        },
      },
    };

/// B ist nicht mehr in der Familie; es bleiben [left] Mitglieder.
Map<String, Object?> _removedB(int left) => syncOf(
      join: <String, Object?>{
        kSwitchFamily: <String, Object?>{
          'summary': <String, Object?>{'m.joined_member_count': left, 'm.invited_member_count': 0},
          'state': <String, Object?>{'events': <Object?>[]},
          'timeline': <String, Object?>{
            'events': <Object?>[
              stateEvent('m.room.member', uid('a'), <String, Object?>{'membership': 'leave'}, key: uid('b')),
            ],
            'limited': false,
          },
        },
      },
    );

/// Was eine automatische Annahme an den Server schickt: der Vermerk in `m.direct` und der Beitritt.
List<String> _accepts(SessionRig rig) => <String>[
      for (final c in rig.hs.calls)
        if ((c.method == 'PUT' && c.path.contains('m.direct')) || (c.method == 'POST' && c.path.contains('/join'))) '${c.method} ${c.path}',
    ];
bool _joined(SessionRig rig) => _accepts(rig).any((c) => c.startsWith('POST'));

/// A und B (dazu [others], je mit Einzelchat) sind in der Familie; die Einladung von B liegt nur in der Datenbank, weil die Annahme
/// der ersten Sitzung am Server hängt.
Future<SessionRig> _familyWithOpenInvite({List<String> others = const <String>[]}) async {
  final all = <String>['a', 'b', ...others];
  final rig = await SessionRig.open(encryptionAvailable: true);
  rig.hs.members[kSwitchFamily] = all;
  rig.hs.hold('a', 'PUT', 'm.direct');
  await rig.login('a');
  await rig.deliver(
    syncOf(
      join: <String, Object?>{
        kSwitchFamily: joinedRoom(all, rule: 'knock', name: 'Familie'),
        for (final m in others) '!dm$m:hs.example': joinedRoom(<String>['a', m]),
      },
      account: <String, Map<String, Object?>>{
        SdkMatrixGateway.familyAccountData: <String, Object?>{'room_id': kSwitchFamily},
        if (others.isNotEmpty)
          'm.direct': <String, Object?>{
            for (final m in others) uid(m): <String>['!dm$m:hs.example'],
          },
      },
    ),
    () => rig.g.debugParticipantsLoaded && rig.g.threads.length == others.length + 1,
    'die Familie',
  );
  await rig.deliver(_inviteSync(_invite('b')), () => rig.knows(_room), 'die Einladung');
  await settle();
  expect(_joined(rig), isFalse, reason: 'Vorbedingung: noch nicht beigetreten');
  return rig;
}

/// Neustart; ab hier zählen nur noch Anfragen der neuen Sitzung. [before] läuft vor `restore()`.
Future<SdkMatrixGateway> _restart(SessionRig rig, {bool cashBooks = false, void Function(SdkMatrixGateway g)? before}) => rig.restart(
      encryptionAvailable: true,
      cashBooks: cashBooks,
      before: (g) {
        rig.hs.dropHolds();
        rig.hs.calls.clear();
        before?.call(g);
      },
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    TimeZones.ensureInitialized();
  });

  Future<SessionRig> withInvite(List<Object?> state, bool Function(SdkMatrixGateway g) seen, {ContactPolicy policy = ContactPolicy.off}) async {
    final rig = await SessionRig.open(encryptionAvailable: true);
    await rig.login('a');
    rig.g.setContactPolicy(policy);
    await rig.deliver(_inviteSync(state), () => seen(rig.g), 'die Einladung');
    return rig;
  }

  void answer(SessionRig rig, SdkMatrixGateway g, [Map<String, Object?> update = const <String, Object?>{}]) =>
      rig.hs.push(g.sdkClient!.accessToken!, <String, Object?>{...update});

  group('Offene Einladungen sind nach dem Neustart wieder da', () {
    for (final direct in <bool>[true, false]) {
      test(direct ? 'Kontaktanfrage' : 'Gruppeneinladung', () async {
        final rig = await withInvite(_invite('x', direct: direct), (g) => g.contactRequests.isNotEmpty, policy: _on);
        final next = await _restart(rig);
        next.setContactPolicy(_on);
        answer(rig, next);
        await until(() => next.contactRequests.isNotEmpty, 'die Anfrage');
        expect(
          next.contactRequests.map((r) => (r.roomId, r.fromUserId, r.fromName, r.isGroup)),
          <(String, String, String, bool)>[(_room, uid('x'), 'Oma x · hs.example', !direct)],
        );
      });
    }

    test('Familieneinladung mit Name und Kennung des Einladenden', () async {
      final rig = await withInvite(_invite('x', direct: false, rule: 'knock'), (g) => g.invitations.isNotEmpty);
      final next = await _restart(rig);
      expect(next.invitations.map((i) => (i.roomId, i.inviterId, i.inviterName)), <(String, String, String)>[(_room, uid('x'), 'Oma x')]);
    });

    test('Einzelchat-Einladung ohne join_rule wird nicht zur Familieneinladung', () async {
      final rig = await withInvite(_invite('x', rule: null), (g) => g.sdkClient!.getRoomById(_room) != null);
      expect(rig.g.invitations, isEmpty);
      final next = await _restart(rig);
      expect(next.sdkClient!.getRoomById(_room), isNotNull);
      expect(next.invitations, isEmpty);
    });

    test('Kassenbuch-Einladung', () async {
      final rig = await SessionRig.open(encryptionAvailable: true, cashBooks: true);
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      await rig.login('a');
      await rig.deliver(familySync(), () => rig.g.debugParticipantsLoaded, 'die Familie');
      await rig.deliver(
        _inviteSync(_invite('b', direct: false, create: BookRoomMarker.cashCreationContent(kSwitchFamily))),
        () => rig.g.bookInvitations.isNotEmpty,
        'die Buch-Einladung',
      );
      final next = await _restart(rig, cashBooks: true);
      await until(() => next.debugParticipantsLoaded, 'die Mitglieder');
      await until(() => next.bookInvitations.isNotEmpty, 'die Buch-Einladung nach dem Neustart');
      expect(next.bookInvitations.map((b) => (b.roomId, b.inviterId)), <(String, String)>[(_room, uid('b'))]);
      expect(next.invitations, isEmpty);
    });

    test('Mehrere offene Einladungen, auch nach dem zweiten Neustart', () async {
      final rig = await SessionRig.open(encryptionAvailable: true);
      await rig.login('a');
      rig.g.setContactPolicy(_on);
      await rig.deliver(
        syncOf(
          invite: <String, List<Object?>>{
            '!eins:hs.example': _invite('x'),
            '!zwei:hs.example': _invite('y'),
            '!drei:hs.example': _invite('z', direct: false),
            '!familie:hs.example': _invite('w', direct: false, rule: 'knock'),
          },
        ),
        () => rig.g.contactRequests.length == 3 && rig.g.invitations.isNotEmpty,
        'die Einladungen',
      );
      final first = await _restart(rig);
      expect(first.invitations.map((i) => i.inviterId), <String>[uid('w')]);
      await first.close();
      final next = await _restart(rig);
      next.setContactPolicy(_on);
      answer(rig, next);
      await until(() => next.contactRequests.length == 3, 'die Anfragen');
      expect(
        <String, String>{for (final r in next.contactRequests) r.roomId: r.fromUserId},
        <String, String>{'!eins:hs.example': uid('x'), '!zwei:hs.example': uid('y'), '!drei:hs.example': uid('z')},
      );
      expect(next.invitations.map((i) => i.inviterId), <String>[uid('w')]);
    });

    test('Nach einem Wechsel der Person kommt die zweite aus der Datenbank', () async {
      final rig = await withInvite(_invite('x'), (g) => g.contactRequests.isNotEmpty, policy: _on);
      await rig.deliver(_inviteSync(_invite('y')), () => rig.g.contactRequests.single.fromUserId == uid('y'), 'die zweite Einladung');
      final next = await _restart(rig);
      next.setContactPolicy(_on);
      answer(rig, next);
      await until(() => next.contactRequests.isNotEmpty, 'die Anfrage');
      expect(next.contactRequests.single.fromUserId, uid('y'));
    });

    test('Ein Server ohne eigenes Mitgliedsereignis: die Familieneinladung bleibt sichtbar', () async {
      final rig = await withInvite(_invite('x', direct: false, rule: 'knock', own: false), (g) => g.invitations.isNotEmpty);
      final next = await _restart(rig);
      expect(next.invitations.map((i) => i.roomId), <String>[_room]);
    });
  });

  group('Laden aus der Datenbank', () {
    test('Lesefehler: vorerst verborgen, der Abgleich läuft weiter, nach der leeren ersten Antwort richtig', () async {
      final rig = await withInvite(_invite('x', direct: false, rule: 'knock'), (g) => g.invitations.isNotEmpty);
      final next = await _restart(rig, before: (g) => g.debugReadInviteMember = (user, room) async => throw StateError('Datenbank'));
      expect(next.invitations, isEmpty);
      next.debugReadInviteMember = null;
      answer(rig, next);
      await until(() => next.invitations.isNotEmpty, 'die Einladung');
      expect(next.invitations.single.inviterId, uid('x'));
    });

    test('Ein altes Mitgliedsereignis (leave) gilt nicht als Einladung', () async {
      final rig = await withInvite(_invite('x'), (g) => g.contactRequests.isNotEmpty, policy: _on);
      final next = await _restart(
        rig,
        before: (g) => g.debugReadInviteMember = (user, room) async {
          final member = await room.client.database.getUser(user, room);
          if (user == uid('a')) member!.content['membership'] = 'leave';
          return member;
        },
      );
      next.setContactPolicy(_on);
      answer(rig, next);
      await settle();
      expect(next.sdkClient!.getRoomById(_room)!.getState(EventTypes.RoomMember, uid('a')), isNull);
      expect(next.contactRequests, isEmpty);
      expect(next.invitations, isEmpty);
    });

    /// Startet neu und hält das Lesen der Mitglieder an, bis das Gate öffnet.
    Future<(SdkMatrixGateway, Completer<void>, Future<void>)> restartHeld(SessionRig rig) async {
      final gate = Completer<void>();
      var reading = false;
      late SdkMatrixGateway next;
      final restarted = _restart(
        rig,
        before: (g) {
          next = g;
          g.debugReadInviteMember = (user, room) async {
            reading = true;
            final member = await room.client.database.getUser(user, room);
            await gate.future;
            return member;
          };
        },
      );
      await until(() => reading, 'das Lesen');
      return (next, gate, restarted);
    }

    test('Ein Ereignis aus dem Sync gewinnt gegen das gelesene', () async {
      final rig = await withInvite(_invite('x', direct: false, rule: 'knock'), (g) => g.invitations.isNotEmpty);
      final (next, gate, restarted) = await restartHeld(rig);
      answer(rig, next, _inviteSync(_invite('y', direct: false, rule: 'knock')));
      await until(() => next.sdkClient!.getRoomById(_room)!.getState(EventTypes.RoomMember, uid('a')) != null, 'der Sync');
      gate.complete();
      await restarted;
      await settle();
      expect(next.invitations.map((i) => i.inviterId), <String>[uid('y')]);
    });

    test('Schließen während des Lesens: der Abgleich endet still', () async {
      final rig = await _familyWithOpenInvite();
      final (next, gate, restarted) = await restartHeld(rig);
      var notified = 0;
      next.addListener(() => notified++);
      final room = next.sdkClient!.getRoomById(_room)!;
      final closed = next.close();
      await settle();
      final before = notified;
      gate.complete();
      await closed;
      await restarted;
      await settle();
      expect(notified, before, reason: 'keine Meldung mehr nach dem Schließen');
      expect(room.getState(EventTypes.RoomMember, uid('a')), isNull);
      expect(next.family, isNull);
      expect(_accepts(rig), isEmpty);
    });

    test('Kontowechsel während des Lesens: nichts vom alten Konto beim neuen', () async {
      final rig = await withInvite(_invite('x', direct: false, rule: 'knock'), (g) => g.invitations.isNotEmpty);
      final (next, gate, restarted) = await restartHeld(rig);
      await next.logout();
      expect(next.invitations, isEmpty);
      final login = next.login(server: switchServer, username: 'b', password: 'geheim123');
      await settle();
      gate.complete();
      await login;
      await restarted;
      await until(() => next.userId == uid('b') && next.initialSyncDone, 'die Anmeldung von B');
      await settle();
      expect(next.invitations, isEmpty);
      expect(next.sdkClient!.getRoomById(_room), isNull);
    });
  });

  group('Keine automatische Annahme vor der ersten Antwort des Servers', () {
    for (final ms in <int>[0, 30, 160, 320]) {
      test('Familienmitglied, Kontakte aus: nichts vor der Antwort, Annahme nach leerer Antwort ($ms ms nach dem Start)', () async {
        final rig = await _familyWithOpenInvite();
        final next = await _restart(rig);
        await settle(Duration(milliseconds: ms));
        expect(_accepts(rig), isEmpty);
        answer(rig, next);
        await until(() => _joined(rig), 'der Beitritt');
      });
    }

    test('Eigener Kontakt ohne Familie: nichts vor der Antwort, danach Annahme', () async {
      final rig = await withInvite(_invite('x'), (g) => g.sdkClient!.getRoomById(_room) != null);
      final next = await _restart(rig);
      next.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{uid('x'): ContactState.accepted}));
      await settle();
      expect(_accepts(rig), isEmpty);
      answer(rig, next);
      await until(() => _joined(rig), 'der Beitritt');
    });

    test('Eigener Kontakt mit Familie: nichts vor der Antwort, danach Annahme', () async {
      final rig = await SessionRig.open(encryptionAvailable: true);
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      await rig.login('a');
      await rig.deliver(familySync(), () => rig.g.debugParticipantsLoaded, 'die Familie');
      await rig.deliver(_inviteSync(_invite('x')), () => rig.knows(_room), 'die Einladung');
      final next = await _restart(rig);
      next.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{uid('x'): ContactState.accepted}));
      await until(() => next.debugParticipantsLoaded, 'die Mitglieder');
      await settle();
      expect(_accepts(rig), isEmpty);
      answer(rig, next);
      await until(() => _joined(rig), 'der Beitritt');
    });

    test('Nur die erste Antwort löst den Abgleich aus, weitere leere nicht (#150)', () async {
      final rig = await withInvite(_invite('x', direct: false, rule: 'knock'), (g) => g.invitations.isNotEmpty);
      final next = await _restart(rig);
      await settle();
      var refreshes = 0;
      next.debugBeforeRefresh = () async => refreshes++;
      answer(rig, next);
      await until(() => refreshes > 0, 'der Abgleich nach der ersten Antwort');
      await settle();
      final before = refreshes;
      for (var i = 0; i < 3; i++) {
        final syncs = rig.hs.by('a', 'GET', '/sync').length;
        answer(rig, next);
        await until(() => rig.hs.by('a', 'GET', '/sync').length > syncs, 'der nächste Sync');
      }
      await settle();
      expect(refreshes, before);
    });

    test('Nachgeladener Verlauf ist keine Antwort: /messages vor /sync löst nichts aus', () async {
      final rig = await SessionRig.open(encryptionAvailable: true);
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      rig.hs.hold('a', 'PUT', 'm.direct');
      await rig.login('a');
      final sync = familySync();
      final family = ((sync['rooms']! as Map<String, Object?>)['join']! as Map<String, Object?>)[kSwitchFamily]! as Map<String, Object?>;
      family['timeline'] = <String, Object?>{'events': <Object?>[], 'limited': true, 'prev_batch': 'p1'};
      await rig.deliver(sync, () => rig.g.debugParticipantsLoaded, 'die Familie');
      await rig.deliver(_inviteSync(_invite('b')), () => rig.knows(_room), 'die Einladung');
      await settle();
      rig.hs.history = <String, Object?>{
        'start': 'p1',
        'end': 'p0',
        'chunk': <Object?>[
          <String, Object?>{
            'type': 'm.room.message',
            'sender': uid('b'),
            'content': <String, Object?>{'msgtype': 'm.text', 'body': 'alt'},
            'event_id': r'$alt1',
            'origin_server_ts': 1690000000000,
            'room_id': kSwitchFamily,
          },
        ],
      };
      final next = await _restart(rig);
      await until(() => rig.hs.by('a', 'GET', '/messages').isNotEmpty, 'der Verlauf');
      await settle(const Duration(milliseconds: 600));
      expect(next.debugParticipantsLoaded, isTrue);
      expect(_accepts(rig), isEmpty);
    });

    for (final removed in <bool>[true, false]) {
      test('Erste Antwort: ${removed ? 'Mitglied entfernt' : 'Einladung zurückgezogen'} ⇒ kein Beitritt', () async {
        final rig = await _familyWithOpenInvite();
        final next = await _restart(rig);
        await until(() => next.debugParticipantsLoaded, 'die Mitglieder');
        if (removed) rig.hs.members[kSwitchFamily] = <String>['a'];
        answer(rig, next, removed ? _removedB(1) : _withdrawn());
        await settle(const Duration(milliseconds: 800));
        expect(_accepts(rig), isEmpty);
      });
    }

    test('Die erste Antwort entfernt das Mitglied, während der erste Abgleich läuft ⇒ kein Beitritt', () async {
      final others = <String>['c', 'd', 'e', 'f', 'g', 'h'];
      final rig = await _familyWithOpenInvite(others: others);
      var pushed = false;
      final next = await _restart(
        rig,
        // Die Familie ist schon gebaut, die Einzelchats werden gerade geöffnet.
        before: (g) => g.debugAfterFamilyBuilt = () async {
          if (pushed) return;
          pushed = true;
          rig.hs.members[kSwitchFamily] = <String>['a', ...others];
          rig.hs.push(g.sdkClient!.accessToken!, _removedB(others.length + 1));
          await until(() => g.debugServerAnswered, 'die Antwort');
        },
      );
      await settle(const Duration(milliseconds: 800));
      expect(pushed, isTrue);
      expect(next.family?.member(uid('b')), isNull);
      expect(_accepts(rig), isEmpty);
    });
  });
}

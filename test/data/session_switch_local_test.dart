// Kontowechsel am selben Gerät (#757, E-119), zweiter Teil: Schutzstellen, die nur auf dem Gerät des neuen Kontos (B) zu sehen
// sind, also ohne eine Anfrage in seinem Namen. Der erste Teil steht in `session_switch_test.dart`.
import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vodozemac/vodozemac.dart' as vod;

import '../support/session_server.dart';

final String _x = uid('x');
const String _group = '!grp:hs.example';
const String _dm = '!dm:hs.example';
final String _vodLib = Platform.environment['FN_VOD_LIB'] ?? '/tmp/vod-target/release/';
final bool _vodAvailable = Directory(_vodLib).existsSync() &&
    Directory(_vodLib).listSync().any((f) => f.path.contains('vodozemac_bindings_dart'));

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    TimeZones.ensureInitialized();
    if (_vodAvailable) await vod.init(libraryPath: _vodLib);
  });

  group('Wirkung nur auf dem Gerät (#757)', skip: _vodAvailable ? false : 'vodozemac-Bibliothek fehlt', () {
    test('A verlässt eine Gruppe, die auch B hat: die von B bleibt sichtbar', () async {
      final rig = await SessionRig.open();
      Map<String, Object?> groupSync() => syncOf(join: <String, Object?>{_group: joinedRoom(<String>['x', 'a', 'b'], rule: 'invite', history: 'invited')});
      const policy = ContactPolicy(enabled: true, groups: <String>{_group});
      bool shown() => rig.g.threads.any((t) => t.id == _group);
      await rig.login('a');
      rig.g.setContactPolicy(policy);
      await rig.deliver(groupSync(), shown, 'die Gruppe von A');
      final gate = rig.hs.hold('a', 'POST', '/leave');
      final run = Running(() => rig.g.leaveConversation(_group));
      await until(() => rig.hs.by('a', 'POST', '/leave').isNotEmpty, '/leave');
      await rig.g.logout();
      await rig.login('b');
      rig.g.setContactPolicy(policy);
      await rig.deliver(groupSync(), shown, 'die Gruppe von B');
      gate.complete();
      await run.finished;
      rig.hs.push(rig.token, privateSync('b'));
      await settle(const Duration(seconds: 1));
      expect(shown(), isTrue, reason: 'Wirkung auf B');
      expect(run.error, isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed));
    });

    test('A legt einen Kontakt-Chat mit B an, B nimmt ihn an: er bleibt bei B sichtbar', () async {
      final rig = await SessionRig.open();
      rig.hs.created['a'] = _dm;
      await rig.login('a');
      rig.g.debugDevicesOf = (_) => <bool>[true];
      rig.g.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{uid('b'): ContactState.outgoing}));
      await settle();
      final run = Running(() => rig.g.startContactChat(uid('b')));
      await until(() => rig.hs.by('a', 'POST', '/createRoom').isNotEmpty, 'createRoom');
      await settle(const Duration(milliseconds: 100));
      // Der Raum ist angelegt und im Sync von A, `startDirectChat` wartet noch auf `m.direct`.
      final gate = rig.hs.hold('a', 'PUT', '/account_data/m.direct');
      rig.hs.push(rig.token, syncOf(join: <String, Object?>{_dm: joinedRoom(<String>['a', 'b'], rule: 'invite')}));
      await until(() => run.done || rig.hs.by('a', 'PUT', 'm.direct').isNotEmpty, 'm.direct');
      expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten: ${run.error}');
      await rig.g.logout();
      await rig.login('b');
      rig.g.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{uid('a'): ContactState.accepted}));
      bool shown() => rig.g.threads.any((t) => t.id == _dm);
      await rig.deliver(
        syncOf(
          join: <String, Object?>{
            _dm: <String, Object?>{
              ...joinedRoom(<String>['a', 'b'], rule: 'invite'),
              'summary': <String, Object?>{'m.joined_member_count': 2, 'm.invited_member_count': 0, 'm.heroes': <String>[uid('a')]},
            },
          },
          account: <String, Map<String, Object?>>{'m.direct': <String, Object?>{uid('a'): <String>[_dm]}},
        ),
        shown,
        'das Gespräch bei B',
      );
      gate.complete();
      await until(() => run.done, 'das Ende', timeout: const Duration(seconds: 12));
      rig.hs.push(rig.token, privateSync('b'));
      await settle(const Duration(seconds: 1));
      expect(shown(), isTrue, reason: 'Wirkung auf B');
      expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
      expect(run.error, isA<GatewayException>());
    });

    test('Einladung angenommen, Regel ist knock, Antwort nach dem Wechsel: die Beitrittsanfrage von B bleibt', () async {
      final rig = await SessionRig.open();
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      rig.hs.state['$kSwitchFamily|m.room.join_rules'] = <String, Object?>{'join_rule': 'knock'};
      await rig.login('a');
      await rig.deliver(
        syncOf(invite: <String, List<Object?>>{kSwitchFamily: roomState(<String>['x'], rule: 'knock', invited: uid('a'), name: 'Familie')}),
        () => rig.g.invitations.isNotEmpty,
        'die Einladung',
      );
      final gate = rig.hs.hold('a', 'GET', '/state/m.room.join_rules');
      final run = Running(() => rig.g.acceptInvitation(kSwitchFamily));
      await until(() => rig.hs.by('a', 'POST', '/join').isNotEmpty, '/join');
      rig.hs.push(rig.token, familySync());
      await until(() => rig.hs.by('a', 'GET', '/state/m.room.join_rules').isNotEmpty, 'die Abfrage der Regel');
      await rig.g.logout();
      await rig.login('b');
      await rig.deliver(
        syncOf(account: <String, Map<String, Object?>>{
          SdkMatrixGateway.joinRequestAccountData: <String, Object?>{'room_id': '!y:hs.example', 'ts': DateTime.now().toUtc().millisecondsSinceEpoch - 60000},
        }),
        () => rig.g.joinRequestPending,
        'die Anfrage von B',
      );
      gate.complete();
      await run.finished;
      await settle();
      expect(rig.g.joinRequestPending, isTrue);
      expect(rig.hs.by('b', 'PUT', '/account_data/'), isEmpty);
      expect(run.error, isA<GatewayException>());
    });

    test('A bestätigt eine Beitrittsanfrage per Link: B verbraucht und meldet nichts', () async {
      final rig = await SessionRig.open();
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      await rig.login('a');
      await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von A');
      await rig.g.createInviteLink();
      final nonce = (json.decode(rig.hs.by('a', 'PUT', 'familynexus.invites').last.body) as Map).keys.first as String;
      await rig.deliver(
        syncOf(join: <String, Object?>{
          kSwitchFamily: <String, Object?>{
            'state': <String, Object?>{
              'events': <Object?>[
                stateEvent('m.room.member', _x, <String, Object?>{'membership': 'knock', 'reason': '${SdkMatrixGateway.knockReasonPrefix}$nonce'}, key: _x),
              ],
            },
          },
        }),
        () => rig.g.family!.members.any((m) => m.userId == _x && m.request == RequestCheck.valid),
        'die Anfrage',
      );
      final run = Running(() => rig.g.approveRequest(_x));
      await until(() => rig.hs.by('a', 'POST', '/invite').isNotEmpty, '/invite');
      final sent = rig.hs.by('a', 'PUT', '/send/').length;
      final gate = rig.hs.hold('a', 'PUT', '/send/');
      // Das SDK wartet auf die Einladung im Sync; danach sendet A den Vermerk „verbraucht“, der hängt.
      rig.hs.push(
        rig.token,
        syncOf(join: <String, Object?>{
          kSwitchFamily: <String, Object?>{
            'state': <String, Object?>{
              'events': <Object?>[
                stateEvent('m.room.member', uid('a'), <String, Object?>{'membership': 'invite'}, key: _x),
              ],
            },
          },
        }),
      );
      await until(() => rig.hs.by('a', 'PUT', '/send/').length > sent, 'der Vermerk von A');
      final storedByA = rig.hs.by('a', 'PUT', 'familynexus.invites').length;
      await rig.g.logout();
      await rig.login('b');
      await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von B');
      gate.complete();
      await until(() => run.done, 'das Ende', timeout: const Duration(seconds: 12));
      await settle(const Duration(seconds: 1));
      expect(rig.hs.by('b', 'PUT', '/send/'), isEmpty);
      expect(rig.hs.by('b', 'PUT', 'familynexus.invites'), isEmpty);
      expect(rig.hs.by('a', 'PUT', 'familynexus.invites').length, storedByA);
    });
  });
}

// Jede Sitzung bekommt ihren eigenen Client (#757, E-119): Lebenszyklus und Vorgänge ohne Verschlüsselung. Läuft ohne
// vodozemac, also auch in der CI. Die verschlüsselten Abläufe stehen in `session_switch_test.dart`.
//
// „Absicherung“ im Titel heißt: schon vor #757 grün. Alle anderen Tests waren ohne die Änderung rot.
import 'dart:async';
import 'dart:convert';

import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayException, SessionState;
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show MatrixException;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/session_server.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  void pins(SessionRig rig, String u) => rig.kv.data['identityPins'] = json.encode(<String, Object?>{
        'user_id': uid(u),
        'pins': <String, String>{'@x:hs.example': 'KEY'},
      });

  /// Der Nutzer meldet sich ab, `/logout` hängt; inzwischen beendet der Server die Sitzung.
  Future<(Completer<void>, Running)> hangingLogout(SessionRig rig) async {
    final token = rig.token;
    final gate = rig.hs.hold('a', 'POST', '/logout');
    final logout = Running(rig.g.logout);
    await until(() => rig.hs.by('a', 'POST', '/logout').isNotEmpty, '/logout');
    rig.hs.reject(token);
    await until(() => rig.g.session == SessionState.loggedOut, 'das Ende der Sitzung');
    return (gate, logout);
  }

  group('Ein Client je Sitzung (#757)', () {
    for (final (name, end) in <(String, Future<void> Function(SessionRig))>[
      ('Abmelden', (r) => r.g.logout()),
      ('Ende durch den Server', (r) => r.endByServer()),
      ('Kontolöschung', (r) async {
        r.hs.reject(r.token);
        expect(await r.g.checkAccountDeleted(), isTrue);
      }),
    ]) {
      test('nach $name ist der Client der nächsten Anmeldung ein anderer, die alte Sitzung bleibt ohne Token', () async {
        final rig = await SessionRig.open();
        await rig.login('a');
        final old = rig.g.sdkClient!;
        await end(rig);
        await rig.login('b');
        expect(rig.g.sdkClient, isNot(same(old)));
        expect(old.accessToken, isNull);
        expect(rig.g.userId, uid('b'));
        final next = await rig.restart();
        expect(next.userId, uid('b'), reason: 'die Sitzung von B steht in der Datei');
      });
    }

    test('ohne vorherige Sitzung bleibt es derselbe Client (Absicherung)', () async {
      final rig = await SessionRig.open();
      final first = rig.g.sdkClient;
      expect(first, isNotNull);
      await rig.login('a');
      expect(rig.g.sdkClient, same(first));
      expect(rig.opens, 1);
    });

    test('gleichzeitige Aufrufer öffnen nach dem Abmelden genau eine Datenbank', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      await rig.g.logout();
      final login = Running(() => rig.g.login(server: switchServer, username: 'b', password: 'geheim123'));
      final options = Running(() => rig.g.registrationOptions(switchServer));
      await Future.wait(<Future<void>>[login.finished, options.finished]);
      expect(login.error, isNull);
      expect(rig.opens, 2);
      expect(rig.g.userId, uid('b'));
    });

    test('close() während des Öffnens: kein Client bleibt zurück, eine neue Anmeldung gelingt', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      await rig.g.logout();
      rig.holdOpen = Completer<void>();
      final login = Running(() => rig.g.login(server: switchServer, username: 'b', password: 'geheim123'));
      await until(() => rig.opens == 2, 'das Öffnen');
      await rig.g.close();
      rig.holdOpen!.complete();
      await login.finished;
      expect(login.error, isNotNull);
      expect(rig.g.sdkClient, isNull);
      await rig.login('b');
      expect(rig.g.userId, uid('b'));
    });

    test('der abgemeldete Client lehnt Senden ab, ein spätes Aufräumen lässt die Datei der neuen Sitzung stehen', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      final old = rig.g.sdkClient!;
      await rig.g.logout();
      await rig.login('b');
      final before = rig.hs.sends.length;
      await expectLater(old.sendMessage(kSwitchFamily, 'm.room.message', 'txn', <String, Object?>{'body': 'x'}), throwsA(isA<MatrixException>()));
      expect(rig.hs.sends.length, before);
      await old.clear(); // z. B. ein spätes 401 auf den alten Sync
      expect((await rig.g.sdkClient!.database.getClient('FamilyNexus'))?['user_id'], uid('b'));
      expect(rig.g.session, SessionState.ready);
    });

    for (final fails in <bool>[false, true]) {
      test('Reste, die A nach dem Abmelden noch schreibt, findet B nicht vor${fails ? ', auch wenn das Öffnen einmal scheitert' : ''}', () async {
        final rig = await SessionRig.open();
        await rig.login('a');
        final old = rig.g.sdkClient!;
        await rig.g.logout();
        await old.database.storeAccountData('rest.von.a', <String, Object?>{'text': 'GEHEIM'});
        if (fails) {
          rig.openError = StateError('gesperrt');
          await expectLater(rig.g.login(server: switchServer, username: 'b', password: 'geheim123'), throwsA(isA<GatewayException>()));
        }
        await rig.login('b');
        expect((await rig.g.sdkClient!.database.getAccountData()).keys, isNot(contains('rest.von.a')));
      });
    }
  });

  group('Hängendes Abmelden (#757, #142, E-26)', () {
    test('die Antwort auf /logout nach der Anmeldung von B lässt dessen Zustand unberührt, die Vermerke von A sind weg', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      pins(rig, 'a');
      final (gate, logout) = await hangingLogout(rig);
      await rig.login('b');
      expect(rig.kv.data, isNot(contains('identityPins')), reason: 'schon vor der Antwort auf /logout');
      gate.complete();
      await logout.finished;
      await settle();
      expect(rig.g.userId, uid('b'));
      expect(rig.g.session, SessionState.ready);
      expect(rig.g.initialSyncDone, isTrue);
      expect(rig.kv.data['accountProvider'], contains('@b:'));
    });

    test('dasselbe Konto meldet sich neu an, bevor /logout antwortet: Vermerke weg, Sitzung bleibt', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      pins(rig, 'a');
      final (gate, logout) = await hangingLogout(rig);
      await rig.login('a');
      expect(rig.kv.data, isNot(contains('identityPins')));
      gate.complete();
      await logout.finished;
      await settle();
      expect(rig.g.initialSyncDone, isTrue);
      expect(rig.kv.data, contains('accountProvider'));
    });

    test('nach einem Ende durch den Server bleiben die Vermerke, auch nach einem früheren Abmelden ohne Sitzung (Absicherung)', () async {
      final rig = await SessionRig.open();
      await rig.g.logout();
      await rig.login('a');
      pins(rig, 'a');
      await rig.endByServer();
      await rig.login('a');
      expect(rig.kv.data, contains('identityPins'));
    });

    test('Abmelden, Server prüfen, anmelden: gilt die geprüfte Adresse (Absicherung)', () async {
      final rig = await SessionRig.open();
      rig.hs.wellKnownBase = 'https://hs.example';
      await rig.login('a');
      await rig.g.logout();
      final checked = await rig.g.probeServer(switchServer);
      rig.hs.wellKnownBase = 'https://anders.example';
      await rig.login('b');
      expect(rig.g.sdkClient!.homeserver!.host, checked.url.host);
    });

    test('ein Abgleich, der über das Abmelden hinweg läuft, verwirft die danach geprüfte Adresse nicht', () async {
      final rig = await SessionRig.open();
      rig.hs.wellKnownBase = 'https://hs.example';
      await rig.login('a');
      await settle();
      final gate = Completer<void>();
      var stopped = false;
      rig.g.debugBeforeRefresh = () {
        stopped = true;
        return gate.future;
      };
      rig.g.retrySync().ignore();
      await until(() => stopped, 'der Abgleich');
      await rig.g.logout();
      final checked = await rig.g.probeServer(switchServer);
      rig.hs.wellKnownBase = 'https://anders.example';
      rig.g.debugBeforeRefresh = null;
      gate.complete();
      await settle();
      await rig.login('b');
      expect(rig.g.sdkClient!.homeserver!.host, checked.url.host);
    });

    test('auch die Antwort auf /logout zwischen Serverprüfung und Anmeldung verwirft sie nicht', () async {
      final rig = await SessionRig.open();
      rig.hs.wellKnownBase = 'https://hs.example';
      await rig.login('a');
      final (gate, logout) = await hangingLogout(rig);
      final checked = await rig.g.probeServer(switchServer);
      rig.hs.wellKnownBase = 'https://anders.example';
      gate.complete();
      await logout.finished;
      await rig.login('b');
      expect(rig.g.sdkClient!.homeserver!.host, checked.url.host);
    });
  });

  group('Vorgänge von A wirken nicht auf B (#757)', () {
    Map<String, Object?> request(String roomId) => syncOf(account: <String, Map<String, Object?>>{
          SdkMatrixGateway.joinRequestAccountData: <String, Object?>{
            'room_id': roomId,
            'ts': DateTime.now().toUtc().millisecondsSinceEpoch - 60000,
          },
        });

    test('A zieht seine Beitrittsanfrage zurück: die Anfrage von B bleibt', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      await rig.deliver(request('!x:hs.example'), () => rig.g.joinRequestPending, 'die Anfrage von A');
      final gate = rig.hs.hold('a', 'POST', '/leave');
      final run = Running(rig.g.cancelJoinRequest);
      await until(() => rig.hs.by('a', 'POST', '/leave').isNotEmpty, '/leave');
      await rig.g.logout();
      await rig.login('b');
      await rig.deliver(request('!y:hs.example'), () => rig.g.joinRequestPending, 'die Anfrage von B');
      gate.complete();
      await run.finished;
      await settle();
      expect(rig.g.joinRequestPending, isTrue);
      expect(rig.hs.by('b', 'PUT', SdkMatrixGateway.joinRequestAccountData), isEmpty);
    });

    test('A klopft an: B zeigt keine fremde Anfrage', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      final gate = rig.hs.hold('a', 'POST', '/knock/');
      final run = Running(() => rig.g.requestToJoinByCode('!ziel:hs.example'));
      await until(() => rig.hs.by('a', 'POST', '/knock/').isNotEmpty, '/knock');
      await rig.g.logout();
      await rig.login('b');
      gate.complete();
      await run.finished;
      await settle();
      expect(rig.g.joinRequestPending, isFalse);
      expect(rig.hs.by('b', 'PUT', SdkMatrixGateway.joinRequestAccountData), isEmpty);
    });

    test('A erstellt einen Einladungslink: B vermerkt ihn nicht in der gemeinsamen Familie', () async {
      final rig = await SessionRig.open(encryptionAvailable: true);
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      await rig.login('a');
      await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von A');
      final gate = rig.hs.hold('a', 'PUT', 'familynexus.invites');
      final run = Running(rig.g.createInviteLink);
      await until(() => rig.hs.by('a', 'PUT', 'familynexus.invites').isNotEmpty, 'der Vermerk von A');
      await rig.g.logout();
      await rig.login('b');
      await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von B');
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, isA<GatewayException>());
      expect(rig.hs.by('b', 'PUT', '/send/'), isEmpty);
    });
  });

  test('Kontoprüfung von A antwortet erst nach der Anmeldung von B: B bleibt angemeldet', () async {
    final rig = await SessionRig.open();
    await rig.login('a');
    final gate = rig.hs.hold('a', 'GET', '/account/whoami');
    final run = Running(rig.g.checkAccountDeleted);
    await until(() => rig.hs.by('a', 'GET', '/account/whoami').isNotEmpty, '/whoami');
    await rig.endByServer();
    await rig.login('b');
    await rig.deliver(privateSync('b'), () => rig.knows(privateOf('b')), 'der private Raum von B');
    gate.complete();
    await run.finished;
    await settle();
    expect(rig.g.session, SessionState.ready);
    expect(rig.g.userId, uid('b'));
    expect(rig.g.initialSyncDone, isTrue);
    expect(rig.kv.data['accountProvider'], contains('@b:'));
  });

  test('die Datenübersicht von A mischt keine Angaben von B', () async {
    final rig = await SessionRig.open();
    rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
    await rig.login('a');
    await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von A');
    final gate = rig.hs.hold('a', 'GET', '/profile/');
    final run = Running(rig.g.dataInventory);
    await until(() => rig.hs.by('a', 'GET', '/profile/').isNotEmpty, '/profile');
    await rig.g.logout();
    await rig.login('b');
    await rig.deliver(privateSync('b'), () => rig.knows(privateOf('b')), 'der private Raum von B');
    gate.complete();
    await run.finished;
    expect(run.error, isA<GatewayException>());
  });
}

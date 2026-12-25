// Buch-Einladungen (Kassenbuch, #311, E-113): Sie erscheinen nie als Familieneinladung und werden von der
// Familienlogik nie angenommen, auch wenn die Einladung kein `m.room.create` enthielt. Läuft gegen einen
// nachgestellten Homeserver (wie join_rejection_test), ohne vodozemac. Die Trennung gilt unabhängig von `CashBookFlags`.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/core/app_log.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/matrix/server_probe.dart';
import 'package:family_nexus/domain/book_room.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:matrix/matrix.dart' show BasicEvent, SyncStatus, SyncStatusUpdate, SyncUpdate;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/memory_stores.dart';

const String _me = '@n2:hs.example';
const String _inviter = '@mod:hs.example';
const String _book = '!buch:hs.example';
const String _family = '!familie:hs.example';
const String _dm = '!dm:hs.example';
const Duration _settle = Duration(milliseconds: 350);

http.StreamedResponse _json(Object body, [int status = 200]) => http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(json.encode(body))),
      status,
      headers: <String, String>{'content-type': 'application/json'},
    );

Map<String, Object?> _create(String room, Map<String, Object?> content) =>
    <String, Object?>{'type': 'm.room.create', 'state_key': '', 'sender': _inviter, 'content': <String, Object?>{'room_version': '10', ...content}};

Map<String, Object?> _member(String membership, {bool direct = false}) => <String, Object?>{
      'type': 'm.room.member',
      'state_key': _me,
      'sender': _inviter,
      'content': <String, Object?>{'membership': membership, if (direct) 'is_direct': true},
    };

/// Einladung wie vom Server: gestrippter Zustand mit oder ohne `m.room.create`.
Map<String, Object?> _invite(String room, {Map<String, Object?>? create, bool direct = false, String? joinRule}) => <String, Object?>{
      'rooms': <String, Object?>{
        'invite': <String, Object?>{
          room: <String, Object?>{
            'invite_state': <String, Object?>{
              'events': <Object?>[
                if (create != null) _create(room, create),
                if (joinRule != null) <String, Object?>{'type': 'm.room.join_rules', 'state_key': '', 'sender': _inviter, 'content': <String, Object?>{'join_rule': joinRule}},
                _member('invite', direct: direct),
              ],
            },
          },
        },
      },
    };

/// Beigetretener Raum mit Verschlüsselung und (optional) Buch-Kennzeichen im Zustand. Zustandsereignisse im Sync
/// brauchen Kennung und Zeit (anders als gestrippte Einladungsereignisse).
Map<String, Object?> _joined(String room, {Map<String, Object?> create = const <String, Object?>{}}) {
  var n = 0;
  Map<String, Object?> full(Map<String, Object?> e) => <String, Object?>{...e, 'event_id': '\$s${n++}', 'origin_server_ts': 1700000000000 + n};
  return <String, Object?>{
    'rooms': <String, Object?>{
      'join': <String, Object?>{
        room: <String, Object?>{
          'state': <String, Object?>{
            'events': <Object?>[
              full(_create(room, create)),
              full(<String, Object?>{
                'type': 'm.room.encryption',
                'state_key': '',
                'sender': _inviter,
                'content': <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'},
              }),
              full(_member('join')),
            ],
          },
        },
      },
    },
  };
}

class _Hs {
  final List<http.BaseRequest> requests = <http.BaseRequest>[];
  final List<(String, String)> bodies = <(String, String)>[];
  void Function(String room)? onJoin;

  /// Hält die Antwort auf `POST …/join`, bis die Zukunft endet (Sync vor der Antwort, #710).
  Completer<void>? holdJoin;

  /// Zahl der beantworteten `POST …/join` (die Antwort ist hinausgegangen).
  int joinAnswered = 0;

  /// Antwort auf `GET /rooms/<id>/state/m.room.join_rules` nach dem Beitritt: Familienräume haben `knock`; `null` = 404 (Abruf scheitert).
  String? joinRuleState = 'knock';
  Completer<void> release = Completer<void>();
  int _syncs = 0;

  Iterable<http.BaseRequest> where(String method, String part) => requests.where((r) => r.method == method && r.url.path.contains(part));

  http.Client get client => MockClient.streaming((req, body) async {
        final text = utf8.decode(await body.expand((e) => e).toList());
        requests.add(req);
        bodies.add((req.url.path, text));
        final path = req.url.path;
        if (path == '/_matrix/client/versions') return _json(<String, Object?>{'versions': <String>['v1.1', 'v1.11']});
        if (path == '/_matrix/client/v3/login') {
          if (req.method == 'POST') return _json(<String, Object?>{'user_id': _me, 'access_token': 'tok', 'device_id': 'DEV1'});
          return _json(<String, Object?>{
            'flows': <Object?>[<String, Object?>{'type': 'm.login.password'}],
          });
        }
        if (path.endsWith('/filter')) return _json(<String, Object?>{'filter_id': '1'});
        if (path == '/_matrix/client/v3/sync') {
          if (_syncs++ > 0) await release.future;
          return _json(<String, Object?>{'next_batch': 's$_syncs'});
        }
        if (req.method == 'GET' && path.contains('/state/m.room.join_rules') && joinRuleState != null) {
          return _json(<String, Object?>{'join_rule': joinRuleState});
        }
        final joinMatch = RegExp(r'/rooms/([^/]+)/join$').firstMatch(path);
        if (joinMatch != null) {
          final room = Uri.decodeComponent(joinMatch.group(1)!);
          await holdJoin?.future;
          onJoin?.call(room);
          joinAnswered++;
          return _json(<String, Object?>{'room_id': room});
        }
        if (req.method == 'PUT' || req.method == 'POST') return _json(<String, Object?>{});
        return _json(<String, Object?>{'errcode': 'M_UNRECOGNIZED', 'error': 'nicht vorhanden'}, 404);
      });
}

Future<(_Hs, SdkMatrixGateway)> _signedIn({Duration roomSyncTimeout = SdkMatrixGateway.roomSyncTimeout}) async {
  final hs = _Hs();
  final dir = await Directory.systemTemp.createTemp('fn_book');
  addTearDown(() => dir.delete(recursive: true));
  final g = SdkMatrixGateway(
    keyStore: MemoryKeyStore(),
    dbDirectory: dir.path,
    probe: ServerProbe(client: hs.client),
    databaseOpener: (path, key) => databaseFactoryFfi.openDatabase(path),
    httpClient: hs.client,
    joinOpTimeout: const Duration(milliseconds: 500),
    joinPollInterval: const Duration(hours: 1),
    roomSyncTimeout: roomSyncTimeout,
  );
  addTearDown(() async {
    if (!hs.release.isCompleted) hs.release.complete();
    await g.close();
  });
  await g.restore();
  await g.login(server: ServerUrl.tryParse('hs.example')!, username: 'n2', password: 'geheim123');
  await Future<void>.delayed(_settle);
  return (hs, g);
}

Future<void> _sync(SdkMatrixGateway g, Map<String, Object?> update) =>
    g.sdkClient!.handleSync(SyncUpdate.fromJson(<String, Object?>{'next_batch': 'x${DateTime.now().microsecondsSinceEpoch}', ...update}));

/// Beitritt aus Sicht des SDK: Sync mit dem Raum und danach „Sync beendet“ (`waitForRoomInSync` wartet auf beides).
Future<void> _syncJoined(SdkMatrixGateway g, Map<String, Object?> update) async {
  await _sync(g, update);
  // `waitForRoomInSync` hört erst nach dem Sync-Ereignis auf den Status: ein sofort gesendeter ginge verloren.
  await Future<void>.delayed(const Duration(milliseconds: 80));
  g.sdkClient!.onSyncStatus.add(const SyncStatusUpdate(SyncStatus.finished));
}

/// Beigetretener Raum ohne Verschlüsselung (wie [_joined], ohne `m.room.encryption`).
Map<String, Object?> _joinedUnencrypted(String room, {Map<String, Object?> create = const <String, Object?>{}}) {
  final u = _joined(room, create: create);
  final state = (((u['rooms']! as Map)['join']! as Map)[room]! as Map)['state']! as Map;
  (state['events']! as List).removeWhere((e) => (e as Map)['type'] == 'm.room.encryption');
  return u;
}

/// Voller Zustand samt Kontodaten, die auf den Raum zeigen (wie nach dem Beitritt zur Familie).
Map<String, Object?> _joinedFamily(String room) => <String, Object?>{
      ..._joined(room),
      'account_data': <String, Object?>{
        'events': <Object?>[
          <String, Object?>{'type': 'de.inneso.familynexus.family', 'content': <String, Object?>{'room_id': room}},
        ],
      },
    };

/// Stellt einen Sync zu und lässt ihn verarbeiten: `onSync`, dann `finished` (ohne feste Wartezeit).
Future<void> _deliverProcessed(SdkMatrixGateway g, Map<String, Object?> update) async {
  await _sync(g, update);
  await pumpEventQueue();
  g.sdkClient!.onSyncStatus.add(const SyncStatusUpdate(SyncStatus.finished));
  await pumpEventQueue();
}

/// Wartet, bis die Bedingung gilt (z. B. eine Anfrage bei der Attrappe eingetroffen ist). Keine Zusicherung über Dauer.
Future<void> _waitUntilRequestArrived(bool Function() arrived, String what) async {
  for (var i = 0; i < 1000 && !arrived(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  expect(arrived(), isTrue, reason: '$what ist bei der Attrappe nicht eingetroffen');
}

/// Ein laufender Aufruf: der Merker [returned] zeigt, ob er zurück ist (nicht die Uhr).
class _Run {
  _Run(Future<Object?> Function() body) {
    finished = body().then<void>((_) => returned = true, onError: (Object e) {
      error = e;
      returned = true;
    });
  }
  bool returned = false;
  Object? error;
  late final Future<void> finished;
}

const Duration _noTimeout = Duration(seconds: 20);
const Duration _shortTimeout = Duration(milliseconds: 400);

void main() {
  setUpAll(sqfliteFfiInit);

  group('Einladungsliste', () {
    test('Familieneinladung erscheint, Buch-Einladung (jeder Wert des Kennzeichens), Einzelchat nicht', () async {
      final (_, g) = await _signedIn();
      await _sync(g, _invite(_family, create: <String, Object?>{}));
      expect(g.invitations.map((i) => i.roomId), <String>[_family], reason: 'Kontrollfall: normale Familieneinladung');
      await _sync(g, _invite(_book, create: BookRoomMarker.cashCreationContent(_family)));
      await _sync(g, _invite('!x:hs.example', create: <String, Object?>{BookRoomMarker.bookKey: 'anderes'}));
      await _sync(g, _invite('!y:hs.example', create: <String, Object?>{BookRoomMarker.bookKey: null}));
      await _sync(g, _invite(_dm, direct: true));
      expect(g.invitations.map((i) => i.roomId), <String>[_family]);
    });

    test('Gruppe eines fremden Clients (join_rule nicht knock) ist keine Familieneinladung (#119, B1); knock und fehlende Angabe schon', () async {
      final (_, g) = await _signedIn();
      await _sync(g, _invite(_family, create: <String, Object?>{}, joinRule: 'knock'));
      await _sync(g, _invite('!gruppe:hs.example', create: <String, Object?>{}, joinRule: 'invite'));
      await _sync(g, _invite('!oeffentlich:hs.example', create: <String, Object?>{}, joinRule: 'public'));
      await _sync(g, _invite('!eingeschraenkt:hs.example', create: <String, Object?>{}, joinRule: 'restricted'));
      await _sync(g, _invite('!ohne:hs.example', create: <String, Object?>{}));
      expect(g.invitations.map((i) => i.roomId).toSet(), <String>{_family, '!ohne:hs.example'});
      await Future<void>.delayed(_settle); // das SDK löst Anzeigenamen im Hintergrund auf, bevor die Datenbank schließt
    });

    test('knock zusammen mit is_direct bleibt ausgeblendet (Einzelchat geht vor)', () async {
      final (_, g) = await _signedIn();
      await _sync(g, _invite(_dm, direct: true, joinRule: 'knock'));
      expect(g.invitations, isEmpty);
    });

    test('Einladung ohne gestrippte Create sieht wie eine Familieneinladung aus (Verfügbarkeitsgrenze, E-113)', () async {
      final (_, g) = await _signedIn();
      await _sync(g, _invite(_book));
      expect(g.invitations.map((i) => i.roomId), <String>[_book]);
    });
  });

  group('acceptInvitation', () {
    test('Raum mit Buch-Kennzeichen: notAllowed, nichts geschrieben, kein Beitritt', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _invite(_book, create: BookRoomMarker.cashCreationContent(_family)));
      final before = hs.requests.length;
      await expectLater(
        g.acceptInvitation(_book),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)),
      );
      expect(hs.requests.length, before, reason: 'weder Familienvermerk noch Beitritt');
      expect(hs.where('POST', '/join'), isEmpty);
    });

    test('Buch-Einladung bei bestehender Familie: ebenfalls notAllowed (die Buch-Prüfung kommt vor alreadyExists), nichts geschrieben', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _joined(_family));
      g.sdkClient!.accountData['de.inneso.familynexus.family'] = BasicEvent(type: 'de.inneso.familynexus.family', content: <String, Object?>{'room_id': _family});
      await _sync(g, _invite(_book, create: BookRoomMarker.cashCreationContent(_family)));
      final before = hs.requests.length;
      await expectLater(
        g.acceptInvitation(_book),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)),
      );
      expect(hs.requests.length, before);
    });

    test('Fail-safe: Einladung ohne Create, nach dem Beitritt zeigt sich das Buch: Raum verlassen, Vermerk zurückgesetzt', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _invite(_book));
      hs.onJoin = (room) => Timer(const Duration(milliseconds: 100), () => unawaited(_syncJoined(g, _joined(room, create: BookRoomMarker.cashCreationContent(_family)))));
      await expectLater(
        g.acceptInvitation(_book),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)),
      );
      expect(hs.where('POST', '/leave'), isNotEmpty, reason: 'Raum verlassen');
      final pointer = hs.bodies.where((b) => b.$1.contains('de.inneso.familynexus.family')).toList();
      expect(pointer, hasLength(2), reason: 'erst gesetzt, dann zurückgesetzt');
      expect((json.decode(pointer.first.$2) as Map)['room_id'], _book);
      expect(json.decode(pointer.last.$2), isEmpty, reason: 'Familienvermerk wie vorher (leer)');
    });

    test('Gruppe (join_rule invite) lässt sich nicht annehmen: notAllowed, nichts geschrieben, kein Beitritt (#119, B1)', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _invite('!gruppe:hs.example', create: <String, Object?>{}, joinRule: 'invite'));
      final before = hs.requests.length;
      await expectLater(
        g.acceptInvitation('!gruppe:hs.example'),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)),
      );
      expect(hs.requests.length, before, reason: 'weder Familienvermerk noch Beitritt');
      expect(hs.where('POST', '/join'), isEmpty);
    });

    test('Einzelchat-Einladung lässt sich nicht als Familie annehmen (#119, B1)', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _invite(_dm, direct: true));
      final before = hs.requests.length;
      await expectLater(g.acceptInvitation(_dm), throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)));
      expect(hs.requests.length, before);
    });

    test('Fail-closed (#119, B1): join_rules fehlte in der Einladung, ist nach dem Beitritt invite: Raum verlassen, Vermerk zurückgesetzt, notAllowed', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _invite('!gruppe:hs.example', create: <String, Object?>{}));
      hs.joinRuleState = 'invite';
      hs.onJoin = (room) => Timer(const Duration(milliseconds: 100), () => unawaited(_syncJoined(g, _joined(room))));
      await expectLater(
        g.acceptInvitation('!gruppe:hs.example'),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)),
      );
      expect(hs.where('POST', '/leave'), isNotEmpty, reason: 'Raum verlassen');
      final pointer = hs.bodies.where((b) => b.$1.contains('de.inneso.familynexus.family')).toList();
      expect(pointer, hasLength(2), reason: 'erst gesetzt, dann zurückgesetzt');
      expect(json.decode(pointer.last.$2), isEmpty, reason: 'Familienvermerk wie vorher (leer)');
    });

    test('Fail-closed (#119, B1): der Abruf des Zustands scheitert (404): ebenfalls Austritt und notAllowed', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _invite(_family, create: <String, Object?>{}));
      hs.joinRuleState = null;
      hs.onJoin = (room) => Timer(const Duration(milliseconds: 100), () => unawaited(_syncJoined(g, _joined(room))));
      await expectLater(
        g.acceptInvitation(_family),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)),
      );
      expect(hs.where('POST', '/leave'), isNotEmpty);
    });

    test('Kontrollfall: dieselbe Abfolge mit einem Familienraum ohne Buch-Kennzeichen nimmt die Einladung an', () async {
      final (hs, g) = await _signedIn();
      await _sync(g, _invite(_family, create: <String, Object?>{}));
      hs.onJoin = (room) => Timer(const Duration(milliseconds: 100), () => unawaited(_syncJoined(g, _joined(room))));
      try {
        await g.acceptInvitation(_family);
      } on GatewayException catch (e) {
        expect(e.error, isNot(GatewayError.notAllowed), reason: 'kein Buch');
      }
      expect(hs.where('POST', '/leave'), isEmpty, reason: 'nicht verlassen');
      final pointer = hs.bodies.where((b) => b.$1.contains('de.inneso.familynexus.family')).toList();
      expect((json.decode(pointer.first.$2) as Map)['room_id'], _family);
    });
  });
  group('acceptInvitation wartet auf den Raum, nicht auf den nächsten Sync (#710)', () {
    setUp(() {
      AppLog.captured.clear();
      AppLog.capture = true;
    });
    tearDown(() => AppLog.capture = false);

    bool warned() => AppLog.captured.any((l) => l.contains('Beitritt noch nicht im Sync'));

    List<(String, String)> pointerWrites(_Hs hs) => hs.bodies.where((b) => b.$1.contains('de.inneso.familynexus.family')).toList();

    Future<(_Hs, SdkMatrixGateway)> invited(Duration timeout, {Map<String, Object?>? create}) async {
      final (hs, g) = await _signedIn(roomSyncTimeout: timeout);
      await _sync(g, _invite(_family, create: create ?? <String, Object?>{}));
      return (hs, g);
    }

    test('AC-008 E1 Sync mit dem Beitritt vor der Antwort: Rückkehr ohne weiteren Sync, keine Warnung, kein Austritt', () async {
      final (hs, g) = await invited(_noTimeout);
      hs.holdJoin = Completer<void>();
      final run = _Run(() => g.acceptInvitation(_family));
      await _waitUntilRequestArrived(() => hs.where('POST', '/join').isNotEmpty, 'POST …/join');
      await _deliverProcessed(g, _joined(_family));
      hs.holdJoin!.complete();
      await run.finished;
      expect(run.error, isNull);
      expect(warned(), isFalse, reason: 'kein Zeitablauf');
      expect(hs.where('POST', '/leave'), isEmpty);
      final pointer = pointerWrites(hs);
      expect(pointer, hasLength(1), reason: 'der Familienvermerk blieb gesetzt');
      expect((json.decode(pointer.single.$2) as Map)['room_id'], _family);
    });

    test('AC-009 E2 Antwort zurück, Sync noch nicht da: nicht zurück; nach dem Sync zurück', () async {
      final (hs, g) = await invited(_noTimeout);
      hs.holdJoin = Completer<void>();
      final run = _Run(() => g.acceptInvitation(_family));
      await _waitUntilRequestArrived(() => hs.where('POST', '/join').isNotEmpty, 'POST …/join');
      hs.holdJoin!.complete();
      await _waitUntilRequestArrived(() => hs.joinAnswered > 0, 'die Antwort auf POST …/join');
      await pumpEventQueue();
      expect(run.returned, isFalse, reason: 'noch kein Sync mit dem Beitritt');
      await _deliverProcessed(g, _joined(_family));
      await run.finished;
      expect(run.error, isNull);
      expect(warned(), isFalse);
    });

    test('AC-010 E3 nur finished zählt: nach onSync und cleaningUp nicht zurück, nach finished zurück', () async {
      final (hs, g) = await invited(_noTimeout);
      hs.holdJoin = Completer<void>();
      final run = _Run(() => g.acceptInvitation(_family));
      await _waitUntilRequestArrived(() => hs.where('POST', '/join').isNotEmpty, 'POST …/join');
      hs.holdJoin!.complete();
      await _waitUntilRequestArrived(() => hs.joinAnswered > 0, 'die Antwort auf POST …/join');
      await pumpEventQueue();
      await _sync(g, _joined(_family));
      await pumpEventQueue();
      g.sdkClient!.onSyncStatus.add(const SyncStatusUpdate(SyncStatus.cleaningUp));
      await pumpEventQueue();
      expect(run.returned, isFalse, reason: 'cleaningUp genügt nicht');
      g.sdkClient!.onSyncStatus.add(const SyncStatusUpdate(SyncStatus.finished));
      await run.finished;
      expect(run.error, isNull);
    });

    test('AC-022 E4 Zeitablauf: Warnung, danach encryptionUnavailable, Austritt, Familienvermerk zurück', () async {
      final (hs, g) = await invited(_shortTimeout);
      await expectLater(
        g.acceptInvitation(_family),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.encryptionUnavailable)),
      );
      expect(warned(), isTrue);
      expect(hs.where('POST', '/leave'), isNotEmpty);
      final pointer = pointerWrites(hs);
      expect(pointer, hasLength(2), reason: 'erst gesetzt, dann zurückgesetzt');
      expect(json.decode(pointer.last.$2), isEmpty);
    });

    test('AC-012 E5 unverschlüsselter Raum, Sync vor der Antwort: ohne Zeitablauf verworfen, Austritt, family == null, Vermerk zurück', () async {
      final (hs, g) = await invited(_noTimeout);
      hs.holdJoin = Completer<void>();
      final run = _Run(() => g.acceptInvitation(_family));
      await _waitUntilRequestArrived(() => hs.where('POST', '/join').isNotEmpty, 'POST …/join');
      await _deliverProcessed(g, _joinedUnencrypted(_family));
      hs.holdJoin!.complete();
      await run.finished;
      expect(run.error, isA<GatewayException>().having((e) => e.error, 'error', GatewayError.encryptionUnavailable));
      expect(warned(), isFalse, reason: 'ohne Zeitablauf');
      expect(hs.where('POST', '/leave'), isNotEmpty);
      expect(g.family, isNull);
      final pointer = pointerWrites(hs);
      expect(pointer, hasLength(2));
      expect(json.decode(pointer.last.$2), isEmpty);
    });

    test('AC-012 E6 Buch-Kennzeichen im Zustand, Sync vor der Antwort: notAllowed und Austritt', () async {
      final (hs, g) = await invited(_noTimeout);
      hs.holdJoin = Completer<void>();
      final run = _Run(() => g.acceptInvitation(_family));
      await _waitUntilRequestArrived(() => hs.where('POST', '/join').isNotEmpty, 'POST …/join');
      await _deliverProcessed(g, _joined(_family, create: BookRoomMarker.cashCreationContent(_family)));
      hs.holdJoin!.complete();
      await run.finished;
      expect(run.error, isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed));
      expect(hs.where('POST', '/leave'), isNotEmpty);
    });

    test('AC-011 E7 schon join mit dem Zustand der Einladung, Sync nicht verarbeitet: nicht zurück, kein Austritt; danach echte Familie', () async {
      final (hs, g) = await invited(_noTimeout);
      hs.holdJoin = Completer<void>();
      final run = _Run(() => g.acceptInvitation(_family));
      await _waitUntilRequestArrived(() => hs.where('POST', '/join').isNotEmpty, 'POST …/join');
      // Der Sync trägt den Beitritt ein und meldet onSync; ein `finished` gab es dafür noch nicht.
      await _sync(g, _joinedUnencrypted(_family));
      await pumpEventQueue();
      hs.holdJoin!.complete();
      await _waitUntilRequestArrived(() => hs.joinAnswered > 0, 'die Antwort auf POST …/join');
      await pumpEventQueue();
      expect(run.returned, isFalse, reason: 'Sync nicht verarbeitet');
      expect(hs.where('POST', '/leave'), isEmpty);
      await _deliverProcessed(g, _joinedFamily(_family));
      await run.finished;
      expect(run.error, isNull);
      expect(hs.where('POST', '/leave'), isEmpty, reason: 'die echte Familie wird angenommen');
      expect(g.family, isNotNull);
    });
  });
}

// Anlegen und Betreten eines Raums warten auf den Raum im verlangten Zustand (#710, E-118): Wächter über den
// Quelltext, der Wert des Zeitlimits und, mit vodozemac, die Stellen „Familie anlegen“ und „privater Raum“. Die Stellen
// für Einladung, Kassenbuch und Gruppe stehen in `book_invitation_test.dart`, `book_gateway_test.dart` und
// `book_gateway_sync_test.dart`.
//
// V1 bis V9 brauchen die vodozemac-Bibliothek (`createFamily` und `_ensurePrivateRoom` prüfen `client.encryptionEnabled`
// unmittelbar): `FN_VOD_LIB=/tmp/vod-target/release/ flutter test test/data/room_ready_test.dart`. Ohne Bibliothek werden
// sie übersprungen, Q1 bis Q4 laufen immer.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/core/app_log.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/matrix/server_probe.dart';
import 'package:family_nexus/domain/calendar_event.dart' show EventVisibility;
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:matrix/matrix.dart' show SyncStatus, SyncStatusUpdate, SyncUpdate;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vodozemac/vodozemac.dart' as vod;

import '../support/events.dart';
import '../support/memory_stores.dart';

const String _me = '@n2:hs.example';
const String _room = '!neu:hs.example';
const String _familyAccountData = 'de.inneso.familynexus.family';
const String _megolm = 'm.megolm.v1.aes-sha2';

const Duration _noTimeout = Duration(seconds: 20);
const Duration _shortTimeout = Duration(milliseconds: 400);

/// PKCE und Verschlüsselung nutzen vodozemac; die Bibliothek baut `tool/e2e.sh`.
final String _vodLib = Platform.environment['FN_VOD_LIB'] ?? '/tmp/vod-target/release/';
final bool _vodAvailable = Directory(_vodLib).existsSync() &&
    Directory(_vodLib).listSync().any((f) => f.path.contains('vodozemac_bindings_dart'));

http.StreamedResponse _json(Object body, [int status = 200]) => http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(json.encode(body))),
      status,
      headers: <String, String>{'content-type': 'application/json'},
    );

int _n = 0;
Map<String, Object?> _state(String type, Map<String, Object?> content, {String key = '', String sender = _me}) => <String, Object?>{
      'type': type,
      'state_key': key,
      'sender': sender,
      'content': content,
      'event_id': '\$e${_n++}',
      'origin_server_ts': 1700000000000 + _n,
    };

/// Raum mit den Ereignissen aus `initial_state` (Familie: `knock`, Verlauf `shared`; privat: ohne Regel), je nach Wunsch
/// auch ohne Verschlüsselung (halber Raum: nur `m.room.create` und der eigene Beitritt).
Map<String, Object?> _roomSync({
  bool half = false,
  String? rule = 'knock',
  String history = 'shared',
  bool account = false,
  bool encryption = true,
}) =>
    <String, Object?>{
      if (account) 'account_data': _accountOnly()['account_data'],
      'rooms': <String, Object?>{
        'join': <String, Object?>{
          _room: <String, Object?>{
            'state': <String, Object?>{
              'events': <Object?>[
                _state('m.room.create', <String, Object?>{'room_version': '10'}),
                _state('m.room.member', <String, Object?>{'membership': 'join', 'displayname': _me}, key: _me),
                if (!half) ...<Map<String, Object?>>[
                  if (encryption) _state('m.room.encryption', <String, Object?>{'algorithm': _megolm}),
                  _state('m.room.history_visibility', <String, Object?>{'history_visibility': history}),
                  if (rule != null) _state('m.room.join_rules', <String, Object?>{'join_rule': rule}),
                  _state('m.room.name', <String, Object?>{'name': 'Familie'}),
                ],
              ],
            },
          },
        },
      },
    };

/// Sync nur mit den Kontodaten (Verweis auf die Familie), ohne den Raum.
Map<String, Object?> _accountOnly() => <String, Object?>{
      'account_data': <String, Object?>{
        'events': <Object?>[
          <String, Object?>{'type': _familyAccountData, 'content': <String, Object?>{'room_id': _room}},
        ],
      },
    };

class _Hs {
  final List<(String, String, String)> calls = <(String, String, String)>[]; // Methode, Pfad, Körper
  Completer<void> release = Completer<void>();
  int _syncs = 0;

  /// Hält die Antwort auf `createRoom` bzw. auf `PUT …/account_data/…` (Familie), bis die Zukunft endet.
  Completer<void>? holdCreate;
  Completer<void>? holdAccount;

  /// `createRoom` scheitert mit 500 (nach dem Halten).
  bool failCreate = false;

  /// Zahl der beantworteten `createRoom` und `PUT …/account_data/…`.
  int createAnswered = 0;
  int accountAnswered = 0;

  Iterable<(String, String, String)> where(String method, String part) => calls.where((c) => c.$1 == method && c.$2.contains(part));

  /// Gesendete verschlüsselte Ereignisse.
  Iterable<(String, String, String)> get sends => where('PUT', '/send/m.room.encrypted/');

  http.Client get client => MockClient.streaming((req, body) async {
        final text = utf8.decode(await body.expand((e) => e).toList());
        final path = Uri.decodeFull(req.url.path);
        calls.add((req.method, path, text));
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
        if (path.endsWith('/keys/upload')) {
          // Das SDK verlangt als Antwort die Zahl der angenommenen Einmalschlüssel (so viele, wie hochgeladen wurden).
          final uploaded = ((json.decode(text) as Map)['one_time_keys'] as Map?)?.length ?? 0;
          return _json(<String, Object?>{
            'one_time_key_counts': <String, Object?>{'signed_curve25519': uploaded},
          });
        }
        if (path.endsWith('/keys/query')) return _json(<String, Object?>{'device_keys': <String, Object?>{}});
        if (path.endsWith('/keys/claim')) return _json(<String, Object?>{'one_time_keys': <String, Object?>{}});
        if (path == '/_matrix/client/v3/createRoom') {
          await holdCreate?.future;
          if (failCreate) return _json(<String, Object?>{'errcode': 'M_UNKNOWN', 'error': 'Fehler'}, 500);
          createAnswered++;
          return _json(<String, Object?>{'room_id': _room});
        }
        if (req.method == 'PUT' && path.contains('/account_data/')) {
          await holdAccount?.future;
          accountAnswered++;
          return _json(<String, Object?>{});
        }
        if (path.endsWith('/members')) {
          return _json(<String, Object?>{
            'chunk': <Object?>[
              <String, Object?>{
                'type': 'm.room.member',
                'state_key': _me,
                'sender': _me,
                'content': <String, Object?>{'membership': 'join'},
                'event_id': '\$m${_n++}',
                'origin_server_ts': 1700000000000 + _n,
                'room_id': _room,
              },
            ],
          });
        }
        if (req.method == 'PUT' && path.contains('/send/')) return _json(<String, Object?>{'event_id': '\$sent${_n++}'});
        if (req.method == 'PUT' || req.method == 'POST') return _json(<String, Object?>{});
        return _json(<String, Object?>{'errcode': 'M_UNRECOGNIZED', 'error': 'nicht vorhanden'}, 404);
      });
}

/// Angemeldetes Gateway mit vodozemac (echte Verschlüsselung). Wartet auf den Zustand „erster Sync verarbeitet“, nicht
/// auf eine feste Zeit.
Future<(_Hs, SdkMatrixGateway)> _signedIn({required Duration roomSyncTimeout}) async {
  final hs = _Hs();
  final dir = await Directory.systemTemp.createTemp('fn_roomready');
  addTearDown(() => dir.delete(recursive: true));
  final g = SdkMatrixGateway(
    keyStore: MemoryKeyStore(),
    dbDirectory: dir.path,
    probe: ServerProbe(client: hs.client),
    databaseOpener: (path, key) => databaseFactoryFfi.openDatabase(path),
    httpClient: hs.client,
    joinOpTimeout: const Duration(milliseconds: 800),
    joinPollInterval: const Duration(hours: 1),
    roomSyncTimeout: roomSyncTimeout,
  );
  addTearDown(() async {
    if (!hs.release.isCompleted) hs.release.complete();
    for (final h in <Completer<void>?>[hs.holdCreate, hs.holdAccount]) {
      if (h != null && !h.isCompleted) h.complete();
    }
    await g.close();
  });
  await g.restore();
  await g.login(server: ServerUrl.tryParse('hs.example')!, username: 'n2', password: 'geheim123');
  await _waitUntil(() => g.initialSyncDone && g.sdkClient!.encryptionEnabled, 'der erste Sync');
  return (hs, g);
}

/// Wartet, bis die Bedingung gilt (z. B. eine Anfrage bei der Attrappe eingetroffen ist). Keine Zusicherung über Dauer.
Future<void> _waitUntil(bool Function() arrived, String what) async {
  for (var i = 0; i < 1000 && !arrived(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  expect(arrived(), isTrue, reason: '$what ist nicht eingetroffen');
}

/// Stellt einen Sync zu und lässt ihn verarbeiten: `onSync`, dann `finished` (ohne feste Wartezeit).
Future<void> _deliver(SdkMatrixGateway g, Map<String, Object?> update) async {
  await g.sdkClient!.handleSync(SyncUpdate.fromJson(<String, Object?>{'next_batch': 'x${DateTime.now().microsecondsSinceEpoch}', ...update}));
  await pumpEventQueue();
  g.sdkClient!.onSyncStatus.add(const SyncStatusUpdate(SyncStatus.finished));
  await pumpEventQueue();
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

bool _warned(String text) => AppLog.captured.any((l) => l.contains(text));

String _lib(String relative) => File(relative).readAsStringSync();

/// Alle Dart-Dateien unter `lib/` (rekursiv) mit ihrem Inhalt.
Map<String, String> _allLib() => <String, String>{
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        f.path: f.readAsStringSync(),
    };

/// Rumpf der Funktion, die mit [signature] beginnt (bis zur schließenden Klammer), Leerraum auf eins verkürzt.
String _body(String source, String signature) {
  final start = source.indexOf(signature);
  expect(start, greaterThanOrEqualTo(0), reason: signature);
  var depth = 0;
  var opened = false;
  for (var i = source.indexOf('{', start); i < source.length; i++) {
    final c = source[i];
    if (c == '{') {
      depth++;
      opened = true;
    } else if (c == '}') {
      depth--;
      if (opened && depth == 0) return _normalize(source.substring(start, i + 1));
    }
  }
  fail('Ende der Funktion nicht gefunden: $signature');
}

String _normalize(String s) => s.replaceAll(RegExp(r'\s+'), ' ').replaceAll('( ', '(').replaceAll(RegExp(r',?\s*\)'), ')');

void main() {
  setUpAll(sqfliteFfiInit);

  group('Quelltext und Zeitwert (#710)', () {
    test('AC-024 Q1 kein Warten des SDK auf den Raum im Sync mehr in lib/', () {
      final hits = <String>[for (final e in _allLib().entries) if (e.value.contains('waitForRoomInSync')) e.key];
      expect(hits, isEmpty);
    });

    test('AC-025 Q2 Beobachter an allen sieben Stellen: vor der Anfrage, mit der Bedingung der Stelle, cancel im finally', () {
      const g = 'lib/data/matrix/gateway/';
      final sites = <({String file, String signature, String request, List<String> condition})>[
        (file: '${g}family.dart', signature: 'Future<void> createFamily(', request: 'client.createRoom(', condition: <String>['FamilyRoomSpec.initialState()', 'familyAccountData']),
        (file: '${g}calendar_data.dart', signature: 'Future<void> _ensurePrivateRoom()', request: 'client.createRoom(', condition: <String>['_privateRoomInitialState']),
        (file: '${g}invitations.dart', signature: 'Future<void> acceptInvitation(', request: 'client.joinRoomById(', condition: <String>['_hasCreate']),
        (file: '${g}books.dart', signature: 'Future<String> createBook()', request: 'client.createRoom(', condition: <String>['BookRoomSpec.initialState()']),
        (file: '${g}books.dart', signature: 'Future<void> acceptBookInvitation(', request: 'client.joinRoomById(', condition: <String>['_hasCreate']),
        (file: '${g}contact_groups.dart', signature: 'Future<String> createGroup(', request: 'client.createRoom(', condition: <String>['ContactGroupSpec.initialState()']),
        (file: '${g}contact_groups.dart', signature: 'Future<void> acceptGroupInvite(', request: 'client.joinRoomById(', condition: <String>['_hasCreate']),
      ];
      for (final s in sites) {
        final body = _body(_lib(s.file), s.signature);
        final reason = '${s.file} ${s.signature}';
        final watch = body.indexOf('final watch = _RoomWatch(client);');
        final request = body.indexOf(s.request);
        final ready = body.indexOf('watch.ready(roomId, timeout: _roomSyncTimeout, ready: ');
        final cancel = body.indexOf('finally { watch.cancel();');
        expect(watch, greaterThanOrEqualTo(0), reason: reason);
        expect(request, greaterThan(watch), reason: '$reason: erst der Beobachter, dann die Anfrage');
        expect(body.indexOf(s.request, request + 1), -1, reason: '$reason: genau eine solche Anfrage');
        expect(ready, greaterThan(request), reason: '$reason: danach das Warten');
        expect(cancel, greaterThan(ready), reason: '$reason: cancel als erste Anweisung eines finally');
        final readyText = body.substring(ready, cancel);
        for (final c in s.condition) {
          expect(readyText, contains(c), reason: '$reason: Bedingung');
        }
      }
      // An den Stellen 1 und 2 folgt der Verweis nach `createRoom`, an Stelle 3 steht er zwischen Beobachter und Beitritt.
      for (final s in <(String, String)>[('${g}family.dart', 'Future<void> createFamily('), ('${g}calendar_data.dart', 'Future<void> _ensurePrivateRoom()')]) {
        final body = _body(_lib(s.$1), s.$2);
        expect(body.indexOf('client.setAccountData('), greaterThan(body.indexOf('client.createRoom(')), reason: s.$2);
      }
      final accept = _body(_lib('${g}invitations.dart'), 'Future<void> acceptInvitation(');
      expect(accept.indexOf('client.setAccountData('), greaterThan(accept.indexOf('final watch = _RoomWatch(client);')));
      expect(accept.indexOf('client.joinRoomById('), greaterThan(accept.indexOf('client.setAccountData(')));
      var count = 0;
      for (final e in _allLib().entries) {
        if (e.key.endsWith('room_ready.dart')) continue;
        count += '_RoomWatch('.allMatches(e.value).length;
      }
      expect(count, 7, reason: 'genau sieben Stellen mit einem Beobachter');
    });

    test('AC-006 Q3 _ensurePrivateRoom wartet den laufenden Vorgang ab, bevor es den Raum als vorhanden nimmt', () {
      final body = _body(_lib('lib/data/matrix/gateway/calendar_data.dart'), 'Future<void> _ensurePrivateRoom()');
      final waits = body.indexOf('if (creating != null) return creating;');
      final known = body.indexOf('if (_privateRoom() != null) return;');
      expect(waits, greaterThanOrEqualTo(0));
      expect(known, greaterThan(waits));
    });

    test('AC-023 Q4 Zeitlimit: Standard 30 s im Produktionspfad, nur für Tests einstellbar', () {
      expect(SdkMatrixGateway.roomSyncTimeout, const Duration(seconds: 30));
      // Ohne Überschreibung des Parameters `roomSyncTimeout` (wie `lib/app/bootstrap.dart`), ohne Anmeldung und ohne Netz.
      final production = SdkMatrixGateway(keyStore: MemoryKeyStore());
      expect(production.effectiveRoomSyncTimeout, SdkMatrixGateway.roomSyncTimeout);
      final tuned = SdkMatrixGateway(keyStore: MemoryKeyStore(), roomSyncTimeout: const Duration(milliseconds: 5));
      expect(tuned.effectiveRoomSyncTimeout, const Duration(milliseconds: 5));
    });
  });

  group('Familie und privater Raum warten auf den Raum im verlangten Zustand, mit vodozemac (#710)',
      skip: _vodAvailable ? false : 'vodozemac fehlt (tool/e2e.sh baut sie, FN_VOD_LIB)', () {
    setUpAll(() async {
      TimeZones.ensureInitialized();
      if (_vodAvailable) await vod.init(libraryPath: _vodLib);
    });
    setUp(() {
      AppLog.captured.clear();
      AppLog.capture = true;
    });
    tearDown(() => AppLog.capture = false);

    const familyWarning = 'Raum noch nicht im Sync; Anzeige folgt beim nächsten Abgleich';
    const privateWarning = 'Privater Raum noch nicht im Sync';

    Future<_Run> creatingFamily(_Hs hs, SdkMatrixGateway g) async {
      hs.holdCreate = Completer<void>();
      hs.holdAccount = Completer<void>();
      final run = _Run(() => g.createFamily('Familie Test'));
      await _waitUntil(() => hs.where('POST', '/createRoom').isNotEmpty, 'createRoom');
      return run;
    }

    /// „Antwort zurück, Aufruf wartet“: createRoom und setAccountData sind beantwortet, die ausstehenden Ereignisse
    /// abgearbeitet, noch kein Sync mit dem Raum zugestellt.
    Future<void> answerFamily(_Hs hs) async {
      hs.holdCreate!.complete();
      await _waitUntil(() => hs.where('PUT', _familyAccountData).isNotEmpty, 'PUT …/account_data');
      hs.holdAccount!.complete();
      await _waitUntil(() => hs.createAnswered > 0 && hs.accountAnswered > 0, 'die Antworten auf createRoom und setAccountData');
      await pumpEventQueue();
    }

    test('AC-001 V1 createFamily: Raum und Kontodaten vor den Antworten, Rückkehr ohne weiteren Sync, family steht', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _noTimeout);
      final run = await creatingFamily(hs, g);
      await _deliver(g, _roomSync(account: true));
      hs.holdCreate!.complete();
      await _waitUntil(() => hs.where('PUT', _familyAccountData).isNotEmpty, 'PUT …/account_data');
      hs.holdAccount!.complete();
      await run.finished;
      expect(run.error, isNull);
      expect(g.family, isNotNull);
      expect(_warned(familyWarning), isFalse);
    });

    test('AC-002 V2 createFamily: halber Raum und voller Raum ohne Kontodaten genügen nicht, erst die Kontodaten', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _noTimeout);
      final run = await creatingFamily(hs, g);
      await answerFamily(hs);
      await _deliver(g, _roomSync(half: true));
      expect(run.returned, isFalse, reason: 'nur m.room.create und Beitritt');
      await _deliver(g, _roomSync());
      expect(run.returned, isFalse, reason: 'voller Raum, aber keine Kontodaten');
      await _deliver(g, _accountOnly());
      await run.finished;
      expect(run.error, isNull);
      expect(g.family, isNotNull);
      expect(_warned(familyWarning), isFalse);
    });

    test('AC-003 V3 createFamily: der Wert der Voreinstellung (invite) genügt nicht, erst knock', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _noTimeout);
      final run = await creatingFamily(hs, g);
      await answerFamily(hs);
      await _deliver(g, _roomSync(rule: 'invite', account: true));
      expect(run.returned, isFalse, reason: 'Regel der Voreinstellung');
      await _deliver(g, _roomSync(account: true));
      await run.finished;
      expect(run.error, isNull);
      expect(_warned(familyWarning), isFalse);
    });

    test('AC-020 V4 createFamily, Zeitablauf: Warnung, kein Fehler, family == null, der Verweis am Server zeigt auf den Raum', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _shortTimeout);
      await g.createFamily('Familie Test');
      expect(_warned(familyWarning), isTrue);
      expect(g.family, isNull);
      final pointer = hs.where('PUT', _familyAccountData).single;
      expect((json.decode(pointer.$3) as Map)['room_id'], _room);
    });

    Future<_Run> publishing(_Hs hs, SdkMatrixGateway g) async {
      hs.holdCreate = Completer<void>();
      final run = _Run(() => g.publishPrivateEvent(ev(owner: _me, visibility: EventVisibility.private)));
      await _waitUntil(() => hs.where('POST', '/createRoom').isNotEmpty, 'createRoom');
      return run;
    }

    Future<void> answerCreate(_Hs hs, {int answered = 1}) async {
      hs.holdCreate!.complete();
      await _waitUntil(() => hs.createAnswered >= answered && hs.accountAnswered >= answered, 'die Antworten auf createRoom und setAccountData');
      await pumpEventQueue();
    }

    Map<String, Object?> privateRoom({bool half = false}) => _roomSync(half: half, rule: null);

    test('AC-004 V5 privater Raum: beide Syncs vor der Antwort, Rückkehr ohne weiteren Sync, ein verschlüsseltes Senden', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _noTimeout);
      final run = await publishing(hs, g);
      await _deliver(g, privateRoom(half: true));
      await _deliver(g, privateRoom());
      hs.holdCreate!.complete();
      await run.finished;
      expect(run.error, isNull);
      expect(hs.sends, hasLength(1));
      expect(_warned(privateWarning), isFalse);
    });

    test('AC-005 V6 privater Raum in zwei Syncs: nach dem halben nichts gesendet, nach dem vollen genau ein Senden (N1)', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _noTimeout);
      final run = await publishing(hs, g);
      await answerCreate(hs);
      await _deliver(g, privateRoom(half: true));
      expect(run.returned, isFalse, reason: 'ohne m.room.encryption');
      expect(hs.sends, isEmpty);
      await _deliver(g, privateRoom());
      await run.finished;
      expect(run.error, isNull, reason: 'kein encryptionUnavailable');
      expect(hs.sends, hasLength(1));
    });

    test('AC-006 V7 zweiter Aufrufer wartet den laufenden Anlegevorgang ab: ein createRoom, zwei verschlüsselte Sendungen (N1)', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _noTimeout);
      final first = await publishing(hs, g);
      await answerCreate(hs);
      await _deliver(g, privateRoom(half: true));
      final second = _Run(() => g.publishContactRecord(Contact(id: '@carla:hs.example', state: ContactState.accepted, version: 1, updatedAt: DateTime.utc(2026, 3, 1))));
      await pumpEventQueue();
      expect(first.returned, isFalse);
      expect(second.returned, isFalse, reason: 'der halbe Raum ist verarbeitet, der laufende Vorgang aber nicht zu Ende');
      expect(hs.sends, isEmpty);
      await _deliver(g, privateRoom());
      await Future.wait(<Future<void>>[first.finished, second.finished]);
      expect(first.error, isNull);
      expect(second.error, isNull);
      expect(hs.where('POST', '/createRoom'), hasLength(1));
      expect(hs.sends, hasLength(2));
    });

    test('AC-021 V8 privater Raum, Zeitablauf mit halbem Raum: Warnung, encryptionUnavailable, kein Senden', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _shortTimeout);
      final run = await publishing(hs, g);
      await _deliver(g, privateRoom(half: true));
      hs.holdCreate!.complete();
      await run.finished;
      expect(_warned(privateWarning), isTrue);
      expect(run.error, isA<GatewayException>().having((e) => e.error, 'error', GatewayError.encryptionUnavailable));
      expect(hs.sends, isEmpty);
    });

    test('AC-007 V9 Fehler des Anlegens gilt für den zweiten Aufrufer, ein dritter legt neu an', () async {
      final (hs, g) = await _signedIn(roomSyncTimeout: _noTimeout);
      hs.failCreate = true;
      final first = await publishing(hs, g);
      final second = _Run(() => g.publishPrivateEvent(ev(owner: _me, visibility: EventVisibility.private)));
      await pumpEventQueue();
      expect(second.returned, isFalse, reason: 'wartet den laufenden Vorgang ab');
      hs.holdCreate!.complete();
      await Future.wait(<Future<void>>[first.finished, second.finished]);
      expect(first.error, isA<GatewayException>());
      expect(second.error, isA<GatewayException>());
      expect((second.error! as GatewayException).error, (first.error! as GatewayException).error);
      expect(hs.sends, isEmpty);
      expect(hs.where('POST', '/createRoom'), hasLength(1));
      // Der dritte Aufruf legt neu an.
      hs.failCreate = false;
      hs.holdCreate = Completer<void>();
      final third = _Run(() => g.publishPrivateEvent(ev(owner: _me, visibility: EventVisibility.private)));
      await _waitUntil(() => hs.where('POST', '/createRoom').length == 2, 'das zweite createRoom');
      await answerCreate(hs);
      expect(third.returned, isFalse, reason: 'der volle Raum fehlt noch');
      await _deliver(g, privateRoom());
      await third.finished;
      expect(third.error, isNull);
      expect(hs.where('POST', '/createRoom'), hasLength(2));
      expect(hs.sends, hasLength(1));
      expect(_warned(privateWarning), isFalse);
    });
  });
}

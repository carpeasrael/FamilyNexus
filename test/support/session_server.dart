// Server-Attrappe für Kontowechsel am selben Gerät (#757): unterscheidet die Konten am Token, hält einzelne Antworten an
// und beendet Sitzungen. Ein Gateway läuft dagegen mit einer echten Datenbankdatei.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/matrix/server_probe.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'memory_stores.dart';

const String kSwitchFamily = '!fam:hs.example';

/// Kennung des Kontos [u] (`a` oder `b`).
String uid(String u) => '@$u:hs.example';

/// Privater Raum des Kontos [u]; `createRoom` antwortet damit, solange [SessionServer.created] nichts anderes nennt.
String privateOf(String u) => '!priv$u:hs.example';

final ServerUrl switchServer = ServerUrl.tryParse('hs.example')!;

int _n = 0;

Map<String, Object?> stateEvent(String type, String sender, Map<String, Object?> content, {String key = ''}) => <String, Object?>{
      'type': type,
      'state_key': key,
      'sender': sender,
      'content': content,
      'event_id': '\$e${_n++}',
      'origin_server_ts': 1700000000000 + _n,
    };

/// Zustand eines verschlüsselten Raums mit den Mitgliedern [members] (Konten oder Kennungen); der erste hat ihn angelegt.
List<Object?> roomState(List<String> members, {String? rule, String history = 'shared', String? invited, String? name}) {
  final ids = <String>[for (final m in members) m.startsWith('@') ? m : uid(m)];
  return <Object?>[
    stateEvent('m.room.create', ids.first, <String, Object?>{'room_version': '10'}),
    for (final m in ids) stateEvent('m.room.member', m, <String, Object?>{'membership': 'join'}, key: m),
    if (invited != null) stateEvent('m.room.member', ids.first, <String, Object?>{'membership': 'invite'}, key: invited),
    stateEvent('m.room.power_levels', ids.first, <String, Object?>{
      'users': <String, Object?>{for (final m in ids) m: 100},
      'users_default': 0,
      'invite': 0,
    }),
    stateEvent('m.room.encryption', ids.first, <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'}),
    stateEvent('m.room.history_visibility', ids.first, <String, Object?>{'history_visibility': history}),
    if (rule != null) stateEvent('m.room.join_rules', ids.first, <String, Object?>{'join_rule': rule}),
    if (name != null) stateEvent('m.room.name', ids.first, <String, Object?>{'name': name}),
  ];
}

Map<String, Object?> joinedRoom(List<String> members, {String? rule, String history = 'shared', String? name}) => <String, Object?>{
      'summary': <String, Object?>{'m.joined_member_count': members.length, 'm.invited_member_count': 0},
      'state': <String, Object?>{'events': roomState(members, rule: rule, history: history, name: name)},
      'timeline': <String, Object?>{'events': <Object?>[], 'limited': false},
    };

/// Eine Sync-Antwort aus betretenen Räumen, Einladungen (mit Zustand) und Kontodaten.
Map<String, Object?> syncOf({
  Map<String, Object?> join = const <String, Object?>{},
  Map<String, List<Object?>> invite = const <String, List<Object?>>{},
  Map<String, Map<String, Object?>> account = const <String, Map<String, Object?>>{},
}) =>
    <String, Object?>{
      'account_data': <String, Object?>{
        'events': <Object?>[
          for (final e in account.entries) <String, Object?>{'type': e.key, 'content': e.value},
        ],
      },
      'rooms': <String, Object?>{
        'join': join,
        'invite': <String, Object?>{
          for (final e in invite.entries)
            e.key: <String, Object?>{
              'invite_state': <String, Object?>{'events': e.value},
            },
        },
      },
    };

Map<String, Map<String, Object?>> privateAccount(String u) => <String, Map<String, Object?>>{
      SdkMatrixGateway.privateAccountData: <String, Object?>{'room_id': privateOf(u)},
    };

/// Der private Raum von [u] samt Verweis in den Kontodaten.
Map<String, Object?> privateSync(String u) => syncOf(join: <String, Object?>{privateOf(u): joinedRoom(<String>[u])}, account: privateAccount(u));

/// Beide Konten sind Mitglied derselben Familie.
Map<String, Object?> familySync() => syncOf(
      join: <String, Object?>{
        kSwitchFamily: joinedRoom(<String>['a', 'b'], rule: 'knock', name: 'Familie'),
      },
      account: <String, Map<String, Object?>>{
        SdkMatrixGateway.familyAccountData: <String, Object?>{'room_id': kSwitchFamily},
      },
    );

/// Eine Anfrage: Konto (leer ohne Token), Methode, Pfad, Körper.
typedef SwitchCall = ({String user, String method, String path, String body});

http.StreamedResponse _json(Object body, [int status = 200]) => http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(json.encode(body))),
      status,
      headers: <String, String>{'content-type': 'application/json'},
    );

class SessionServer {
  final List<SwitchCall> calls = <SwitchCall>[];
  final Map<String, List<Map<String, Object?>>> _queues = <String, List<Map<String, Object?>>>{};
  final Map<String, Completer<void>> _wake = <String, Completer<void>>{};
  final Set<String> _rejected = <String>{};
  final List<({String user, String method, String part, Completer<void> gate})> _holds =
      <({String user, String method, String part, Completer<void> gate})>[];
  int _logins = 0;
  bool _closed = false;

  /// Alle `PUT …/send/…` scheitern am Netz; das SDK versucht es weiter.
  bool sendDown = false;

  /// Basisadresse in `/.well-known/matrix/client`; `null` = kein Eintrag.
  String? wellKnownBase;

  /// Antwort auf `/messages` (Verlauf nachladen); `null` = 404.
  Map<String, Object?>? history;

  /// Raum, mit dem `createRoom` je Konto antwortet.
  final Map<String, String> created = <String, String>{};

  /// Antwort auf `/members` je Raum (Konten oder Kennungen); ohne Eintrag nur der Fragende.
  final Map<String, List<String>> members = <String, List<String>>{};

  /// Zustandsereignisse, die `GET …/state/<typ>` liefert (Schlüssel `<raum>|<typ>`).
  final Map<String, Map<String, Object?>> state = <String, Map<String, Object?>>{};

  /// Hält die Antworten des Kontos [user] auf [method] mit [part] im Pfad an, bis die Rückgabe abgeschlossen wird.
  Completer<void> hold(String user, String method, String part) {
    final gate = Completer<void>();
    _holds.add((user: user, method: method, part: part, gate: gate));
    return gate;
  }

  Iterable<SwitchCall> by(String user, String method, String part) =>
      calls.where((c) => c.user == user && c.method == method && c.path.contains(part));

  /// Alle Sendungen, gleich von welchem Konto.
  Iterable<SwitchCall> get sends => calls.where((c) => c.method == 'PUT' && c.path.contains('/send/'));

  int get wellKnownQueries => calls.where((c) => c.path == '/.well-known/matrix/client').length;

  void push(String token, Map<String, Object?> update) {
    (_queues[token] ??= <Map<String, Object?>>[]).add(update);
    _awake(token);
  }

  /// Ab jetzt ist [token] ungültig (401), auch für einen wartenden Sync.
  void reject(String token) {
    _rejected.add(token);
    _awake(token);
  }

  void _awake(String token) {
    final w = _wake[token];
    if (w != null && !w.isCompleted) w.complete();
  }

  /// Hält keine weiteren Anfragen an. Die schon angehaltenen bleiben ohne Antwort, wie bei einer beendeten App: Freigegeben
  /// liefe die alte Sitzung weiter und schickte ihre nächste Anfrage noch ab.
  void dropHolds() => _holds.clear();

  /// Vergisst wartende Syncs einer geschlossenen Sitzung. Sie hat dasselbe Token wie die neue und nähme ihr sonst die nächste
  /// Antwort aus [push] weg, solange die neue noch nicht wartet.
  void dropWaitingSyncs() => _wake.clear();

  void shutDown() {
    _closed = true;
    for (final w in <Completer<void>>[..._wake.values, for (final h in _holds) h.gate]) {
      if (!w.isCompleted) w.complete();
    }
  }

  http.Client get client => MockClient.streaming((req, body) async {
        final text = utf8.decode(await body.expand((e) => e).toList());
        final path = Uri.decodeFull(req.url.path);
        final token = (req.headers['authorization'] ?? req.headers['Authorization'] ?? '').replaceFirst('Bearer ', '');
        final user = token.isEmpty ? '' : token.split('-')[1];
        calls.add((user: user, method: req.method, path: path, body: text));
        for (final h in List.of(_holds)) {
          if (h.user == user && h.method == req.method && path.contains(h.part)) await h.gate.future;
        }
        return _answer(req.method, path, text, token, user, req.url.queryParameters);
      });

  Future<http.StreamedResponse> _answer(String method, String path, String text, String token, String user, Map<String, String> query) async {
    const goneToken = <String, Object?>{'errcode': 'M_UNKNOWN_TOKEN', 'error': 'beendet', 'soft_logout': false};
    if (path == '/.well-known/matrix/client' && wellKnownBase != null) {
      return _json(<String, Object?>{
        'm.homeserver': <String, Object?>{'base_url': wellKnownBase},
      });
    }
    if (path == '/_matrix/client/versions') return _json(<String, Object?>{'versions': <String>['v1.1', 'v1.11']});
    if (path == '/_matrix/client/v3/login') {
      if (method != 'POST') {
        return _json(<String, Object?>{
          'flows': <Object?>[<String, Object?>{'type': 'm.login.password'}],
        });
      }
      final u = ((json.decode(text) as Map)['identifier'] as Map)['user'];
      _logins++;
      return _json(<String, Object?>{'user_id': uid('$u'), 'access_token': 'tok-$u-$_logins', 'device_id': 'DEV$_logins'});
    }
    if (path == '/_matrix/client/v3/logout') return _json(<String, Object?>{});
    if (_rejected.contains(token)) return _json(goneToken, 401);
    if (path.endsWith('/filter')) return _json(<String, Object?>{'filter_id': '1'});
    if (path == '/_matrix/client/v3/sync') {
      final queue = _queues[token] ??= <Map<String, Object?>>[];
      if (query['since'] != null && queue.isEmpty && !_closed) await (_wake[token] = Completer<void>()).future;
      if (_rejected.contains(token)) return _json(goneToken, 401);
      return _json(<String, Object?>{'next_batch': 's${_n++}', if (queue.isNotEmpty) ...queue.removeAt(0)});
    }
    if (path.endsWith('/keys/upload')) {
      // Das SDK verlangt als Antwort die Zahl der angenommenen Einmalschlüssel.
      final uploaded = ((json.decode(text) as Map)['one_time_keys'] as Map?)?.length ?? 0;
      return _json(<String, Object?>{
        'one_time_key_counts': <String, Object?>{'signed_curve25519': uploaded},
      });
    }
    if (path.endsWith('/keys/query')) return _json(<String, Object?>{'device_keys': <String, Object?>{}});
    if (path.endsWith('/keys/claim')) return _json(<String, Object?>{'one_time_keys': <String, Object?>{}});
    if (path.endsWith('/createRoom')) return _json(<String, Object?>{'room_id': created[user] ?? privateOf(user)});
    if (path.endsWith('/join') || path.contains('/join/')) {
      final id = RegExp(r'![^/]+').firstMatch(path)?.group(0);
      return _json(<String, Object?>{'room_id': id});
    }
    if (path.contains('/knock/')) return _json(<String, Object?>{'room_id': '!ziel:hs.example'});
    if (path.endsWith('/messages') && history != null) return _json(history!);
    if (path.endsWith('/members')) {
      final id = RegExp(r'![^/]+').firstMatch(path)!.group(0)!;
      return _json(<String, Object?>{
        'chunk': <Object?>[
          for (final m in members[id] ?? <String>[user])
            <String, Object?>{
              ...stateEvent('m.room.member', m.startsWith('@') ? m : uid(m), <String, Object?>{'membership': 'join'}, key: m.startsWith('@') ? m : uid(m)),
              'room_id': id,
            },
        ],
      });
    }
    if (method == 'GET' && path.contains('/state/')) {
      final id = RegExp(r'![^/]+').firstMatch(path)!.group(0)!;
      final type = path.split('/state/')[1].split('/').first;
      final content = state['$id|$type'];
      if (content != null) return _json(content);
    }
    if (method == 'PUT' && path.contains('/send/')) {
      if (sendDown) throw http.ClientException('Netz');
      return _json(<String, Object?>{'event_id': '\$sent${_n++}'});
    }
    if (method == 'PUT' || method == 'POST') return _json(<String, Object?>{});
    return _json(<String, Object?>{'errcode': 'M_UNRECOGNIZED', 'error': 'nicht vorhanden'}, 404);
  }
}

/// Gateway samt Server, Datenbankordner und Ablagen.
class SessionRig {
  SessionRig._(this.dir);

  final Directory dir;
  final SessionServer hs = SessionServer();
  final MemoryKeyStore keys = MemoryKeyStore();
  final MemoryKeyValueStore kv = MemoryKeyValueStore();
  late final SdkMatrixGateway g;

  /// Zahl der geöffneten Datenbanken; [holdOpen] hält das Öffnen an, [openError] lässt genau eines scheitern.
  int opens = 0;
  Completer<void>? holdOpen;
  Object? openError;

  /// [roomSyncTimeout] muss deutlich über der Dauer eines Kontowechsels liegen: Endet das Warten vorher, bliebe ein Test
  /// zum Kontowechsel auch ohne die Behebung grün.
  static Future<SessionRig> open({Duration roomSyncTimeout = const Duration(seconds: 9), bool? encryptionAvailable, bool cashBooks = false}) async {
    final rig = SessionRig._(await Directory.systemTemp.createTemp('fn_session'));
    rig.g = rig._gateway(roomSyncTimeout, encryptionAvailable, cashBooks);
    addTearDown(() async {
      rig.hs.shutDown();
      final h = rig.holdOpen;
      if (h != null && !h.isCompleted) h.complete();
      await rig.g.close();
      await rig.dir.delete(recursive: true);
    });
    await rig.g.restore();
    return rig;
  }

  SdkMatrixGateway _gateway(Duration timeout, bool? encryptionAvailable, bool cashBooks) => SdkMatrixGateway(
        keyStore: keys,
        dbDirectory: dir.path,
        accountStore: kv,
        probe: ServerProbe(client: hs.client),
        databaseOpener: (path, key) async {
          opens++;
          await holdOpen?.future;
          final e = openError;
          openError = null;
          if (e != null) throw e;
          return databaseFactoryFfi.openDatabase(path);
        },
        httpClient: hs.client,
        joinPollInterval: const Duration(hours: 1),
        roomSyncTimeout: timeout,
        encryptionAvailable: encryptionAvailable,
        cashBooksEnabled: cashBooks,
      );

  /// Ein zweites Gateway auf derselben Datei, wie nach einem Neustart der App. [before] läuft vor `restore()`.
  Future<SdkMatrixGateway> restart({bool? encryptionAvailable, bool cashBooks = false, void Function(SdkMatrixGateway g)? before}) async {
    await g.close();
    hs.dropWaitingSyncs();
    final next = _gateway(const Duration(seconds: 9), encryptionAvailable, cashBooks);
    before?.call(next);
    addTearDown(next.close);
    await next.restore();
    return next;
  }

  String get token => g.sdkClient!.accessToken!;

  Future<void> login(String u) async {
    await g.login(server: switchServer, username: u, password: 'geheim123');
    await until(() => g.userId == uid(u) && g.initialSyncDone, 'der erste Sync von $u');
  }

  /// Stellt dem angemeldeten Konto eine Sync-Antwort zu und wartet, bis [seen] gilt.
  Future<void> deliver(Map<String, Object?> update, bool Function() seen, String what) async {
    hs.push(token, update);
    await until(seen, what);
  }

  bool knows(String roomId) => g.sdkClient?.getRoomById(roomId) != null;

  /// Der Server beendet die Sitzung (401 auf den wartenden Sync).
  Future<void> endByServer() async {
    hs.reject(token);
    await until(() => g.sessionEndedByServer, 'das Ende durch den Server');
  }
}

/// Wartet auf eine Bedingung, nicht auf eine feste Zeit.
Future<void> until(bool Function() ok, String what, {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (!ok()) {
    if (DateTime.now().isAfter(end)) fail('$what ist nicht eingetroffen');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

/// Lässt Nachlaufendes ausklingen, bevor etwas als „nicht geschehen“ gilt.
Future<void> settle([Duration time = const Duration(milliseconds: 500)]) => Future<void>.delayed(time);

/// Ein laufender Aufruf: [done] zeigt, ob er zurück ist.
class Running {
  Running(Future<Object?> Function() body) {
    finished = body().then<void>((_) => done = true, onError: (Object e) {
      error = e;
      done = true;
    });
  }

  bool done = false;
  Object? error;
  late final Future<void> finished;
}

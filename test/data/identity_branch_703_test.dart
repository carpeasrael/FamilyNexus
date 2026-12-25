@Timeout(Duration(minutes: 2))
library;

// #703: Kennungen im Familienraum ohne Beitritt (angeklopft, eingeladen) werden in Gruppen wie Fremde ausgewertet (Gruppen-Pin
// statt Konto-Pin); Übergang beim Beitritt, Rückweg, gemeinsame Quelle „in dieser Sitzung akzeptiert“, Nebenläufigkeit beim
// Akzeptieren im Familienzweig. Gegen einen nachgestellten Homeserver (Harness gekürzt aus `group_admin_gateway_test.dart`,
// zusätzlich Schalter für das Schreiben der Identitätsvermerke). Läuft ohne vodozemac.
//
// Zeitlimit: Jeder Schritt wartet mindestens 350 ms auf ein ruhiges Gateway (echte SQLite-Datenbank); einzelne Tests brauchen
// mehrere Sekunden, neben der ganzen Suite deutlich mehr. Deshalb 2 Minuten statt der 30 Sekunden der Voreinstellung.
//
// D1 bis D3 hielten einen bekannten Mangel fest (Grenze G7); #711 hat sie auf das behobene Verhalten umgestellt (Erwartung k4
// bzw. k3, Titel „#711 G7 …“). Neue Tests zu #711 stehen in der letzten Gruppe.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:family_nexus/data/matrix/identity_pins.dart' show IdentityPinBook;
import 'package:family_nexus/data/matrix/local_identity_pins.dart' show LocalIdentityPins;
import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/matrix/server_probe.dart';
import 'package:family_nexus/domain/chat.dart' show GroupMember;
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/family.dart' show FamilyMember, IdentityStatus;
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:matrix/matrix.dart' show CrossSigningKey, DeviceKeys, DeviceKeysList, SyncUpdate;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_outbound_session_port.dart';
import '../support/memory_stores.dart';

const String _me = '@n2:hs.example';
const String _cara = '@cara:hs.example';
const String _ben = '@ben:hs.example';
const String _fremd = '@fremd:hs.example';
const String _anna = '@anna:hs.example';
const String _caro = '@caro:hs.example';
const String _familyRoom = '!familie:hs.example';
const String _gr = '!gr:hs.example';
const Duration _settle = Duration(milliseconds: 350);

/// Gateways des laufenden Tests (eingetragen beim Anlegen, ausgetragen im tearDown).
final List<SdkMatrixGateway> _gateways = <SdkMatrixGateway>[];

/// Obergrenze des zusätzlichen Wartens; danach geht es weiter wie bisher (die Erwartungen des Tests entscheiden).
const Duration _settleCap = Duration(seconds: 5);

void _track(SdkMatrixGateway g) {
  _gateways.add(g);
  addTearDown(() => _gateways.remove(g));
}

/// Wartet wie bisher mindestens [atLeast] echte Zeit und danach, bis kein Gateway des Tests mehr arbeitet
/// ([SdkMatrixGateway.debugQuiet]) bzw. bis [until] gilt, höchstens [_settleCap] zusätzlich. Die feste Zeit allein reicht auf
/// einem langsamen Rechner nicht: Entprellung (150 ms), Abgleich und Mitgliederabruf laufen in echter Zeit.
Future<void> _settled({Duration atLeast = _settle, bool Function()? until}) async {
  await Future<void>.delayed(atLeast);
  final done = until ?? () => _gateways.every((g) => g.debugQuiet);
  final sw = Stopwatch()..start();
  while (sw.elapsed < _settleCap && !done()) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  if (!done()) printOnFailure('Wartezeit ausgeschöpft (${_settleCap.inSeconds} s): Gateway nicht ruhig bzw. Bedingung nicht erfüllt.');
}

/// Wartet (ohne Mindestzeit), bis [g] ruhig ist: ein Test-Sync darf nicht in einen anstehenden oder laufenden Abgleich fallen,
/// sonst sieht der Abgleich einen halb verarbeiteten Sync.
Future<void> _quiet(SdkMatrixGateway g) async {
  final sw = Stopwatch()..start();
  while (sw.elapsed < _settleCap && !g.debugQuiet) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  if (!g.debugQuiet) printOnFailure('Wartezeit vor dem Sync ausgeschöpft (${_settleCap.inSeconds} s): Gateway nicht ruhig.');
}

http.StreamedResponse _json(Object body, [int status = 200]) => http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(json.encode(body))),
      status,
      headers: <String, String>{'content-type': 'application/json'},
    );

int _n = 0;
Map<String, Object?> _state(String type, String sender, Map<String, Object?> content, {String key = ''}) => <String, Object?>{
      'type': type,
      'state_key': key,
      'sender': sender,
      'content': content,
      'event_id': '\$e${_n++}',
      'origin_server_ts': 1700000000000 + _n,
    };

Map<String, Object?> _memberEvent(String id, String membership, {String? sender}) =>
    _state('m.room.member', sender ?? id, <String, Object?>{'membership': membership, 'displayname': id}, key: id);

/// Familienraum: ich Moderator (100), Cara Moderatorin (50), Ben Mitglied (0).
Map<String, Object?> _familySync() => <String, Object?>{
      'account_data': <String, Object?>{
        'events': <Object?>[
          <String, Object?>{'type': 'de.inneso.familynexus.family', 'content': <String, Object?>{'room_id': _familyRoom}},
        ],
      },
      'rooms': <String, Object?>{
        'join': <String, Object?>{
          _familyRoom: <String, Object?>{
            'state': <String, Object?>{
              'events': <Object?>[
                _state('m.room.create', _me, <String, Object?>{'room_version': '10'}),
                _state('m.room.encryption', _me, <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'}),
                _state('m.room.name', _me, <String, Object?>{'name': 'Familie'}),
                _state('m.room.power_levels', _me, <String, Object?>{
                  'users': <String, int>{_me: 100, _cara: 50},
                  'users_default': 0,
                  'state_default': 50,
                  'invite': 50,
                  'kick': 50,
                }),
                _memberEvent(_me, 'join'),
                _memberEvent(_cara, 'join'),
                _memberEvent(_ben, 'join'),
              ],
            },
          },
        },
      },
    };

/// Inhalt von `m.room.power_levels` einer Gruppe (mit weiteren Feldern, die beim Ändern unberührt bleiben müssen).
Map<String, Object?> _pl({Map<String, int>? users, int invite = 50, int kick = 50}) => <String, Object?>{
      'users': users ?? <String, int>{_me: 100},
      'users_default': 0,
      'events_default': 0,
      'state_default': 50,
      'invite': invite,
      'kick': kick,
      'ban': 50,
      'redact': 50,
      'events': <String, int>{'m.room.power_levels': 50, 'm.room.name': 50, 'm.room.join_rules': 100, 'm.room.history_visibility': 100, 'm.room.encryption': 100},
    };

/// Beigetretene Gruppe: Zähler und Zustand einzeln steuerbar (`null` lässt die Angabe weg).
Map<String, Object?> _groupJoined(
  String room, {
  bool megolm = true,
  int? joined,
  int? invited = 0,
  String? rule = 'invite',
  String? history = 'invited',
  List<String>? members,
  List<String> invitedMembers = const <String>[],
  Map<String, Object?>? pl,
  int memberEvents = -1,
}) {
  final all = members ?? <String>[_me, _fremd, _anna];
  final shown = memberEvents < 0 ? all : all.take(memberEvents).toList();
  final j = joined ?? all.length;
  if (invitedMembers.isNotEmpty) invited = invitedMembers.length;
  return <String, Object?>{
    'rooms': <String, Object?>{
      'join': <String, Object?>{
        room: <String, Object?>{
          'summary': <String, Object?>{'m.joined_member_count': j, 'm.invited_member_count': ?invited},
          'state': <String, Object?>{
            'events': <Object?>[
              _state('m.room.create', _me, <String, Object?>{'room_version': '10'}),
              if (megolm) _state('m.room.encryption', _me, <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'}),
              _state('m.room.name', _me, <String, Object?>{'name': 'Skatrunde'}),
              if (rule != null) _state('m.room.join_rules', _me, <String, Object?>{'join_rule': rule}),
              if (history != null) _state('m.room.history_visibility', _me, <String, Object?>{'history_visibility': history}),
              _state('m.room.power_levels', _me, pl ?? _pl()),
              for (final m in shown) _memberEvent(m, 'join'),
              for (final m in invitedMembers) _memberEvent(m, 'invite', sender: _me),
            ],
          },
        },
      },
    },
  };
}

const String _pinsType = SdkMatrixGateway.pinsAccountData;

class _Hs {
  final List<(String, String, String)> calls = <(String, String, String)>[];
  final Completer<void> release = Completer<void>();
  int _syncs = 0;

  /// Der nächste Anmeldevorgang bekommt wieder eine sofortige erste Sync-Antwort (zweite Sitzung desselben Gateways).
  void resetSyncs() => _syncs = 0;
  List<String> members = <String>[];
  final List<(String, String)> sends = <(String, String)>[];

  /// Schreiben der Identitätsvermerke (`PUT …/account_data/…identity_pins`): Inhalte in der Reihenfolge der Anfragen.
  final List<Map<String, Object?>> pinPuts = <Map<String, Object?>>[];

  /// Das Schreiben scheitert (500).
  bool failPinPuts = false;

  /// Jedes Schreiben wird gehalten; der Test beantwortet es einzeln (`true` = Erfolg, `false` = Fehler), in beliebiger Reihenfolge.
  bool holdPinPuts = false;
  final List<Completer<bool>> heldPinPuts = <Completer<bool>>[];

  Iterable<(String, String, String)> where(String method, String part) => calls.where((c) => c.$1 == method && c.$2.contains(part));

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
        if (req.method == 'PUT' && path.contains('/account_data/$_pinsType')) {
          pinPuts.add((json.decode(text) as Map).cast<String, Object?>());
          var ok = !failPinPuts;
          if (holdPinPuts) {
            final c = Completer<bool>();
            heldPinPuts.add(c);
            ok = await c.future;
          }
          return ok ? _json(<String, Object?>{}) : _json(<String, Object?>{'errcode': 'M_UNKNOWN', 'error': 'kaputt'}, 500);
        }
        if (path.endsWith('/members')) {
          return _json(<String, Object?>{
            'chunk': <Object?>[
              for (final m in members)
                <String, Object?>{
                  'type': 'm.room.member',
                  'state_key': m,
                  'sender': m,
                  'content': <String, Object?>{'membership': 'join'},
                  'event_id': '\$m${_n++}',
                  'origin_server_ts': 1700000000000 + _n,
                  'room_id': _gr,
                },
            ],
          });
        }
        if (path.endsWith('/messages')) {
          return _json(<String, Object?>{
            'start': 'a',
            'chunk': <Object?>[
              <String, Object?>{
                'type': 'm.room.create',
                'state_key': '',
                'sender': _me,
                'content': <String, Object?>{'room_version': '10'},
                'event_id': '\$create',
                'origin_server_ts': 1,
                'room_id': _gr,
              },
            ],
          });
        }
        if (req.method == 'PUT' && path.contains('/send/')) {
          sends.add((path, text));
          return _json(<String, Object?>{'event_id': '\$sent${sends.length}'});
        }
        if (req.method == 'PUT' || req.method == 'POST') return _json(<String, Object?>{});
        return _json(<String, Object?>{'errcode': 'M_UNRECOGNIZED', 'error': 'nicht vorhanden'}, 404);
      });
}

Future<(_Hs, SdkMatrixGateway)> _signedIn({MemoryKeyValueStore? accountStore}) async {
  final hs = _Hs();
  final dir = await Directory.systemTemp.createTemp('fn_identity703');
  addTearDown(() => dir.delete(recursive: true));
  final g = SdkMatrixGateway(
    keyStore: MemoryKeyStore(),
    dbDirectory: dir.path,
    probe: ServerProbe(client: hs.client),
    databaseOpener: (path, key) => databaseFactoryFfi.openDatabase(path),
    httpClient: hs.client,
    joinOpTimeout: const Duration(milliseconds: 800),
    joinPollInterval: const Duration(hours: 1),
    requireEncryptionForBooks: false,
    encryptionAvailable: true,
    contactRow2Delay: const Duration(seconds: 60),
    accountStore: accountStore,
  );
  _track(g);
  addTearDown(() async {
    if (!hs.release.isCompleted) hs.release.complete();
    for (final c in hs.heldPinPuts) {
      if (!c.isCompleted) c.complete(true);
    }
    await g.close();
  });
  await g.restore();
  await g.login(server: ServerUrl.tryParse('hs.example')!, username: 'n2', password: 'geheim123');
  await _settled();
  await _sync(g, _familySync());
  await _settled();
  return (hs, g);
}

Future<void> _sync(SdkMatrixGateway g, Map<String, Object?> update) async {
  await _quiet(g);
  await g.sdkClient!.handleSync(SyncUpdate.fromJson(<String, Object?>{'next_batch': 'x${DateTime.now().microsecondsSinceEpoch}', ...update}));
}

Matcher _error(GatewayError e) => throwsA(isA<GatewayException>().having((x) => x.error, 'error', e));

const ContactPolicy _rec = ContactPolicy(
  enabled: true,
  contacts: <String, ContactState>{_fremd: ContactState.accepted, _anna: ContactState.accepted, _caro: ContactState.accepted},
  groups: <String>{_gr},
);

class _Env {
  _Env(this.hs, this.g, this.kv);
  final _Hs hs;
  final SdkMatrixGateway g;
  final MemoryKeyValueStore? kv;

  /// Gesetzt: Bis zur nächsten frischen Schlüsselabfrage (`debugFreshQueries` steigt) sind die Geräte der Mitglieder unbekannt,
  /// das Senden fragt dann frisch ab (`_prepareGroupSend`: alle anderen Mitglieder `unknown`).
  int? hideAt;
  void forceFresh() => hideAt = g.debugFreshQueries;

  /// Setzt den Hauptschlüssel [uid] im SDK-Client (ohne `/keys/query`).
  void master(String uid, String pub) {
    final c = g.sdkClient!;
    final list = c.userDeviceKeys[uid] ?? (c.userDeviceKeys[uid] = DeviceKeysList(uid, c));
    list.crossSigningKeys
      ..clear()
      ..[pub] = CrossSigningKey.fromJson(<String, Object?>{
        'user_id': uid,
        'usage': <String>['master'],
        'keys': <String, String>{'ed25519:$pub': pub},
      }, c);
  }

  /// Ein Gerät [uid] (nicht gesperrt), damit Sperren und Entsperren sichtbar werden.
  void device(String uid) {
    final c = g.sdkClient!;
    final list = c.userDeviceKeys[uid] ?? (c.userDeviceKeys[uid] = DeviceKeysList(uid, c));
    list.deviceKeys['D1'] = DeviceKeys.fromJson(<String, Object?>{
      'user_id': uid,
      'device_id': 'D1',
      'algorithms': <String>['m.olm.v1.curve25519-aes-sha2', 'm.megolm.v1.aes-sha2'],
      'keys': <String, String>{'ed25519:D1': 'ED25519KEY', 'curve25519:D1': 'CURVEKEY'},
      'signatures': <String, Object?>{
        uid: <String, String>{'ed25519:D1': 'SIGNATURE'},
      },
    }, c);
  }

  bool deviceBlocked(String uid) => g.sdkClient!.userDeviceKeys[uid]!.deviceKeys['D1']!.blocked;

  Future<void> settle(Map<String, Object?> update) async {
    await _sync(g, update);
    await _settled();
  }

  /// Ein Sync ohne Mitgliederänderung: löst den Abgleich der Gruppen und der Familie aus.
  Future<void> nudge() => settle(<String, Object?>{
        'account_data': <String, Object?>{'events': <Object?>[<String, Object?>{'type': 'x.kick', 'content': <String, Object?>{'n': _n++}}]},
      });

  /// Mitgliedschaft [membership] von [uid] im Familienraum (`knock`, `invite`, `join`, `leave`).
  Future<void> fam(String uid, String membership) => settle(<String, Object?>{
        'rooms': <String, Object?>{
          'join': <String, Object?>{
            _familyRoom: <String, Object?>{
              'state': <String, Object?>{
                'events': <Object?>[_memberEvent(uid, membership, sender: membership == 'invite' ? _me : null)],
              },
            },
          },
        },
      });

  /// Der Server liefert die Kontodaten `identity_pins` (Echo oder Eintrag eines anderen Geräts).
  Future<void> serverPins(Map<String, String> pins) => settle(<String, Object?>{
        'account_data': <String, Object?>{
          'events': <Object?>[<String, Object?>{'type': _pinsType, 'content': pins}],
        },
      });

  /// Meldet das Gateway nach `logout` neu an (neue Sitzung, neuer Client) und baut die Familie neu auf.
  Future<void> relogin() async {
    hs.resetSyncs();
    await g.login(server: ServerUrl.tryParse('hs.example')!, username: 'n2', password: 'geheim123');
    await _settled();
    await _sync(g, _familySync());
    await _settled();
  }

  FamilyMember? fm(String uid) => g.family?.member(uid);
  IdentityStatus? famIdentity(String uid) => fm(uid)?.identity;

  Future<IdentityStatus?> groupIdentity(String uid) async {
    final list = await g.groupMembers(_gr);
    return list.where((m) => m.userId == uid).map((GroupMember m) => m.identity).firstOrNull;
  }

  int get groupSends => hs.sends.where((s) => s.$1.contains(_gr)).length;
  int get puts => hs.pinPuts.length;

  /// Wartet, bis [n] Schreibvorgänge gehalten sind.
  Future<void> waitHeld(int n) async {
    final sw = Stopwatch()..start();
    while (hs.heldPinPuts.length < n) {
      if (sw.elapsed > const Duration(seconds: 10)) fail('Schreibvorgang Nr. $n nicht angekommen');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  /// Startet [acceptIdentityChange] bei gehaltenem Schreiben; [nr] ist die Nummer des Schreibvorgangs, der dadurch gehalten
  /// wird. `out` liefert den Ausgang (`null` = Erfolg, sonst der Fehler); als Feld eines Records, damit `await` nicht wartet.
  Future<({Future<Object?> out})> acceptHeld(String uid, int nr) async {
    hs.holdPinPuts = true;
    final f = g.acceptIdentityChange(uid).then<Object?>((_) => null, onError: (Object x) => x);
    await waitHeld(nr);
    return (out: f);
  }
}

void expectNotFound(Object? out, String reason) {
  expect(out, isA<GatewayException>().having((x) => x.error, 'error', GatewayError.notFound), reason: reason);
}

/// Antwort auf ein gehaltenes Schreiben der Pin-Map (Erfolg), für die Tests zu #711.
class _Answer {
  _Answer(this._c);
  final Completer<bool> _c;
  void complete() => _c.complete(true);
}

void main() {
  setUpAll(sqfliteFfiInit);

  const klopf = '@klopf:hs.example';
  const geladen = '@geladen:hs.example';
  const k1 = 'KEYONE00000000000000000000000000000000000000';
  const k2 = 'KEYTWO00000000000000000000000000000000000000';
  const k3 = 'KEYTHREE000000000000000000000000000000000000';
  const k4 = 'KEYFOUR0000000000000000000000000000000000000';

  /// Gruppe [group] eingestuft (Außensitzung als Fake), lokale Ablage mit [store] aktiv, [local] als vorhandene lokale Pins.
  Future<_Env> env({bool store = true, List<String>? group, Map<String, String>? local, bool open = false, bool session = false}) async {
    MemoryKeyValueStore? kv;
    if (store) {
      kv = MemoryKeyValueStore();
      if (local != null) kv.data[LocalIdentityPins.storeKey] = json.encode(<String, Object?>{'user_id': _me, 'pins': local});
    }
    final (hs, g) = await _signedIn(accountStore: kv);
    g.setContactPolicy(_rec);
    late final _Env e;
    // Geräte erreichbar, außer nach `forceFresh` bis zur nächsten frischen Abfrage.
    g.debugDevicesOf = (id) => e.hideAt != null && g.debugFreshQueries == e.hideAt ? null : <bool>[true];
    final port = FakeOutboundSessionPort();
    g.debugOutboundPort = port;
    final members = group ?? <String>[_me, klopf];
    hs.members = members;
    e = _Env(hs, g, kv);
    await e.settle(_groupJoined(_gr, members: members));
    expect(g.debugGroups.keys, contains(_gr), reason: 'Gruppe eingestuft');
    if (session) port.createSession(_gr, members.toSet());
    if (open) {
      await g.openThread(_gr);
      await _settled();
    }
    return e;
  }

  group('#703: Kennungen im Familienraum ohne Beitritt wie Fremde (Gruppen-Pin statt Konto-Pin)', () {
    test('1: angeklopft und eingeladen: Gruppen-Pin, späterer Schlüsselwechsel ⇒ changed, Akzeptieren schreibt keine Kontodaten', () async {
      final e = await env(group: <String>[_me, klopf, geladen]);
      await e.fam(klopf, 'knock');
      await e.fam(geladen, 'invite');
      e.master(klopf, k1);
      e.master(geladen, k1);
      await e.nudge();
      expect(e.g.localIdentityPins[klopf], k1, reason: 'lokaler Gruppen-Pin');
      expect(e.g.localIdentityPins[geladen], k1);
      expect(await e.groupIdentity(klopf), IdentityStatus.pinned);
      expect(await e.groupIdentity(geladen), IdentityStatus.pinned);
      e.master(klopf, k2);
      e.master(geladen, k2);
      await e.nudge();
      expect(await e.groupIdentity(klopf), IdentityStatus.changed);
      expect(await e.groupIdentity(geladen), IdentityStatus.changed);
      expect(e.g.debugIdentityChanged, containsAll(<String>[klopf, geladen]));
      await e.g.acceptIdentityChange(klopf);
      await e.g.acceptIdentityChange(geladen);
      expect(e.g.debugIdentityChanged, isNot(contains(klopf)));
      expect(e.g.debugIdentityChanged, isNot(contains(geladen)));
      expect(e.g.localIdentityPins[klopf], k2);
      expect(e.g.localIdentityPins[geladen], k2);
      expect(e.hs.pinPuts, isEmpty, reason: 'kein Konto-Pin: nichts in den Kontodaten');
    });

    test('2: Spiegel der Kontodaten: lokale Pins nicht beigetretener Kennungen bleiben draußen', () async {
      final e = await env(group: <String>[_me, klopf, geladen, _cara], local: <String, String>{klopf: k1, geladen: k1});
      await e.fam(klopf, 'knock');
      await e.fam(geladen, 'invite');
      e.master(_cara, k1);
      await e.fam(_cara, 'join'); // erster Kontakt von Cara schreibt den Spiegel
      expect(e.hs.pinPuts, isNotEmpty);
      expect(e.hs.pinPuts.last, <String, Object?>{_cara: k1}, reason: 'ohne Fix stünden klopf und geladen im Spiegel');
    });

    test('3: Beitritt: der Gruppen-Pin bleibt die Grundlinie (Wechsel vor dem Beitritt ⇒ changed) und kommt bei gleichem Schlüssel in den Spiegel', () async {
      final e = await env(group: <String>[_me, klopf, geladen]);
      await e.fam(klopf, 'knock');
      await e.fam(geladen, 'invite');
      e.master(klopf, k1);
      e.master(geladen, k1);
      await e.nudge();
      e.master(klopf, k2); // Wechsel vor dem Beitritt
      await e.nudge();
      expect(e.puts, 0);
      await e.fam(klopf, 'join');
      expect(e.famIdentity(klopf), IdentityStatus.changed, reason: 'der Gruppen-Pin ist die Grundlinie');
      expect(e.g.localIdentityPins[klopf], k1);
      expect(e.hs.pinPuts.any((b) => b.containsKey(klopf)), isFalse, reason: 'geänderter Schlüssel wird nicht gespiegelt');
      await e.fam(geladen, 'join'); // ohne Wechsel
      expect(e.famIdentity(geladen), IdentityStatus.pinned);
      expect(e.hs.pinPuts, isNotEmpty);
      expect(e.hs.pinPuts.last[geladen], k1, reason: 'der Spiegel schreibt den Pin einmal');
      final n = e.puts;
      await e.nudge();
      await e.nudge();
      expect(e.puts, n, reason: 'einmal je Sitzung und Mitglied');
    });

    test('4: Beitritt ohne lokale Ablage: der Sitzungs-Pin bleibt die Grundlinie', () async {
      final e = await env(store: false);
      await e.fam(klopf, 'knock');
      e.master(klopf, k1);
      await e.nudge();
      expect(e.g.debugContactSessionPinIds, contains(klopf));
      e.master(klopf, k2);
      await e.nudge();
      await e.fam(klopf, 'join');
      expect(e.famIdentity(klopf), IdentityStatus.changed, reason: 'ohne Fix gälte der gerade gesehene Schlüssel als erster');
    });

    for (final status in <String>['knock', 'invite']) {
      test('5/6: Rückweg ($status): Zurückziehen oder Ablehnen; der im Familienraum entstandene Pin bleibt die Grundlinie, ein Wechsel dort wird nicht vergessen', () async {
        final e = await env();
        await e.fam(klopf, status);
        e.master(klopf, k1);
        await e.nudge(); // Pin entsteht im Familienraum
        expect(e.g.localIdentityPins[klopf], k1);
        await e.fam(klopf, 'leave');
        e.master(klopf, k2);
        await e.nudge();
        expect(e.g.debugIdentityChanged, contains(klopf));
        expect(e.g.localIdentityPins[klopf], k1);

        // Wechsel noch im Familienraum, danach Zurückziehen
        final e2 = await env();
        await e2.fam(klopf, status);
        e2.master(klopf, k1);
        await e2.nudge();
        e2.master(klopf, k2);
        await e2.nudge();
        expect(e2.g.debugIdentityChanged, contains(klopf), reason: 'ohne Fix: keine Auswertung im Familienraum');
        await e2.fam(klopf, 'leave');
        expect(e2.g.debugIdentityChanged, contains(klopf));
      });
    }

    test('7: Austritt und erneutes Anklopfen: der Familien-Pin bleibt die Grundlinie', () async {
      final e = await env(group: <String>[_me, _ben], local: <String, String>{_ben: k1});
      e.master(_ben, k1);
      await e.nudge();
      await e.fam(_ben, 'leave');
      await e.fam(_ben, 'knock');
      e.master(_ben, k2);
      await e.nudge();
      expect(e.g.debugIdentityChanged, contains(_ben), reason: 'ohne Fix: Kennung im Familienraum wird nicht ausgewertet');
    });

    // Gemeinsame Quelle „in dieser Sitzung akzeptiert“ (Tests 8 bis 15, 32, 33).
    Future<_Env> fremdAkzeptiert(String uid, {bool store = true, bool anklopfen = true}) async {
      final e = await env(store: store, group: <String>[_me, uid], open: true, session: true);
      if (anklopfen) await e.fam(uid, 'knock');
      e.master(uid, k1);
      await e.nudge();
      e.master(uid, k2);
      await e.nudge();
      await e.g.acceptIdentityChange(uid); // Fremden-Zweig
      await e.settle(<String, Object?>{});
      return e;
    }

    for (final uid in <String>[klopf, _anna]) {
      test('8/9: ersetzter Schlüssel kehrt nach Beitritt und Akzeptieren in der Familie zurück ($uid): changed, nichts gesendet', () async {
        final e = await fremdAkzeptiert(uid);
        await e.fam(uid, 'join');
        expect(e.famIdentity(uid), IdentityStatus.pinned, reason: 'k2 ist in der Sitzung akzeptiert');
        e.master(uid, k3);
        await e.nudge();
        expect(e.famIdentity(uid), IdentityStatus.changed);
        await e.g.acceptIdentityChange(uid); // Familienzweig
        await e.settle(<String, Object?>{});
        expect(e.famIdentity(uid), IdentityStatus.pinned);
        e.master(uid, k2); // Schlüssel wieder k2, ohne Sync: frische Erreichbarkeit vor dem Abgleich der Familie
        e.forceFresh();
        await expectLater(e.g.sendMessage('Hallo', threadId: _gr), _error(GatewayError.peerNotReachable));
        expect(e.groupSends, 0);
        expect(e.g.debugIdentityChanged, contains(uid));
        await e.nudge();
        expect(e.famIdentity(uid), IdentityStatus.changed, reason: 'auch die Familienliste zeigt nach dem Abgleich „geändert“');
      });
    }

    test('10/11: nach dem Akzeptieren im Familienzweig setzt eine frische Erreichbarkeit das Mitglied nicht wieder auf geändert; nach dem Austritt gilt der dort akzeptierte Schlüssel', () async {
      final e = await fremdAkzeptiert(klopf);
      await e.fam(klopf, 'join');
      e.master(klopf, k3);
      await e.nudge();
      await e.g.acceptIdentityChange(klopf);
      await e.settle(<String, Object?>{});
      e.forceFresh();
      await e.g.sendMessage('Hallo', threadId: _gr); // frische Abfrage, k3 ist der akzeptierte Schlüssel
      expect(e.groupSends, 1);
      expect(e.g.debugIdentityChanged, isNot(contains(klopf)));
      expect(await e.groupIdentity(klopf), isNot(IdentityStatus.changed));
      expect(e.famIdentity(klopf), IdentityStatus.pinned);
      await e.fam(klopf, 'leave');
      expect(e.g.debugIdentityChanged, isNot(contains(klopf)), reason: 'k3 gilt, nicht der frühere Vorrang-Pin k2');
      e.master(klopf, k2);
      await e.nudge();
      expect(e.g.debugIdentityChanged, contains(klopf), reason: 'Rückkehr zu k2 ist ein Wechsel');
    });

    test('12: ohne Ablage: Kontodaten eines anderen Geräts überstimmen den in dieser Sitzung akzeptierten Schlüssel nicht; erneutes Akzeptieren gilt', () async {
      final e = await fremdAkzeptiert(klopf, store: false);
      await e.fam(klopf, 'join');
      e.master(klopf, k3);
      await e.serverPins(<String, String>{klopf: k3});
      expect(e.famIdentity(klopf), IdentityStatus.changed, reason: 'A = k2 geht vor den Kontodaten');
      e.forceFresh();
      await expectLater(e.g.sendMessage('Hallo', threadId: _gr), _error(GatewayError.peerNotReachable));
      expect(e.groupSends, 0);
      await e.g.acceptIdentityChange(klopf);
      await e.settle(<String, Object?>{});
      expect(e.famIdentity(klopf), IdentityStatus.pinned);
      e.forceFresh();
      await e.g.sendMessage('Hallo', threadId: _gr);
      expect(e.groupSends, 1);
    });

    test('13: frische Erreichbarkeit führt ein beigetretenes Mitglied nicht in den Fremden-Zweig: sein vorgemerkter Pin bleibt und wird geschrieben (ohne Ablage)', () async {
      final e = await env(store: false, open: true, session: true);
      await e.fam(klopf, 'knock');
      e.master(klopf, k1);
      await e.nudge(); // Sitzungs-Pin
      e.hs.failPinPuts = true;
      await e.fam(klopf, 'join'); // der Spiegel scheitert, der Pin bleibt vorgemerkt
      expect(e.puts, greaterThan(0));
      e.forceFresh();
      await e.g.sendMessage('Hallo', threadId: _gr); // frische Abfrage über `_lockedByIdentity`
      e.hs.failPinPuts = false;
      final before = e.puts;
      e.master(_cara, k1);
      await e.fam(_cara, 'join'); // erster Pin von Cara löst das nächste Schreiben aus
      expect(e.puts, greaterThan(before));
      expect(e.hs.pinPuts[before][klopf], k1, reason: 'das nächste gelingende Schreiben trägt den vorgemerkten Pin; ohne (ii) entfiele er');
    });

    test('13b: Spiegel einmal je Sitzung und Mitglied, auch über Austritt und Wiederbeitritt (ohne Echo der Kontodaten)', () async {
      final e = await env(local: <String, String>{klopf: k1});
      e.master(klopf, k1);
      await e.fam(klopf, 'knock');
      final counts = <int>[];
      for (var i = 0; i < 3; i++) {
        await e.fam(klopf, 'join');
        counts.add(e.puts);
        await e.fam(klopf, 'leave');
        await e.fam(klopf, 'knock');
      }
      expect(counts, <int>[1, 1, 1]);
    });

    test('13a: ein Schreiben nach dem Austritt und vor dem Echo trägt den im Familienzweig akzeptierten Schlüssel, nicht den alten Kontodaten-Wert (ohne Ablage)', () async {
      final e = await env(store: false, group: <String>[_me, _ben]);
      await e.serverPins(<String, String>{_ben: k1});
      e.master(_ben, k1);
      await e.nudge();
      e.master(_ben, k3);
      await e.nudge();
      await e.g.acceptIdentityChange(_ben); // Familienzweig, schreibt ben: k3
      await e.fam(_ben, 'leave');
      e.master(_cara, k1);
      await e.fam(_cara, 'join'); // schreibt die Pin-Map erneut
      expect(e.hs.pinPuts.last[_ben], k3, reason: 'ohne forgetPending-Ausnahme ginge der alte Wert k1 zurück');
    });

    for (final echo in <bool>[false, true]) {
      test('14/15: Wiederbeitritt (Kontodaten-Echo: $echo): der zuletzt im Fremden-Zweig akzeptierte Schlüssel gilt, nicht der frühere aus dem Familienzweig', () async {
        final e = await env(store: !echo, group: <String>[_me, klopf], open: false);
        e.master(klopf, k1);
        await e.fam(klopf, 'join');
        if (echo) await e.serverPins(<String, String>{klopf: k1}); // ohne Ablage: Echo des ersten Schreibens (G2)
        e.master(klopf, k3);
        await e.nudge();
        await e.g.acceptIdentityChange(klopf); // Familienzweig: k3
        await e.settle(<String, Object?>{});
        await e.fam(klopf, 'leave');
        await e.fam(klopf, 'knock');
        e.master(klopf, k4);
        await e.nudge();
        await e.g.acceptIdentityChange(klopf); // Fremden-Zweig: k4
        if (echo) await e.serverPins(<String, String>{klopf: k3}); // Echo des überholten eigenen Schreibens (k3)
        await e.fam(klopf, 'join');
        expect(e.famIdentity(klopf), IdentityStatus.pinned);
        e.master(_cara, k1);
        await e.fam(_cara, 'join');
        expect(e.hs.pinPuts.last[klopf], k4, reason: 'das nächste Schreiben trägt den zuletzt akzeptierten Schlüssel');
        e.master(klopf, k3);
        await e.nudge();
        expect(e.famIdentity(klopf), IdentityStatus.changed);
      });
    }

    for (final store in <bool>[false, true]) {
      for (final uid in <String>[klopf, _anna]) {
        for (final eintrag in <bool>[false, true]) {
          for (final frisch in <bool>[false, true]) {
            test('16 bis 31: ersetzter Schlüssel kehrt beim Beitritt zurück (Ablage $store, $uid, Kontodaten-Eintrag $eintrag, frische Abfrage $frisch): geändert, nichts gesendet', () async {
              final e = await env(store: store, group: <String>[_me, uid], open: true, session: true);
              if (uid == klopf) await e.fam(klopf, 'knock');
              e.master(uid, k1);
              await e.nudge();
              if (eintrag) await e.serverPins(<String, String>{uid: k1});
              e.master(uid, k2);
              await e.nudge();
              await e.g.acceptIdentityChange(uid);
              await e.settle(<String, Object?>{});
              if (frisch) {
                await e.fam(uid, 'join');
                e.master(uid, k1); // ohne Sync: die frische Abfrage sieht k1
                e.forceFresh();
              } else {
                e.master(uid, k1);
                await e.fam(uid, 'join');
                expect(e.famIdentity(uid), IdentityStatus.changed);
              }
              await expectLater(e.g.sendMessage('Hallo', threadId: _gr), _error(GatewayError.peerNotReachable));
              expect(e.groupSends, 0);
              expect(e.g.debugIdentityChanged, contains(uid));
            });
          }
        }
      }
    }

    for (final store in <bool>[false, true]) {
      test('32/33: Austritt nach dem Akzeptieren im Familienzweig (Ablage $store): Rückkehr zum früheren Schlüssel ist ein Wechsel, auch nach erneutem Anklopfen', () async {
        final e = await env(store: store);
        e.master(klopf, k1);
        await e.fam(klopf, 'join');
        if (!store) await e.serverPins(<String, String>{klopf: k1}); // Echo des ersten Schreibens (G2)
        e.master(klopf, k3);
        await e.nudge();
        await e.g.acceptIdentityChange(klopf);
        await e.settle(<String, Object?>{});
        await e.fam(klopf, 'leave');
        expect(e.g.debugIdentityChanged, isNot(contains(klopf)));
        e.master(klopf, k2);
        await e.nudge();
        expect(e.g.debugIdentityChanged, contains(klopf));
        await e.fam(klopf, 'knock');
        expect(e.g.debugIdentityChanged, contains(klopf));
      });
    }

    test('34: Austritt mit noch nicht geschriebenem ersten Pin (ohne Ablage): er bleibt als Sitzungs-Pin die Grundlinie und wird nicht für ein Nicht-Mitglied geschrieben', () async {
      final e = await env(store: false, group: <String>[_me, _ben]);
      e.hs.failPinPuts = true;
      e.master(_ben, k1);
      await e.nudge(); // erster Pin von Ben (Familienzweig), das Schreiben scheitert
      expect(e.puts, greaterThan(0));
      e.master(_ben, k2); // der Schlüssel wechselt, bevor die Kennung zum ersten Mal im Fremden-Zweig ausgewertet wird
      await e.fam(_ben, 'leave');
      expect(e.g.debugIdentityChanged, contains(_ben), reason: 'k1 bleibt als Sitzungs-Pin Grundlinie (ohne Übernahme gälte k2 als erster)');
      e.hs.failPinPuts = false;
      e.master(_cara, k1);
      await e.fam(_cara, 'join'); // erster Pin von Cara schreibt
      expect(e.hs.pinPuts.last.keys, <String>[_cara], reason: 'Ben ist kein Mitglied mehr');
    });

    test('35: zwei Beitritte im selben Abgleich: beide Pins erreichen den Spiegel', () async {
      final e = await env(group: <String>[_me, klopf, geladen], local: <String, String>{klopf: k1, geladen: k1});
      await e.fam(klopf, 'knock');
      await e.fam(geladen, 'invite');
      e.master(klopf, k1);
      e.master(geladen, k1);
      await e.nudge();
      await e.settle(<String, Object?>{
        'rooms': <String, Object?>{
          'join': <String, Object?>{
            _familyRoom: <String, Object?>{
              'state': <String, Object?>{'events': <Object?>[_memberEvent(klopf, 'join'), _memberEvent(geladen, 'join')]},
            },
          },
        },
      });
      await e.nudge();
      await e.nudge();
      expect(e.hs.pinPuts.last.keys, containsAll(<String>[klopf, geladen]), reason: 'ohne !_pinsPersisting nur einer');
      final n = e.puts;
      await e.nudge();
      expect(e.puts, n);
    });

    test('36: Obergrenze 500: der Pin einer nicht beigetretenen Kennung zählt mit', () async {
      // Reihenfolge: Anna vor Klopf. Sonst zählte die Auswertung den bestehenden Pin von klopf im selben Lauf fort, auch wenn der Bestand
      // ihn nicht mitzählt (die Mutation `_isFamilyId` im Bestand bliebe unbemerkt).
      final e = await env(group: <String>[_me, _anna, klopf], local: <String, String>{klopf: k1});
      await e.fam(klopf, 'knock');
      e.g.debugSeedSessionPins(<String>[for (var i = 0; i < 499; i++) '@p$i:hs.example']);
      e.master(klopf, k1);
      e.master(_anna, k1);
      await e.nudge();
      expect(e.g.debugGroupIdentity[_anna], IdentityStatus.unknown, reason: '499 Fremde + klopf = 500: voll');
      expect(e.g.debugGroupIdentity[klopf], IdentityStatus.pinned, reason: 'bestehende Pins werden weiter ausgewertet');
    });
  });

  // ---------------------------------------------------------------------------------------------------------------------
  // Nebenläufigkeit (N) und Gerätesperre (S): Akzeptieren im Familienzweig wartet auf den Server; danach gilt nichts mehr als
  // geprüft. Jedes Szenario hat ein Gerät des Mitglieds und prüft die Sperre direkt nach der Antwort, vor jedem Abgleich.
  group('#703: Nebenläufigkeit beim Akzeptieren im Familienzweig (N1 bis N20) und Gerätesperre (S1 bis S8)', () {
    /// Beigetretenes Mitglied [uid] mit Gerät, Hauptschlüssel k1 (Pin entsteht im Familienzweig), in der Gruppe, Gruppe offen.
    Future<_Env> famEnv(String uid, {required bool store}) async {
      final e = await env(store: store, group: <String>[_me, uid], open: true, session: true);
      e.device(uid);
      e.master(uid, k1);
      await e.fam(uid, 'join');
      expect(e.famIdentity(uid), IdentityStatus.pinned);
      // Ohne Ablage steht der erste Pin nach dem erfolgreichen Schreiben nur in den Kontodaten, bis deren Echo da ist (G2).
      if (!store) await e.serverPins(<String, String>{uid: k1});
      return e;
    }

    /// Wechsel auf [pub] samt Abgleich: Mitglied „geändert“, Gerät gesperrt.
    Future<void> change(_Env e, String uid, String pub) async {
      e.master(uid, pub);
      await e.nudge();
    }

    Future<void> send(_Env e) => e.g.sendMessage('Hallo', threadId: _gr);

    for (final store in <bool>[true, false]) {
      for (final uid in <String>[klopf, _anna]) {
        final tag = '(Ablage $store, $uid)';

        test('N7/N8: Akzeptieren im Familienzweig, Antwort kommt ohne Zwischenfall $tag: akzeptiert wie bisher', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          expect(e.famIdentity(uid), IdentityStatus.changed);
          expect(e.deviceBlocked(uid), isTrue);
          final h = await e.acceptHeld(uid, 1);
          e.hs.holdPinPuts = false;
          expect(e.famIdentity(uid), IdentityStatus.changed, reason: 'vor der Antwort weiter geändert');
          e.hs.heldPinPuts.last.complete(true);
          expect(await h.out, isNull);
          expect(e.deviceBlocked(uid), isFalse, reason: 'entsperrt');
          await e.settle(<String, Object?>{});
          expect(e.famIdentity(uid), IdentityStatus.pinned);
          if (store) expect(e.g.localIdentityPins[uid], k3);
          e.forceFresh();
          await send(e);
          expect(e.groupSends, 1);
        });

        test('N9/N10 und S1/S2: Schlüssel wechselt während des Akzeptierens $tag: nichts gilt als akzeptiert, die Antwort entsperrt nicht', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h = await e.acceptHeld(uid, 1);
          e.hs.holdPinPuts = false;
          await change(e, uid, k4);
          e.hs.heldPinPuts.last.complete(true);
          expectNotFound(await h.out, 'ohne Schlüsselprüfung: kein Fehler');
          expect(e.deviceBlocked(uid), isTrue, reason: 'S: direkt nach der Antwort, vor jedem Abgleich, weiter gesperrt');
          await e.settle(<String, Object?>{});
          expect(e.famIdentity(uid), IdentityStatus.changed);
          if (store) expect(e.g.localIdentityPins[uid], k1);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
          // S2: Echo k3, Schlüssel wieder k3 ⇒ weiter geändert und gesperrt, erneutes Akzeptieren gilt.
          await e.serverPins(<String, String>{uid: k3});
          await change(e, uid, k3);
          expect(e.famIdentity(uid), IdentityStatus.changed);
          expect(e.deviceBlocked(uid), isTrue);
          await e.g.acceptIdentityChange(uid);
          await e.settle(<String, Object?>{});
          expect(e.famIdentity(uid), IdentityStatus.pinned);
          expect(e.deviceBlocked(uid), isFalse);
        });

        test('N11/N12 und S3/S4: Austritt während des Akzeptierens $tag: nichts gilt als akzeptiert, die Antwort entsperrt nicht', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h = await e.acceptHeld(uid, 1);
          e.hs.holdPinPuts = false;
          await e.fam(uid, 'leave');
          e.hs.heldPinPuts.last.complete(true);
          expectNotFound(await h.out, 'ohne Prüfung der Mitgliedschaft: kein Fehler');
          expect(e.deviceBlocked(uid), isTrue, reason: 'direkt nach der Antwort weiter gesperrt');
          await e.nudge();
          expect(e.g.debugIdentityChanged, contains(uid), reason: 'weiter geändert (auch ohne Ablage: der Sitzungs-Pin trägt k1)');
          if (store) expect(e.g.localIdentityPins[uid], k1);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
        });

        test('S5/S6: Schlüssel kehrt während des Akzeptierens zur Grundlinie zurück $tag: die Antwort entsperrt nicht', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h = await e.acceptHeld(uid, 1);
          e.hs.holdPinPuts = false;
          await change(e, uid, k1); // wegen der Sperre weiter geändert
          expect(e.famIdentity(uid), IdentityStatus.changed);
          e.hs.heldPinPuts.last.complete(true);
          expectNotFound(await h.out, 'Schlüssel ist nicht mehr der bestätigte');
          expect(e.deviceBlocked(uid), isTrue);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
        });

        test('N1 bis N4 und S7: späte Antwort nach Austritt und neuerem Akzeptieren im Fremden-Zweig $tag: der neuere Schlüssel gilt, die Antwort entsperrt nicht', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h = await e.acceptHeld(uid, 1);
          e.hs.holdPinPuts = false;
          await e.fam(uid, 'leave');
          await change(e, uid, k4);
          await e.g.acceptIdentityChange(uid); // Fremden-Zweig: k4
          await e.settle(<String, Object?>{});
          await change(e, uid, k3); // Schlüssel wieder k3: erneut gesperrt
          expect(e.deviceBlocked(uid), isTrue);
          e.hs.heldPinPuts.last.complete(true);
          expectNotFound(await h.out, 'das erste Akzeptieren ist überholt');
          expect(e.deviceBlocked(uid), isTrue, reason: 'S7: die späte Antwort entsperrt nicht');
          await e.nudge();
          expect(e.g.debugIdentityChanged, contains(uid));
          if (store) expect(e.g.localIdentityPins[uid], k4);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
        });

        test('N15/N16 und S8: zwei Bestätigungen, der Schlüssel kehrt vor der späten ersten Antwort zurück $tag: nur der Zähler erkennt es', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h1 = await e.acceptHeld(uid, 1);
          await change(e, uid, k4);
          final h2 = await e.acceptHeld(uid, 2);
          e.hs.holdPinPuts = false;
          e.hs.heldPinPuts.last.complete(true);
          expect(await h2.out, isNull, reason: 'die zweite Bestätigung gilt');
          await e.settle(<String, Object?>{});
          expect(e.famIdentity(uid), IdentityStatus.pinned);
          await change(e, uid, k3); // passt zur ersten Bestätigung, Gerät erneut gesperrt
          expect(e.deviceBlocked(uid), isTrue);
          e.hs.heldPinPuts.first.complete(true);
          expectNotFound(await h1.out, 'ohne Zähler: kein Fehler, k3 gälte wieder');
          expect(e.deviceBlocked(uid), isTrue, reason: 'S8: die späte erste Antwort entsperrt nicht');
          await e.settle(<String, Object?>{});
          expect(e.famIdentity(uid), IdentityStatus.changed);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
        });

        test('N17/N18: Akzeptieren im Fremden-Zweig während des Wartens, danach Wiederbeitritt und Rückkehr des Schlüssels $tag: nur der Zähler erkennt es', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h = await e.acceptHeld(uid, 1);
          e.hs.holdPinPuts = false;
          await e.fam(uid, 'leave');
          await change(e, uid, k4);
          await e.g.acceptIdentityChange(uid); // Fremden-Zweig: k4
          e.master(uid, k3);
          await e.fam(uid, 'join'); // Wiederbeitritt mit k3: Schlüssel passt zur ersten Bestätigung
          expect(e.famIdentity(uid), IdentityStatus.changed);
          e.hs.heldPinPuts.last.complete(true);
          expectNotFound(await h.out, 'ohne Zählen im Fremden-Zweig: kein Fehler');
          expect(e.deviceBlocked(uid), isTrue);
          await e.settle(<String, Object?>{});
          expect(e.famIdentity(uid), IdentityStatus.changed);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
        });

        test('N5/N6: zwei Bestätigungen, die Antwort auf die erste kommt zuletzt $tag: die zweite gilt, das nächste Schreiben trägt k4', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h1 = await e.acceptHeld(uid, 1);
          await change(e, uid, k4);
          final h2 = await e.acceptHeld(uid, 2);
          e.hs.holdPinPuts = false;
          e.hs.heldPinPuts.last.complete(true);
          expect(await h2.out, isNull);
          e.hs.heldPinPuts.first.complete(true);
          expectNotFound(await h1.out, 'überholt');
          await e.serverPins(<String, String>{uid: k3}); // der Server hat k4 zuerst, k3 zuletzt verarbeitet: Echo k3
          expect(e.famIdentity(uid), IdentityStatus.pinned);
          e.master(_cara, k1);
          await e.fam(_cara, 'join'); // nächstes Schreiben
          expect(e.hs.pinPuts.last[uid], k4, reason: 'ohne Vormerken bzw. „eigenen“ Wert: k3 (ohne Ablage)');
          await change(e, uid, k3);
          expect(e.famIdentity(uid), IdentityStatus.changed);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
        });

        test('#711 G7 (a) (D1/D2) $tag: die erste Antwort kommt zuerst, der Server speichert k3 zuletzt: die Sitzung bleibt richtig, das nächste Schreiben trägt k4', () async {
          final e = await famEnv(uid, store: store);
          await change(e, uid, k3);
          final h1 = await e.acceptHeld(uid, 1);
          await change(e, uid, k4);
          final h2 = await e.acceptHeld(uid, 2);
          e.hs.holdPinPuts = false;
          e.hs.heldPinPuts.first.complete(true);
          expectNotFound(await h1.out, 'überholt, A ist noch leer: nichts vorgemerkt');
          e.hs.heldPinPuts.last.complete(true);
          expect(await h2.out, isNull);
          await e.serverPins(<String, String>{uid: k3});
          expect(e.famIdentity(uid), IdentityStatus.pinned, reason: 'die Sitzung bleibt richtig');
          e.master(_cara, k1);
          await e.fam(_cara, 'join');
          expect(e.hs.pinPuts.last[uid], k4, reason: '#711: das Echo k3 ist ein eigener ersetzter Wert und räumt den akzeptierten nicht (vorher ohne Ablage: k3)');
          await change(e, uid, k3);
          expect(e.famIdentity(uid), IdentityStatus.changed);
          await expectLater(send(e), _error(GatewayError.peerNotReachable));
          expect(e.groupSends, 0);
        });
      }

      test('N13: Abmelden während des Akzeptierens (Ablage $store): die Antwort setzt in der neuen Sitzung nichts', () async {
        final e = await famEnv(klopf, store: store);
        await change(e, klopf, k3);
        final h = await e.acceptHeld(klopf, 1);
        e.hs.holdPinPuts = false;
        await e.g.logout();
        e.hs.heldPinPuts.last.complete(true);
        expect(await h.out, isA<GatewayException>());
        expect(e.g.debugContactSessionPinIds, isEmpty);
        expect(e.g.debugIdentityChanged, isEmpty);
      });

      test('N19/N20: eigener Austritt aus der Familie während des Akzeptierens (Ablage $store): nichts gilt als akzeptiert', () async {
        final e = await famEnv(klopf, store: store);
        await change(e, klopf, k3);
        final h = await e.acceptHeld(klopf, 1);
        e.hs.holdPinPuts = false;
        // Eigener Austritt aus dem Familienraum: `family == null`.
        await e.settle(<String, Object?>{
          'rooms': <String, Object?>{
            'leave': <String, Object?>{
              _familyRoom: <String, Object?>{
                'timeline': <String, Object?>{'events': <Object?>[_memberEvent(_me, 'leave')]},
              },
            },
          },
        });
        expect(e.g.family, isNull);
        e.hs.heldPinPuts.last.complete(true);
        expectNotFound(await h.out, 'ohne Prüfung der Mitgliedschaft: kein Fehler');
        expect(e.deviceBlocked(klopf), isTrue);
        if (store) expect(e.g.localIdentityPins[klopf], k1);
      });
    }
  });

  group('#703: weitere Fälle aus der Lösung (D3, N14, Familienwechsel, Sitzungswächter) und Zufallslauf Z', () {
    test('#711 G7 (b) (D3; ohne Ablage): Spiegel-Schreiben unterwegs, dann Akzeptieren, der Server verarbeitet den Spiegel zuletzt: die Sitzung bleibt richtig, das nächste Schreiben trägt k3', () async {
      final e = await env(store: false, group: <String>[_me, klopf], open: true, session: true);
      e.master(klopf, k1);
      e.hs.holdPinPuts = true;
      await e.fam(klopf, 'join'); // Erstpin: Schreiben Nr. 1 wird gehalten
      await e.waitHeld(1);
      e.master(klopf, k3);
      await e.nudge();
      expect(e.famIdentity(klopf), IdentityStatus.changed);
      final h = await e.acceptHeld(klopf, 2);
      e.hs.holdPinPuts = false;
      e.hs.heldPinPuts[1].complete(true); // Antwort auf das Akzeptieren zuerst
      expect(await h.out, isNull);
      e.hs.heldPinPuts[0].complete(true);
      await e.serverPins(<String, String>{klopf: k1}); // der Server hat den Spiegel zuletzt verarbeitet
      expect(e.famIdentity(klopf), IdentityStatus.pinned, reason: 'die Sitzung bleibt richtig');
      e.master(_cara, k1);
      await e.fam(_cara, 'join');
      expect(e.hs.pinPuts.last[klopf], k3, reason: '#711: vorher (auf main und mit #703) trug das Schreiben den ersetzten Schlüssel k1');
      e.master(klopf, k1);
      await e.nudge();
      expect(e.famIdentity(klopf), IdentityStatus.changed);
      e.forceFresh();
      await expectLater(e.g.sendMessage('Hallo', threadId: _gr), _error(GatewayError.peerNotReachable));
      expect(e.groupSends, 0);
    });

    for (final store in <bool>[true, false]) {
      test('N14: neue Sitzung mit eigenem wartendem Akzeptieren (Ablage $store): die Antwort aus der alten Sitzung setzt nichts, auch bei gleicher Nummer', () async {
        final e = await env(store: store, group: <String>[_me, klopf], open: true, session: true);
        e.master(klopf, k1);
        await e.fam(klopf, 'join');
        if (!store) await e.serverPins(<String, String>{klopf: k1});
        e.master(klopf, k3);
        await e.nudge();
        final h1 = await e.acceptHeld(klopf, 1); // Sitzung 1, Nummer 1
        e.hs.holdPinPuts = false;
        await e.g.logout();
        await e.relogin();
        e.master(klopf, k1);
        await e.fam(klopf, 'join');
        if (!store) await e.serverPins(<String, String>{klopf: k1});
        e.master(klopf, k3);
        await e.nudge();
        expect(e.famIdentity(klopf), IdentityStatus.changed);
        final h2 = await e.acceptHeld(klopf, 2); // Sitzung 2, wieder Nummer 1
        e.hs.holdPinPuts = false;
        e.hs.heldPinPuts[0].complete(true);
        expectNotFound(await h1.out, 'ohne Sitzungsprüfung gälte das alte Akzeptieren in der neuen Sitzung');
        expect(e.famIdentity(klopf), IdentityStatus.changed, reason: 'die alte Antwort setzt nichts');
        e.hs.heldPinPuts[1].complete(true);
        expect(await h2.out, isNull);
        await e.settle(<String, Object?>{});
        expect(e.famIdentity(klopf), IdentityStatus.pinned);
      });
    }

    test('P: Sitzungswächter in _persistPins: die Antwort eines alten Schreibens räumt den vorgemerkten Pin der neuen Sitzung nicht', () async {
      final e = await env(store: false, group: <String>[_me, klopf]);
      e.hs.holdPinPuts = true;
      e.master(klopf, k1);
      await e.fam(klopf, 'join'); // Erstpin: Schreiben Nr. 1 gehalten (Sitzung 1)
      await e.waitHeld(1);
      e.hs.holdPinPuts = false;
      await e.g.logout();
      await e.relogin();
      e.master(klopf, k1);
      await e.fam(klopf, 'join'); // Sitzung 2: gleicher Erstpin vorgemerkt, Schreiben läuft noch nicht (altes Schreiben hält)
      e.hs.heldPinPuts[0].complete(true); // alte Antwort
      await _settled();
      e.master(_cara, k1);
      await e.fam(_cara, 'join'); // nächstes Schreiben der neuen Sitzung
      expect(e.hs.pinPuts.last[klopf], k1, reason: 'ohne Sitzungswächter räumte die alte Antwort den vorgemerkten Pin');
    });

    for (final store in <bool>[true, false]) {
      test('Wechsel in eine andere Familie (Ablage $store, Zeile C22): der im Familienzweig akzeptierte Schlüssel bleibt Grundlinie', () async {
        const fam2 = '!familie2:hs.example';
        final e = await env(store: store, group: <String>[_me, _ben]);
        e.master(_ben, k1);
        await e.nudge();
        if (!store) await e.serverPins(<String, String>{_ben: k1});
        e.master(_ben, k3);
        await e.nudge();
        await e.g.acceptIdentityChange(_ben);
        await e.settle(<String, Object?>{});
        expect(e.famIdentity(_ben), IdentityStatus.pinned);
        e.hs.members = <String>[_me, _cara]; // die Mitgliederliste der neuen Familie (der Harness liefert sie für jeden Raum)
        await e.settle(<String, Object?>{
          'account_data': <String, Object?>{
            'events': <Object?>[
              <String, Object?>{'type': 'de.inneso.familynexus.family', 'content': <String, Object?>{'room_id': fam2}},
            ],
          },
          'rooms': <String, Object?>{
            'leave': <String, Object?>{
              _familyRoom: <String, Object?>{
                'timeline': <String, Object?>{'events': <Object?>[_memberEvent(_me, 'leave')]},
              },
            },
            'join': <String, Object?>{
              fam2: <String, Object?>{
                'state': <String, Object?>{
                  'events': <Object?>[
                    _state('m.room.create', _me, <String, Object?>{'room_version': '10'}),
                    _state('m.room.encryption', _me, <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'}),
                    _state('m.room.name', _me, <String, Object?>{'name': 'Andere Familie'}),
                    _state('m.room.power_levels', _me, <String, Object?>{'users': <String, int>{_me: 100}, 'users_default': 0, 'state_default': 50}),
                    _memberEvent(_me, 'join'),
                    _memberEvent(_cara, 'join'),
                  ],
                },
              },
            },
          },
        });
        expect(e.g.family?.member(_ben), isNull, reason: 'Ben gehört nicht zur neuen Familie');
        await e.nudge();
        expect(e.g.debugIdentityChanged, isNot(contains(_ben)), reason: 'k3 ist akzeptiert');
        e.master(_ben, k2);
        await e.nudge();
        expect(e.g.debugIdentityChanged, contains(_ben), reason: 'ab jetzt Fremder, Grundlinie k3');
      });
    }

    // Zufallslauf Z gegen die Leitregel: Ist etwas in der Sitzung wirksam akzeptiert, dann ist die Kennung genau dann geändert,
    // wenn der aktuelle Schlüssel abweicht, und an einen anderen Schlüssel wird nie gesendet. Ein wartendes Akzeptieren im
    // Familienzweig gelingt genau dann, wenn dazwischen kein Akzeptieren, kein Austritt/Beitritt und kein Schlüsselwechsel lag.
    const seeds = int.fromEnvironment('FN_703_SEEDS', defaultValue: 2);
    const seedFrom = int.fromEnvironment('FN_703_SEED_FROM', defaultValue: 0);
    for (final store in <bool>[true, false]) {
      for (var seed = seedFrom; seed < seedFrom + seeds; seed++) {
        test('Z: Zufallslauf gegen die Leitregel (Ablage $store, Saat $seed)', () async {
          final rnd = Random(703000 + seed * 104729 + (store ? 1 : 0));
          final keys = <String>[k1, k2, k3, k4];
          final e = await env(store: store, group: <String>[_me, klopf], open: true, session: true);
          var key = k1;
          e.master(klopf, key);
          await e.fam(klopf, 'join');
          if (!store) await e.serverPins(<String, String>{klopf: k1});
          var status = 'join';
          String? accepted;
          var counter = 0; // steigt bei jedem Akzeptieren, das über die Eingangsprüfung kam
          ({int snapCounter, String snapKey, bool dirty, Future<Object?> out})? held;
          final log = <String>[];
          bool joined() => status == 'join';

          Future<void> check() async {
            await e.nudge();
            if (accepted != null && held == null) {
              expect(e.g.debugIdentityChanged.contains(klopf), key != accepted, reason: 'Orakel (Schlüssel $key, akzeptiert $accepted): ${log.join(' | ')}');
            }
          }

          for (var i = 0; i < 14; i++) {
            final step = rnd.nextInt(8);
            switch (step) {
              case 0: // Schlüssel wechseln
                key = keys[rnd.nextInt(4)];
                e.master(klopf, key);
                if (held != null) held = (snapCounter: held.snapCounter, snapKey: held.snapKey, dirty: true, out: held.out);
                log.add('Schlüssel $key');
              case 1: // Mitgliedschaft im Familienraum
                final next = <String>['leave', 'knock', 'invite', 'join'][rnd.nextInt(4)];
                if (next != status) {
                  status = next;
                  await e.fam(klopf, next);
                  if (held != null) held = (snapCounter: held.snapCounter, snapKey: held.snapKey, dirty: true, out: held.out);
                }
                log.add('Familie $next');
              case 2: // Kontodaten vom Server
                await e.serverPins(<String, String>{klopf: keys[rnd.nextInt(4)]});
                log.add('Kontodaten');
              case 3: // sofort akzeptieren (nur ohne wartendes Akzeptieren)
                if (held == null) {
                  try {
                    await e.g.acceptIdentityChange(klopf);
                    accepted = key;
                    counter++;
                    log.add('akzeptiert $key');
                  } on GatewayException {
                    log.add('Akzeptieren abgelehnt');
                  }
                }
              case 4: // Akzeptieren im Familienzweig starten (wartet auf den Server)
                if (held == null && joined() && e.g.debugIdentityChanged.contains(klopf)) {
                  counter++;
                  final h = await e.acceptHeld(klopf, e.hs.heldPinPuts.length + 1);
                  e.hs.holdPinPuts = false;
                  held = (snapCounter: counter, snapKey: key, dirty: false, out: h.out);
                  log.add('Akzeptieren gestartet ($key)');
                }
              case 5: // wartendes Akzeptieren beantworten
                if (held != null) {
                  final h = held;
                  held = null;
                  e.hs.heldPinPuts.last.complete(true);
                  final out = await h.out;
                  final expectOk = !h.dirty && h.snapCounter == counter && joined() && key == h.snapKey;
                  if (expectOk) {
                    expect(out, isNull, reason: 'Akzeptieren gelingt: ${log.join(' | ')}');
                    accepted = h.snapKey;
                  } else {
                    expectNotFound(out, 'Akzeptieren überholt: ${log.join(' | ')}');
                  }
                  log.add('Antwort ${expectOk ? 'ok' : 'überholt'}');
                }
              default: // senden, mit und ohne frische Abfrage
                final fresh = rnd.nextBool();
                if (fresh) e.forceFresh();
                final before = e.groupSends;
                try {
                  await e.g.sendMessage('Hallo', threadId: _gr);
                } on GatewayException {
                  // gesperrt oder anderer Grund
                }
                if (accepted != null && key != accepted && held == null) {
                  expect(e.groupSends, before, reason: 'an einen ersetzten Schlüssel wird nie gesendet (Schlüssel $key, akzeptiert $accepted): ${log.join(' | ')}');
                }
                log.add('Senden');
            }
            await check();
          }
          if (held != null) e.hs.heldPinPuts.last.complete(true);
        }, timeout: const Timeout(Duration(minutes: 3)));
      }
    }
  });

  // ---------------------------------------------------------------------------------------------------------------------
  // #711: Kontodaten bei inaktiver lokaler Ablage (G1: Rangfolge, G7: Abschluss- und Korrektur-Schreiben).
  // Schreibweise der Lösung zu #711 (Teil 4): kleine Hilfen über dem Harness `_Env` dieser Datei, je Gateway ein `_Env`.
  group('#711: Kontodaten bei inaktiver lokaler Ablage (G1 Rangfolge, G7 Abschluss- und Korrektur-Schreiben)', () {
    const pinsPath = '/account_data/$_pinsType';
    final envs = <SdkMatrixGateway, _Env>{};
    _Env envOf(SdkMatrixGateway g) => envs[g]!;

    /// Familie mit [members] (Gruppe `_gr`, offen, mit Sitzung); `_ben` und `_cara` sind im Familienraum schon beigetreten.
    Future<(_Hs, SdkMatrixGateway, _Env)> start({bool store = true, List<String>? members}) async {
      final e = await env(store: store, group: members ?? <String>[_me, _fremd], open: true, session: true);
      envs[e.g] = e;
      return (e.hs, e.g, e);
    }

    void master(SdkMatrixGateway g, String uid, String pub) => envOf(g).master(uid, pub);
    Future<void> nudge(SdkMatrixGateway g, [Map<String, Object?>? update]) => update == null ? envOf(g).nudge() : envOf(g).settle(update);
    Future<void> settle(SdkMatrixGateway g, Map<String, Object?> update) => envOf(g).settle(update);
    IdentityStatus? familyIdentity(SdkMatrixGateway g, String uid) => envOf(g).famIdentity(uid);

    /// Sync-Update mit den Kontodaten `identity_pins` (Echo oder Eintrag eines anderen Geräts).
    Map<String, Object?> acct(Map<String, String> pins) => <String, Object?>{
          'account_data': <String, Object?>{
            'events': <Object?>[<String, Object?>{'type': _pinsType, 'content': pins}],
          },
        };

    /// Sync-Update mit Mitgliedsereignissen des Familienraums.
    Map<String, Object?> familyState(List<Object?> events) => <String, Object?>{
          'rooms': <String, Object?>{
            'join': <String, Object?>{
              _familyRoom: <String, Object?>{
                'state': <String, Object?>{'events': events},
              },
            },
          },
        };

    Map<String, Object?> lastPinBody(_Hs hs) => hs.pinPuts.last;

    /// Der zuletzt geschriebene Inhalt der Pin-Map (Endstand beim Server, wenn er in Sendereihenfolge verarbeitet).
    Map<String, String> lastPins(_Hs hs) => <String, String>{for (final e in lastPinBody(hs).entries) e.key: e.value! as String};

    /// Neustart ohne Ablage: eine neue Sitzung (zweites Gateway), deren einzige Grundlinie die Kontodaten [account] sind; der
    /// Server liefert für [uid] den Schlüssel [pub].
    Future<IdentityStatus?> restartWithout(Map<String, String> account, String uid, String pub) async {
      final (_, g2, e2) = await start(store: false, members: <String>[_me, uid]);
      await e2.serverPins(account);
      if (uid != _ben && uid != _cara) await e2.fam(uid, 'join');
      e2.master(uid, pub);
      await e2.nudge();
      return familyIdentity(g2, uid);
    }

    /// Beigetretenes Mitglied [uid] mit Pin k1 (mit [seedAccount] aus den Kontodaten), dann Schlüssel k3: geändert.
    Future<void> joinedAndChangedToK3(SdkMatrixGateway g, String uid, {required bool seedAccount}) async {
      final e = envOf(g);
      // Mit [seedAccount] steht k1 schon in den Kontodaten (ein anderes eigenes Gerät hat ihn geschrieben): kein Erstpin-Schreiben.
      if (seedAccount) await e.serverPins(<String, String>{uid: k1});
      e.master(uid, k1);
      await e.fam(uid, 'join');
      expect(e.famIdentity(uid), IdentityStatus.pinned);
      e.master(uid, k3);
      await e.nudge();
      expect(e.famIdentity(uid), IdentityStatus.changed);
    }

    /// Startet ein gehaltenes Akzeptieren; gibt dessen Ausgang und die Antwort darauf zurück.
    Future<(Future<void>, _Answer)> heldAccept(_Hs hs, SdkMatrixGateway g, String uid) async {
      final n = hs.heldPinPuts.length;
      hs.holdPinPuts = true;
      final f = g.acceptIdentityChange(uid);
      f.ignore(); // ein erwarteter Fehler (überholt) wird vom Test über `expectLater` geprüft
      await envOf(g).waitHeld(n + 1);
      hs.holdPinPuts = false;
      return (f, _Answer(hs.heldPinPuts[n]));
    }

    /// Senden an die Gruppe: (gesendete Nachrichten, Fehler).
    Future<(int, GatewayError?)> trySend(_Hs hs, SdkMatrixGateway g, String uid, {bool fresh = false}) async {
      final e = envOf(g);
      if (fresh) e.forceFresh();
      final before = e.groupSends;
      GatewayError? error;
      try {
        await g.sendMessage('Hallo', threadId: _gr);
      } on GatewayException catch (x) {
        error = x.error;
      }
      return (e.groupSends - before, error);
    }

    // ---- #711: Kontodaten bei inaktiver lokaler Ablage (G1: Rangfolge, G7: Korrektur-Schreiben) ----

    test('#711 G7 (a) ohne Ablage: das Korrektur-Schreiben folgt dem Echo ohne weiteren Anlass; nach einem Neustart ohne Ablage ist die Rückkehr zu k3 ein Wechsel', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      final (f1, answer1) = await heldAccept(hs, g, _ben);
      master(g, _ben, k4);
      await nudge(g);
      final (f2, answer2) = await heldAccept(hs, g, _ben);
      answer1.complete();
      await expectLater(f1, _error(GatewayError.notFound));
      answer2.complete();
      await f2;
      await nudge(g);
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3})); // der Server hat k3 zuletzt verarbeitet; kein weiterer Sync
      expect(hs.where('PUT', pinsPath).length, greaterThan(before), reason: 'Korrektur-Schreiben ohne neuen Anlass');
      final body = lastPinBody(hs);
      expect(body[_ben], k4);
      expect(await restartWithout(lastPins(hs), _ben, k3), IdentityStatus.changed);
    });

    test('#711 G7 (c) ohne Ablage: Kontodaten-Eintrag beim Akzeptieren schon sichtbar, der Server verarbeitet den Spiegel zuletzt: Korrektur auf k3', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, klopf]);
      master(g, klopf, k1);
      await nudge(g);
      hs.holdPinPuts = true;
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'join')]));
      await nudge(g);
      expect(hs.heldPinPuts, hasLength(1), reason: 'das Spiegel-Schreiben {klopf: k1} ist unterwegs');
      await nudge(g, acct(<String, String>{klopf: k1})); // der Eintrag ist schon sichtbar (Grundlinie beim Akzeptieren)
      master(g, klopf, k3);
      await nudge(g);
      expect(familyIdentity(g, klopf), IdentityStatus.changed);
      final f = g.acceptIdentityChange(klopf);
      await _settled(until: () => hs.heldPinPuts.length == 2);
      hs.holdPinPuts = false;
      hs.heldPinPuts.last.complete(true);
      await f;
      final before = hs.where('PUT', pinsPath).length;
      hs.heldPinPuts.first.complete(true); // das ältere Spiegel-Schreiben (k1) wird zuletzt verarbeitet
      await _settled();
      await nudge(g, acct(<String, String>{klopf: k1}));
      await nudge(g);
      expect(familyIdentity(g, klopf), IdentityStatus.pinned);
      expect(hs.where('PUT', pinsPath).length, greaterThan(before), reason: 'auf main und mit #703 kein weiteres Schreiben');
      expect(lastPinBody(hs)[klopf], k3);
      expect(await restartWithout(lastPins(hs), klopf, k1), IdentityStatus.changed);
    });

    test('#711 G7 (a) ohne Ablage, Zwischen-Echo: die Kontodaten zeigen erst k4, dann das ältere k3: Korrektur auf k4 (Probe P1 der Prüfung)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      final (f1, answer1) = await heldAccept(hs, g, _ben);
      master(g, _ben, k4);
      await nudge(g);
      final (f2, answer2) = await heldAccept(hs, g, _ben);
      answer1.complete();
      await expectLater(f1, _error(GatewayError.notFound));
      answer2.complete();
      await f2;
      await nudge(g);
      await nudge(g, acct(<String, String>{_ben: k4})); // k4 verarbeitet und gezeigt: der akzeptierte Eintrag wird geräumt
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3})); // danach das ältere k3
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, greaterThan(before), reason: 'Korrektur-Schreiben, obwohl k4 schon einmal gezeigt wurde');
      expect(lastPinBody(hs)[_ben], k4);
      master(g, _cara, k1);
      await nudge(g);
      await nudge(g);
      expect(lastPinBody(hs)[_ben], k4, reason: 'auch das nächste Schreiben trägt k4, nicht den alten Kontodaten-Wert');
      expect(await restartWithout(lastPins(hs), _ben, k3), IdentityStatus.changed);
    });

    test('#711 G7 (b) ohne Ablage, Zwischen-Echo: die Kontodaten zeigen erst k3, dann den älteren Spiegel k1: Korrektur auf k3 (Probe P2 der Prüfung)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, klopf]);
      master(g, klopf, k1);
      await nudge(g);
      hs.holdPinPuts = true;
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'join')]));
      await nudge(g);
      expect(hs.heldPinPuts, hasLength(1));
      master(g, klopf, k3);
      await nudge(g);
      final f = g.acceptIdentityChange(klopf);
      await _settled(until: () => hs.heldPinPuts.length == 2);
      hs.holdPinPuts = false;
      hs.heldPinPuts.last.complete(true);
      await f;
      await nudge(g, acct(<String, String>{klopf: k3}));
      hs.heldPinPuts.first.complete(true);
      await _settled();
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{klopf: k1}));
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, greaterThan(before));
      expect(lastPinBody(hs)[klopf], k3);
      expect(familyIdentity(g, klopf), IdentityStatus.pinned);
      expect(await restartWithout(lastPins(hs), klopf, k1), IdentityStatus.changed);
    });

    test('#711 G7 (b) ohne Ablage, Echo vor der Antwort: der Sync zeigt k3 und dann den älteren Spiegel k1, bevor dessen Antwort da ist; die Korrektur folgt der Antwort ohne weiteren Sync (Probe E1 der Prüfung)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, klopf]);
      master(g, klopf, k1);
      await nudge(g);
      hs.holdPinPuts = true;
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'join')]));
      await nudge(g);
      expect(hs.heldPinPuts, hasLength(1));
      master(g, klopf, k3);
      await nudge(g);
      final f = g.acceptIdentityChange(klopf);
      await _settled(until: () => hs.heldPinPuts.length == 2);
      hs.holdPinPuts = false;
      hs.heldPinPuts.last.complete(true);
      await f;
      await nudge(g, acct(<String, String>{klopf: k3}));
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{klopf: k1})); // verarbeitet, Antwort noch aus
      expect(hs.where('PUT', pinsPath).length, before, reason: 'keine Korrektur, solange der Spiegel unbeantwortet ist');
      hs.heldPinPuts.first.complete(true);
      await _settled(); // kein weiterer Sync
      expect(hs.where('PUT', pinsPath).length - before, 1);
      expect(lastPinBody(hs)[klopf], k3);
      expect(await restartWithout(lastPins(hs), klopf, k1), IdentityStatus.changed);
    });

    test('#711 G7 (b) ohne Ablage, Echo vor der Antwort, die Antwort auf den Spiegel scheitert (verarbeitet, Netz weg): die Korrektur folgt ohne weiteren Sync (Probe J1 der Prüfung)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, klopf]);
      master(g, klopf, k1);
      await nudge(g);
      hs.holdPinPuts = true;
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'join')]));
      await nudge(g);
      expect(hs.heldPinPuts, hasLength(1));
      master(g, klopf, k3);
      await nudge(g);
      final f = g.acceptIdentityChange(klopf);
      await _settled(until: () => hs.heldPinPuts.length == 2);
      hs.holdPinPuts = false;
      hs.heldPinPuts.last.complete(true);
      await f;
      await nudge(g, acct(<String, String>{klopf: k3}));
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{klopf: k1})); // verarbeitet, Antwort noch aus
      expect(hs.where('PUT', pinsPath).length, before);
      hs.failPinPuts = true; // die Antwort geht verloren, der Server hat verarbeitet
      hs.heldPinPuts.first.complete(true);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      hs.failPinPuts = false;
      await _settled(); // kein weiterer Sync
      expect(hs.where('PUT', pinsPath).length - before, 1, reason: 'genau eine Korrektur, ohne weiteren Sync');
      expect(lastPinBody(hs)[klopf], k3);
      expect(await restartWithout(lastPins(hs), klopf, k1), IdentityStatus.changed);
    });

    test('#711 G7: Korrektur unterwegs, neues Akzeptieren k5, der Server verarbeitet die Korrektur zuletzt und ihre Antwort scheitert: die Wiederholung korrigiert auf k5 ohne weiteren Sync (Probe L1 der Prüfung)', () async {
      const k5 = 'KEYFIVE0000000000000000000000000000000000000';
      final (hs, g, _) = await start(store: false, members: <String>[_me, klopf]);
      g.debugPinRetryBase = const Duration(milliseconds: 200);
      master(g, klopf, k1);
      await nudge(g);
      hs.holdPinPuts = true;
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'join')]));
      await nudge(g);
      expect(hs.heldPinPuts, hasLength(1));
      master(g, klopf, k3);
      await nudge(g);
      final f = g.acceptIdentityChange(klopf);
      await _settled(until: () => hs.heldPinPuts.length == 2);
      hs.heldPinPuts[1].complete(true);
      await f;
      await nudge(g, acct(<String, String>{klopf: k3}));
      await nudge(g, acct(<String, String>{klopf: k1})); // Spiegel verarbeitet, Antwort noch aus
      hs.heldPinPuts[0].complete(true); // Spiegel beantwortet ⇒ Korrektur C (k3) geht ab, gehalten
      await _settled(until: () => hs.heldPinPuts.length == 3);
      expect(lastPinBody(hs)[klopf], k3);
      master(g, klopf, k5);
      await nudge(g);
      expect(familyIdentity(g, klopf), IdentityStatus.changed);
      final f2 = g.acceptIdentityChange(klopf);
      await _settled(until: () => hs.heldPinPuts.length == 4);
      hs.heldPinPuts[3].complete(true); // k5 zuerst verarbeitet
      await f2;
      await nudge(g, acct(<String, String>{klopf: k5}));
      await nudge(g, acct(<String, String>{klopf: k3})); // Korrektur C zuletzt verarbeitet, Antwort noch aus
      final before = hs.where('PUT', pinsPath).length;
      hs.holdPinPuts = false;
      hs.failPinPuts = true; // die Antwort auf C geht verloren
      hs.heldPinPuts[2].complete(true);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      hs.failPinPuts = false;
      expect(hs.where('PUT', pinsPath).length, before, reason: 'kein sofortiges Wiederholen');
      await _settled(atLeast: Duration.zero, until: () => hs.where('PUT', pinsPath).length - before >= 1); // kein Sync, die Wartezeit läuft ab
      await _settled();
      expect(hs.where('PUT', pinsPath).length - before, 1);
      expect(lastPinBody(hs)[klopf], k5);
      expect(await restartWithout(lastPins(hs), klopf, k3), IdentityStatus.changed);
    });

    test('#711 G7 (c) ohne Ablage, mitgetragener Eintrag: das Erstpin-Schreiben eines anderen Mitglieds trägt ben: k1 unverändert und wird zuletzt verarbeitet: Korrektur auf k3 (Probe C1 der Prüfung)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await nudge(g, acct(<String, String>{_ben: k1}));
      master(g, _ben, k1);
      await nudge(g);
      expect(familyIdentity(g, _ben), IdentityStatus.pinned);
      hs.holdPinPuts = true;
      master(g, _cara, k2);
      await nudge(g);
      expect(hs.heldPinPuts, hasLength(1), reason: 'Erstpin-Schreiben für cara unterwegs');
      expect(lastPinBody(hs)[_ben], k1, reason: 'trägt den vorhandenen Eintrag mit');
      master(g, _ben, k3);
      await nudge(g);
      expect(familyIdentity(g, _ben), IdentityStatus.changed);
      final f = g.acceptIdentityChange(_ben);
      await _settled(until: () => hs.heldPinPuts.length == 2);
      hs.holdPinPuts = false;
      hs.heldPinPuts.last.complete(true);
      await f;
      final before = hs.where('PUT', pinsPath).length;
      // Der Server hat das ältere Schreiben {ben: k1, cara: k2} zuletzt verarbeitet; der Sync zeigt das, bevor seine Antwort da ist.
      await nudge(g, acct(<String, String>{_ben: k1, _cara: k2}));
      expect(hs.where('PUT', pinsPath).length, before, reason: 'keine Korrektur, solange das ältere Schreiben unbeantwortet ist');
      hs.heldPinPuts.first.complete(true);
      await _settled(); // kein weiterer Sync: die Korrektur folgt der letzten eigenen Antwort (Hinweis B3 der Prüfung)
      expect(familyIdentity(g, _ben), IdentityStatus.pinned);
      expect(hs.where('PUT', pinsPath).length - before, 1, reason: 'genau ein Korrektur-Schreiben (auf main und mit #703: keins)');
      expect(lastPinBody(hs)[_ben], k3);
      expect(lastPinBody(hs)[_cara], k2);
      expect(await restartWithout(lastPins(hs), _ben, k1), IdentityStatus.changed);
    });

    test('#711 G7 (c) ohne Ablage, mitgetragener Eintrag im Akzeptieren einer anderen Kennung: Korrektur auf k3, deren Wert bleibt (Variante aus Prüfung D)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben, _cara]);
      await nudge(g, acct(<String, String>{_ben: k1, _cara: k1}));
      master(g, _ben, k1);
      master(g, _cara, k1);
      await nudge(g);
      master(g, _cara, k2);
      await nudge(g);
      expect(familyIdentity(g, _cara), IdentityStatus.changed);
      final (fc, answerC) = await heldAccept(hs, g, _cara); // trägt ben: k1 mit
      master(g, _ben, k3);
      await nudge(g);
      final (fb, answerB) = await heldAccept(hs, g, _ben);
      answerB.complete();
      await fb;
      final before = hs.where('PUT', pinsPath).length;
      answerC.complete(); // das Akzeptieren für cara wird zuletzt verarbeitet: {ben: k1, cara: k2}
      await fc;
      await nudge(g, acct(<String, String>{_ben: k1, _cara: k2}));
      await nudge(g);
      expect(familyIdentity(g, _ben), IdentityStatus.pinned);
      expect(familyIdentity(g, _cara), IdentityStatus.pinned);
      expect(hs.where('PUT', pinsPath).length - before, 1);
      expect(lastPinBody(hs)[_ben], k3);
      expect(lastPinBody(hs)[_cara], k2);
      expect(await restartWithout(lastPins(hs), _ben, k1), IdentityStatus.changed);
    });

    for (final echo in <bool>[false, true]) {
      test('#711 G7 fehlender Eintrag (Zwischen-Echo: $echo): ein älteres Erstpin-Schreiben ohne cara wird zuletzt verarbeitet, cara war akzeptiert: Korrektur trägt cara: k2 (Probe X1 der Prüfung)', () async {
        final (hs, g, _) = await start(store: false, members: <String>[_me, _ben, _cara]);
        hs.holdPinPuts = true;
        master(g, _ben, k1);
        await nudge(g);
        expect(hs.heldPinPuts, hasLength(1), reason: 'W_old {ben: k1} unterwegs');
        master(g, _cara, k1);
        await nudge(g);
        expect(hs.heldPinPuts, hasLength(1), reason: 'Erstpin cara blockiert');
        master(g, _cara, k2);
        await nudge(g);
        expect(familyIdentity(g, _cara), IdentityStatus.changed);
        final f = g.acceptIdentityChange(_cara);
        await _settled(until: () => hs.heldPinPuts.length == 2);
        hs.holdPinPuts = false;
        hs.heldPinPuts.last.complete(true);
        await f;
        if (echo) await nudge(g, acct(<String, String>{_ben: k1, _cara: k2}));
        final before = hs.where('PUT', pinsPath).length;
        // Der Server hat W_old zuletzt verarbeitet; der Sync zeigt das, bevor dessen Antwort da ist.
        await nudge(g, acct(<String, String>{_ben: k1}));
        hs.heldPinPuts.first.complete(true);
        await _settled(); // kein weiterer Sync
        expect(familyIdentity(g, _cara), IdentityStatus.pinned);
        expect(hs.where('PUT', pinsPath).length - before, greaterThanOrEqualTo(1));
        expect(lastPinBody(hs)[_cara], k2);
        expect(lastPinBody(hs)[_ben], k1);
        expect(await restartWithout(lastPins(hs), _cara, k1), IdentityStatus.changed);
      });
    }

    test('#711 G7 fehlender erster Pin: ein älteres Akzeptieren ohne cara wird zuletzt verarbeitet, Echo vor dessen Antwort: der geschriebene erste Pin kommt zurück (Probe O2 der Prüfung, auf #703 heilte es ein zweites Erstpin-Schreiben)', () async {
      const k9 = 'KEYNINE0000000000000000000000000000000000000';
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      final (f1, answer1) = await heldAccept(hs, g, _ben); // Inhalt {ben: k3}, ohne cara
      master(g, _cara, k2);
      await nudge(g); // Erstpin-Schreiben für cara, sofort beantwortet (zuerst verarbeitet)
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3})); // das Akzeptieren wurde zuletzt verarbeitet, Antwort noch aus
      answer1.complete();
      await f1;
      await _settled(); // kein weiterer Sync
      expect(hs.where('PUT', pinsPath).length - before, greaterThanOrEqualTo(1));
      expect(lastPinBody(hs)[_cara], k2);
      expect(lastPinBody(hs)[_ben], k3);
      expect(await restartWithout(lastPins(hs), _cara, k9), IdentityStatus.changed);
    });

    test('#711 G7 Abschluss-Schreiben, fehlender akzeptierter Eintrag, Echo des Endstands vor beiden Antworten (Proben Q2, R1 der Prüfung)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben, _cara]);
      hs.holdPinPuts = true;
      master(g, _ben, k1);
      await nudge(g);
      expect(hs.heldPinPuts, hasLength(1), reason: 'W_old {ben: k1} unterwegs');
      master(g, _cara, k1);
      await nudge(g);
      master(g, _cara, k2);
      await nudge(g);
      expect(familyIdentity(g, _cara), IdentityStatus.changed);
      final f = g.acceptIdentityChange(_cara);
      await _settled(until: () => hs.heldPinPuts.length == 2);
      hs.holdPinPuts = false;
      // Der Server verarbeitet das Akzeptieren, dann W_old zuletzt; der Sync zeigt den Endstand vor beiden Antworten.
      await nudge(g, acct(<String, String>{_ben: k1}));
      final before = hs.where('PUT', pinsPath).length;
      hs.heldPinPuts.last.complete(true);
      await f;
      await _settled();
      expect(hs.where('PUT', pinsPath).length, before, reason: 'W_old noch unterwegs');
      hs.heldPinPuts.first.complete(true);
      await _settled(); // kein weiterer Sync
      expect(hs.where('PUT', pinsPath).length - before, 1, reason: 'genau ein Abschluss-Schreiben');
      expect(lastPins(hs), <String, String>{_ben: k1, _cara: k2});
      expect(familyIdentity(g, _cara), IdentityStatus.pinned);
      expect(await restartWithout(lastPins(hs), _cara, k1), IdentityStatus.changed);
    });

    test('#711 G7 Abschluss-Schreiben, fehlender erster Pin, Echo vor beiden Antworten (Proben Q1, R2 der Prüfung; auf #703 heilte es ein zweites Erstpin-Schreiben)', () async {
      const k9 = 'KEYNINE0000000000000000000000000000000000000';
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      final (f1, answer1) = await heldAccept(hs, g, _ben); // {ben: k3}, ohne cara
      hs.holdPinPuts = true;
      master(g, _cara, k2);
      await nudge(g); // Erstpin-Schreiben für cara, gehalten
      hs.holdPinPuts = false;
      expect(hs.heldPinPuts, hasLength(2));
      await nudge(g, acct(<String, String>{_ben: k3})); // Server: cara-Schreiben, dann das Akzeptieren zuletzt
      final before = hs.where('PUT', pinsPath).length;
      answer1.complete();
      await f1;
      await _settled();
      hs.heldPinPuts[1].complete(true);
      await _settled(); // kein weiterer Sync
      expect(hs.where('PUT', pinsPath).length - before, 1, reason: 'genau ein Abschluss-Schreiben');
      expect(lastPins(hs), <String, String>{_ben: k3, _cara: k2});
      expect(await restartWithout(lastPins(hs), _cara, k9), IdentityStatus.changed);
    });

    test('#711: Schreibvorgänge nacheinander (nicht gleichzeitig unterwegs) lösen kein Abschluss-Schreiben aus', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      await g.acceptIdentityChange(_ben);
      await nudge(g);
      final before = hs.where('PUT', pinsPath).length;
      master(g, _cara, k2);
      await nudge(g); // erster Pin für cara, nach der Antwort auf das Akzeptieren
      expect(hs.where('PUT', pinsPath).length - before, 1);
      await _settled();
      expect(hs.where('PUT', pinsPath).length - before, 1, reason: 'kein Abschluss-Schreiben ohne Überlappung');
    });

    test('#711: ein geschriebener erster Pin, dessen Echo nur noch aussteht, löst kein Schreiben aus', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      master(g, _ben, k1);
      await nudge(g);
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g);
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, before, reason: 'Sync-Stand unverändert: nur das Echo steht aus');
      await nudge(g, acct(<String, String>{_ben: k1}));
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, before);
    });

    test('#711 G7: Austritt nach dem Akzeptieren, im Fremden-Zweig k5 akzeptiert, Wiederbeitritt (ohne Ablage): Korrektur auf k5 (Probe Q11 der Prüfung)', () async {
      const k5 = 'KEYFIVE00000000000000000000000000000000000000';
      final (hs, g, _) = await start(store: false, members: <String>[_me, klopf]);
      master(g, klopf, k1);
      await nudge(g);
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'join')]));
      await nudge(g);
      await nudge(g, acct(<String, String>{klopf: k1}));
      master(g, klopf, k3);
      await nudge(g);
      await g.acceptIdentityChange(klopf);
      await nudge(g);
      await nudge(g, acct(<String, String>{klopf: k3}));
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'leave')]));
      await nudge(g);
      master(g, klopf, k5);
      await nudge(g);
      final beforeStranger = hs.where('PUT', pinsPath).length;
      await g.acceptIdentityChange(klopf); // Fremden-Zweig: schreibt keine Kontodaten
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, beforeStranger, reason: 'kein Schreiben für ein Nicht-Mitglied');
      await settle(g, familyState(<Object?>[_memberEvent(klopf, 'join')])); // kein weiterer Sync (Probe N1 der Prüfung)
      expect(familyIdentity(g, klopf), IdentityStatus.pinned);
      expect(hs.where('PUT', pinsPath).length - beforeStranger, 1, reason: 'Korrektur mit dem Abgleich des Wiederbeitritts');
      expect(lastPinBody(hs)[klopf], k5);
      expect(await restartWithout(lastPins(hs), klopf, k3), IdentityStatus.changed);
    });

    test('#711 G7: nach dem Akzeptieren trägt ein eigenes Schreiben den Wert eines anderen eigenen Geräts mit: keine Korrektur', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      await g.acceptIdentityChange(_ben);
      await nudge(g);
      await nudge(g, acct(<String, String>{_ben: k4})); // ein anderes eigenes Gerät hat k4 bestätigt
      master(g, _cara, k1); // Erstpin: das Schreiben trägt ben: k4 mit
      await nudge(g);
      await nudge(g);
      expect(lastPinBody(hs)[_ben], k4);
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k4, _cara: k1}));
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, before, reason: 'k4 ist keine Entscheidung dieses Geräts');
    });

    test('#711 G7: ein Wert eines anderen eigenen Geräts löst kein Korrektur-Schreiben aus (keine Schreibschleife zwischen Geräten)', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      await g.acceptIdentityChange(_ben);
      await nudge(g);
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k2})); // nie von diesem Gerät geschrieben
      await nudge(g);
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, before);
      master(g, _ben, k2);
      await nudge(g);
      expect(familyIdentity(g, _ben), IdentityStatus.changed, reason: 'G0 aus #703 bleibt: hier gilt k3 bis zum erneuten Akzeptieren');
      expect(hs.where('PUT', pinsPath).length, before, reason: 'auch der Wechsel löst kein Schreiben aus');
    });

    /// Fall (a) ohne Ablage bis zum gelungenen zweiten Akzeptieren (k4); beide Antworten sind da.
    Future<(_Hs, SdkMatrixGateway)> twoAcceptsK3ThenK4() async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      final (f1, answer1) = await heldAccept(hs, g, _ben);
      master(g, _ben, k4);
      await nudge(g);
      final (f2, answer2) = await heldAccept(hs, g, _ben);
      answer1.complete();
      await expectLater(f1, _error(GatewayError.notFound));
      answer2.complete();
      await f2;
      await nudge(g);
      return (hs, g);
    }

    test('#711 G7: wiederholt der Server das ersetzte eigene k3, folgt genau ein Korrektur-Schreiben, kein weiteres vor einer Änderung (Probe B3 der Prüfung)', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      final before = hs.where('PUT', pinsPath).length;
      for (var i = 0; i < 6; i++) {
        await nudge(g, acct(<String, String>{_ben: k3}));
      }
      expect(hs.where('PUT', pinsPath).length - before, 1);
      expect(lastPinBody(hs)[_ben], k4);
      expect(familyIdentity(g, _ben), IdentityStatus.pinned, reason: 'in der Sitzung gilt k4');
    });

    test('#711 G7: Zwischen-Echo k4, dann k3, kurzer Ausfall: kein sofortiges Wiederholen, Korrektur nach dem Ausfall; auch ein Schreiben aus anderem Anlass trägt k4 (Probe H2 der Prüfung)', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      await nudge(g, acct(<String, String>{_ben: k4})); // Zwischen-Echo: räumt den akzeptierten Eintrag
      hs.failPinPuts = true;
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3})); // ehrlicher Server: k3 zuletzt verarbeitet
      await _settled(atLeast: const Duration(seconds: 2)); // kein weiterer Sync
      expect(hs.where('PUT', pinsPath).length - before, 1, reason: 'ein Versuch, kein sofortiges Wiederholen');
      hs.failPinPuts = false; // Netz wieder da
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length - before, 2, reason: 'Korrektur beim nächsten Abgleich');
      expect(lastPinBody(hs)[_ben], k4);
      master(g, _cara, k1); // nächstes Schreiben aus anderem Anlass, die Kontodaten zeigen weiter k3
      await nudge(g);
      await nudge(g);
      expect(lastPinBody(hs)[_ben], k4);
      expect(lastPinBody(hs)[_cara], k1);
      expect(await restartWithout(lastPins(hs), _ben, k3), IdentityStatus.changed);
    });

    test('#711 G7: Budget aufgebraucht: auch dann trägt ein Schreiben aus anderem Anlass den akzeptierten Wert, solange die Kontodaten den ersetzten eigenen zeigen', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      for (var i = 0; i < IdentityPinBook.maxCorrections + 1; i++) {
        await nudge(g, acct(<String, String>{_ben: k3}));
        await nudge(g, acct(<String, String>{_ben: k4}));
      }
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3}));
      expect(hs.where('PUT', pinsPath).length, before, reason: 'Budget aufgebraucht: keine eigene Korrektur mehr');
      master(g, _cara, k1);
      await nudge(g);
      await nudge(g);
      expect(lastPinBody(hs)[_ben], k4);
      expect(await restartWithout(lastPins(hs), _ben, k3), IdentityStatus.changed);
    });

    test('#711 G7: gescheiterte Korrektur ohne weiteren Sync: die Wiederholung nach der Wartezeit korrigiert (Hinweis H-a der Prüfung); bei dauerhaftem Fehler wachsende Wartezeit und höchstens maxCorrections Versuche', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      g.debugPinRetryBase = const Duration(seconds: 2); // länger als ein Test-Sync (350 ms)
      hs.failPinPuts = true;
      final before = hs.where('PUT', pinsPath).length;
      int attempts() => hs.where('PUT', pinsPath).length - before;
      await nudge(g, acct(<String, String>{_ben: k3})); // erster Versuch
      expect(attempts(), 1);
      final sw = Stopwatch()..start();
      await _settled(atLeast: const Duration(milliseconds: 500));
      expect(attempts(), 1, reason: 'vor Ablauf der Wartezeit nichts');
      await _settled(atLeast: Duration.zero, until: () => attempts() >= 2);
      expect(attempts(), 2, reason: 'zweiter Versuch nach der Grundzeit');
      final second = sw.elapsed;
      await _settled(atLeast: const Duration(seconds: 2), until: () => attempts() >= 3);
      await _settled(atLeast: Duration.zero, until: () => attempts() >= 3);
      expect(attempts(), IdentityPinBook.maxCorrections, reason: 'dritter Versuch nach der doppelten Grundzeit');
      expect(sw.elapsed - second, greaterThanOrEqualTo(const Duration(milliseconds: 3500)), reason: 'die Wartezeit wächst (4 s)');
      await _settled(atLeast: const Duration(seconds: 9));
      expect(hs.where('PUT', pinsPath).length - before, IdentityPinBook.maxCorrections);
    });

    test('#711 G7: gescheiterte Korrektur, das Netz kommt zurück, kein Sync: die Wiederholung korrigiert auf k4', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      g.debugPinRetryBase = const Duration(milliseconds: 200);
      hs.failPinPuts = true;
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3}));
      hs.failPinPuts = false;
      await _settled(atLeast: Duration.zero, until: () => hs.where('PUT', pinsPath).length - before >= 2);
      await _settled();
      expect(hs.where('PUT', pinsPath).length - before, 2);
      expect(lastPinBody(hs)[_ben], k4);
      expect(await restartWithout(lastPins(hs), _ben, k3), IdentityStatus.changed);
    });

    test('#711 G7: ein dauerhaft scheiterndes Korrektur-Schreiben wird höchstens maxCorrections-mal versucht (Hinweis B1 der Prüfung)', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      hs.failPinPuts = true;
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3}));
      for (var i = 0; i < 6; i++) {
        await nudge(g);
      }
      expect(hs.where('PUT', pinsPath).length - before, IdentityPinBook.maxCorrections);
      expect(familyIdentity(g, _ben), IdentityStatus.pinned, reason: 'in der Sitzung gilt k4');
    });

    test('#711 G7: ein späterer zweiter Vorfall derselben Kennung wird wieder korrigiert (das Budget verbraucht kein Wiederholen)', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      await nudge(g, acct(<String, String>{_ben: k3}));
      await nudge(g, acct(<String, String>{_ben: k4})); // Echo der Korrektur
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3})); // erneut der ersetzte eigene Wert
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length - before, 1);
      expect(lastPinBody(hs)[_ben], k4);
    });

    test('#711 G7: wechselt der Server immer wieder zwischen k4 und dem ersetzten k3, bleibt es bei höchstens drei Korrekturen (keine Schreibschleife)', () async {
      final (hs, g) = await twoAcceptsK3ThenK4();
      final before = hs.where('PUT', pinsPath).length;
      for (var i = 0; i < 8; i++) {
        await nudge(g, acct(<String, String>{_ben: k3}));
        await nudge(g, acct(<String, String>{_ben: k4}));
      }
      expect(hs.where('PUT', pinsPath).length - before, IdentityPinBook.maxCorrections);
      master(g, _ben, k3);
      await nudge(g);
      expect(familyIdentity(g, _ben), IdentityStatus.changed);
    });

    test('#711 G7: solange ein eigenes Schreiben unterwegs ist, wird nicht korrigiert; danach genau einmal', () async {
      final (hs, g, _) = await start(store: false, members: <String>[_me, _ben]);
      await joinedAndChangedToK3(g, _ben, seedAccount: true);
      final (f1, answer1) = await heldAccept(hs, g, _ben);
      master(g, _ben, k4);
      await nudge(g);
      final (f2, answer2) = await heldAccept(hs, g, _ben);
      answer1.complete();
      await expectLater(f1, _error(GatewayError.notFound));
      final before = hs.where('PUT', pinsPath).length;
      await nudge(g, acct(<String, String>{_ben: k3})); // k3 verarbeitet; das Schreiben von k4 ist noch unterwegs
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length, before, reason: 'keine Korrektur, während k4 unterwegs ist');
      answer2.complete();
      await f2;
      await nudge(g, acct(<String, String>{_ben: k3})); // der Server hat k3 nach k4 verarbeitet
      await nudge(g);
      expect(hs.where('PUT', pinsPath).length - before, 1);
      expect(lastPinBody(hs)[_ben], k4);
    });

    for (final store in <bool>[true, false]) {
      test('#711 G1 (Ablage: $store): der Server setzt Schlüssel und Kontodaten-Eintrag zugleich, bevor der erste Pin geschrieben ist: geändert', () async {
        final (hs, g, _) = await start(store: store, members: <String>[_me, _ben]);
        hs.failPinPuts = true; // der erste Pin bleibt ungeschrieben
        master(g, _ben, k1);
        await nudge(g);
        expect(familyIdentity(g, _ben), IdentityStatus.pinned);
        master(g, _ben, k2);
        await nudge(g, acct(<String, String>{_ben: k2}));
        await nudge(g);
        expect(familyIdentity(g, _ben), IdentityStatus.changed, reason: 'ohne Ablage auf main und mit #703: pinned (Kontodaten vor dem Sitzungs-Pin)');
        final (sent, error) = await trySend(hs, g, _ben, fresh: true);
        expect((sent, error), (0, GatewayError.peerNotReachable));
      });

      test('#711 G1 (Ablage: $store): nach dem geschriebenen ersten Pin tauscht der Server Schlüssel und Eintrag: geändert', () async {
        final (hs, g, _) = await start(store: store, members: <String>[_me, _ben]);
        master(g, _ben, k1);
        await nudge(g);
        expect(lastPinBody(hs)[_ben], k1);
        await nudge(g, acct(<String, String>{_ben: k1})); // Echo
        master(g, _ben, k2);
        await nudge(g, acct(<String, String>{_ben: k2}));
        await nudge(g);
        expect(familyIdentity(g, _ben), IdentityStatus.changed);
      });

      test('#711 G1 (Ablage: $store): Grundlinie aus den Kontodaten beim Sitzungsbeginn, danach tauscht der Server Schlüssel und Eintrag: geändert', () async {
        final (_, g, _) = await start(store: store, members: <String>[_me, _ben]);
        await nudge(g, acct(<String, String>{_ben: k1}));
        master(g, _ben, k1);
        await nudge(g);
        expect(familyIdentity(g, _ben), IdentityStatus.pinned);
        master(g, _ben, k2);
        await nudge(g, acct(<String, String>{_ben: k2}));
        await nudge(g);
        expect(familyIdentity(g, _ben), IdentityStatus.changed);
      });

      test('#711 G1 (Ablage: $store): Fremder in der Gruppe, der Server legt einen Kontodaten-Eintrag mit neuem Schlüssel an: geändert', () async {
        final (_, g, _) = await start(store: store);
        master(g, _fremd, k1);
        await nudge(g);
        expect(g.debugIdentityChanged, isNot(contains(_fremd)));
        master(g, _fremd, k2);
        await nudge(g, acct(<String, String>{_fremd: k2}));
        await nudge(g);
        expect(g.debugIdentityChanged, contains(_fremd), reason: 'docs/KONTAKTE.md: kein Fail-open bei inaktiver Ablage');
      });
    }

    for (final store in <bool>[true, false]) {
      test('#711 G1 (Ablage: $store): Fremder (ehemaliges Mitglied) mit Kontodaten-Eintrag beim Sitzungsbeginn, danach tauscht der Server Schlüssel und Eintrag: geändert', () async {
        final (_, g, _) = await start(store: store);
        await nudge(g, acct(<String, String>{_fremd: k1}));
        master(g, _fremd, k1);
        await nudge(g);
        expect(g.debugIdentityChanged, isNot(contains(_fremd)));
        master(g, _fremd, k2);
        await nudge(g, acct(<String, String>{_fremd: k2}));
        await nudge(g);
        expect(g.debugIdentityChanged, contains(_fremd), reason: 'Übernahme des Kontodaten-Eintrags im Fremden-Zweig wird Sitzungs-Pin (ohne Ablage)');
      });
    }

    test('#711 G1: mit Ablage bleibt die Übernahme eines Kontodaten-Eintrags eines anderen eigenen Geräts wie bisher (neues Mitglied, kein lokaler Pin)', () async {
      final (_, g, _) = await start(members: <String>[_me, _ben]);
      await nudge(g, acct(<String, String>{_ben: k2}));
      master(g, _ben, k2);
      await nudge(g);
      expect(familyIdentity(g, _ben), IdentityStatus.pinned);
      expect(g.localIdentityPins[_ben], k2);
    });

  });
}

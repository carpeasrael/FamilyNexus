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
// D1 bis D3 halten einen bekannten Mangel fest (Grenze G7, Folge-Issue #711) und werden dort bewusst umgestellt.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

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

        test('D1/D2 (bekannte Grenze G7, Folge-Issue #711) $tag: die erste Antwort kommt zuerst, der Server speichert k3 zuletzt: die Sitzung bleibt richtig', () async {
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
          expect(e.hs.pinPuts.last[uid], store ? k4 : k3, reason: 'so festgehalten: mit Ablage k4, ohne Ablage trägt das Schreiben den ersetzten Schlüssel (G7)');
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
    test('D3 (bekannte Grenze G7, Folge-Issue #711; ohne Ablage): Spiegel-Schreiben unterwegs, dann Akzeptieren, der Server verarbeitet den Spiegel zuletzt: die Sitzung bleibt richtig, das nächste Schreiben trägt den ersetzten Schlüssel', () async {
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
      expect(e.hs.pinPuts.last[klopf], k1, reason: 'so festgehalten (G7): das Schreiben trägt den ersetzten Schlüssel');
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
}

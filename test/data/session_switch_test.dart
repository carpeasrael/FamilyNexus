// Kontowechsel am selben Gerät, während ein Vorgang des alten Kontos (A) noch wartet (#757, E-119): Nichts davon wirkt auf
// das neue Konto (B). Mit echter Verschlüsselung; braucht vodozemac:
// `FN_VOD_LIB=/tmp/vod-target/release/ flutter test test/data/session_switch_test.dart`. Ohne Bibliothek übersprungen.
// Lebenszyklus und unverschlüsselte Abläufe stehen in `session_lifecycle_test.dart` (läuft immer).
//
// „Absicherung“ im Titel heißt: schon vor #757 grün. Alle anderen Tests waren ohne die Änderung rot.
import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/app/contact_factory.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/domain/book_room.dart';
import 'package:family_nexus/domain/calendar_event.dart' show EventVisibility;
import 'package:family_nexus/domain/contact_service.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vodozemac/vodozemac.dart' as vod;

import '../support/events.dart';
import '../support/memory_contact_store.dart';
import '../support/session_server.dart';

final String _vodLib = Platform.environment['FN_VOD_LIB'] ?? '/tmp/vod-target/release/';
final bool _vodAvailable = Directory(_vodLib).existsSync() &&
    Directory(_vodLib).listSync().any((f) => f.path.contains('vodozemac_bindings_dart'));

const String _dm = '!dm:hs.example';
const String _group = '!grp:hs.example';
final String _x = uid('x');

Future<void> _publishPrivate(SdkMatrixGateway g, String owner, {String title = 'Termin'}) =>
    g.publishPrivateEvent(ev(owner: uid(owner), title: title, visibility: EventVisibility.private));

Matcher get _notAllowed => isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed);

void main() {
  setUpAll(() async {
    if (!_vodAvailable) return;
    sqfliteFfiInit();
    TimeZones.ensureInitialized();
    await vod.init(libraryPath: _vodLib);
  });

  /// A ist angemeldet, sein privater Raum bekannt.
  Future<SessionRig> withPrivateRoom() async {
    final rig = await SessionRig.open();
    await rig.login('a');
    await rig.deliver(privateSync('a'), () => rig.knows(privateOf('a')), 'der private Raum von A');
    return rig;
  }

  group('Privater Raum (#757)', skip: _vodAvailable ? false : 'vodozemac-Bibliothek fehlt', () {
    for (final contact in <bool>[false, true]) {
      test('Wechsel, während A auf seinen neuen Raum wartet: ${contact ? 'der Kontaktdatensatz' : 'der Termin'} geht nicht in den Raum von B', () async {
        final rig = await SessionRig.open();
        await rig.login('a');
        final run = Running(() => contact
            ? rig.g.publishContactRecord(Contact(id: _x, state: ContactState.accepted, version: 1, updatedAt: DateTime.now().toUtc()))
            : _publishPrivate(rig.g, 'a'));
        await until(() => rig.hs.by('a', 'PUT', SdkMatrixGateway.privateAccountData).isNotEmpty, 'der Verweis von A');
        await rig.g.logout();
        await rig.login('b');
        await rig.deliver(privateSync('b'), () => rig.knows(privateOf('b')), 'der private Raum von B');
        expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten');
        await run.finished;
        expect(run.error, isA<GatewayException>());
        expect(rig.hs.sends, isEmpty);
      });
    }

    test('B veröffentlicht sofort: eigener Raum, Senden gelingt, der Vorgang von A erbt und stört nichts', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      final run = Running(() => _publishPrivate(rig.g, 'a'));
      await until(() => rig.hs.by('a', 'PUT', SdkMatrixGateway.privateAccountData).isNotEmpty, 'der Verweis von A');
      await rig.g.logout();
      await rig.login('b');
      final gate = rig.hs.hold('b', 'POST', '/createRoom');
      final first = Running(() => _publishPrivate(rig.g, 'b'));
      await until(() => rig.hs.by('b', 'POST', '/createRoom').isNotEmpty, 'createRoom von B', timeout: const Duration(seconds: 5));
      await run.finished;
      // Der alte Vorgang ist zu Ende, B legt noch an: Ein weiterer Aufrufer wartet mit, statt einen zweiten Raum anzulegen.
      final second = Running(() => _publishPrivate(rig.g, 'b', title: 'Zweiter'));
      await settle();
      expect(rig.hs.by('b', 'POST', '/createRoom'), hasLength(1));
      gate.complete();
      rig.hs.push(rig.token, privateSync('b'));
      await Future.wait(<Future<void>>[first.finished, second.finished]);
      expect(run.error, isA<GatewayException>());
      expect(first.error, isNull);
      expect(second.error, isNull);
      expect(rig.hs.by('b', 'POST', '/createRoom'), hasLength(1));
      expect(rig.hs.by('b', 'PUT', '/send/m.room.encrypted/'), hasLength(2));
      expect(rig.hs.sends, hasLength(2));
    });

    test('Wechsel, bevor createRoom antwortet: kein Verweis mit der Sitzung von B', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      final gate = rig.hs.hold('a', 'POST', '/createRoom');
      final run = Running(() => _publishPrivate(rig.g, 'a'));
      await until(() => rig.hs.by('a', 'POST', '/createRoom').isNotEmpty, 'createRoom von A');
      await rig.g.logout();
      await rig.login('b');
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, isNotNull);
      expect(rig.hs.by('b', 'PUT', SdkMatrixGateway.privateAccountData), isEmpty);
    });

    test('Wechsel während der Mitgliederabfrage: kein Senden', () async {
      final rig = await withPrivateRoom();
      final gate = rig.hs.hold('a', 'GET', '/members');
      final run = Running(() => _publishPrivate(rig.g, 'a'));
      await until(() => rig.hs.by('a', 'GET', '/members').isNotEmpty, '/members');
      await rig.g.logout();
      await rig.login('b');
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, isA<GatewayException>());
      expect(rig.hs.sends, isEmpty);
    });
  });

  group('Sendewiederholung des SDK (#757)', skip: _vodAvailable ? false : 'vodozemac-Bibliothek fehlt', () {
    test('B kennt den Raum nicht: nichts wird gesendet, auch nicht unverschlüsselt; beide Aufrufe enden zügig', () async {
      final rig = await withPrivateRoom();
      rig.hs.sendDown = true;
      final first = Running(() => _publishPrivate(rig.g, 'a', title: 'GEHEIM'));
      await until(() => rig.hs.sends.isNotEmpty, 'der erste Versuch');
      final second = Running(() => _publishPrivate(rig.g, 'a', title: 'GEHEIM'));
      await settle(const Duration(milliseconds: 100));
      await rig.g.logout();
      await rig.login('b');
      final before = rig.hs.sends.length;
      rig.hs.sendDown = false;
      await until(() => first.done && second.done, 'das Ende beider Sendungen', timeout: const Duration(seconds: 12));
      await settle(const Duration(seconds: 2));
      expect(first.error, isA<GatewayException>());
      expect(second.error, isA<GatewayException>());
      expect(rig.hs.sends.length, before);
      expect(rig.hs.sends.where((c) => c.body.contains('GEHEIM')), isEmpty);
    });

    for (final chat in <bool>[true, false]) {
      test('gemeinsame Familie: ${chat ? 'die Chatnachricht' : 'der geteilte Termin'} von A geht nicht im Namen von B hinaus', () async {
        final rig = await SessionRig.open();
        rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
        await rig.login('a');
        await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von A');
        rig.hs.sendDown = true;
        final run = Running(() => chat ? rig.g.sendMessage('VON-A') : rig.g.publishSharedEvent(ev(owner: uid('a'), title: 'VON-A')));
        await until(() => rig.hs.sends.isNotEmpty, 'der erste Versuch');
        await rig.g.logout();
        await rig.login('b');
        await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von B');
        rig.hs.sendDown = false;
        await until(() => run.done, 'das Ende der Sendung', timeout: const Duration(seconds: 12));
        await settle(const Duration(seconds: 2));
        expect(rig.hs.by('b', 'PUT', '/send/'), isEmpty);
      });
    }

    for (final fails in <bool>[false, true]) {
      test('die Sendung endet nach dem Abmelden (${fails ? 'Fehler' : 'Erfolg'}): nichts davon steht in der Datei von B', () async {
        final rig = await withPrivateRoom();
        final gate = rig.hs.hold('a', 'PUT', '/send/');
        final run = Running(() => _publishPrivate(rig.g, 'a', title: 'GEHEIM'));
        await until(() => rig.hs.sends.isNotEmpty, 'die Sendung');
        await rig.g.logout();
        rig.hs.sendDown = fails;
        gate.complete();
        await until(() => run.done, 'das Ende der Sendung', timeout: const Duration(seconds: 12));
        await rig.login('b');
        expect(rig.g.sdkClient!.rooms, isEmpty);
        await rig.g.close();
        for (final f in rig.dir.listSync().whereType<File>()) {
          expect(latin1.decode(f.readAsBytesSync()), isNot(contains('GEHEIM')), reason: f.path);
        }
      });
    }

    test('close() bei lebender Sitzung: keine weitere Sendung', () async {
      final rig = await withPrivateRoom();
      rig.hs.sendDown = true;
      final run = Running(() => _publishPrivate(rig.g, 'a', title: 'GEHEIM'));
      await until(() => rig.hs.sends.isNotEmpty, 'der erste Versuch');
      await rig.g.close();
      final before = rig.hs.sends.length;
      rig.hs.sendDown = false;
      await settle(const Duration(seconds: 3));
      expect(run.done, isTrue);
      expect(rig.hs.sends.length, before);
    });
  });

  group('Einladungen und Gespräche (#757)', skip: _vodAvailable ? false : 'vodozemac-Bibliothek fehlt', () {
    Map<String, Object?> familyInvite() => syncOf(invite: <String, List<Object?>>{
          kSwitchFamily: roomState(<String>['x'], rule: 'knock', invited: uid('a'), name: 'Familie'),
        });

    test('A nimmt eine Einladung an und wartet auf den Sync: der Familienverweis von B bleibt', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      await rig.deliver(familyInvite(), () => rig.g.invitations.isNotEmpty, 'die Einladung');
      final run = Running(() => rig.g.acceptInvitation(kSwitchFamily));
      await until(() => rig.hs.by('a', 'POST', '/join').isNotEmpty, '/join');
      await rig.g.logout();
      await rig.login('b');
      expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten');
      await run.finished;
      await settle();
      expect(run.error, isA<GatewayException>());
      expect(rig.hs.by('b', 'PUT', SdkMatrixGateway.familyAccountData), isEmpty);
    });

    test('Wechsel während der Abfrage der Beitrittsregel, B ist Mitglied derselben Familie: B tritt nicht aus', () async {
      final rig = await SessionRig.open();
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      await rig.login('a');
      await rig.deliver(familyInvite(), () => rig.g.invitations.isNotEmpty, 'die Einladung');
      final gate = rig.hs.hold('a', 'GET', '/state/m.room.join_rules');
      final run = Running(() => rig.g.acceptInvitation(kSwitchFamily));
      await until(() => rig.hs.by('a', 'POST', '/join').isNotEmpty, '/join');
      rig.hs.push(rig.token, familySync());
      await until(() => rig.hs.by('a', 'GET', '/state/m.room.join_rules').isNotEmpty, 'die Abfrage der Regel');
      await rig.g.logout();
      await rig.login('b');
      await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von B');
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, isA<GatewayException>());
      expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
      expect(rig.hs.by('b', 'PUT', SdkMatrixGateway.familyAccountData), isEmpty);
    });

    /// Der Einzelchat von A und B; [invited] sieht ihn erst als Einladung.
    List<Object?> pair(String creator, {String? invited}) => <Object?>[
          stateEvent('m.room.create', uid(creator), <String, Object?>{'room_version': '10'}),
          for (final u in <String>['a', 'b'])
            stateEvent('m.room.member', u == invited ? uid(creator) : uid(u), <String, Object?>{'membership': u == invited ? 'invite' : 'join', 'is_direct': true}, key: uid(u)),
          stateEvent('m.room.encryption', uid(creator), <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2'}),
          stateEvent('m.room.join_rules', uid(creator), <String, Object?>{'join_rule': 'invite'}),
          stateEvent('m.room.history_visibility', uid(creator), <String, Object?>{'history_visibility': 'shared'}),
        ];
    Map<String, Object?> pairJoined({List<Object?>? state, String? direct}) => syncOf(
          join: <String, Object?>{
            _dm: <String, Object?>{
              if (direct != null) 'summary': <String, Object?>{'m.joined_member_count': 2, 'm.invited_member_count': 0, 'm.heroes': <String>[direct]},
              'state': <String, Object?>{'events': state ?? pair('a')},
            },
          },
          account: <String, Map<String, Object?>>{
            if (direct != null) 'm.direct': <String, Object?>{direct: <String>[_dm]},
          },
        );

    test('A legt einen Kontakt-Chat mit B an, B nimmt ihn an: der alte Vorgang verlässt ihn nicht', () async {
      final rig = await SessionRig.open();
      rig.hs.created['a'] = _dm;
      await rig.login('a');
      rig.g.debugDevicesOf = (_) => <bool>[true];
      rig.g.setContactPolicy(ContactPolicy(enabled: true, contacts: <String, ContactState>{uid('b'): ContactState.outgoing}));
      await settle();
      final run = Running(() => rig.g.startContactChat(uid('b')));
      await until(() => rig.hs.by('a', 'POST', '/createRoom').isNotEmpty, 'createRoom');
      await settle(const Duration(milliseconds: 100));
      await rig.g.logout();
      await rig.login('b');
      expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten');
      await rig.deliver(syncOf(invite: <String, List<Object?>>{_dm: pair('a', invited: 'b')}), () => rig.knows(_dm), 'die Einladung');
      rig.hs.push(rig.token, pairJoined());
      await settle(const Duration(seconds: 1));
      expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
    });

    test('A tritt dem Einzelchat von B bei: B verlässt ihn nach dem Wechsel nicht', () async {
      final rig = await SessionRig.open();
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      await rig.login('a');
      await rig.deliver(familySync(), () => rig.g.family != null, 'die Familie von A');
      await settle();
      final gate = rig.hs.hold('a', 'POST', '/join');
      rig.hs.push(rig.token, syncOf(invite: <String, List<Object?>>{_dm: pair('b', invited: 'a')}));
      await until(() => rig.hs.by('a', 'POST', '/join').isNotEmpty, 'der Beitritt von A');
      await rig.g.logout();
      await rig.login('b');
      gate.complete();
      await rig.deliver(pairJoined(state: pair('b')), () => rig.knows(_dm), 'der Einzelchat von B');
      await settle(const Duration(seconds: 1));
      expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
    });

    test('A verlässt ein Gespräch, das auch B hat: das von B bleibt, A bekommt keinen Erfolg gemeldet', () async {
      final rig = await SessionRig.open();
      bool shown() => rig.g.threads.any((t) => t.id == _dm);
      ContactPolicy accepted(String u) => ContactPolicy(enabled: true, contacts: <String, ContactState>{uid(u): ContactState.accepted});
      await rig.login('a');
      rig.g.setContactPolicy(accepted('b'));
      await rig.deliver(pairJoined(direct: uid('b')), shown, 'das Gespräch von A');
      final gate = rig.hs.hold('a', 'POST', '/leave');
      final run = Running(() => rig.g.leaveConversation(_dm));
      await until(() => rig.hs.by('a', 'POST', '/leave').isNotEmpty, '/leave');
      await rig.g.logout();
      await rig.login('b');
      rig.g.setContactPolicy(accepted('a'));
      await rig.deliver(pairJoined(direct: uid('a')), shown, 'das Gespräch von B');
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, _notAllowed);
      expect(shown(), isTrue);
    });
  });

  group('Geschlossener Kontakt-Controller (#757)', skip: _vodAvailable ? false : 'vodozemac-Bibliothek fehlt', () {
    for (final (name, call) in <(String, Future<Object?> Function(ContactServices))>[
      ('eine Gruppe anlegen', (s) => s.controller.createGroup('FREMD')),
      ('eine Gruppeneinladung ablehnen', (s) => s.controller.declineGroup(_group)),
    ]) {
      test('A ist geschlossen, B angemeldet: $name geht nicht im Namen von B hinaus', () async {
        final store = MemoryContactStore();
        final rig = await SessionRig.open();
        Future<ContactServices> open(String user) async {
          await rig.login(user);
          await ContactService(store: store, myUserId: uid(user)).setEnabled(true);
          final s = buildContactServices(gateway: rig.g, userId: uid(user), contactStore: store, contactsEnabled: true)!..start();
          final first = syncOf(
            join: <String, Object?>{privateOf(user): joinedRoom(<String>[user])},
            invite: <String, List<Object?>>{_group: roomState(<String>['x'], rule: 'invite', history: 'invited', invited: uid(user))},
            account: privateAccount(user),
          );
          await rig.deliver(first, () => s.controller.enabled && s.controller.requests.isNotEmpty, 'die Anfrage bei $user');
          return s;
        }

        final a = await open('a');
        await rig.g.logout();
        await a.close();
        await store.wipe();
        final b = await open('b');
        addTearDown(b.close);
        await expectLater(call(a), throwsA(_notAllowed));
        await settle();
        expect(rig.hs.by('b', 'POST', '/createRoom'), isEmpty);
        expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
      });
    }
  });

  group('Kassenbuch (#757)', skip: _vodAvailable ? false : 'vodozemac-Bibliothek fehlt', () {
    const book = '!buch:hs.example';

    Future<SessionRig> inFamily() async {
      final rig = await SessionRig.open(cashBooks: true);
      rig.hs.members[kSwitchFamily] = <String>['a', 'b'];
      await rig.login('a');
      await rig.deliver(familySync(), () => rig.g.family?.members.length == 2, 'die Familie von A');
      return rig;
    }

    test('A legt ein Buch an und wartet auf den Sync: nach dem Wechsel kein Erfolg (der Controller speicherte es sonst bei B)', () async {
      final rig = await inFamily();
      rig.hs.created['a'] = book;
      final run = Running(rig.g.createBook);
      await until(() => run.done || rig.hs.by('a', 'POST', '/createRoom').isNotEmpty, 'createRoom');
      await settle(const Duration(milliseconds: 100));
      await rig.g.logout();
      await rig.login('b');
      expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten: ${run.error}');
      await run.finished;
      expect(run.error, _notAllowed);
      expect(rig.hs.by('b', 'PUT', '/pushrules/'), isEmpty);
    });

    test('A nimmt die Einladung in das Buch von B an, Wechsel zu B: B verlässt sein Buch nicht', () async {
      final rig = await inFamily();
      List<Object?> state({required bool invited}) => <Object?>[
            stateEvent('m.room.create', uid('b'), <String, Object?>{'room_version': '10', ...BookRoomMarker.cashCreationContent(kSwitchFamily)}),
            ...roomState(<String>['b'], rule: 'invite', history: 'invited', invited: invited ? uid('a') : null).skip(1),
          ];
      await rig.deliver(syncOf(invite: <String, List<Object?>>{book: state(invited: true)}), () => rig.g.bookInvitations.isNotEmpty, 'die Einladung');
      final run = Running(() => rig.g.acceptBookInvitation(book));
      await until(() => run.done || rig.hs.by('a', 'POST', '/join').isNotEmpty, '/join');
      await rig.g.logout();
      await rig.login('b');
      expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten: ${run.error}');
      rig.hs.push(
        rig.token,
        syncOf(join: <String, Object?>{
          book: <String, Object?>{
            'state': <String, Object?>{'events': state(invited: false)},
          },
        }),
      );
      await until(() => rig.knows(book), 'das Buch von B');
      await run.finished;
      await settle();
      expect(run.error, isNotNull);
      expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
    });
  });

  group('Gruppen (#757)', skip: _vodAvailable ? false : 'vodozemac-Bibliothek fehlt', () {
    Map<String, Object?> groupSync(String u) => syncOf(
          join: <String, Object?>{
            privateOf(u): joinedRoom(<String>[u]),
            _group: joinedRoom(<String>['x', 'a', 'b'], rule: 'invite', history: 'invited'),
          },
          account: privateAccount(u),
        );
    const policy = ContactPolicy(enabled: true, groups: <String>{_group});

    test('Wechsel während der Mitgliederabfrage vor dem Senden: nichts geht hinaus, auch nicht als B', () async {
      final rig = await SessionRig.open();
      rig.hs.members[_group] = <String>['x', 'a', 'b'];
      bool shown() => rig.g.threads.any((t) => t.id == _group);
      await rig.login('a');
      rig.g.debugDevicesOf = (_) => <bool>[true];
      rig.g.setContactPolicy(policy);
      final gate = rig.hs.hold('a', 'GET', '$_group/members');
      // Der Sync nennt nur einen Teil der Mitglieder: Das Senden muss die Liste erst abrufen.
      final partial = syncOf(join: <String, Object?>{
        _group: <String, Object?>{
          ...joinedRoom(<String>['x', 'a'], rule: 'invite', history: 'invited'),
          'summary': <String, Object?>{'m.joined_member_count': 3, 'm.invited_member_count': 0},
        },
      });
      await rig.deliver(partial, shown, 'die Gruppe von A');
      await rig.g.openThread(_group);
      final run = Running(() => rig.g.sendMessage('VON-A', threadId: _group));
      await until(() => rig.hs.by('a', 'GET', '$_group/members').isNotEmpty, '/members');
      await settle(const Duration(milliseconds: 100));
      expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten: ${run.error}');
      await rig.g.logout();
      await rig.login('b');
      rig.g.setContactPolicy(policy);
      await rig.deliver(groupSync('b'), shown, 'die Gruppe von B');
      // B ist in der Gruppe sendebereit: Nur die Sitzung trennt den Vorgang von A noch vom Senden.
      await rig.g.openThread(_group);
      // Bis die Mitgliederliste geladen und abgeglichen ist, lehnt das Gateway noch ab.
      for (var i = 0; i < 100 && rig.hs.sends.isEmpty; i++) {
        try {
          await rig.g.sendMessage('VON-B', threadId: _group);
        } on GatewayException catch (_) {
          await settle(const Duration(milliseconds: 50));
        }
      }
      final before = rig.hs.sends.length;
      expect(before, 1);
      gate.complete();
      await until(() => run.done, 'das Ende von A', timeout: const Duration(seconds: 12));
      await settle(const Duration(seconds: 1));
      expect(run.error, isA<GatewayException>());
      expect(rig.hs.sends.length, before);
    });

    test('A legt eine Gruppe an, Wechsel vor der Antwort: kein Vermerk und kein Austritt bei B', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      rig.g.setContactPolicy(const ContactPolicy(enabled: true));
      final gate = rig.hs.hold('a', 'POST', '/createRoom');
      final run = Running(() => rig.g.createGroup('Gruppe'));
      await until(() => rig.hs.by('a', 'POST', '/createRoom').isNotEmpty, 'createRoom');
      await rig.g.logout();
      await rig.login('b');
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, isA<GatewayException>());
      expect(rig.g.debugCreatingGroups, isEmpty);
      expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
    });

    // -------------------------------------------- Kontakt-Dienste mit gemeinsamer Ablage

    late MemoryContactStore store;
    setUp(() => store = MemoryContactStore());

    ContactServices services(SessionRig rig, String u) => buildContactServices(gateway: rig.g, userId: uid(u), contactStore: store, contactsEnabled: true)!..start();
    ContactService of(String u) => ContactService(store: store, myUserId: uid(u));

    /// Abmelden wie `AppRoot`: Sitzung beenden, Dienste schließen und auslaufen lassen, Ablage leeren.
    Future<void> signOut(SessionRig rig, ContactServices a) async {
      await rig.g.logout();
      await a.close();
      await store.wipe();
      expect(await store.all(), isEmpty);
    }

    Future<ContactRecord> record(String id) async => (await store.all()).singleWhere((r) => r.id == id);

    test('Controller, Gruppe anlegen: der Datensatz von A landet nicht bei B', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      await of('a').setEnabled(true);
      final a = services(rig, 'a');
      await until(() => a.controller.enabled, 'der Kontaktbereich');
      final run = Running(() => a.controller.createGroup('Gruppe'));
      await until(() => rig.hs.by('a', 'POST', '/createRoom').any((c) => c.body.contains('Gruppe')), 'createRoom');
      await settle(const Duration(milliseconds: 200));
      await signOut(rig, a);
      await rig.login('b');
      await rig.deliver(privateSync('b'), () => rig.knows(privateOf('b')), 'der private Raum von B');
      final b = services(rig, 'b');
      addTearDown(b.close);
      expect(run.done, isFalse, reason: 'A muss beim Wechsel noch warten');
      await run.finished;
      b.sync.kick();
      await settle(const Duration(seconds: 1));
      expect(run.error, isNotNull);
      expect(await store.all(), isEmpty);
      expect(rig.hs.by('b', 'PUT', '/send/'), isEmpty);
    });

    test('Controller, Gruppe verlassen: der Datensatz von B derselben Gruppe bleibt', () async {
      final rig = await SessionRig.open();
      bool shown() => rig.g.threads.any((t) => t.id == _group);
      await rig.login('a');
      await of('a').setEnabled(true);
      await of('a').addGroup(_group);
      final a = services(rig, 'a');
      await rig.deliver(groupSync('a'), shown, 'die Gruppe von A');
      final gate = rig.hs.hold('a', 'POST', '/leave');
      final run = Running(() => a.controller.leaveGroup(_group));
      await until(() => rig.hs.by('a', 'POST', '/leave').isNotEmpty, '/leave');
      await signOut(rig, a);
      await rig.login('b');
      await of('b').setEnabled(true);
      await of('b').addGroup(_group);
      final b = services(rig, 'b');
      addTearDown(b.close);
      await rig.deliver(groupSync('b'), shown, 'die Gruppe von B');
      gate.complete();
      await run.finished;
      await settle(const Duration(seconds: 1));
      expect(run.error, isNotNull);
      final r = await record(_group);
      expect((r.version, r.deleted), (1, false));
    });

    test('Controller, Kontakt entfernen: derselbe Kontakt von B bleibt', () async {
      final rig = await SessionRig.open();
      Map<String, Object?> withX(String u) => syncOf(
            join: <String, Object?>{
              privateOf(u): joinedRoom(<String>[u]),
              '!mit$u:hs.example': <String, Object?>{
                ...joinedRoom(<String>[u, _x], rule: 'invite'),
                'summary': <String, Object?>{'m.joined_member_count': 2, 'm.invited_member_count': 0, 'm.heroes': <String>[_x]},
              },
            },
            account: <String, Map<String, Object?>>{
              ...privateAccount(u),
              'm.direct': <String, Object?>{_x: <String>['!mit$u:hs.example']},
            },
          );
      await rig.login('a');
      await of('a').setEnabled(true);
      await of('a').addAccepted(_x);
      final a = services(rig, 'a');
      await rig.deliver(withX('a'), () => a.controller.contacts.any((c) => c.threadId != null), 'das Gespräch von A');
      final gate = rig.hs.hold('a', 'POST', '/leave');
      final run = Running(() => a.controller.remove(_x));
      await until(() => rig.hs.by('a', 'POST', '/leave').isNotEmpty, '/leave');
      await signOut(rig, a);
      await rig.login('b');
      await of('b').addAccepted(_x);
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, isNotNull);
      final r = await record(_x);
      expect((r.version, r.deleted), (1, false));
    });

    test('Controller, gescheiterter Beitritt: die Rücknahme trifft den gleichen Datensatz von B nicht, B tritt nicht aus', () async {
      final rig = await SessionRig.open();
      await rig.login('a');
      await of('a').setEnabled(true);
      final a = services(rig, 'a');
      await rig.deliver(
        syncOf(invite: <String, List<Object?>>{_group: roomState(<String>['x'], rule: 'invite', history: 'invited', invited: uid('a'))}),
        () => a.controller.requests.any((r) => r.roomId == _group),
        'die Gruppenanfrage',
      );
      final gate = rig.hs.hold('a', 'POST', '/join');
      final run = Running(() => a.controller.acceptGroup(_group));
      await until(() => rig.hs.by('a', 'POST', '/join').isNotEmpty, '/join');
      await signOut(rig, a);
      await rig.login('b');
      await of('b').addGroup(_group);
      gate.complete();
      await run.finished;
      await settle();
      expect(run.error, isNotNull);
      final r = await record(_group);
      expect((r.version, r.deleted), (1, false));
      expect(rig.hs.by('b', 'POST', '/leave'), isEmpty);
    });

    test('Sendedurchlauf von A mit mehreren Datensätzen: die Warteschlange von B bleibt unberührt', () async {
      final rig = await withPrivateRoom();
      final a = services(rig, 'a');
      final gate = rig.hs.hold('a', 'PUT', '/send/');
      final ids = <String>[for (final u in <String>['x', 'y', 'z']) uid(u)];
      for (final id in ids) {
        await a.sync.service.addAccepted(id);
      }
      a.sync.kick();
      await until(() => rig.hs.by('a', 'PUT', '/send/').isNotEmpty, 'die erste Sendung');
      await signOut(rig, a);
      await rig.login('b');
      await rig.deliver(privateSync('b'), () => rig.knows(privateOf('b')), 'der private Raum von B');
      for (final id in ids) {
        await of('b').addAccepted(id);
      }
      gate.complete();
      await settle(const Duration(seconds: 2));
      expect((await store.pending()).map((r) => r.id), unorderedEquals(ids));
      expect(rig.hs.by('b', 'PUT', '/send/'), isEmpty);
    });
  });
}

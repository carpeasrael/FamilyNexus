import 'dart:io';

import 'package:family_nexus/data/matrix/chat_mapper.dart';
import 'package:family_nexus/data/matrix/contact_signal_scan.dart';
import 'package:family_nexus/data/matrix/local_sends.dart';
import 'package:family_nexus/data/matrix/presence_intake.dart';
import 'package:family_nexus/domain/anniversary_codec.dart';
import 'package:family_nexus/domain/avatar_photo.dart';
import 'package:family_nexus/domain/cash_book.dart';
import 'package:family_nexus/domain/chat.dart' show ChatMessage;
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/conversation_policy.dart';
import 'package:family_nexus/domain/event_codec.dart';
import 'package:family_nexus/domain/event_theme_codec.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/presence.dart';
import 'package:family_nexus/domain/shopping.dart';
import 'package:family_nexus/domain/task_codec.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
// ignore: implementation_imports
import 'package:matrix/src/models/timeline_chunk.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #119, K6 (E-114, §13 „Sicherheit“): Pen-Tests der Kontakte gegen feindselige Gegenüber. Eigene Datei neben
/// `penetration_test.dart` (Familie) und `contact_log_test.dart` (Abnahme 12, Laufzeit-Logtest).
///
/// **Mechanismus „rot ohne Schutz“:** Jeder Test hat einen **Kontrollfall am echten Produktionscode**, der dieselbe Eingabe über den
/// zulässigen Pfad schickt und dort die Wirkung erwartet; er belegt, dass der Aufbau die Wirkung überhaupt auslöst. Die
/// Mutationsprobe (Schutz kurz entfernen, Test rot) steht im PR-Text von K6.
///
/// **Stand je Fall (Einstufung steht auch in `docs/TESTPLAN_KONTAKTE.md`):**
/// - Fall 1 (Anwendungsereignisse im Kontakt- und Gruppenraum): Gateway-Ebene in `test/data/book_gateway_sync_test.dart`
///   („I4 (K6)“), hier nur die Typenliste; zusätzlich Quelltextwächter `architecture_contacts_test.dart`.
/// - Fall 2 (`event_ref`): Mapper-Ebene hier; Gateway-Rendering **nicht belegt** (Wächter `event_ref_wiring_test.dart`).
/// - Fall 3 (Online-Status): hier über alle Kombinationen (`PresenceIntake`); der Eingang selbst (SDK-To-Device) hat keinen Harness.
/// - Fall 4, 5, 6, 7, 8, 9: hier auf Einheitenebene; Gateway-Verhalten der Fälle 7 und 8 **nicht belegt** (Widget- und Sync-Tests bleiben).
void main() {
  const me = '@ich:hs.example';
  const ben = '@ben:hs.example';
  const fremd = '@fremd:hs.example';

  group('Fall 1/4: Anwendungsereignisse eines Kontakts erzeugen nie ein Kontaktsignal', () {
    final appTypes = <String>[
      EventCodec.sharedType,
      EventCodec.rsvpType,
      EventCodec.privateType,
      ShoppingCodec.type,
      TaskCodec.listType,
      TaskCodec.logType,
      EventThemeCodec.type,
      AnniversaryCodec.type,
      AvatarPhotoCodec.type,
      AvatarResetCodec.type,
      MemberPolicyCodec.type,
      TimeOffCodec.type,
      CashBookCodec.metaType,
      CashBookCodec.entryType,
    ];

    test('Kontrollfall: der Kontaktdatensatz vom eigenen Konto im privaten Raum wird angenommen', () {
      expect(ContactSignalScan.accepts(ContactCodec.type, me, me, shared: false), isTrue);
    });

    test('jeder andere App-Typ (Kalender, Einkauf, Aufgaben, Thema, Geburtstag, Avatar, Kassenbuch, Sperre): nie, auch nicht vom eigenen Konto', () {
      expect(appTypes.toSet(), hasLength(appTypes.length), reason: 'Typen sind verschieden');
      for (final t in appTypes) {
        for (final shared in <bool>[true, false]) {
          for (final sender in <String>[me, fremd, '']) {
            expect(ContactSignalScan.accepts(t, sender, me, shared: shared), isFalse, reason: '$t $sender shared=$shared');
          }
        }
      }
    });

    test('der Kontaktdatensatz eines Kontakts (fremder Absender) und im Familienraum: nie (Fälschung)', () {
      expect(ContactSignalScan.accepts(ContactCodec.type, fremd, me, shared: false), isFalse);
      expect(ContactSignalScan.accepts(ContactCodec.type, fremd, me, shared: true), isFalse);
      expect(ContactSignalScan.accepts(ContactCodec.type, me, me, shared: true), isFalse);
    });
  });

  group('Fall 2: event_ref in Kontakt- und Gruppennachrichten (B3)', () {
    late Client client;
    late Room room;
    var n = 0;
    setUpAll(sqfliteFfiInit);
    setUp(() async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      client = Client('pen', database: await MatrixSdkDatabase.init('pen${n++}', database: db));
      room = Room(id: '!kontakt:hs.example', client: client);
    });

    const ref = '0b1f6c2e-3a4d-4e5f-8a9b-0c1d2e3f4a5b';
    Event msg(String sender) => Event.fromJson(<String, Object?>{
          'type': 'm.room.message',
          'event_id': r'$a',
          'sender': sender,
          'origin_server_ts': 1000,
          'content': <String, Object?>{'msgtype': 'm.text', 'body': 'Zum Termin', 'de.inneso.familynexus.event_ref': ref},
          'original_source': <String, Object?>{
            'type': 'm.room.encrypted',
            'event_id': r'$a',
            'sender': sender,
            'origin_server_ts': 1000,
            'content': <String, Object?>{'algorithm': 'm.megolm.v1.aes-sha2', 'ciphertext': 'x'},
          },
        }, room);

    List<ChatMessage> map(Event e, {required bool allow}) => ChatMapper.messages(
          Timeline(room: room, chunk: TimelineChunk(events: <Event>[e])),
          threadId: allow ? 'family' : '!kontakt:hs.example',
          sends: LocalSends(),
          allowEventRefs: allow,
        );

    test('Kontrollfall: im Familienraum (allowEventRefs) zeigt derselbe Inhalt die Terminkarte', () {
      expect(map(msg(ben), allow: true).single.sharedEventId, ref);
    });

    test('im Kontakt- oder Gruppenraum (Standard, kein allowEventRefs) bleibt der Text, der Verweis fällt weg', () {
      final m = map(msg(fremd), allow: false).single;
      expect(m.sharedEventId, isNull);
      expect(m.body, 'Zum Termin');
    });

    test('ohne Angabe gilt der sichere Standard', () {
      final m = ChatMapper.messages(Timeline(room: room, chunk: TimelineChunk(events: <Event>[msg(fremd)])), threadId: 'x', sends: LocalSends()).single;
      expect(m.sharedEventId, isNull);
    });
  });

  group('Fall 3: Online-Status nur von einem beigetretenen Familienmitglied, verschlüsselt (I4)', () {
    bool accepts({
      String type = PresenceCodec.type,
      bool encrypted = true,
      bool familyKnown = true,
      String sender = ben,
      String? me = me,
      bool joinedMember = true,
    }) =>
        PresenceIntake.accepts(
          type: type,
          expectedType: PresenceCodec.type,
          encrypted: encrypted,
          familyKnown: familyKnown,
          sender: sender,
          me: me,
          senderIsJoinedMember: joinedMember,
        );

    test('Kontrollfall: beigetretenes Mitglied, verschlüsselt, richtiger Typ: angenommen', () {
      expect(accepts(), isTrue);
    });

    test('Kontakt (kein Mitglied), auch verschlüsselt: nie', () {
      expect(accepts(sender: fremd, joinedMember: false), isFalse);
    });

    test('Mitglied, aber unverschlüsselt (Server könnte es fälschen): nie', () {
      expect(accepts(encrypted: false), isFalse);
    });

    test('Kontakt und unverschlüsselt: nie', () {
      expect(accepts(sender: fremd, joinedMember: false, encrypted: false), isFalse);
    });

    test('keine bekannte Familie, eigenes Konto, anderer Typ: nie', () {
      expect(accepts(familyKnown: false), isFalse);
      expect(accepts(sender: me), isFalse);
      expect(accepts(type: 'm.room.message'), isFalse);
      expect(accepts(type: '${PresenceCodec.type}x'), isFalse);
    });

    test('alle Kombinationen: angenommen wird genau eine (Mitglied, verschlüsselt, Familie bekannt, nicht ich, Typ)', () {
      var accepted = 0;
      for (final type in <String>[PresenceCodec.type, 'x']) {
        for (final enc in <bool>[true, false]) {
          for (final fam in <bool>[true, false]) {
            for (final sender in <String>[ben, me, fremd]) {
              for (final joined in <bool>[true, false]) {
                if (accepts(type: type, encrypted: enc, familyKnown: fam, sender: sender, joinedMember: joined)) {
                  accepted++;
                  expect(type == PresenceCodec.type && enc && fam && sender != me && joined, isTrue, reason: '$type $enc $fam $sender $joined');
                }
              }
            }
          }
        }
      }
      // Genau die Kombinationen mit `joined` und fremdem Absender (der Aufrufer setzt `joined` nur für Mitglieder).
      expect(accepted, 2);
    });

    test('Quelltextwächter: der Eingang entscheidet nur über PresenceIntake.accepts, genau einmal, vor der Auswertung', () {
      final t = File('lib/data/matrix/gateway/presence.dart').readAsStringSync();
      expect('PresenceIntake.accepts('.allMatches(t).length, 1);
      expect(t.indexOf('PresenceIntake.accepts('), lessThan(t.indexOf('PresenceCodec.decode(')));
      expect(t, contains('encrypted: e.encryptedContent != null'));
      expect(t, contains('senderIsJoinedMember: f?.member(e.sender)?.status == MemberStatus.joined'));
    });
  });

  group('Fall 5/6/7/8: Einstufung (I1, I2, I5, B1)', () {
    const ctx = PolicyContext(
      myUserId: me,
      joinedMembers: <String>{me, ben},
      membersLoaded: true,
      contactsEnabled: true,
      familyIds: <String>{me, ben},
      contacts: <String, ContactState>{fremd: ContactState.accepted},
    );

    RoomFacts joined({bool megolm = true, int joinedCount = 2, int invited = 0}) => RoomFacts(
          id: '!dm:hs.example',
          membership: RoomMembership.join,
          peerId: fremd,
          megolm: megolm,
          joinedCount: joinedCount,
          invitedCount: invited,
          peerMembership: PeerMembership.join,
        );

    RoomFacts invite({String from = fremd, String? rule, bool direct = true}) => RoomFacts(
          id: '!x:hs.example',
          membership: RoomMembership.invite,
          inviterId: from,
          inviteIsDirect: direct,
          joinRule: rule,
        );

    test('Kontrollfall: verschlüsselter Zweierraum mit angenommenem Kontakt ist ein Kontakt-Einzelchat', () {
      expect(ConversationPolicy.classify(joined(), ctx), RoomClass.contactDirect);
    });

    test('Fall 5: unverschlüsselter Raum, auf drei vergrößerter Zweierraum, eine eingeladene dritte Person: nie ein Einzelchat', () {
      expect(ConversationPolicy.classify(joined(megolm: false), ctx), RoomClass.ignored);
      expect(ConversationPolicy.classify(joined(joinedCount: 3), ctx), RoomClass.ignored);
      expect(ConversationPolicy.classify(joined(invited: 1), ctx), RoomClass.ignored);
    });

    test('Fall 7 (I1): ohne eingeschalteten Bereich nie eine Kontaktklasse, auch nicht für Anfragen Fremder', () {
      const off = PolicyContext(myUserId: me, joinedMembers: <String>{me, ben}, membersLoaded: true, contacts: <String, ContactState>{fremd: ContactState.accepted});
      expect(ConversationPolicy.classify(joined(), off), RoomClass.ignored);
      expect(ConversationPolicy.classify(invite(from: '@unbekannt:hs.example'), off), RoomClass.ignored);
      expect(ConversationPolicy.classify(invite(from: '@unbekannt:hs.example', rule: 'invite', direct: false), off), RoomClass.ignored);
      // Kontrolle: mit eingeschaltetem Bereich ist dieselbe Einladung eine Anfrage.
      expect(ConversationPolicy.classify(invite(from: '@unbekannt:hs.example'), ctx), RoomClass.contactRequest);
      expect(ConversationPolicy.classify(invite(from: '@unbekannt:hs.example', rule: 'invite', direct: false), ctx), RoomClass.contactRequest);
    });

    test('Fall 8: ein blockierter Absender ist unsichtbar (Einzelchat, Anfrage, Gruppenanfrage), derselbe nicht blockiert nicht', () {
      const blocked = PolicyContext(
        myUserId: me,
        joinedMembers: <String>{me, ben},
        membersLoaded: true,
        contactsEnabled: true,
        familyIds: <String>{me, ben},
        contacts: <String, ContactState>{fremd: ContactState.accepted},
        blockedUsers: <String>{fremd, '@unbekannt:hs.example'},
      );
      expect(ConversationPolicy.classify(joined(), blocked), RoomClass.ignored);
      expect(ConversationPolicy.classify(invite(from: '@unbekannt:hs.example'), blocked), RoomClass.ignored);
      expect(ConversationPolicy.classify(invite(from: '@unbekannt:hs.example', rule: 'invite', direct: false), blocked), RoomClass.ignored);
      expect(ConversationPolicy.classify(invite(from: '@unbekannt:hs.example'), ctx), RoomClass.contactRequest, reason: 'Kontrollfall');
    });

    test('Fall 6 (B1): eine Gruppeneinladung (join_rule invite) ist nie eine Familieneinladung; knock oder unbekannt bleibt Familieneinladung', () {
      const noFamily = PolicyContext(myUserId: me, membersLoaded: true, contactsEnabled: true);
      expect(ConversationPolicy.classify(invite(rule: 'invite', direct: false), noFamily), RoomClass.contactRequest);
      expect(ConversationPolicy.classify(invite(rule: 'knock', direct: false), noFamily), RoomClass.familyInvite, reason: 'Kontrollfall: Familieneinladung');
      expect(ConversationPolicy.classify(invite(rule: null, direct: false), noFamily), RoomClass.familyInvite);
    });
  });

  group('Fall 9: feindliche Kennungen (Injektion bis in die Anzeige)', () {
    test('Kontrollfall: gültige Kennung und gültiger Link werden angenommen, der Servername klein', () {
      expect(ContactId.parse('@anna:Example.org'), '@anna:example.org');
      expect(ContactId.parse('https://matrix.to/#/@anna:example.org'), '@anna:example.org');
    });

    test('Steuerzeichen, Leerraum, Bidi, Überlänge, Raum-IDs, Aliasse, fremde Hosts, Zugangsdaten, Doppelkodierung: null', () {
      for (final bad in <String>[
        '@anna:exam\nple.org',
        '@anna :example.org',
        '@ann\u202ea:example.org',
        '@ann\u0000a:example.org',
        '@anna:example.org/../x',
        'https://matrix.to/#/@anna:example.org?via=${'x' * 1000}',
        '@${'a' * 300}:example.org',
        '@Anna:example.org',
        '!room:example.org',
        '#alias:example.org',
        '@anna',
        '@:example.org',
        '@anna:',
        'https://evil.org/#/@anna:example.org',
        'https://matrix.to.evil.org/#/@anna:example.org',
        'https://user:pw@matrix.to/#/@anna:example.org',
        'https://matrix.to:8443/#/@anna:example.org',
        'http://matrix.to/#/@anna:example.org',
        'https://matrix.to/#/%2540anna:example.org',
        'https://matrix.to/#/!room:example.org',
        'https://matrix.to/#/@anna:example.org/\$event',
        'javascript:alert(1)',
        '',
        '   ',
      ]) {
        expect(ContactId.parse(bad), isNull, reason: bad.replaceAll('\u0000', '\\0'));
      }
    });
  });
}

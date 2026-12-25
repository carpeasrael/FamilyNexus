/// Aussagen des Datenschutztexts zu Kontakten (#727) gegen die gespeicherten Felder: `Contact.fields`,
/// `GroupRecord.fields` und `ContactPrefs.fields` in `lib/domain/contacts.dart` haben kein Namensfeld.
/// Grenze #727: Pflichtwendungen und ein Satzverbot, nicht der ganze Wortlaut.
///
/// #728 (mit der Anpassung aus #703) bindet seine Aussagen als ganze Sätze. Die Weichen dahinter: Blockieren
/// entscheidet nach `Family.member` im Moment des Blockierens (`contact_controller.dart`, `_blockPerson`); in den
/// Konto-Spiegel `identity_pins` kommen neue Einträge nur für beigetretene Familienmitglieder, alte bleiben
/// (`gateway/identities.dart`, `_memberPins`). Ein nicht gebundener Satz könnte widersprechen; dagegen steht die Satzzahl.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

typedef _Phrases = ({
  String privateRoom,
  String displayName,
  List<String> required,
  String namesStart,
  List<String> namesSentence,
});

const _Phrases _de = (
  privateRoom: 'privaten Raum',
  displayName: 'Anzeigename',
  required: [
    'Raumkennung des gemeinsamen Chats',
    'Zeitpunkt der letzten Änderung',
    'bleiben in dessen Verlauf',
  ],
  namesStart: 'Anzeigenamen deiner Kontakte',
  namesSentence: [
    'nicht in dieser Liste',
    'verschlüsselt in der Datenbank auf deinen Geräten',
  ],
);

const _Phrases _en = (
  privateRoom: 'private room',
  displayName: 'display name',
  required: [
    'room ID of the shared chat',
    'time of the last change',
    'remain in its history',
  ],
  namesStart: 'Display names of your contacts',
  namesSentence: [
    'not part of this list',
    'encrypted, in the database on your devices',
  ],
);

String _body(String language) => _text(language, 'privacyContactsBody');

const Map<String, String> _s = {
  'f1lists': 'Termine, Listen und Online-Status werden nie an Kontakte gesendet und nie in Gruppen geteilt',
  'f1receipts':
      'In Chats mit Kontakten und in Gruppen sendet die App nie öffentliche Lesebestätigungen, an kein Mitglied, '
      'unabhängig von „Lesebestätigung senden“',
  'f2':
      'In einer Gruppe sieht jedes Mitglied Anzeigenamen und Benutzer-ID aller anderen; neue Mitglieder können '
      'Nachrichten von vor ihrer Einladung nicht lesen',
  'f3record':
      'Mit eingeschalteten Kontakten wird eine Blockierung im Bereich Kontakte (Kontakte, Anfragen, Gruppen) '
      'zusätzlich verschlüsselt im privaten Raum deines Kontos vermerkt, damit sie auf allen deinen Geräten gilt, '
      'aber nur, wenn die Person beim Blockieren nicht im Familienraum steht',
  'f3local':
      'Blockierst du Personen im Familienraum (Familienmitglieder, in die Familie Eingeladene und Personen mit '
      'Beitrittsanfrage) oder blockierst du jemanden im Familienchat oder in Einzelchats der Familie, gilt die '
      'Blockierung nur auf dem Gerät, auf dem du sie setzt',
  'f4device':
      'Welchen Sicherheitsschlüssel deine Kontakte und Gruppenmitglieder verwenden, vermerkt die App, um Änderungen '
      'zu erkennen, verschlüsselt auf dem jeweiligen Gerät, höchstens bis zum Abmelden',
  'f4account':
      'Für Familienmitglieder kann der Vermerk zusätzlich in den Kontodaten deines Kontos beim Anbieter liegen, '
      'nicht Ende-zu-Ende-verschlüsselt; dort bleibt er auch, wenn sie später keine Familienmitglieder mehr sind, '
      'auch nach einem Familienwechsel',
  'f4legacy':
      'Aus früheren App-Versionen können dort auch Vermerke über Personen stehen, die damals in die Familie '
      'eingeladen waren oder eine Beitrittsanfrage gestellt hatten; auch sie bleiben dort',
  'f4others': 'Für alle anderen liegt er nur auf dem Gerät',
  'f5':
      'Anzeigenamen deiner Kontakte und der Mitglieder deiner Gruppen stammen aus deren Profil, stehen nicht in '
      'dieser Liste und liegen mit den Chats verschlüsselt in der Datenbank auf deinen Geräten, auch die von '
      'Personen, deren Anfrage oder Einladung noch nicht angenommen ist',
  'f6':
      'Dein Server und die Server deiner Kontakte sehen aber, wer mit wem wann und in welchem Raum schreibt; '
      'Gruppennamen und Anzeigenamen sind für sie im Klartext sichtbar',
};

const Map<String, String> _sEn = {
  'f1lists': 'Events, lists and online status are never sent to contacts and never shared in groups',
  'f1receipts':
      'In chats with contacts and in groups, the app never sends public read receipts to any member, regardless of '
      '“Send read receipts”',
  'f2':
      'In a group, every member sees the display name and user ID of all other members; new members cannot read '
      'messages from before their invitation',
  'f3record':
      'With contacts turned on, a block in the contacts area (contacts, requests, groups) is also recorded, '
      'encrypted, in the private room of your account so that it applies on all your devices, but only if the person '
      'is not in the family room when you block them',
  'f3local':
      'If you block people in the family room (family members, people invited to the family and people with a join '
      'request), or if you block someone in the family chat or in family direct chats, the block only applies on the '
      'device where you set it',
  'f4device':
      'The app records which security key your contacts and group members use, to detect changes, encrypted on the '
      'respective device and at most until you sign out',
  'f4account':
      'For family members, the record may also be kept in your account data at your provider, not end-to-end '
      'encrypted; it stays there even after they are no longer family members, also after a change of family',
  'f4legacy':
      'Records from earlier app versions may also be kept there for people who were invited to the family or had a '
      'join request at the time; these stay there as well',
  'f4others': 'For everyone else, it stays only on the device',
  'f5':
      'Display names of your contacts and of the members of your groups come from their profile, are not part of this '
      'list and are stored with the chats, encrypted, in the database on your devices, also those of people whose '
      'request or invitation has not been accepted yet',
  'f6':
      'Your server and the servers of your contacts can still see who talks to whom, when and in which room; group '
      'names and display names are visible to them in plain text',
};

/// Sätze, nur an Punkten getrennt, ohne den Schlusspunkt.
List<String> _sentences(String text) =>
    text.split(RegExp(r'\.(\s+|$)')).where((s) => s.isNotEmpty).toList();

String _text(String language, String key) =>
    (jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
            as Map<String, dynamic>)[key]
        as String;

/// Die Sätze [keys] stehen wortgleich und unmittelbar nacheinander in [text].
void _inOrder(String text, Map<String, String> s, List<String> keys) {
  final all = _sentences(text);
  final at = all.indexOf(s[keys.first]!);
  expect(at, isNot(-1), reason: keys.first);
  expect(all.skip(at).take(keys.length).toList(), [for (final k in keys) s[k]]);
}

void main() {
  for (final (language, p) in [('de', _de), ('en', _en)]) {
    group('$language: privacyContactsBody (#727)', () {
      test('1 kein Satz legt Anzeigenamen in den privaten Raum', () {
        final both = _body(language)
            .split(RegExp(r'[.;]'))
            .where(
              (s) =>
                  s.contains(p.privateRoom) &&
                  s.toLowerCase().contains(p.displayName.toLowerCase()),
            )
            .toList();
        expect(both, isEmpty);
      });

      test('2 nennt Raumkennung, Zeitpunkt und Verlauf', () {
        for (final phrase in p.required) {
          expect(_body(language), contains(phrase));
        }
      });

      test('3 Anzeigenamen stehen nicht in der Liste, sondern in der Datenbank des Geräts', () {
        final sentences = _body(language)
            .split('. ')
            .where((s) => s.startsWith(p.namesStart))
            .toList();
        expect(sentences, hasLength(1));
        for (final phrase in p.namesSentence) {
          expect(sentences.single, contains(phrase));
        }
      });
    });
  }
  for (final (language, s) in [('de', _s), ('en', _sEn)]) {
    group('$language: Datenschutztext Kontakte (#728)', () {
      String body() => _text(language, 'privacyContactsBody');
      String block() => _text(language, 'privacy11BodyContacts');

      test(
        '1 Lesebestätigungen, Termine und Listen',
        () => _inOrder(body(), s, ['f1lists', 'f1receipts']),
      );
      test('2 Gruppenverlauf ab Einladung', () => _inOrder(body(), s, ['f2']));
      test('3 Blockieren', () {
        _inOrder(block(), s, ['f3record', 'f3local']);
        expect(
          block(),
          isNot(matches(RegExp('jeder Blockierung|record of each block'))),
        );
      });
      test('4 Sicherheitsschlüssel', () {
        _inOrder(body(), s, ['f4device', 'f4account', 'f4legacy', 'f4others']);
        expect(
          body(),
          isNot(
            matches(
              RegExp(
                'beim Anbieter legt sie dafür keinen Vermerk an|die nicht im Familienraum stehen, nur dort|'
                'nur beim Anbieter|only at your provider|Personen mit Beitrittsanfrage\\) kann der Vermerk|'
                'people with a join request\\), the record may',
              ),
            ),
          ),
        );
      });
      test(
        '5 offene Anfragen und Einladungen',
        () => _inOrder(body(), s, ['f5']),
      );
      test('6 Anzeigenamen sind für die Server sichtbar', () {
        _inOrder(body(), s, ['f6']);
        expect(
          body(),
          isNot(
            matches(
              RegExp(
                r'nicht\s+(im\s+)?Klartext|nicht\s+sichtbar|not\s+visible|not\s+in\s+plain\s+text',
              ),
            ),
          ),
        );
      });
      test('7 Satzzahl und keine Umschreibungen der Grenze', () {
        expect(_sentences(body()), hasLength(15));
        expect(_sentences(block()), hasLength(5));
        for (final text in [body(), block()]) {
          expect(
            text,
            isNot(
              matches(
                RegExp(
                  'Personen außerhalb der Familie|um Beitritt gebeten|people outside the family|asked to join',
                ),
              ),
            ),
          );
        }
      });
    });
  }
  // #729: Gruppenräume haben `history_visibility: invited` (`contact_group_spec.dart`), lesbar ist ab der Einladung.
  for (final (language, end, old, userId) in [
    (
      'de',
      'Nachrichten in der Gruppe sind Ende-zu-Ende-verschlüsselt. '
          'Nachrichten aus der Zeit vor deiner Einladung kannst du nicht lesen, spätere schon.',
      'ab dem Beitritt',
      'Benutzer-ID',
    ),
    (
      'en',
      'Messages in the group are end-to-end encrypted. '
          'You cannot read messages from before you were invited, but you can read later ones.',
      'from now on',
      'user ID',
    ),
  ]) {
    test(
      '$language: Annahmedialog der Gruppe nennt den Verlauf ab der Einladung (#729)',
      () {
        final text = _text(language, 'contactsGroupAcceptBody');
        expect(text, endsWith(end));
        expect(text, isNot(contains(old)));
        expect(text, contains(userId));
      },
    );
  }
}

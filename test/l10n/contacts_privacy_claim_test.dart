/// Aussagen des Datenschutztexts zu Kontakten (#727) gegen die gespeicherten Felder: `Contact.fields`,
/// `GroupRecord.fields` und `ContactPrefs.fields` in `lib/domain/contacts.dart` haben kein Namensfeld.
/// Grenze: Pflichtwendungen und ein Satzverbot, nicht der ganze Wortlaut.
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
  required: ['Raumkennung des gemeinsamen Chats', 'Zeitpunkt der letzten Änderung', 'bleiben in dessen Verlauf'],
  namesStart: 'Anzeigenamen deiner Kontakte',
  namesSentence: ['nicht in dieser Liste', 'verschlüsselt in der Datenbank auf deinen Geräten'],
);

const _Phrases _en = (
  privateRoom: 'private room',
  displayName: 'display name',
  required: ['room ID of the shared chat', 'time of the last change', 'remain in its history'],
  namesStart: 'Display names of your contacts',
  namesSentence: ['not part of this list', 'encrypted, in the database on your devices'],
);

String _body(String language) =>
    (jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync()) as Map<String, dynamic>)['privacyContactsBody']
        as String;

void main() {
  for (final (language, p) in [('de', _de), ('en', _en)]) {
    group('$language: privacyContactsBody (#727)', () {
      test('1 kein Satz legt Anzeigenamen in den privaten Raum', () {
        final both = _body(language)
            .split(RegExp(r'[.;]'))
            .where(
              (s) => s.contains(p.privateRoom) && s.toLowerCase().contains(p.displayName.toLowerCase()),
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
        final sentences = _body(language).split('. ').where((s) => s.startsWith(p.namesStart)).toList();
        expect(sentences, hasLength(1));
        for (final phrase in p.namesSentence) {
          expect(sentences.single, contains(phrase));
        }
      });
    });
  }
}

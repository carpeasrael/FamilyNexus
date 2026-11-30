import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../support/text_norm.dart';

/// #326 Gruppe 4: Store-Texte und Datenschutzerklärung. Englisch einheitlich US, „GDPR“ statt „DSGVO“,
/// „check off“ statt „tick off“; deutsche Pflichtstellen.
const _en = <String>[
  'store/privacy/privacy-policy.en.md',
  'store/metadata/android/en-US/release_notes.txt',
  'store/metadata/android/en-US/full_description.txt',
  'store/metadata/android/en-US/short_description.txt',
  'store/metadata/android/en-US/title.txt',
  'store/metadata/ios/en-US/description.txt',
  'store/metadata/ios/en-US/release_notes.txt',
  'store/metadata/macos/en-US/description.txt',
  'store/metadata/macos/en-US/release_notes.txt',
];

/// Liste wie in `test/l10n/wording_test.dart`, dazu „defence“ und „ticks/ticked“.
final _british = RegExp(
  r'colour|synchronis|cancell|licence|authoris|organis|behaviour|centre|whilst|amongst|defence|\btick(s|ed)?\b',
  caseSensitive: false,
);

void main() {
  for (final f in _en) {
    test('#326 $f: US-Englisch, GDPR, „check off“', () {
      final text = readNormalized(f);
      final lines = text.split('\n');
      for (var i = 0; i < lines.length; i++) {
        expect(_british.hasMatch(lines[i]), isFalse, reason: '$f:${i + 1}: ${lines[i]}');
        expect(lines[i].contains('DSGVO'), isFalse, reason: '$f:${i + 1}: englischer Text nennt „GDPR“');
      }
    });
  }

  test('#326 E27: „Neither … nor … guarantees“ (Singular)', () {
    expect(
      readNormalized('store/privacy/privacy-policy.en.md').replaceAll(RegExp(r'\s+'), ' '),
      contains('Neither local deletion nor account deletion guarantees'),
    );
  });

  test('#326 D34 (angepasst für #441, E-102): Die deutsche Erklärung sagt, wer die Seite zeigt bzw. öffnet', () {
    final text = readNormalized('store/privacy/privacy-policy.de.md').replaceAll(RegExp(r'\s+'), ' ');
    expect(text, isNot(contains('öffnet sie')), reason: 'das Subjekt „die App“ muss genannt sein');
    // Standardweg seit E-102: eingebettete Ansicht in der App, nicht mehr das Anmeldefenster des Systems.
    expect(text, contains('zeigt die App sie in einer eingebetteten Ansicht'));
    // Rückfall und „Im Browser fortsetzen“: der alte Weg (E-91) steht weiter in der Erklärung.
    expect(text, contains('öffnet die App sie dann in einem Anmeldefenster des Systems'));
    expect(text, contains('in der Regel in einem Custom Tab'));
    // Ehrlich zu den Grenzen: nicht ephemer, nicht vollständig löschbar.
    expect(text, contains('nicht ephemer'));
    expect(text, contains('nicht vollständig löschen'));
    // #486: Website-Datenspeicher auf iOS/macOS gelöscht; die Grenzen stehen im Wortlaut.
    expect(text, contains('auf iOS und macOS zusätzlich, soweit WebKit es zulässt, den gesamten Website-Datenspeicher'));
    expect(text, contains('und dort auch beim vollständigen Zurücksetzen der App'));
    expect(text, contains('Beendest du die App während der Seite'));
    expect(text, contains('Unter Android ist die vollständige Löschung am Gerät nicht bestätigt'));
    expect(text, isNot(contains('bis zum Ende des App-Prozesses')), reason: 'die Reste überdauern das Prozessende (#486)');
  });

  test('#486: Die englische Erklärung nennt Website-Datenspeicher und Grenzen', () {
    final text = readNormalized('store/privacy/privacy-policy.en.md').replaceAll(RegExp(r'\s+'), ' ');
    expect(text, contains('not ephemeral'));
    expect(text, contains('on iOS and macOS additionally, as far as WebKit allows, the entire website data store'));
    expect(text, contains('and there also when the app is fully reset'));
    expect(text, contains('if you quit the app while the page is open'));
    expect(text, contains('On Android, complete deletion is not confirmed on the device'));
    expect(text, isNot(contains('until the app process ends')), reason: 'the remnants outlive the process end (#486)');
  });

  test('#326 D40: „Einladungslinks“ in den Android-Release-Notes (de-DE)', () {
    final text = readNormalized('store/metadata/android/de-DE/release_notes.txt');
    // Bis zum Versionssprung trägt der Text nur den Block 1.3.0 (Kontakte), der von Einladungen nicht spricht.
    if (text.toLowerCase().contains('einlad')) expect(text, contains('Einladungslinks'));
    expect(text, isNot(contains('Einladelink')));
    expect(text.runes.length, lessThanOrEqualTo(500));
  });

  test('Die geprüften Dateien gibt es', () {
    for (final f in _en) {
      expect(File(f).existsSync(), isTrue, reason: f);
    }
  });
  test('#326 D27: Die deutsche Erklärung sagt „Einkaufszettel“ wie die App', () {
    expect(readNormalized('store/privacy/privacy-policy.de.md'), isNot(contains('Einkaufsliste')));
  });

  test('#326 E29: „username“ in den Review Notes', () {
    for (final f in <String>['store/metadata/ios/review_notes.txt', 'store/metadata/macos/review_notes.txt']) {
      final text = readNormalized(f);
      expect(text, contains('username'), reason: f);
      expect(text, isNot(contains('user name')), reason: f);
    }
  });

  test('#326 Gruppe 6 E5: Datenschutzerklärung nennt die Datenansicht „Datenübersicht“ / „data overview“', () {
    final de = readNormalized('store/privacy/privacy-policy.de.md');
    final en = readNormalized('store/privacy/privacy-policy.en.md');
    expect(de, isNot(contains('Datenprotokoll')));
    expect(de, isNot(contains('Protokolle der lokal')));
    expect(de, contains('## 7. Schlüsselsicherung, Dateien und Datenübersichten'));
    expect(en, isNot(contains('data log')));
    expect(en, isNot(contains('logs of the locally')));
    expect(en, contains('## 7. Key backup, files and data overviews'));
  });
}

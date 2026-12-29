import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #604, E-121: Pflichtaussagen zu „Ferien und Urlaub“ in den Datenschutztexten der App, in der Vorlage für die
/// Datensicherheit und im README. Die Wendungen sind so lang gewählt, dass keine ältere Aussage (etwa zu Gedenktagen) sie
/// erfüllt.
Map<String, dynamic> _arb(String lang) => json.decode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

const Map<String, Map<String, List<String>>> _required = <String, Map<String, List<String>>>{
  'de': <String, List<String>>{
    'privacy2Body': <String>['Ferien und Urlaub (Name und Zeitraum; beim Urlaub das Mitglied)'],
    'privacy12Body': <String>[
      'Ferien und Urlaub (Name und Zeitraum; beim Urlaub das Mitglied) werden ebenfalls Ende-zu-Ende-verschlüsselt im '
          'Familienraum übertragen und sind für alle Familienmitglieder sichtbar',
      'Moderatoren können den Urlaub anderer ausblenden',
      'im Kalender nicht mehr angezeigt',
      'bleiben aber auf den Geräten und im Raumverlauf gespeichert',
      'nachdem der ausblendende Moderator die Familie verlassen oder seine Rolle verloren hat, können ihn wieder zeigen',
    ],
    'accountDeleteBody': <String>[
      'Urlaub, den du eingetragen hast, bleibt verschlüsselt im Raumverlauf, wird im Kalender aber nicht mehr angezeigt',
      'Moderatoren sehen ihn unter Einstellungen → Kalender → Ferien und Urlaub, um ihn auszublenden',
      'Löschst du ihn vorher, wird er in der App nirgends mehr angezeigt; frühere Fassungen bleiben dennoch verschlüsselt im '
          'Raumverlauf',
    ],
  },
  'en': <String, List<String>>{
    'privacy2Body': <String>['holidays and leave (name and dates; for leave, the member)'],
    'privacy12Body': <String>[
      'Holidays and leave (name and dates; for leave, the member) are also sent end-to-end encrypted in the family room and '
          'are visible to all family members',
      'Moderators can hide other members\u2019 leave',
      'no longer shown in the calendar',
      'remain stored on the devices and in the room history',
      'after the hiding moderator has left the family or lost the role may show it again',
    ],
    'accountDeleteBody': <String>[
      'Leave you entered remains encrypted in the room history but is no longer shown in the calendar',
      'moderators see it under Settings → Calendar → Holidays and leave so they can hide it',
      'If you delete it beforehand, it is no longer shown anywhere in the app; earlier versions still remain encrypted in the '
          'room history',
    ],
  },
};

/// Aussagen, die nicht stimmen: Ausblenden wirkt nur im Kalender, und Löschen schwärzt den Raumverlauf nicht.
const Map<String, Map<String, String>> _forbidden = <String, Map<String, String>>{
  'de': <String, String>{'privacy12Body': 'in der App nicht mehr angezeigt', 'accountDeleteBody': 'Lösche ihn vorher'},
  'en': <String, String>{
    'privacy12Body': 'no longer shown in the app',
    'accountDeleteBody': 'delete it beforehand if you do not want that',
  },
};

void main() {
  for (final lang in <String>['de', 'en']) {
    group(lang, () {
      final arb = _arb(lang);
      String text(String key) => arb[key] as String;

      for (final MapEntry(key: key, value: phrases) in _required[lang]!.entries) {
        test('$key nennt Ferien und Urlaub', () {
          for (final p in phrases) {
            expect(text(key), contains(p));
          }
        });
      }

      test('kein Versprechen über das Ausblenden oder Löschen hinaus', () {
        for (final MapEntry(key: key, value: phrase) in _forbidden[lang]!.entries) {
          expect(text(key).toLowerCase(), isNot(contains(phrase.toLowerCase())), reason: key);
        }
      });

      test('accountDeleteBody nennt den Weg mit den Namen aus den Einstellungen', () {
        final way = '${text('tabSettings')} → ${text('settingsSectionCalendar')} → ${text('eventTypeTimeOff')}';
        expect(text('accountDeleteBody'), contains(way));
      });
    });
  }

  test('docs/STORE.md (Datensicherheit) nennt die Kategorie und wer sie sieht', () {
    expect(
      File('docs/STORE.md').readAsStringSync(),
      contains('Ferien und Urlaub (Name, Zeitraum; beim Urlaub das Mitglied; für alle Familienmitglieder sichtbar)'),
    );
  });

  test('README nennt Ferien und Urlaub und dass es keine Termine sind', () {
    final readme = File('README.md').readAsStringSync().replaceAll('*', '').replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    expect(readme, contains('holidays and leave: school holidays maintained by the family\u2019s moderators'));
    expect(readme, contains('shown as tinted days in month and week view; they are not events'));
  });
}

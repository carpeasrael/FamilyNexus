import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #296, E-88: Der Datenschutztext der App (`privacy5Body`) nennt die Meldungen zu neuen Nachrichten und
/// Einkaufseinträgen, dass sie ohne Absender erscheinen, die Zahl am App-Symbol und die Grenze auf Mobilgeräten.
/// Herkunft: der App-Teil des Tests „Begriffe der In-App-Fassung (privacy5Body) …“ aus
/// privacy_policy_notifications_test.dart; der Abgleich mit der Store-Fassung der Erklärung ist mit #709 entfallen
/// (E-116). Geprüft werden feste Begriffe, nicht die Bedeutungstreue.
const Map<String, List<String>> _terms = <String, List<String>>{
  'de': <String>[
    'Neue Nachrichten',
    'Einkaufszettel',
    'ohne Absender',
    'App-Symbol',
    'auf Mobilgeräten können sie im Hintergrund ausbleiben',
  ],
  'en': <String>[
    'New messages',
    'shopping list',
    'without sender',
    'app icon',
    'on mobile devices they may not arrive in the background',
  ],
};

void main() {
  for (final MapEntry(key: lang, value: terms) in _terms.entries) {
    group(lang, () {
      test('#296, E-88: privacy5Body nennt Meldungen zu Chat und Einkauf, ‚ohne Absender‘ und die Zahl am App-Symbol (AC-006)', () {
        final arb = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
        expect(arb['privacy5Body'], isA<String>(), reason: 'privacy5Body fehlt in app_$lang.arb');
        final body = arb['privacy5Body'] as String;
        for (final term in terms) {
          expect(body, contains(term), reason: 'privacy5Body ($lang) nennt nicht: $term');
        }
      });
    });
  }
}

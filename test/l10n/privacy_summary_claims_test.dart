import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #635: Der Datenschutztext der App ist eine Zusammenfassung der maßgeblichen Erklärung
/// (`store/privacy/privacy-policy.de.md`, englische Übersetzung `.en.md`) und darf ihr nicht widersprechen. Dieser Test
/// bindet die Aussagen, die das Issue als Widerspruch oder Lücke nennt (Kinder, Online-Status, Rechte, Herausgeber,
/// Föderation, Rechtsgrundlagen und Verarbeitungsorte, Kalender-Themen, Meldungen).
///
/// Grenze: Er prüft Pflichtwendungen, nicht den ganzen Wortlaut; die bewusst bleibenden Verkürzungen gegenüber der
/// Erklärung (Nachtrag zu E-84) bindet kein Test.
Map<String, dynamic> _arb(String lang) =>
    json.decode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

/// Name, Anschrift und E-Mail des Herausgebers aus Abschnitt 1 der Erklärung: die Zeile mit [nameLabel] und die
/// zwei Folgezeilen, jeweils der fett gesetzte Wert.
List<String> _publisher(String lang, String nameLabel) {
  final lines = File('store/privacy/privacy-policy.$lang.md').readAsLinesSync();
  final start = lines.indexWhere((l) => l.startsWith(nameLabel));
  expect(start, isNonNegative, reason: 'Zeile „$nameLabel“ fehlt in privacy-policy.$lang.md');
  final bold = RegExp(r'^- [^:]+: \*\*(.+)\*\*$');
  return <String>[
    for (final l in lines.sublist(start, start + 3))
      () {
        final m = bold.firstMatch(l);
        expect(m, isNotNull, reason: 'unerwartete Zeile: $l');
        return m!.group(1)!;
      }(),
  ];
}

void main() {
  for (final lang in <String>['de', 'en']) {
    final isDe = lang == 'de';
    group(lang, () {
      final a = _arb(lang);
      String t(String key) {
        expect(a[key], isA<String>(), reason: 'Schlüssel $key fehlt in app_$lang.arb');
        return a[key] as String;
      }

      test('privacy8Body: die Bestätigung eines Moderators ist keine Prüfung von Alter oder Einwilligung', () {
        final b = t('privacy8Body');
        expect(
          b,
          isNot(contains(isDe
              ? 'laufen über die Einladung und Bestätigung eines Moderators'
              : 'go through invitation and confirmation by a moderator')),
        );
        expect(b, contains(isDe ? 'keine automatische Prüfung von Alter' : 'not an automatic check of age'));
        expect(b, contains(isDe ? 'Art. 8 DSGVO' : 'Art. 8 GDPR'));
      });

      test('privacy10Body: Online-Status nicht „nie gespeichert“; Server kann vorhalten, Anbieter sieht Verbindungszeitpunkte', () {
        final b = t('privacy10Body');
        expect(b, isNot(contains(isDe ? 'nie gespeichert' : 'never stored')));
        expect(b, contains(isDe ? 'vorübergehend vorhalten' : 'temporarily hold'));
        expect(b, contains(isDe ? 'Verbindungszeitpunkte' : 'connection times'));
      });

      test('privacy9Body: alle Rechte, Beschwerde bei der Aufsichtsbehörde, Verweis auf „Herausgeber und Kontakt“', () {
        final b = t('privacy9Body');
        for (final right in isDe
            ? <String>['Auskunft', 'Berichtigung', 'Löschung', 'Einschränkung', 'Datenübertragbarkeit', 'Widerspruch', 'Widerruf']
            : <String>['access', 'rectification', 'erasure', 'restriction', 'data portability', 'objection', 'withdrawal']) {
          expect(b, contains(right));
        }
        expect(b, contains(isDe ? 'Datenschutzaufsichtsbehörde' : 'supervisory authority'));
        expect(b, contains('Art. 77'));
        final title = t('privacyPublisherTitle');
        expect(b, contains(isDe ? '„$title“' : '“$title”'), reason: 'der Verweis nennt den Titel des Abschnitts');
      });

      test('privacyPublisherBody: Name, Anschrift und E-Mail wie in der Erklärung', () {
        final b = t('privacyPublisherBody');
        final values = _publisher(lang, isDe ? '- Name bzw. Firma:' : '- Name or company:');
        expect(values, hasLength(3));
        for (final v in values) {
          expect(v.trim(), isNotEmpty);
          expect(b, contains(v), reason: 'Angabe aus privacy-policy.$lang.md fehlt im App-Text');
        }
        final mail = values.last;
        expect(mail, contains('@'));
        expect(mail.allMatches(File('lib/l10n/app_$lang.arb').readAsStringSync()), hasLength(1),
            reason: 'die E-Mail steht je ARB genau einmal');
      });

      test('privacy3Body nennt die Föderation', () {
        expect(t('privacy3Body'), contains(isDe ? 'Föderation' : 'federation'));
      });

      test('privacyLegalBody nennt Art. 6, TDDDG und den Europäischen Wirtschaftsraum', () {
        final b = t('privacyLegalBody');
        expect(b, contains('Art. 6'));
        expect(b, contains('TDDDG'));
        expect(b, contains(isDe ? 'Europäischen Wirtschaftsraums' : 'European Economic Area'));
      });

      test('privacy12Body nennt Kalender-Themen', () {
        expect(t('privacy12Body'), contains(isDe ? 'Kalender-Themen' : 'calendar themes'));
      });

      for (final key in <String>['privacy11Body', 'privacy11BodyContacts']) {
        test('$key: Meldung nennt Nachricht und Raum und ist dem Konto zuordenbar', () {
          final b = t(key);
          expect(b, contains(isDe ? 'die Kennung der Nachricht und die des Raums' : 'room and message ID'));
          expect(b, contains(isDe ? 'zuordenbar' : 'attributed to your account'));
        });
      }
    });
  }
}

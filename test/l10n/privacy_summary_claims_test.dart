import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #635: Der Datenschutztext der App ist eine Zusammenfassung der veröffentlichten, maßgeblichen Erklärung (Adressen in
/// `PrivacyPolicyLinks`) und darf ihr nicht widersprechen. Der Abgleich mit der Erklärung ist seit #709 entfallen
/// (Vorlage nur lokal beim Herausgeber, E-116): Name und Anschrift des Herausgebers prüft kein Test mehr gegen eine
/// Quelle, gebunden ist nur genau eine E-Mail-Adresse. Dieser Test bindet die Aussagen, die das Issue als Widerspruch
/// oder Lücke nennt (Kinder, Online-Status, Rechte, Herausgeber, Föderation, Rechtsgrundlagen und Verarbeitungsorte,
/// Kalender-Themen, Meldungen).
///
/// Grenze: Er prüft Pflichtwendungen, nicht den ganzen Wortlaut; die bewusst bleibenden Verkürzungen gegenüber der
/// Erklärung (Nachtrag zu E-84) bindet kein Test.
Map<String, dynamic> _arb(String lang) =>
    json.decode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

/// E-Mail-Adresse im Text (ohne abschließenden Satzpunkt).
final RegExp _mail = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');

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

      test('privacyPublisherBody: nicht leer, genau eine E-Mail-Adresse, sie steht je ARB genau einmal (AC-008)', () {
        final b = t('privacyPublisherBody');
        expect(b.trim(), isNotEmpty);
        final mails = _mail.allMatches(b).map((m) => m.group(0)!).toList();
        expect(mails, hasLength(1), reason: 'privacyPublisherBody ($lang) nennt nicht genau eine E-Mail-Adresse: $mails');
        expect(
          mails.single.allMatches(File('lib/l10n/app_$lang.arb').readAsStringSync()),
          hasLength(1),
          reason: 'die E-Mail steht je ARB genau einmal',
        );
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

      for (final key in <String>['reportIntro', 'privacy11Body', 'privacy11BodyContacts']) {
        test('$key: Meldung nennt Nachricht und Raum und ist dem Konto zuordenbar', () {
          final b = t(key);
          expect(b, contains(isDe ? 'die Kennung der Nachricht und die des Raums' : 'room and message ID'));
          expect(b, contains(isDe ? 'zuordenbar' : 'attributed to your account'));
        });
      }

      // #685 T2: „Entwickler“ gegen „Herausgeber“, Einladungslinks (Hoster erhält die IP-Adresse).
      test('privacy1Body: Herausgeber statt Entwickler, Einladungslinks und IP-Adresse', () {
        final b = t('privacy1Body');
        expect(b, isNot(contains(isDe ? 'Entwickler' : 'developer')));
        expect(b, contains(isDe ? 'an den Herausgeber' : 'to the publisher'));
        expect(b, contains('GitHub'));
        expect(b, contains(isDe ? 'IP-Adresse' : 'IP address'));
      });

      // #685 T5: Die lokale Datenübersicht sagt nicht „nie gespeichert“ (nur im Arbeitsspeicher, nicht auf dem Gerät).
      test('reportMemoryOnly: nicht „nie gespeichert“', () {
        final b = t('reportMemoryOnly');
        expect(b, isNot(contains(isDe ? 'Nie gespeichert' : 'Never stored')));
        expect(b, contains(isDe ? 'Nicht auf dem Gerät gespeichert' : 'Not stored on the device'));
      });
    });
  }

  // #685 T4: README und Concept sagen zum Online-Status nicht „never stored“ (Erklärung, Abschnitt 5: nur im
  // Arbeitsspeicher, kein dauerhafter Verlauf, Server hält Gerätenachrichten vorübergehend vor).
  for (final file in <String>['README.md', 'Concept.md']) {
    test('$file: kein „never stored“ zum Online-Status', () {
      final text = File(file).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      expect(text, isNot(contains('never stored')));
    });
  }
  test('README.md: Online-Status nennt „temporarily“ und „connection times“ im selben Absatz', () {
    final text = File('README.md').readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
    final i = text.indexOf('**Online status:**');
    expect(i, greaterThanOrEqualTo(0));
    final para = text.substring(i, text.indexOf('**Read receipts:**', i));
    expect(para, contains('temporarily'));
    expect(para, contains('connection times'));
    expect(para, contains('only in memory'));
  });
}

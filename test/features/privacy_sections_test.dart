import 'package:family_nexus/domain/contacts.dart' show ContactFlags;
import 'package:family_nexus/features/settings/privacy_screen.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// #145: Im Browser (`kIsWeb` ist im Test konstant false, daher der Parameter) beschreibt die Datenschutzseite
/// keine Erinnerungen und Berechtigungen, die es dort nicht gibt.
void main() {
  for (final lang in ['de', 'en']) {
    final l = lookupAppLocalizations(Locale(lang));
    // Android-Berechtigungen, die es im Browser nicht gibt (die Web-Fassung darf sie nur verneinen).
    final androidOnly = RegExp(
      'genaue Alarme|Neustart-Meldung|exact alarms|boot notification',
      caseSensitive: false,
    );

    test(
      '$lang: Web ohne Erinnerungs-Abschnitt, Berechtigungen ohne Alarme und App-Sperre',
      () {
        final web = privacySections(l, platform: PrivacyPlatform.web);
        expect(web.map((s) => s.$1), isNot(contains(l.privacy5Title)));
        expect(web.map((s) => s.$1), contains(l.privacy13Title));
        final perms = web.singleWhere((s) => s.$1 == l.privacy6Title).$2;
        expect(androidOnly.hasMatch(perms), isFalse, reason: perms);
        expect(
          perms,
          contains(lang == 'de' ? 'keine Berechtigung' : 'no permission'),
        );
        expect(perms, l.privacy6BodyWeb);
        expect(
          androidOnly.hasMatch(
            privacySections(
              l,
              platform: PrivacyPlatform.android,
            ).singleWhere((s) => s.$1 == l.privacy6Title).$2,
          ),
          isTrue,
          reason: 'App-Fassung nennt sie weiterhin',
        );
      },
    );

    test('$lang: App (nicht Web) unverändert', () {
      final app = privacySections(l, platform: PrivacyPlatform.android);
      expect(app.map((s) => s.$1), contains(l.privacy5Title));
      expect(app.map((s) => s.$1), isNot(contains(l.privacy13Title)));
      expect(
        app.singleWhere((s) => s.$1 == l.privacy6Title).$2,
        privacyPermissions(l, PrivacyPlatform.android),
      );
    });

    test(
      '$lang: privacy13Body behauptet keine Erinnerungen „bei geschlossener Seite“',
      () {
        expect(
          l.privacy13Body,
          isNot(
            matches(
              RegExp(
                'geschlossener Seite|page is closed|closed page',
                caseSensitive: false,
              ),
            ),
          ),
        );
        expect(
          l.privacy13Body,
          contains(
            lang == 'de'
                ? 'auch nicht bei geöffneter Seite'
                : 'even while the page is open',
          ),
        );
      },
    );

    // #635: „Herausgeber und Kontakt“ und „Rechtsgrundlagen und Verarbeitungsorte“ folgen direkt auf „Deine Rechte“
    // (der Text dort verweist auf den folgenden Abschnitt), auf jeder Plattform, mit und ohne Kontakte.
    test('$lang: Herausgeber und Rechtsgrundlagen direkt nach „Deine Rechte“, je genau einmal', () {
      for (final p in PrivacyPlatform.values) {
        for (final contacts in [true, false]) {
          final sections = privacySections(l, platform: p, contactsEnabled: contacts);
          final titles = sections.map((s) => s.$1).toList();
          final reason = '$p, Kontakte: $contacts';
          expect(titles.where((t) => t == l.privacyPublisherTitle), hasLength(1), reason: reason);
          expect(titles.where((t) => t == l.privacyLegalTitle), hasLength(1), reason: reason);
          final rights = titles.indexOf(l.privacy9Title);
          expect(rights, isNonNegative, reason: reason);
          expect(titles.indexOf(l.privacyPublisherTitle), rights + 1, reason: reason);
          expect(titles.indexOf(l.privacyLegalTitle), rights + 2, reason: reason);
          expect(titles.indexOf(l.privacy10Title), rights + 3, reason: reason);
          expect(sections[rights + 1].$2, l.privacyPublisherBody, reason: reason);
          expect(sections[rights + 2].$2, l.privacyLegalBody, reason: reason);
        }
      }
    });

    // #119, K6 (E-114): Kontakte in der In-App-Datenschutzerklärung. Aus: wortgleich wie vor K6; ein: neue Sektion und neue
    // Fassung von „Melden und Blockieren“ (Blockierungen im Bereich Kontakte von Personen, die beim Blockieren nicht im
    // Familienraum stehen, liegen dann auch im privaten Raum; die Wendung „nur auf diesem Gerät“ bleibt verboten, #728).
    group('$lang: Kontakte (K6)', () {
      final stale = RegExp('nur auf diesem Gerät|only on this device', caseSensitive: false);

      test('Standard folgt ContactFlags.enabled (nach der Freigabe an): Standard gleich „ein“; aus: keine Kontakt-Sektion, privacy11 unverändert', () {
        expect(ContactFlags.enabled, isTrue, reason: 'Freigabe E-114: der Standard der Erklärung ist die Fassung mit Kontakten');
        for (final p in PrivacyPlatform.values) {
          final byDefault = privacySections(l, platform: p);
          final on = privacySections(l, platform: p, contactsEnabled: true);
          final off = privacySections(l, platform: p, contactsEnabled: false);
          expect(byDefault, on, reason: '$p');
          expect(byDefault.map((s) => s.$1), contains(l.privacyContactsTitle), reason: '$p');
          expect(off.map((s) => s.$1), isNot(contains(l.privacyContactsTitle)), reason: '$p');
          expect(off.singleWhere((s) => s.$1 == l.privacy11Title).$2, l.privacy11Body, reason: '$p');
          expect(off.map((s) => s.$2).join(' '), isNot(contains(l.privacyContactsBody)), reason: '$p');
        }
        expect(stale.hasMatch(l.privacy11Body), isTrue, reason: 'ohne Kontakte stimmt die Altaussage');
      });

      test('ein: Sektion Kontakte nach „Aufgabenlisten“ (vor der Web-Sektion), privacy11 in der Fassung mit Datensatz, Altaussage weg', () {
        for (final p in PrivacyPlatform.values) {
          final on = privacySections(l, platform: p, contactsEnabled: true);
          final titles = on.map((s) => s.$1).toList();
          expect(titles.where((t) => t == l.privacyContactsTitle), hasLength(1), reason: '$p');
          expect(on.singleWhere((s) => s.$1 == l.privacyContactsTitle).$2, l.privacyContactsBody, reason: '$p');
          expect(titles.indexOf(l.privacyContactsTitle), titles.indexOf(l.privacy12Title) + 1, reason: '$p: Reihenfolge');
          if (p.isWeb) expect(titles.last, l.privacy13Title, reason: '$p');
          final blocking = on.singleWhere((s) => s.$1 == l.privacy11Title).$2;
          expect(blocking, l.privacy11BodyContacts, reason: '$p');
          expect(stale.hasMatch(blocking), isFalse, reason: '$p: Altaussage');
          expect(blocking, contains(lang == 'de' ? 'privaten Raum' : 'private room'), reason: '$p');
          expect(on.length, privacySections(l, platform: p, contactsEnabled: false).length + 1, reason: '$p: genau eine Sektion mehr');
        }
      });

      test('Aussagen der Kontakt-Sektion decken sich mit der Einführung der App (Metadaten, nie geteilt, 20 je Stunde, kein Alter)', () {
        final b = l.privacyContactsBody;
        expect(b, contains(lang == 'de' ? 'Klartext' : 'plain text'));
        expect(b, contains(lang == 'de' ? 'Ende-zu-Ende-verschlüsselt' : 'end-to-end encrypted'));
        expect(b, contains(lang == 'de' ? 'nie an Kontakte gesendet' : 'never sent to contacts'));
        expect(b, contains(lang == 'de' ? 'höchstens 20 Mal je Stunde' : 'at most 20 times per hour'));
        expect(b, contains(lang == 'de' ? 'prüft kein Alter' : 'does not check age'));
        expect(b, contains(lang == 'de' ? 'standardmäßig aus' : 'off by default'));
      });

      test('Semantik: jede Sektion hat Überschrift und Text, keine leer, auch mit Kontakten', () {
        for (final p in PrivacyPlatform.values) {
          for (final s in privacySections(l, platform: p, contactsEnabled: true)) {
            expect(s.$1.trim(), isNotEmpty);
            expect(s.$2.trim(), isNotEmpty);
          }
        }
      });
    });
  }
}

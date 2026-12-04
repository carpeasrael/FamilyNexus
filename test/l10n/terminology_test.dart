import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// #165: Begriffe sind einheitlich. E-57 führt „Notfall-Schlüssel“ ein
/// („emergency key“), Einzelchats heißen „direct chat“ („privat“ ist die
/// Terminsichtbarkeit).
void main() {
  final oldKey = RegExp('Wiederherstellungsschlüssel|recovery key', caseSensitive: false);

  Map<String, dynamic> arb(String name) =>
      json.decode(File('lib/l10n/$name.arb').readAsStringSync()) as Map<String, dynamic>;

  for (final name in ['app_de', 'app_en']) {
    test('$name: kein „Wiederherstellungsschlüssel“ / „recovery key“', () {
      final offenders = <String>[
        for (final e in arb(name).entries)
          if (!e.key.startsWith('@') && e.value is String && oldKey.hasMatch(e.value as String)) e.key,
      ];
      expect(offenders, isEmpty);
    });
  }

  test('app_en: Einzelchat heißt „direct chat“, nicht „private chat“', () {
    final offenders = <String>[
      for (final e in arb('app_en').entries)
        if (!e.key.startsWith('@') &&
            e.value is String &&
            (e.value as String).toLowerCase().contains('private chat'))
          e.key,
    ];
    expect(offenders, isEmpty);
  });

  test('Store-Beschreibungen: kein „Wiederherstellungsschlüssel“ / „recovery key“', () {
    final files = Directory('store/metadata')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) {
      final n = f.uri.pathSegments.last;
      return n == 'description.txt' || n == 'full_description.txt';
    }).toList();
    expect(files, isNotEmpty);
    final offenders = [
      for (final f in files)
        if (oldKey.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(offenders, isEmpty);
  });

  // #659: Die Matrix-ID einer Person (@name:server) heißt in allen Nutzertexten „Benutzer-ID“ / “user ID”.
  // Verworfen sind „Kontakt-ID“, „Konto-ID“, „Matrix-ID“, „Nutzer-ID“ und das bloße „Kennung“ / “ID”.
  //
  // Grenzen des Wächters (bewusst, hier genannt, damit niemand mehr von ihm erwartet):
  // - de ist groß-/kleinschreibungsgenau: „Id“, „BenutzerID“, „Kontaktkennung“ gehen durch; in en gehen “userID” und
  //   “MXID” durch.
  // - Er erkennt nicht, wenn ein neuer Text die volle ID „Benutzername“ / “username” nennt (so heute `accountUsername`
  //   in der Konto-Kachel und der Datenübersicht, Folge-Issue #686).
  // - Er ist streng: Künftige Texte mit einer anderen Kennung („Face ID“, „Touch ID“, „Apple-ID“, „Raum-ID“,
  //   „Geräte-ID“ / “device ID”, “room ID”) brauchen einen Eintrag in der Ausnahmeliste.
  // - Der Store-Test prüft nur description.txt, full_description.txt, short_description.txt und release_notes.txt;
  //   promotional_text.txt, subtitle.txt, keywords.txt und review_notes.txt prüft er nicht (sie enthalten die Begriffe
  //   heute nicht).
  group('#659: die Matrix-ID einer Person heißt „Benutzer-ID“ / “user ID”', () {
    final placeholder = RegExp(r'\{[A-Za-z0-9_]+\}');
    final rejectedDe = RegExp(
      r'Kontakt-IDs?|Konto-IDs?|Matrix-ID|Nutzer-ID|Nutzerkennung|Benutzerkennung|\bKennung(en)?\b|(?<!Benutzer-)\bIDs?\b',
    );
    final rejectedEn = RegExp(
      r'contact IDs?|account IDs?|Matrix ID|identifier|(?<!user )\bIDs?\b',
      caseSensitive: false,
    );

    // Eine andere Sache als die Matrix-ID einer Person, je Schlüssel und Sprache genau eine erlaubte Wendung:
    // die Ereignis-ID einer gemeldeten Nachricht und die Kennung eines eingebauten Avatars.
    const allowedDe = <String, String>{
      'reportIntro': 'Kennung der Nachricht',
      'privacy11Body': 'Kennung der Nachricht',
      'privacy11BodyContacts': 'Kennung der Nachricht',
      'privacy2Body': 'Kennung eines der zwölf eingebauten Avatare',
    };
    const allowedEn = <String, String>{
      'reportIntro': 'message ID',
      'privacy11Body': 'message ID',
      'privacy11BodyContacts': 'message ID',
      'privacy2Body': 'ID of one of the twelve built-in avatars',
    };

    /// Verstöße eines Textes: Platzhalter (`{id}`) und die erlaubte Wendung werden vor der Prüfung entfernt. Fehlt
    /// einem Ausnahmeschlüssel seine Wendung, ist auch das ein Verstoß (die Ausnahme wäre dann verwaist).
    List<String> offendersOf(Map<String, dynamic> values, RegExp rejected, Map<String, String> allowed) => [
          for (final e in values.entries)
            if (!e.key.startsWith('@') && e.value is String)
              ...() {
                var text = (e.value as String).replaceAll(placeholder, '');
                final phrase = allowed[e.key];
                if (phrase != null) {
                  if (!text.contains(phrase)) return ['${e.key} (Ausnahmewendung „$phrase“ fehlt)'];
                  text = text.replaceAll(phrase, '');
                }
                return [if (rejected.hasMatch(text)) e.key];
              }(),
        ];

    test('1 app_de: kein verworfener Begriff für die Matrix-ID einer Person', () {
      final values = arb('app_de');
      expect(values.keys, containsAll(allowedDe.keys));
      expect(offendersOf(values, rejectedDe, allowedDe), isEmpty);
    });

    test('2 app_en: kein verworfener Begriff für die Matrix-ID einer Person', () {
      final values = arb('app_en');
      expect(values.keys, containsAll(allowedEn.keys));
      expect(offendersOf(values, rejectedEn, allowedEn), isEmpty);
    });

    test('3 Positivliste: die 18 Texte mit der Matrix-ID einer Person nennen den Begriff', () {
      const keys = [
        'contactsIntroBody',
        'contactsAcceptBody',
        'contactsBlockBody',
        'contactsMyId',
        'contactsCopied',
        'contactsRemoveBody',
        'contactsFoundId',
        'contactsCheckInvalid',
        'contactsCheckSelf',
        'familyInviteById',
        'familyInviteInvalidId',
        'privacy3Body',
        'privacyContactsBody',
        'joinCardDetailsInviter',
        'accountDeleteBody',
        'contactsGroupAcceptBody',
        'contactsGroupPrivacy',
        'contactsGroupInviteWarnFamily',
      ];
      expect(keys.toSet(), hasLength(18));
      final de = arb('app_de');
      final en = arb('app_en');
      final missing = <String>[
        for (final k in keys) ...[
          if (de[k] is! String || !(de[k] as String).contains('Benutzer-ID')) 'de:$k',
          // en ohne Groß-/Kleinschreibung: “User ID: …” steht am Satzanfang.
          if (en[k] is! String || !(en[k] as String).toLowerCase().contains('user id')) 'en:$k',
        ],
      ];
      expect(missing, isEmpty);
    });

    test('4 contactsAcceptBody: der Begriff einmal und für die eigene ID, die fremde ID in eigener Zeile', () {
      const id = '@carla:x.y';
      void check(String body, {required String term, required String own, required String label, required String old}) {
        expect(term.allMatches(body), hasLength(1), reason: body);
        expect(body, contains('$own$term'), reason: 'der Begriff gehört zur eigenen ID');
        expect(id.allMatches(body), hasLength(1), reason: body);
        expect(body, contains('$label$id'), reason: 'die fremde ID steht direkt nach der Beschriftung');
        expect(body.indexOf(id), greaterThan(body.indexOf(term)), reason: 'die fremde ID steht hinter dem Begriff');
        expect(body, isNot(contains(old)));
      }

      check(
        AppLocalizationsDe().contactsAcceptBody('Carla', id),
        term: 'Benutzer-ID',
        own: 'deine ',
        label: 'Anfrage von: ',
        old: 'Kennung',
      );
      check(
        AppLocalizationsEn().contactsAcceptBody('Carla', id),
        term: 'user ID',
        own: 'your ',
        label: 'Request from: ',
        old: 'ID:',
      );
    });

    test('5 Store-Beschreibungen und Release Notes: kein verworfener Personenbegriff', () {
      const names = {'description.txt', 'full_description.txt', 'short_description.txt', 'release_notes.txt'};
      final files = Directory('store/metadata')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => names.contains(f.uri.pathSegments.last))
          .toList();
      expect(files, isNotEmpty);
      // Beide Muster gelten für jede Datei (ein verworfener Begriff der anderen Sprache bleibt ein Verstoß). Nur der
      // gewählte Begriff der eigenen Sprache wird vorher herausgenommen: Sonst träfe das englische Muster „Benutzer-ID“
      // in einem deutschen Text und das deutsche “user ID” in einem englischen. Die Sprache steht im Pfad (de-DE,
      // en-US); ohne erkennbare Sprache wird nichts herausgenommen.
      String withoutChosenTerm(File f) {
        final text = f.readAsStringSync();
        final segments = f.uri.pathSegments;
        // Ganzes Segment prüfen: „description.txt“ beginnt auch mit „de“.
        if (segments.any((s) => RegExp(r'^de(-[A-Z]{2})?$').hasMatch(s))) return text.replaceAll('Benutzer-ID', '');
        if (segments.any((s) => RegExp(r'^en(-[A-Z]{2})?$').hasMatch(s))) {
          return text.replaceAll(RegExp(r'\buser IDs?\b'), '');
        }
        return text;
      }

      final offenders = [
        for (final f in files)
          if (rejectedDe.hasMatch(withoutChosenTerm(f)) || rejectedEn.hasMatch(withoutChosenTerm(f))) f.path,
      ];
      expect(offenders, isEmpty);
      // Der gewählte Begriff selbst ist in beiden Sprachen erlaubt.
      expect(rejectedDe.hasMatch('Deine Benutzer-ID sieht so aus.'), isFalse);
      expect(rejectedEn.hasMatch('Your user ID looks like this.'), isFalse);
    });
  });
}

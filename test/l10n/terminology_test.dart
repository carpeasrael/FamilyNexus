import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/text_norm.dart';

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

  // #659: Die Matrix-ID einer Person (@name:server) heißt in allen Nutzertexten „Benutzer-ID“ / “user ID”.
  // Verworfen sind „Kontakt-ID“, „Konto-ID“, „Matrix-ID“, „Nutzer-ID“ und das bloße „Kennung“ / “ID”.
  //
  // Grenzen des Wächters (bewusst, hier genannt, damit niemand mehr von ihm erwartet):
  // - de ist groß-/kleinschreibungsgenau: „Id“, „BenutzerID“, „Kontaktkennung“ gehen durch; in en gehen “userID” und
  //   “MXID” durch.
  // - Er erkennt nicht, wenn ein neuer Schlüssel die volle ID „Benutzername“ / “username” nennt: Ob ein Text neben dem
  //   Wort die volle ID zeigt, ist nicht sicher automatisch entscheidbar. Die bekannte Stelle deckt Test 7 ab
  //   (`accountUsername` beschriftet nur das Anmeldefeld, #686); jeder neue Schlüssel mit „Benutzername“ für die volle ID
  //   bleibt unerkannt und gehört in die Durchsicht.
  // - Er ist streng: Künftige Texte mit einer anderen Kennung („Face ID“, „Touch ID“, „Apple-ID“, „Raum-ID“,
  //   „Geräte-ID“ / “device ID”, “room ID”) brauchen einen Eintrag in der Ausnahmeliste.
  // - Store-Texte prüft er seit #709 nicht mehr: Sie liegen nur lokal beim Herausgeber, der frühere Store-Test ist mit
  //   ihnen entfallen (E-116).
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
      // #727: die Raumkennung (Matrix-Raum-ID) der Kontaktliste, keine Personenkennung; deutsch „Raumkennung“.
      'privacyContactsBody': 'room ID',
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

    test('3 Positivliste: die 19 Texte mit der Matrix-ID einer Person nennen den Begriff (#686, AC-006)', () {
      // `accountUserId` ist ein Titel, kein Satz: Der Wert ist der Begriff selbst („Benutzer-ID“ / “User ID”), sonst steht
      // in dem Text nichts. Es genügt wie bei den Sätzen, dass der Begriff vorkommt (en ohne Groß-/Kleinschreibung).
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
        'accountUserId',
      ];
      expect(keys.toSet(), hasLength(19));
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

    // Selbstprüfung der Muster, früher Teil von Test 5 (Store-Texte, mit #709 entfallen); die Nummer 5 bleibt frei.
    test('6 der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009)', () {
      expect(rejectedDe.hasMatch('Deine Benutzer-ID sieht so aus.'), isFalse);
      expect(rejectedEn.hasMatch('Your user ID looks like this.'), isFalse);
    });

    // #686: `accountUsername` („Benutzername“ / “Username”) beschriftet das Feld für den kurzen Namen bei der Anmeldung.
    // Die volle ID (@name:server) heißt in der Konto-Kachel und in den Datenübersichten `accountUserId` („Benutzer-ID“ /
    // “User ID”). Test 1 und 2 sehen das nicht: Sie prüfen nur, was in den ARB-Dateien steht, nicht, wo ein Schlüssel steht.
    //
    // Test 7 ist absichtlich streng: Jede neue Verwendung von `accountUsername` unter `lib/` macht ihn rot, auch eine
    // gewollte (etwa der kurze Name bei einer weiteren Anmeldemaske). Dann trägt man die Datei bewusst in die Erwartung ein.
    // Grenzen (damit niemand mehr von ihm erwartet):
    // - Erkannt wird nur der Zugriff mit Punkt (`l.accountUsername`), keine andere Schreibweise (Aufruf per Name aus einer
    //   Tabelle, Zeichenkette, Zugriff ohne Punkt in einer Erweiterung von `AppLocalizations`).
    // - Neue Schlüssel mit „Benutzername“ für die volle ID bleiben unerkannt (siehe oben, Grenzen des Wächters).
    // - Gezählt werden Fundstellen im Text, auch in Kommentaren; `lib/l10n/gen/` ist ausgenommen (erzeugt).
    final usernameAccess = RegExp(r'\.accountUsername\b');

    /// Fundstellen („Pfad:Zeile“, Pfad mit „/“, auch unter Windows) des Zugriffs [usernameAccess] in [text] der Datei
    /// [path]; unter `lib/l10n/gen/` gibt es keine.
    List<String> usernameHits(String path, String text) {
      final p = posix(path);
      if (p.startsWith('lib/l10n/gen/')) return const <String>[];
      return <String>[
        for (final m in usernameAccess.allMatches(text)) '$p:${'\n'.allMatches(text.substring(0, m.start)).length + 1}',
      ];
    }

    test('7 #686 AC-005: accountUsername beschriftet nur das Anmeldefeld (Fundstellen, absichtlich streng)', () {
      // Selbstprüfung der Trefferlogik: Wortgrenze, erzeugte Dateien, Pfadform.
      expect(usernameHits('lib/a.dart', 'x(l.accountUsername);\ny(l.accountUsername)'), ['lib/a.dart:1', 'lib/a.dart:2']);
      expect(usernameHits('lib/a.dart', 'l.accountUserId'), isEmpty, reason: '.accountUserId ist keine Fundstelle');
      expect(usernameHits('lib/a.dart', 'l.accountUsernameHint'), isEmpty, reason: 'der Bezeichner endet an der Wortgrenze');
      expect(usernameHits('lib/l10n/gen/app_localizations_de.dart', 'l.accountUsername'), isEmpty, reason: 'lib/l10n/gen/ ist ausgenommen');
      expect(usernameHits(r'lib\l10n\gen\app_localizations_de.dart', 'l.accountUsername'), isEmpty, reason: 'Pfad mit Rückwärtsschrägstrich');
      expect(usernameHits(r'lib\features\a.dart', 'l.accountUsername'), ['lib/features/a.dart:1'], reason: 'Pfad wird mit „/“ geführt');

      final files = <File>[
        for (final f in Directory('lib').listSync(recursive: true, followLinks: false).whereType<File>())
          if (f.path.endsWith('.dart')) f,
      ];
      expect(files.length, greaterThan(200), reason: '#686: Quellen unter lib/ nicht gefunden (Arbeitsverzeichnis?)');
      final hits = <String>[for (final f in files) ...usernameHits(f.path, f.readAsStringSync())]..sort();
      expect(
        <String>[for (final h in hits) h.substring(0, h.lastIndexOf(':'))],
        const <String>['lib/features/onboarding/widgets/login_parts.dart'],
        reason: '#686: `.accountUsername` („Benutzername“) darf nur das Anmeldefeld beschriften, genau eine Fundstelle in '
            'lib/features/onboarding/widgets/login_parts.dart. Die volle Matrix-ID heißt `.accountUserId` („Benutzer-ID“). '
            'Fundstellen (Pfad:Zeile): ${hits.join(', ')}',
      );
    });

    test('8 #686 AC-001: accountUserId steht in beiden ARB-Dateien unmittelbar hinter accountUsername', () {
      // Liest nur die ARB-Dateien (kein erzeugter Getter): Ohne den Schlüssel scheitert der Test an der Aussage und nicht
      // schon an einer Datei, die nicht übersetzt.
      const expected = <String, (String, String)>{
        'app_de': ('Benutzer-ID', 'Benutzername'),
        'app_en': ('User ID', 'Username'),
      };
      for (final e in expected.entries) {
        final (userId, username) = e.value;
        final values = arb(e.key);
        final keys = values.keys.toList();
        final at = keys.indexOf('accountUsername');
        expect(at, isNonNegative, reason: '${e.key}: accountUsername fehlt');
        expect(values['accountUsername'], username, reason: '${e.key}: accountUsername bleibt „$username“ (Anmeldefeld)');
        expect(values['accountUserId'], userId, reason: '${e.key}: accountUserId ist „$userId“');
        expect(keys.indexOf('accountUserId'), at + 1, reason: '${e.key}: accountUserId steht unmittelbar hinter accountUsername');
      }
    });
  });
}

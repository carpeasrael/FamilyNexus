import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:family_nexus/domain/contacts.dart' show ContactFlags;
import 'package:family_nexus/features/settings/privacy_screen.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/text_norm.dart';

/// #119, K6 (E-114): Entwürfe für Store-Texte und Datenschutzerklärung der Kontakte liegen unter
/// `store/drafts/1.4.0-kontakte/` und werden erst im **Freigabe-PR** übernommen (`docs/TESTPLAN_KONTAKTE.md`). Der Test sorgt dafür,
/// dass die Entwürfe vollständig und stimmig sind und dass sie **nicht vorzeitig** in den ausgelieferten Pfaden stehen
/// (`ContactFlags.enabled == false`); mit eingeschaltetem Bereich verlangt er die Übernahme (byte-gleiche Ersatzdateien,
/// vollständige Einfügungen, Altsatz weg).
///
/// **Bekannte Grenzen:**
/// - Ein umformulierter Text unter `store/metadata/**` (statt Übernahme) wird nicht erkannt.
/// - Die Byte-Gleichheit wird rot, wenn `store/**` zwischen K6 und der Freigabe geändert wird (Drift): dann den Entwurf im
///   Freigabe-PR bewusst neu abgleichen. Das ist kein Fehlalarm.
/// - Die Entwürfe laufen nicht durch die Claim-Tests (`test/l10n/*_claims_test.dart`, `release_notes_test`,
///   `privacy_policy_parity_test`); nach der Übernahme können diese rot werden (Freigabe-Checkliste).
void main() {
  const root = 'store/drafts/1.4.0-kontakte';

  /// Ersatzdateien: Entwurf (relativ zu [root]) → Ziel.
  final replacements = <String, String>{
    for (final p in <String>['android', 'ios', 'macos'])
      for (final l in <String>['de-DE', 'en-US']) ...<String, String>{
        '$p/$l/${p == 'android' ? 'full_description' : 'description'}.txt': 'store/metadata/$p/$l/${p == 'android' ? 'full_description' : 'description'}.txt',
        '$p/$l/release_notes.txt': 'store/metadata/$p/$l/release_notes.txt',
      },
    'review_notes.ios.txt': 'store/metadata/ios/review_notes.txt',
    'review_notes.macos.txt': 'store/metadata/macos/review_notes.txt',
  };

  const oldReviewSentence = 'messages only go to invited family members';
  const oldPolicyBlocksEn = 'Blocks are stored locally in the encrypted database.';
  const oldPolicyBlocksDe = 'Blockierungen werden lokal in der verschlüsselten Datenbank gespeichert.';

  String flat(String t) => t.replaceAll('\r\n', '\n').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Einfügungen `### En` einer Entwurfsdatei: Nummer → (Ziel, Text ohne Zielzeile).
  Map<String, (String, String)> insertions(String file) {
    final out = <String, (String, String)>{};
    final parts = readNormalized(file).split(RegExp(r'^### ', multiLine: true)).skip(1);
    for (final part in parts) {
      final lines = part.split('\n');
      final id = lines.first.trim();
      final target = lines.skip(1).firstWhere((l) => l.startsWith('Ziel:') || l.startsWith('Target:'));
      final body = lines.skip(1).where((l) => l != target).join('\n').trim();
      out[id] = (target, body);
    }
    return out;
  }

  final deIns = insertions('$root/privacy-policy.de.contacts.md');
  final enIns = insertions('$root/privacy-policy.en.contacts.md');

  /// Letzter Satz einer Einfügung: stabiler Kernsatz, der vor der Freigabe nirgends in den echten Texten stehen darf.
  String lastSentence(String body) {
    final f = flat(body.replaceAll('**', ''));
    final m = RegExp(r'([^.]+\.)$').firstMatch(f);
    return m!.group(1)!.trim();
  }

  /// Kernsätze je Entwurfsdatei (eindeutig und stabil).
  final keySentences = <String, String>{
    for (final e in replacements.keys)
      e: e.startsWith('review_notes')
          ? 'the family chat only reaches invited family members'
          : e.endsWith('release_notes.txt')
              ? (e.contains('/de-DE/') ? 'Neu in 1.4.0:' : 'New in 1.4.0:')
              : (e.contains('/de-DE/') ? 'KONTAKTE UND GRUPPEN (OPTIONAL, STANDARDMÄSSIG AUS)' : 'CONTACTS AND GROUPS (OPTIONAL, OFF BY DEFAULT)'),
    for (final e in deIns.entries) 'privacy-policy.de.contacts.md#${e.key}': lastSentence(e.value.$2),
    for (final e in enIns.entries) 'privacy-policy.en.contacts.md#${e.key}': lastSentence(e.value.$2),
  };

  Iterable<File> filesUnder(String dir) => Directory(dir).listSync(recursive: true).whereType<File>();

  /// Befunde der Übernahme für die Wurzeln [meta] (statt `store/metadata`) und [privacy] (statt `store/privacy`): leer = übernommen.
  List<String> adoptionProblems({required String meta, required String privacy}) {
    final problems = <String>[];
    for (final e in replacements.entries) {
      final target = e.value.replaceFirst('store/metadata', meta);
      final want = readNormalized('$root/${e.key}');
      final have = File(target).existsSync() ? readNormalized(target) : null;
      if (have != want) problems.add('${e.key}: Ersatzdatei nicht byte-gleich übernommen');
    }
    for (final (lang, ins) in <(String, Map<String, (String, String)>)>[('de', deIns), ('en', enIns)]) {
      final policy = flat(readNormalized('$privacy/privacy-policy.$lang.md'));
      for (final e in ins.entries) {
        if (!policy.contains(flat(e.value.$2))) problems.add('privacy-policy.$lang ${e.key}: Einfügung fehlt');
      }
      final old = lang == 'de' ? oldPolicyBlocksDe : oldPolicyBlocksEn;
      if (policy.contains(old)) problems.add('privacy-policy.$lang: Altabsatz zu Blockierungen steht noch');
    }
    for (final p in <String>['ios', 'macos']) {
      if (readNormalized('$meta/$p/review_notes.txt').contains(oldReviewSentence)) problems.add('review_notes $p: Altsatz steht noch');
    }
    return problems;
  }

  test('Entwürfe sind vollständig vorhanden und nicht leer', () {
    for (final f in <String>[...replacements.keys, 'README.md', 'STORE.md.contacts.md', 'privacy-policy.de.contacts.md', 'privacy-policy.en.contacts.md']) {
      final file = File('$root/$f');
      expect(file.existsSync(), isTrue, reason: f);
      expect(file.readAsStringSync().trim(), isNotEmpty, reason: f);
    }
    expect(deIns.keys.toList(), <String>['E1', 'E2', 'E3', 'E4', 'E5']);
    expect(keySentences.length, replacements.length + deIns.length + enIns.length);
  });

  test('Einfügungen de/en: gleiche Nummern und Ziele, gleich viele Absätze und fette Passagen, gleiche Zahlen', () {
    expect(enIns.keys.toList(), deIns.keys.toList());
    final numbers = RegExp(r'\d+');
    for (final id in deIns.keys) {
      final d = deIns[id]!;
      final e = enIns[id]!;
      expect(numbers.allMatches(e.$1).map((m) => m.group(0)).toList(), numbers.allMatches(d.$1).map((m) => m.group(0)).toList(), reason: '$id: Abschnittsnummer im Ziel');
      int paragraphs(String t) => t.split(RegExp(r'\n\s*\n')).where((p) => p.trim().isNotEmpty).length;
      int bold(String t) => RegExp(r'\*\*[^*]+\*\*').allMatches(t).length;
      expect(paragraphs(e.$2), paragraphs(d.$2), reason: '$id: Absätze');
      expect(bold(e.$2), bold(d.$2), reason: '$id: fette Passagen');
      final ne = numbers.allMatches(e.$2).map((m) => m.group(0)!).toList()..sort();
      final nd = numbers.allMatches(d.$2).map((m) => m.group(0)!).toList()..sort();
      expect(ne, nd, reason: '$id: Zahlen');
      expect(RegExp(r'^\s*[-*] ', multiLine: true).hasMatch(e.$2), RegExp(r'^\s*[-*] ', multiLine: true).hasMatch(d.$2), reason: '$id: Aufzählung');
    }
  });

  test('Längen: Play 500 (Notes) und 4000 (Beschreibung), App Store 4000, Review-Notizen 4000; erste Zeile nennt 1.4.0', () {
    for (final e in replacements.keys) {
      final t = readNormalized('$root/$e');
      final runes = t.runes.length;
      if (e.startsWith('android/') && e.endsWith('release_notes.txt')) {
        expect(runes, lessThanOrEqualTo(500), reason: e);
      } else {
        expect(runes, lessThanOrEqualTo(4000), reason: e);
      }
      if (e.endsWith('release_notes.txt')) {
        expect(t.split('\n').first.trim(), e.contains('/de-DE/') ? 'Neu in 1.4.0:' : 'New in 1.4.0:', reason: e);
        expect(t, contains(e.contains('/de-DE/') ? 'alle Geräte' : 'all devices'), reason: e);
      }
    }
  });

  test('Review-Notizen: zitierte Beschriftungen stehen so in der App; nennen Prüfweg, Melden, Blockieren, Sperre', () {
    List<String> appTexts(String lang) {
      final arb = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, Object?>;
      return <String>[
        for (final e in arb.entries)
          if (!e.key.startsWith('@') && e.value is String) (e.value! as String).replaceAll('{host}', 'matrix.org').replaceAll('{name}', '<name>'),
      ];
    }

    const external = <String>{'Sign-in information', 'Anmeldeinformationen', 'Continue', 'Weiter'};
    for (final platform in <String>['ios', 'macos']) {
      final notes = readNormalized('$root/review_notes.$platform.txt');
      final parts = notes.split('[Deutsch]');
      expect(parts, hasLength(2), reason: platform);
      for (final (lang, text, quote) in <(String, String, RegExp)>[
        ('en', parts[0], RegExp(r'"([^"]+)"')),
        ('de', parts[1], RegExp('„([^“]+)“')),
      ]) {
        final texts = appTexts(lang);
        final quoted = quote.allMatches(text).map((m) => m.group(1)!).toSet();
        expect(quoted, isNotEmpty);
        for (final q in quoted.difference(external)) {
          expect(texts.any((t) => t.contains(q)), isTrue, reason: '„$q“ ($lang, $platform) fehlt in der App');
        }
      }
      expect(parts[0], contains('"Turn on contacts"'));
      expect(parts[0], contains('"Add contact"'));
      expect(parts[0], contains('Delete account'));
      expect(parts[0], contains('"Report message"'));
      expect(parts[0], isNot(contains(oldReviewSentence)));
      expect(notes.toLowerCase(), isNot(contains('browser')), reason: 'Anmeldung in der App, kein Browser (E-91)');
    }
  });

  test('Wortregeln: US-Englisch, GDPR statt DSGVO, „check off“ (wie store_wording_test)', () {
    final british = RegExp(
      r'colour|synchronis|cancell|licence|authoris|organis|behaviour|centre|whilst|amongst|defence|\btick(s|ed)?\b',
      caseSensitive: false,
    );
    final en = <String>[
      for (final e in replacements.keys)
        if (e.contains('/en-US/') || e == 'review_notes.ios.txt' || e == 'review_notes.macos.txt') '$root/$e',
      '$root/privacy-policy.en.contacts.md',
    ];
    for (final f in en) {
      final text = f.contains('review_notes') ? readNormalized(f).split('[Deutsch]').first : readNormalized(f);
      for (final line in text.split('\n')) {
        expect(british.hasMatch(line), isFalse, reason: '$f: $line');
        expect(line.contains('DSGVO'), isFalse, reason: '$f: $line');
      }
    }
  });

  test('keine Zusage, die K6 nicht belegt: kein „nur Familie“, kein Alterschutz, keine Vermeidung von Metadaten', () {
    final all = <String>[
      for (final e in replacements.keys.where((e) => !e.startsWith('review_notes'))) readNormalized('$root/$e'),
      readNormalized('$root/privacy-policy.de.contacts.md'),
      readNormalized('$root/privacy-policy.en.contacts.md'),
    ].join('\n').toLowerCase();
    expect(all, isNot(contains('nur eingeladene')));
    expect(all, isNot(contains('kindersicher')));
    expect(all, isNot(contains('child-safe')));
    expect(all, isNot(contains('altersprüfung')));
    expect(all, isNot(contains('vermeidet metadaten')));
    expect(all, isNot(contains('no metadata')));
  });

  group('solange der Bereich aus ist: nichts davon steht in den ausgelieferten Pfaden', () {
    test('Kernsätze fehlen in store/metadata/**, store/privacy/** und in der In-App-Datenschutzerklärung (aus)', () {
      if (ContactFlags.enabled) return; // mit eingeschaltetem Bereich gilt der Übernahme-Zweig unten
      final shipped = <String>[
        for (final f in <File>[...filesUnder('store/metadata'), ...filesUnder('store/privacy')]) flat(f.readAsStringSync()),
      ];
      final inApp = <String>[];
      for (final lang in <String>['de', 'en']) {
        final l = lookupAppLocalizations(Locale(lang));
        for (final p in PrivacyPlatform.values) {
          inApp.add(flat(privacySections(l, platform: p, contactsEnabled: false).map((s) => '${s.$1} ${s.$2}').join(' ')));
        }
      }
      for (final e in keySentences.entries) {
        final key = flat(e.value.replaceAll('**', ''));
        expect(key, isNotEmpty, reason: e.key);
        for (final s in shipped) {
          expect(s.replaceAll('**', '').contains(key), isFalse, reason: '${e.key}: Kernsatz steht schon in einer ausgelieferten Datei: $key');
        }
        for (final s in inApp) {
          expect(s.contains(key), isFalse, reason: '${e.key}: Kernsatz steht schon in der In-App-Erklärung: $key');
        }
      }
    });

    test('der Altsatz der Review-Notizen und der Altabsatz zu Blockierungen stehen noch (Ausgangslage)', () {
      if (ContactFlags.enabled) return;
      for (final p in <String>['ios', 'macos']) {
        expect(readNormalized('store/metadata/$p/review_notes.txt'), contains(oldReviewSentence));
      }
      expect(flat(readNormalized('store/privacy/privacy-policy.en.md')), contains(oldPolicyBlocksEn));
      expect(flat(readNormalized('store/privacy/privacy-policy.de.md')), contains(oldPolicyBlocksDe));
    });
  });

  group('Übernahme (Freigabe-PR)', () {
    test('mit ContactFlags.enabled == true: die echten Dateien enthalten die Entwürfe', () {
      if (!ContactFlags.enabled) return; // vor der Freigabe nicht anwendbar
      expect(adoptionProblems(meta: 'store/metadata', privacy: 'store/privacy'), isEmpty);
    });

    test('der Prüfzweig selbst: eine übernommene Kopie besteht, die heutigen Dateien und jede Abweichung fallen auf', () {
      if (ContactFlags.enabled) return; // der echte Zweig läuft dann im Test davor
      // Heute (nichts übernommen): Befunde.
      expect(adoptionProblems(meta: 'store/metadata', privacy: 'store/privacy'), isNotEmpty);
      // Simulierte Übernahme in ein Temp-Verzeichnis: Ersatzdateien kopieren, Einfügungen anhängen, Altabsatz ersetzen.
      final tmp = Directory.systemTemp.createTempSync('fn_adopt');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final meta = '${tmp.path}/metadata';
      final privacy = '${tmp.path}/privacy';
      Directory(privacy).createSync(recursive: true);
      for (final e in replacements.entries) {
        final target = File(e.value.replaceFirst('store/metadata', meta))..createSync(recursive: true);
        target.writeAsStringSync(File('$root/${e.key}').readAsStringSync());
      }
      for (final (lang, ins, old) in <(String, Map<String, (String, String)>, String)>[('de', deIns, oldPolicyBlocksDe), ('en', enIns, oldPolicyBlocksEn)]) {
        final text = File('store/privacy/privacy-policy.$lang.md').readAsStringSync().replaceFirst(old, '');
        File('$privacy/privacy-policy.$lang.md').writeAsStringSync('$text\n${ins.values.map((v) => v.$2).join('\n\n')}\n');
      }
      expect(adoptionProblems(meta: meta, privacy: privacy), isEmpty);
      // Abweichung: Ersatzdatei um ein Zeichen verändert.
      final f = File('$meta/ios/en-US/description.txt');
      f.writeAsStringSync('${f.readAsStringSync()} ');
      expect(adoptionProblems(meta: meta, privacy: privacy), contains(contains('ios/en-US/description.txt')));
    });

    test('mit eingeschaltetem Bereich enthält die In-App-Erklärung die Sektion und nicht mehr die Altaussage (alle Plattformen, de und en)', () {
      final stale = RegExp('nur auf diesem Gerät|only on this device', caseSensitive: false);
      for (final lang in <String>['de', 'en']) {
        final l = lookupAppLocalizations(Locale(lang));
        for (final p in PrivacyPlatform.values) {
          final on = privacySections(l, platform: p, contactsEnabled: true);
          expect(on.map((s) => s.$1), contains(l.privacyContactsTitle), reason: '$lang $p');
          expect(stale.hasMatch(on.singleWhere((s) => s.$1 == l.privacy11Title).$2), isFalse, reason: '$lang $p');
        }
      }
    });
  });
}

import 'dart:io';

import 'package:family_nexus/domain/avatar_photo.dart';
import 'package:family_nexus/domain/cash_book.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/text_norm.dart';

/// #159: Die Store-Beschreibung nennt nur, was die App auf der Plattform wirklich kann.
/// macOS hat bewusst keinen Bildschirmschutz (E-18, E-44; `PlatformInfo.hasNoScreenProtection`).
void main() {
  final screenProtection = RegExp('Bildschirmschutz|screen protection', caseSensitive: false);

  for (final lang in ['de-DE', 'en-US']) {
    test('macOS $lang: kein Bildschirmschutz in der Beschreibung', () {
      final text = File('store/metadata/macos/$lang/description.txt').readAsStringSync();
      expect(screenProtection.hasMatch(text), isFalse);
      expect(text, contains(lang == 'de-DE' ? 'App-Sperre über die Geräteanmeldung' : 'App lock with the device credentials'));
    });
  }

  for (final f in [
    'store/metadata/ios/de-DE/description.txt',
    'store/metadata/ios/en-US/description.txt',
    'store/metadata/android/de-DE/full_description.txt',
    'store/metadata/android/en-US/full_description.txt',
  ]) {
    test('$f: Bildschirmschutz bleibt genannt (dort aktiv)', () {
      expect(screenProtection.hasMatch(File(f).readAsStringSync()), isTrue);
    });
  }

  // #167: Die Beschreibungen nennen die Aufgabenlisten (E-51, E-58) und bleiben unter der Store-Grenze von 4000 Zeichen.
  for (final f in [
    'store/metadata/ios/de-DE/description.txt',
    'store/metadata/ios/en-US/description.txt',
    'store/metadata/macos/de-DE/description.txt',
    'store/metadata/macos/en-US/description.txt',
    'store/metadata/android/de-DE/full_description.txt',
    'store/metadata/android/en-US/full_description.txt',
  ]) {
    test('$f: Aufgabenlisten genannt, höchstens 4000 Zeichen', () {
      final text = readNormalized(f);
      final de = f.contains('/de-DE/');
      expect(text, contains(de ? '\nAUFGABEN\n' : '\nTASKS\n'));
      expect(text, contains(de ? 'Montag bis Freitag' : 'Monday to Friday'));
      expect(text.runes.length, lessThanOrEqualTo(4000));
    });
  }

  // #655: Die Beschreibungen nennen jede freigeschaltete Funktion: Kassenbuch (E-113), eigenes Foto als Avatar (E-111),
  // Terminbearbeitung durch Moderatoren (E-112). Verglichen wird ohne Groß-/Kleinschreibung.
  RegExp word(String pattern) => RegExp(pattern, caseSensitive: false);
  bool matchesAll(String line, List<String> patterns) => patterns.every((p) => word(p).hasMatch(line));

  for (final f in [
    'store/metadata/ios/de-DE/description.txt',
    'store/metadata/ios/en-US/description.txt',
    'store/metadata/macos/de-DE/description.txt',
    'store/metadata/macos/en-US/description.txt',
    'store/metadata/android/de-DE/full_description.txt',
    'store/metadata/android/en-US/full_description.txt',
  ]) {
    final de = f.contains('/de-DE/');
    final text = readNormalized(f);
    final lines = text.split('\n');

    test('#655 $f: Kassenbuch-Abschnitt folgt CashBookFlags.enabled', () {
      const cash = 'Kassenbuch|cash book';
      if (!CashBookFlags.enabled) {
        expect(word(cash).hasMatch(text), isFalse, reason: 'Kassenbuch ist gesperrt, die Beschreibung nennt es noch');
        return;
      }
      final heading = de ? '\nKASSENBUCH (NUR FÜR MODERATOREN)\n' : '\nCASH BOOK (MODERATORS ONLY)\n';
      expect(text, contains(heading));
      // Der Abschnitt reicht von der Überschrift bis zur nächsten Leerzeile.
      final section = text.substring(text.indexOf(heading) + 1).split('\n\n').first;
      for (final term in <String>[
        'Ende-zu-Ende-verschlüsselt|End-to-end encrypted',
        'Bon|receipt',
        'alle Mitglieder eines Buchs|all members of a book',
      ]) {
        expect(word(term).hasMatch(section), isTrue, reason: 'Abschnitt Kassenbuch nennt „$term“ nicht');
      }
      final matrix = lines.where((l) => word('Matrix-Protokoll|Matrix protocol').hasMatch(l)).toList();
      expect(matrix, isNotEmpty, reason: 'Zeile zum Matrix-Protokoll fehlt');
      for (final l in matrix) {
        expect(word(cash).hasMatch(l), isTrue, reason: 'Die Aufzählung der verschlüsselten Bereiche nennt das Kassenbuch nicht: $l');
      }
    });

    test('#655 $f: eigenes Foto folgt AvatarPhotoFlags.enabled', () {
      const photo = 'eigenes Foto|your own photo';
      if (!AvatarPhotoFlags.enabled) {
        expect(word(photo).hasMatch(text), isFalse, reason: 'Avatar-Fotos sind gesperrt, die Beschreibung nennt sie noch');
        return;
      }
      final must = <String>[photo, 'Ende-zu-Ende-verschlüsselt|end-to-end encrypted', 'Moderatoren|moderators'];
      expect(lines.where((l) => matchesAll(l, must)), isNotEmpty, reason: 'Keine Zeile nennt das eigene Foto mit $must');
    });

    test('#655 $f: Moderatoren ändern geteilte Termine', () {
      final must = <String>['Moderator', 'geteilte Termine|shared events', 'Ersteller|creator'];
      expect(lines.where((l) => matchesAll(l, must)), isNotEmpty, reason: 'Keine Zeile nennt die Terminbearbeitung mit $must');
    });
  }

  for (final p in <String>['ios', 'macos', 'android']) {
    test('#655 $p: de und en parallel', () {
      final name = p == 'android' ? 'full_description' : 'description';
      final deLines = readNormalized('store/metadata/$p/de-DE/$name.txt').split('\n');
      final enLines = readNormalized('store/metadata/$p/en-US/$name.txt').split('\n');
      // Überschrift: nicht leer, kein Punkt „•“, durchgehend groß geschrieben.
      int headings(List<String> ls) => ls.where((l) => l.trim().isNotEmpty && !l.contains('•') && l == l.toUpperCase()).length;
      expect(enLines.length, deLines.length, reason: 'Zeilenzahl de und en');
      expect(headings(enLines), headings(deLines), reason: 'Zahl der Überschriften de und en');
    });
  }
}

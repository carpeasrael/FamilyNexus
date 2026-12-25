import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// #675 (Punkt 4): Die Blockier-Hinweise nennen den Menüeintrag unter Einstellungen wörtlich so, wie er heißt
/// (`settingsBlockedUsers`), nicht „Blockierte Personen“.
void main() {
  Map<String, dynamic> arb(String name) => json.decode(File('lib/l10n/$name.arb').readAsStringSync()) as Map<String, dynamic>;

  test('#675: Blockier-Hinweise nennen den Menüeintrag „Blockierte Mitglieder“ wörtlich (de und en)', () {
    final de = AppLocalizationsDe();
    final en = AppLocalizationsEn();
    expect(de.settingsBlockedUsers, 'Blockierte Mitglieder');
    expect(en.settingsBlockedUsers, 'Blocked members');
    expect(de.groupBlockFamilyHint('X'), contains(de.settingsBlockedUsers));
    expect(de.groupBlockLocalHint, contains(de.settingsBlockedUsers));
    expect(en.groupBlockFamilyHint('X'), contains(en.settingsBlockedUsers));
    expect(en.groupBlockLocalHint, contains(en.settingsBlockedUsers));
  });

  test('#675: kein Wert nennt den alten Menünamen (Wächter gegen Rückfall)', () {
    for (final (file, old) in <(String, String)>[('app_de', 'Blockierte Personen'), ('app_en', 'Blocked people')]) {
      final offenders = <String>[
        for (final e in arb(file).entries)
          if (!e.key.startsWith('@') && e.value is String && (e.value as String).contains(old)) e.key,
      ];
      expect(offenders, isEmpty, reason: file);
    }
  });
}

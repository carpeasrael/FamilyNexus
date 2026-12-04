import 'package:family_nexus/app/app_version.dart';
import 'package:family_nexus/domain/avatar_photo.dart';
import 'package:family_nexus/domain/cash_book.dart';
import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/text_norm.dart';

/// Release Notes (#353: die erste Zeile nennt die aktuelle Version, docs/STORE.md Abschnitt 7 Nr. 2); 1.2.2 (#242, #243): Sie versprechen nur, was die App kann, und folgen den Entscheidungen
/// zu älteren App-Versionen (E-40 Nachträge #161, #211; E-86).
const _files = <String>[
  'store/metadata/android/de-DE/release_notes.txt',
  'store/metadata/android/en-US/release_notes.txt',
  'store/metadata/ios/de-DE/release_notes.txt',
  'store/metadata/ios/en-US/release_notes.txt',
  'store/metadata/macos/de-DE/release_notes.txt',
  'store/metadata/macos/en-US/release_notes.txt',
];

bool _isGerman(String f) => f.contains('/de-DE/');

/// Teilsätze: getrennt an `.`, `;`, `:`, `•` und Zeilenumbruch.
List<String> _clauses(String text) =>
    text.split(RegExp(r'[.;:•\n]')).map((c) => c.trim()).where((c) => c.isNotEmpty).toList();

/// #655: Version, deren Block die Neuerungen Kassenbuch (E-113), Foto als Avatar (E-111) und Terminbearbeitung durch
/// Moderatoren (E-112) nennt.
const _introduced = '1.3.0';

/// Zeilen des Blocks „Neu in [_introduced]:“ bis vor die nächste Kopfzeile „Neu in …“; `null`, wenn die Kopfzeile fehlt
/// (nach 1.3.1 darf der Block gekürzt werden).
List<String>? _block(String text, bool de) {
  final lines = text.split('\n');
  final start = lines.indexWhere((l) => l.trim() == '${de ? 'Neu in' : 'New in'} $_introduced:');
  if (start < 0) return null;
  final next = RegExp(r'^(Neu|New) in \d');
  return lines.skip(start + 1).takeWhile((l) => !next.hasMatch(l)).toList();
}

RegExp _word(String pattern) => RegExp(pattern, caseSensitive: false);

/// Die Zeile erfüllt jedes Muster (ohne Groß-/Kleinschreibung).
bool _matchesAll(String line, List<String> patterns) => patterns.every((p) => _word(p).hasMatch(line));

/// Themen einer Zeile des Blocks 1.3.0 (#655), in fester Reihenfolge.
String _topics(String line) => <String, String>{
      'cash': 'Kassenbuch|cash book',
      'photo': 'Foto als Avatar|photo as avatar',
      'modEdit': 'geteilte Termine|shared events',
      'update': 'alle Geräte|all devices',
      'contacts': 'Kontakt|contact',
    }.entries.where((e) => _word(e.value).hasMatch(line)).map((e) => e.key).join('+');

void main() {
  for (final f in _files) {
    final de = _isGerman(f);
    final text = readNormalized(f);

    test('#242 $f: zusammengesetzte Emojis nicht in Terminen und nicht „überall“', () {
      final negation = de ? 'in Terminen weiterhin nicht' : 'still not in events';
      for (final c in _clauses(text).where((c) => c.toLowerCase().contains('emoji'))) {
        final lower = c.toLowerCase();
        expect(lower.contains('überall') || lower.contains('everywhere'), isFalse, reason: c);
        if (lower.contains('termin') || lower.contains('event')) {
          expect(c, contains(negation), reason: 'Termine sperren ZWJ/ZWNJ (E-33, E-40 Nachtrag #161): $c');
        }
      }
    });

    test('#353 $f: beginnt mit den Neuerungen der aktuellen Version', () {
      // Bis zum Versionssprung dürfen die Notizen die angekündigte Version (1.3.0, Kontakte, #119) voranstellen; bei
      // iOS und macOS bleibt dann der Block der aktuellen Version darunter (Android: 500 Zeichen, nur der neue Block).
      final head = de ? 'Neu in' : 'New in';
      final first = text.split('\n').first.trim();
      const announced = '1.3.0';
      if (first == '$head $announced:' && appVersion != announced) {
        if (!f.contains('/android/')) {
          expect(text.split('\n').map((l) => l.trim()), contains('$head $appVersion:'));
        }
      } else {
        expect(first, '$head $appVersion:');
      }
    });

    test('#243 $f: bittet, alle Geräte zu aktualisieren', () {
      expect(text, contains(de ? 'alle Geräte' : 'all devices'));
      expect(text, isNot(contains(de ? 'nur ohne Gruppe' : 'just without a group')));
      // Der Hinweis stand im Block 1.2.2; der Entwurf 1.3.0 lässt ihn wegen der 4000-Zeichen-Grenze weg.
      if (!f.contains('/android/') && text.contains('1.2.2')) {
        expect(text, contains(de ? 'für alle verloren' : 'lost for everyone'));
      }
    });

    test('#577 $f: nennt Geburts- und Gedenktage', () {
      // Android (500 Zeichen) trägt nur den Block der angekündigten Version, solange die Version nicht erhöht ist.
      final onlyAnnounced = f.contains('/android/') && text.split('\n').first.contains('1.3.0') && appVersion != '1.3.0';
      if (onlyAnnounced) return;
      expect(text.toLowerCase(), contains(de ? 'geburts- und gedenktage' : 'birthdays and memorial days'));
    });

    test('#577 $f: nennt die standardmäßig öffentliche Lesebestätigung mit Ausweg (E-106)', () {
      // Die Bestätigung ist für Bestandsnutzer nach dem Update ohne Zutun an und nicht rücknehmbar; der Store-Text ist
      // der einzige Kanal zum Zeitpunkt des Updates (die App zeigt keinen Hinweis).
      // Android (500 Zeichen) trägt bis zum Versionssprung nur den Block 1.3.0 ohne diesen Punkt (siehe oben).
      if (f.contains('/android/') && text.split('\n').first.contains('1.3.0') && appVersion != '1.3.0') return;
      final line = text.split('\n').where((l) => l.contains(de ? 'Einstellungen → Datenschutz' : 'Settings → Privacy'));
      expect(line, hasLength(1), reason: 'genau ein Punkt nennt den Schalter unter Datenschutz');
      final l = line.single;
      expect(l, contains(de ? 'Gelesen' : 'Read'));
      expect(l, contains(f.contains('/android/') ? (de ? 'Standard an' : 'on by default') : (de ? 'standardmäßig an' : 'on by default')));
      if (!f.contains('/android/')) {
        expect(l, contains(de ? 'nicht Ende-zu-Ende-verschlüsselt' : 'not end-to-end encrypted'));
        expect(l, contains(de ? 'nicht zurücknehmen' : 'cannot be taken back'));
      } else {
        expect(l, contains(de ? 'Server sehen es' : 'servers see it'));
      }
    });

    if (f.contains('/android/')) {
      test('$f: höchstens 500 Zeichen (Google Play)', () {
        expect(text.runes.length, lessThanOrEqualTo(500));
      });
    } else {
      test('#577 $f: höchstens 4000 Zeichen (App Store, docs/STORE.md)', () {
        expect(text.runes.length, lessThanOrEqualTo(4000));
      });
    }

    // #655: Der Block 1.3.0 nennt jede Funktion, deren Schalter auf `true` steht, und begründet den Update-Hinweis mit
    // jeder Formatänderung (E-111, E-112). Android (500 Zeichen) trägt die Kurzfassung, iOS und macOS die Langfassung.
    final long = !f.contains('/android/');
    final block = _block(text, de);

    test('#655 $f: Kassenbuch folgt CashBookFlags.enabled', () {
      if (appVersion == _introduced) expect(block, isNotNull, reason: 'Block „$_introduced“ fehlt');
      if (block == null) return;
      const cash = 'Kassenbuch|cash book';
      if (CashBookFlags.enabled) {
        final must = <String>[
          cash,
          'nur (für )?Moderatoren|moderators only',
          'verschlüsselt|encrypted',
          'Bon-|Bons|receipt',
          if (long) ...<String>[
            'Ende-zu-Ende-verschlüsselt|end-to-end encrypted',
            'Alle Mitglieder eines Buchs|All members of a book',
            'keine Buchhaltung|not bookkeeping',
          ],
        ];
        expect(
          block.where((l) => _matchesAll(l, must)),
          isNotEmpty,
          reason: 'Keine Zeile im Block $_introduced nennt das Kassenbuch mit allen Pflichtangaben (E-113): $must',
        );
      } else {
        expect(_word(cash).hasMatch(text), isFalse, reason: 'Kassenbuch ist gesperrt, die Notizen nennen es noch');
      }
    });

    test('#655 $f: Foto als Avatar folgt AvatarPhotoFlags.enabled (E-111)', () {
      if (appVersion == _introduced) expect(block, isNotNull, reason: 'Block „$_introduced“ fehlt');
      if (block == null) return;
      const photo = 'Foto als Avatar|photo as avatar';
      if (AvatarPhotoFlags.enabled) {
        final must = <String>[
          photo,
          'verschlüsselt|encrypted',
          if (long) ...<String>['Familienmitglieder|family members', 'zurücksetzen|reset', 'Größe und Zeitpunkt|size and time'],
        ];
        expect(
          block.where((l) => _matchesAll(l, must)),
          isNotEmpty,
          reason: 'Keine Zeile im Block $_introduced nennt das Foto als Avatar mit allen Pflichtangaben (E-111): $must',
        );
      } else {
        expect(_word(photo).hasMatch(text), isFalse, reason: 'Avatar-Fotos sind gesperrt, die Notizen nennen sie noch');
      }
    });

    test('#655 $f: Moderatoren ändern geteilte Termine (E-112)', () {
      if (appVersion == _introduced) expect(block, isNotNull, reason: 'Block „$_introduced“ fehlt');
      if (block == null) return;
      // Bindung an die App: Die Oberfläche nennt Moderatoren als Bearbeiter geteilter Termine.
      expect(AppLocalizationsDe().eventReadOnly, contains('Moderatoren'));
      final must = <String>['Moderator', 'geteilte Termine|shared events', 'ändern|change', if (long) 'Ersteller|creator'];
      expect(
        block.where((l) => _matchesAll(l, must)),
        isNotEmpty,
        reason: 'Keine Zeile im Block $_introduced nennt die Terminbearbeitung durch Moderatoren (E-112): $must',
      );
    });

    test('#655 $f: Update-Hinweis nennt beide Gründe', () {
      if (appVersion == _introduced) expect(block, isNotNull, reason: 'Block „$_introduced“ fehlt');
      if (block == null) return;
      final update = block.where((l) => _word('alle Geräte|all devices').hasMatch(l)).toList();
      expect(update, hasLength(1), reason: 'genau ein Update-Hinweis im Block $_introduced');
      final must = <String>['Termin|event', 'sperr|block', if (long) 'Foto|photo'];
      expect(
        _matchesAll(update.single, must),
        isTrue,
        reason: 'Der Update-Hinweis begründet nicht mit jeder Formatänderung (E-112, Sperre; iOS/macOS auch E-111) '
            '$must: ${update.single}',
      );
    });
  }

  for (final p in <String>['android', 'ios', 'macos']) {
    test('#655 $p: de und en sind parallel', () {
      final deText = readNormalized('store/metadata/$p/de-DE/release_notes.txt');
      final enText = readNormalized('store/metadata/$p/en-US/release_notes.txt');
      int bullets(String t) => t.split('\n').where((l) => l.contains('•')).length;
      expect(bullets(enText), bullets(deText), reason: 'Zahl der Punkte „•“ in de und en');
      final deBlock = _block(deText, true);
      final enBlock = _block(enText, false);
      if (appVersion == _introduced) {
        expect(deBlock, isNotNull, reason: 'Block „$_introduced“ fehlt (de)');
        expect(enBlock, isNotNull, reason: 'Block „$_introduced“ fehlt (en)');
      }
      expect(enBlock == null, deBlock == null, reason: 'Block „$_introduced“ nur in einer Sprache');
      if (deBlock == null || enBlock == null) return;
      expect(enBlock.map(_topics).toList(), deBlock.map(_topics).toList(), reason: 'Themenfolge im Block $_introduced');
    });
  }

  for (final lang in <String>['de-DE', 'en-US']) {
    test('#655 $lang: ios und macos tragen dieselben Release Notes', () {
      expect(
        readNormalized('store/metadata/macos/$lang/release_notes.txt'),
        readNormalized('store/metadata/ios/$lang/release_notes.txt'),
      );
    });
  }
}

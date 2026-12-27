import 'package:family_nexus/features/settings/privacy_screen.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// #563 (E-120): Gespeicherte Datenübersichten sind mit einem Passwort verschlüsselt. Kein App-Text sagt etwas anderes,
/// und die Ausnahme für die Datei mit dem Notfall-Schlüssel (SA-8) bleibt genannt. Geprüft wird satzweise und ohne
/// Rücksicht auf Groß- und Kleinschreibung; ein Komma trennt keine Sätze.
List<String> _sentences(String text) => text
    .toLowerCase()
    .replaceAll('z. b.', 'zb')
    .replaceAll('e.g.', 'eg')
    .replaceAll('i.e.', 'ie')
    .split(RegExp(r'[.;?!](?:\s+|$)'))
    .where((s) => s.isNotEmpty)
    .toList();

typedef _Rules = ({RegExp saves, RegExp leaves, RegExp plain, RegExp overview, String password});

final _Rules _de = (
  saves: RegExp(r'speicher(n|st|t)|speicherung|gespeichert'),
  leaves: RegExp(r'verl(a|ä)ss'),
  plain: RegExp(r'unverschlüsselt|nicht verschlüsselt|klartext|entschlüsselt'),
  overview: RegExp('übersicht'),
  password: 'passwort',
);
final _Rules _en = (
  saves: RegExp(r'\bsav(e|es|ed|ing)\b|\bstor(e|es|ed|ing)\b'),
  leaves: RegExp('leave|exits'),
  plain: RegExp('unencrypted|not encrypted|plain text|decrypted|without encryption'),
  overview: RegExp('overview'),
  password: 'password',
);

List<String> _leaving(String text, _Rules r) => _sentences(text).where((s) => r.saves.hasMatch(s) && r.leaves.hasMatch(s)).toList();
List<String> _plainOverview(String text, _Rules r) =>
    _sentences(text).where((s) => r.plain.hasMatch(s) && r.overview.hasMatch(s)).toList();

void main() {
  for (final (AppLocalizations l, r) in <(AppLocalizations, _Rules)>[(AppLocalizationsDe(), _de), (AppLocalizationsEn(), _en)]) {
    group(l.localeName, () {
      final isDe = l.localeName == 'de';

      test('reportWarning: Speichern verlässt den geschützten Bereich nicht mehr, das Passwort ist genannt', () {
        expect(_leaving(l.reportWarning, r), isEmpty);
        expect(_sentences(l.reportWarning).where((s) => s.contains(r.password)), isNotEmpty);
      });

      for (final p in PrivacyPlatform.values) {
        test('Datenschutzerklärung Abschnitt 7 (${p.name}): keine unverschlüsselte Datenübersicht, sondern mit Passwort', () {
          final text = privacyBackup(l, p);
          expect(_plainOverview(text, r), isEmpty);
          expect(_sentences(text).where((s) => s.contains(isDe ? 'datenübersicht' : 'data overview') && s.contains(r.password)), isNotEmpty);
        });
      }

      test('privacy7Rest: Die Datei mit dem Notfall-Schlüssel bleibt als unverschlüsselt genannt (SA-8)', () {
        expect(
          l.privacy7Rest,
          contains(isDe ? 'Speicherst du ihn als Datei, liegt er unverschlüsselt' : 'If you save it as a file, it is stored unencrypted'),
        );
      });

      test('die Prüfung erkennt die alten Sätze', () {
        expect(
          _leaving(
            isDe
                ? 'Beim Kopieren oder Speichern verlassen sie den verschlüsselten Speicher der App.'
                : 'When you copy or save it, the data leaves the app’s encrypted storage.',
            r,
          ),
          hasLength(1),
        );
        expect(
          _plainOverview(
            isDe
                ? 'Auch gespeicherte Datenübersichten liegen unverschlüsselt in dem gewählten Ordner.'
                : 'Saved data overviews are also stored unencrypted in the folder you chose.',
            r,
          ),
          hasLength(1),
        );
      });
    });
  }
}

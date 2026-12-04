/// Adressen der vollständigen Datenschutzerklärung auf der Website des Herausgebers (#635, Nachtrag zu E-84).
/// Einzige Stelle für diese URLs; `docs/STORE.md` nennt sie wörtlich (ein Test bindet beides).
abstract final class PrivacyPolicyLinks {
  /// Deutsche Fassung (maßgeblich).
  static final Uri de = Uri.parse('https://familynexus.inneso.de/datenschutz.html');

  /// Englische Übersetzung.
  static final Uri en = Uri.parse('https://familynexus.inneso.de/en/datenschutz.html');

  /// Bei deutscher App-Sprache die deutsche, sonst die englische Seite.
  static Uri forLanguage(String languageCode) => languageCode == 'de' ? de : en;
}

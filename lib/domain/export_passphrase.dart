import 'dart:math';

import 'export_words_de.dart';
import 'export_words_en.dart';

/// Vorschlag für das Passwort einer Exportdatei (#563, E-120): [wordCount] zufällige Wörter aus einer Liste mit
/// 2 048 Wörtern, also 77 Bit. Der Vorschlag wird weder gespeichert noch protokolliert.
abstract final class ExportPassphrase {
  static const int wordCount = 7;
  static const String separator = '-';

  /// Wortliste zur App-Sprache [language]; Deutsch für `de`, sonst Englisch.
  static List<String> words(String language) =>
      (language == 'de' ? exportWordsDe : exportWordsEn).trim().split(RegExp(r'\s+'));

  /// [random] übergeben nur Tests; ohne Angabe gilt `Random.secure()`.
  static String suggest(String language, {Random? random}) {
    final source = random ?? Random.secure();
    final list = words(language);
    return List<String>.generate(wordCount, (_) => list[source.nextInt(list.length)]).join(separator);
  }
}

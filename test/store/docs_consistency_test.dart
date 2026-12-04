import 'dart:io';

import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/domain/avatar_photo.dart';
import 'package:family_nexus/domain/cash_book.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:flutter_test/flutter_test.dart';

/// #505: Dokumente und Entscheidungen bleiben beieinander.
void main() {
  final decisions = File('docs/ENTSCHEIDUNGEN.md').readAsStringSync();

  test('ENTSCHEIDUNGEN.md hält die Entscheidung zu #485 fest (Nachtrag zu E-102)', () {
    final e102 = RegExp(r'## E-102 .*?(?=\n## E-\d+ |$)', dotAll: true).firstMatch(decisions)!.group(0)!;
    expect(e102, contains('#485'));
  });

  test('„Gesprächsleiste“ gilt nicht mehr als Gegenwartsbegriff (E-100 ersetzt sie)', () {
    expect(File('docs/KONTAKTE.md').readAsStringSync(), isNot(contains('Gesprächsleiste')));
    for (final line in decisions.split('\n').where((l) => l.contains('Gesprächsleiste'))) {
      expect(line, contains('E-100'), reason: 'nur als historischer Verweis auf E-100: $line');
    }
  });

  test('E-95 beschreibt „Überspringen“ der Tour genau (#502): nicht auf dem letzten Schritt', () {
    final e95 = RegExp(r'## E-95 .*?(?=\n## E-\d+ |$)', dotAll: true).firstMatch(decisions)!.group(0)!;
    expect(e95, isNot(contains('Überspringen jederzeit')));
    expect(e95, contains('#502'));
  });

  test('E-55 verweist auf den Schritt „Anbieter wählen“ (#545, E-108), E-108 nennt den Merker und das Zurücksetzen', () {
    final e55 = RegExp(r'## E-55 .*?(?=\n## E-\d+ |$)', dotAll: true).firstMatch(decisions)!.group(0)!;
    expect(e55, contains('E-108'));
    expect(e55, contains('#545'));
    final e108 = RegExp(r'## E-108 .*?(?=\n## E-\d+ |$)', dotAll: true).firstMatch(decisions)!.group(0)!;
    expect(e108, contains('_withServerStep'));
    expect(e108, contains('resetToStandard'));
    expect(e108, contains('ändert E-55'));
  });

  test('README nennt Geburts- und Gedenktage und die öffentliche Lesebestätigung (#578, E-104, E-106)', () {
    // Whitespace normalisieren, Markdown-Sternchen entfernen, ohne Groß-/Kleinschreibung vergleichen.
    final readme = File('README.md')
        .readAsStringSync()
        .replaceAll('*', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase();
    for (final term in <String>[
      'birthdays and memorial days',
      'read receipts',
      'on by default',
      'Settings → Privacy → Send read receipts',
      'not end-to-end encrypted',
      'cannot be taken back',
    ]) {
      expect(readme, contains(term.toLowerCase()), reason: 'README.md nennt "$term" nicht');
    }
  });

  test('ABHAENGIGKEITEN.md führt jede direkte Abhängigkeit der pubspec.yaml mit der richtigen Art (#311: crypto)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final doc = File('docs/ABHAENGIGKEITEN.md').readAsStringSync();
    Set<String> names(String section) {
      final m = RegExp('^$section:\\n((?:[ \\t].*\\n|\\n)*)', multiLine: true).firstMatch(pubspec)!.group(1)!;
      return RegExp(r'^  ([a-z_0-9]+):', multiLine: true).allMatches(m).map((x) => x.group(1)!).toSet();
    }

    bool listed(String name, String kind) => RegExp('^\\| `$name` \\| $kind \\|', multiLine: true).hasMatch(doc);
    final main = names('dependencies');
    final dev = names('dev_dependencies');
    expect(main, contains('crypto'));
    expect(dev, isNotEmpty);
    for (final n in main) {
      expect(listed(n, 'direct main'), isTrue, reason: '`$n` (dependencies) fehlt als „direct main“ in docs/ABHAENGIGKEITEN.md');
    }
    for (final n in dev) {
      expect(listed(n, 'direct dev'), isTrue, reason: '`$n` (dev_dependencies) fehlt als „direct dev“ in docs/ABHAENGIGKEITEN.md');
    }
  });

  group('ARCHITEKTUR.md folgt dem Code (#657)', () {
    final architecture = File('docs/ARCHITEKTUR.md').readAsStringSync();

    test('die Zeile „Migrationen (…)“ nennt jede Migration von v1 bis AppDatabase.schemaVersion', () {
      final lists = RegExp(r'Migrationen \(([^)]*)\)').allMatches(architecture).toList();
      expect(lists, hasLength(1), reason: 'die Zeile „Migrationen (…)“ kommt genau einmal vor');
      // Nur die Nummern aus dieser Klammer zählen; „v9“ an anderer Stelle des Dokuments belegt nichts.
      final listed = RegExp(r'\bv(\d+)\b').allMatches(lists.single.group(1)!).map((m) => int.parse(m.group(1)!)).toList();
      expect(
        listed,
        [for (var v = 1; v <= AppDatabase.schemaVersion; v++) v],
        reason: 'docs/ARCHITEKTUR.md: Die Migrationsliste ist nicht die lückenlose Folge v1 bis '
            'v${AppDatabase.schemaVersion} (lib/data/db/app_database.dart). Bei einer neuen Migration die Liste nachziehen.',
      );
    });

    test('jede Ablage lib/data/db/sql_*_store.dart steht mit ihrem Klassennamen im Dokument', () {
      final files = Directory('lib/data/db')
          .listSync()
          .whereType<File>()
          .where((f) => RegExp(r'[/\\]sql_\w+_store\.dart$').hasMatch(f.path))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      expect(files, isNotEmpty);
      for (final file in files) {
        final match = RegExp(r'class (Sql\w+Store)\b').firstMatch(file.readAsStringSync());
        expect(match, isNotNull, reason: '${file.path} enthält keine Klasse Sql…Store');
        expect(
          architecture,
          contains(match!.group(1)!),
          reason: 'docs/ARCHITEKTUR.md nennt ${match.group(1)} (${file.path}) nicht',
        );
      }
    });

    test('der Abschnitt „Kontakte und Gruppen“ widerspricht der Sperre ContactFlags.enabled nicht', () {
      // Dart kennt kein \Z: Der Abschnitt reicht bis zur nächsten Überschrift zweiter Ebene oder bis zum Dateiende.
      final sections = RegExp(r'^## Kontakte und Gruppen.*?(?=^## )', multiLine: true, dotAll: true)
          .allMatches('$architecture\n## ')
          .toList();
      expect(sections, hasLength(1), reason: 'der Abschnitt „## Kontakte und Gruppen“ kommt genau einmal vor');
      final section = sections.single.group(0)!;
      expect(section, contains('Grenzen'), reason: 'der Abschnitt ist zu kurz geschnitten');
      expect(
        ContactFlags.enabled,
        isTrue,
        reason: 'Die Sperre ist wieder gesetzt: Abschnitt „Kontakte und Gruppen“ und diesen Test gemeinsam anpassen.',
      );
      expect(section, isNot(contains('ContactFlags.enabled == false')));
      expect(section, isNot(contains('in Entwicklung')));
      expect(section, isNot(contains('liegen als Entwurf')));
      expect(section, contains('freigeschaltet'));
    });
  });

  group('Concept.md stellt unverschlüsselte Angaben nicht als einzige Ausnahme dar (#658)', () {
    final concept = File('Concept.md').readAsStringSync();
    final lines = concept.split('\n');

    test('keine abschließende „exception“-Aussage; die drei Klammern nennen Namen, Avatar-Wahl und Kassenbuch', () {
      expect(
        RegExp(r'\b(only|sole|one) exception\b', caseSensitive: false).allMatches(concept).map((m) => m.group(0)),
        isEmpty,
        reason: 'Concept.md nennt wieder eine einzige Klartext-Ausnahme; unverschlüsselt sind mehrere Angaben '
            '(E-83, SA-14, E-101, E-113)',
      );
      final claims = lines.where((l) => l.contains('E-101') && l.contains('E-111')).toList();
      expect(
        claims,
        hasLength(3),
        reason: 'Erwartet sind die drei Klammer-Stellen (Einleitung, „E2EE by default“, Architektur), je in einer '
            'Zeile. Bei geändertem Umbruch Test und Text gemeinsam anpassen.',
      );
      for (final line in claims) {
        for (final term in <String>['E-83', 'SA-14', 'E-113', 'room and profile names', 'see Security']) {
          expect(line, contains(term), reason: 'Concept.md: „$term“ fehlt in der Zeile');
        }
      }
    });

    test('der Abschnitt Security nennt die Zuordnung eines Kassenbuchs als sichtbare Angabe (E-113)', () {
      for (final anchor in <String>['it sees metadata', 'Eavesdropping on the server']) {
        final hits = lines.where((l) => l.contains(anchor)).toList();
        expect(hits, hasLength(1), reason: 'Anker „$anchor“ kommt in Concept.md genau einmal vor');
        expect(hits.single, contains('E-113'), reason: 'Concept.md: Die Zeile mit „$anchor“ nennt E-113 nicht');
      }
    });

    test('Kontakte und Kassenbuch sind freigeschaltet (Bindung der Aussagen an den Code)', () {
      const hint = 'Die Sperre ist wieder gesetzt: Concept.md und diesen Test gemeinsam anpassen.';
      expect(ContactFlags.enabled, isTrue, reason: hint);
      expect(CashBookFlags.enabled, isTrue, reason: hint);
    });
  });

  test('#655 README nennt Kassenbuch, Avatar-Foto und Terminbearbeitung durch Moderatoren', () {
    // Wie oben (#578): Whitespace normalisieren, Markdown-Sternchen entfernen, ohne Groß-/Kleinschreibung vergleichen.
    final readme = File('README.md')
        .readAsStringSync()
        .replaceAll('*', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase();
    for (final term in <String>[
      if (CashBookFlags.enabled) ...<String>['cash book', 'moderators only', 'receipt', 'not bookkeeping software'],
      if (AvatarPhotoFlags.enabled) ...<String>['your own photo', 'moderators can reset a photo'],
      'moderators can also change shared events',
      'all devices of a family should be updated',
    ]) {
      expect(readme, contains(term.toLowerCase()), reason: 'README.md nennt "$term" nicht');
    }
  });

  test('#655 docs/STORE.md beschreibt den freigeschalteten Stand', () {
    final store = File('docs/STORE.md').readAsStringSync();
    if (ContactFlags.enabled) {
      // Nur Abschnitt 4b: von „## 4b.“ bis zur nächsten Überschrift zweiter Ebene oder bis zum Dateiende.
      final sections = RegExp(r'^## 4b\..*?(?=^## )', multiLine: true, dotAll: true).allMatches('$store\n## ').toList();
      expect(sections, hasLength(1), reason: 'der Abschnitt „## 4b.“ kommt genau einmal vor');
      final section = sections.single.group(0)!;
      expect(section, isNot(contains('ContactFlags.enabled == false')));
      expect(section, isNot(contains('**ausgeschaltet**')));
      expect(section, contains('ContactFlags.enabled == true'));
    }
    if (CashBookFlags.enabled) {
      expect(store, isNot(contains('werden mit dem Release angepasst, nicht vorher')));
    }
  });
}

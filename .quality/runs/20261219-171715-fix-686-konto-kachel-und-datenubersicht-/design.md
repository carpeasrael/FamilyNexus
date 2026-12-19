# Lösungsentwurf: #686 Konto-Kachel und Datenübersicht nennen die volle Matrix-ID „Benutzer-ID“ / “User ID”

## Bezug
Anforderungen v1 (freigegeben 19.12.2026), AC-001 … AC-006; Nachweise DoD-01 … DoD-08 (Prozess- und Doku-Punkte, kein Verhalten).
Grundlage: `requirements.md` v1, `build/qg-input/issue-686.md` (Lösung vom 04.12.2026 mit Neubewertung vom 11.12.2026),
`build/qg-input/auftrag-686.txt` und `fortsetzung-686.txt` (Regeln). Stand `main` @ `766cf3ef`; alle Stellen sind nach Inhalt
verankert, Zeilennummern sind nur Orientierung (A-01).

Die vier Hinweise der Anforderungsprüfung und ihr Platz im Entwurf:

| Hinweis | Entscheidung | Abschnitt |
|---|---|---|
| H1 Konto-Kachel kann außerhalb der Standard-Testfläche liegen | Große Testfläche 900 × 6000, Pixelverhältnis 1; `ensureVisible` auf den Abschnitt als Absicherung (keine Wischgeste); Abschnitt über den `GlassCard`-Vorfahren des Titels; Negativprüfung auf ganz `SettingsScreen` mit `skipOffstage: false` | Komponenten, Testdatei C |
| H2 ID-Zeile im richtigen Berichtsabschnitt prüfen | Abschnittsfilter `_sectionLines`; die Zeile muss im Abschnitt „Matrix-Datenbank (Zwischenspeicher)“ / “Matrix database (cache)” (lokal) bzw. „Konto“ / “Account” (online) stehen | Komponenten, Testdatei B |
| H3 Pfad- und Kurzformverbot gilt nur für den neuen Satz | Der neue Satz in `docs/ENTSCHEIDUNGEN.md` hat keinen `store/`-Pfad und nicht „#709/R2“; der vorhandene Teilsatz mit `store/metadata/**` bleibt stehen und bekommt nur den Zusatz „(seit #709 entfallen)“ | Dokumentationsplan |
| H4 festes Datum | 19.12.2026 (Testplan, Prosa), 2026-12-19 (Codetestplan, Entscheidungen); kein „heute“ | Dokumentationsplan |

## Lösungsansatz
Ursache: Der l10n-Schlüssel `accountUsername` („Benutzername“ / “Username”) beschriftet an vier Stellen zwei verschiedene Dinge. Drei
zeigen die volle ID (`@name:server`), eine den kurzen Namen im Anmeldefeld. Seit #659 heißt die volle ID überall sonst „Benutzer-ID“ /
“user ID”.

Ansatz (wie in der freigegebenen Lösung, keine Erweiterung):
1. Neuer Schlüssel `accountUserId` („Benutzer-ID“ / “User ID”) in beiden ARB-Dateien unmittelbar hinter `accountUsername`;
   `lib/l10n/gen/*` mit `flutter gen-l10n` neu erzeugt.
2. An den drei Stellen mit der vollen ID wird `l.accountUsername` zu `l.accountUserId` (reiner Bezeichnertausch, 3 Zeilen).
   Das Anmeldefeld (`login_parts.dart`) bleibt unberührt.
3. Regressionsschutz in mehreren Schichten, jeweils ohne Fix rot und mit Fix grün: Fundstellen-Wächter (Test 7), Schlüssel- und Werte-Test
   (Test 8), Pflichtliste 18 → 19 (Test 3), Berichtstests (lokal und online) und Konto-Kachel-Test (de und en); dazu der angepasste
   Semantik-Schnappschuss. „Test 3, 7, 8“ meint immer die nummerierten Tests der Gruppe „#659“ in `terminology_test.dart`.
4. Doku nachgezogen (Entscheidungen, Testplan, Code-Testplan).

Test-first (STD-TEST-02): Kein neuer oder geänderter Test nennt den neuen Getter `accountUserId`. Die Tests lesen die ARB-Dateien als
JSON, suchen Quelltext, rufen `DataReport` mit `lookupAppLocalizations` auf oder suchen Texte in der laufenden App. Deshalb
übersetzen sie vor der Implementierung (kein Compilerfehler) und sind an der Assertion rot, nicht an einem fehlenden Getter.

Verworfene Alternativen:
- `accountUsername` umbenennen oder umdeuten: Das Anmeldefeld braucht „Benutzername“ (rund zehn Anmelde- und Kontoanlage-Tests suchen
  `find.widgetWithText(TextField, 'Benutzername')`, der Schnappschuss `expansion_tile_structure.snapshot.txt` enthält ihn); Bruch ohne Nutzen.
- Vorhandenen Schlüssel `contactsMyId` („Meine Benutzer-ID“) wiederverwenden: falscher Wortlaut („Meine …“ als Titel einer Kachel und als
  Berichtspräfix), und er gehört zum Kontaktbereich, der hinter einem Schalter liegt (`contactsEnabled`); Kopplung ohne Not.
- Ein Schlüssel mit Platzhalter für beide Fälle (Name oder ID): zusätzliche Logik für zwei Bezeichnungen, die nie gemischt vorkommen.
- Allgemeiner Wächter, der „Benutzername“ neben einer vollen ID in beliebigen Texten erkennt: nicht sicher automatisch entscheidbar
  (Out of Scope). Stattdessen deckt Test 7 die bekannte Stelle ab; neue Schlüssel bleiben unerkannt, das steht im Kommentar und in der Doku.
- Fundstellen per AST (`package:analyzer`) oder eigener Lint-Regel statt Textsuche: neue Abhängigkeit bzw. Werkzeug für einen
  Zugriff mit Punkt; die Textsuche mit Wortgrenze reicht, ihre Grenzen sind benannt (AC-005).
- Fundstellen je Datei zählen (Menge der Dateien): würde die zwei Treffer in `data_report.dart` verdecken; AC-005 verlangt vier Fundstellen in drei Dateien ohne Fix.
- Konto-Kachel-Test mit `scrollUntilVisible` statt großer Testfläche: siehe Hinweis H1; die Fläche baut den Abschnitt deterministisch (kein Wisch, keine
  Abhängigkeit von Scrollrichtung und Zwischenräumen) und entspricht dem Schnappschusstest, der dieselbe Seite aufbaut. `ensureVisible` (ohne Geste)
  kommt nur als Absicherung dazu, siehe Testdatei C.

## Betroffene Komponenten und Schnittstellen
14 Dateien (DoD-07): 2 ARB, 3 erzeugt, 2 Quelltext, 4 Test (eine neu), 3 Doku. Gestaged wird nur per Pfad, nie `git add -A`.
`login_parts.dart`, `tool/`, Workflows, `pubspec.*`, `.quality/`, `.claude/` und fremde unversionierte Dateien bleiben unberührt.

### l10n (AC-001, DoD-02)
- `lib/l10n/app_de.arb`: neue Zeile direkt hinter `"accountUsername": "Benutzername",`
  `  "accountUserId": "Benutzer-ID",`
- `lib/l10n/app_en.arb`: neue Zeile direkt hinter `"accountUsername": "Username",`
  `  "accountUserId": "User ID",`
- Kein `@accountUserId`-Metadatenblock (wie bei `accountUsername`). Es entsteht der Standard-Dokumentationskommentar „No description provided for @accountUserId.“.
- `lib/l10n/gen/app_localizations.dart`, `app_localizations_de.dart`, `app_localizations_en.dart`: Ausgabe von `flutter gen-l10n` im Projektstamm
  (`l10n.yaml`: Vorlage `app_de.arb`, Ausgabe `lib/l10n/gen`). Erwartete Differenz, nur der neue Schlüssel, jeweils direkt hinter `accountUsername`:
  - abstrakte Klasse: `/// No description provided for @accountUserId.`, `///`, `/// In de, this message translates to:`, `/// **'Benutzer-ID'**`, `String get accountUserId;` und eine Leerzeile (+6 Zeilen);
  - de: `@override`, `String get accountUserId => 'Benutzer-ID';` und eine Leerzeile (+3);
  - en: `@override`, `String get accountUserId => 'User ID';` und eine Leerzeile (+3).
- Neue öffentliche Schnittstelle: `String get accountUserId` an `AppLocalizations` (nur Zugang, kein Breaking Change). `accountUsername` bleibt.
- Weicht die Erzeugung von dieser Differenz ab (andere Kopfzeile, andere Reihenfolge, weitere Schlüssel), wird die Abweichung im Bericht
  genannt und nicht stillschweigend eingecheckt (DoD-02). Nach dem letzten Flutter-Aufruf (Analyse, Tests) wird
  `git status --short lib/l10n/gen` nochmals geprüft, weil `pubspec.yaml` `generate: true` setzt.

### Quelltext (AC-002, AC-003, AC-004)
- `lib/features/settings/widgets/settings_account_parts.dart`, `_AccountSection.build`:
  `ListTile(title: Text(l.accountUserId), subtitle: Text(gateway.userId ?? '–')),`
- `lib/features/settings/data_report.dart`, `DataReport.local`, Zweig `matrix != null`:
  `b.writeln('${l.accountUserId}: ${matrix.userId} (${matrix.deviceId})');`
- `lib/features/settings/data_report.dart`, `DataReport.online`, Kaskade hinter `reportHomeserver`:
  `..writeln('${l.accountUserId}: ${inventory.userId}')`
- Keine Signaturänderung, keine neue Zeile, kein neuer fester Text (der Wächter `l10n_test.dart` „keine festen UI-Texte“ bleibt grün).
  Nicht angefasst: `matrix == null` in `DataReport.local` (Hinweis `reportMatrixUnavailable`, keine ID-Zeile).

### Tests
Alle Pfade relativ zum Projektstamm (wie in den bestehenden Tests). Dieser Abschnitt beschreibt die geschriebenen Tests wörtlich (Stand der
Testdateien im Arbeitsbaum): Testnamen, Hilfsfunktionen, Testdaten und Prüfungen sind die der Dateien. Neue Testtexte und Kommentare enthalten
keines der fünf Muster, die `test/tool/removed_paths_test.dart` sperrt (DoD-03). Lints: `prefer_single_quotes`, `require_trailing_commas`,
`prefer_final_locals`, `avoid_dynamic_calls` (Werte aus `Map<String, dynamic>` nur an `expect` übergeben, nicht aufrufen), `directives_ordering`.
Vier Testdateien werden angefasst (A bis D); ihre Buchstaben sind unabhängig von der Nummerierung der Tests der Gruppe „#659“.

#### Testdatei A: `test/l10n/terminology_test.dart`, Gruppe „#659“ (AC-001, AC-005, AC-006, DoD-03)
Neuer Import (nach den `package:`-Importen, relativ zuletzt): `import '../support/text_norm.dart';` für `posix`.

a) Kommentar zu den Grenzen (DoD-03): Der Aufzählungspunkt der Grenzen des Wächters, der die volle ID „Benutzername“ / “username” betrifft und bisher
   auf das Folge-Issue #686 verwies, lautet jetzt:
   ```
   // - Er erkennt nicht, wenn ein neuer Schlüssel die volle ID „Benutzername“ / “username” nennt: Ob ein Text neben dem
   //   Wort die volle ID zeigt, ist nicht sicher automatisch entscheidbar. Die bekannte Stelle deckt Test 7 ab
   //   (`accountUsername` beschriftet nur das Anmeldefeld, #686); jeder neue Schlüssel mit „Benutzername“ für die volle ID
   //   bleibt unerkannt und gehört in die Durchsicht.
   ```
   Das Wort „Folge-Issue“ steht danach in keiner Testdatei mehr. Die übrigen Aufzählungspunkte bleiben unverändert.

b) Test 3 (AC-006): Name `'3 Positivliste: die 19 Texte mit der Matrix-ID einer Person nennen den Begriff (#686, AC-006)'`;
   `hasLength(18)` → `hasLength(19)`; neuer letzter Eintrag der Liste `keys` (ohne Kommentar an der Zeile): `'accountUserId',` (hinter
   `'contactsGroupInviteWarnFamily',`). Der Kommentar „Titel, kein Satz“ steht am Anfang des Tests, unmittelbar über `const keys = [`:
   ```dart
   // `accountUserId` ist ein Titel, kein Satz: Der Wert ist der Begriff selbst („Benutzer-ID“ / “User ID”), sonst steht
   // in dem Text nichts. Es genügt wie bei den Sätzen, dass der Begriff vorkommt (en ohne Groß-/Kleinschreibung).
   ```
   Die Prüflogik (de enthält „Benutzer-ID“, en klein geschrieben enthält „user id“) bleibt unverändert. Ohne den Schlüssel in den ARB-Dateien
   meldet sie `de:accountUserId` und `en:accountUserId` als fehlend (rot).

c) Test 7 (AC-005), am Ende der Gruppe hinter Test 6 (die Lücke bei 5 bleibt):
   - Name: `'7 #686 AC-005: accountUsername beschriftet nur das Anmeldefeld (Fundstellen, absichtlich streng)'`.
   - Kommentar vor den Bausteinen (in der Gruppe, hinter Test 6): `accountUsername` („Benutzername“ / “Username”) beschriftet das Feld für den kurzen Namen bei
     der Anmeldung; die volle ID (`@name:server`) heißt in der Konto-Kachel und in den Datenübersichten `accountUserId`; Test 1 und 2 sehen das nicht, weil sie nur
     prüfen, was in den ARB-Dateien steht, nicht, wo ein Schlüssel steht. Test 7 ist absichtlich streng: Jede neue Verwendung von `accountUsername` unter
     `lib/` macht ihn rot, auch eine gewollte (etwa der kurze Name bei einer weiteren Anmeldemaske); dann trägt man die Datei bewusst in die Erwartung ein.
     Grenzen: erkannt wird nur der Zugriff mit Punkt (`l.accountUsername`), keine andere Schreibweise; neue Schlüssel mit „Benutzername“ für die volle ID
     bleiben unerkannt (siehe Grenzen des Wächters); gezählt werden Fundstellen im Text, auch in Kommentaren; `lib/l10n/gen/` ist ausgenommen (erzeugt).
   - Bausteine (in der Gruppe, vor dem Test):
     ```dart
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
     ```
     `posix` (aus `../support/text_norm.dart`) ersetzt `\` durch `/`. Die Auswahl der `.dart`-Dateien steht nicht im Helfer, sondern in der Dateiliste des Tests.
   - Ablauf:
     1. Selbstprüfung von `usernameHits` an Zeichenketten, sechs Fälle (Fall 1 ohne `reason`, die übrigen je mit `reason`):
        (1) `usernameHits('lib/a.dart', 'x(l.accountUsername);\ny(l.accountUsername)')` ist `['lib/a.dart:1', 'lib/a.dart:2']` (Treffer und Zeilennummer);
        (2) `'l.accountUserId'` ergibt nichts (`reason`: `.accountUserId` ist keine Fundstelle);
        (3) `'l.accountUsernameHint'` ergibt nichts (der Bezeichner endet an der Wortgrenze);
        (4) Pfad `'lib/l10n/gen/app_localizations_de.dart'` mit `'l.accountUsername'` ergibt nichts (`lib/l10n/gen/` ist ausgenommen);
        (5) Pfad `r'lib\l10n\gen\app_localizations_de.dart'` mit `'l.accountUsername'` ergibt nichts (Pfad mit Rückwärtsschrägstrich);
        (6) Pfad `r'lib\features\a.dart'` mit `'l.accountUsername'` ergibt `['lib/features/a.dart:1']` (Pfad wird mit „/“ geführt).
     2. Dateiliste: `Directory('lib').listSync(recursive: true, followLinks: false).whereType<File>()`, nur Dateien mit `f.path.endsWith('.dart')`.
     3. Schutz gegen ein falsches Arbeitsverzeichnis: `expect(files.length, greaterThan(200), reason: '#686: Quellen unter lib/ nicht gefunden (Arbeitsverzeichnis?)')`
        (gleiche Größenordnung wie `removed_paths_test.dart`).
     4. `hits = [for (final f in files) ...usernameHits(f.path, f.readAsStringSync())]..sort()`: jede Datei einmal gelesen, Einträge `Pfad:Zeile`
        (Zeile wie in `l10n_test.dart`), sortiert als Zeichenketten.
     5. `expect([for (final h in hits) h.substring(0, h.lastIndexOf(':'))], const ['lib/features/onboarding/widgets/login_parts.dart'], reason: …)`:
        Verglichen werden die Pfade der Fundstellen ohne Zeilennummer, mit Wiederholung. Der `reason` nennt die Regel (`.accountUsername` darf nur das Anmeldefeld beschriften),
        die Erwartung (genau eine Fundstelle in `lib/features/onboarding/widgets/login_parts.dart`), den Hinweis, dass die volle ID `.accountUserId` heißt, und
        `Fundstellen (Pfad:Zeile): …` mit allen Treffern.
   - Ohne Fix: vier Fundstellen in drei Dateien (`login_parts.dart`, `data_report.dart` zweimal, `settings_account_parts.dart`), Meldung
     `Expected: ['lib/features/onboarding/widgets/login_parts.dart']` und `Actual:` mit den vier Pfaden (ohne Zeilen; die Zeilen stehen im `reason`).
     Dart druckt Listenelemente in Anführungszeichen; der Bericht zitiert die tatsächliche Zeile.

d) Test 8 (AC-001), hinter Test 7: Name `'8 #686 AC-001: accountUserId steht in beiden ARB-Dateien unmittelbar hinter accountUsername'`.
   Er benutzt den vorhandenen Helfer `arb(name)` und liest nur die ARB-Dateien (kein Getter); der Kommentar im Test sagt das: Ohne den Schlüssel scheitert der Test
   an der Aussage und nicht schon an einer Datei, die nicht übersetzt. Aufbau (wörtlich):
   ```dart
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
   ```
   Die Dart-Map behält die Reihenfolge der Datei (A-03). Zwischen den beiden Schlüsseln steht kein `@`-Eintrag; „unmittelbar“ ist die Position + 1. Ohne den Schlüssel
   scheitert die dritte Prüfung (`values['accountUserId']`: `null` gegen den Sollwert).
   Die Tests 1, 2, 4 und 6 bleiben unverändert grün (A-05: „Benutzer-ID“ und “User ID” sind erlaubt, `(?<!Benutzer-)\bIDs?\b`, `(?<!user )\bIDs?\b`).

#### Testdatei B: `test/features/data_report_event_types_test.dart` (AC-003, AC-004, H2)
Die Datei bleibt bestehen und bekommt keine neuen Imports. Am Ende von `main` kommen zwei Tests dazu, hinter `main` eine private Hilfsfunktion `_sectionLines`.
Bestehende Tests bleiben unverändert (auch der Aufbau im Test zu #261 wird nicht umgebaut; der kleine Aufbau von `LocalInventory` und `OnlineInventory` steht für
den neuen Test einmal eigenständig).

Gemeinsamer Baustein (privat, hinter `main`; `fail` kommt aus `flutter_test`):
```dart
/// Die Zeilen des Abschnitts „== [heading] ==“ eines Berichts bis zur nächsten Überschrift; fehlt der Abschnitt, scheitert
/// der Test. Die ID-Zeile gilt nur im richtigen Abschnitt, nicht „irgendwo im Text“.
List<String> _sectionLines(String report, String heading) {
  final start = report.indexOf('== $heading ==');
  if (start < 0) fail('Abschnitt „$heading“ fehlt im Bericht:\n$report');
  final next = report.indexOf('\n== ', start + 1);
  return (next < 0 ? report.substring(start) : report.substring(start, next)).split('\n');
}
```
Die Zeilen beginnen mit der Überschriftzeile selbst und reichen bis vor die nächste Überschrift `== …` (oder bis zum Ende des Berichts). Jede Zeile ist ein Element der Liste;
`contains` auf der Liste vergleicht deshalb ganze Zeilen.

- AC-003, Name `'#686 AC-003: lokale Datenübersicht nennt die volle Matrix-ID „Benutzer-ID“ / “User ID” (de und en)'`:
  `DataReport.local` mit einem `LocalInventory` (`const`, Orte `/tmp/db/…`, `keyStore: KeyStoreKind.linuxSecretService`, `keys: <LocalKey>[]`, `tables: <LocalTable>[]`)
  und einer `const OnlineInventory` als `matrix` (nicht `null`; `server: 'https://fake.test'`, `userId: '@ida:fake.test'`, `deviceId: 'GERAET'`, `displayName: null`, keine Geräte,
  Schlüsselfelder `false`, `accountDataTypes: <String>[]`, `rooms: <InventoryRoom>[]`). Hilfsfunktion `localReport(locale)` im Test, `now: DateTime(2026, 12, 19)`,
  `version: '1.3.0'`. Prüfungen (je mit `reason`):
  `_sectionLines(de, 'Matrix-Datenbank (Zwischenspeicher)')` enthält die ganze Zeile `'Benutzer-ID: @ida:fake.test (GERAET)'` (`reason: 'de'`);
  `_sectionLines(en, 'Matrix database (cache)')` enthält `'User ID: @ida:fake.test (GERAET)'` (`reason: 'en'`);
  für beide Berichte (`for (final (lang, text) in [('de', de), ('en', en)])`, `reason: lang`) gilt: der ganze Bericht enthält weder `'Benutzername:'` noch `'Username:'`.
- AC-004, Name `'#686 AC-004: Online-Datenübersicht nennt die volle Matrix-ID „Benutzer-ID“ / “User ID” (de und en)'`:
  der vorhandene Helfer `report(locale)` (`DataReport.online`, `userId: '@ida:fake.test'`, `now: DateTime(2026, 11, 1)`, `version: '1.2.1'`);
  `_sectionLines(de, 'Konto')` enthält die ganze Zeile `'Benutzer-ID: @ida:fake.test'` (`reason: 'de'`), `_sectionLines(en, 'Account')` enthält
  `'User ID: @ida:fake.test'` (`reason: 'en'`); dieselbe Negativprüfung (weder `'Benutzername:'` noch `'Username:'` im ganzen Bericht, `reason: lang`).
- Warum Abschnittsfilter statt `contains` auf den ganzen Bericht (H2): Die Zeile muss unter der richtigen Überschrift stehen. Eine Zeile, die an
  falscher Stelle landet, oder ein Text mit gleicher Beschriftung an anderer Stelle würde sonst nicht auffallen. Der Vergleich mit ganzen
  Zeilen schließt Teiltreffer wie `Meine Benutzer-ID: …` aus. Fehlt die Überschrift, scheitert `_sectionLines` mit `fail` und nennt Abschnitt und Bericht.
- Die Fehlermeldungen tragen die Sprache (`reason: 'de'` / `'en'` bzw. `lang`). Zeit fest (`DateTime(2026, 12, 19)` bzw. `DateTime(2026, 11, 1)`), kein Netzwerk, kein Zufall.

#### Testdatei C: neue Datei `test/features/settings_account_label_test.dart` (AC-002, H1)
Zwei getrennte `testWidgets` (de, en); beide benutzen dieselben Hilfsfunktionen in `main`. Namen (wörtlich):
`'#686 AC-002: Konto-Kachel nennt die volle ID „Benutzer-ID“ (de)'` und `'#686 AC-002: Konto-Kachel nennt die volle ID “User ID” (en)'`.
Imports (alphabetisch, `directives_ordering`): `package:family_nexus/app/app.dart`, `package:family_nexus/features/settings/settings_screen.dart`,
`package:family_nexus/ui/widgets/glass.dart` (für `GlassCard`), `package:flutter_test/flutter_test.dart`, `package:material_ui/material_ui.dart`, `../support/test_app.dart`.
Kopfkommentar der Datei (Dokumentationskommentar über `main`): Die Konto-Kachel zeigt die volle Matrix-ID (`@anna:fake.test`) und heißt „Benutzer-ID“ / “User ID”, wie
überall sonst seit #659; „Benutzername“ / “Username” bleibt dem kurzen Namen im Anmeldefeld vorbehalten.

Hilfsfunktionen (in `main`, Namen wörtlich):
```dart
/// Öffnet die Einstellungen (Tooltip und Eintrag des Menüs in der Sprache [lang]) und liefert die Kachel des Abschnitts
/// [heading]. Große Testfläche: Der Abschnitt „Konto“ liegt weit unten und muss gebaut sein; `ensureVisible` holt ihn
/// zusätzlich in den sichtbaren Bereich, falls die Fläche in einer Umgebung nicht reicht.
Future<Finder> openSettings(
  WidgetTester tester, {
  required String lang,
  required String menu,
  required String settings,
  required String heading,
}) async {
  tester.view.physicalSize = const Size(900, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = await buildTestApp(lang: lang);
  await tester.pumpWidget(FamilyNexusApp(services: app.services));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(menu));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, settings));
  await tester.pumpAndSettle();
  final section = find.ancestor(of: find.text(heading), matching: find.byType(GlassCard));
  expect(section, findsOneWidget, reason: 'Abschnitt „$heading“ der Einstellungen');
  await tester.ensureVisible(section);
  await tester.pumpAndSettle();
  return section;
}

/// Der Text eines `Text`-Widgets; für alles andere (auch `null`) `null`.
String? textOf(Widget? w) => switch (w) {
      Text(:final data) => data,
      _ => null,
    };

/// Titel und Untertitel der Kacheln (`ListTile`) im Abschnitt [section] als „Titel | Untertitel“.
List<String> tiles(Finder section) => <String>[
      for (final tile in find.descendant(of: section, matching: find.byType(ListTile)).evaluate().map((e) => e.widget).whereType<ListTile>())
        '${textOf(tile.title)} | ${textOf(tile.subtitle)}',
    ];

void expectNoUsername(String username) {
  expect(
    find.descendant(of: find.byType(SettingsScreen), matching: find.textContaining(username), skipOffstage: false),
    findsNothing,
    reason: '„$username“ ist der kurze Name im Anmeldefeld, nicht die volle ID',
  );
}
```
Die Tests (de; en entsprechend mit `lang: 'en'`, `menu: 'Open menu'`, `settings: 'Settings'`, `heading: 'Account'`, Zeile `'User ID | @anna:fake.test'`, Präfix `'User ID'`, `expectNoUsername('Username')`):
```dart
final section = await openSettings(tester, lang: 'de', menu: 'Menü öffnen', settings: 'Einstellungen', heading: 'Konto');
final rows = tiles(section);
expect(rows.where((r) => r == 'Benutzer-ID | @anna:fake.test'), hasLength(1), reason: '$rows');
expect(rows.where((r) => r.startsWith('Benutzer-ID')), hasLength(1), reason: '$rows');
expectNoUsername('Benutzername');
```
Die Navigation steht in der Datei selbst (Hilfsfunktion `openSettings` mit eigenen Parametern), weil `test/support/nav.dart` (`openSettings(tester)`) nur Deutsch kennt und nicht
angefasst wird (DoD-07); die englische Navigation folgt `settings_recommend_test.dart` (`Open menu`, `Settings`). Das Konto `@anna:fake.test` stammt aus
`buildTestApp(lang: …)` (A-04); kein echtes Konto, keine Geheimnisse.

Festlegung H1 und Wahl der Prüfungen:
- Sichtbarkeit: Testfläche `tester.view.physicalSize = const Size(900, 6000)`, `devicePixelRatio = 1`, `addTearDown(tester.view.reset)`, gesetzt vor `pumpWidget`. Begründung:
  `SettingsScreen` ist ein `ListView` (baut nur Sichtbares und einen Puffer); der Abschnitt „Konto“ ist der zweite Abschnitt hinter „Darstellung“ und liegt auf der
  Standardfläche (800 × 600) außerhalb. Der Schnappschusstest `ap4e_settings_structure_test.dart` baut mit 900 × 6000 die gesamte Seite bis „Version …“ auf; die Konto-Kachel ist
  damit belegt vorhanden. Zusätzlich holt `ensureVisible(section)` (mit `pumpAndSettle`) den Abschnitt in den sichtbaren Bereich. Das ist eine Absicherung für den Fall, dass
  die Fläche in einer Umgebung nicht reicht, und kostet nichts: Es ist keine Wischgeste (keine Abhängigkeit von Scrollrichtung und Pumpen, deshalb weiter kein `scrollUntilVisible`).
  Die Fläche stellt sicher, dass der Abschnitt gebaut ist (`ensureVisible` allein könnte ihn nicht finden), `ensureVisible` stellt die Sichtbarkeit sicher; beides zusammen ist die Wahl.
- Abschnitt: Er wird als `GlassCard`-Vorfahre des ganzen Texts `heading` gefunden (`find.ancestor(of: find.text(heading), matching: find.byType(GlassCard))`); `_Section` baut jeden
  Abschnitt als `GlassCard` mit dem Titel. `findsOneWidget` in `openSettings` hält fest, dass es genau diesen einen Abschnitt gibt; fehlt er, ist der Test rot. So prüft der Test die Kacheln
  des Abschnitts „Konto“ / “Account” und nicht irgendeine Kachel der Seite.
- Kacheln: `tiles` liest jede `ListTile` des Abschnitts als „Titel | Untertitel“ (`textOf` liefert für alles außer `Text` und für fehlende Teile `null`; dann steht „null“ in der Zeile).
  Das ist dieselbe Form wie die Zeile des Schnappschusses (`L=Benutzer-ID | @anna:fake.test`). Genau eine Zeile ist gleich `Benutzer-ID | @anna:fake.test` (Titel und Untertitel in
  derselben Kachel), und genau eine Zeile beginnt mit `Benutzer-ID` (keine zweite, anders untertitelte Kachel); `reason: '$rows'` listet alle Zeilen des Abschnitts.
- Negativprüfung: `expectNoUsername` sucht mit `find.textContaining(username)` und `skipOffstage: false` unter `SettingsScreen` (nicht nur im Abschnitt). Der Begriff „Benutzername“ / “Username”
  darf auf der ganzen Einstellungsseite nicht vorkommen (AC-002), auch nicht in längeren Texten und auch nicht in gebauten Widgets außerhalb des sichtbaren Bereichs. Mit `skipOffstage: false` wird die
  Aussage „kommt nicht vor“ nicht dadurch wahr, dass ein Widget nur außerhalb des Sichtbaren liegt; `textContaining` fängt auch Wortlaute wie `Benutzername: …` und Sätze. Die Negativprüfung steht
  hinter den Positivprüfungen, ein leerer Finder macht den Test also nie grün. Voraussetzung am Stand: Kein Text der Einstellungsseite enthält den Begriff (de: der Schnappschuss
  listet alle Texte der Seite und enthält nach der Änderung kein „Benutzername“ mehr; en: in `app_en.arb` steht „Username“ nur bei `accountUsername`, `errInvalidCredentials`, `reg…` und `err…`, keiner davon gehört zur Einstellungsseite).

#### Testdatei D: `test/features/ap4e_settings_structure_test.dart` (AC-002, Schnappschuss)
In `_expectedSettings` wird genau eine Zeile geändert: `'L=Benutzername | @anna:fake.test'` → `'L=Benutzer-ID | @anna:fake.test'`. Es wird kein Kommentar ergänzt:
DoD-01 erlaubt in dieser Datei nur die Änderung der Erwartung. Alle anderen Zeilen und die Datei im Übrigen bleiben unverändert.
Der Test prüft zusätzlich die Semantik (Titel und Untertitel in einer Zeile) und bleibt sonst unverändert (nichts abgeschwächt).

#### Unverändert grün (DoD-01)
`ap4e_login_structure_test.dart`, `account_create_structure_test.dart`, `expansion_tile_structure_test.dart` (Schnappschuss unverändert; „Benutzername“ nur an
Anmelde- und Kontoanlagefeldern), `data_report_*_test.dart`, `sql_data_inventory_test.dart` (baut den Bericht mit `matrix: null`), `l10n_test.dart`
(de und en haben gleiche Schlüssel; „keine festen UI-Texte im Code“), Tests 1, 2, 4 und 6 der Gruppe „#659“, `test/tool/removed_paths_test.dart` und
`removed_paths_state_test.dart`.

## Datenfluss und Vertrauensgrenzen
- Datenfluss Anzeige: `gateway.userId` (Matrix-Anmeldung, schon vorhanden) → `Text(subtitle)` der Konto-Kachel; `OnlineInventory.userId` →
  `DataReport.local` bzw. `DataReport.online` → Textbericht (Anzeige und Kopieren in die Zwischenablage). Neu ist ausschließlich die Beschriftung
  davor; Wert, Reihenfolge und Zusatz `(deviceId)` bleiben.
- Eingaben: keine neuen. Validierung (Schema): entfällt, weil nichts Externes eingelesen wird. Die Beschriftung ist eine zur Übersetzungszeit
  feste Zeichenkette aus ARB (de und en; fehlt der Getter, scheitert die Übersetzung zur Bauzeit, nicht erst zur Laufzeit).
- Vertrauensgrenzen: keine neue. Dieselbe ID erscheint an denselben Stellen wie vorher (Kachel, Datenübersicht; Verhalten der Zwischenablage unverändert).
  Keine neue Datenklasse, kein neues Netzwerk, keine neue Autorisierung (Zugriff auf die Kachel und die Übersicht wie bisher nur für die angemeldete Person).
- Ausgabekodierung: Flutter-`Text` und Klartextbericht; keine HTML-, SQL- oder Shell-Ausgabe.
- Geheimnisse: keine. Die Tests nutzen die Fake-Konten `@anna:fake.test` und `@ida:fake.test`, Geräte-ID `GERAET`; Test 7 liest nur Quelltext im Projekt.

## Algorithmen, Datenmengen und Ressourcen
- Produktionscode: O(1), eine andere Konstante je Aufruf; keine zusätzliche Allokation, keine Nebenläufigkeit, kein Limit nötig.
- Test 7 (Fundstellen), Datenmenge rund 330 `.dart`-Dateien unter `lib/` (je höchstens 1000 Zeilen, `check_lib_size`): ein Durchlauf, je Datei
  genau ein synchroner Lesevorgang (`readAsStringSync`) und eine Regex-Suche mit festem Präfix (`.accountUsername`): O(S) in der Gesamtgröße S
  der Dateien (einige MB), kein verschachtelter Durchlauf. Die Zeilennummer wird nur je Treffer bestimmt (O(Datei) bei höchstens vier Treffern).
  Speicher: ein Dateitext zur Zeit plus eine kurze Trefferliste (höchstens vier Einträge). `listSync(recursive: true)` legt rund 340 Einträge an.
  Erwartete Laufzeit unter 1 s auf dem Mac (NFR: unter 5 s; Vergleich: `removed_paths_test.dart` liest über 200 Dateien, `l10n_test.dart` scannt dieselben
  Dateien mit aufwendigerer Regex). Das Limit der Testumgebung (30 s je Test) reicht ohne eigenen Timeout. Kein Lasttest nötig (kein Performance-Budget, STD-TEST-07 entfällt).
- Test 8: zwei ARB-Dateien (je einige tausend Zeilen) einmal JSON-dekodiert (O(n)); `keys.toList()` und `indexOf` O(k) mit k ≈ 2000 Schlüsseln, einmalig.
- Test 3: 19 Schlüssel, zwei bereits dekodierte Maps; Komplexität unverändert.
- Berichtstests: je Bericht ein Aufbau mit 0 bis 1 Raum; `_sectionLines` ist O(Länge des Berichts) (zwei `indexOf`, ein `split`).
- Konto-Kachel-Tests: je ein Aufbau der App wie in den Nachbartests (ein bis wenige Sekunden); keine echte Zeit, kein Netzwerk (FakeMatrixServer aus `buildTestApp`).
  `tiles` liest die fünf Kacheln des Abschnitts „Konto“; `expectNoUsername` durchläuft den Widgetbaum unter `SettingsScreen` einmal je Test (einige hundert Knoten, auch
  nicht sichtbare), `ensureVisible` einmal.
- Ganze Suite: 13 bis 15 Minuten, im Hintergrund abgekoppelt, einmal durch den Implementierer. Die Prüfer führen nur die genannten Testdateien aus.

## Fehlerbehandlung
- Produktion: Es gibt keinen neuen Fehlerpfad. `gateway.userId == null` zeigt weiter „–“ (unverändert). Ein fehlender Schlüssel ist ein
  Übersetzungsfehler zur Bauzeit (`flutter analyze`), nie ein Laufzeitfehler; nach außen keine Interna.
- Tests schlagen geschlossen fehl (fail-closed): Ein falsches Arbeitsverzeichnis lässt `Directory('lib').listSync` mit `PathNotFoundException`
  scheitern, dazu der Zählschutz (mehr als 200 Dateien); eine fehlende Berichtsüberschrift scheitert in `_sectionLines` mit `fail` und Meldung samt Bericht; fehlt in den
  Konto-Kachel-Tests der Abschnitt, scheitert `openSettings` an `findsOneWidget`; fehlt die Kachel, scheitern die Prüfungen auf die Zeile `Benutzer-ID | @anna:fake.test`
  (Anzahl 0 statt 1, die Meldung nennt alle Zeilen des Abschnitts). Die Negativprüfung (`findsNothing`) steht hinter den Positivprüfungen und prüft auch nicht sichtbare Widgets
  (`skipOffstage: false`); der Test wird nie grün durch Nichtfinden.
- Meldungen nennen Erwartung und Fundstelle (Test 7: Regel, erwartete Datei, `Pfad:Zeile` jeder Fundstelle; Berichtstests: Sprache und Abschnitt; Konto-Kachel: Zeilen des Abschnitts
  bzw. der verbotene Begriff). Keine Geheimnisse und keine personenbezogenen Daten in Meldungen (Fake-Konten).
- `flutter gen-l10n` weicht ab oder scheitert: Abweichung im Bericht benennen, nichts stillschweigend einchecken (DoD-02); Stand der erzeugten
  Dateien nach dem letzten Flutter-Aufruf nochmals prüfen.
- Kein Logging, keine Telemetrie.

## Abhängigkeiten
Keine. Keine Änderung an `pubspec.yaml` und `pubspec.lock`. Genutzt werden nur vorhandene Bausteine: `dart:io`, `dart:convert`,
`flutter_test`, `material_ui`, `lib/ui/widgets/glass.dart` (`GlassCard`), `test/support/text_norm.dart` (`posix`), `test/support/test_app.dart` (`buildTestApp`).

## Abbildung AC → Umsetzung
| AC | Komponente/Funktion | Testart |
|---|---|---|
| AC-001 | `lib/l10n/app_de.arb`, `app_en.arb` (Schlüssel `accountUserId` hinter `accountUsername`); `lib/l10n/gen/*` erzeugt; Test 8 in `test/l10n/terminology_test.dart` | Unit (liest nur die ARB-Dateien; Wert, Position, `accountUsername` unverändert) |
| AC-002 | `_AccountSection.build` in `lib/features/settings/widgets/settings_account_parts.dart` (`l.accountUserId`); neue Datei `test/features/settings_account_label_test.dart` (de, en); Zeile in `test/features/ap4e_settings_structure_test.dart` | Widget (große Testfläche mit `ensureVisible`, Abschnitt über `GlassCard`, Kacheln „Titel \| Untertitel“, Negativprüfung auf `SettingsScreen`) und Semantik-Schnappschuss |
| AC-003 | `DataReport.local` in `lib/features/settings/data_report.dart` (`l.accountUserId`); Test in `test/features/data_report_event_types_test.dart` (Abschnitt „Matrix-Datenbank (Zwischenspeicher)“ / “Matrix database (cache)”) | Unit (Berichtstext, de und en, Positiv- und Negativprüfung) |
| AC-004 | `DataReport.online` in `lib/features/settings/data_report.dart` (`l.accountUserId`); Test in `test/features/data_report_event_types_test.dart` (Abschnitt „Konto“ / “Account”) | Unit (Berichtstext, de und en, Positiv- und Negativprüfung) |
| AC-005 | Test 7 in `test/l10n/terminology_test.dart` (Fundstellen von `.accountUsername` unter `lib/` ohne `lib/l10n/gen/`; Selbstprüfung von `usernameHits`) | Unit (Quelltextprüfung; Negativ-, Grenzfälle) |
| AC-006 | Test 3 in `test/l10n/terminology_test.dart` (19 Schlüssel, `accountUserId` zuletzt; Kommentar „Titel, kein Satz“ am Anfang des Tests über der Liste) | Unit (Positivliste) |

Nachweise (DoD, kein AC):

| DoD | Umsetzung |
|---|---|
| DoD-01 | Gegenproben 1 und 2, `flutter analyze`, ganze Suite; siehe Abschnitt „Gegenproben“ unten |
| DoD-02 | `flutter gen-l10n`, Diff der drei erzeugten Dateien auf den neuen Schlüssel prüfen (+6, +3, +3 Zeilen) |
| DoD-03 | Kommentar in `terminology_test.dart` (Testdatei A, Teil a); `removed_paths_test.dart` bleibt grün |
| DoD-04 | `docs/ENTSCHEIDUNGEN.md`, Nachtrag Begriffe zu #659 (Dokumentationsplan) |
| DoD-05 | `User E2E Test/Testplan_FamilyNexus.md` (Dokumentationsplan) |
| DoD-06 | `User E2E Test/Codetestplan_Offene_Issues.md` (Dokumentationsplan) |
| DoD-07 | Nur die 14 Dateien; vor dem Staging `git status --short` gegen diese Liste abgleichen; Staging je Pfad |
| DoD-08 | nicht in diesem Run (PR-Text macht die normale Sitzung); der Bericht nennt die Punkte |

### Gegenproben (DoD-01)
Befehle im Arbeitsbaum `/private/tmp/claude-501/s/350656989987/scratchpad/wt686`. Die vier Testdateien:
`T = test/l10n/terminology_test.dart test/features/settings_account_label_test.dart test/features/data_report_event_types_test.dart test/features/ap4e_settings_structure_test.dart`.
Kein `git stash` (der Stash-Stapel ist geteilt); gesichert wird mit `cp` in einen Ordner außerhalb des Repositorys (`BAK=$(mktemp -d)`), zurückgespielt wird mit `cp`
und mit `cmp` belegt.

0. Rot vor der Implementierung (test-first, STD-TEST-02): Nach dem Schreiben der Tests, vor jeder Änderung an ARB, `gen` und Quelltext:
   `flutter test --no-pub $T`. Erwartet genau 8 rote Testfälle, jeweils an der Assertion (kein Übersetzungsfehler): Test 3, Test 7, Test 8, beide Konto-Kachel-Tests, die zwei
   neuen Berichtstests (AC-003, AC-004) und der Schnappschuss; grün bleiben Tests 1, 2, 4, 6 und die bestehenden Berichtstests.
1. Gegenprobe 1 (nur Code zurück; Schlüssel, ARB und `gen` bleiben): Sichern und ersetzen:
   `cp lib/features/settings/data_report.dart lib/features/settings/widgets/settings_account_parts.dart "$BAK"`,
   `sed -i '' 's/l\.accountUserId/l.accountUsername/g' lib/features/settings/data_report.dart lib/features/settings/widgets/settings_account_parts.dart`,
   `flutter test --no-pub $T`. Erwartet genau 6 rote Testfälle (1 + 2 + 1 + 1 + 1): Test 7 (vier Fundstellen in drei Dateien, Meldung `Expected: ['lib/features/onboarding/widgets/login_parts.dart']`),
   beide Konto-Kachel-Tests, der Berichtstest zu AC-003, der Berichtstest zu AC-004 und der Schnappschuss; grün bleiben Test 8 (AC-001), Test 3 (AC-006), Tests 1, 2, 4, 6.
   Zurückspielen und belegen: `cp "$BAK/data_report.dart" lib/features/settings/data_report.dart`, `cp "$BAK/settings_account_parts.dart" lib/features/settings/widgets/settings_account_parts.dart`,
   `cmp` je Datei; danach `flutter test --no-pub $T` grün („All tests passed!“).
2. Gegenprobe 2 (`accountUserId` nur aus beiden ARB-Dateien entfernt, erzeugte Dateien unverändert): `cp lib/l10n/app_de.arb lib/l10n/app_en.arb "$BAK"`,
   `sed -i '' '/^  "accountUserId":/d' lib/l10n/app_de.arb lib/l10n/app_en.arb`, `flutter test --no-pub test/l10n/terminology_test.dart`.
   Erwartet genau 2 rote Testfälle: Test 8 (AC-001) und Test 3 (AC-006); alle anderen der Datei grün (auch Test 7: Er sucht `.accountUsername` im Quelltext und liest die ARB-Dateien nicht).
   Die Datei kompiliert unabhängig vom
   Getter, deshalb zählt der Lauf auch dann, falls das Flutter-Werkzeug die erzeugten Dateien neu schriebe (`pubspec.yaml`: `generate: true`).
   Vorher und nachher `git status --short lib/l10n/gen` und `git diff --stat -- lib/l10n/gen`: die erzeugten Dateien sind unverändert.
   Zurückspielen mit `cp` und `cmp`; danach grün.
3. Ergebniszeilen je Lauf (die letzte Zeile des Laufs, z. B. `00:12 +34 -6: Some tests failed.`) und die Meldung von Test 7 stehen im Bericht.
4. Pflichtläufe: `flutter analyze` (ohne Befunde); danach, nach den Doku-Änderungen, `flutter test --no-pub test/docs test/tool test/l10n test/store test/architecture_contacts_test.dart`
   (die Doku-Tests lesen die geänderten Dateien); zuletzt die ganze Suite `flutter test` einmal (abgekoppelt, per Monitor warten); `git status --short lib/l10n/gen` nochmals.
5. Testzahl vorher und nachher: nachher aus der Summenzeile der ganzen Suite; vorher = nachher − 6 neue Testfälle (Test 7, Test 8, zwei Konto-Kachel-Tests,
   zwei Berichtstests); Test 3 und der Schnappschuss sind geändert, nicht neu. Der Bericht sagt, dass „vorher“ berechnet und nicht gemessen ist.

## Dokumentationsplan
Dartdoc/TSDoc: keine neue öffentliche Dart-Schnittstelle außer dem erzeugten Getter. Kommentare in den Tests erklären das Warum (Strenge und Grenzen von
Test 7; „Titel, kein Satz“ am Anfang von Test 3; Abschnittsfilter `_sectionLines`; große Testfläche und `ensureVisible` in `openSettings`; Test 8 liest nur die ARB-Dateien).
In `ap4e_settings_structure_test.dart` kommt kein Kommentar dazu (nur die Erwartung ändert sich, DoD-01). Kein README, kein CHANGELOG (das Projekt führt keinen), kein ADR, kein neuer
E-Eintrag (Nachtrag zu #659). Commit später als `fix(l10n): …` (macht die normale Sitzung). Alle Anker nach Inhalt; vor dem Schreiben mit `grep` prüfen,
dass die nächste freie Planversion 1.68 und P-113 und die Zeile `| #686` noch nicht belegt sind (sonst die nächste freie, DoD-05).

### `docs/ENTSCHEIDUNGEN.md`, Nachtrag Begriffe zu #659 (DoD-04; Anker: die Zeilen „Wächter“ und „Bekannte offene Abweichung (Folge-Issue #686)“)
Zeile „Wächter“ (am Stand Z. 663), drei Änderungen im vorhandenen Text, alles andere bleibt:
1. „verlangt den Begriff in den 18 Texten“ → „verlangt den Begriff in den 19 Texten“.
2. Hinter „prüft Beschreibungen und Release Notes unter `store/metadata/**`“ wird „ (seit #709 entfallen)“ eingefügt. Der Teilsatz selbst bleibt (H3: das Pfadverbot gilt nur für den neuen Satz).
3. Der Teilsatz „er erkennt nicht, wenn ein Text die volle ID „Benutzername“ nennt;“ wird zu: „die bekannte Stelle, an der ein Text die volle ID „Benutzername“ nannte
   (`accountUsername`), deckt seit #686 der Fundstellen-Test 7 ab; neue Schlüssel mit „Benutzername“ für die volle ID erkennt der Wächter weiter nicht;“.

Zeile „Bekannte offene Abweichung (Folge-Issue #686)“ (am Stand Z. 664) wird ersetzt durch (neuer Text, ohne `store/`-Pfad und ohne die Kurzform „#709/R2“; keine Freigabemarke):
> - **Erledigt mit #686 (2026-12-19):** Konto-Kachel (Einstellungen → Konto) und Datenübersicht (lokal und online) beschriften die **volle** ID mit `accountUserId` („Benutzer-ID“ / “User ID”), wie überall sonst; „Benutzername“ / “Username” (`accountUsername`) steht nur noch für den kurzen Namen bei Anmeldung und Kontoanlage. Bis #686 stand dort „Benutzername: @anna:server“, im Kontaktbereich „Meine Benutzer-ID: @anna:server“; der Schlüssel wurde nicht umbenannt, weil das Anmeldefeld „Benutzername“ braucht. Die Datenschutzerklärung (letzter versionierter Stand ‚2. Dezember 2026‘, seit der Entscheidung des Herausgebers vom 11.12.2026 (#636, R2) nur lokal beim Herausgeber, nach außen maßgeblich die veröffentlichte Erklärung) weicht in de und en weiter ab (de ‚Kennungen anderer Konten‘, en ‚contact IDs of other accounts‘); angeglichen wird sie mit dem nächsten Stand, verfolgt in #636 (übergeben und für die lokale Änderungsliste vorgesehen). Ob die veröffentlichte Erklärung dieselbe Abweichung hat, ist nicht geprüft.

Unverändert: E-83 (Absatz zur Store-Datenschutzerklärung), E-116, die Zeilen „Historie, nicht nachgezogen“ und „E-83“, die Überschrift des Nachtrags. Keine neue Freigabemarke
(`MARKE:`); die Tests `removed_paths_state_test.dart` (E-116 genau einmal ohne Marke) und `architecture_contacts_test.dart` (Freigabemarken) bleiben grün.

### `User E2E Test/Testplan_FamilyNexus.md` (DoD-05; Anker nach Inhalt)
- Kopf (Zeile 3): „**Planversion: 1.67** (12.12.2026)“ → „**Planversion: 1.68** (19.12.2026)“; der Rest der Zeile bleibt. (`testplan_1_56_test.dart` verlangt `**Planversion: 1.<56 bis 99>**`.)
- B-22 („Version und Konto“, Zeile 164): am Zeilenende „…, „Benutzername“ = `@fnt-MMTT-n1:matrix.chaostribunal.de` | | B-22a-G1, B-22b-G1 | |“ wird zu
  „…, „Benutzer-ID“ = `@fnt-MMTT-n1:matrix.chaostribunal.de` (Builds bis einschließlich 1.3.0 (34) zeigen hier „Benutzername“ (#686) → Warnzeichen)“, gefolgt von
  „ | | B-22a-G1, B-22b-G1 | |“. Der Hinweis folgt der Form der vorhandenen Hinweise dieser Zeile (Klammer mit „Builds bis einschließlich … zeigen hier … (#NNN) → “ und demselben
  Warnzeichen U+26A0 U+FE0F wie beim Hinweis zu 1.2.2 (23)). „(34)“ statt „(32)“ nach Q-03 (`pubspec.yaml` steht auf `1.3.0+34`; die Builds 33 und 34 enthalten den Fix nicht).
  Sonst bleibt die Zeile unverändert; B-21 bleibt.
- Abdeckungsmatrix, Zeile „Konto“ (Zeile 501): „Server und Benutzername, Konto löschen (…) (#12)“ → „Server und Benutzer-ID, Konto löschen (…) (#12)“; die Spalte der Schritte bleibt.
- Anhang E: neue Zeile hinter P-112 (Zeile 734, vor der Leerzeile):
  > | P-113 | B-22, Abdeckungsmatrix (Zeile „Konto“) | Der Plan erwartete in Einstellungen → Konto die volle Matrix-ID unter „Benutzername“; die App nennt sie seit #686 „Benutzer-ID“ („User ID“), „Benutzername“ bleibt für den kurzen Namen bei Anmeldung und Kontoanlage (Nachtrag Begriffe zu #659 in `docs/ENTSCHEIDUNGEN.md`) | B-22 erwartet „Benutzer-ID“ = `@fnt-MMTT-n1:matrix.chaostribunal.de` und kennzeichnet Builds bis einschließlich 1.3.0 (34) mit dem Hinweis auf #686; Abdeckungszeile „Konto“: „Server und Benutzer-ID“. Erledigt die in P-110 genannte Abweichung (Folge-Issue #686); P-110 bleibt unverändert (Verlauf). Unverändert: B-21 und die Schritte mit dem Feld „Benutzername“ bei Anmeldung und Kontoanlage |
- Versionstabelle: neue Zeile hinter 1.67 (Zeile 925, vor der Leerzeile):
  > | 1.68 | 19.12.2026 | Basis `main` @ `766cf3ef` + #686 | Benutzer-ID statt „Benutzername“ in Einstellungen → Konto (#686, Nachtrag Begriffe zu #659, P-113): B-22 (Builds bis einschließlich 1.3.0 (34) zeigen „Benutzername“) und Abdeckungsmatrix (Zeile „Konto“) |
- Unverändert: P-110 (Verlauf), alle übrigen Zeilen mit „Benutzername“ (Anmeldung, Kontoanlage).

### `User E2E Test/Codetestplan_Offene_Issues.md` (DoD-06)
- Zeile „Stand“ (Zeile 3): Beginn „Stand: 2026-12-13 (Eintrag #715), 2026-12-12 (Einträge #709, #744), …“ → „Stand: 2026-12-19 (Eintrag #686), 2026-12-13 (Eintrag #715), 2026-12-12 (Einträge #709, #744), …“;
  alle bisherigen Angaben bleiben (`storage_format_docs_test.dart` verlangt in dieser Zeile „2026-12-13“ und „#715“ und genau eine Zeile `| #715`).
- Gruppe A: genau eine neue Zeile hinter der Zeile #715 (Zeile 77), Beginn „| #686“, vier Spalten:
  > | #686 Konto-Kachel und Datenübersicht beschriften die volle Matrix-ID „Benutzer-ID“ / “User ID” statt „Benutzername“ (Nachtrag zu #659) | `test/l10n/terminology_test.dart`, Gruppe „#659“: Test 7 (Fundstellen von `.accountUsername` unter `lib/` ohne `lib/l10n/gen/`: genau eine, `login_parts.dart`; absichtlich streng), Test 8 (Schlüssel `accountUserId`: Wert, Position unmittelbar hinter `accountUsername`, `accountUsername` unverändert), Test 3 (Pflichtliste 18 → 19); `test/features/data_report_event_types_test.dart` (lokaler Bericht im Abschnitt „Matrix-Datenbank (Zwischenspeicher)“ / “Matrix database (cache)”, Online-Bericht im Abschnitt „Konto“ / “Account”, je de und en); `test/features/settings_account_label_test.dart` (Konto-Kachel de und en); `test/features/ap4e_settings_structure_test.dart` (Schnappschuss mit `L=Benutzer-ID | @anna:fake.test`). Rot ohne Fix (Gegenprobe 1: die drei Stellen zurück auf `accountUsername`: Test 7, Konto-Kachel, beide Berichtstests und Schnappschuss rot; Gegenprobe 2: Schlüssel aus den ARB-Dateien entfernt: Test 8 und Test 3 rot), grün mit Fix; Belege im PR zu #686 | Grenze: Der Wächter erkennt nur den Zugriff `.accountUsername`; neue Schlüssel mit „Benutzername“ für die volle ID bleiben unerkannt (Kommentar in `terminology_test.dart`, Nachtrag Begriffe zu #659 in `docs/ENTSCHEIDUNGEN.md`). Nicht per Test belegt: die mit `flutter gen-l10n` erzeugten Dateien unter `lib/l10n/gen/` (veraltete erzeugte Dateien fängt kein Test) und die Anzeige auf dem Gerät. Pflichtteil `flutter analyze`, `flutter test`; kein Matrix-Ablauf, daher kein `tool/e2e.sh` | Testplan B-22 (Konto: „Benutzer-ID“ = volle ID) im Release-E2E je Plattform |
- Die Zeile #659 (Verlauf) bleibt unverändert.

## Risiken
| Risiko | Gegenmaßnahme |
|---|---|
| `flutter gen-l10n` (3.50.1) erzeugt mehr als den neuen Schlüssel (z. B. andere Kopfzeile) | Differenz je Datei prüfen (+6, +3, +3), Abweichung im Bericht nennen, nicht still einchecken (DoD-02); `git status --short lib/l10n/gen` nach dem letzten Flutter-Aufruf |
| Veraltete erzeugte Dateien fängt kein Test | Prüfung per Diff und die Tests zu AC-002 bis AC-004 (sie laufen über den erzeugten Getter) |
| Test 7 zu streng oder zu lasch | Streng ist gewollt (Name und Kommentar sagen es). Selbstprüfung von `usernameHits` (Wortgrenze, `.accountUserId`, Ausnahme `lib/l10n/gen/`, Pfade mit `\` und `/`); Grenzen im Kommentar: nur der Zugriff mit Punkt, neue Schlüssel unerkannt; ein Treffer in einem Kommentar zählt mit |
| Folgeaufträge der Kette (#685, #727 bis #729, #604) ändern dieselben Dateien | Anker nach Inhalt; gemeinsam berührt sind ARB und `gen` (kein gemeinsamer Schlüssel: nach dem Stapeln `flutter gen-l10n` neu), `data_report.dart` (andere Stelle) und die Doku-Dateien (Planversion und P-Nummer erst am Stand der Umsetzung vergeben, sonst nächste freie) |
| Konto-Kachel-Test hängt von der Seitenhöhe ab | 900 × 6000 wie der Schnappschusstest, dazu `ensureVisible` auf den Abschnitt; Abschnitt über den `GlassCard` des Titels (`findsOneWidget`); geprüft werden Titel und Untertitel derselben Kachel als Zeile „Titel \| Untertitel“; fehlt Abschnitt oder Kachel, ist der Test rot |
| Negativprüfung der Konto-Kachel-Tests (`textContaining`, `skipOffstage: false`, ganze Einstellungsseite) schlägt bei einem künftigen Text mit „Benutzername“ / “Username” auf der Einstellungsseite an | Gewollt streng (AC-002: der Begriff kommt auf dem Einstellungsbildschirm nicht vor). Am Stand enthält kein Text der Seite den Begriff (Schnappschuss für de, Suche in `app_en.arb` für en). Ein künftiger Treffer ist zu prüfen und die Erwartung bewusst zu ändern (wie bei Test 7) |
| Abschnittsüberschriften im Berichtstest sind Literale | Absichtlich (AC-003 und AC-004 nennen die Abschnitte wörtlich); wer eine Überschrift umbenennt, ändert den Test bewusst. Ganze-Zeilen-Vergleich schließt Teiltreffer aus |
| Bericht-Test dupliziert den kleinen Inventaraufbau aus dem Test zu #261 | Bewusst: bestehende Tests werden nicht umgebaut (DoD-01: nur die genannten Änderungen an bestehenden Tests) |
| B-22-Hinweis „bis einschließlich 1.3.0 (34)“ veraltet, falls vor dem Merge ein weiterer Build ohne Fix entsteht | Beim Schreiben der Doku `pubspec.yaml` und Sprintplan prüfen; die Festlegung gilt laut Q-03 für den Stand der Umsetzung |
| Gegenprobe hinterlässt Reste im Arbeitsbaum | Sicherung per `cp` außerhalb des Repositorys, `cmp` nach dem Zurückspielen, `git diff --stat` vor und nach |
| Neue Testtexte treffen die Sperre von `removed_paths_test.dart` | Keine Pfade zu den entfernten Ordnern in Testtexten; nach den Änderungen `flutter test --no-pub test/tool` |
| Die Datenschutzerklärung nennt weiter „Kennungen anderer Konten“ / “contact IDs of other accounts” | Out of Scope; im Nachtrag in `docs/ENTSCHEIDUNGEN.md` benannt, bei #636 übergeben; ob die veröffentlichte Erklärung gleich abweicht, ist nicht geprüft |
| Veraltete Screenshots und Store-Bilder mit „Benutzername“ in der Konto-Kachel | Out of Scope (liegen lokal beim Herausgeber) |

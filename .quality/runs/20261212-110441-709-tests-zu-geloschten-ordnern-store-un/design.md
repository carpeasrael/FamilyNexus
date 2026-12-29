# Lösungsentwurf: #709 Tests zu entfernten Ordnern der Store-Texte und Exportunterlagen entfernen, Wächter und `.gitignore`

## Bezug

Anforderungen v1 (`requirements.md`, reqLock `1d93caa1…`), AC-001 … AC-040. Grundlage: Issue #709, Lösung Fassung 5 (11.12.2026), die Fassung 4 (10.12.2026) ergänzt; Fassung 4 gilt, soweit Fassung 5 sie nicht ersetzt (Abschnitt „Ebenfalls geändert“ Nr. 1 bis 5). Die „Hinweise der Prüfer für die Umsetzung“ zu Fassung 3 und zu Fassung 5 gelten. Entscheidungen Q-01 (AC-ID am Ende neuer Testnamen) und Q-02 (Vermerk in Codetestplan Zeile 37) sind eingearbeitet.

Vorgaben des Herausgebers für diesen Lauf (gehen dem Issue vor):
- `Sprint/sprint_1.3.md` wird nicht geändert. Alle Sprintplan-Änderungen aus Fassung 4, 2.6 und Fassung 5, 2.6 und „Weitere Stellen“ entfallen.
- `.gitignore` bekommt genau den Abschnitt aus Fassung 5, 2.5 mit den Zeilen `/store/` und `/docs/export-compliance/` (G1).

Diese Fassung des Entwurfs übernimmt den Wortlaut des Issues für E-116 (Fassung 4, 2.6; Fassung 5, 2.6 und „Ebenfalls geändert“ Nr. 1 und 2), den `.gitignore`-Abschnitt (Fassung 5, 2.5), den Wächter (Fassung 4 und 5, jeweils 2.4), die Doku-Stellen (2.6) und die Belege (Abschnitt 3 beider Fassungen). Sie beschreibt den Wächter so, wie ihn der Test-Agent dieses Laufs test-first angelegt hat: zwei Kerntests (AC-001, AC-002) und zwei Selbstprüfungen (AC-003, AC-005) sowie einen Kommentarblock zur Rückverfolgbarkeit. Widersprüche zwischen Issue, Teststand und `requirements.md` stehen unter „Offene Punkte“; der Entwurf löst sie nicht auf.

Repository-Stand: Branch `fix/709-tests-geloeschte-ordner` = `main` @ `3016bd43`. Zeilenangaben „heute Zeile N“ beziehen sich auf diesen Commit (`git show 3016bd43:<pfad>`), nicht auf den Arbeitsbaum, der die Teständerungen des Test-Agenten schon enthält. Sie sind zusätzlich über den Inhalt verankert (zitierter Text, Testname). Die Implementierung sucht immer nach dem Inhalt, nicht nach der Nummer.

Schreibweise in diesem Entwurf: „die fünf Präfixe“ = `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`. „Die zwei Zeilen“ = `/store/` und `/docs/export-compliance/`. „Wächter-Test 1 bis 4“ (T1 bis T4) = die vier Tests in `test/tool/removed_paths_test.dart` in Quelltextreihenfolge.

## Lösungsansatz

Kurzfassung:
1. Ein neuer Dart-Test `test/tool/removed_paths_test.dart` (Wächter) entsteht zuerst. Er hat vier Tests: die Kerntests T1 (Testquellen ohne die fünf Präfixe, AC-001) und T2 (die zwei `.gitignore`-Zeilen, AC-002) sowie die Selbstprüfungen T3 (Quelltext des Wächters ohne die Muster als Literal, AC-003) und T4 (Grenzfälle der Trefferlogik an Zeichenketten im Speicher, AC-005). Auf `3016bd43` mit nur dieser Datei sind T1 und T2 rot, T3 und T4 grün (AC-004).
2. Danach werden 8 Testdateien gelöscht, 10 gekürzt, 2 Kommentarstellen angepasst.
3. Die Zusicherungen, die keine entfernte Datei lesen, bekommen Ersatztests: `notifications_claim_test.dart` (neu), je ein Test in `wording_test.dart`, `privacy_summary_claims_test.dart`, `terminology_test.dart` und `play_screenshots_test.dart`.
4. `.gitignore` bekommt den Abschnitt aus Fassung 5, 2.5 mit den zwei Zeilen.
5. Zehn Dokumente werden nachgezogen. Der Sprintplan bleibt unverändert.

Grundsatz (Anforderung, Wortlaut des Issues): Es entfällt genau das, was eine gelöschte Datei liest. Jede Prüfung, die ohne die gelöschten Dateien auskommt (App-Texte, `docs/STORE.md`, `README.md`, `Concept.md`, `tool/preview/`), bleibt unverändert bestehen. Kein Test wird übersprungen, gelockert oder auf „Datei fehlt, dann grün“ umgestellt.

Der Wächter folgt dem vorhandenen Muster `test/tool/material_ui_guard_test.dart`:
- Dateiliste per `Directory.listSync(recursive: …)`;
- Muster aus zwei Literalen zusammengesetzt, damit die Datei sich nicht selbst meldet;
- Pfade mit `/` normalisiert;
- Plausibilitätsprüfung der Dateizahl gegen ein falsches Arbeitsverzeichnis.

Abweichend davon zählen Kommentare mit (AC-001; Issue 2.4: „Der Wächter trifft auch Kommentare“). Die Trefferlogik ist in die private Funktion `_patternsIn(String)` ausgelagert. T1 wendet sie auf jede Datei an, T4 auf feste Zeichenketten im Speicher; so prüft T4 genau die Logik, die T1 benutzt, ohne Dateien anzulegen. T3 liest den eigenen Quelltext und macht den Selbstschutz aus AC-003 zu einer dauerhaften Prüfung statt eines einmaligen Greps. Einen eingecheckten Kontrollfall mit Datei gibt es nicht.

Bewusst **kein** Test auf das Fehlen der Ordner im Arbeitsverzeichnis (Fassung 5, „Ebenfalls geändert“ Nr. 1): `tool/make_icons.py` und `tool/preview/compose_store_images.py` legen die Ausgabeordner unter `store/` lokal an, und der Herausgeber führt beide Ordner lokal; ein solcher Test wäre dort rot, obwohl nichts eingecheckt ist. Das Einchecken verhindert stattdessen `.gitignore`, geprüft vom zweiten Wächter-Test.

### Reihenfolge der Umsetzung (test-first, verbindlich)

1. **Vorher-Messung der ganzen Suite (erledigt).** Auf dem sauberen Stand `3016bd43`, bevor der Test-Agent etwas änderte, lief lokal `flutter test`: `12:41 +4972 ~130 -70: Some tests failed.`, flutter-Exit 1. Ob dabei lokal die Ordner `store/` und `docs/export-compliance/` vorlagen, wurde nicht geprüft (B-0 Nr. 3 holt das nach). Das ist die lokale Vorher-Zahl für AC-039.
2. **Test-first (Test-Agent dieses Laufs, liegt im Arbeitsbaum).** Angelegt bzw. geändert sind N1, N2, E1, die Kürzungen K1 bis K10 mit ihren Ersatztests, die acht Löschungen und die Kommentare C1, C2. Das Design-Gate prüft diesen Stand gegen die Abschnitte unten. Der Implementierer übernimmt ihn, wie er freigegeben ist, und schreibt die Testdateien nicht neu.
3. **Rot-Lauf AC-004** (B-2): In einem Wegwerf-Worktree auf `3016bd43` liegt nur die Wächter-Datei zusätzlich. `flutter test test/tool/removed_paths_test.dart` zeigt T1 und T2 rot, T3 und T4 grün. Ausgabe sichern. Der Worktree ist nötig, weil der Arbeitsbaum die Teständerungen schon enthält.
4. **Restliche Vorher-Belege** (B-0 Nr. 1 bis 3, 5, 6): JSON-Reporter der 18 betroffenen Dateien im Worktree auf `3016bd43`, Namenslisten im Worktree auf `96968b40`.
5. **Implementierung:** `.gitignore` ergänzen (G1). Danach ist der Wächter grün (4 von 4). Dokumentation nachziehen (D1 bis D10).
6. `flutter analyze`, `flutter test`, Belege B-1 bis B-9.

Staging nur mit Pfad (`git add <pfad>`, `git rm <pfad>`), nie `git add -A`. Wortlaut Fassung 5, „Ebenfalls geändert“ Nr. 5: „Im Arbeitsbaum des Herausgebers können lokale Änderungen (z. B. an `tool/build_export_pdfs.py`) und die lokalen Ordner `store/` und `docs/export-compliance/` liegen; nur die eigenen Dateien stagen.“ Im Index liegt die Wächter-Datei in einer älteren Fassung (`git status`: `AM`); vor dem Commit wird sie mit `git add test/tool/removed_paths_test.dart` neu gestaged (B-9 Nr. 6). `.quality/runs/<run>/` gehört dem Orchestrator und zählt nicht zu den 34 Dateien.

### Verworfene Alternativen

| Alternative | Grund der Verwerfung |
|---|---|
| Betroffene Tests mit `skip:` oder `if (!existsSync()) return` versehen | Das ist eine Abschwächung nach STD-TEST und durch AC-040 ausdrücklich ausgeschlossen. |
| Gelöschte Dateien als Testdaten einchecken | Out of Scope (Issue 5: „Die gelöschten Dateien werden nicht wiederhergestellt, auch nicht als Testdaten“). Die Ordner sollen nur lokal liegen, und Review-Notizen können einen Platzhalter für den Notfall-Schlüssel enthalten (STD-SEC-04). |
| Wächter als Shell-Grep in `tool/` oder als CI-Schritt | `tool/` und `.github/` sind gesperrt. Ein Dart-Test läuft in jedem `flutter test`, lokal und in der CI. |
| Test „Ordner `store` gibt es nicht“ im Arbeitsverzeichnis | In Fassung 1 vorgesehen und gestrichen (Issue 2.4, letzter Punkt in der Fassung von Fassung 5, Nr. 1): wäre nach einem regulären Werkzeuglauf lokal rot. |
| Muster als ein Literal mit Selbstausnahme allein | Verstößt gegen AC-003. Ohne Zusammensetzung wäre die Selbstausnahme die einzige Sicherung. |
| Kommentare ausnehmen (wie im `material_ui_guard_test`) | AC-001 verlangt: „Kommentare zählen mit“. Gerade die zwei Kommentarstellen sollen fallen. |
| Test 2 über `Process.run('git', ['check-ignore', …])` | Der Test hinge von git und einem Prozessaufruf ab, und AC-002 verlangt die Zeilenprüfung. Die Wirkung belegt AC-025 einmalig per Befehl (Fassung 5, Abschnitt 3). |
| Kontrollfall-Test mit Temp-Datei unter `test/` (Datei mit Muster anlegen, T1-Logik darauf laufen lassen) | Schreibzugriff im Testordner während paralleler Testläufe, Aufräumpflicht, und ein Abbruch hinterließe eine Datei, die T1 rot macht. Stattdessen prüft T4 die ausgelagerte Trefferlogik `_patternsIn` an Zeichenketten im Speicher. Die Probe mit echter Datei und Meldung (AC-005, letzter Punkt) bleibt ein einmaliger lokaler Lauf (B-3 Nr. 4). |
| Selbstschutz nur per einmaligem Grep (AC-003 lässt Grep oder Lauf zu) | Ein späterer Kommentar mit einem der Präfixe in der Wächter-Datei fiele T1 wegen der Selbstausnahme nicht auf. T3 hält die Eigenschaft dauerhaft fest; Grep und Lauf ohne Selbstausnahme bleiben als Beleg (B-3). |
| Ein RegExp-Literal für alle fünf Präfixe | Das Literal enthielte die gesuchten Zeichenfolgen (AC-003). Der Ausdruck wird deshalb zur Laufzeit aus den zusammengesetzten Mustern gebaut. |
| AC-IDs ohne eigenen Test nur in `requirements.md`/PR nennen | Der deterministische Check „traceability“ verlangt jede AC-ID in einer Testdatei. Ein Testname je AC ohne Testcode wäre ein Test ohne Verhaltensprüfung (STD-TEST-06). Deshalb ein reiner Kommentarblock mit dem Prüfverfahren (siehe N1, Kommentarblock). |

## Betroffene Komponenten und Schnittstellen

Keine öffentliche Schnittstelle, kein `lib/`-Code, kein Breaking Change. Alle neuen Symbole sind bibliotheksprivat (`_…`) in Testdateien.

### Neu (2)

**N1 `test/tool/removed_paths_test.dart`** (AC-001 bis AC-005; Issue Fassung 4, 2.4 und Fassung 5, 2.4). Imports nur `dart:io` und `package:flutter_test/flutter_test.dart`. Verbindlich ist der Stand im Arbeitsbaum; Code bis zum Ende von `main()`:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #709 (E-116): Die Ordner der Store-Texte, Release Notes, Review-Notizen, Datenschutzerklärung, Play-Bilder,
/// Kontakt-Entwürfe und der Exportunterlagen liegen seit dem 09.12.2026 nur noch lokal beim Herausgeber.
/// Test 1 verhindert, dass eine Testquelle wieder auf sie verweist: Ein Test, der dort liest, bräche
/// `flutter test` auf jedem frischen Checkout. Verweise auf frühere Dateien nur mit Dateinamen ohne Ordner schreiben.
/// Test 2 verhindert, dass die Ordner versehentlich eingecheckt werden (`.gitignore`).
/// Test 3 prüft den Selbstschutz dieser Datei (AC-003), Test 4 die Trefferlogik an Zeichenketten im Speicher (AC-005).
///
/// Grenzen (bewusst, damit niemand mehr von ihm erwartet):
/// - Geprüft werden nur Dateien `*.dart` unter `test/` und `integration_test/`, nicht `lib/`, `tool/`, die Doku oder
///   andere Dateiarten. Symbolische Links werden nicht verfolgt.
/// - Gesucht werden die fünf Zeichenfolgen wörtlich; zur Laufzeit zusammengesetzte Pfade (Interpolation, `+`,
///   Rückwärtsschrägstrich) fallen nicht auf.
/// - Ein Vorkommen direkt hinter „test/“ zählt nicht (Unterordner „store“ des Testordners); damit geht jedes Vorkommen
///   durch, vor dem „test/“ steht, auch hinter „integration_test/“.
/// - Test 2 prüft nur die Zeilen (Leerraum am Rand wird toleriert), nicht ihre Wirkung, keine spätere Negation mit „!“
///   und kein bewusstes `git add -f`. Ob die Ordner lokal vorhanden sind, prüft er nicht.
///
/// Jedes Muster und jede erwartete Zeile ist aus zwei Literalen zusammengesetzt: So enthält diese Datei keine der
/// gesuchten Zeichenfolgen und meldet sich auch ohne die Selbstausnahme nicht selbst.
const List<String> _removed = <String>[
  'store/' 'privacy',
  'store/' 'metadata',
  'store/' 'drafts',
  'store/' 'screenshots',
  'docs/' 'export-compliance',
];

/// Zeilen, die `.gitignore` nach `trim()` genau so enthalten muss.
const List<String> _ignoreLines = <String>['/' 'store/', '/docs/' 'export-compliance/'];

/// Diese Datei (Pfad relativ zum Repository, mit „/“).
const String _self = 'test/tool/removed_paths_test.dart';

/// Eines der Muster, nicht unmittelbar hinter „test/“.
final RegExp _hit = RegExp('(?<!test/)(${_removed.map(RegExp.escape).join('|')})');

/// Dart-Dateien unter [dir] als (Pfad mit „/“, Datei).
List<(String, File)> _dartFiles(String dir) => <(String, File)>[
      for (final f in Directory(dir).listSync(recursive: true, followLinks: false).whereType<File>())
        if (f.path.endsWith('.dart')) (f.path.replaceAll(r'\', '/'), f),
    ];

/// Die in [text] getroffenen Muster, ohne Doppelte und sortiert (Trefferlogik von Test 1).
List<String> _patternsIn(String text) => _hit.allMatches(text).map((m) => m.group(1)!).toSet().toList()..sort();

/// Befunde je Datei: „Pfad: Muster, …“, Muster und Dateien sortiert. Jede Datei wird einzeln gelesen.
List<String> _findings(Iterable<(String, File)> files) {
  final out = <String>[];
  for (final (path, file) in files) {
    if (path == _self) continue;
    final patterns = _patternsIn(file.readAsStringSync());
    if (patterns.isNotEmpty) out.add('$path: ${patterns.join(', ')}');
  }
  return out..sort();
}

void main() {
  test('#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)', () {
    final files = <(String, File)>[..._dartFiles('test'), ..._dartFiles('integration_test')];
    expect(files.length, greaterThan(200), reason: 'Testquellen nicht gefunden (Arbeitsverzeichnis?)');
    expect(files.map((e) => e.$1), contains(_self), reason: 'Selbstausnahme greift nicht: Pfad von _self prüfen');
    expect(
      _findings(files),
      isEmpty,
      reason: '#709: Diese Testquellen nennen einen Ordner, der nur noch lokal beim Herausgeber liegt (E-116). '
          'Verweise auf frühere Dateien nur mit Dateinamen ohne Ordner schreiben.',
    );
  });

  test('#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen (AC-002)', () {
    final lines = File('.gitignore').readAsLinesSync().map((l) => l.trim()).toSet();
    final missing = <String>[for (final l in _ignoreLines) if (!lines.contains(l)) l];
    expect(missing, isEmpty, reason: '#709: In .gitignore fehlen diese Zeilen: $missing (Ordner nur lokal, E-116)');
  });

  test('#709 der Wächter enthält keines der Muster als Literal (AC-003)', () {
    final source = File(_self).readAsStringSync();
    final literal = <String>[for (final s in <String>[..._removed, ..._ignoreLines]) if (source.contains(s)) s];
    expect(
      literal,
      isEmpty,
      reason: '#709: $_self enthält diese Zeichenfolgen als ein Literal: $literal. '
          'Muster, erwartete Zeilen und Beispiele aus zwei Literalen zusammensetzen.',
    );
  });

  test('#709 Grenzfälle des Musters (AC-005)', () {
    // Beispiele mit Präfix sind aus zwei Literalen zusammengesetzt (Test 3, AC-003).
    final cases = <String, List<String>>{
      'https://play.google.com/' 'store/apps/details?id=de.inneso.familynexus': <String>[],
      'test/' 'store/' 'privacy_policy_x_test.dart': <String>[],
      'test/' 'store/docs_consistency_test.dart': <String>[],
      'test/' 'store/': <String>[],
      '// ' 'store/' 'privacy' '/x.md': <String>['store/' 'privacy'],
    };
    for (final MapEntry(key: text, value: expected) in cases.entries) {
      expect(_patternsIn(text), expected, reason: '#709: Trefferlogik für „$text“');
    }
  });
}
```

Danach folgt der Kommentarblock „Rückverfolgbarkeit #709“ (heute Zeile 106–150 der Datei, siehe unten).

Festlegungen dazu:
- **Rolle der vier Tests.** Kern des Wächters sind T1 und T2: Sie erfüllen AC-001 und AC-002, sind auf `3016bd43` rot und mit Fix grün (AC-004, STD-TEST-02). T3 und T4 sind Selbstprüfungen des Wächters: T3 hält AC-003 fest, T4 die Grenzfälle aus AC-005. Sie hängen nicht vom Fix ab und sind deshalb schon auf `3016bd43` grün. Ihre Rot-Fähigkeit belegt je eine einmalige lokale Gegenprobe (B-3 Nr. 5). Wo Dokumente den Wächter beschreiben (E-116, Codetestplan), sind T1 und T2 der Kern; T3 und T4 werden höchstens als Selbstprüfungen genannt (D1, D10).
- **Testnamen.** T1 und T2 im Wortlaut aus AC-001 bzw. Fassung 5, 2.4 („#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen“), T3 und T4 neu; alle mit AC-ID am Ende nach Q-01. Kein Name enthält einen der fünf Präfixe; `/store/` allein ist keiner davon (Fassung 5, 2.4), steht aber auch nicht im Namen.
- **`_patternsIn`.** Einzige Trefferlogik; T1 (über `_findings`) und T4 rufen sie auf. Sie gibt die getroffenen Muster ohne Doppelte und sortiert zurück, also genau das, was in der Meldung von T1 je Datei erscheint. T4 prüft damit die Logik von T1, nicht eine Nachbildung (STD-TEST-06).
- **Fehlermeldung T1 (AC-001; Issue 2.4: „Die Meldung nennt Datei, Muster und #709“).** `expect(findings, isEmpty)` gibt die Liste als „Actual: […]“ aus. Je betroffene Datei steht ein Eintrag „Pfad relativ zum Repository: getroffenes Muster“. Der `reason` nennt `#709` und den Hinweis zu Dateinamen ohne Ordner (Hinweis der Prüfer zu Fassung 3, „Wächter-Muster“).
- **Fehlermeldung T2 (AC-002; Fassung 5, 2.4: „Die Meldung nennt die fehlende Zeile und #709“).** Sie nennt jede fehlende Zeile und `#709`.
- **Fehlermeldung T3.** Nennt `#709`, die Datei und jede gefundene Zeichenfolge, dazu den Hinweis, Muster, erwartete Zeilen und Beispiele aus zwei Literalen zusammenzusetzen.
- **Fehlermeldung T4.** Nennt `#709` und den Probetext; `expect` zeigt erwartete und tatsächliche Treffer.
- **Selbstausnahme.** Pfadvergleich nach Normalisierung. Die zusätzliche Prüfung `contains(_self)` verhindert eine tote Ausnahme nach einer Umbenennung. T3 liest `File(_self)`; nach einer Umbenennung wirft er `PathNotFoundException` und ist rot.
- **Quelltextfreiheit (AC-003).** Die Datei enthält keine der fünf Zeichenfolgen und keine der zwei Zeilen, auch nicht in Kommentaren, im Kommentarblock oder in den Probetexten von T4. Insbesondere steht dort kein zusammenhängendes `/store/`. Deshalb nennt der Kopfkommentar die Ausgabeordner der Werkzeuge nicht mit Pfad (der Wortlaut aus Fassung 5, Nr. 1 enthält einen der Präfixe und steht vollständig nur in E-116). T3 erzwingt das bei jedem Lauf; zusätzlich belegt durch Grep (B-3).
- **Formatierung.** Formatierung und Umbruch folgen `require_trailing_commas` bzw. `dart format`. Bezeichner, Muster, Testnamen und Meldungen sind verbindlich.
- **Rückfall.** Meldet der Analyzer die benachbarten Literale in den Listen (`no_adjacent_strings_in_list`, in `_removed`, `_ignoreLines` und im Erwartungswert von T4), werden die Teile als eigene Konstanten deklariert und verbunden, z. B. `const _store = 'store' '/';` und `'${_store}privacy'`. Auch dann bleibt jedes Muster und jeder Probetext aus zwei Teilen, und T3 bleibt grün. Heute besteht `material_ui_guard_test.dart` mit demselben Listenmuster `flutter analyze`; das Projekt nutzt `package:flutter_lints/flutter.yaml` ohne zusätzliche Regeln.

**Kommentarblock „Rückverfolgbarkeit #709“ am Ende von N1** (nach `main()`):
- **Zweck.** Der deterministische Check „traceability“ des Quality-Gates verlangt jede AC-ID in einer Testdatei. AC-001, AC-002, AC-003 und AC-005 stehen in den Namen von T1 bis T4, AC-006 bis AC-010 in den Namen der Ersatztests. Für die übrigen AC (AC-004, AC-011 bis AC-040) sehen die Anforderungen keinen Testcode vor, sondern Befehle und Review (Teststrategie, STD-TEST-01: „ACs ohne Testcode … werden durch belegte Befehle und Review geprüft“). Der Block nennt je AC eine Zeile mit dem Prüfverfahren laut Anforderungen: Test, Review oder Beleg.
- **Kein Test, kein Beleg.** Der Block ist ein reiner Kommentar ohne Laufzeitwirkung. Er sagt selbst: „‚Review‘ heißt Durchsicht im Gate, ‚Beleg‘ ein ausgeführter Befehl mit Ausgabe im PR bzw. Testbericht; beides ist kein Test.“ Maßgeblich für die Prüfung bleiben die Tabelle „Abbildung AC → Umsetzung“ und der Belegplan B-0 bis B-9. Wo der Block einen Test als mittelbare Bindung nennt (z. B. T1 für AC-012, AC-013, AC-016, AC-023; T2 für AC-024), ersetzt das den genannten Beleg nicht.
- **Regeln.** Dateien in den Ordnern der fünf Präfixe stehen nur mit Dateinamen. Der Block enthält keine der fünf Zeichenfolgen und keine der zwei Zeilen; T3 liest den ganzen Quelltext und erzwingt das. Ändert sich im Gate ein Prüfverfahren, wird die Zeile im Block nachgezogen. Der Block nennt keine Zahlen, die sich nach dem Fix ändern.
- **Grenze.** Der Block erfüllt STD-TEST-01 („mindestens ein Test mit der AC-ID im Testnamen“) für diese AC nicht; er macht nur die vereinbarte Abweichung der Anforderungen nachvollziehbar (O-8).

**N2 `test/l10n/notifications_claim_test.dart`** (AC-006, Ausnahme 2; Issue 2.1 Nr. 2):

```dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #296, E-88: Der Datenschutztext der App (`privacy5Body`) nennt die Meldungen zu neuen Nachrichten und
/// Einkaufseinträgen, dass sie ohne Absender erscheinen, die Zahl am App-Symbol und die Grenze auf Mobilgeräten.
/// Herkunft: der App-Teil des Tests „Begriffe der In-App-Fassung (privacy5Body) …“ aus
/// privacy_policy_notifications_test.dart; der Abgleich mit der Store-Fassung der Erklärung ist mit #709 entfallen
/// (E-116). Geprüft werden feste Begriffe, nicht die Bedeutungstreue.
const Map<String, List<String>> _terms = <String, List<String>>{
  'de': <String>['Neue Nachrichten', 'Einkaufszettel', 'ohne Absender', 'App-Symbol', 'auf Mobilgeräten können sie im Hintergrund ausbleiben'],
  'en': <String>['New messages', 'shopping list', 'without sender', 'app icon', 'on mobile devices they may not arrive in the background'],
};

void main() {
  for (final MapEntry(key: lang, value: terms) in _terms.entries) {
    group(lang, () {
      test('#296, E-88: privacy5Body nennt Meldungen zu Chat und Einkauf, ‚ohne Absender‘ und die Zahl am App-Symbol (AC-006)', () {
        final arb = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
        expect(arb['privacy5Body'], isA<String>(), reason: 'privacy5Body fehlt in app_$lang.arb');
        final body = arb['privacy5Body'] as String;
        for (final term in terms) {
          expect(body, contains(term), reason: 'privacy5Body ($lang) nennt nicht: $term');
        }
      });
    });
  }
}
```

Die Begriffslisten sind wortgleich mit `'shared'` aus `privacy_policy_notifications_test.dart`, heute Zeile 39 und 52, und mit Issue 2.1 Nr. 2 („dieselben zehn Begriffe, gelesen aus `lib/l10n/app_<lang>.arb`“). Laufzeitname je Sprache: „de #296, E-88: … (AC-006)“ bzw. „en …“. Das ist je Sprache genau ein Test.

### Gelöscht (8, AC-012)

`git rm` für die acht Dateien aus Issue 2.1. Die Spalte „`test(`-Aufrufe“ ist die Zählweise des Issues (Quelltext, Hinweis der Prüfer zu Fassung 3, „Zählweise“), die Spalte „Laufzeit“ die Zahl der Tests zur Laufzeit (Schleifen vervielfachen):

| Datei | `test(`-Aufrufe (Issue 2.1) | Laufzeit (Entwurf, zu belegen in B-1a) |
|---|---|---|
| `test/store/description_test.dart` | 7 | 33 |
| `test/store/privacy_policy_contact_test.dart` | 3 | 3 |
| `test/store/privacy_policy_notifications_test.dart` | 7 | 14 |
| `test/store/privacy_policy_parity_test.dart` | 5 | 5 |
| `test/store/release_notes_test.dart` | 13 | 59 |
| `test/store/review_notes_test.dart` | 5 | 9 |
| `test/store/store_wording_test.dart` | 9 | 17 |
| `test/store/contacts_drafts_test.dart` | 11 | 11 |

`test/store/docs_consistency_test.dart` und `test/store/play_screenshots_test.dart` bleiben. Kein anderer Code importiert die gelöschten Dateien (Grep: keine Imports). `test/support/text_norm.dart` bleibt in Gebrauch (u. a. `testplan_1_56_test.dart`, `l10n_test.dart`).

### Gekürzt (10)

Allgemein gilt: Jeder nicht genannte Test bleibt mit Namen und Erwartungen Zeichen für Zeichen. Neue Kommentare enthalten keines der fünf Präfixe (Issue 2.4: „Neue und nachgezogene Texte unter `test/` … schreiben die fünf Präfixe deshalb nicht aus“).

**K1 `test/store/play_screenshots_test.dart`** (AC-013, AC-010):
- Kopfkommentar (heute Zeile 7–9, beginnt „/// #349 (A11): Play-Bilderpaket …“) ersetzen durch:
  > `/// #349 (A11): Prüft die Überschriften des Play-Bilderpakets aus `tool/preview/play_captions.json` und, dass die Aufnahmen aus erfundenen Daten stammen. Die Bilddateien liegen seit #709 nur lokal beim Herausgeber; ihre Prüfung (Dateien und Format) ist mit ihnen entfallen (E-116). Nur dart:io und dart:convert.`
  >
  > (Umbruch nach Zeilenbreite.)
- Entfernen:
  - `_locales` (heute Zeile 10),
  - `_maxBytes` (Zeile 20),
  - `_dir` (Zeile 22),
  - `_chunks` mit Doku-Kommentar (Zeile 24–41),
  - `import 'dart:typed_data';` (Zeile 3),
  - die Schleife `for (final locale in _locales) { group('#349 Play-Bilder $locale', …) }` (Zeile 49–78),
  - den Test „#349 DE und EN sind verschiedene Bilder, die Reihenfolge beginnt mit den vier Funktionen des Issues“ (Zeile 80–88).
- An seiner Stelle steht (AC-010; Issue 2.2: „Die letzte Erwartung des Tests (Zeile 87) bleibt als eigener Test“):
  ```dart
  test('#349 die Reihenfolge beginnt mit den vier Funktionen des Issues (AC-010)', () {
    expect(_expected.take(4).map((n) => n.substring(3, n.length - 4)), <String>['kalender', 'chat', 'einkauf', 'datenschutz']);
  });
  ```
- Kommentar „// Liste wie in test/store/store_wording_test.dart.“ (heute Zeile 100) ersetzen durch `// Britische Formen wie in test/l10n/wording_test.dart, dazu „defence“ und „ticks“/„ticked“.` Die Liste ist inhaltlich die aus dem früheren Store-Wortlisten-Test. Der Kommentar nennt die entfernte Datei nicht.
- Bleiben: `dart:convert`, `dart:io`, `_expected` (Issue: „Zeile 87 und 93“), `_shots`, die Gruppen „#349 Überschriften (tool/preview/play_captions.json)“ (16 Tests) und „#349 Aufnahmedaten sind erfunden (tool/preview/preview_data.dart)“ (2 Tests).
- `tool/preview/play_captions.json` bleibt unverändert: Der Satz in `_hinweis` („Geprüft von test/store/play_screenshots_test.dart“) bleibt wahr (Issue 2.3).
- Laufzeit: vorher 35 Tests, nachher 19 (16 + 2 + 1 neu).

**K2 `test/l10n/cash_book_claims_test.dart`** (AC-014):
- Kopfkommentar (heute Zeile 10–11, „… zum Kassenbuch (App und Store) und Wächter für die Store-Texte, solange die Funktion gesperrt ist. Belege …“): Die ersten anderthalb Sätze werden ersetzt durch:
  > `/// #311, E-113 (Teil 4b): Pflichtinhalt der Datenschutztexte zum Kassenbuch in der App und in `docs/STORE.md`. Die Prüfung der Store-Datenschutzerklärung und der Store-Texte ist mit #709 entfallen (Dateien nur lokal beim Herausgeber, E-116).`
  >
  > Ab „Belege der Aussagen im Code: …“ bleibt der Kommentar (bis Zeile 16) unverändert.
- Entfernen:
  - `group('Store-Datenschutzerklärung', …)` (heute Zeile 99–144, 3 Tests),
  - den Test „solange das Kassenbuch gesperrt ist, nennen weder Beschreibung noch Release-Notes noch Store-Metadaten die Funktion“ (Zeile 154–162),
  - `import 'package:family_nexus/domain/cash_book.dart';` (Zeile 5; nur dort für `CashBookFlags`, Zeile 155, genutzt).
- Bleiben: `_arb`, `_flat` (genutzt in „App-Texte nennen die Pflichtaussagen …“, Zeile 79), `dart:io`, `dart:convert`, `SqlDataInventory` und die 6 Tests. Darunter sind „accountDeleteBody bleibt frei von „Matrix-ID“ (wording_test), die Wortlisten des Stores gelten auch hier“ (Zeile 92), „docs/STORE.md: Kassenbuch-Zeile, …“ und „logoutBody: jede lokal gespeicherte Datenart …“, alle mit unverändertem Namen (Issue 2.2: „Testnamen bleiben unverändert (auch Zeile 92), damit der Namensvergleich aus Beleg 5 stimmt“).

**K3 `test/l10n/terminology_test.dart`** (AC-015, AC-009):
- Entfernen:
  - den Test „Store-Beschreibungen: kein „Wiederherstellungsschlüssel“ / „recovery key““ (heute Zeile 38–52),
  - den Test „5 Store-Beschreibungen und Release Notes: kein verworfener Personenbegriff“ (Zeile 181–212, mit seinem Kommentar Zeile 189–192 und der Hilfsfunktion `withoutChosenTerm`).
- Kommentarpunkt heute Zeile 64–66 („// - Der Store-Test prüft nur description.txt, … (sie enthalten die Begriffe heute nicht).“) ersetzen durch:
  > `// - Store-Texte prüft er seit #709 nicht mehr: Sie liegen nur lokal beim Herausgeber, der frühere Store-Test ist mit ihnen entfallen (E-116).`
- Neu am Ende der Gruppe „#659: …“, nach Test 4 (AC-009; Issue 2.2: „wandern als eigener Test … in dieselbe Gruppe“):
  ```dart
  test('6 der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009)', () {
    expect(rejectedDe.hasMatch('Deine Benutzer-ID sieht so aus.'), isFalse);
    expect(rejectedEn.hasMatch('Your user ID looks like this.'), isFalse);
  });
  ```
- Die Nummer 5 entfällt bewusst. Die vorgegebene Nummer 6 bleibt, damit der Name nicht mit dem entfernten Test verwechselt wird.
- `dart:io` bleibt (Zeile 15; `arb()` nutzt `File`).
- Laufzeit: vorher 9 Tests, nachher 7 + 1.

**K4 `test/l10n/private_events_claim_test.dart`** (AC-016): Aus `_files` die sechs Einträge zu den Store-Beschreibungen entfernen (heute Zeile 23–28, alle ab `'store/metadata/…`). Es bleiben genau `lib/l10n/app_de.arb`, `lib/l10n/app_en.arb`, `README.md`, `Concept.md` in dieser Reihenfolge. `_forbidden` und die zwei ARB-Tests bleiben unverändert. Laufzeit: 12 → 6.

**K5 `test/l10n/avatar_photo_claims_test.dart`** (AC-017):
- Im Test „Store-Angaben und Dokumente nennen das Avatar-Foto verschlüsselt und mit Größe und Zeitpunkt (E-111)“ (heute Zeile 136) die zwei Tupel mit den Exportunterlagen entfernen (Zeile 149–150, `encryption-description-en.md` und `description-chiffrement-fr.md`). Die Tupel `docs/STORE.md`, `docs/EIGENER_SERVER.md`, `Concept.md` bleiben unverändert, ebenso der Testname.
- Den Test „Store-Datenschutzerklärungen: Foto als Datenart, …“ (Zeile 159–189) ganz entfernen.
- Laufzeit: 15 → 14. Der Test von Zeile 136 ist vorher rot (`PathNotFoundException` an den Exportunterlagen) und nachher grün.

**K6 `test/l10n/metadata_claims_test.dart`** (AC-018):
- Die Tests „englische Datenschutzerklärung: keine Zusage, ein eigener Server vermeide Metadaten“ (heute Zeile 71–75) und „#422, E-101: Store-Datenschutzerklärungen nennen die Avatar-Wahl …“ (Zeile 77–87) entfernen.
- Kopfkommentar (Zeile 6–8) ersetzen durch:
  > `/// #146: Die Texte der App versprechen nicht, ein eigener Server „vermeide“ Metadaten oder der Server sehe „nur verschlüsselte Ereignisse“. Raum- und Profilnamen (u. a. der Familienname) gehen im Klartext zum Server; ein eigener Server bestimmt, wer sie sieht. Die Prüfung der Datenschutzerklärung ist mit #709 entfallen (E-116).`
- `dart:io` bleibt (Zeile 11). Laufzeit: 10 → 8.

**K7 `test/l10n/privacy_summary_claims_test.dart`** (AC-008, AC-019):
- Kopfkommentar heute Zeile 6–9 („/// #635: Der Datenschutztext der App ist eine Zusammenfassung der maßgeblichen Erklärung (`store/privacy/…`) …“) ersetzen durch:
  > `/// #635: Der Datenschutztext der App ist eine Zusammenfassung der veröffentlichten, maßgeblichen Erklärung (Adressen in `PrivacyPolicyLinks`) und darf ihr nicht widersprechen. Der Abgleich mit der Erklärung ist seit #709 entfallen (Vorlage nur lokal beim Herausgeber, E-116): Name und Anschrift des Herausgebers prüft kein Test mehr gegen eine Quelle, gebunden ist nur genau eine E-Mail-Adresse. Dieser Test bindet die Aussagen, die das Issue als Widerspruch oder Lücke nennt (Kinder, Online-Status, Rechte, Herausgeber, Föderation, Rechtsgrundlagen und Verarbeitungsorte, Kalender-Themen, Meldungen).`
  >
  > Der Absatz „Grenze: …“ (Zeile 11–12) bleibt.
- `_publisher` samt Doku-Kommentar entfernen (heute Zeile 16–31).
- Neu auf oberster Ebene:
  ```dart
  /// E-Mail-Adresse im Text (ohne abschließenden Satzpunkt).
  final RegExp _mail = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');
  ```
- Den Test „privacyPublisherBody: Name, Anschrift und E-Mail wie in der Erklärung“ (heute Zeile 75–87) an derselben Stelle ersetzen durch:
  ```dart
  test('privacyPublisherBody: nicht leer, genau eine E-Mail-Adresse, sie steht je ARB genau einmal (AC-008)', () {
    final b = t('privacyPublisherBody');
    expect(b.trim(), isNotEmpty);
    final mails = _mail.allMatches(b).map((m) => m.group(0)!).toList();
    expect(mails, hasLength(1), reason: 'privacyPublisherBody ($lang) nennt nicht genau eine E-Mail-Adresse: $mails');
    expect(mails.single.allMatches(File('lib/l10n/app_$lang.arb').readAsStringSync()), hasLength(1),
        reason: 'die E-Mail steht je ARB genau einmal');
  });
  ```
- Heutiger Stand (Issue 2.2: „heute `data_protection@chaostribunal.de`“): In beiden ARB steht im Text genau diese Adresse. Der Satzpunkt dahinter wird nicht mitgefangen, weil `[\w-]+` mindestens ein Zeichen verlangt. Die übrigen 16 Tests bleiben. Laufzeit: 18 → 18 (2 ersetzt).

**K8 `test/l10n/read_receipts_claim_test.dart`** (AC-020):
- Die Tests „Datenschutzerklärung de: Datentabelle, Metadaten, Abschnitt Online-Status, Stand“ (heute Zeile 79–87) und „… en: …“ (Zeile 89–97) entfernen, ebenso `_flat` (Zeile 13, nur dort genutzt).
- Kopfkommentar Zeile 10 ersetzen. Aus „Store-Angaben nennen das (Pflichtaussagen; …)“ wird:
  > `/// Anbieter der Gesprächspartner sichtbar; Standard an, abschaltbar, nicht zurücknehmbar. Datenschutztexte der App, Schalter und `docs/STORE.md` nennen das (Pflichtaussagen; `metadata_claims_test.dart` prüft verbotene Formulierungen). Die Prüfung der Datenschutzerklärung ist mit #709 entfallen (E-116).`
  >
  > Umbruch frei; der Teil vor „Anbieter …“ in Zeile 8–9 bleibt.
- Laufzeit: 10 → 8.

**K9 `test/l10n/restore_chat_claim_test.dart`** (AC-021): Die Tests „Datenschutzerklärung de: Tabelle, Abmelden, Stand“ (heute Zeile 39–44) und „… en: …“ (Zeile 46–51) sowie `_flat` (Zeile 12) entfernen. Kopfkommentar bleibt; er nennt nur Datenschutztexte und Schalter. Laufzeit: 6 → 4.

**K10 `test/l10n/anniversaries_claim_test.dart`** (AC-022): Die Tests „Datenschutzerklärung de: Datentabelle, Familienraum, Kontolöschung“ (heute Zeile 41–47) und „… en: …“ (Zeile 49–55) sowie `_flat` (Zeile 12) entfernen. Der Kopfkommentar bleibt; „Store-Angaben“ meint dort `docs/STORE.md`, das weiter geprüft wird. Laufzeit: 8 → 6.

### Erweitert (1)

**E1 `test/l10n/wording_test.dart`** (AC-007; Issue 2.1 Nr. 3). Neu am Ende von `main()`, nach „#273 (a): …“:

```dart
// Aus dem Release-Notes-Test (#655), entfallen mit #709: Bindung an die App, Moderatoren bearbeiten geteilte Termine.
test('E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)', () {
  expect(de.eventReadOnly, contains('Moderatoren'));
});
```

`de` ist die vorhandene Variable `lookupAppLocalizations(const Locale('de'))` (heute Zeile 19). Heute lautet `eventReadOnly` (de): „Nur der Ersteller und Moderatoren können diesen Termin ändern.“ Geprüft wird wie bisher nur der deutsche Text. Alle übrigen Tests bleiben unverändert.

### Nur Kommentar (2, AC-023; Issue 2.3)

- **C1 `test/architecture_contacts_test.dart`**, Kopfkommentar heute Zeile 9–10: „Die Aussage „`contact_records` bleibt bis dahin leer“ in `store/privacy` und den App-Texten stützt sich darauf.“ wird zu „Die Aussage „`contact_records` bleibt bis dahin leer“ in den App-Texten stützt sich darauf.“ Sonst ändert sich nichts.
- **C2 `integration_test/store_screenshots_test.dart`**, Zeile 10: „// Siehe store/screenshots/README.md und tool/preview/README.md.“ wird zu „// Siehe tool/preview/README.md.“

### Konfiguration (1)

**G1 `.gitignore`** (AC-024; Wortlaut Fassung 5, 2.5, Vorgabe des Herausgebers). Neuer Abschnitt am Ende von `.gitignore`, nach dem Abschnitt „# Quality-Gate: lokale Arbeitsstände (nicht versionieren)“ mit der Zeile `.quality/state/` (heute Zeile 78–79), statt des einzeiligen Abschnitts aus Fassung 4. Im Stil der vorhandenen Abschnitte (Leerzeile davor, Kommentarzeile, Muster) wird angehängt:

```
(Leerzeile)
# Store-Texte, Release Notes, Datenschutzerklärung, Store-Grafiken und Exportunterlagen:
# nur lokal beim Herausgeber, seit #709 nicht im Repository (Entscheidungen vom 10. und 11.12.2026)
/store/
/docs/export-compliance/
```

Festlegungen:
- Die vier Textzeilen stehen Zeichen für Zeichen wie oben. Die Datei endet mit einem Zeilenumbruch. Die neuen Zeilen sind dann 80 (leer), 81–82, 83 `/store/` und 84 `/docs/export-compliance/`. Keine andere Zeile ändert sich.
- Genau `/store/` und `/docs/export-compliance/`, mit führendem Schrägstrich (Hinweis der Prüfer zu Fassung 5: „sonst greift auch `test/store/`“). `/store/` trifft nur den Ordner in der Wurzel, nicht `test/store/` und nicht `lib/**/…store…` (Fassung 5, 2.5).
- Wirkung (Fassung 5, 2.5): Beide lokalen Ordner erscheinen nicht mehr in `git status` und können nicht versehentlich mit `git add -A` eingecheckt werden. Auf `main` liegt in keinem der beiden eine Datei (`git ls-files store docs/export-compliance` leer); die Einträge verdecken nichts Versioniertes. Die Ausgaben von `tool/make_icons.py` und `tool/preview/compose_store_images.py` unter `store/` sind damit ausgeschlossen, was der Entscheidung entspricht.
- `.gitignore` ist kein geschützter Pfad (Fassung 4, 2.5: `protectedGlobs` und `governanceGlobs` nennen sie nicht) und keine Lint-, Test- oder Build-Konfiguration.

### Dokumentation (10)

Siehe Dokumentationsplan.

## Datenfluss und Vertrauensgrenzen

**Eingaben des Wächters:**
- die Dart-Dateien unter `test/` und `integration_test/`, rekursiv, ohne Folgen von Links (T1);
- `.gitignore` in der Wurzel (T2);
- der eigene Quelltext `test/tool/removed_paths_test.dart` (T3);
- feste Zeichenketten im Testcode (T4), keine Datei;
- die ARB-Dateien `lib/l10n/app_{de,en}.arb` für die Ersatztests.

Alles sind eingecheckte Dateien des eigenen Repositorys. Es gibt keine Eingabe aus fremder Quelle und keinen Netzzugriff. Die Pfade sind fest und relativ zum Paketstamm (Annahme A-01). Kein Pfad stammt aus einer Eingabe, deshalb gibt es kein Traversal-Risiko (STD-SEC-07). `followLinks: false` verhindert Zyklen und das Verlassen des Repositorys über Links. Kein Test schreibt Dateien.

**Validierung:**
- Plausibilität der Dateizahl (> 200; heute rund 400 unter `test/` und 10 unter `integration_test/`);
- Anwesenheit der eigenen Datei in der Liste;
- strenge UTF-8-Dekodierung durch `readAsStringSync` (fail-closed);
- in den Ersatztests `isA<String>()` vor dem Cast.

**Ausgabe:** nur Pfade relativ zum Repository und die getroffenen Muster bzw. fehlenden Zeilen (T1, T2), die im eigenen Quelltext gefundenen Muster (T3) und die festen Probetexte (T4). Es werden keine Inhalte fremder Dateien ausgegeben. Dadurch kann ein versehentlich eingefügtes Geheimnis aus einer Testquelle nicht in CI-Logs gelangen (STD-SEC-04).

**Bedrohungsmodell (STRIDE), aus der Anforderung übernommen:**

| Vertrauensgrenze | Bedrohung | Abwehr in diesem Entwurf | Rest |
|---|---|---|---|
| Lokaler Arbeitsbaum → Repository (git) | Information Disclosure: `git add -A` veröffentlicht die lokalen Unterlagen (Entwürfe der Erklärung, Exportunterlagen, Review-Notizen mit möglichem Platzhalter für den Notfall-Schlüssel) | `.gitignore` `/store/`, `/docs/export-compliance/` (G1); Wächter-Test 2 hält die Zeilen fest (N1); Beleg `git check-ignore` (B-6) | `git add -f` wird nicht verhindert; der Wächter erkennt es nur, wenn eine Testquelle wieder auf einen der fünf Präfixe verweist (Fassung 5, Nr. 2; in Kopfkommentar und E-116) |
| dito | Tampering: Testquelle liest wieder aus den Ordnern | Wächter-Test 1; T3 und T4 sichern, dass sich der Wächter nicht selbst aushebelt | aus Variablen zusammengesetzte Pfade (Grenze) |
| dito | Spoofing, Repudiation, DoS, Elevation of Privilege | nicht berührt | – |
| README → externe Website | Tampering/Spoofing eines Links | Links zeigen auf die festen HTTPS-Adressen aus `lib/domain/privacy_policy_links.dart` (`https://familynexus.inneso.de/datenschutz.html`, `…/en/datenschutz.html`) | Erreichbarkeit und Inhaltsgleichheit prüft kein Test (Bestand; Issue 4. Risiken) |

Keine Autorisierungspunkte, kein App-Code, keine Nutzerdaten. In Repository, Issue und PR stehen keine Geheimnisse.

## Algorithmen, Datenmengen und Ressourcen

**Hot Path T1:**
- Ablauf: eine Verzeichnisauflistung je Wurzel, dann je Datei ein `readAsStringSync` und ein `allMatches` (über `_patternsIn`).
- Laufzeit: O(Σ Dateigröße). Der reguläre Ausdruck besteht aus einer festen Alternation von fünf Literalen mit fester Lookbehind-Länge (5 Zeichen). Er ist linear und ohne katastrophales Backtracking (STD-SEC-12, kein ReDoS).
- Datenmenge: heute rund 410 Dateien (≈ 87 000 Zeilen in `test/`), nach dem Fix 8 weniger und 2 mehr.
- Die Treffer je Datei kommen in eine `Set`, Sortierung über höchstens 5 Muster und höchstens die Zahl der betroffenen Dateien. Es gibt nichts Quadratisches (STD-PERF-02).

**T2:** eine Datei mit 84 Zeilen in eine `Set` (Lookup O(1)).

**T3:** ein `readAsStringSync` der eigenen Datei (rund 150 Zeilen), sieben `contains`-Suchen, O(7 · Dateigröße).

**T4:** fünf Probetexte unter 80 Zeichen, je ein `allMatches`. Vernachlässigbar.

**Speicher:** Es liegt immer nur der Inhalt einer Datei im Speicher, dazu die Liste der Pfade (≈ 410 kurze Strings) und die Befundliste. Die größte Testdatei liegt im Bereich weniger hundert KB (gemessen in B-8). Damit liegt der Speicher weit unter dem Budget von 100 MB. Nichts wird zwischengespeichert (STD-PERF-03 erfüllt durch Einzellesen).

**Laufzeitbudget:** Die NFR nennt „beide Wächter-Tests zusammen unter 5 s“. Gemessen wird strenger die ganze Datei mit allen vier Tests; sie bleibt unter 5 s auf dem lokalen Mac. Erwartet wird deutlich unter 1 s Testzeit; der Start des Testprozesses zählt nicht zum Budget. Messung in B-8.

**Synchrone I/O und Nebenläufigkeit:** Synchrone I/O ist im Testprozess zulässig, weil das kein Request-Pfad ist (STD-PERF-05 nicht berührt). `flutter test` lässt Testdateien parallel laufen. Der Wächter liest nur, also gibt es kein Wettlaufrisiko.

**Gesamtsuite:** Die Laufzeit sinkt, weil 151 Tests aus gelöschten Dateien und 40 Tests aus gekürzten Dateien entfallen und nur 11 hinzukommen. Ein Lasttest ist nicht nötig (Anforderung).

## Fehlerbehandlung

| Fall | Verhalten |
|---|---|
| Falsches Arbeitsverzeichnis, `test/` oder `integration_test/` fehlt | `listSync` wirft `PathNotFoundException` → T1 rot (fail-closed). Bei zu wenigen Dateien greift die Plausibilitätsprüfung mit eigener Meldung. T3 wirft dann ebenfalls `PathNotFoundException`. |
| Eigene Datei umbenannt oder verschoben | T1: `contains(_self)` rot mit Hinweis; T3: `PathNotFoundException` → rot |
| Datei nicht als UTF-8 lesbar | `FormatException` → Test rot. Kein stilles Überspringen, kein `try/catch`. |
| `.gitignore` fehlt | `PathNotFoundException` → T2 rot |
| Zeile fehlt, ohne führenden Schrägstrich (`store/`) oder mit anderem Inhalt | zählt als fehlend und wird mit `#709` gemeldet. Leerraum am Rand wird toleriert (AC-002; Fassung 5, 2.4: „nach Abschneiden von Leerraum“). |
| Eines der Muster oder eine der Zeilen steht als ein Literal in der Wächter-Datei (auch im Kommentar) | T3 rot, Meldung nennt die Zeichenfolgen und den Hinweis auf zwei Literale |
| Trefferlogik geändert (z. B. Lookbehind entfernt, Musterliste leer) | T4 rot mit dem betroffenen Probetext |
| Ersatztest: ARB-Schlüssel fehlt | `isA<String>()` bzw. vorhandener Helfer `t(key)` mit Meldung „Schlüssel … fehlt“ |
| Ersatztest: Begriff fehlt | Meldung nennt Sprache und Begriff (AC-006) bzw. Schlüssel und Treffer (AC-008) |

Es gibt kein `catch`, kein `skip`, keine Bedingung „Datei fehlt, dann grün“ (AC-040, STD-CODE-06). Die Meldungen enthalten nur Pfade, Muster, Probetexte und Schlüssel, keine Interna und keine Inhalte fremder Dateien (STD-SEC-10).

## Abhängigkeiten

Keine neuen Pakete. Genutzt werden nur `dart:io`, `dart:convert` und `flutter_test`, alle vorhanden (STD-SEC-09 nicht berührt).

## Abbildung AC → Umsetzung

| AC | Komponente/Funktion | Testart |
|---|---|---|
| AC-001 | N1 T1 „#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)“, `_findings`, `_patternsIn`, `_hit` | Unit (Quelltext-Wächter), Rot-Grün B-2 |
| AC-002 | N1 T2 „#709: die Ordner … in .gitignore ausgeschlossen (AC-002)“, `_ignoreLines` | Unit, Rot-Grün B-2, Grenzfälle B-4 |
| AC-003 | N1 T3 „#709 der Wächter enthält keines der Muster als Literal (AC-003)“; `_removed`/`_ignoreLines` aus zwei Literalen | Unit (Selbstprüfung), Rot-Gegenprobe B-3 Nr. 5; Grep und lokaler Lauf ohne Selbstausnahme (B-3 Nr. 1, 2) |
| AC-004 | N1 auf `3016bd43` allein (T1, T2 rot; T3, T4 grün) bzw. mit vollem Fix (4 von 4) | Befehl mit Ausgabe (B-2); Zeile im Kommentarblock |
| AC-005 | N1 T4 „#709 Grenzfälle des Musters (AC-005)“, `_patternsIn` mit `(?<!test/)` | Unit (Selbstprüfung), Rot-Gegenprobe B-3 Nr. 5; Wegwerf-Probe mit Datei und Grep (B-3 Nr. 3, 4) |
| AC-006 | N2 `notifications_claim_test.dart` | Unit, Rot-Gegenprobe B-5 |
| AC-007 | E1 Test in `wording_test.dart` | Unit, Rot-Gegenprobe B-5 |
| AC-008 | K7 Test „privacyPublisherBody: nicht leer, … (AC-008)“, `_mail` | Unit, Rot-Gegenproben B-5 (zwei Adressen; doppelt im ARB) |
| AC-009 | K3 Test „6 der gewählte Begriff … (AC-009)“ | Unit, Rot-Gegenprobe B-5 |
| AC-010 | K1 Test „#349 die Reihenfolge … (AC-010)“ | Unit, Rot-Gegenprobe B-5 |
| AC-011 | `test/features/privacy_sections_test.dart` unverändert | grüner Lauf und Zeilenbeleg (B-1) |
| AC-012 | `git rm` der 8 Dateien | `git diff --name-status` (B-9) |
| AC-013 … AC-022 | K1 … K10 | Namensvergleich JSON (B-1), `flutter analyze` |
| AC-023 | C1, C2 | `git diff` nur Kommentarzeilen (B-9) |
| AC-024 | G1 | `git diff .gitignore` (B-6) |
| AC-025 | G1 | `git check-ignore`, `git ls-files -ci` (B-6) |
| AC-026 … AC-034 | Dokumentationsplan D1 … D10 | Review, Grep (B-7), doku-gebundene Tests grün |
| AC-035 | Beleg je gelöschter Datei | Tabelle B-1a |
| AC-036 | Namensvergleich je gekürzter Datei | JSON-Reporter (B-1b) |
| AC-037 | Wirkungslose Tests | Tabelle B-1c |
| AC-038 | ganze Änderung | `flutter analyze` (B-8) |
| AC-039 | ganze Suite | `flutter test`, Zahlenabgleich (B-8) |
| AC-040 | Diff-Prüfung | Grep im Diff, `git diff --cached --name-only` (B-9) |

STD-TEST-01: Die neu entstehenden Tests tragen die AC-ID am Ende des Namens (Q-01): AC-001, AC-002, AC-003, AC-005 im Wächter, AC-006 bis AC-010 in den Ersatztests. ACs ohne Testcode (AC-004, AC-011 bis AC-040) werden durch die Belege B-0 bis B-9 und Review geprüft; für den Check „traceability“ stehen sie mit ihrem Prüfverfahren im Kommentarblock von N1 (kein Test, O-8).

### Abschnitt 3 des Issues → Belegplan

| Issue, Abschnitt 3 | Wortlaut (gekürzt) | Beleg |
|---|---|---|
| Nr. 1 (Fassung 4; Fassung 5: „für beide Tests der Wächter-Datei“) | Rot ohne Fix, nur die neue Datei hinzugefügt: beide Tests rot, der erste nennt die betroffenen Dateien, der zweite die fehlenden Zeilen (Fassung 5: „zwei fehlende Zeilen“; Prüfer Fassung 5: `+0 -2`) | B-2 (Stand `3016bd43`, O-3). Wegen T3 und T4 lautet die Zählzeile `+2 -2`; rot sind genau T1 und T2 (O-6). |
| Nr. 2 | Grün mit Fix | B-2 (4 von 4) |
| Nr. 3 | `flutter analyze` ohne Befunde, insbesondere keine ungenutzten Importe oder Helfer | B-8 Nr. 1 |
| Nr. 4 | `flutter test` 0 fehlgeschlagen; Vergleich mit 4950, Differenz je Datei aus dem JSON-Reporter | B-8 Nr. 2 und 3, B-1b (zur Zahl der Wächter-Tests O-2, O-6) |
| Nr. 5 | Gegenprobe „nichts Unabhängiges verloren“: Namensvergleich je gekürzter Datei, `cash_book_claims_test.dart` gegen `96968b40`, Beleg je gelöschter Datei mit den vier Ausnahmen | B-1a, B-1b, B-1c |
| Nr. 6 | CI-Job `build` auf dem PR grün | B-8 Nr. 5 |
| Nr. 7 | Kein Matrix-Ablauf geändert, kein `tool/e2e.sh`, kein Plattform-Pflichtschritt | Feststellung im PR; B-9 Nr. 3 (kein `lib/`) |
| Fassung 5, Ergänzung | `git check-ignore -v …` positiv und negativ, `git ls-files -ci --exclude-standard` leer | B-6 |

### Belegplan

Alle Belege gehen mit Befehl und Ausgabe (gekürzt, aber mit Zählzeile und Exit-Code) in den Testbericht und den PR-Text. Hilfsskripte liegen außerhalb des Repositorys (z. B. `/tmp/fn709/`) und werden nie gestaged. Die JSON-Auswertung erfolgt mit `python3 -I /tmp/fn709/names.py <json>`. Das Skript gibt je Datei aus: Testname und Ergebnis aus `testStart`/`testDone`, ohne `hidden`-Einträge und ohne „loading …“; Ladefehler werden als eigene Zeile „LADEFEHLER <Datei>: <Fehler>“ ausgegeben.

Weil der Arbeitsbaum die Teständerungen des Test-Agenten enthält, laufen alle Messungen auf dem Vorher-Stand in Wegwerf-Worktrees: `git worktree add /tmp/fn709/w3016bd43 3016bd43` bzw. `/tmp/fn709/w96968b40 96968b40`, darin `flutter pub get` (bei fehlendem Netz `--offline`), am Ende `git worktree remove <pfad>`. Ein Worktree enthält die lokalen, unversionierten Ordner `store/` und `docs/export-compliance/` nicht; seine Läufe entsprechen insoweit der CI.

**B-0 Vorher-Messung (Stand `3016bd43`):**
1. `git -C /tmp/fn709/w3016bd43 rev-parse HEAD`: `3016bd43…`; `git -C /tmp/fn709/w3016bd43 status --porcelain`: leer (vor dem Kopieren der Wächter-Datei für B-2).
2. `git diff --stat 650d7aa8 3016bd43 -- test integration_test .gitignore`: leer. Das belegt die Inhaltsgleichheit, auf die sich der Bezugsstand stützt (O-3).
3. Im Haupt-Arbeitsbaum `ls -d store docs/export-compliance`: Ausgabe notieren. Damit wird nachgeholt, ob die lokale Vorher-Messung (Nr. 4) die Ordner hätte lesen können (R2).
4. **Ganze Suite (erledigt):** `flutter test` lief lokal auf dem sauberen Stand `3016bd43`, bevor der Test-Agent etwas änderte: `12:41 +4972 ~130 -70: Some tests failed.`, flutter-Exit 1. Das ist die lokale Vorher-Zahl (AC-039). Gegenüber CI-Lauf 48256372501 (4950 bestanden, 70 fehlgeschlagen) sind lokal 22 Tests mehr bestanden, bei gleicher Zahl Fehlschläge. Die Begründung folgt in B-8 Nr. 3.
5. Im Worktree `w3016bd43`: `flutter test --reporter json <18 Dateien> > /tmp/fn709/before.json`, für die 10 gekürzten und die 8 zu löschenden Dateien.
6. Im Worktree `w96968b40`: `flutter test --reporter json <dieselben 18 Dateien> > /tmp/fn709/w96968b40.json` (vollständige Namenslisten der Dateien, die heute nicht laden).

**B-1 Namensvergleich und Belege je Datei (AC-011, AC-035 bis AC-037):**

*B-1a: Beleg je gelöschter Datei (AC-035; Issue 3 Nr. 5: „je Datei belegt, dass jedes `expect` eine gelöschte Datei als Eingabe hat, mit den vier Ausnahmen aus 2.1 und ihrem Verbleib“).* Die Namensliste kommt aus `w96968b40.json`. Für jeden Test wird die entfernte Eingabe genannt. Erwarteter Inhalt nach Quelltextanalyse; der Tester bestätigt oder korrigiert ihn je Zeile:

| Datei (Tests zur Laufzeit) | Tests | Eingabe aus den entfernten Ordnern | Ausnahme |
|---|---|---|---|
| `description_test.dart` (33) | alle: „macOS de-DE/en-US …“, „<f>: Bildschirmschutz bleibt genannt“, „<f>: Aufgabenlisten genannt …“, je Datei „#655 … Kassenbuch/eigenes Foto/Moderatoren“, „#655 <p>: de und en parallel“ | Beschreibungen unter `store/metadata/{ios,macos,android}/{de-DE,en-US}/` (Lesen beim Laden ab heute Zeile 65) | keine |
| `privacy_policy_contact_test.dart` (3) | „Kontaktzeile …“, „Postanschrift mit Land …“, „die frühere Adresse …“ | `store/privacy/privacy-policy.{de,en}.md` (heute Zeile 9–10, beim Laden) | keine |
| `privacy_policy_notifications_test.dart` (14) | je Sprache 7 Tests der Gruppe „Store-Datenschutz (<lang>), #296“ | `store/privacy/privacy-policy.{de,en}.md` (heute Zeile 66, beim Laden) | **Ausnahme 2:** im Test „Begriffe der In-App-Fassung (privacy5Body) …“ (Issue: Zeile 77–84) das `expect(body, contains(term))` (heute Zeile 80) → AC-006 |
| `privacy_policy_parity_test.dart` (5) | „gleiche Abschnitte …“, „je Abschnitt gleich viele …“, „gleiche Anzahl Absätze …“, „gleiche E-Mail-Adressen …“, „Kopf: …“ | `store/privacy/privacy-policy.{de,en}.md` (heute Zeile 9–10, beim Laden) | keine |
| `release_notes_test.dart` (59) | je Release-Notes-Datei 9 (#242, #353, #243, #577 ×2, Länge, #655 ×4), „#655 <p>: de und en sind parallel“ ×3, „#655 <lang>: ios und macos …“ ×2 | `store/metadata/*/{de-DE,en-US}/release_notes.txt` (heute Zeile 57, beim Laden) | **Ausnahme 3:** `expect(AppLocalizationsDe().eventReadOnly, contains('Moderatoren'))` (heute Zeile 184) → AC-007 |
| `review_notes_test.dart` (9) | je Plattform 4 Tests „Review-Notizen <p>: …“, dazu „Review-Notizen macos: Darstellung …“ | `store/metadata/{ios,macos}/review_notes.txt` (in jedem Test) | keine; `_appTexts` liest nur ARB, dient aber ausschließlich dem Abgleich mit den Notizen |
| `store_wording_test.dart` (17) | 9 × „#326 <f>: US-Englisch …“, E27, D34, #486, D40, „Die geprüften Dateien gibt es“, D27, E29, „Gruppe 6 E5“ | `store/privacy/…`, `store/metadata/…` (in jedem Test) | keine |
| `contacts_drafts_test.dart` (11) | „Entwürfe sind vollständig …“, „Einfügungen de/en …“, „Längen …“, „Review-Notizen: zitierte Beschriftungen …“, „Wortregeln …“, „keine Zusage …“, „Kernsätze fehlen …(aus)“, „der Altsatz … (Ausgangslage)“, „mit ContactFlags.enabled == true …“, „der Prüfzweig selbst …“, „mit eingeschaltetem Bereich enthält die In-App-Erklärung …“ | `store/drafts/1.3.0-kontakte/…` (heute Zeile 58–59, beim Laden), `store/metadata`, `store/privacy` | **Ausnahme 1:** „mit eingeschaltetem Bereich enthält die In-App-Erklärung die Sektion …“ (heute Zeile 282–292, liest keine Datei) → `privacy_sections_test.dart`, Ein-Zweig heute Zeile 120–134 (Titel genau einmal Zeile 124, Altaussage weg Zeile 130; Zeile 124 nach dem Hinweis der Prüfer zu Fassung 3, Nr. 4). **Ausnahme 4:** In-App-Teil von „Kernsätze fehlen … (aus)“ (Zeile 217–239; kehrt bei Zeile 218 sofort zurück; Kernsätze teils aus Entwurfsdateien, Zeile 76–77, Hinweis der Prüfer Nr. 3) → Aus-Zweig Zeile 105–118 (Hinweis der Prüfer Nr. 4) |

Zu Ausnahme 1 und 4 kommt ein grüner Lauf `flutter test test/features/privacy_sections_test.dart` mit den beiden Testnamen und Zeilen auf dem Stand nach dem Fix (AC-011). Ausnahme 2 und 3 werden durch den grünen Lauf von N2 und E1 belegt.

*B-1b: Namensvergleich je gekürzter Datei (AC-036).*
- `flutter test --reporter json <10 Dateien> > /tmp/fn709/after.json` im Haupt-Arbeitsbaum nach dem Fix.
- Je Datei vergleichen: Menge der Namen vorher (`before.json`; für `cash_book_claims_test.dart` aus `w96968b40.json`) gegen nachher.
- Jeder vorher grüne Test muss nachher mit gleichem Namen grün sein, oder er steht unten als entfallend. Für `cash_book_claims_test.dart` gilt das „abzüglich der in 2.2 als entfallend genannten Tests“ (Hinweis der Prüfer zu Fassung 3, Nr. 1): die drei Tests der Gruppe „Store-Datenschutzerklärung“ und der Test von heute Zeile 154, auf `96968b40` grün.
- Zugänge werden ausgewiesen.

Erwartete Bilanz:

| Datei | vorher (Laufzeit) | entfallend | Zugang | nachher |
|---|---|---|---|---|
| `play_screenshots_test.dart` | 35 (17 rot) | 2 × 8 Play-Bilder, „#349 DE und EN sind verschiedene Bilder …“ | AC-010 | 19 |
| `cash_book_claims_test.dart` | lädt nicht; auf `96968b40` 10 | 3 aus „Store-Datenschutzerklärung“, „solange das Kassenbuch gesperrt ist …“ | – | 6 |
| `terminology_test.dart` | 9 (2 rot) | „Store-Beschreibungen: …“, „5 Store-Beschreibungen und Release Notes …“ | AC-009 | 8 |
| `private_events_claim_test.dart` | 12 (6 rot) | 6 × „store/metadata/…: keine Zusage …“ | – | 6 |
| `avatar_photo_claims_test.dart` | 15 (2 rot) | „Store-Datenschutzerklärungen: …“ | – | 14 (Test „Store-Angaben und Dokumente …“ wird grün) |
| `metadata_claims_test.dart` | 10 (2 rot) | „englische Datenschutzerklärung …“, „#422, E-101: Store-Datenschutzerklärungen …“ | – | 8 |
| `privacy_summary_claims_test.dart` | 18 (2 rot) | „de/en privacyPublisherBody: Name, Anschrift und E-Mail wie in der Erklärung“ | 2 × AC-008 | 18 |
| `read_receipts_claim_test.dart` | 10 (2 rot) | „Datenschutzerklärung de/en: …“ | – | 8 |
| `restore_chat_claim_test.dart` | 6 (2 rot) | „Datenschutzerklärung de/en: …“ | – | 4 |
| `anniversaries_claim_test.dart` | 8 (2 rot) | „Datenschutzerklärung de/en: …“ | – | 6 |

Dazu kommen die Zugänge außerhalb der gekürzten Dateien:
- `removed_paths_test.dart` (4: T1, T2 als Kern; T3, T4 als Selbstprüfungen),
- `notifications_claim_test.dart` (2, „de …“/„en …“),
- `wording_test.dart` (+1; die übrigen Namen bleiben unverändert, belegt durch Namensvergleich vorher und nachher).

*B-1c: Wirkungslose Tests (AC-037; Hinweis der Prüfer zu Fassung 3, „Zwei heute wirkungslose Tests entfallen mit“).* Der Beleg nennt:
- `cash_book_claims_test.dart`, „solange das Kassenbuch gesperrt ist …“ (heute Zeile 154–162, `if (CashBookFlags.enabled) return;` Zeile 155);
- `contacts_drafts_test.dart`, „der Altsatz der Review-Notizen … (Ausgangslage)“ (Zeile 241–248, Rückkehr Zeile 242);
- dritter Fall `contacts_drafts_test.dart`, „der Prüfzweig selbst: …“ (Zeile 257, `if (ContactFlags.enabled) return;` Zeile 258);
- Ausnahme 4 (Zeile 218).

Dass beide Flags `true` sind, belegt der grüne Test „Kontakte und Kassenbuch sind freigeschaltet …“ in `docs_consistency_test.dart`.

**B-2 Rot-Grün des Wächters (AC-004; Issue 3 Nr. 1 und 2):**
- Rot-Lauf im Worktree `w3016bd43` (B-0 Nr. 1): `cp test/tool/removed_paths_test.dart /tmp/fn709/w3016bd43/test/tool/`, danach `git -C /tmp/fn709/w3016bd43 status --porcelain` genau `?? test/tool/removed_paths_test.dart`. Dann im Worktree `flutter test test/tool/removed_paths_test.dart`.
- Erwartet: Zählzeile `+2 -2: Some tests failed.`, Exit ungleich 0.
  - T1 rot mit genau 20 Einträgen:
    - 18 lesende Dateien: die 8 zu löschenden und die 10 gekürzten;
    - `test/architecture_contacts_test.dart: store/privacy`;
    - `integration_test/store_screenshots_test.dart: store/screenshots`.
  - T2 rot mit `[/store/, /docs/export-compliance/]`.
  - T3 und T4 grün. Sie prüfen den Wächter selbst und hängen nicht vom Fix ab (O-6, O-7).
- Grün-Lauf im Haupt-Arbeitsbaum nach dem Fix: derselbe Befehl, `+4: All tests passed!`.
- Hinweis für den Bericht: Die Prüfer zu Fassung 5 haben `+0 -2` für eine Datei mit zwei Tests nachgestellt; der Unterschied zu `+2 -2` sind allein T3 und T4.

**B-3 Selbstschutz und Grenzfälle des Musters (AC-003, AC-005):**
1. `grep -nE 'store/(privacy|metadata|drafts|screenshots)|docs/export-compliance|/store/' test/tool/removed_paths_test.dart` gibt nichts aus, Exit 1. Das deckt auch den Kommentarblock ab.
2. Lokaler Lauf ohne Selbstausnahme:
   - Sicherungskopie nach `/tmp/fn709/`,
   - Zeile `if (path == _self) continue;` auskommentieren,
   - Lauf: T1 grün,
   - Datei aus der Kopie zurückspielen, `diff` gegen die Kopie leer.
3. Grenzfälle ohne Treffer auf dem Stand mit Fix. T4 prüft sie an Probetexten; der grüne T1 belegt sie an den echten Dateien, dazu ein Grep, dass sie vorkommen:
   - `grep -n 'play.google.com/store/apps' test/features/settings_recommend_test.dart` mit Treffern;
   - Pfade wie `test/store/docs_consistency_test.dart` und der Ordner `test/store/` selbst (vorhanden; Vorkommen hinter `test/` in Testquellen, falls vorhanden, sind durch den Lookbehind ausgenommen).
4. Wegwerf-Probe mit echter Datei (AC-005, letzter Punkt; T4 ersetzt sie nicht, weil T4 weder Dateiliste noch Meldung prüft):
   - eine Datei unter `test/` wählen, die weder im Diff noch lokal geändert ist (`git status --porcelain -- test/support/text_norm.dart` leer);
   - Kopie nach `/tmp/fn709/`, dann `printf '\n// %s\n' 'store/privacy/x.md' >> test/support/text_norm.dart`;
   - Lauf: T1 rot mit genau `test/support/text_norm.dart: store/privacy`;
   - Datei aus der Kopie zurückspielen, `git diff --exit-code -- test/support/text_norm.dart`, Exit 0.
5. Rot-Gegenproben der Selbstprüfungen (einmalig lokal, nicht eingecheckt; STD-TEST-02 für T3 und T4), je mit Sicherungskopie der Wächter-Datei und Rückspielen:
   - T3: eine Kommentarzeile mit einem der Präfixe als ein Literal anhängen (`printf '\n// %s\n' 'store/drafts' >> test/tool/removed_paths_test.dart`) ⇒ T3 rot mit genau dieser Zeichenfolge; T1 bleibt grün (Selbstausnahme). Das zeigt, was T3 über T1 hinaus leistet.
   - T4: im Ausdruck von `_hit` den Lookbehind `(?<!test/)` entfernen ⇒ T4 rot an `test/` + `store/privacy_policy_x_test.dart`.
   - Nach jeder Probe `diff` gegen die Sicherungskopie leer.

**B-4 Grenzfälle T2:** Jede Probe läuft mit Sicherungskopie von `.gitignore` und Rückspielen; am Ende `git diff .gitignore` gleich dem Soll aus G1.
- (a) Zeile `/docs/export-compliance/` entfernen ⇒ rot, Meldung nennt nur diese Zeile.
- (b) `/store/` durch `store/` ersetzen ⇒ rot.
- (c) `/store/` durch `/store/  ` (Leerraum am Ende) ersetzen ⇒ grün.

**B-5 Rot-Gegenproben der Ersatztests (einmalig lokal, nicht eingecheckt):**
- AC-006: einen Begriff in `_terms['de']` verfälschen ⇒ „de …“ rot mit Sprache und Begriff.
- AC-007: `'Moderatoren'` → `'Moderatorinnen'` ⇒ rot.
- AC-008, zwei Fälle mit Probetext:
  - Testkörper vorübergehend auf `t('privacyPublisherBody') + ' a@b.de'` ⇒ rot (zwei Adressen);
  - die erwartete Einmaligkeit gegen `raw + raw` prüfen ⇒ rot (doppelt im ARB).
- AC-009: Probesatz auf „Deine Kontakt-ID“ ⇒ rot.
- AC-010: eine Erwartung vertauschen ⇒ rot.

Nach jeder Probe Rückspielen aus der Kopie und `git diff` auf den Soll-Stand.

**B-6 `.gitignore` (AC-024, AC-025; Fassung 5, Abschnitt 3):**
1. `git diff 3016bd43 -- .gitignore` zeigt nur die fünf angehängten Zeilen (Leerzeile, 2 Kommentare, 2 Muster), Wortlaut wie G1.
2. `git check-ignore -v store/graphics/x.png docs/export-compliance/x.md`. Erwartet `.gitignore:83:/store/	store/graphics/x.png` und `.gitignore:84:/docs/export-compliance/	docs/export-compliance/x.md`, Exit 0.
3. `git check-ignore -v test/store/play_screenshots_test.dart lib/data/platform/store_launcher.dart; echo $?`: keine Ausgabe, `1`.
4. Zusätzlich, weil der Standardmodus eingecheckte Dateien nie meldet: `git check-ignore --no-index -v test/store/play_screenshots_test.dart lib/data/platform/store_launcher.dart; echo $?`: keine Ausgabe, `1`.
5. `git ls-files -ci --exclude-standard`: leer.

**B-7 Dokumentation (AC-026 bis AC-034):**
1. Grep je Vermerk aus dem Dokumentationsplan.
2. `grep -n '^MARKE: ' docs/ENTSCHEIDUNGEN.md` zeigt dieselben sechs Zeilen wie vorher (Vergleich mit `git show 3016bd43:docs/ENTSCHEIDUNGEN.md`).
3. Überholte Sätze (Fassung 5, Prüfverlauf und „Ebenfalls geändert“ Nr. 1 bis 5; Hinweise der Prüfer zu Fassung 5) kommen weder im Abschnitt E-116 noch im Hinweis in `docs/STORE.md`, in der Codetestplan-Zeile #709 oder im PR-Text vor: `grep -nE 'nicht entschieden|nimmt .store/. nicht aus|keine Eingabe mehr|ins Repository zurückkehrt|neuen Ablageort|früheren Ablageort|bis zum Merge|Gesprächsleiste'` über diese Texte: leer.
4. Die sieben Punkte und der Satz zu den Herausgeber-Angaben in E-116 stimmen Zeichen für Zeichen mit D1 überein (Sichtvergleich gegen Fassung 4, 2.6 und den Hinweis der Prüfer zu Fassung 3).
5. `git diff 3016bd43 -- Sprint/` leer.
6. Grüne Läufe der doku-gebundenen Tests:
   - `test/store/docs_consistency_test.dart`,
   - `test/features/privacy_full_policy_link_test.dart`,
   - `test/docs/testplan_1_56_test.dart`,
   - `test/architecture_contacts_test.dart`,
   - `test/l10n/{read_receipts_claim,restore_chat_claim,private_events_claim,cash_book_claims,anniversaries_claim,avatar_photo_claims}_test.dart`.

**B-8 Pflichtteil und Zahlen (AC-038, AC-039, NFR):**
1. `flutter analyze`: „No issues found!“
2. `flutter test 2>&1 | tail -3`: 0 fehlgeschlagen, 0 Ladefehler.
3. Zahlenbilanz (wird nicht vorausgesetzt, sondern je Datei aus `before.json`/`after.json` abgeleitet):
   - Zugänge: 11 neue Tests (AC-001, AC-002, AC-003, AC-005 im Wächter; AC-006 ×2, AC-007, AC-008 ×2, AC-009, AC-010), dazu 6 wieder ladende Tests aus `cash_book_claims_test.dart` und 1 vorher roter, jetzt grüner Test in `avatar_photo_claims_test.dart`: **+18 bestanden**. Gegenüber dem Entwurf mit zwei Wächter-Tests sind das 2 mehr (T3, T4).
   - Abgänge bei den bestandenen: keine, weil alle entfallenden Tests vorher rot waren oder in nicht ladenden Dateien lagen. Die 70 Fehlschläge fallen weg.
   - **Lokal** (Vorher-Zahl B-0 Nr. 4: `+4972 ~130 -70`): erwartet **+4990 ~130 -0**, Übersprungene unverändert.
   - **Gegen die CI-Referenz** (4950/70): erwartet **4968 bestanden** im CI-Lauf des PR.
   - Abweichung der lokalen Vorher-Zahl von 4950 (+22 bestanden, gleich viele Fehlschläge): Der Tester begründet sie, nicht vorausgesetzt. Weg: die Ergebnisse je Datei aus dem Log des CI-Laufs 48256372501 (`gh run view 48256372501 --log`, nur lesen) mit einem lokalen JSON-Lauf der ganzen Suite vergleichen und die Dateien nennen, in denen die 22 Tests liegen, samt Grund (z. B. plattform- oder umgebungsabhängige Tests, Übersprungene). Gleich viele Fehlschläge (70) sprechen dafür, dass die Abweichung außerhalb der 18 betroffenen Dateien liegt und die lokalen Ordner (B-0 Nr. 3) die Vorher-Messung nicht beeinflusst haben; das ist ein Hinweis, kein Beleg. Ist die Ursache nicht feststellbar, wird das im Bericht als offen vermerkt und nicht als begründet gezählt.
4. Budget:
   - `time flutter test test/tool/removed_paths_test.dart` dreimal; die Testzeit aus der Reporterausgabe für alle vier Tests liegt unter 5 s;
   - `find test integration_test -name '*.dart' | wc -l`;
   - größte Datei per `find test integration_test -name '*.dart' -exec ls -l {} + | sort -k5 -n | tail -1`. Daraus folgt das Speicherargument: höchstens eine Datei im Speicher.
5. CI-Job `build` auf dem PR grün.

**B-9 Kein Übergriff (AC-040, AC-012, AC-023):**
1. `git diff --name-status 3016bd43`: genau 34 Einträge (8 `D`, 2 `A`, 24 `M`) aus „Erwartete Änderungsbereiche“.
2. `git diff 3016bd43 -- test integration_test | grep -nE '^\+.*(skip:|\.skip\b|existsSync)'`: leer.
3. `git diff --name-only 3016bd43 -- tool .github .claude .githooks Sprint lib`: leer. `.quality/` enthält nur die Run-Dateien des Orchestrators.
4. `git diff 3016bd43 -- test/architecture_contacts_test.dart integration_test/store_screenshots_test.dart`: nur Kommentarzeilen.
5. `git diff --cached --name-only`: nur eigene Dateien, nichts unter `store/` oder `docs/export-compliance/`.
6. Vor dem Commit `git diff --name-only` (Arbeitsbaum gegen Index) für die 34 eigenen Dateien leer; insbesondere ist `test/tool/removed_paths_test.dart` in der Fassung mit vier Tests und Kommentarblock gestaged (heute `AM`).

## Dokumentationsplan

Kein TSDoc (kein exportiertes Symbol geändert). Kein CHANGELOG (das Projekt führt keinen). Statt eines ADR gilt E-116 in `docs/ENTSCHEIDUNGEN.md` (Projektkonvention). Commit nach Conventional Commits, z. B. `fix(test): #709 Tests zu entfernten Ordnern entfernen, Wächter und .gitignore`. PR mit `Closes #709`; einen Plattform-Pflichtschritt gibt es nicht. Die Kopfkommentare der neuen und gekürzten Testdateien erklären das Warum (STD-DOC-05).

In allen Dokumenten gilt: Nur die genannten Stellen ändern sich; der übrige Text bleibt Zeichen für Zeichen.

**Zählung der Wächter-Tests in Dokumenten.** E-116 (D1) und der Codetestplan (D10) beschreiben T1 und T2 als Kern des Wächters, wie AC-026 (f) und AC-034 es verlangen. E-116 nennt keine Gesamtzahl („Der erste Test …“, „Der zweite Test …“) und bleibt im Wortlaut des Issues; T3 und T4 kommen dort nicht vor. Der Codetestplan nennt T1 und T2 als Kern und T3, T4 ausdrücklich nur als Selbstprüfungen, damit die Zeile nicht „2 Tests“ für eine Datei mit vier Tests behauptet. Das Verhältnis zu den Anforderungen steht unter O-6.

**D1 `docs/ENTSCHEIDUNGEN.md`** (AC-026; Issue Fassung 4, 2.6, Fassung 5, 2.6 und „Ebenfalls geändert“ Nr. 1 und 2). Nummer: nächste freie, heute E-116 (letzte: E-115, Hinweis der Prüfer zu Fassung 5). Am Dateiende, nach dem letzten Punkt von E-115 („- **Nachtrag Android (2026-12-02, Issue #666):** …“), folgt eine Leerzeile und dann der folgende Eintrag. Er ist verbindlich. Die Punkte „Entscheidung“, „Kein Test prüft mehr“, „Weiter geprüft“, „Zu den drei Fragen des Issues“, „Ältere Einträge“ und „Neuer Wächter“ geben den Wortlaut des Issues wieder; angepasst sind nur Querverweise auf Abschnitte des Issues (etwa „(2.5)“, „aus 2.5“), die im Protokoll keinen Bezug hätten. Die Zuordnung steht unter dem Block.

```
## E-116 Store-Texte, Datenschutzerklärung und Exportunterlagen nur lokal, Tests zu diesen Dateien entfallen (2026-12-12, Issue #709, Entscheidungen des Herausgebers)

- **Frage:** `flutter test` scheitert auf `main` (CI-Lauf 48256372501, Stand `650d7aa8`: 4950 bestanden, 70 fehlgeschlagen), weil 18 Testdateien aus `store/` und `docs/export-compliance/` lesen; `4e5ee067` löscht `docs/export-compliance/` (5 Dateien), `650d7aa8` löscht `store/` (120 Dateien). Wo liegen die Dateien künftig, was ersetzt die Prüfungen, und was wird aus den Werkzeugen?
- **Entscheidung (Herausgeber):** Entscheidungen des Herausgebers vom 09.12.2026: Das Löschen von `store/` und `docs/export-compliance/` ist Absicht. **Die Tests entfallen mit den Dateien.** Entscheidung vom 10.12.2026: `docs/export-compliance/` (Unterlagen zur Verschlüsselungsdeklaration, ANSSI) bleibt nur lokal beim Herausgeber und wird über `.gitignore` vom Repository ausgeschlossen. Entscheidung vom 11.12.2026 (R2 in #636): Store-Texte, Release Notes und Datenschutzerklärung liegen künftig nur lokal beim Herausgeber, wie schon `docs/export-compliance/`. Maßgeblich nach außen ist die veröffentlichte Erklärung auf der Website (`lib/domain/privacy_policy_links.dart`). `store/` und `docs/export-compliance/` liegen nicht mehr im Repository, die Wächter entfallen mit den Dateien (#709); `.gitignore` schließt `/store/` und `/docs/export-compliance/` aus.
- **Kein Test prüft mehr:**
  1. Gleichlauf der deutschen und englischen Datenschutzerklärung (Abschnitte, Zahlen, Stand).
  2. Abgleich der Erklärung mit den App-Texten (Herausgeber-Angaben, Meldungen, Kassenbuch, Avatar-Foto, Lesebestätigung, Geburts- und Gedenktage, zuletzt geöffnetes Gespräch, Avatar-Wahl als Metadatum).
  3. Store-Beschreibungen und Release Notes gegen den Code (`CashBookFlags`, `AvatarPhotoFlags`, aktuelle Version, Längen 500/4000, Wortregeln, Begriffe „Benutzer-ID“ und „Notfall-Schlüssel“, keine Zusage „nur auf dem Gerät“).
  4. Review-Notizen: zitierte Beschriftungen stehen so in der App.
  5. Play-Bilderpaket: Dateien, Format, Größe.
  6. Exportunterlagen nennen das Avatar-Foto.
  7. Übernahme der Kontakt-Entwürfe.

  Name, Anschrift mit Land und die Kontaktadresse des Herausgebers im App-Text werden nicht mehr gegen eine Quelle geprüft; der Ersatztest bindet nur „genau eine E-Mail-Adresse“.
- **Weiter geprüft:** die App-Texte selbst (alle `privacy*`-Zusicherungen der Claim-Tests, `privacy5Body` zu den Meldungen, `eventReadOnly`), `docs/STORE.md`, `README.md`, `Concept.md`, die Play-Überschriften.
- **Zu den drei Fragen des Issues:** (1) Store-Texte, Release Notes, Datenschutzerklärung (Entscheidung vom 11.12.2026, R2 in #636) und Exportunterlagen (Entscheidung vom 10.12.2026) liegen nur lokal beim Herausgeber; beide Ordner sind in `.gitignore` ausgeschlossen. Maßgeblich nach außen ist die veröffentlichte Datenschutzerklärung (Adressen in `lib/domain/privacy_policy_links.dart`). (2) Die Wächter entfallen, einen Ersatz für den Abgleich zwischen App-Text und Erklärung gibt es nicht. (3) Die Werkzeuge bleiben im Repository unverändert, `tool/build_export_pdfs.py` liest den lokalen, nicht versionierten Ordner.
- **Ältere Einträge:** Ältere Einträge, die auf diese Pfade oder Tests verweisen, beschreiben den damaligen Stand und werden nicht nachgezogen.
- **Neuer Wächter:** `test/tool/removed_paths_test.dart`. Der erste Test liest alle `*.dart` unter `test/` und `integration_test/` (rekursiv), sich selbst ausgenommen, und erwartet, dass keine Datei eine der fünf Zeichenfolgen enthält: `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`. Der Wächter trifft auch Kommentare; ein vorangestelltes `test/` zählt nicht. Verweise auf frühere Dateien stehen deshalb nur mit Dateinamen ohne Ordner. Der zweite Test, „#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen“, erwartet in `.gitignore` je eine Zeile, die nach Abschneiden von Leerraum genau `/store/` bzw. genau `/docs/export-compliance/` lautet. Die Suchmuster und beide erwarteten Zeilen sind im Wächter aus zwei Teilen zusammengesetzt, damit er sich nicht selbst trifft, falls die Selbstausnahme einmal wegfällt. Die Meldung nennt Datei, Muster bzw. fehlende Zeile und #709.
  - **Kein Test auf das Fehlen der Ordner im Arbeitsverzeichnis:** `tool/make_icons.py` und `tool/preview/compose_store_images.py` legen `store/graphics/` bzw. `store/screenshots/android` lokal an, und der Herausgeber führt beide Ordner lokal; ein Test auf das Fehlen der Ordner wäre dort rot, obwohl nichts eingecheckt ist. Das Einchecken verhindert stattdessen `.gitignore`, geprüft vom zweiten Wächter-Test.
  - **Bewusste Grenzen:** Der Wächter erkennt nur diese fünf Präfixe, keine anderen fehlenden Pfade und keine Pfade, die aus Variablen zusammengesetzt werden; er liest nur `*.dart` (heute nennt unter `test/` und `integration_test/` keine andere Dateiart diese Pfade). Für beide Ordner verhindert der `.gitignore`-Eintrag das versehentliche Einchecken; ein absichtliches `git add -f` erkennt der Wächter nur, wenn ein Test unter `test/` oder `integration_test/` wieder auf einen der fünf Präfixe verweist.
```

Herkunft der Punkte (für Review und Code-Gate, nicht Teil des Eintrags):

| Punkt in E-116 | AC-026 | Quelle im Issue |
|---|---|---|
| Frage | – | Fassung 4, 1. Ursache (Zahlen nach dem Hinweis der Prüfer zu Fassung 3, Nr. 2 ohne „alle `PathNotFoundException`“) |
| Entscheidung | (a) | Fassung 4, Kopf („Entscheidungen des Herausgebers vom 09.12.2026“, „Neue Entscheidung … vom 10.12.2026“) und 2.6 („Entscheidung des Herausgebers vom 09.12.2026, `store/` und `docs/export-compliance/` liegen nicht mehr im Repository, die Wächter entfallen mit den Dateien (#709)“); Fassung 5, Kopf („Neue Entscheidung … vom 11.12.2026 (R2 aus #636)“) |
| Kein Test prüft mehr, Punkte 1 bis 7 | (b) | Fassung 4, 2.6, Wortlaut der sieben Punkte; Fassung 5, 2.6: „bleibt wie in Fassung 4“ |
| Satz zu Name, Anschrift, Kontaktadresse | (b) | Hinweis der Prüfer zu Fassung 3, „Liste ‚kein Test prüft mehr‘“ |
| Weiter geprüft | (c) | Fassung 4, 2.6 |
| Zu den drei Fragen, (1) | (d) 1 | Fassung 5, 2.6, Wortlaut der neuen Antwort (ersetzt „ein neuer Ablageort … ist nicht entschieden“) |
| Zu den drei Fragen, (2) und (3) | (d) 2, 3 | Fassung 4, 2.6 |
| Ältere Einträge | (e) | Fassung 4, 2.6, letzter Satz |
| Neuer Wächter, Beschreibung | (f) | Fassung 4, 2.4 (Punkte 1 bis 4); Fassung 5, 2.4 (zweiter Test); Hinweis der Prüfer zu Fassung 3, „Wächter-Muster“ (vorangestelltes `test/`) |
| Kein Test auf das Fehlen der Ordner | (f) | Fassung 5, „Ebenfalls geändert“ Nr. 1, Wortlaut; ohne „(2.5)“ |
| Bewusste Grenzen | (f) | Fassung 4, 2.4, „Bewusste Grenzen“ bis „diese Pfade)“; danach Fassung 5, „Ebenfalls geändert“ Nr. 2, Wortlaut; „aus 2.5“ entfällt |

Verbindlich für D1:
- Die Punkte (a) bis (f) aus AC-026 sind mit dem Block vollständig enthalten.
- Keine Zeile beginnt mit `MARKE: ` (`architecture_contacts_test.dart`, Test „Freigabemarken … genau einmal“).
- Das Wort „Gesprächsleiste“ kommt nicht vor (`docs_consistency_test.dart`, Test „„Gesprächsleiste“ gilt nicht mehr als Gegenwartsbegriff“ liest auch `docs/ENTSCHEIDUNGEN.md`).
- Keiner der überholten Sätze aus Fassung 5 kommt vor (B-7 Nr. 3).
- Die zusätzlichen Grenzen des Entwurfs (jedes Vorkommen hinter `test/` geht durch, auch hinter `integration_test/`; Test 2 prüft die Zeilen, nicht ihre Wirkung, keine spätere Negation) stehen nicht in E-116, sondern im Kopfkommentar von N1 und unter Risiken (R3, R6). Sie gehen über den Wortlaut des Issues hinaus, widersprechen ihm nicht.
- Die Selbstprüfungen T3 und T4 stehen nicht in E-116 (Wortlaut nach AC-026 (f)). E-116 nennt keine Gesamtzahl der Tests und bleibt damit zutreffend (O-6).

**D2 `docs/STORE.md`** (AC-027; Fassung 4, 2.6; Fassung 5, 2.6 und „Weitere Stellen“; Hinweise der Prüfer zu Fassung 3 und 5). Zwischen Zeile 1 („# Veröffentlichung in Google Play und App Store“) und der Leerzeile vor „Stand: 2026-12-04. …“ wird eingefügt (Leerzeile davor). Es ist nur dieser eine Hinweis (Hinweis der Prüfer zu Fassung 5); die Sätze zu entfallenen Tests im Dokument (u. a. Zeile 30 und 31) deckt er ab:

```
> **Hinweis (#709, E-116):** Die Ordner `store/` und `docs/export-compliance/` liegen seit dem 09.12.2026 nicht mehr im Repository, sondern nur lokal beim Herausgeber, und sind in `.gitignore` ausgeschlossen. Die Pfadangaben in diesem Dokument beschreiben den lokalen Ablageort. Die im Dokument genannten Tests zu diesen Dateien sind entfallen. Nach außen maßgeblich ist die veröffentlichte Datenschutzerklärung auf der Website; die Angabe „(maßgeblich)“ bei der deutschen Erklärung bezieht sich nur noch auf die lokale Vorlage. `tool/make_icons.py` und `tool/preview/compose_store_images.py` schreiben ihre Ausgaben unter `store/` lokal, eingecheckt wird davon nichts.
```

Der übrige Text bleibt Zeichen für Zeichen, weil mehrere Tests Wendungen aus `docs/STORE.md` verlangen (Issue 2.6, Stand der Zeilen heute): `anniversaries_claim_test:58`, `read_receipts_claim_test:100`, `cash_book_claims_test:147`, `avatar_photo_claims_test:139`, `docs_consistency_test:193–208` (Kassenbuch-Zeile, Lesestatus, Gedenktage, Abschnitt 4b), `privacy_full_policy_link_test:148–151` (beide Website-Adressen in Backticks).

**D3 `README.md`** (AC-028; Issue 2.6):
- Abschnitt „## Release“, heute Zeile 151: „[`docs/STORE.md`](docs/STORE.md); contents of the listings under `store/`. Release bundles:“ wird zu „[`docs/STORE.md`](docs/STORE.md). Release bundles:“. Der Satz lautet dann „Preparation for … checklists): [`docs/STORE.md`](docs/STORE.md).“
- Abschnitt „## Own server, privacy“, heute Zeile 157: „- [Privacy policy / Datenschutzerklärung (Deutsch)](store/privacy/privacy-policy.de.md) for iOS, macOS, Windows,“ wird zu:
  > `- Privacy policy (published on the website): [Datenschutzerklärung (Deutsch)](https://familynexus.inneso.de/datenschutz.html) and [English translation](https://familynexus.inneso.de/en/datenschutz.html), for iOS, macOS, Windows,`
  >
  > Die Folgezeile 158 bleibt unverändert. Die Adressen sind dieselben wie in `lib/domain/privacy_policy_links.dart:5,8`.
- Die von `docs_consistency_test.dart:41,176` und `private_events_claim_test` verlangten bzw. verbotenen Wendungen sind davon nicht berührt.

**D4 `docs/ARCHITEKTUR.md`** (AC-029; Issue 2.6). Abschnitt „## Kontakte und Gruppen (…)“, heute Zeile 119. Der Halbsatz „die Store-Texte und die Datenschutzerklärung sind übernommen (`store/metadata/`, `store/privacy/`), `store/drafts/1.3.0-kontakte/` ist nur noch der Entwurfsstand (der Entwurf für `docs/STORE.md` darin ist noch offen)“ wird ersetzt durch „die Store-Texte und die Datenschutzerklärung liegen nicht mehr im Repository (#709)“. Das folgende „, die In-App-Datenschutzerklärung zeigt …“ bleibt. „Grenzen“ (Zeile 119) und „freigeschaltet“ (Überschrift Zeile 116) bleiben im Abschnitt; „in Entwicklung“, „liegen als Entwurf“ und „ContactFlags.enabled == false“ kommen nicht vor (`docs_consistency_test.dart:116–133`).

**D5 `docs/TESTPLAN_KONTAKTE.md`** (AC-030; Issue 2.6), Abschnitt „## 7. Freigabe (Herausgeber)“:
- Zeile 101: „… Entwurf `store/drafts/1.3.0-kontakte/STORE.md.contacts.md`).“ wird zu „… Entwurf `store/drafts/1.3.0-kontakte/STORE.md.contacts.md`, entfällt seit #709 (Dateien und Tests nicht mehr im Repository)).“
- Zeile 104: Am Ende wird angehängt: „ Entfällt seit #709 (Dateien und Tests nicht mehr im Repository).“
- Zeile 105: „`release_notes_test`, `privacy_policy_parity_test`: Datum und Zahlen)“ wird zu „`release_notes_test` und `privacy_policy_parity_test` (beide: entfällt seit #709 (Dateien und Tests nicht mehr im Repository)): Datum und Zahlen)“. `test/l10n/*_claims_test.dart` und `metadata_claims_test` bleiben ohne Vermerk (Issue: „bestehen weiter“).

**D6 `docs/KONTAKTE.md`** (AC-030; Issue 2.6):
- Zeile 58 (B11): Erste Zelle „`store/metadata/*/review_notes.txt`, Datenschutz, STORE.md“ wird zu „`store/metadata/*/review_notes.txt` (entfällt seit #709 (Dateien und Tests nicht mehr im Repository)), Datenschutz, STORE.md“.
- Zeile 536 und 538: In der Spalte „Stand (K6)“ wird je am Zellenende angehängt: „; entfällt seit #709 (Dateien und Tests nicht mehr im Repository)“. Zeile 536 nennt `store/metadata`, `review_notes_test`, `store/drafts`; Zeile 538 nennt `store/privacy` und die Entwürfe.
- Das Wort „Gesprächsleiste“ kommt nicht hinzu (`docs_consistency_test.dart`).

**D7 `docs/OFFEN.md`** (AC-031; Issue 2.6). Heute Zeile 38–39: „(`docs/STORE.md` und `store/` sind noch iPhone-only und unverändert)“ wird zu „(`docs/STORE.md` ist noch iPhone-only und unverändert; `store/`: nicht mehr im Repository (#709))“.

**D8 `User E2E Test/Testplan_FamilyNexus.md`** (AC-032; Issue 2.6, Hinweise der Prüfer zu Fassung 3):
- Zeile 3: „**Planversion: 1.66** (04.12.2026)“ wird zu „**Planversion: 1.67** (12.12.2026)“. Der Rest der Zeile bleibt.
- G-03 (Zeile 267): `| G-03 | – | **Entfallen (#709):** früher `flutter test test/store/review_notes_test.dart` (Review-Notizen gegen die App, #13); der Test ist mit den Review-Notizen aus dem Repository entfernt (E-116) | entfällt | | – | |`. Die Schrittnummer bleibt stehen.
- G-06 (Zeile 270): „`store/metadata/ios/review_notes.txt` (bzw. `macos/`) Schritt für Schritt in der App nachvollziehen“ wird zu „die beim Store eingereichten Review-Notizen (liegen beim Herausgeber; iOS bzw. macOS) Schritt für Schritt in der App nachvollziehen; ohne diese Vorlage ist der Schritt nicht ausführbar und gilt dann als nicht getestet“. Der Rest der Zeile bleibt.
- B-19 (Zeile 160), alle drei Stellen:
  - (a) „(#296; dieselben Aussagen stehen in der Store-Fassung `store/privacy/privacy-policy.*.md`, Test `privacy_policy_notifications_test.dart`)“ wird zu „(#296; den App-Text prüft `test/l10n/notifications_claim_test.dart`)“.
  - (b) „die Store-Fassungen `store/privacy/privacy-policy.de.md` und `.en.md` tragen „Stand: 2. Dezember 2026“ bzw. „Last updated: 2 December 2026““ wird zu „die veröffentlichte Datenschutzerklärung (Adressen aus `lib/domain/privacy_policy_links.dart`, de und en) nennt einen Stand; der Tester notiert den dort angegebenen Stand, statt ein Datum vorauszusetzen (ist die Seite nicht abrufbar, gilt dieser Teil als nicht getestet)“.
  - (c) „(Name, Anschrift und E-Mail für Datenschutzanfragen wie in der Store-Fassung)“ wird zu „(Name, Anschrift und E-Mail für Datenschutzanfragen wie in der veröffentlichten Datenschutzerklärung; ist die Seite nicht abrufbar, gilt dieser Vergleich als nicht getestet)“.
- I-34 (Zeile 387): „Die Datenschutzerklärung der Store-Seite (`store/privacy/privacy-policy.de.md` und `.en.md`) trägt „Stand: 2. Dezember 2026“ bzw. „Last updated: 2 December 2026“.“ wird zu „Die veröffentlichte Datenschutzerklärung (Adressen aus `lib/domain/privacy_policy_links.dart`, de und en) nennt einen Stand; der Tester notiert den dort angegebenen Stand, statt ein Datum vorauszusetzen (ist die Seite nicht abrufbar, gilt dieser Teil als nicht getestet).“
- Abdeckungsmatrix (Hinweis der Prüfer zu Fassung 3, „Weitere Doku-Stellen“):
  - Zeile 502: „| G-03, G-06, G-07 |“ wird zu „| G-03 (entfallen (#709)), G-06, G-07 |“.
  - Zeile 567: „| TC-15 | G-03, G-06 |“ wird zu „| TC-15 | G-03 (entfallen (#709)), G-06 |“.
- Anhang E, neue Zeile direkt nach P-111 (Zeile 733):
  > `| P-112 | G-03, G-06, B-19, I-34, Abdeckungsmatrix | Store-Texte, Review-Notizen und Datenschutzerklärung liegen seit #709 nicht mehr im Repository (nur lokal beim Herausgeber, E-116); der Plan verwies auf Pfade unter `store/` und auf entfernte Tests | G-03 als entfallen gekennzeichnet, die Schrittnummer bleibt; G-06 nennt die beim Store eingereichten Review-Notizen beim Herausgeber, ohne diese Vorlage nicht getestet; B-19 nennt für die Meldungen `test/l10n/notifications_claim_test.dart`, Stand sowie Name, Anschrift und E-Mail gelten gegen die veröffentlichte Erklärung (Adressen aus `lib/domain/privacy_policy_links.dart`), der Tester notiert den Stand; I-34 wie B-19 für den Stand; Abdeckungsmatrix: G-03 entfallen. Unverändert: P-93, P-111 und die Versionshistorie (Verlauf) |`
- Versionshistorie, neue Zeile direkt nach „| 1.66 | 04.12.2026 | …“ (Zeile 923):
  > `| 1.67 | 12.12.2026 | Basis `main` @ `3016bd43` + #709 | Store-Texte, Review-Notizen und Datenschutzerklärung nur lokal beim Herausgeber (#709, E-116, P-112): G-03 entfallen, G-06 mit der eingereichten Vorlage, B-19 und I-34 gegen die veröffentlichte Erklärung, Abdeckungsmatrix |`
- Unverändert bleiben P-93 (Zeile 717), P-111 (Zeile 733) und die Versionshistorie-Zeile 1.36 mit „Store-Fassung“ (Zeile 895).
- Keine neue Zeile enthält „KN1b“ (`testplan_1_56_test.dart`, Test 4c). `testplan_1_56_test.dart` lässt höhere Planversionen zu (Issue: Zeile 19).

**D9 `User E2E Test/Checkliste_Geraetenachtests.md`** (AC-033; Issue 2.6). Punkt „#119 K6 …“ (Zeile 58), Teil (3): „Entwürfe in `store/drafts/1.3.0-kontakte/` lesen, Altersfreigabe, Zielgruppe, Datensicherheit und Richtlinie 1.2 entscheiden, im Freigabe-PR übernehmen (Checkliste …)“ wird zu „Entwürfe in `store/drafts/1.3.0-kontakte/` lesen (entfällt seit #709), Altersfreigabe, Zielgruppe, Datensicherheit und Richtlinie 1.2 entscheiden, im Freigabe-PR übernehmen (entfällt seit #709) (Checkliste …)“. Die Teile (1) und (2) bleiben.

**D10 `User E2E Test/Codetestplan_Offene_Issues.md`** (AC-034; Fassung 4, 2.6; Fassung 5, „Weitere Stellen“: „nennt beide Wächter-Tests, also auch die zwei `.gitignore`-Zeilen“):
- Zeile 3: „Stand: 2026-12-04 (Einträge #655, #659, #635), zuvor …“ wird zu „Stand: 2026-12-12 (Eintrag #709), 2026-12-04 (Einträge #655, #659, #635), zuvor …“.
- Neue Zeile am Ende der Tabelle Gruppe A, nach „| #653 …“ (Zeile 74):
  > `| #709 Tests zu den entfernten Ordnern der Store-Texte und Exportunterlagen, Wächter und `.gitignore` (E-116) | `test/tool/removed_paths_test.dart`, Kern sind zwei Tests: T1 Testquellen ohne die fünf Präfixe (`*.dart` unter `test/` und `integration_test/`, außer dem Wächter; `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`; ein vorangestelltes `test/` zählt nicht), T2 die zwei `.gitignore`-Zeilen `/store/` und `/docs/export-compliance/`. Am Stand `3016bd43` T1 und T2 rot (T1 nennt 20 Dateien, T2 beide Zeilen), mit Fix grün. Dazu zwei Selbstprüfungen des Wächters, unabhängig vom Fix grün: T3 der Wächter enthält keines der Muster als Literal, T4 Grenzfälle der Trefferlogik. Ersatztests ohne entfernte Datei: `test/l10n/notifications_claim_test.dart` (`privacy5Body`), `test/l10n/wording_test.dart` (`eventReadOnly`), `privacy_summary_claims_test.dart` (`privacyPublisherBody`: genau eine E-Mail-Adresse), `terminology_test.dart` (Test 6), `test/store/play_screenshots_test.dart` (Reihenfolge) | Bewusste Grenzen siehe E-116 (nur diese fünf Präfixe, keine aus Variablen zusammengesetzten Pfade, nur `*.dart`; ein absichtliches `git add -f` erkennt der Wächter nur über einen Verweis in einer Testquelle); Wirkung von `.gitignore` belegt mit `git check-ignore`. Kein Test prüft mehr die Inhalte der lokalen Ordner (Liste in E-116). Pflichtteil `flutter analyze`, `flutter test`; kein Matrix-Ablauf, daher kein `tool/e2e.sh` | keiner |`
  >
  > Die Zeile enthält die fünf Präfixe nur in dieser Datei unter `User E2E Test/`, nicht unter `test/`; der Wächter liest sie nicht.
- Vermerke „Test seit #709 entfallen“, je direkt am betroffenen Test (bei Zeilen mit mehreren Tests nur am betroffenen Test):
  - Zeile 28 (#637): hinter `test/store/privacy_policy_contact_test.dart (…)` und hinter `test/store/privacy_policy_parity_test.dart`. Am Ende der Aufzählung `…, restore_chat_claim_test.dart` nachgezogen steht „(Stand-Datum dort: Test seit #709 entfallen)“.
  - Zeile 38 (#655): hinter `test/store/release_notes_test.dart (…)` und hinter `test/store/description_test.dart (#655)`.
  - Zeile 39 (#659): hinter „T5 Beschreibungen und Release Notes unter `store/metadata/**`“.
  - Zeile 40 (#635): hinter „`privacyPublisherBody` mit Name, Anschrift und E-Mail aus `store/privacy/privacy-policy.<lang>.md`, E-Mail je ARB genau einmal“ steht „(Test seit #709 entfallen; Ersatz: genau eine E-Mail-Adresse, je ARB genau einmal)“.
  - Zeile 44 (#486): hinter `test/store/store_wording_test.dart`.
  - Zeile 56 (#526) und Zeile 57 (#516): hinter `test/store/privacy_policy_parity_test.dart`.
  - Zeile 62 (#348): hinter `test/store/description_test.dart`.
  - Zeile 88 (#446): hinter `test/store/release_notes_test.dart (vorhanden, PR #474)`.
  - Zeile 89 (#447): hinter `test/store/privacy_policy_parity_test.dart` und hinter `privacy_policy_notifications_test.dart`.
  - Zeile 128 (#119): hinter „`contacts_drafts_test` (Entwürfe, Übernahmezweig)“.
- Zeile 61 (#349): Hinter `test/store/play_screenshots_test.dart` steht „(seit #709: Bildprüfung entfallen, Überschriften und Aufnahmedaten bleiben)“.
- Zeile 37 (#658): „Exportunterlagen (`docs/export-compliance/`)“ wird zu „Exportunterlagen (`docs/export-compliance/`, Ordner seit #709 nur lokal beim Herausgeber)“ (Q-02).

`Sprint/sprint_1.3.md` (Vorgabe des Herausgebers) und alle Verlaufsdokumente (Out of Scope) bleiben unverändert.

**D11 PR-Text** (kein Repository-Inhalt; Issue Abschnitt 3, 4, 5 und „Offen beim Herausgeber“ in der Fassung nach Fassung 5). Er enthält:
- **Ursache:** Issue 1 mit der Berichtigung der Prüfer zu Fassung 3, Nr. 2 („Alle 70 scheitern an einer fehlenden Datei oder einem fehlenden Ordner“: 52 `PathNotFoundException`, 18 `existsSync`-Fehler).
- **Änderungen:** Übersicht nach „Erwartete Änderungsbereiche“; Testnamen der neuen Tests mit AC-ID nach Q-01 (Abweichung vom Wortlaut des Issues, im PR genannt); Wächter mit zwei Kerntests und zwei Selbstprüfungen (Abweichung von „zwei Tests“, O-6); Kommentarblock zur Rückverfolgbarkeit (O-8); Vermerk in Codetestplan Zeile 37 nach Q-02.
- **Belege:** B-0 bis B-9 nach der Tabelle „Abschnitt 3 des Issues → Belegplan“; wirkungslose Tests nach B-1c; lokale Vorher-Zahl `+4972 ~130 -70` mit Begründung der Abweichung von 4950 (B-8 Nr. 3).
- **Risiken:** Fassung 4, 4. Risiken, mit diesen Ersetzungen und Ergänzungen aus Fassung 5:
  - Punkt 3 im Wortlaut von Fassung 5, „Ebenfalls geändert“ Nr. 3: „Beide Ordner können nur noch mit `git add -f` ins Repository zurückkommen. Geschieht das, fehlen die alten Prüfungen, ohne dass ein Test das meldet; der Eintrag in `docs/ENTSCHEIDUNGEN.md` ist die Stelle, an der das auffällt.“
  - Ergänzt (Fassung 5, 4.): der überholte Kommentar in `.github/workflows/release.yml:498`; „Wer `store/` künftig doch versionieren will, muss die Zeile in `.gitignore` und den Teil des zweiten Wächter-Tests entfernen; die Meldung nennt #709.“ (gilt ebenso für `docs/export-compliance/`, Fassung 4, 4.).
- **Bewusst ausgeschlossen:** Fassung 4, 5., letzter Punkt im Wortlaut von Fassung 5, „Ebenfalls geändert“ Nr. 4: „Der Ablageort ist entschieden (R2, 11.12.2026: nur lokal beim Herausgeber). Geschützt wird er nur über `.gitignore` und den zweiten Wächter-Test; einen Abgleich der lokalen Texte mit den App-Texten gibt es nicht (siehe Liste ‚kein Test prüft mehr‘).“ Dazu: `Sprint/sprint_1.3.md` bleibt nach Vorgabe des Herausgebers unverändert; Zeile 12 („`main` ist rot …; Behebung #709“) ist nach dem Merge überholt (Hinweis der Prüfer zu Fassung 5).
- **Offen beim Herausgeber:** `.claude/agents/review-consistency.md:19` (Fassung 3, Nr. 3); `docs/qg-auftraege-*.md`, Reihenfolge der Aufträge (Fassung 3, Nr. 4); Kommentar in `.github/workflows/release.yml:498` (Fassung 5, Nr. 5). Nicht übernommen werden Fassung 3, Nr. 1 (Ablageort, durch R2 entschieden) und Nr. 2 (`tool/build_export_pdfs.py`, durch die Entscheidung vom 10.12.2026 erledigt) (Hinweis der Prüfer zu Fassung 5).
- **Nach dem Merge:** Kommentare in #684, #685, #563 und #636 mit Verweis auf #709 (Issue 5.; nicht Teil dieses Laufs).
- Keiner der überholten Sätze (B-7 Nr. 3).

## Risiken

| # | Risiko | Gegenmaßnahme |
|---|---|---|
| R1 | Die Liste „kein Test prüft mehr“ im Wortlaut des Issues nennt nicht jede entfallende Prüfung ausdrücklich (O-1). Wer E-116 liest, sieht einzelne Lücken nicht. | E-116 übernimmt den Wortlaut, wie AC-026 (b) verlangt; die Lücke steht als O-1 beim Herausgeber. Die vollständige Liste der entfallenden Tests steht im PR-Beleg (B-1a, B-1b). |
| R2 | Die lokale Vorher-Zahl (`+4972 ~130 -70`) weicht von der CI-Zahl 4950/70 ab (+22 bestanden). Ob lokal Ordner `store/` oder `docs/export-compliance/` lagen, wurde bei der Messung nicht geprüft. | B-0 Nr. 3 holt die Lage nach. Die gleiche Zahl Fehlschläge spricht gegen einen Einfluss der Ordner. Die +22 werden je Datei gegen das CI-Log begründet (B-8 Nr. 3); ohne Begründung bleibt der Punkt im Bericht offen. Die Zählung je betroffener Datei läuft im Worktree ohne die lokalen Ordner (B-0 Nr. 5). Nach dem Fix liest kein Test die Ordner mehr, die Nachher-Zahl hängt nicht davon ab. |
| R3 | Der Lookbehind `(?<!test/)` lässt jeden Verweis durch, vor dem „test/“ steht (auch hinter `integration_test/`). | So von AC-001 und dem Hinweis der Prüfer zu Fassung 3 gewollt. Als Grenze im Kopfkommentar von N1 genannt; T4 hält das Verhalten fest. |
| R4 | Der Analyzer meldet benachbarte Literale in den Listen. | Der erlaubte Rückfall steht bei N1. Heute besteht `material_ui_guard_test.dart` mit demselben Muster. |
| R5 | Doku-Änderungen brechen doku-gebundene Tests (MARKE-Zeilen, „Gesprächsleiste“, Planversion, KN1b, URL-Backticks, README-Begriffe, Abschnitt „Kontakte und Gruppen“). | Wortlaute in D1 bis D10 sind darauf geprüft. B-7 lässt die gebundenen Tests einzeln laufen, B-8 die ganze Suite. |
| R6 | Test 2 toleriert führenden Leerraum, den git nicht ignoriert. Er sieht auch keine spätere Negation. | Von AC-002 so verlangt. Die Wirkung belegt B-6 mit `git check-ignore`, auch `--no-index`. Die Grenze steht im Kopfkommentar von N1. |
| R7 | Die Zahlenbilanz (erwartet lokal 4990, gegen CI 4968) weicht ab, etwa wenn ein entfallender Test vorher grün war. | Keine Vorgabe der Zahl. Ableitung je Datei aus dem JSON-Reporter (B-1b, B-8). Jeder vorher grüne entfallende Test muss in AC-013 bis AC-022 genannt sein, sonst ist das ein Befund. |
| R8 | Die Worktrees auf `3016bd43` und `96968b40` brauchen `flutter pub get`. | `--offline` mit dem lokalen Pub-Cache. Scheitert auch das: Namensliste aus dem CI-Lauf vor `650d7aa8` oder Lauf auf einem Klon; im Bericht vermerken, nicht als bestanden zählen. |
| R9 | Rot-Gegenproben und Wegwerf-Probe verändern versehentlich eingecheckte oder fremde Dateien. | Nur Dateien ohne lokale Änderungen (`git status --porcelain` leer) bzw. die eigene Wächter-Datei, Sicherungskopie in `/tmp/fn709/`, Rückspielen und `diff`/`git diff --exit-code` je Probe. Nie `git checkout --` auf Dateien mit möglichen Nutzeränderungen. |
| R10 | Wegfall von Prüfungen: Name und Anschrift im App-Text, die Erklärung und die Store-Texte sind ungeprüft (Issue 4.: „Die Abdeckung sinkt, und das ist gewollt, aber dauerhaft“). | Entscheidung des Herausgebers, in E-116 ausdrücklich gelistet. Die manuelle Prüfung gegen die veröffentlichte Erklärung steht in B-19 und I-34 (Testplan 1.67). |
| R11 | Die Teständerungen des Test-Agenten liegen schon im Arbeitsbaum und teils im Index; die Wächter-Datei ist im Index in einer älteren Fassung (`AM`). Ein Commit könnte die alte Fassung enthalten. | Vorher-Messungen und Rot-Lauf im Worktree (B-0, B-2). Vor dem Commit alle eigenen Dateien mit Pfad neu stagen und B-9 Nr. 6 prüfen. Das Design-Gate prüft den Teststand gegen N1, N2, E1, K1 bis K10, C1, C2. |
| R12 | T3 und T4 sind auf `3016bd43` grün und könnten als Prüfungen ohne Rot-Fall gelten (STD-TEST-02). | Ihre Rot-Fähigkeit belegen die Gegenproben B-3 Nr. 5. Sie sind als Selbstprüfungen benannt, nicht als Regressionstest des Fixes; Regressionstest sind T1 und T2 (O-7). |
| R13 | Der Kommentarblock wird als Testabdeckung missverstanden oder veraltet gegenüber dem Belegplan. | Der Block sagt selbst, dass Review und Beleg kein Test sind; maßgeblich sind Tabelle und Belegplan. Änderungen am Prüfverfahren im Gate ziehen die Zeile im Block nach (O-8). |

## Offene Punkte

Widersprüche oder Lücken zwischen Issue #709, dem test-first angelegten Teststand und `requirements.md` (freigegeben). Der Entwurf löst sie nicht selbst auf; er nennt die Fundstelle. Wo er sich einer Seite anschließen muss, um umsetzbar zu sein, sagt er es.

- **O-1 Liste „kein Test prüft mehr“ unvollständig gegenüber den entfallenden Tests.** Fundstelle: Issue Fassung 4, 2.6 (sieben Punkte); `requirements.md` AC-026 (b) übernimmt genau diese sieben Punkte. Nicht ausdrücklich genannt sind u. a.: US-Englisch der Erklärung und der Store-Texte (#326) sowie Website-Datenspeicher und Grenzen in der Erklärung (#486), `store_wording_test.dart`, heute Zeile 57–65; „englische Datenschutzerklärung: keine Zusage, ein eigener Server vermeide Metadaten“, `metadata_claims_test.dart`, heute Zeile 71; Aussagen der Erklärung selbst ohne Gegenstück im App-Text wie „Abschnitt 6 hält fest: kein Push-Dienst“, `privacy_policy_notifications_test.dart`, heute Zeile 89. Der frühere Entwurf hatte die Themenliste deshalb aus den Tests abgeleitet. Diese Fassung übernimmt den Wortlaut des Issues unverändert. Ob E-116 ergänzt wird, entscheidet der Herausgeber; ohne Wirkung auf Code und Tests.
- **O-2 Zahl der Wächter-Tests in Beleg 4 des Issues.** Fundstelle: Issue Fassung 4, Abschnitt 3 Nr. 4 („ein neuer Wächter-Test“), gegen Fassung 4, 2.4 und Fassung 5, 2.4 (zweiter Test) sowie `requirements.md` AC-039 („2 Wächter-Tests“) und AC-004 („2 von 2“). Der Teststand hat vier Tests (O-6); B-8 Nr. 3 zählt alle vier.
- **O-3 Bezugsstand der Belege.** Fundstelle: Issue Fassung 4, Abschnitt 3 Nr. 1 (`main` @ `bedc3825`) und Nr. 5 (`650d7aa8`), gegen `requirements.md` AC-004 und AC-036 (`3016bd43`, „inhaltsgleich mit `650d7aa8` für `test/`“) und Kontext, letzter Punkt (Vorgabe des Herausgebers). Der Entwurf misst auf `3016bd43` und belegt die Inhaltsgleichheit (B-0 Nr. 2).
- **O-4 Testnamen mit AC-ID.** Fundstelle: Issue 2.1 Nr. 2 und 3, 2.2, Fassung 5, 2.4 (Namen ohne Zusatz), gegen `requirements.md`, Namensregel und Q-01 (Zusatz „(AC-xxx)“). In den Anforderungen entschieden (Q-01); der PR nennt die Abweichung (D11). Kein Handlungsbedarf im Entwurf.
- **O-5 Sprintplan.** Fundstelle: Issue Fassung 4, 2.6 (`Sprint/sprint_1.3.md:54`, `:100`), Fassung 5, 2.6 und „Weitere Stellen“ (Zeilen 54, 91, 108, 151), gegen `requirements.md`, Out of Scope (Vorgabe des Herausgebers). Entschieden durch die Vorgabe; der PR nennt, dass Zeile 12 nach dem Merge überholt ist (D11).
- **O-6 Vier statt zwei Wächter-Tests.** Fundstelle: `requirements.md`, Umfang („Neuer Wächter `test/tool/removed_paths_test.dart` mit zwei Tests“); AC-004 („dann sind beide Tests rot“, „2 von 2 bestanden“); AC-039 („2 Wächter-Tests“); AC-034 („mit beiden Tests“); NFR Performance („beide Wächter-Tests zusammen unter 5 s“); Teststrategie (AC-003 per Grep oder Lauf, AC-005 per Wegwerf-Probe, kein eigener Test vorgesehen); Issue Fassung 5, Abschnitt 3 Nr. 1 und Prüfer zu Fassung 5 (`+0 -2`). Dagegen der Teststand: vier Tests, T3 (AC-003) und T4 (AC-005) zusätzlich. Der Entwurf beschreibt den Teststand, behandelt T1 und T2 als die zwei Tests im Sinne der Anforderungen und T3, T4 als Selbstprüfungen; erwartet werden deshalb `+2 -2` auf `3016bd43` und `+4` mit Fix (B-2), +18 statt +16 bestanden (B-8), das Budget für alle vier (strenger). E-116 nennt keine Gesamtzahl und bleibt im Wortlaut; der Codetestplan nennt T1, T2 als Kern und T3, T4 als Selbstprüfungen (D10). Ob die Zusatztests bleiben oder die Anforderungen angepasst werden, entscheiden Gate bzw. Herausgeber.
- **O-7 T3 und T4 ohne Rot-Fall auf dem Stand ohne Fix.** Fundstelle: STD-TEST-02 („schlagen ohne Implementierung fehl“) und `requirements.md`, Teststrategie („beide Tests rot (AC-004)“), gegen den Teststand: T3 und T4 prüfen Eigenschaften des Wächters selbst und sind auf `3016bd43` grün. Der Entwurf belegt ihre Rot-Fähigkeit nur durch einmalige Gegenproben (B-3 Nr. 5). Ob das für STD-TEST-02 genügt, entscheidet das Gate.
- **O-8 Kommentarblock „Rückverfolgbarkeit #709“ statt AC-ID im Testnamen.** Fundstelle: STD-TEST-01 („Jedes Abnahmekriterium hat mindestens einen Test mit der AC-ID im Testnamen“) und Check „traceability“ (AC-ID in einer Testdatei), gegen `requirements.md`, Teststrategie, STD-TEST-01 („ACs ohne Testcode … werden durch belegte Befehle und Review geprüft“). Der Block bringt AC-004 und AC-011 bis AC-040 in eine Testdatei, ohne Tests vorzutäuschen; STD-TEST-01 im Wortlaut erfüllt er für diese AC nicht. Die Anforderungen haben die Abweichung vorgesehen, nicht aber den Ort des Nachweises. Ob der Kommentar in der Wächter-Datei der richtige Ort ist (statt etwa einer eigenen Datei), entscheidet das Gate; eine eigene Datei läge außerhalb der 34 erwarteten Dateien (AC-040).

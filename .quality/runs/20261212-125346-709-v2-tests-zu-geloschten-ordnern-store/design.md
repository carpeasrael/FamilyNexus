# Lösungsentwurf: #709 (v2) Tests zu entfernten Ordnern der Store-Texte und Exportunterlagen entfernen, Wächter, Zustandstests und `.gitignore`

## Bezug

Anforderungen v1 im Sinne von qg (`requirements.md`, reqLock `4299f1c2…`, freigegeben 12.12.2026), inhaltlich Fassung v2 nach Option A, AC-001 … AC-040. Grundlage: Issue #709, Lösung Fassung 5 (11.12.2026), die Fassung 4 (10.12.2026) ergänzt; die „Hinweise der Prüfer für die Umsetzung“ zu Fassung 3 und 5 gelten. Maßgeblich ist, was `requirements.md` daraus übernommen hat (das Issue selbst ist für diesen Agenten nicht lesbar). Die Anforderungen sind in dieser Überarbeitung unverändert.

Entscheidungen, die eingearbeitet sind:
- 09.12., 10.12., 11.12.2026 (R2 in #636) und 12.12.2026 (Option A) des Herausgebers. Aus der Entscheidung vom 12.12.2026 ausdrücklich:
  - AC-025, AC-026 und AC-027 haben echte Tests (S3, S4, S5), keine Erweiterung der Ausnahme von STD-TEST-01. Das folgt aus Option A (die drei AC stehen nicht in der Ausnahmeliste) und aus der Teststrategie der Anforderungen, nicht allein aus der Entscheidung vom 12.12.2026;
  - der Test zu AC-025 ruft `git` auf (S3, `Process.runSync` ohne Shell);
  - die neue Datei `test/tool/removed_paths_state_test.dart` hat genau 6 Tests (S1 bis S6);
  - `Sprint/sprint_1.3.md` bleibt unverändert;
  - Nummern: **E-116**, Planversion **1.67**, **P-112**, Bezugsstand **`3016bd43`**.
- Q-01 (AC-ID am Ende neuer Testnamen), Q-02 (Vermerk in Codetestplan Zeile 37);
- Vorgabe des Herausgebers: `Sprint/sprint_1.3.md` bleibt unverändert (Abweichung von der Lösung, im PR genannt, AC-040).
- **Randbedingung des Herausgebers für diese Sitzung (Entscheidung vom 12.12.2026, Option B, verbindlich):** `git worktree` ist erlaubt. Sie ersetzt die frühere Randbedingung „kein Worktree, kein Export“. Daraus folgt:
  - Der Orchestrator hat die bisher offenen Belege **O-1 bis O-5** am 12.12.2026 in Wegwerf-Worktrees ausgeführt (Belegplan, „Ausgeführt“):
    - Rot-Läufe auf `3016bd43`: Wächter `+2 -2`, Zustandstests `+0 -6`;
    - die Wegwerf-Probe zu AC-005;
    - Vorher-Namen per JSON-Reporter auf `3016bd43`;
    - Läufe auf `96968b40`;
    - erneute Vorher-Messung der ganzen Suite mit der Begründung 4972 gegenüber 4950.
  - Ort der Worktrees: `build/wt709` (`3016bd43`) und `build/wt709b` (`96968b40`), nicht `/tmp`. Befehle außerhalb des Projektordners brauchen in dieser Sitzung eine Freigabe, und `build/` ist durch `.gitignore` ausgeschlossen (Zeile 13 `build/`). Beide Worktrees sind entfernt (`git worktree remove --force`, `git worktree prune`). `git worktree list` zeigt nur den Hauptarbeitsbaum. `git status --short`, `git diff --stat` (leer) und `git diff --cached --stat` (24 files, 394+, 1392−) sind vorher und nachher gleich.
  - Die Rohdaten liegen unversioniert unter `build/fn709-belege/`. Hilfsskripte und Probeeingaben der noch ausstehenden Belege kommen aus demselben Grund nach `build/fn709/` statt `/tmp/fn709/`. Die Rohausgaben von O-1 und O-2 liegen dort nicht; der Orchestrator erhebt sie vor dem PR-Text neu (Belegplan, Absatz „Neu-Erhebung O-1 und O-2“).
  - Im Hauptarbeitsbaum gelten weiter die Schutzregeln des Belegplans. Eingecheckte und fremde Dateien werden dort nicht verändert, auch nicht reversibel.
  - Weiter offen sind O-6 und O-8 (Belegplan, „Offen“). O-7 ist seit dem Design-Gate Iteration 3 als Belegschritt im Wegwerf-Worktree geplant (B-6 Nr. 7).
- **Q-03 ist entschieden (12.12.2026, mit Option B):** Der PR trägt `Closes #709`.

Wiederverwendet ist der Entwurf des abgebrochenen Runs `20261212-110441-709-tests-zu-geloschten-ordnern-store-un`. Übernommen sind Lösungsansatz, Kürzungen, `.gitignore`, die Dokumentstellen und der Belegplan. Geändert sind:
- der Wächter (Kontrollfall mit Datei, Hinweis statt Kommentarblock);
- die neue Datei `test/tool/removed_paths_state_test.dart`;
- die Kommentarregel;
- E-116 und der Hinweis in `docs/STORE.md`;
- die Zählung und die Gegenproben. Sie liefen zunächst ohne Worktree, nach Option B sind O-1 bis O-5 in Worktrees ausgeführt.

Die Befunde des Design-Gates aus dem ersten Run und aus Iteration 1 bis 3 dieses Runs sind eingearbeitet (Abschnitt „Behandlung früherer Befunde und Hinweise“).

Repository-Stand: Branch `fix/709-tests-geloeschte-ordner` = `main` @ `3016bd43`, die Änderungen dieses Laufs sind nicht committet. Zeilenangaben „heute Zeile N“ beziehen sich auf `git show 3016bd43:<pfad>` und sind zusätzlich über den Inhalt verankert. Die Implementierung sucht immer nach dem Inhalt.

Nummern am aktuellen Stand geprüft (12.12.2026, erneut im Arbeitsbaum):
- `docs/ENTSCHEIDUNGEN.md`: letzter Eintrag `## E-115` (Zeile 1395), kein `## E-116`. Also **E-116**.
- `User E2E Test/Testplan_FamilyNexus.md`: Kopfzeile „**Planversion: 1.66** (04.12.2026)“ (Zeile 3), letzte Versionshistorie-Zeile `| 1.66 |` (Zeile 923), letzte Zeile in Anhang E `| P-111 |` (Zeile 733). Also **1.67** und **P-112**.
- Vor dem Commit prüft der Implementierer die Nummern noch einmal (B-9 Nr. 7), weil parallel andere Läufe dieselben Dateien ändern können.

Schreibweise: „die fünf Präfixe“ = `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`. „Die zwei Zeilen“ = `/store/` und `/docs/export-compliance/`. „T1 bis T4“ = die vier Tests des Wächters `test/tool/removed_paths_test.dart` in Quelltextreihenfolge, „S1 bis S6“ = die sechs Tests in `test/tool/removed_paths_state_test.dart`. „Teilstand“ = Arbeitsbaum mit allen Testdateien im Zielzustand, aber ohne G1 und D1 bis D10.

**Zielzustand und Index.** Alle 24 Testpfade dieses Laufs liegen gestaged im Index (`A`, `M`, `D`). Es gibt keinen ungestagten Rest. Unversioniert ist nur `.quality/runs/`. V-1 und V-2 sind umgesetzt. Dieser Entwurf beschreibt den verbindlichen Zielzustand aller Dateien. Für die Testdateien entspricht der Index diesem Zielzustand (Abschnitt „Abgleich mit dem Index“). Bei einem Widerspruch bleibt der Entwurf maßgeblich.

## Lösungsansatz

Kurzfassung:
1. **Test-first.** Zuerst entstehen zwei Testdateien:
   - der Wächter `test/tool/removed_paths_test.dart` mit vier Tests: Kerntests T1 (AC-001) und T2 (AC-002), Selbstprüfungen T3 (AC-003) und T4 (AC-005);
   - die Zustandstests `test/tool/removed_paths_state_test.dart` mit S1 bis S6 (AC-012, AC-024, AC-025, AC-026, AC-027, AC-028).

   Auf `3016bd43` mit nur dem Wächter: `+2 -2`. Mit nur den Zustandstests: `+0 -6` (AC-004). Beides ist ausgeführt, im Wegwerf-Worktree `build/wt709` (O-1, O-2). Zusätzlich ist der Teilstand im Arbeitsbaum belegt: `+3 -1` bzw. `+1 -5` (B-2).
2. 8 Testdateien werden gelöscht, 10 gekürzt, 2 Kommentarstellen angepasst.
3. Ersatztests für die Zusicherungen, die keine entfernte Datei lesen:
   - neu `test/l10n/notifications_claim_test.dart`;
   - je ein Test in `wording_test.dart`, `privacy_summary_claims_test.dart`, `terminology_test.dart` und `play_screenshots_test.dart`.
4. `.gitignore` bekommt den Abschnitt mit den zwei Zeilen.
5. Zehn Dokumente werden nachgezogen. Der Sprintplan bleibt unverändert.

Grundsatz (Anforderung): Es entfällt genau das, was eine gelöschte Datei liest. Jede Zusicherung ohne gelöschte Datei bleibt. Kein Test wird übersprungen, gelockert oder auf „Datei fehlt, dann grün“ umgestellt.

**Wächter.** Er folgt dem Muster von `test/tool/material_ui_guard_test.dart`:
- Dateiliste per `Directory.listSync(recursive: …)`;
- Muster aus zwei Literalen zusammengesetzt;
- Pfade mit `/` normalisiert;
- Plausibilitätsprüfung der Dateizahl;
- Kontrollfall mit einer Datei in `Directory.systemTemp`, aufgeräumt mit `addTearDown`.

Abweichend vom Vorbild zählen Kommentare mit (AC-001). Die Trefferlogik liegt in zwei privaten Funktionen:
- `_patternsIn(String)`: die getroffenen Muster eines Textes;
- `_findings(Iterable<(String, File)>)`: die Befundfunktion mit Selbstausnahme und Meldungsformat.

T1 wendet `_findings` auf alle Testquellen an. T4 wendet `_patternsIn` auf Zeichenketten an und `_findings` auf eine Kontrolldatei unter zwei Pfaden. So prüft T4 dieselbe Logik wie T1, keine Nachbildung (STD-TEST-06). T3 liest den eigenen Quelltext und hält den Selbstschutz dauerhaft fest.

**Zustandstests.** Eine eigene Datei, nicht im Wächter. Zwei Gründe (Teststrategie):
- Option A legt für den Wächter genau vier Tests und `+2 -2` fest;
- AC-001 begrenzt die Imports des Wächters auf `dart:io`, S6 braucht `PrivacyPolicyLinks`.

Jeder Zustandstest liest höchstens eine Datei bzw. ruft `git` mit fester Argumentliste ohne Shell auf (S3).

Bewusst **kein** Test auf das Fehlen der Ordner im Arbeitsverzeichnis (Fassung 5, „Ebenfalls geändert“ Nr. 1). `tool/make_icons.py` und `tool/preview/compose_store_images.py` legen Ausgaben unter `store/` lokal an, und der Herausgeber führt beide Ordner lokal. Das Einchecken verhindert `.gitignore`, geprüft von T2 (Zeilen), S2 (Wortlaut) und S3 (Wirkung).

### Reihenfolge der Umsetzung (test-first, verbindlich)

1. **Vorher-Messung der ganzen Suite (erledigt).**
   - Erster Run, auf dem sauberen Stand `3016bd43`: `flutter test` ergibt `+4972 ~130 -70`, Exit 1.
   - Bestätigt am 12.12.2026 im Wegwerf-Worktree `build/wt709` ohne die lokalen Ordner `store/` und `docs/export-compliance/`: `flutter test --no-pub --reporter json` ergibt 4972 success, 130 skip, 18 failure und 52 error. Das sind 70 rot, davon 7 Ladefehler, `done success=false`, Exit 1 (O-5).
   - Eine weitere Messung ist nicht nötig (AC-039).
2. **Test-first (Test-Autor, erledigt).**
   - Alle Testdateien liegen im Zielzustand vor.
   - V-1 ist umgesetzt: `_firstDeviation` in `removed_paths_state_test.dart`, Zeile 46–61, S2 nutzt es.
   - V-2 ist umgesetzt: alle 24 Testpfade gestaged, kein ungestagter Diff.
   - Das Design-Gate prüft den Zielzustand. Der Implementierer übernimmt die freigegebenen Testdateien und schreibt sie nicht neu.
3. **Rot-Läufe AC-004 (B-2, erledigt):**
   - auf `3016bd43` im Wegwerf-Worktree `build/wt709`, je nur mit der einen neuen Datei: Wächter `+2 -2` (T1 rot mit den 20 Dateien, T2 rot mit beiden Zeilen) und Zustandstests `+0 -6`, je Exit 1 (O-1, O-2);
   - im Hauptarbeitsbaum auf dem Teilstand, nach V-1: Wächter `+3 -1` (T2 rot; T1, T3, T4 grün) und Zustandstests `+1 -5` (S1 grün, S2 bis S6 rot).
4. **Restliche Vorher-Belege (B-0, B-1).**
   - Ausgeführt sind O-3 (Vorher-Namen per JSON auf `3016bd43`), O-4 (Läufe auf `96968b40`) und O-5 (Abgleich mit dem CI-Log).
   - Die statischen Ableitungen aus git-Objekten bleiben nur als Gegenkontrolle.
5. **Implementierung** in dieser Reihenfolge, nach jedem Schritt ein Zwischenlauf beider Dateien (B-2):
   - G1 `.gitignore` ⇒ Wächter `+4`, Zustandstests `+3 -3`;
   - D1 E-116 ⇒ `+4 -2`;
   - D2 `docs/STORE.md` ⇒ `+5 -1`;
   - D3 `README.md` ⇒ `+6`;
   - D4 bis D10 ⇒ unverändert `+6`.
6. **Pflichtteil und Belege:**
   - Gegenproben (B-3 bis B-5) im Hauptarbeitsbaum nach den Schutzregeln des Belegplans: nur an eigenen, nicht eingecheckten Dateien oder an Kopien unter einem eigenen Namen. Was nur über eine eingecheckte Datei ginge, läuft in einem Wegwerf-Worktree unter `build/` (O-7 nach B-6 Nr. 7) oder bleibt offen (O-6);
   - danach `flutter analyze` und `flutter test` (ganze Suite), erst wenn keine Kopie und keine Probe mehr liegt;
   - übrige Belege B-1, B-6 bis B-9.

Staging nur mit Pfad (`git add <pfad>`, `git rm <pfad>`), nie `git add -A`. Im Arbeitsbaum des Herausgebers können lokale Änderungen (z. B. an `tool/build_export_pdfs.py`) und die lokalen Ordner `store/` und `docs/export-compliance/` liegen. Diese Dateien werden nicht gestaged:
- `.quality/runs/` (unversioniert, gehört dem Orchestrator);
- `build/` (ignoriert);
- Probekopien `zz_fn709_*` und Sicherungen. Sie werden zudem vor dem Commit entfernt (B-9 Nr. 8).

### Verworfene Alternativen

| Alternative | Grund der Verwerfung |
|---|---|
| Betroffene Tests mit `skip:` oder `if (!existsSync()) return` versehen | Abschwächung nach STD-TEST, durch AC-040 ausgeschlossen. |
| Gelöschte Dateien als Testdaten einchecken | Out of Scope. Die Ordner sollen nur lokal liegen, und die Review-Notizen können einen Platzhalter für den Notfall-Schlüssel enthalten (STD-SEC-04). |
| Wächter als Shell-Grep in `tool/` oder als CI-Schritt | `tool/` und `.github/` sind gesperrt. Ein Dart-Test läuft in jedem `flutter test`. |
| Test „Ordner `store` gibt es nicht“ im Arbeitsverzeichnis | Wäre nach einem regulären Werkzeuglauf lokal rot (Fassung 5, Nr. 1). |
| Muster als ein Literal, Schutz nur durch die Selbstausnahme | Verstößt gegen AC-003. |
| Kommentare ausnehmen (wie `material_ui_guard_test.dart`) | AC-001: „Kommentare zählen mit“. Gerade die zwei Kommentarstellen sollen fallen. |
| Kontrollfall mit Temp-Datei **unter `test/`** | Schreibzugriff im Testordner bei parallelen Testläufen. Ein Abbruch hinterließe eine Datei, die T1 rot macht. AC-005 verbietet Dateien unter `test/`. **Berichtigung gegenüber dem ersten Entwurf:** Das Vorbild `material_ui_guard_test.dart` schreibt nicht unter `test/`, sondern legt seine Kontrolldatei mit `Directory.systemTemp.createTempSync` an und räumt sie mit `addTearDown` auf. Genau so macht es T4 (AC-005). Verworfen ist nur der Ort `test/`, nicht die Kontrolldatei. |
| Kontrollfall nur an Zeichenketten im Speicher (erster Entwurf) | Prüft weder die Selbstausnahme noch das Meldungsformat. Eine umgekehrte Selbstausnahme (`!=` statt `==`) fiele nicht auf (Befund standards B F-1). Ersetzt durch den Kontrollfall mit Datei. |
| Zustandstests im Wächter | Ändert die Zählung `+2 -2` und `+4` (Option A). Bräche AC-001 (nur `dart:io`), weil S6 `PrivacyPolicyLinks` importiert. |
| S3 mit `Process.run` (asynchron) und Zeitlimit | AC-025 verlangt `Process.runSync` ohne Shell. Zur Folge für Zeitlimits siehe Risiko R14. |
| S3 (c) auf `-- store docs/export-compliance` eingrenzen (reqcheck F-1) | AC-025 (c) gibt den Befehl ohne Pfadangabe vor. Er meldet auch nach `git add -f` eingecheckte, ausgeschlossene Dateien im ganzen Repository, und das ist die Bedrohung „Information Disclosure“ aus dem STRIDE-Modell. Die Meldung nennt die Dateien, also ist ein Fehlalarm aus der lokalen Konfiguration erkennbar (R15). |
| S3 mit `-c core.excludesFile=` oder eigenem `environment`, um die globale git-Konfiguration auszublenden | Ändert die in AC-025 festgelegte Argumentliste. Nicht nötig: In der CI gibt es keine globalen Ausnahmen, und heute ist die Ausgabe leer (reqcheck F-1). |
| Pfade mit `+` zusammensetzen | `prefer_adjacent_string_concatenation` (flutter_lints) meldet `'a' + 'b'`. Erlaubt sind benachbarte Literale (`'store/' 'privacy'`) oder Interpolation. |
| Ein RegExp-Literal für alle fünf Präfixe | Das Literal enthielte die gesuchten Zeichenfolgen (AC-003). Der Ausdruck wird zur Laufzeit gebaut. |
| Kommentarblock „Rückverfolgbarkeit #709“ je AC (erster Entwurf) | Durch Option A ersetzt. Am Ende des Wächters steht nur noch ein kurzer Hinweis mit der Ausnahme von STD-TEST-01 und den 25 AC-IDs (AC-003). |
| Wegwerf-Worktrees unter `/tmp` (`w3016bd43`, `w96968b40`, `wfix`; Entwurf bis 12.12.2026) | Nach Option B sind Worktrees erlaubt. Befehle außerhalb des Projektordners brauchen in dieser Sitzung aber eine Freigabe. Die Worktrees liegen deshalb unter `build/` (`build/wt709`, `build/wt709b`). Der Ordner ist durch `.gitignore` ausgeschlossen, und T1 liest dort nicht. Die zwischenzeitliche Lösung ganz ohne Worktree (Teilstand, git-Objekte, CI-Log statt der Läufe) ist überholt. Sie bleibt nur als Gegenkontrolle. |
| Gegenproben direkt in eingecheckten Dateien des Hauptarbeitsbaums (gekürzte Testdateien, `.gitignore`, Doku) mit Sicherungskopie | Im Arbeitsbaum des Herausgebers können fremde Änderungen liegen. Eingecheckte Dateien werden dort nicht verändert, auch nicht reversibel (Schutzregeln, R9). Stattdessen gibt es eine Kopie der Testdatei unter eigenem Namen, die ihre Probeeingabe aus `build/fn709/` liest. Geht es nur über eine eingecheckte Datei, läuft die Probe in einem Wegwerf-Worktree (so die Wegwerf-Probe zu AC-005) oder bleibt offen. |

## Betroffene Komponenten und Schnittstellen

Keine öffentliche Schnittstelle, kein `lib/`-Code, kein Breaking Change. Alle neuen Symbole sind bibliotheksprivat (`_…`) in Testdateien. Genutzt wird nur die vorhandene öffentliche Klasse `PrivacyPolicyLinks` (`lib/domain/privacy_policy_links.dart`, unverändert, statische Felder `de` und `en` vom Typ `Uri`, geprüft).

**Kommentarregel (für alle neuen und nachgezogenen Kommentare unten):**
- Dateien stehen nur mit Dateinamen ohne Ordner, z. B. `wording_test.dart`, `STORE.md`, `app_de.arb`, `play_captions.json`.
- Ausgenommen: unverändert stehen bleibende Nennungen (C2), Testnamen, Pfad-Literale im Code und Meldungstexte.
- Kommentare beschreiben keine Prüfschritte dieses Laufs. Ausnahme ist der Hinweis aus AC-003.

**Literalregel:** Keine Dart-Datei unter `test/` oder `integration_test/` enthält eines der fünf Präfixe als zusammenhängende Zeichenfolge, außer direkt hinter `test/` (T1). Gebraucht ein Test einen solchen Pfad, setzt er ihn aus benachbarten Literalen oder per Interpolation zusammen.

**Lint-Konfiguration (berichtigt gegenüber dem ersten Entwurf, Befund standards B F-3):** `analysis_options.yaml` bindet `package:flutter_lints/flutter.yaml` ein. Hinzu kommen:
- die Analyzer-Optionen `strict-casts`, `strict-raw-types` und `strict-inference`;
- zwölf zusätzliche Regeln: `avoid_print`, `prefer_single_quotes`, `always_declare_return_types`, `unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `prefer_final_locals`, `require_trailing_commas`, `use_build_context_synchronously`, `avoid_dynamic_calls`, `prefer_const_constructors`, `directives_ordering`.

Für die neuen Dateien heißt das:
- `ProcessResult.stdout`/`stderr` (`dynamic`) nur nach explizitem `as String` aufrufen (`avoid_dynamic_calls`, `strict-casts`); als Argument von `expect` und in Interpolationen ist der Wert ohne Aufruf zulässig;
- `jsonDecode(…) as Map<String, dynamic>` wie im Bestand;
- Imports sortiert: `dart:` zuerst, dann `package:family_nexus/…` vor `package:flutter_test/…`;
- `final` für lokale Variablen, nachgestellte Kommas nach `dart format`;
- keine überflüssigen Klammern in Interpolationen (`unnecessary_brace_in_string_interps`); `'](${PrivacyPolicyLinks.de})'` braucht die Klammern, weil ein Feldzugriff interpoliert wird.

Benachbarte Literale in Listen sind zulässig. `material_ui_guard_test.dart` nutzt dasselbe Muster und besteht heute `flutter analyze` in der CI. Eine Formatprüfung (`dart format --set-exit-if-changed`) läuft in der CI nicht; „nach `dart format`“ ist Empfehlung, keine Abnahme.

### Neu (3)

**N1 `test/tool/removed_paths_test.dart`** (AC-001, AC-002, AC-003, AC-005; Rot und Grün AC-004). Imports nur `dart:io` und `package:flutter_test/flutter_test.dart`. Die gestagte Datei (`A`, 125 Zeilen) entspricht dem Zielzustand Zeichen für Zeichen. Verbindlich ist:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #709 (E-116): Die Ordner der Store-Texte, Release Notes, Review-Notizen, Datenschutzerklärung, Play-Bilder,
/// Kontakt-Entwürfe und der Exportunterlagen liegen seit dem 09.12.2026 nur noch lokal beim Herausgeber.
/// Kerntests:
/// - Test 1 verhindert, dass eine Testquelle wieder auf sie verweist: Ein Test, der dort liest, bräche `flutter test`
///   auf jedem frischen Checkout. Verweise auf frühere Dateien nur mit Dateinamen ohne Ordner schreiben.
/// - Test 2 verhindert, dass die Ordner versehentlich eingecheckt werden: `.gitignore` schließt beide aus.
/// Selbstprüfungen:
/// - Test 3 prüft, dass diese Datei keines der Muster und keine der erwarteten Zeilen als Literal enthält.
/// - Test 4 prüft die Trefferlogik von Test 1 an Zeichenketten und an einer Kontrolldatei im temporären Ordner des
///   Systems: ein fremder Pfad wird gemeldet, der eigene nicht, im Meldungsformat von Test 1.
///
/// Grenzen (bewusst, damit niemand mehr von ihm erwartet):
/// - Geprüft werden nur Dateien `*.dart` unter `test/` und `integration_test/`, nicht `lib/`, `tool/`, die Doku oder
///   andere Dateiarten. Symbolische Links werden nicht verfolgt.
/// - Gesucht werden die fünf Zeichenfolgen wörtlich; zur Laufzeit zusammengesetzte Pfade (Interpolation, `+`,
///   Rückwärtsschrägstrich) fallen nicht auf.
/// - Ein Vorkommen direkt hinter „test/“ zählt nicht (Unterordner „store“ des Testordners); damit geht jedes Vorkommen
///   durch, vor dem „test/“ steht, auch hinter „integration_test/“.
/// - Test 2 toleriert Leerraum am Zeilenrand und prüft weder die Wirkung der Zeilen noch ein bewusstes `git add -f`.
///   Wortlaut und Wirkung prüft removed_paths_state_test.dart. Ob die Ordner lokal vorhanden sind, prüft keiner.
///
/// Jedes Muster, jede erwartete Zeile und jedes Beispiel ist aus zwei Literalen zusammengesetzt: So enthält diese Datei
/// keine der gesuchten Zeichenfolgen und meldet sich auch ohne die Selbstausnahme nicht selbst (Test 3).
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

/// Befunde je Datei: „Pfad: Muster, …“, Muster und Dateien sortiert; die eigene Datei ist ausgenommen.
/// Jede Datei wird einzeln gelesen, nur die Befundliste bleibt im Speicher.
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
    expect(files.length, greaterThan(200), reason: '#709: Testquellen nicht gefunden (Arbeitsverzeichnis?)');
    expect(files.map((e) => e.$1), contains(_self), reason: '#709: Selbstausnahme greift nicht, Pfad von _self prüfen');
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
    // Beispiele mit einem der Muster oder dem Ordner „store“ sind aus zwei Literalen zusammengesetzt (Test 3).
    const comment = '// ' 'store/' 'privacy' '/x.md';
    final cases = <String, List<String>>{
      'https://play.google.com/' 'store/apps/details?id=de.inneso.familynexus': <String>[],
      'test/' 'store/' 'privacy_policy_x_test.dart': <String>[],
      'test/' 'store/docs_consistency_test.dart': <String>[],
      'test/' 'store/': <String>[],
      comment: <String>['store/' 'privacy'],
    };
    for (final MapEntry(key: text, value: expected) in cases.entries) {
      expect(_patternsIn(text), expected, reason: '#709: Trefferlogik für „$text“');
    }

    // Kontrollfall: dieselbe Kontrolldatei einmal unter einem fremden Pfad, einmal unter dem eigenen Pfad.
    final dir = Directory.systemTemp.createTempSync('fn_removed_paths');
    addTearDown(() => dir.deleteSync(recursive: true));
    final control = File('${dir.path}/control.dart')..writeAsStringSync('$comment\n');
    expect(
      _findings(<(String, File)>[('test/x_test.dart', control), (_self, control)]),
      <String>['test/x_test.dart: ' 'store/' 'privacy'],
      reason: '#709: genau der fremde Pfad wird mit dem Muster gemeldet, der eigene nicht',
    );
  });
}

// #709: Ausnahme von STD-TEST-01, freigegeben vom Herausgeber am 12.12.2026. Diese AC haben keinen eigenen Test, ihr
// Nachweis steht im PR zu #709: AC-004, AC-011, AC-013, AC-014, AC-015, AC-016, AC-017, AC-018, AC-019, AC-020,
// AC-021, AC-022, AC-023, AC-029, AC-030, AC-031, AC-032, AC-033, AC-034, AC-035, AC-036, AC-037, AC-038, AC-039,
// AC-040.
```

Festlegungen zu N1:
- **Befundfunktion `_findings`.** Einzige Stelle mit Selbstausnahme und Meldungsformat „`<Pfad relativ zum Repository>: <Muster>, …`“, sortiert. T1 und T4 rufen sie auf.
  - T4 prüft mit dem Kontrollfall drei Dinge auf einmal: Die Selbstausnahme nimmt genau `_self` aus und ist nicht umgekehrt. Ein fremder Pfad wird gemeldet. Das Meldungsformat stimmt.
  - Grenze: Eine Ausnahme, die zusätzlich andere Pfade außerhalb von `test/x_test.dart` ausnimmt (etwa ganz `test/tool/`), fiele nicht auf. Das liegt im Rahmen von AC-005 („z. B. `test/x_test.dart`“), steht als R16 unter den Risiken.
- **Trefferlogik `_patternsIn`.** Fester Ausdruck `(?<!test/)(a|b|c|d|e)` aus den fünf zusammengesetzten Mustern, mit `RegExp.escape`. Ergebnis ohne Doppelte und sortiert.
- **Selbstausnahme.** Vergleich des normalisierten Pfads mit `_self`. Zwei Sicherungen gegen eine tote Ausnahme:
  - In T1 prüft `contains(_self)`, dass die Datei in der Liste steht (sonst wäre die Ausnahme nach einer Umbenennung tot).
  - T3 liest `File(_self)`. Nach einer Umbenennung wirft das `PathNotFoundException`, T3 ist rot.
- **Zusammensetzung der Muster aus zwei Teilen.**
  - `_removed`, `_ignoreLines`, die Beispiele in T4 und der Erwartungswert des Kontrollfalls sind benachbarte Literale.
  - Daher steht keine der fünf Zeichenfolgen und keine der zwei Zeilen zusammenhängend im Quelltext. Auch `/store/` steht nicht zusammenhängend da, ebenso wenig in Kommentaren. T3 erzwingt das bei jedem Lauf.
  - Der Kopfkommentar nennt deshalb die Ausgabeordner der Werkzeuge nicht mit Pfad.
  - Dieselbe Technik umgeht T1 auch in fremden Testquellen: Ein Pfad aus benachbarten Literalen fällt nicht auf. Das ist eine bewusste Grenze. Der Kopfkommentar nennt sie nur als „zur Laufzeit zusammengesetzte Pfade“, D10 und der PR-Text nennen die benachbarten Literale ausdrücklich (R23).
- **Testnamen.** Wortlaut aus AC-001, AC-002, AC-003, AC-005 mit AC-ID am Ende (Q-01). Kein Name enthält eines der fünf Präfixe.
- **Meldungen.** Jede nennt `#709`:
  - T1 zusätzlich die Befundliste als „Actual“ und den Hinweis auf Dateinamen ohne Ordner;
  - T2 jede fehlende Zeile;
  - T3 die Datei und jede gefundene Zeichenfolge;
  - T4 den Probetext bzw. den Kontrollfall.
- **Hinweis am Dateiende (AC-003).** Vier Kommentarzeilen (höchstens fünf erlaubt). Er nennt `#709`, die Ausnahme von STD-TEST-01 mit Freigabe am 12.12.2026, den Nachweis im PR und die 25 AC-IDs einzeln. Er sagt nichts zu einzelnen Dateien, Prüfschritten oder Commits. Der Kommentarblock aus dem ersten Run entfällt.
- **Formatierung.** Nach `dart format` und `require_trailing_commas`. Verbindlich sind Bezeichner, Muster, Testnamen, Meldungen und Kommentare.

**N2 `test/l10n/notifications_claim_test.dart`** (AC-006, Ausnahme 2). Die gestagte Datei (`A`) entspricht dem Zielzustand.
- Imports `dart:convert`, `dart:io`, `flutter_test`.
- `_terms` je Sprache mit den fünf Begriffen aus AC-006. Wortgleich mit `'shared'` in `privacy_policy_notifications_test.dart` (heute Zeile 39 und 52; Beleg per `git show 3016bd43:test/store/privacy_policy_notifications_test.dart`).
- Je Sprache eine `group(lang)` mit genau einem Test „#296, E-88: privacy5Body nennt Meldungen zu Chat und Einkauf, ‚ohne Absender‘ und die Zahl am App-Symbol (AC-006)“.
- Ablauf des Tests:
  - ARB per `jsonDecode` lesen;
  - `expect(arb['privacy5Body'], isA<String>())` vor dem Cast;
  - je Begriff `expect(body, contains(term), reason: 'privacy5Body ($lang) nennt nicht: $term')`.
- Kopfkommentar wie in der gestagten Datei. Er nennt die Herkunftsdatei nur mit Dateinamen (`privacy_policy_notifications_test.dart`) und keinen Ordner (Kommentarregel).

**N3 `test/tool/removed_paths_state_test.dart`** (AC-012, AC-024, AC-025, AC-026, AC-027, AC-028). Die Datei liegt gestaged vor (`A`, 185 Zeilen, sechs Tests) und entspricht dem Zielzustand. V-1 ist umgesetzt: `_firstDeviation` steht in Zeile 46–61, der Aufruf in S2 in Zeile 85. Verbindlich sind Aufbau, Testnamen, Bedingungen und Meldungsinhalte. Für Wortlaut und Formatierung ist die gestagte Datei die Referenz. Aus der Datei übernommen, gegenüber der früheren Skizze dieses Entwurfs:
- der Kopfkommentar;
- die Namen `_ignoreSection` und `_exportLine`; `/store/` steht als Literal, es ist keines der fünf Präfixe;
- die Zerlegung der `check-ignore`-Ausgabe im Test selbst statt einer Hilfsfunktion `_ignoreSources`;
- `_git` ohne die Hilfen `_out`/`_err`;
- die Meldung von S6 ohne Zeilennummer.

```dart
import 'dart:io';

import 'package:family_nexus/domain/privacy_policy_links.dart';
import 'package:flutter_test/flutter_test.dart';

/// #709 (E-116): Zustand nach dem Entfernen der Ordner der Store-Texte und der Exportunterlagen aus dem Repository.
/// Die Ordner liegen nur lokal beim Herausgeber; nach außen maßgeblich ist die veröffentlichte Datenschutzerklärung.
/// Diese Tests binden, was dazu im Repository stehen muss:
/// - die acht mit den Ordnern entfallenen Testdateien gibt es nicht mehr;
/// - `.gitignore` enthält den Abschnitt zu den nur lokalen Ordnern wörtlich, und `git` wertet ihn so aus;
/// - E-116 steht in ENTSCHEIDUNGEN.md, STORE.md beginnt mit dem Hinweis, README.md verlinkt die veröffentlichte
///   Erklärung (Adressen aus privacy_policy_links.dart).
/// Den Wächter für die Testquellen enthält removed_paths_test.dart. Pfade, die einen der dort gesuchten Ordner nennen,
/// sind hier aus zwei Literalen zusammengesetzt.

/// Die acht entfernten Testdateien (Dateinamen ohne Ordner).
const List<String> _removedTests = <String>[
  'description_test.dart',
  'privacy_policy_contact_test.dart',
  'privacy_policy_notifications_test.dart',
  'privacy_policy_parity_test.dart',
  'release_notes_test.dart',
  'review_notes_test.dart',
  'store_wording_test.dart',
  'contacts_drafts_test.dart',
];

/// Die Zeile für den Ordner der Exportunterlagen in `.gitignore`.
const String _exportLine = '/docs/' 'export-compliance/';

/// Leerzeile und Abschnitt am Ende von `.gitignore`, Zeile für Zeile ohne Toleranz.
const List<String> _ignoreSection = <String>[
  '',
  '# Store-Texte, Release Notes, Datenschutzerklärung, Store-Grafiken und Exportunterlagen:',
  '# nur lokal beim Herausgeber, seit #709 nicht im Repository (Entscheidungen vom 10. und 11.12.2026)',
  '/store/',
  _exportLine,
];

/// Startindizes, an denen [block] zusammenhängend in [lines] steht.
List<int> _occurrences(List<String> lines, List<String> block) => <int>[ … ];   // wie in der gestagten Datei

/// Erste Abweichung des Abschnitts in [lines] (V-1, umgesetzt).
String _firstDeviation(List<String> lines) { … }                                // Referenz unten

/// Führt `git` mit fester Argumentliste ohne Shell im Paketstamm aus. Fehlt `git`, schlägt der Test fehl.
ProcessResult _git(List<String> args) { … }                                     // wie in der gestagten Datei

void main() {
  test('#709 die acht entfernten Testdateien gibt es nicht mehr (AC-012)', () { … });                       // S1
  test('#709 .gitignore enthält den Abschnitt zu den nur lokalen Ordnern wörtlich (AC-024)', () { … });     // S2
  test('#709 git schließt beide Ordner über .gitignore aus, Testquellen und App-Code nicht (AC-025)', () { … }); // S3
  test('#709 E-116 steht genau einmal in ENTSCHEIDUNGEN.md und enthält keine Freigabemarke (AC-026)', () { … }); // S4
  test('#709 docs/STORE.md beginnt mit dem Hinweis auf die nur lokalen Ordner (AC-027)', () { … });        // S5
  test('#709 README verlinkt die veröffentlichte Datenschutzerklärung, keine Datei im Repository (AC-028)', () { … }); // S6
}
```

Die Zeilenkommentare `// S1`, `// wie in der gestagten Datei` usw. dienen nur der Zuordnung im Entwurf und kommen nicht in die Datei. Die Platzhalter `{ … }` sind durch die folgende Prosa vollständig festgelegt. Wo „wie in der gestagten Datei“ steht, ist der vorliegende Code der Datei verbindlich.

- **`_occurrences`.** Für jeden Index `i` mit `i + block.length <= lines.length`: `i` gehört zum Ergebnis, wenn für alle `j` gilt `lines[i + j] == block[j]` (Zeichen für Zeichen, ohne `trim()`).
- **`_git`.** `Process.runSync('git', args, workingDirectory: Directory.current.path)`. `runInShell` hat den Standardwert `false`, es läuft also keine Shell (AC-025); ein ausdrückliches `runInShell: false` ist zulässig, nicht verlangt. `on ProcessException catch (e)` ruft `fail('#709: git ist nicht aufrufbar (${e.message}); der Test braucht git und wird nicht übersprungen')`. Das ist das einzige `catch` der Datei.
- **`_firstDeviation` (V-1, umgesetzt).** Wird nur aufgerufen, wenn `_occurrences` leer ist. Die gestagte Datei (Zeile 49–61) setzt die folgende Referenz wörtlich um:

  ```dart
  String _firstDeviation(List<String> lines) {
    final anchor = lines.indexWhere((l) => l.trim() == _ignoreSection[1]);
    if (anchor < 0) return 'es fehlt die Zeile „${_ignoreSection[1]}“';
    for (var j = 0; j < _ignoreSection.length; j++) {
      final i = anchor - 1 + j;
      final inRange = i >= 0 && i < lines.length;
      if (!inRange || lines[i] != _ignoreSection[j]) {
        return '${j + 1}. Zeile des Abschnitts: erwartet „${_ignoreSection[j]}“, '
            'gefunden ${inRange ? '„${lines[i]}“' : 'nichts'}';
      }
    }
    return 'der Abschnitt steht zusammenhängend da, wurde aber nicht gefunden';
  }
  ```

  - Anker ist die erste Zeile, deren `trim()` gleich der ersten Kommentarzeile des Abschnitts ist. So findet die Funktion den Abschnitt auch, wenn diese Zeile Leerraum am Rand hat.
  - Verglichen werden die fünf Positionen ab Anker − 1, also einschließlich der Leerzeile davor. Gemeldet wird die erste Abweichung mit Position, erwarteter und gefundener Zeile. Die Anführungszeichen machen Leerraum am Rand sichtbar.
  - Den abschließenden Rückgabewert verlangt die Flussanalyse. Er wird nicht erreicht, weil die fünf Zeilen sonst von `_occurrences` gefunden worden wären.

Die Tests im Einzelnen:

- **S1 (AC-012).**
  - Ablauf: `final present = <String>[for (final name in _removedTests) if (File('test/store/$name').existsSync()) 'test/store/$name'];` dann `expect(present, isEmpty, reason: '#709: Diese entfernten Testdateien sind wieder vorhanden: $present')`.
  - Der Pfad entsteht per Interpolation zur Laufzeit. Die Liste nennt nur Dateinamen.
  - `existsSync` ist hier die Zusicherung selbst, keine Bedingung „Datei fehlt, dann grün“ (Klarstellung in AC-040). Das Grep in B-9 Nr. 2 erwartet deshalb genau dieses eine Vorkommen. In der gestagten Datei ist es Zeile 76, das einzige Vorkommen in den neuen und geänderten Testdateien (`git diff --cached -G 'existsSync|skip:|\.skip' --stat`, Prüfer standards B).
- **S2 (AC-024).**
  - Ablauf: `final lines = File('.gitignore').readAsLinesSync();` ohne `trim()`, `final found = _occurrences(lines, _ignoreSection);`.
  - Ist `found` leer: `fail('#709: Der Abschnitt zu den nur lokalen Ordnern fehlt in .gitignore oder weicht ab; ${_firstDeviation(lines)}')`.
  - Sonst `expect(found, hasLength(1), reason: '#709: Der Abschnitt steht ${found.length}-mal in .gitignore statt genau einmal')`.
  - Für `'/store/'` und `_exportLine` je `expect(lines.where((l) => l == line).length, 1, reason: '#709: Die Zeile „$line“ steht nicht genau einmal in .gitignore')`.
  - `fail` ist hier eine Zusicherung mit Meldung, kein Überspringen.
  - Lage am Dateiende und Unverändertheit der übrigen Zeilen bindet der Test bewusst nicht (Beleg B-6 Nr. 1).
  - `readAsLinesSync` trennt an `\n` und `\r\n`. Ein Zeilenende `\r` gilt also nicht als Leerraum. Das ist unkritisch, weil die Datei LF verwendet.
- **S3 (AC-025).** Drei Aufrufe über `_git`, feste Argumentlisten, keine Werte aus Dateien:
  - (a) `const exportPath = 'docs/' 'export-compliance/x.md';` und `_git(['check-ignore', '-v', '--no-index', 'store/graphics/x.png', exportPath])`.
    - `exitCode` ist 0. Meldung mit `#709`, `stdout` und `stderr`.
    - Zerlegung der Ausgabe `stdout as String` je Zeile, die einen Tab enthält, im Format `<Quelle>:<Zeile>:<Muster>\t<Pfad>`: Pfad = Text nach dem ersten Tab; Quelle = Text vor dem ersten Doppelpunkt; Muster = Text zwischen dem zweiten Doppelpunkt und dem Tab. Zeilen ohne Tab werden übergangen. Die Zeilennummer wird nicht geprüft, damit spätere Ergänzungen von `.gitignore` den Test nicht brechen.
    - Für `('store/graphics/x.png', '/store/')` und `(exportPath, _exportLine)` gilt je `expect(entries[path], ('.gitignore', pattern), reason: '#709: $path ist nicht durch die Zeile „$pattern“ in .gitignore ausgeschlossen: …')`.
    - Fail-closed: Fehlt der Eintrag eines Pfads oder weichen Quelle oder Muster ab, ist der Test rot. Eine Zeile mit Tab, aber ohne Doppelpunkt wirft beim Zerlegen einen `RangeError`, der Test ist ebenfalls rot.
  - (b) `_git(['check-ignore', '--no-index', 'test/store/play_screenshots_test.dart', 'lib/data/platform/store_launcher.dart'])`.
    - `stdout` ist leer (Meldung: „#709: Testquellen oder App-Code sind ausgeschlossen: …“).
    - `exitCode` ist 1 (Meldung mit `stderr`). Exit 128 (Fehler) ist damit rot.
    - Beide Pfade existieren heute (geprüft).
  - (c) `_git(['ls-files', '-ci', '--exclude-standard'])`.
    - `exitCode` ist 0 (Meldung mit `stderr`).
    - `stdout` ist leer (Meldung: „#709: Eingecheckte Dateien, die ausgeschlossen sein müssten: …“).
  - Der zweite Pfad in (a) und `_exportLine` sind zusammengesetzt (Literalregel).
  - `--no-index` bewirkt, dass (b) die Muster auch für eingecheckte Dateien auswertet.
  - Fehlt `git`, wirft `Process.runSync` eine `ProcessException`. `_git` fängt sie und ruft `fail` mit `#709` und `git` in der Meldung. Der Test ist rot, kein `skip`, auch nicht bedingt (AC-040).
  - Die Zerlegung in (a) ist in der Datei als Map-Comprehension mit verschachtelten `indexOf`-Aufrufen geschrieben (Zeile 109–110). Sie ist korrekt und fail-closed. Ein Helfer mit benannten Indizes wäre lesbarer (Hinweis standards A F-1). Die Testdatei bleibt eingefroren, der Helfer kommt nicht.
- **S4 (AC-026).**
  - Ablauf: `final lines = File('docs/ENTSCHEIDUNGEN.md').readAsLinesSync();` dann:
    - `heads` = Indizes der Zeilen, die mit `'## E-116 '` beginnen; `expect(heads, hasLength(1))`;
    - `expect(lines[heads.single], contains('#709'))`;
    - Abschnitt = `lines.sublist(start, end)`, wobei `end` die nächste Zeile nach `start` ist, die mit `'## '` beginnt, sonst das Dateiende. Darin `expect(<String>[for (final l in section) if (l.trimLeft().startsWith('MARKE:')) l], isEmpty)`;
    - `section.join('\n')` enthält `.gitignore` und `test/tool/removed_paths_test.dart`.
  - Alle Meldungen nennen `#709` und `E-116` (in der Datei geprüft).
  - Eine Zeile `### …` beginnt nicht mit `'## '` und beendet den Abschnitt nicht. Das ist gewollt, E-116 hat keine Unterüberschriften.
- **S5 (AC-027).**
  - Ablauf: `final lines = File('docs/STORE.md').readAsLinesSync();` dann in dieser Reihenfolge:
    - `expect(lines, isNotEmpty, reason: '#709: STORE.md ist leer')`;
    - `expect(lines.first, '# Veröffentlichung in Google Play und App Store', reason: '#709: erste Zeile geändert')`;
    - `final stand = lines.indexWhere((l) => l.startsWith('Stand: '));` mit `expect(stand, greaterThan(0), reason: '#709: Zeile „Stand: …“ fehlt in STORE.md')`;
    - `final note = lines.sublist(1, stand).join('\n');` mit `expect(note.trim(), isNotEmpty, reason: '#709: Zwischen Überschrift und „Stand: …“ steht kein Hinweis')`. Das `trim()` übernimmt reqcheck F-2: Die heutige Leerzeile (Zeile 2) zählt nicht als Hinweis;
    - je Begriff aus `['#709', 'E-116', '.gitignore', 'privacyPublisherBody', 'tool/make_icons.py', 'tool/preview/compose_store_images.py']` gilt `expect(note, contains(needle), reason: '#709: Der Hinweis vor „Stand: …“ nennt „$needle“ nicht')`.
  - Grenzfälle: Ist die erste Zeile schon `Stand: …`, ist `stand` 0 und der Test rot. Steht die `Stand:`-Zeile direkt unter der Überschrift, ist `note` leer und der Test rot.
- **S6 (AC-028).**
  - Ablauf: `final readme = File('README.md').readAsStringSync();` dann zwei Prüfungen:
    - `final local = RegExp(r'\]\(\s*(\./|/)?store/').allMatches(readme).map((m) => m.group(0)).toList();` mit `expect(local, isEmpty, reason: '#709: README.md verlinkt Dateien unter dem nur lokalen Store-Ordner: $local')`. Die Meldung nennt die Treffer; eine Zeilennummer ist nicht verlangt;
    - für `target` in `['](${PrivacyPolicyLinks.de})', '](${PrivacyPolicyLinks.en})']` gilt `expect(readme, contains(target), reason: '#709: README.md enthält das Linkziel „$target“ nicht')`.
  - Die Adressen stammen nur aus `PrivacyPolicyLinks`. Der Ausdruck lässt Leerraum nur zwischen `](` und dem Ziel zu. Er trifft `store/`, `./store/` und `/store/` als Linkziel, aber weder `](https://…/store/…)` noch `](test/store/…)`.
  - Das deutsche Linkziel ist kein Teilstring des englischen, weil `](` direkt vor `https` steht.

Literalregel in N3: Die Datei enthält keines der fünf Präfixe als zusammenhängende Zeichenfolge, auch nicht in Kommentaren und Meldungen. `test/store/$name` (S1), `test/store/play_screenshots_test.dart` (S3 b), `/store/`, `store/graphics/x.png` und der Ausdruck in S6 enthalten keines davon. T1 prüft N3 mit. Auf dem Teilstand ist T1 grün (B-2), es gibt also keinen Treffer unter `test/` und `integration_test/`.

### Gelöscht (8, AC-012)

`git rm` für die acht Dateien. Sie liegen im Index als `D` und fehlen im Arbeitsbaum. Unter `test/store/` liegen nur noch `docs_consistency_test.dart` und `play_screenshots_test.dart`. „`test(`-Aufrufe“ ist die Zählweise des Issues, „Laufzeit“ die Zahl der Tests zur Laufzeit. Sie ist gemessen auf `96968b40`, wo die Dateien laden (O-4, Worktree `build/wt709b`, `flutter test --reporter json`, alle grün):

| Datei | `test(`-Aufrufe | Laufzeit (gemessen, O-4) |
|---|---|---|
| `test/store/description_test.dart` | 7 | 33 |
| `test/store/privacy_policy_contact_test.dart` | 3 | 3 |
| `test/store/privacy_policy_notifications_test.dart` | 7 | 14 |
| `test/store/privacy_policy_parity_test.dart` | 5 | 5 |
| `test/store/release_notes_test.dart` | 13 | 65 |
| `test/store/review_notes_test.dart` | 5 | 9 |
| `test/store/store_wording_test.dart` | 9 | 17 |
| `test/store/contacts_drafts_test.dart` | 11 | 11 |

Summe zur Laufzeit: 157. Die frühere Ableitung aus dem Quelltext ergab für `release_notes_test.dart` 59 und damit eine Summe von 151. Maßgeblich ist der Lauf.

`test/store/docs_consistency_test.dart` und `test/store/play_screenshots_test.dart` bleiben (die einzigen zwei Dateien im Ordner nach dem Fix). Kein anderer Code importiert die gelöschten Dateien. `test/support/text_norm.dart` bleibt in Gebrauch.

### Gekürzt (10)

Für alle zehn gilt: Jeder nicht genannte Test bleibt mit Namen und Erwartungen Zeichen für Zeichen. Neue und nachgezogene Kommentare enthalten keines der fünf Präfixe und nennen Dateien nur mit Dateinamen (Kommentarregel). Der Nachweis läuft über Beleg und Review (Ausnahme von STD-TEST-01).

**K1 `test/store/play_screenshots_test.dart`** (AC-013, AC-010). Die gestagte Datei entspricht dem Zielzustand.
- **Kopfkommentar:** „/// #349 (A11): Prüft die Überschriften des Play-Bilderpakets aus `play_captions.json` und, dass die Aufnahmen aus erfundenen Daten stammen. Die Bilddateien liegen seit #709 nur lokal beim Herausgeber; ihre Prüfung (Dateien und Format) ist mit ihnen entfallen (E-116). Nur dart:io und dart:convert.“
- **Entfernt:**
  - `import 'dart:typed_data';`;
  - `_locales`, `_maxBytes`, `_dir`, `_chunks`;
  - die Gruppen „#349 Play-Bilder de-DE/en-US“ (2 × 8);
  - der Test „#349 DE und EN sind verschiedene Bilder, die Reihenfolge beginnt mit den vier Funktionen des Issues“.
- **Neu (AC-010):** `test('#349 die Reihenfolge beginnt mit den vier Funktionen des Issues (AC-010)', () { expect(_expected.take(4).map((n) => n.substring(3, n.length - 4)), <String>['kalender', 'chat', 'einkauf', 'datenschutz']); });` In der Datei steht er als erster Test in `main()`; die Lage ist frei.
- **Kommentar zur britischen Liste (berichtigt, Befund docs B F-4):** „// Britische Formen aus dem früheren Store-Wortlisten-Test (store_wording_test.dart). Gegenüber wording_test.dart fehlt „at the weekend“, dafür kommen „defence“ und „ticks“/„ticked“ hinzu.“
  - Sachlich geprüft: `wording_test.dart` (heute Zeile 29) hat `\btick\b|at the weekend`, die Liste hier hat `defence|\btick(s|ed)?\b` und kein „at the weekend“.
  - Der Ausdruck `british` bleibt Zeichen für Zeichen. Die Liste wird nicht erweitert.
- **Bleiben:**
  - `_expected` und `_shots`;
  - die Gruppe „#349 Überschriften (tool/preview/play_captions.json)“ (16 Tests, Testname unverändert);
  - die Gruppe „#349 Aufnahmedaten sind erfunden (tool/preview/preview_data.dart)“ (2 Tests).
- Laufzeit: 35 → 19 (gemessen, O-3).

**K2 `test/l10n/cash_book_claims_test.dart`** (AC-014).
- **Kopfkommentar, erster Satz und der Satz zum Wegfall:** „/// #311, E-113 (Teil 4b): Pflichtinhalt der Datenschutztexte zum Kassenbuch in der App und in `STORE.md`. Die Prüfung der Store-Datenschutzerklärung und der Store-Texte ist mit #709 entfallen (Dateien nur lokal beim Herausgeber, E-116).“ Ab „Belege der Aussagen im Code: …“ bleibt der Kommentar unverändert.
- **Entfernt:**
  - `group('Store-Datenschutzerklärung', …)` (heute Zeile 99–144, 3 Tests);
  - der Test „solange das Kassenbuch gesperrt ist, nennen weder Beschreibung noch Release-Notes noch Store-Metadaten die Funktion“ (Zeile 154–162);
  - `import 'package:family_nexus/domain/cash_book.dart';`.
- **Bleiben:** `_arb`, `_flat`, `SqlDataInventory` und 6 Tests mit unverändertem Namen, ausdrücklich:
  - „accountDeleteBody bleibt frei von „Matrix-ID“ (wording_test), die Wortlisten des Stores gelten auch hier“;
  - „docs/STORE.md: Kassenbuch-Zeile …“;
  - „logoutBody: …“.
- Die Datei lädt wieder.

**K3 `test/l10n/terminology_test.dart`** (AC-015, AC-009).
- **Entfernt:**
  - der Test „Store-Beschreibungen: kein „Wiederherstellungsschlüssel“ / „recovery key““ (heute Zeile 38–52);
  - der Test „5 Store-Beschreibungen und Release Notes: kein verworfener Personenbegriff“ (Zeile 181–212) samt Hilfsfunktion `withoutChosenTerm`.
- **Kommentarpunkt heute Zeile 64–66 wird zu:** „// - Store-Texte prüft er seit #709 nicht mehr: Sie liegen nur lokal beim Herausgeber, der frühere Store-Test ist mit ihnen entfallen (E-116).“
- **Neu am Ende der Gruppe „#659: …“ (AC-009):** `test('6 der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009)', () { expect(rejectedDe.hasMatch('Deine Benutzer-ID sieht so aus.'), isFalse); expect(rejectedEn.hasMatch('Your user ID looks like this.'), isFalse); });`
  - Ein Kommentar davor ist zulässig, z. B. „// Selbstprüfung der Muster, früher Teil von Test 5 (Store-Texte, mit #709 entfallen); die Nummer 5 bleibt frei.“
- `dart:io` bleibt. Laufzeit: 9 → 8.

**K4 `test/l10n/private_events_claim_test.dart`** (AC-016).
- `_files` = genau `lib/l10n/app_de.arb`, `lib/l10n/app_en.arb`, `README.md`, `Concept.md`. Die sechs Einträge zu den Store-Beschreibungen (heute Zeile 23–28) entfallen.
- `_forbidden` und die zwei ARB-Tests bleiben. Laufzeit: 12 → 6.

**K5 `test/l10n/avatar_photo_claims_test.dart`** (AC-017).
- Im Test „Store-Angaben und Dokumente nennen das Avatar-Foto verschlüsselt und mit Größe und Zeitpunkt (E-111)“ (heute Zeile 136) entfallen die zwei Tupel der Exportunterlagen (Zeile 149–150). Die Tupel zu `docs/STORE.md`, `docs/EIGENER_SERVER.md` und `Concept.md` bleiben, ebenso der Name.
- Der Test „Store-Datenschutzerklärungen: …“ (Zeile 159–189) entfällt ganz.
- Laufzeit: 15 → 14. Der Test von Zeile 136 wird grün.

**K6 `test/l10n/metadata_claims_test.dart`** (AC-018).
- **Entfernt:** die Tests „englische Datenschutzerklärung: keine Zusage, ein eigener Server vermeide Metadaten“ (heute Zeile 71) und „#422, E-101: Store-Datenschutzerklärungen nennen die Avatar-Wahl …“ (Zeile 77).
- **Kopfkommentar:** „/// #146: Die Texte der App versprechen nicht, ein eigener Server „vermeide“ Metadaten oder der Server sehe „nur verschlüsselte Ereignisse“. Raum- und Profilnamen (u. a. der Familienname) gehen im Klartext zum Server; ein eigener Server bestimmt, wer sie sieht. Die Prüfung der Datenschutzerklärung ist mit #709 entfallen (E-116).“
- `dart:io` bleibt. Laufzeit: 10 → 8.

**K7 `test/l10n/privacy_summary_claims_test.dart`** (AC-008, AC-019).
- **Kopfkommentar (heute Zeile 6–9) wird zu:** „/// #635: Der Datenschutztext der App ist eine Zusammenfassung der veröffentlichten, maßgeblichen Erklärung (Adressen in `PrivacyPolicyLinks`) und darf ihr nicht widersprechen. Der Abgleich mit der Erklärung ist seit #709 entfallen (Vorlage nur lokal beim Herausgeber, E-116): Name und Anschrift des Herausgebers prüft kein Test mehr gegen eine Quelle, gebunden ist nur genau eine E-Mail-Adresse. Dieser Test bindet die Aussagen, die das Issue als Widerspruch oder Lücke nennt (Kinder, Online-Status, Rechte, Herausgeber, Föderation, Rechtsgrundlagen und Verarbeitungsorte, Kalender-Themen, Meldungen).“
  - Der Absatz „Grenze: …“ bleibt.
- **Entfernt:** `_publisher` samt Doku-Kommentar (heute Zeile 16–31).
- **Neu auf oberster Ebene:** `/// E-Mail-Adresse im Text (ohne abschließenden Satzpunkt).` und `final RegExp _mail = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');`
- **Ersatz des Tests „privacyPublisherBody: Name, Anschrift und E-Mail wie in der Erklärung“** an derselben Stelle (je Sprache):
  - Name: „privacyPublisherBody: nicht leer, genau eine E-Mail-Adresse, sie steht je ARB genau einmal (AC-008)“;
  - (a) `expect(b.trim(), isNotEmpty)`;
  - (b) `mails = _mail.allMatches(b).map((m) => m.group(0)!).toList()` mit `hasLength(1)` und Meldung mit Sprache und Treffern;
  - (c) `expect(mails.single.allMatches(File('lib/l10n/app_$lang.arb').readAsStringSync()), hasLength(1), reason: 'die E-Mail steht je ARB genau einmal')`.
  - Heute steht in beiden ARB genau eine Adresse. Der Satzpunkt dahinter wird nicht mitgefangen.
- Die übrigen 16 Tests bleiben. Laufzeit: 18 → 18.

**K8 `test/l10n/read_receipts_claim_test.dart`** (AC-020).
- **Entfernt:** die Tests „Datenschutzerklärung de: Datentabelle, Metadaten, Abschnitt Online-Status, Stand“ (heute Zeile 79) und „… en: …“ (Zeile 89), dazu `_flat`.
- **Kopfkommentar, Satz von heute Zeile 10:** „… Datenschutztexte der App, Schalter und `STORE.md` nennen das (Pflichtaussagen; `metadata_claims_test.dart` prüft verbotene Formulierungen). Die Prüfung der Datenschutzerklärung ist mit #709 entfallen (E-116).“
- Laufzeit: 10 → 8.

**K9 `test/l10n/restore_chat_claim_test.dart`** (AC-021).
- **Entfernt:** die Tests „Datenschutzerklärung de: Tabelle, Abmelden, Stand“ (heute Zeile 39) und „… en: …“ (Zeile 46), dazu `_flat`.
- Der Kopfkommentar bleibt. Laufzeit: 6 → 4.

**K10 `test/l10n/anniversaries_claim_test.dart`** (AC-022).
- **Entfernt:** die Tests „Datenschutzerklärung de: Datentabelle, Familienraum, Kontolöschung“ (heute Zeile 41) und „… en: …“ (Zeile 49), dazu `_flat`.
- Der Kopfkommentar bleibt. Laufzeit: 8 → 6.

### Erweitert (1)

**E1 `test/l10n/wording_test.dart`** (AC-007). Neu am Ende von `main()`:
- Kommentar: „// Aus dem Release-Notes-Test (#655), entfallen mit #709: Bindung an die App, Moderatoren bearbeiten geteilte Termine.“
- Test: `test('E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)', () { expect(de.eventReadOnly, contains('Moderatoren')); });`
- `de` ist die vorhandene Variable (heute Zeile 19). Alle übrigen Tests bleiben.

### Nur Kommentar (2, AC-023)

- **C1 `test/architecture_contacts_test.dart`**, Kopfkommentar heute Zeile 9–10: Der Halbsatz „in `store/privacy` und den App-Texten“ wird zu „in den App-Texten“. Sonst ändert sich nichts.
- **C2 `integration_test/store_screenshots_test.dart`**, Zeile 10: „// Siehe store/screenshots/README.md und tool/preview/README.md.“ wird zu „// Siehe tool/preview/README.md.“ Das ist der unverändert verbleibende Rest (Ausnahme der Kommentarregel).

### Konfiguration (1)

**G1 `.gitignore`** (AC-024). Heute endet die Datei mit Zeile 78 „# Quality-Gate: lokale Arbeitsstände (nicht versionieren)“ und Zeile 79 `.quality/state/` (geprüft, auch im Arbeitsbaum noch unverändert). Angehängt werden:

```
(Leerzeile)
# Store-Texte, Release Notes, Datenschutzerklärung, Store-Grafiken und Exportunterlagen:
# nur lokal beim Herausgeber, seit #709 nicht im Repository (Entscheidungen vom 10. und 11.12.2026)
/store/
/docs/export-compliance/
```

- Die Zeilen stehen Zeichen für Zeichen so, ohne Leerraum am Rand. Die Datei endet mit einem Zeilenumbruch.
- Neue Zeilen: 80 (leer), 81–82, 83 `/store/`, 84 `/docs/export-compliance/`. Keine andere Zeile ändert sich.
- Der führende Schrägstrich bindet beide Muster an die Wurzel. `test/store/` und `lib/**/…store…` bleiben unberührt (S3 b).
- Auf `main` liegt in keinem der beiden Ordner eine Datei. Die Einträge verdecken nichts Versioniertes (S3 c).
- `.gitignore` ist keine Lint-, Test- oder Build-Konfiguration und kein geschützter Pfad.

### Dokumentation (10)

Siehe Dokumentationsplan.

### Abgleich mit dem Index (Vorgaben an den Test-Autor erledigt)

Abgleich vom 12.12.2026, nach V-1 und V-2. Grundlagen:
- `git status --short` zu Beginn dieser Überarbeitung: alle 24 Testpfade mit `A`, `M` oder `D` im Index, kein `MM`, `AM` oder `??` außer `.quality/runs/`;
- `git diff --cached --stat`: 24 Dateien, 394+, 1392−, laut Orchestrator und Prüfern des Design-Gates;
- der Inhalt der Dateien.

Dieser Agent hat keinen git-Zugriff. Ob die bleibenden Tests Zeichen für Zeichen unverändert sind, belegen B-1b (Namensvergleich O-3), B-9 Nr. 1 und das Review.

| Datei | Status | Abgleich | Vorgabe |
|---|---|---|---|
| N1 `test/tool/removed_paths_test.dart` | `A` | entspricht N1 Zeichen für Zeichen, 4 Tests | – |
| N3 `test/tool/removed_paths_state_test.dart` | `A` | 6 Tests mit den Namen aus AC-012, AC-024 bis AC-028; entspricht dem Entwurf, V-1 umgesetzt (`_firstDeviation` Zeile 46–61, Aufruf in S2 Zeile 85) | – |
| N2 `test/l10n/notifications_claim_test.dart` | `A` | entspricht, 2 Tests | – |
| K1 `test/store/play_screenshots_test.dart` | `M` | entspricht (Kopfkommentar, britischer Kommentar, AC-010, 19 Tests) | – |
| K2 `test/l10n/cash_book_claims_test.dart` | `M` | entspricht (Kopfkommentar, Import entfernt, 6 Tests) | – |
| K3 `test/l10n/terminology_test.dart` | `M` | entspricht (Kommentarpunkt, Test 6, 8 Tests) | – |
| K4 `test/l10n/private_events_claim_test.dart` | `M` | entspricht (`_files` mit 4 Einträgen, 6 Tests) | – |
| K5 `test/l10n/avatar_photo_claims_test.dart` | `M` | entspricht (3 Tupel, 14 Tests) | – |
| K6 `test/l10n/metadata_claims_test.dart` | `M` | entspricht (Kopfkommentar, 8 Tests) | – |
| K7 `test/l10n/privacy_summary_claims_test.dart` | `M` | entspricht (Kopfkommentar, `_mail`, AC-008, 18 Tests) | – |
| K8 `test/l10n/read_receipts_claim_test.dart` | `M` | entspricht (Kopfkommentar, `_flat` entfernt, 8 Tests) | – |
| K9 `test/l10n/restore_chat_claim_test.dart` | `M` | entspricht (4 Tests) | – |
| K10 `test/l10n/anniversaries_claim_test.dart` | `M` | entspricht (6 Tests) | – |
| E1 `test/l10n/wording_test.dart` | `M` | entspricht (Kommentar und Test am Ende von `main()`, 13 Tests) | – |
| C1 `test/architecture_contacts_test.dart` | `M` | entspricht (Kopfkommentar „in den App-Texten“, 49 Tests) | – |
| C2 `integration_test/store_screenshots_test.dart` | `M` | entspricht (Zeile 10) | – |
| 8 gelöschte Dateien | `D` | fehlen im Arbeitsbaum | – |
| Literalregel, alle `*.dart` unter `test/` und `integration_test/` | – | T1 auf dem Teilstand grün (B-2), also kein Treffer | – |
| `existsSync`, `skip:`, `.skip` in den neuen und geänderten Testdateien | – | genau ein hinzugefügtes Vorkommen (S1, Zeile 76) | – |
| `.gitignore`, `docs/`, `README.md`, `User E2E Test/` | unverändert | Teilstand: G1 und D1 bis D10 fehlen noch | Implementierer |

Die Testzahlen je Datei stammen aus dem Nachher-Lauf auf dem Teilstand (O-3, `after_names.tsv`).

**V-1 (erledigt), `test/tool/removed_paths_state_test.dart`.**
- Befund war: Der frühere Helfer `_longestPrefix` meldete bei fehlender Leerzeile vor dem Abschnitt die 2. Zeile statt der 1. Zeile. Leerraum am Rand der gefundenen Zeile war in der Meldung nicht sichtbar.
- Umgesetzt: `_firstDeviation` (Referenz unter N3) ersetzt `_longestPrefix`. S2 ruft `fail('#709: Der Abschnitt zu den nur lokalen Ordnern fehlt in .gitignore oder weicht ab; ${_firstDeviation(lines)}')` auf.
- Danach auf dem Teilstand wiederholt: Zustandstests `+1 -5`, S2 mit „es fehlt die Zeile „# Store-Texte, …““.

**V-2 (erledigt), Staging.**
- Alle 24 Testpfade sind gestaged, auch `test/tool/removed_paths_state_test.dart` und die vier früheren `AM`/`MM`-Dateien. Es gibt keinen ungestagten Diff.
- Kontrolle vor dem Commit bleibt B-9 Nr. 6 (Arbeitsbaum gegen Index leer für alle 35 eigenen Pfade).

## Datenfluss und Vertrauensgrenzen

**Eingaben, alle eingecheckt bzw. aus dem eigenen Repository:**
- T1: alle `*.dart` unter `test/` und `integration_test/`, rekursiv, ohne Folgen von Links;
- T2 und S2: `.gitignore`;
- T3: der eigene Quelltext;
- T4: feste Zeichenketten und eine selbst angelegte Kontrolldatei mit festem Inhalt im temporären Ordner;
- S1: Existenz von acht festen Pfaden;
- S4: `docs/ENTSCHEIDUNGEN.md`;
- S5: `docs/STORE.md`;
- S6: `README.md` und `PrivacyPolicyLinks`;
- S3: Ausgabe von drei `git`-Aufrufen;
- Ersatztests: `lib/l10n/app_{de,en}.arb`.

Alle Pfade sind feste Literale, relativ zum Paketstamm (A-01). Kein Pfad stammt aus einer Eingabe, also gibt es kein Traversal-Risiko (STD-SEC-07). Netzwerk gibt es nicht (STD-TEST-04).

**Validierung (fail-closed):**
- Plausibilität der Dateizahl in T1 (> 200; heute rund 400 unter `test/`, 10 unter `integration_test/`) und Anwesenheit von `_self` in der Liste;
- strenges UTF-8 durch `readAsStringSync`/`readAsLinesSync`;
- `isA<String>()` vor Casts aus JSON;
- `as String` auf `ProcessResult.stdout` vor dem Zerlegen. Bei der Standardkodierung ist das ein String, ein anderer Typ wirft `TypeError`, der Test ist rot.
- Die Ausgabe von `git check-ignore -v` wird je Zeile mit Tab zerlegt. Erwartet wird je Pfad genau das Paar aus Quelle und Muster; jede Abweichung, auch eine fehlende oder unzerlegbare Zeile, ist rot.

**Vertrauensgrenzen:**

| Grenze | Was geschieht | Schutz |
|---|---|---|
| Test → `git`-Prozess (S3) | drei Aufrufe `check-ignore` bzw. `ls-files`, nur lesend | `Process.runSync('git', <feste Liste>)` mit `runInShell` im Standardwert `false`, keine Shell, keine Werte aus Dateien oder Umgebung in den Argumenten (STD-SEC-03). Arbeitsverzeichnis = Paketstamm. Exit-Codes und Ausgaben werden geprüft, ein Fehler ist rot. Der Prozess erbt die Umgebung unverändert, siehe R15 (globale Ausnahmen) und R17 (`GIT_*`-Variablen, Auflösung von `git` über `PATH`). |
| Test → temporärer Ordner (T4) | eine Datei `control.dart` mit festem Inhalt in einem eindeutigen Ordner aus `Directory.systemTemp.createTempSync('fn_removed_paths')` | `addTearDown` löscht den Ordner rekursiv, auch wenn der Test rot ist. Kein Geheimnis im Inhalt. Unter `test/` und `integration_test/` wird nichts geschrieben (AC-005). |
| Lokaler Arbeitsbaum → Repository (`.gitignore`) | `/store/` und `/docs/export-compliance/` schließen die lokalen Unterlagen aus | G1. T2 hält die Zeilen fest, S2 den Wortlaut, S3 die Wirkung, und S3 (c) meldet eingecheckte, aber ausgeschlossene Dateien, auch nach `git add -f`. |
| README → externe Website | Links auf die veröffentlichte Erklärung | feste HTTPS-Adressen aus `PrivacyPolicyLinks`, der einzigen Stelle dieser URLs im Code. S6 bindet README und Code. |

**Ausgabe:** Pfade relativ zum Repository, getroffene Muster, fehlende oder abweichende Zeilen, Testdateinamen, git-Ausgaben (Pfade) und `stderr` von git. Es werden keine Inhalte fremder Dateien ausgegeben. Ausnahme ist S2, das nur Zeilen der eigenen `.gitignore` zitiert. S6 zitiert nur die Treffer des Linkmusters (`](store/` u. ä.). So kann ein versehentlich eingefügtes Geheimnis nicht über eine Meldung in CI-Logs gelangen (STD-SEC-04, STD-SEC-10).

**Bedrohungsmodell (STRIDE), aus der Anforderung:**

| Vertrauensgrenze | Bedrohung | Abwehr | Rest |
|---|---|---|---|
| Arbeitsbaum → Repository | Information Disclosure durch `git add -A` (Entwürfe der Erklärung, Exportunterlagen, Review-Notizen mit möglichem Platzhalter für den Notfall-Schlüssel) | G1; T2, S2, S3 | — |
| dito | Tampering bzw. absichtliches `git add -f` | nicht verhindert (bewusste Grenze). S3 (c) meldet es nach dem Einchecken (`git ls-files -ci --exclude-standard`). Dass `ls-files -ci` Ordnermuster auf eingecheckte Dateien anwendet, belegt B-6 Nr. 6; ein echtes `git add -f` im Wegwerf-Worktree prüft B-6 Nr. 7 (O-7). T1 meldet nur Verweise in Testquellen. | bewusst |
| dito | Testquelle liest wieder aus den Ordnern | T1; T3 und T4 sichern den Wächter selbst | zusammengesetzte Pfade (Interpolation, benachbarte Literale, `+`), R23 |
| Test → `git` | Tampering/Elevation über Argumente | feste Liste, keine Shell, nur lesende Befehle | Auflösung von `git` über `PATH`, unter Windows auch im Arbeitsverzeichnis (R17) |
| Test → `git` | Denial of Service: `git` fehlt oder hängt | fehlt: rot. Hängt: R14 | R14 |
| Test → Temp-Ordner | Rückstände, fremde Inhalte | eindeutiger Name, `addTearDown`, fester Inhalt | Abbruch des Prozesses vor dem Tear-down hinterlässt einen leeren Ordner im Systemtemp, ohne Wirkung auf das Repository |
| README → Website | Tampering/Spoofing des Links | feste HTTPS-Adressen, S6 | Erreichbarkeit und Inhalt prüft kein Test (kein Netzwerk) |
| übrige (Spoofing, Repudiation) | nicht berührt | — | — |

Keine Autorisierungspunkte, kein App-Code, keine Nutzerdaten. In Repository, Issue und PR stehen keine Geheimnisse. Die gelöschten Review-Notizen bleiben in der git-Historie lesbar (`650d7aa8~1`). Sie enthalten nur den Platzhalter `<EMERGENCY KEY OF THE REVIEW ACCOUNT>` und kein echtes Geheimnis, eine Rotation ist nicht nötig (geprüft von den Prüfern security A und B). Die Historie wird bewusst nicht umgeschrieben (Hinweis security A F-2 aus Iteration 3): Auch die entfernten Exportunterlagen bleiben in `4e5ee067~1` lesbar. Sie beschreiben die Verschlüsselung der App für die Exportdeklaration und enthalten nach Angabe des Prüfers keine Geheimnisse; B-8 Nr. 6 bestätigt das per `git show --stat` und Durchsicht. Die Probekopien und Probeeingaben der Belege (B-3 bis B-5) und die Rohdaten unter `build/fn709-belege/` enthalten nur:
- Kopien eigener Testquellen und Dokumente des Repositorys;
- Reporter-Ausgaben;
- das CI-Log, das GitHub maskiert.

Sie enthalten keine Geheimnisse, liegen unter dem ignorierten `build/`, werden nicht gestaged und nach dem PR entfernt (B-9 Nr. 9).

## Algorithmen, Datenmengen und Ressourcen

**T1 (Hot Path des Wächters):**
- Ablauf: je Wurzel eine Verzeichnisauflistung, dann je Datei ein `readAsStringSync` und ein `allMatches`.
- Laufzeit O(Σ Dateigröße). Der Ausdruck ist eine feste Alternation von fünf Literalen mit einem Lookbehind fester Länge (5 Zeichen): linear, kein katastrophales Backtracking (STD-SEC-12).
- Datenmenge: heute rund 410 Dateien (≈ 87 000 Zeilen, wenige MB). Nach dem Fix sind es 8 weniger und 3 mehr.
- Treffer je Datei in einem `Set`, Sortierung über höchstens 5 Muster und höchstens die Zahl der betroffenen Dateien. Nichts Quadratisches (STD-PERF-02).

**Übrige Tests:**
- T2: 84 Zeilen in ein `Set`.
- T3: eine Datei (rund 125 Zeilen), sieben `contains`.
- T4: fünf kurze Zeichenketten und eine Kontrolldatei mit einer Zeile.
- S1: acht `existsSync`.
- S2: `.gitignore` (84 Zeilen); `_occurrences` O(Zeilen · 5) mit einer kleinen Allokation je Startindex (`Iterable.generate`, vernachlässigbar, S2 gemessen 8 ms), `_firstDeviation` nur im Fehlerfall, O(Zeilen).
- S3: drei Prozessstarts von `git`, je wenige Millisekunden bis zu einigen zehn Millisekunden. `ls-files -ci` liest den Index und wertet die Ausnahmen aus, O(Index · Muster). Die Indexgröße ist geschätzt, nicht gezählt: einige tausend Einträge, weil die Ausgabe von `git ls-files` rund 224 KB groß ist (Prüfer performance A; die frühere Angabe „rund 2 000“ war zu niedrig). Die genaue Zahl zählt B-8 Nr. 4.
- S4: `docs/ENTSCHEIDUNGEN.md`, heute rund 580 KB, einmal gelesen, eine lineare Suche.
- S5: `docs/STORE.md`. S6: `README.md`, ein linearer Ausdruck ohne verschachtelte Wiederholung.

**Speicher:**
- Im Wächter liegt nur der Inhalt der gerade geprüften Datei im Speicher, dazu die Pfadliste (≈ 410 kurze Strings) und die Befundliste. Nichts wird zwischengespeichert (NFR, STD-PERF-03).
- Die größte einzelne Eingabe ist `ENTSCHEIDUNGEN.md` mit rund 580 KB in S4, nach dem Test freigegeben.
- Ein Speicherbudget gibt es nach NFR nicht.

**Laufzeitbudget (NFR):** Summe der Testdauern je Datei auf dem lokalen Mac, ohne Übersetzen und Start:
- `removed_paths_test.dart` unter 5 s (erwartet deutlich unter 1 s);
- `removed_paths_state_test.dart` unter 5 s, einschließlich der drei `git`-Aufrufe (erwartet unter 0,5 s).
- Messweg in B-8 Nr. 4 (JSON-Reporter, `testDone.time − testStart.time` je Test-ID, ohne `hidden`), im Arbeitsbaum ausführbar.
- Auf dem Teilstand haben die Prüfer performance A und B gemessen: Wächter 64 bis 67 ms, Zustandstests 56 ms. S3 bricht dort nach dem ersten `git`-Aufruf ab (19 ms). Die volle Dauer mit allen drei Aufrufen misst B-8 Nr. 4 erst nach dem Fix.

**Synchrone I/O und Nebenläufigkeit:**
- Synchrone I/O und `Process.runSync` sind im Testprozess zulässig, weil das kein Request-Pfad ist (STD-PERF-05 nicht berührt).
- `flutter test` führt Testdateien parallel aus. Alle Tests lesen nur. T4 schreibt nur in seinen eigenen, eindeutigen Temp-Ordner.
- `git ls-files` liest den Index, ohne ihn zu sperren. `check-ignore` schreibt nichts.
- Kein Wettlauf mit anderen Tests. Eine Ausnahme wäre ein fremder Test, der zur Laufzeit `.dart`-Dateien unter `test/` anlegt oder löscht. Heute tut das keiner, `material_ui_guard_test.dart` hat dieselbe Abhängigkeit. Die Probekopien der Belege (B-3 bis B-5) liegen nur während einzelner Probeläufe vor, nie während eines Laufs der ganzen Suite (Schutzregeln, B-9 Nr. 8).

**Timeouts:** Für S3 gilt kein eigenes Zeitlimit, siehe R14. Alle übrigen Tests sind beschränkt durch die Dateigrößen.

**Gesamtsuite:** Die Laufzeit sinkt. Es entfallen 157 Tests aus gelöschten Dateien (gemessen auf `96968b40`, O-4) und 40 aus gekürzten Dateien. Hinzu kommen 17 neue Tests (4 + 6 + 7 Ersatztests zur Laufzeit). Ein eigener Lasttest ist nicht nötig. STD-TEST-07 verlangt bei einem Performance-Budget eine Messung; das Budget der NFR (5 s je Datei) misst B-8 Nr. 4 (JSON-Reporter, drei Läufe je Datei, Summen in ms).

## Fehlerbehandlung

| Fall | Verhalten |
|---|---|
| Falsches Arbeitsverzeichnis, `test/` oder `integration_test/` fehlt | `listSync` wirft `PathNotFoundException`, T1 ist rot. Bei zu wenigen Dateien greift die Plausibilitätsprüfung mit Meldung. T3, S2 bis S6 werfen `PathNotFoundException` bzw. git meldet Exit 128: rot. |
| Wächter umbenannt oder verschoben | T1: `contains(_self)` rot mit Hinweis. T3: `PathNotFoundException`, rot. |
| Datei nicht als UTF-8 lesbar | `FormatException`, rot. Kein `try/catch`, kein Überspringen. |
| `.gitignore` fehlt | T2, S2 rot (`PathNotFoundException`). S3 (a) Exit 1, rot. |
| Abschnitt fehlt ganz | T2 nennt beide Zeilen. S2 rot mit „es fehlt die Zeile „# Store-Texte, …““. |
| Zeile fehlt, ohne führenden Schrägstrich oder mit anderem Inhalt | T2: als fehlend gemeldet. S2: erste Abweichung mit Position, erwarteter und gefundener Zeile. |
| Leerraum am Zeilenrand im Abschnitt | T2 grün (Toleranz nach AC-002). S2 rot, z. B. „4. Zeile des Abschnitts: erwartet „/store/“, gefunden „/store/ ““. |
| Leerzeile vor dem Abschnitt fehlt | T2 grün. S2 rot mit „1. Zeile des Abschnitts: erwartet „“, gefunden „.quality/state/““ (V-1). |
| Abschnitt doppelt oder Zeile doppelt | S2 rot („2-mal“ bzw. Zählung ≠ 1). |
| Muster oder Zeile als ein Literal in der Wächter-Datei | T3 rot mit den Zeichenfolgen. |
| Trefferlogik, Selbstausnahme oder Meldungsformat geändert | T4 rot (Probetext bzw. Kontrollfall). |
| Temp-Ordner nicht beschreibbar | `createTempSync` wirft `FileSystemException`, T4 rot (A-06). |
| `git` nicht aufrufbar (fehlt im `PATH`) | `ProcessException`, `_git` ruft `fail('#709: git ist nicht aufrufbar (…); der Test braucht git und wird nicht übersprungen')`. S3 ist rot und wird nicht übersprungen (AC-025, AC-040). |
| Kein git-Repository (z. B. Quellarchiv ohne `.git`) | git endet mit Exit 128. S3 rot mit `stderr` und `#709`. Gewollt (AC-040, R18). |
| Unerwartetes Ausgabeformat von `check-ignore -v` | Zeilen ohne Tab werden übergangen. Fehlt dadurch der Eintrag eines Pfads oder weichen Quelle oder Muster ab, ist S3 rot mit der ganzen Ausgabe. Eine Zeile mit Tab, aber ohne Doppelpunkt wirft `RangeError`: rot. |
| Eine der acht Testdateien wieder angelegt | S1 rot mit dem Pfad. |
| E-116 fehlt, doppelt, ohne `#709`, mit `MARKE:`-Zeile oder ohne die zwei Nennungen | S4 rot mit der jeweiligen Bedingung. |
| Hinweis in `STORE.md` fehlt, Überschrift geändert, keine `Stand: `-Zeile oder Begriff fehlt | S5 rot. |
| README verlinkt eine Datei unter `store/` oder eine der Adressen fehlt | S6 rot mit den Treffern bzw. dem Linkziel. |
| Ersatztest: ARB-Schlüssel oder Begriff fehlt | Meldung nennt Sprache und Begriff (AC-006) bzw. Treffer (AC-008). |

Es gibt genau ein `catch`: in `_git`, auf `ProcessException`, mit `fail` und der Ursache in der Meldung. Kein leeres `catch`, kein Verschlucken (STD-CODE-06). `fail` in S2 ist eine Zusicherung mit Meldung. Es gibt kein `skip`, kein `.skip` und keine Bedingung „Datei fehlt, dann grün“ (AC-040). Die Meldungen enthalten nur Pfade, Muster, Zeilen der eigenen `.gitignore`, Schlüssel, Linkmuster-Treffer und git-Ausgaben, keine Inhalte fremder Dateien (STD-SEC-10). Logging gibt es in Tests nicht.

## Abhängigkeiten

Keine neuen Pakete. Genutzt werden `dart:io`, `dart:convert`, `flutter_test` und die vorhandene Klasse `PrivacyPolicyLinks` (STD-SEC-09 nicht berührt).

Neue Laufzeitvoraussetzung der Testsuite: das Programm `git` im `PATH` und ein git-Arbeitsbaum (S3; A-05). Lokal und im CI-Job `build` (`ubuntu-latest`, `actions/checkout` legt `.git` an, ohne Container; `.github/workflows/dart.yml` ruft `flutter test`) ist beides vorhanden. Der Hinweis an den Herausgeber dazu steht im PR-Text und im Abschlussbericht (reqcheck F-3).

Für die Belege (nicht Teil der Suite):
- `python3` für die Hilfsskripte unter `build/fn709/`;
- `gh` nur lesend für das CI-Log;
- `git worktree` für Läufe auf alten Ständen (Option B, unter `build/`);
- `gitleaks` für die Prüfung der gestagten Dateien;
- `semgrep`, falls installiert (B-8 Nr. 6). Es wird in diesem Lauf nicht nachinstalliert.

## Abbildung AC → Umsetzung

| AC | Komponente/Funktion | Testart |
|---|---|---|
| AC-001 | N1 T1 „#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)“; `_dartFiles`, `_findings`, `_patternsIn`, `_hit` | Unit (Quelltext-Wächter). Rot auf `3016bd43` ausgeführt (O-1: 20 Dateien), grün nach dem Fix (B-2). Erkennung zusätzlich durch die Wegwerf-Probe im Worktree belegt (B-3 Nr. 3) |
| AC-002 | N1 T2 „#709: die Ordner … in .gitignore ausgeschlossen (AC-002)“; `_ignoreLines` | Unit. Rot auf `3016bd43` (O-1) und auf dem Teilstand, grün nach dem Fix (B-2), Grenzfälle B-4 |
| AC-003 | N1 T3 „#709 der Wächter enthält keines der Muster als Literal (AC-003)“; Kopfkommentar, Hinweis am Ende | Unit (Selbstprüfung), Gegenprobe B-3 Nr. 4, Lauf ohne Selbstausnahme B-3 Nr. 2 |
| AC-004 | N1 und N3 je allein auf `3016bd43` (Worktree) und mit Fix | Beleg B-2 (Ausnahme STD-TEST-01). Rot-Läufe ausgeführt (O-1 `+2 -2`, O-2 `+0 -6`), Grün nach dem Fix |
| AC-005 | N1 T4 „#709 Grenzfälle des Musters (AC-005)“; `_patternsIn`, `_findings`, Kontrolldatei in `Directory.systemTemp` | Unit (Selbstprüfung), Gegenproben B-3 Nr. 4, Wegwerf-Probe im Worktree ausgeführt (B-3 Nr. 3) |
| AC-006 | N2 | Unit, Gegenprobe B-5 (Kopie) |
| AC-007 | E1 | Unit, Gegenprobe B-5 (Kopie) |
| AC-008 | K7 Test „privacyPublisherBody: nicht leer, … (AC-008)“, `_mail` | Unit, Gegenproben B-5 (Kopie) |
| AC-009 | K3 Test „6 der gewählte Begriff … (AC-009)“ | Unit, Gegenprobe B-5 (Kopie) |
| AC-010 | K1 Test „#349 die Reihenfolge … (AC-010)“ | Unit, Gegenprobe B-5 (Kopie) |
| AC-011 | `privacy_sections_test.dart` unverändert | Beleg B-1a (Ausnahme) |
| AC-012 | `git rm` der 8 Dateien; N3 S1 „#709 die acht entfernten Testdateien gibt es nicht mehr (AC-012)“ | Unit (Zustand). Rot auf `3016bd43` ausgeführt (O-2: „wieder vorhanden“), auf dem Teilstand grün; Kopie-Gegenprobe B-3 Nr. 5; Diff B-9 Nr. 1 |
| AC-013 … AC-022 | K1 … K10 | Namensvergleich B-1b (JSON vorher und nachher, O-3), `flutter analyze`, Review (Ausnahme) |
| AC-023 | C1, C2 | Diff B-9 Nr. 4 (Ausnahme) |
| AC-024 | G1; N3 S2 „#709 .gitignore enthält den Abschnitt … wörtlich (AC-024)“, `_occurrences`, `_firstDeviation` | Unit (Zustand), rot auf `3016bd43` (O-2) und auf dem Teilstand B-2, Gegenproben B-3 Nr. 5 (Kopie), B-4; Lage per Diff B-6 Nr. 1 |
| AC-025 | G1; N3 S3 „#709 git schließt beide Ordner über .gitignore aus, … (AC-025)“, `_git` | Unit (Zustand mit git-Prozess), rot auf `3016bd43` (O-2) und auf dem Teilstand B-2; v1-Befehle B-6 Nr. 2 bis 5; `ls-files -ci` mit Ordnermuster B-6 Nr. 6; echtes `git add -f` und geänderte `.gitignore` im Wegwerf-Worktree B-6 Nr. 7 (O-7) |
| AC-026 | D1; N3 S4 „#709 E-116 steht genau einmal … (AC-026)“ | Unit (Zustand), rot auf `3016bd43` (O-2) und auf dem Teilstand B-2, Gegenprobe B-3 Nr. 5 (Kopie); Inhalt per Review B-7 |
| AC-027 | D2; N3 S5 „#709 docs/STORE.md beginnt mit dem Hinweis … (AC-027)“ | Unit (Zustand), rot auf `3016bd43` (O-2) und auf dem Teilstand B-2, Gegenprobe B-3 Nr. 5 (Kopie); `git diff --numstat` B-7 Nr. 7 |
| AC-028 | D3; N3 S6 „#709 README verlinkt die veröffentlichte Datenschutzerklärung … (AC-028)“ | Unit (Zustand), rot auf `3016bd43` (O-2) und auf dem Teilstand B-2, Gegenproben B-3 Nr. 5 (Kopie); Halbsatz per Review |
| AC-029 … AC-034 | D4 … D10 | Review, Grep B-7, doku-gebundene Tests grün (Ausnahme) |
| AC-035 | Beleg je gelöschter Datei | B-1a (Ausnahme), Laufzeit-Zahlen gemessen auf `96968b40` (O-4) |
| AC-036 | Namensvergleich | B-1b (Ausnahme). Vorher per JSON auf `3016bd43` (O-3), `cash_book_claims_test.dart` gegen `96968b40` (O-4) |
| AC-037 | wirkungslose Tests | B-1c (Ausnahme) |
| AC-038 | ganze Änderung | `flutter analyze` B-8 Nr. 1 (Ausnahme) |
| AC-039 | ganze Suite | `flutter test`, Zahlenbilanz B-8 Nr. 2, 3, Begründung 4972 gegenüber 4950 ausgeführt (O-5) (Ausnahme) |
| AC-040 | Diff-Prüfung, PR-Pflichtangaben | B-9, D11 (Ausnahme) |

STD-TEST-01: Tests mit AC-ID im Namen gibt es für AC-001, AC-002, AC-003, AC-005 bis AC-010, AC-012 und AC-024 bis AC-028 (15 AC). Für die übrigen 25 AC gilt die vom Herausgeber am 12.12.2026 freigegebene Ausnahme. Sie werden durch die Belege B-0 bis B-9 und Review geprüft und stehen im Hinweis am Ende von N1 einzeln (AC-003).

STD-TEST-02 (rot ohne Implementierung): Belegt durch Läufe auf `3016bd43` im Wegwerf-Worktree `build/wt709`, je mit nur der einen neuen Datei:
- Wächter `+2 -2`: T1 rot mit genau den 20 Dateien, T2 rot mit beiden Zeilen, T3 und T4 grün (O-1);
- Zustandstests `+0 -6`: S1 bis S6 rot (O-2).

Auf dem Teilstand im Hauptarbeitsbaum sind T2 und S2 bis S6 ohne G1 und D1 bis D3 rot (B-2) und werden mit ihnen grün (Zwischenläufe). T1 und S1 sind dort schon grün, weil das Bereinigen der Testquellen und das Löschen selbst Teil des Fixes sind. Ihr Rot zeigen O-1 und O-2.

### Abschnitt 3 des Issues → Belegplan

| Issue, Abschnitt 3 | Inhalt | Beleg |
|---|---|---|
| Nr. 1 | Rot ohne Fix, nur die neue Datei: die Kerntests rot, der erste nennt die Dateien, der zweite die zwei fehlenden Zeilen | Auf `3016bd43` im Worktree ausgeführt: Wächter `+2 -2` (T1 mit den 20 Dateien, T2 mit beiden Zeilen, O-1), Zustandstests `+0 -6` (O-2). Zusätzlich der Teilstand: `+3 -1`, `+1 -5` (B-2). |
| Nr. 2 | Grün mit Fix | B-2: `+4` bzw. `+6` im Arbeitsbaum |
| Nr. 3 | `flutter analyze` ohne Befunde | B-8 Nr. 1 |
| Nr. 4 | `flutter test` 0 fehlgeschlagen, Vergleich mit 4950 | B-8 Nr. 2, 3; Begründung 4972 gegenüber 4950 (O-5) |
| Nr. 5 | Gegenprobe „nichts Unabhängiges verloren“ | B-1a, B-1b, B-1c. Vorher per JSON auf `3016bd43` (O-3) und auf `96968b40` (O-4) |
| Nr. 6 | CI-Job `build` grün | B-8 Nr. 5 |
| Nr. 7 | kein Matrix-Ablauf, kein `tool/e2e.sh`, kein Plattform-Pflichtschritt | Feststellung im PR; B-9 Nr. 3 |
| Fassung 5, Ergänzung | `git check-ignore -v …` positiv und negativ, `git ls-files -ci --exclude-standard` leer | B-6 (zusätzlich zu S3) |

### Belegplan

Alle Belege gehen mit Befehl und Ausgabe (gekürzt, mit Zählzeile und Exit-Code) in den Testbericht und den PR-Text. Ablage:
- **Rohdaten der Läufe** unter `build/fn709-belege/`. Schon vorhanden: `before_all.json`, `before_names.tsv`, `ci.log`, `ci_ok.json`, `local_ok.json`, `o4.json`, `o4_names.tsv`, `after_shortened.json`, `after_names.tsv`. Es fehlen die Rohausgaben von O-1 und O-2; sie werden als `o1.txt` und `o2.txt` neu erhoben (Absatz „Neu-Erhebung O-1 und O-2“ unter „Ausgeführt“). Neu kommt `o7.txt` aus B-6 Nr. 7 hinzu.
- **Hilfsskripte, Sicherungen und Probeeingaben** unter `build/fn709/`.

Beide Orte liegen im Projektordner und sind durch `.gitignore` ausgeschlossen (`build/`). Sie werden nie gestaged und nach dem PR entfernt (B-9 Nr. 9). Vor der ersten Nutzung prüft der Implementierer `git check-ignore -q build/fn709/x build/fn709-belege/x` mit Exit 0.

Die Auswertung läuft so:
- JSON-Reporter: `python3 -I build/fn709/names.py <json>` (Testname und Ergebnis aus `testStart`/`testDone`, ohne `hidden`; Ladefehler als eigene Zeile „LADEFEHLER <Datei>: <Fehler>“);
- Testdauern: `python3 -I build/fn709/durations.py <json>` (Summe der Testdauern in ms);
- CI-Log: wie vom Orchestrator ausgewertet (`ci_ok.json`: ✅-Zeilen je Datei).

`flutter clean` löscht `build/` und läuft deshalb nicht, bevor der PR-Text geschrieben ist (R8).

**Worktrees (Option B, Entscheidung des Herausgebers vom 12.12.2026).**
- Läufe auf alten Ständen laufen in Wegwerf-Worktrees unter `build/` (`build/wt709` auf `3016bd43`, `build/wt709b` auf `96968b40`), nicht unter `/tmp`. Befehle außerhalb des Projektordners brauchen in dieser Sitzung eine Freigabe.
- In einen Worktree kommen nur Kopien eigener Dateien aus dem Hauptarbeitsbaum: Testdateien, für B-6 Nr. 7 auch `.gitignore` (G1) und die Dokumente aus D1 bis D10. Im Worktree darf jede Datei verändert werden, auch eingecheckte. Aus einem Worktree wird nichts committet und nichts gepusht.
- Vorher und nachher werden im Hauptarbeitsbaum notiert und verglichen: `git status --short`, `git diff --stat` und `git diff --cached --stat`.
- Danach `git worktree remove --force <pfad>` je Worktree und `git worktree prune`. `git worktree list` zeigt dann nur den Hauptarbeitsbaum.
- Am 12.12.2026 so ausgeführt (Orchestrator): beide Worktrees entfernt, Vergleich gleich (`git diff --stat` leer, `git diff --cached --stat` 24 files, 394+, 1392−).
- Weitere Worktree-Läufe (z. B. zu O-6, O-7) folgen denselben Regeln.

**Schutzregeln für Proben im Hauptarbeitsbaum (R9).**
- Zulässig verändert werden nur eigene, nicht eingecheckte Dateien: `test/tool/removed_paths_test.dart` und `test/tool/removed_paths_state_test.dart`. Vorher muss `git cat-file -e 3016bd43:<pfad>` fehlschlagen (Datei nicht im Bezugsstand). Weil beide Dateien gestaged sind, gehört zu jeder Probe an ihnen auch der Vergleich des Index (siehe unten).
- Zulässig sind außerdem neue Probekopien `test/<ordner>/zz_fn709_<probe>_test.dart` und Probeeingaben unter `build/fn709/`.
  - Eine Kopie darf vorher nicht existieren (`test -e <kopie>` schlägt fehl).
  - Sie wird nur mit `sed` in der Kopie selbst geändert. Sie liest ihre Probeeingabe aus `build/fn709/` statt aus einer eingecheckten Datei.
  - `diff <original> <kopie>` zeigt nur die beabsichtigten Zeilen.
- Nicht verändert werden eingecheckte Dateien (alles, was in `3016bd43` existiert, auch wenn es in diesem Lauf geändert ist: `.gitignore`, Doku, gekürzte Testdateien) und fremde Dateien (lokale Ordner `store/` und `docs/export-compliance/`, `tool/build_export_pdfs.py`, `.quality/`). Geht eine Probe nur so, läuft sie in einem Wegwerf-Worktree oder ist **nicht ausgeführt**.
- Vor der ersten Probe:
  - `git status --porcelain=v1 > build/fn709/status.before`;
  - `git ls-files -s | shasum > build/fn709/index.before`;
  - `shasum test/tool/removed_paths_test.dart test/tool/removed_paths_state_test.dart > build/fn709/own.before`.
- Je Probe an einer eigenen Datei: `cp <datei> build/fn709/bak/`, ändern, Lauf, `cp build/fn709/bak/<name> <datei>`, `cmp build/fn709/bak/<name> <datei>` ohne Ausgabe, Exit 0.
- Je Kopie: anlegen, in der Kopie ändern, Lauf nur dieser Kopie, `rm <kopie>`.
- Einzelne Tests einer Datei laufen mit `flutter test <datei> --plain-name '<Testname>'`.
- Nach allen Proben, vor jedem Lauf der ganzen Suite:
  - `git status --porcelain=v1 | cmp - build/fn709/status.before`;
  - `git ls-files -s | shasum | cmp - build/fn709/index.before`;
  - `shasum -c build/fn709/own.before`;
  - `find test integration_test -name 'zz_fn709_*'` ohne Ausgabe.

**B-0 Vorher (Bezugsstand `3016bd43`):**
1. `git rev-parse HEAD` = `3016bd43…` (Spitze des Branches, die Änderungen dieses Laufs sind nicht committet); `git status --porcelain=v1` notieren.
2. `git diff --stat 650d7aa8 3016bd43 -- test integration_test .gitignore`: leer (Inhaltsgleichheit für den Bezugsstand). Ausgeführt (O-5): Auch `lib/l10n` ist unverändert. Zwischen den beiden Ständen liegen 19 Commits.
3. Im Arbeitsbaum `ls -d store docs/export-compliance`: Ausgabe notieren, nur zur Information. Ob die lokalen Ordner die Vorher-Zahl beeinflussen, ist durch O-5 geklärt (R2).
4. Ganze Suite (erledigt):
   - erster Run: `+4972 ~130 -70`, Exit 1;
   - bestätigt im sauberen Worktree `build/wt709` ohne die lokalen Ordner: `flutter test --no-pub --reporter json` ergibt 4972 success, 130 skip, 18 failure und 52 error, also 70 rot, davon 7 Ladefehler; `done success=false`, Exit 1 (`before_all.json`, O-5).
5. Vorher-Namen und Ergebnisse je Datei (erledigt, O-3):
   - aus `before_all.json` → `before_names.tsv` (JSON-Reporter auf `3016bd43`, wie AC-036 verlangt);
   - zusätzlich das CI-Log `gh run view 48256372501 --log` → `ci.log` und je Datei die bestandenen Tests → `ci_ok.json`. Es dient nur dem Zahlenvergleich (O-5). Das CI-Log hat 70 ❌-Zeilen, die ✅-Zeilen ergeben in Summe 4950.
6. `cash_book_claims_test.dart` und die acht gelöschten Dateien auf `96968b40` (erledigt, O-4): im Worktree `build/wt709b` `flutter test --reporter json` → `o4.json`, `o4_names.tsv`. Alle Tests sind grün. Je Datei:
   - `cash_book_claims_test.dart` 10;
   - `contacts_drafts_test.dart` 11;
   - `description_test.dart` 33;
   - `privacy_policy_contact_test.dart` 3;
   - `privacy_policy_notifications_test.dart` 14;
   - `privacy_policy_parity_test.dart` 5;
   - `release_notes_test.dart` 65;
   - `review_notes_test.dart` 9;
   - `store_wording_test.dart` 17.
7. Statische Gegenkontrolle für T1 auf `3016bd43` (optional, maßgeblich ist O-1):
   - `git grep -P -l '(?<!test/)(store/(privacy|metadata|drafts|screenshots)|docs/export-compliance)' 3016bd43 -- test integration_test`, gefiltert auf `.dart`. Erwartet sind genau die 20 Dateien aus A-03: die 8 zu löschenden, die 10 gekürzten, `test/architecture_contacts_test.dart` und `integration_test/store_screenshots_test.dart`. O-1 hat genau diese 20 gemeldet.
   - Für T2: `git show 3016bd43:.gitignore | grep -nE '^[[:space:]]*/(store|docs/export-compliance)/[[:space:]]*$'` ohne Ausgabe.
8. Statische Gegenkontrolle für S1 (optional, maßgeblich ist O-2): `git ls-tree --name-only 3016bd43 test/store/` listet die acht Dateien und die zwei bleibenden.
9. Gleichheit der übrigen Eingaben zwischen Teilstand und `3016bd43`: Vor G1 ist `git diff --name-only 3016bd43 -- . ':(exclude)test' ':(exclude)integration_test'` leer. Daraus folgt, dass sich T2, T3, T4 und S2 bis S6 auf beiden Ständen gleich verhalten. O-1 und O-2 bestätigen das.

**B-1 Namensvergleich und Belege je Datei (AC-011, AC-035 bis AC-037):**

*B-1a, Beleg je gelöschter Datei (AC-035).* Die Tests und `expect` je Datei stammen aus dem Quelltext auf `3016bd43` (`git show 3016bd43:test/store/<datei>`). Laufzeit-Namen und Zahlen stammen aus dem Lauf auf `96968b40` (`o4_names.tsv`, O-4). Erwarteter Inhalt nach Quelltextanalyse; der Tester bestätigt oder korrigiert ihn je Zeile. Dateien in den entfernten Ordnern stehen im Beleg mit Pfad, weil der PR-Text keine Testquelle ist:

| Datei (Laufzeit, O-4) | Tests | Eingabe aus den entfernten Ordnern | Ausnahme |
|---|---|---|---|
| `description_test.dart` (33) | alle | Beschreibungen unter `store/metadata/{ios,macos,android}/{de-DE,en-US}/` (beim Laden, heute ab Zeile 65) | keine |
| `privacy_policy_contact_test.dart` (3) | alle | `store/privacy/privacy-policy.{de,en}.md` (beim Laden) | keine |
| `privacy_policy_notifications_test.dart` (14) | je Sprache 7 der Gruppe „Store-Datenschutz (<lang>), #296“ | `store/privacy/privacy-policy.{de,en}.md` (beim Laden, heute Zeile 66) | **Ausnahme 2:** im Test „Begriffe der In-App-Fassung (privacy5Body) …“ das `expect(body, contains(term))` (heute Zeile 80) → AC-006 |
| `privacy_policy_parity_test.dart` (5) | alle | `store/privacy/privacy-policy.{de,en}.md` (beim Laden) | keine |
| `release_notes_test.dart` (65) | alle | `store/metadata/*/{de-DE,en-US}/release_notes.txt` (beim Laden, heute Zeile 57) | **Ausnahme 3:** `expect(AppLocalizationsDe().eventReadOnly, contains('Moderatoren'))` (heute Zeile 184) → AC-007 |
| `review_notes_test.dart` (9) | alle | `store/metadata/{ios,macos}/review_notes.txt` (in jedem Test) | keine; `_appTexts` liest nur ARB, dient aber nur dem Abgleich |
| `store_wording_test.dart` (17) | alle | `store/privacy/…`, `store/metadata/…` (in jedem Test) | keine |
| `contacts_drafts_test.dart` (11) | alle | `store/drafts/1.3.0-kontakte/…` (beim Laden, heute Zeile 58–59), `store/metadata`, `store/privacy` | **Ausnahme 1:** „mit eingeschaltetem Bereich enthält die In-App-Erklärung die Sektion …“ (heute Zeile 282–292) → `privacy_sections_test.dart`, Ein-Zweig heute Zeile 120–134 („Titel genau einmal“ Zeile 124). **Ausnahme 4:** In-App-Teil von „Kernsätze fehlen … (aus)“ (Zeile 217–239, kehrt bei Zeile 218 sofort zurück; Kernsätze teils aus Entwurfsdateien, Zeile 76–77) → Aus-Zweig Zeile 105–118 |

Dazu ein grüner Lauf `flutter test test/features/privacy_sections_test.dart` im Arbeitsbaum mit den beiden Testnamen und Zeilen (AC-011). Ausnahme 2 und 3 belegen die grünen Läufe von N2 und E1.

**Vollständige Liste der entfallenen Zusicherungen (Hinweis docs A F-4, security A INFO).** Der PR-Beleg führt zusätzlich zu den sieben Punkten aus E-116 (b) alle entfallenen Zusicherungen einzeln auf, mindestens:
- US-Englisch der Erklärung und der Store-Texte (#326, `store_wording_test.dart`);
- Website-Datenspeicher und Grenzen in der Erklärung (#486, `store_wording_test.dart`);
- PNG-Metadaten, Format und Größe der Store-Bilder (`play_screenshots_test.dart`, `_chunks`);
- „englische Datenschutzerklärung: keine Zusage, ein eigener Server vermeide Metadaten“ (`metadata_claims_test.dart`, heute Zeile 71);
- Aussagen der Erklärung ohne Gegenstück im App-Text, etwa „Abschnitt 6 hält fest: kein Push-Dienst“ (`privacy_policy_notifications_test.dart`, heute Zeile 89).

E-116 (b) bleibt bei den sieben Punkten.

*B-1b, Namensvergleich je gekürzter Datei (AC-036).*
- **Vorher:** `before_names.tsv` (JSON-Reporter auf `3016bd43`, O-3). Für `cash_book_claims_test.dart` gilt `o4_names.tsv` (`96968b40`, O-4), abzüglich der vier plangemäß entfallenden Tests.
- **Nachher, Teilstand (erledigt):** `after_shortened.json` und `after_names.tsv` im Hauptarbeitsbaum. Ergebnis:
  - Kein vorher grüner Test entfällt. Jeder entfallene Test war rot (failure oder error) oder lag in einer nicht ladenden Datei.
  - Nachher sind alle grün. Alle übrigen Namen sind unverändert.
- **Nachher, nach dem Fix:** derselbe Vergleich aus `after_all.json` (B-8 Nr. 2). Die Testdateien ändern sich nach dem Teilstand nicht. Erwartet sind deshalb dieselben Namen, alle grün.
- Jeder vorher grüne Test ist nachher mit gleichem Namen grün, oder er steht unten als entfallend. Zugänge werden ausgewiesen.

| Datei | vorher (O-3) | entfallend | Zugang | nachher (Teilstand) |
|---|---|---|---|---|
| `play_screenshots_test.dart` | 35 (17 rot) | 2 × 8 Play-Bilder, „#349 DE und EN sind verschiedene Bilder …“ | AC-010 | 19 |
| `cash_book_claims_test.dart` | Ladefehler; auf `96968b40` 10 (O-4) | 3 aus „Store-Datenschutzerklärung“ (de, en, „Wortlisten (store_wording_test) …“), „solange das Kassenbuch gesperrt ist …“ | – | 6 (Namen identisch mit `96968b40`) |
| `terminology_test.dart` | 9 (2 rot) | „Store-Beschreibungen: …“, „5 Store-Beschreibungen und Release Notes …“ | AC-009 | 8 |
| `private_events_claim_test.dart` | 12 (6 rot) | 6 Einträge zu Store-Beschreibungen | – | 6 |
| `avatar_photo_claims_test.dart` | 15 (2 rot) | „Store-Datenschutzerklärungen: Foto als Datenart, …“ | – | 14 (Test von Zeile 136 wird grün) |
| `metadata_claims_test.dart` | 10 (2 rot) | 2 Tests zur Erklärung | – | 8 |
| `privacy_summary_claims_test.dart` | 18 (2 rot) | „privacyPublisherBody: Name, Anschrift und E-Mail wie in der Erklärung“ (de, en) | 2 × AC-008 | 18 |
| `read_receipts_claim_test.dart` | 10 (2 rot) | „Datenschutzerklärung de/en: …“ | – | 8 |
| `restore_chat_claim_test.dart` | 6 (2 rot) | „Datenschutzerklärung de/en: …“ | – | 4 |
| `anniversaries_claim_test.dart` | 8 (2 rot) | „Datenschutzerklärung de/en: …“ | – | 6 |

Zugänge und unveränderte Dateien außerhalb dieser Tabelle (O-3):
- `removed_paths_test.dart` mit 4 Tests (T1, T2 Kern; T3, T4 Selbstprüfungen);
- `removed_paths_state_test.dart` mit 6 Tests;
- `notifications_claim_test.dart`: 0 → 2 (AC-006 de/en);
- `wording_test.dart`: 12 → 13 (neu AC-007, übrige Namen unverändert);
- `architecture_contacts_test.dart`: 49 → 49, keine Namensänderung (nur Kommentar).

*B-1c, wirkungslose Tests (AC-037), statisch aus `git show 3016bd43:<pfad>`:*
- `cash_book_claims_test.dart`, „solange das Kassenbuch gesperrt ist …“ (heute Zeile 154–162, Rückkehr Zeile 155);
- `contacts_drafts_test.dart`, „der Altsatz der Review-Notizen und der Altabsatz zu Blockierungen stehen noch (Ausgangslage)“ (Zeile 241–248);
- dritter Fall: `contacts_drafts_test.dart`, „der Prüfzweig selbst: …“ (Zeile 257, `if (ContactFlags.enabled) return;`);
- Ausnahme 4 (Zeile 218).

Dass beide Flags `true` sind, belegt der grüne Test „Kontakte und Kassenbuch sind freigeschaltet …“ in `docs_consistency_test.dart` im Arbeitsbaum.

**B-2 Rot und Grün (AC-004):**
- *Rot auf `3016bd43` (erledigt, O-1 und O-2).* Im Wegwerf-Worktree `build/wt709` lag je Lauf nur die eine neue Datei in der Zielfassung:
  - `flutter test test/tool/removed_paths_test.dart` ergab `+2 -2: Some tests failed.`, Exit 1.
    - T1 war rot mit genau 20 Dateien: `integration_test/store_screenshots_test.dart`, `test/architecture_contacts_test.dart`, neun unter `test/l10n` und neun unter `test/store`.
    - Unter `test/l10n` waren das anniversaries, avatar_photo (docs/export-compliance, store/privacy), cash_book (store/metadata, store/privacy), metadata, privacy_summary, private_events, read_receipts, restore_chat und terminology.
    - Unter `test/store` waren das contacts_drafts (drafts, metadata, privacy), description, play_screenshots, privacy_policy_contact, privacy_policy_notifications, privacy_policy_parity, release_notes, review_notes und store_wording (metadata, privacy).
    - T2 war rot mit `[/store/, /docs/export-compliance/]`. T3 und T4 waren grün.
  - `flutter test test/tool/removed_paths_state_test.dart` ergab `+0 -6`, Exit 1. Ursachen je Test:
    - S1: die acht Dateien „wieder vorhanden“;
    - S2: es fehlt die Zeile „# Store-Texte, …“;
    - S3: Expected <0>, Actual <1> (check-ignore);
    - S4: 0 Überschriften „## E-116 …“;
    - S5: Hinweis leer;
    - S6: Treffer `](store/`.
- *Rot auf dem Teilstand im Hauptarbeitsbaum (erledigt, zuletzt nach V-1 und V-2 bestätigt).*
  - Voraussetzung: `git diff --name-only 3016bd43 -- .gitignore docs README.md 'User E2E Test'` ist leer (G1, D1 bis D10 noch nicht umgesetzt).
  - `flutter test test/tool/removed_paths_test.dart` ergibt `+3 -1`. T2 ist rot mit `[/store/, /docs/export-compliance/]`. T1, T3 und T4 sind grün, T1 weil die Testquellen schon bereinigt sind.
  - `flutter test test/tool/removed_paths_state_test.dart` ergibt `+1 -5`. Ursachen je Test:
    - S1 grün (die acht Dateien fehlen schon);
    - S2: es fehlt die Zeile „# Store-Texte, …“;
    - S3 (a): Exit 1;
    - S4: keine Zeile `## E-116 `;
    - S5: Hinweis leer;
    - S6: Treffer `](store/` (README Zeile 157).
- *Zwischenläufe während der Implementierung* (Reihenfolge Schritt 5), je beide Dateien:
  - nach G1: `+4` bzw. `+3 -3` (S1 bis S3 grün);
  - nach D1: `+4 -2`;
  - nach D2: `+5 -1`;
  - nach D3: `+6`.
- *Grün mit Fix:* nach D10 dieselben Befehle im Hauptarbeitsbaum: `+4: All tests passed!` bzw. `+6: All tests passed!`.
- Der Rot-Beleg aus dem ersten Run (`+0 -2`, alte Fassung mit 2 Tests) und die Messung vor V-1 gelten nur als Verlauf.

**B-3 Selbstschutz, Wegwerf-Probe, Gegenproben (AC-003, AC-005, Zustandstests).** Nr. 3 lief im Worktree. Alle übrigen Proben laufen im Hauptarbeitsbaum nach den Schutzregeln, nach dem Fix.
1. `grep -nE 'store/(privacy|metadata|drafts|screenshots)|docs/export-compliance|/store/' test/tool/removed_paths_test.dart`: keine Ausgabe, Exit 1.
2. Lauf ohne Selbstausnahme (eigene Datei N1, Sicherung und `cmp`): Zeile `if (path == _self) continue;` entfernen. T1 bleibt grün (Folge aus AC-003). T4 wird dabei rot (Kontrollfall meldet auch `_self`). Das ist erwartet und belegt zugleich die Gegenprobe zu T4.
3. Wegwerf-Probe (AC-005, letzter Punkt; erledigt, Orchestrator, 12.12.2026):
   - Im Worktree `build/wt709` (`3016bd43`) war der Ziel-Teststand hergestellt: die 16 geänderten und neuen Testdateien aus dem Hauptarbeitsbaum kopiert, die acht Dateien gelöscht.
   - T1 war dort grün: `flutter test test/tool/removed_paths_test.dart --plain-name 'AC-001'` ergab `+1: All tests passed!`.
   - Dann `printf '\n// %s%s\n' 'store/' 'privacy/x.md' >> test/l10n/wording_test.dart`, also an eine eingecheckte Datei, nur im Worktree.
   - Danach war T1 rot mit `Actual: ['test/l10n/wording_test.dart: store/privacy']`, Exit 1.
   - Der Worktree ist verworfen, nichts ist eingecheckt.
   - Die frühere Ersatzprobe an N3 im Hauptarbeitsbaum entfällt.
4. Gegenproben der Selbstprüfungen an N1 (eigene Datei, je Sicherung und `cmp`):
   - T3: `printf '\n// %s\n' 'store/drafts' >> test/tool/removed_paths_test.dart`. T3 rot mit genau dieser Zeichenfolge, T1 grün (Selbstausnahme).
   - T4: in `_findings` `==` durch `!=` ersetzen. Kontrollfall rot (gemeldet wird `_self`, nicht `test/x_test.dart`). Das ist das Gegenbeispiel aus Befund standards B F-1.
   - T4: Meldungsformat ändern (`'$path: …'` → `'$path - …'`). Kontrollfall rot.
   - T4: Lookbehind `(?<!test/)` entfernen. Rot am Probetext `test/` + `store/privacy_policy_x_test.dart`.
5. Gegenproben der Zustandstests über die Kopie `test/tool/zz_fn709_state_test.dart` von N3 (die eingecheckten Eingaben bleiben unberührt):
   - S1: in der Kopie `test/store/$name` an beiden Stellen durch `build/fn709/s1/$name` ersetzen; `mkdir -p build/fn709/s1 && touch build/fn709/s1/review_notes_test.dart`. S1 der Kopie rot mit diesem Pfad.
   - S2: in der Kopie `File('.gitignore')` durch `File('build/fn709/gitignore.probe')` ersetzen. Probe = Kopie der `.gitignore` nach G1, dann je Fall neu:
     - (i) `/store/` → `/store/ ` (Leerzeichen am Ende): S2 rot mit „4. Zeile des Abschnitts: erwartet „/store/“, gefunden „/store/ ““;
     - (ii) Leerzeile vor dem Abschnitt entfernt: S2 rot mit „1. Zeile des Abschnitts …“ (prüft V-1);
     - (iii) Abschnitt zweimal angehängt: S2 rot mit „2-mal“.
   - S4: in der Kopie `File('docs/ENTSCHEIDUNGEN.md')` auf eine Probe unter `build/fn709/` umlenken, in der E-116 eine Zeile `MARKE: x` enthält. S4 rot.
     - Der zusätzliche Lauf von `architecture_contacts_test.dart` gegen diese Probe ist **nicht ausgeführt** (O-6). Die Datei liest `ENTSCHEIDUNGEN.md` über `support/release_markers.dart`. Eine Umlenkung verlangte im Hauptarbeitsbaum eine Änderung eingecheckter Dateien. In einem Wegwerf-Worktree wäre der Lauf möglich, er ist bisher nicht ausgeführt. Bis dahin bleibt die Begründung der Entscheidung zu AC-026 Review.
   - S5: in der Kopie `File('docs/STORE.md')` auf eine Probe umlenken, deren Hinweis `privacyPublisherBody` nicht nennt. S5 rot mit diesem Begriff.
   - S6: in der Kopie `File('README.md')` auf eine Probe umlenken:
     - (i) mit zusätzlichem `[x](store/x.md)`: S6 rot mit dem Treffer;
     - (ii) mit `[x]( ./store/x.md)`: rot;
     - (iii) nur mit zusätzlichem `[p](https://play.google.com/store/apps)` und `[t](test/store/x.md)`: S6 grün (Grenzfälle aus AC-028).
   - S3, Fehlen von git, ohne Dateiänderung: `PATH=/nonexistent flutter test …` geht nicht, weil `flutter` selbst im `PATH` liegt.
     - Stattdessen `env PATH="$(dirname "$(command -v flutter)")" flutter test test/tool/removed_paths_state_test.dart --plain-name '<Name von S3>'`.
     - Das geht nur, wenn `git` und `flutter` in getrennten Ordnern liegen (`command -v git`) und `flutter` ohne `git` startet.
     - Sonst bleibt der Fall als nicht ausgeführt vermerkt und ist nur durch Review belegt (`ProcessException` → `fail`). Er zählt nicht als bestanden (R19, O-8).
   - S3, Negativfälle von (a) bis (c) über eine geänderte `.gitignore` oder einen geänderten Index: im Hauptarbeitsbaum **nicht ausgeführt** (eingecheckte Datei bzw. Index). Geplant im Wegwerf-Worktree nach dem Fix (B-6 Nr. 7, O-7), mit einem echten `git add -f` für (c) und einer geänderten `.gitignore` für (a) und (b). Belegt ist bisher:
     - das Rot von (a) auf `3016bd43` (O-2) und auf dem Teilstand (B-2);
     - für (c), dass `ls-files -ci` Ordnermuster auf eingecheckte Dateien anwendet (B-6 Nr. 6).
   - Nach den Fällen: `rm test/tool/zz_fn709_state_test.dart`.

**B-4 Grenzfälle T2** über die Kopie `test/tool/zz_fn709_guard_test.dart` von N1, in der `File('.gitignore')` auf `build/fn709/gitignore.probe` zeigt; Lauf nur von T2 mit `--plain-name`:
- (a) Zeile `/docs/export-compliance/` entfernt: T2 rot, Meldung nennt nur diese Zeile; S2 (Kopie aus B-3 Nr. 5) rot.
- (b) `/store/` durch `store/` ersetzt: T2 rot.
- (c) `/store/` durch `/store/  ` ersetzt: T2 grün, S2 rot (siehe B-3 Nr. 5).
- Danach `rm` der Kopie.

**B-5 Gegenproben der Ersatztests**, je über eine Kopie im selben Ordner wie das Original (`zz_fn709_<name>_test.dart`), Lauf nur des betroffenen Tests mit `--plain-name`, danach `rm`:
- AC-006 (Kopie von N2): einen Begriff in `_terms['de']` verfälschen (z. B. „ohne Absender“ → „ohne Absenderin“). Rot mit Sprache und Begriff.
- AC-007 (Kopie von `wording_test.dart`): `'Moderatoren'` → `'Moderatorinnen'`. Rot.
- AC-008 (Kopie von `privacy_summary_claims_test.dart`):
  - (i) `final b = t('privacyPublisherBody');` → `final b = '${t('privacyPublisherBody')} a@b.de';`. Rot (zwei Adressen).
  - (ii) im Ausdruck zu (c) `readAsStringSync()` → `readAsStringSync() * 2`. Rot (Adresse zweimal im ARB).
- AC-009 (Kopie von `terminology_test.dart`): Probesatz auf „Deine Kontakt-ID sieht so aus.“. Rot.
- AC-010 (Kopie von `play_screenshots_test.dart`): `'kalender', 'chat'` → `'chat', 'kalender'` in der Erwartung. Rot.

**B-6 `.gitignore` (AC-024, AC-025; Fassung 5, Abschnitt 3), im Arbeitsbaum nach dem Fix:**
1. `git diff 3016bd43 -- .gitignore`: nur die fünf angehängten Zeilen nach `.quality/state/`.
2. `git check-ignore -v store/graphics/x.png docs/export-compliance/x.md`. Erwartet `.gitignore:83:/store/	store/graphics/x.png` und `.gitignore:84:/docs/export-compliance/	docs/export-compliance/x.md`, Exit 0.
3. `git check-ignore -v test/store/play_screenshots_test.dart lib/data/platform/store_launcher.dart; echo $?`: keine Ausgabe, `1` (v1-Befehl ohne `--no-index`).
4. Dasselbe mit `--no-index`: keine Ausgabe, `1`.
5. `git ls-files -ci --exclude-standard; echo $?`: leer, `0`.
6. Wirkung von `ls-files -ci` auf eingecheckte Dateien unter einem Ordnermuster (Hinweis security B F-1, nur lesend): `git ls-files -ci --exclude=/test/store/; echo $?`. Erwartet `test/store/docs_consistency_test.dart` und `test/store/play_screenshots_test.dart`, `0`. Der Befehl belegt, dass S3 (c) ein `git add -f` unter einem ausgeschlossenen Ordner melden würde, ohne `.gitignore` oder den Index zu ändern. Er ersetzt O-7 nur teilweise.
7. Negativfälle von S3 mit echtem Index und geänderter `.gitignore` (O-7, Hinweis security A F-1 aus Iteration 3), im Wegwerf-Worktree nach dem Fix, nach den Worktree-Regeln. Alle Ausgaben mit Zählzeile und Exit-Code nach `build/fn709-belege/o7.txt` des Hauptarbeitsbaums:
   - Anlegen: `git worktree add --detach build/wt709c 3016bd43`. Zielzustand herstellen: die 27 geänderten und neuen eigenen Pfade (`git diff --name-only --diff-filter=AM 3016bd43` im Hauptarbeitsbaum, also Testdateien, G1 und D1 bis D10) in den Worktree kopieren, die acht gelöschten Dateien dort mit `rm` entfernen.
   - Kontrolle im Worktree: `flutter test test/tool/removed_paths_state_test.dart --plain-name 'AC-025'` ergibt `+1: All tests passed!`.
   - Fall (c), echtes `git add -f`: `mkdir -p store && printf 'x\n' > store/x.txt && git add -f store/x.txt`. Derselbe Lauf ist rot mit „#709: Eingecheckte Dateien, die ausgeschlossen sein müssten: …“ und `store/x.txt` in der Meldung, Exit 1. Danach `git rm --cached -q store/x.txt`; der Lauf ist wieder grün.
   - Fall (a): in der `.gitignore` des Worktrees die Zeile `/docs/export-compliance/` löschen. Der Lauf ist rot, die Meldung nennt `docs/export-compliance/x.md`. Danach `.gitignore` erneut aus dem Hauptarbeitsbaum kopieren.
   - Fall (b): `printf '/lib/data/platform/\n' >> .gitignore` im Worktree. Der Lauf ist rot, die Meldung nennt `lib/data/platform/store_launcher.dart`.
   - `git add -f` schreibt nur in den Index des Worktrees und legt ein loses Objekt mit dem Inhalt „x“ in der gemeinsamen Objektdatenbank ab, ohne Geheimnis. Es wird nichts committet und nichts gepusht. Der Index des Hauptarbeitsbaums bleibt unberührt; das prüft nach dem Entfernen `git ls-files -s | shasum | cmp - build/fn709/index.before` (Schutzregeln).
   - Entfernen: `git worktree remove --force build/wt709c`, `git worktree prune`, dann der Vergleich von Status und Diff des Hauptarbeitsbaums wie bei O-1 bis O-5.
   - Läuft der Schritt nicht, bleibt O-7 offen und wird im Bericht und im PR-Text als nicht ausgeführt genannt. Er zählt dann nicht als bestanden.

**B-7 Dokumentation (AC-026 bis AC-034):**
1. Grep je Vermerk aus dem Dokumentationsplan, mit dem Wortlaut der Vermerke (Groß- und Kleinschreibung beachtet), je vor D4 bis D10 `0`:
   - AC-030: `grep -c 'entfällt seit #709 (Dateien und Tests nicht mehr im Repository)'` erwartet `3` Zeilen in `docs/TESTPLAN_KONTAKTE.md` (Zeile 101, 104, 105) und `3` Zeilen in `docs/KONTAKTE.md` (Zeile 58, 536, 538). Je Vorkommen gezählt (`grep -o … | wc -l`) sind es in `docs/KONTAKTE.md` `4`, weil Zeile 536 den Vermerk in den Spalten „Änderung“ und „Stand (K6)“ trägt (Vollständigkeitsprüfung Iteration 3).
   - AC-034: je Vorkommen gezählt, weil eine Tabellenzeile mehrere Vermerke trägt: `grep -o 'Test seit #709 entfallen' 'User E2E Test/Codetestplan_Offene_Issues.md' | wc -l` erwartet `18`. Aufschlüsselung: Zeile 28: 2 (hinter `privacy_policy_contact_test.dart (…)` und am Ende des Stand-Datum-Teils hinter „… nachgezogen“); Zeile 38: 3; Zeile 39: 4; Zeile 40, 44, 56, 57, 62, 88: je 1; Zeile 89: 2; Zeile 128: 1. Dazu je genau ein Vorkommen von „Bildprüfung entfallen, Überschriften und Aufnahmedaten bleiben“ (Zeile 61) und „Ordner seit #709 nur lokal beim Herausgeber“ (Zeile 37).
   - AC-032: `grep -o 'entfallen (#709)' 'User E2E Test/Testplan_FamilyNexus.md' | wc -l` erwartet `3` (Zeile 502: 2, Zeile 567: 1). G-03 schreibt „**Entfallen (#709):**“ groß und zählt hier nicht.
   - AC-033: `grep -o 'entfällt seit #709' 'User E2E Test/Checkliste_Geraetenachtests.md' | wc -l` erwartet `2` (Zeile 58).
2. `grep -n '^MARKE: ' docs/ENTSCHEIDUNGEN.md` liefert dieselben Zeilen wie `git show 3016bd43:docs/ENTSCHEIDUNGEN.md | grep -n '^MARKE: '` (E-116 steht am Ende, die Zeilennummern davor ändern sich nicht).
3. Überholte Sätze kommen weder in E-116 noch im Hinweis in `docs/STORE.md`, in der Codetestplan-Zeile #709 oder im PR-Text vor: `grep -nE 'nicht entschieden|nimmt .store/. nicht aus|keine Eingabe mehr|ins Repository zurückkehrt|neuen Ablageort|früheren Ablageort|bis zum Merge|Gesprächsleiste'` leer.
4. Die sieben Punkte und der Satz zu den Herausgeber-Angaben in E-116 stimmen mit D1 überein.
5. `git diff 3016bd43 -- Sprint/`: leer.
6. Grüne Läufe der doku-gebundenen Tests: `docs_consistency_test.dart`, `privacy_full_policy_link_test.dart`, `testplan_1_56_test.dart`, `architecture_contacts_test.dart`, `read_receipts_claim_test.dart`, `restore_chat_claim_test.dart`, `private_events_claim_test.dart`, `cash_book_claims_test.dart`, `anniversaries_claim_test.dart`, `avatar_photo_claims_test.dart`, `removed_paths_state_test.dart`.
7. `git diff --numstat 3016bd43 -- docs/STORE.md`: `2	0	docs/STORE.md` (Hinweis und Leerzeile, 0 gelöscht).

**B-8 Pflichtteil und Zahlen (AC-038, AC-039, NFR), im Arbeitsbaum nach den Proben und der Kontrolle der Schutzregeln:**
1. `flutter analyze`: „No issues found!“
2. `flutter test 2>&1 | tail -3`: 0 fehlgeschlagen, 0 Ladefehler. Zusätzlich `flutter test --reporter json > build/fn709-belege/after_all.json` für die Ableitung je Datei.
3. Zahlenbilanz (nicht vorausgesetzt, sondern je Datei abgeleitet aus `before_all.json` bzw. `o4.json` und `after_all.json`):
   - Zugänge, insgesamt **+24 bestanden**:
     - 4 Wächter-Tests und 6 Zustandstests;
     - 7 Ersatztests (AC-006 × 2, AC-007, AC-008 × 2, AC-009, AC-010);
     - 6 wieder ladende Tests aus `cash_book_claims_test.dart`;
     - 1 vorher roter, jetzt grüner Test in `avatar_photo_claims_test.dart`.
   - Abgänge bei den bestandenen: keine. Alle entfallenden Tests waren vorher rot oder lagen in nicht ladenden Dateien (O-3). Gegenrechnung der 70 Roten je Datei (O-5, „L“ = Ladefehler):
     - unter `test/l10n`: anniversaries 2, avatar_photo 2, cash_book 1 L, metadata 2, privacy_summary 2, private_events 6, read_receipts 2, restore_chat 2, terminology 2;
     - unter `test/store`: contacts_drafts 1 L, description 1 L, play_screenshots 17, privacy_policy_contact 1 L, privacy_policy_notifications 1 L, privacy_policy_parity 1 L, release_notes 1 L, review_notes 9, store_wording 17.
     - Summe 70, davon 7 Ladefehler.
   - Lokal erwartet `+4996 ~130 -0` gegenüber `+4972 ~130 -70`.
   - In der CI erwartet 4974 bestanden gegenüber 4950.
   - Abweichung der lokalen Vorher-Zahl, +22 gegenüber 4950 bei gleich vielen Roten (erledigt, O-5):
     - Verglichen sind die bestandenen Tests je Datei aus dem CI-Log (`ci_ok.json`, ✅-Zeilen, Summe 4950) und lokal (`local_ok.json`, 4972).
     - Die einzige Abweichung ist `test/data/sdk_registration_test.dart`: CI 42, lokal 64.
     - In der CI sind dort 22 Tests übersprungen (⏭️), lokal keiner. Es geht um die Gruppe `OAuth (SdkMatrixGateway)` mit `skip: _vodAvailable ? false : 'vodozemac fehlt (tool/e2e.sh baut sie, FN_VOD_LIB)'` (Zeile 567; `_vodLib` Zeile 220, Standard `/tmp/vod-target/release/`).
     - Lokal ist die vodozemac-Bibliothek vorhanden. Die Abweichung ist umgebungsbedingt, unabhängig von #709. Sie bleibt nach dem Fix gleich (lokal 4996, CI 4974).
   - Nach dem Fix wird der Vergleich je Datei mit `after_all.json` wiederholt. Für Dateien, die dieser Lauf nicht ändert, muss die Zahl bestandener Tests vorher und nachher gleich sein.
4. Budget, erst nach dem Fix. Auf dem Teilstand bricht S3 nach dem ersten `git`-Aufruf ab und misst nicht alle drei Aufrufe (Hinweis performance A F-2).
   - `flutter test --reporter json test/tool/removed_paths_test.dart > build/fn709-belege/wd.json` und dasselbe für `removed_paths_state_test.dart`, je dreimal;
   - `durations.py` gibt die Summe je Datei in ms aus, Soll je unter 5000 ms. Der Beleg nennt die drei Summen je Datei in ms;
   - dazu `find test integration_test -name '*.dart' | wc -l` und die größte Datei (Speicherargument);
   - dazu `git ls-files | wc -l` (Indexgröße für S3 `ls-files -ci`; ersetzt die Schätzung unter „Algorithmen, Datenmengen und Ressourcen“, Hinweis performance A F-2 aus Iteration 2).
5. CI-Job `build` auf dem PR grün.
6. Statische Sicherheitsprüfung (Hinweise security A F-3, B F-4):
   - `gitleaks protect --staged --redact --no-banner`: „no leaks found“.
   - `semgrep scan --config p/owasp-top-ten --error --metrics=off test/tool/removed_paths_test.dart test/tool/removed_paths_state_test.dart test/l10n/notifications_claim_test.dart`, wenn `semgrep` installiert ist. Fehlt es (lokal `command not found`, Exit 127), wird es nicht nachinstalliert. Der Lauf wird im Bericht als nicht ausgeführt vermerkt (O-9). Ersatz ist die Durchsicht: keine Shell, feste Argumente, lineare Ausdrücke.
   - Historie der Exportunterlagen (Hinweis security A F-2 aus Iteration 3), nur lesend: `git show --stat 4e5ee067` (erwartet die fünf gelöschten Dateien unter `docs/export-compliance/`) und Durchsicht jeder dieser Dateien mit `git show 4e5ee067~1:<pfad>` am Bildschirm, ohne Ausgabe in eine Datei. Erwartet: Unterlagen zur Verschlüsselungsdeklaration ohne Schlüssel, Passwörter oder Zugangsdaten. Der Bericht nennt nur das Ergebnis, keine Inhalte. Fände sich ein Geheimnis, wird es weder zitiert noch gespeichert; der Orchestrator hält an und legt die Frage nach Rotation und Historie dem Herausgeber vor.
7. Format, nur informativ (Hinweis standards B F-4 aus Iteration 2): `dart format --output=none --set-exit-if-changed test/tool/removed_paths_test.dart test/tool/removed_paths_state_test.dart test/l10n/notifications_claim_test.dart`. Exit-Code und gemeldete Dateien gehen in den Beleg. Das ist keine Abnahme, die CI prüft das Format nicht. Meldet der Befehl Abweichungen, werden die freigegebenen Testdateien deswegen nicht neu geschrieben; der Bericht nennt sie als Folgepunkt.

**B-9 Kein Übergriff (AC-040, AC-012, AC-023):**
1. `git diff --name-status 3016bd43`: genau 35 Einträge (8 `D`, 3 `A`, 24 `M`) aus „Erwartete Änderungsbereiche“. Nach dem Staging zusätzlich `git diff --cached --name-status 3016bd43` mit denselben 35 Einträgen.
2. `git diff 3016bd43 -- test integration_test | grep -nE '^\+.*(skip:|\.skip\b|existsSync)'`: genau eine Zeile, die aus S1 in `removed_paths_state_test.dart` (heute Zeile 76). Klarstellung AC-040: Sie ist die Zusicherung selbst. Jede weitere Zeile ist ein Befund. N3 ist gestaged und erscheint deshalb im Diff.
3. `git diff --name-only 3016bd43 -- tool .github .claude .githooks .quality Sprint lib`: leer (`.quality/runs/` ist unversioniert).
4. `git diff 3016bd43 -- test/architecture_contacts_test.dart integration_test/store_screenshots_test.dart`: nur Kommentarzeilen.
5. `git diff --cached --name-only`: nur eigene Dateien, nichts unter `store/`, `docs/export-compliance/` oder `build/`.
6. Vor dem Commit `git diff --name-only -- <35 eigene Pfade>` (Arbeitsbaum gegen Index) leer. Für die 24 Testpfade ist das heute erfüllt (V-2). Die elf Pfade aus G1 und D1 bis D10 werden nach der Implementierung mit Pfad gestaged.
7. Nummern noch einmal prüfen: `grep -c '^## E-116 ' docs/ENTSCHEIDUNGEN.md` = 1, kein `## E-117`; Planversion 1.67, genau eine Zeile `| P-112 |`. Ist inzwischen auf `main` eine dieser Nummern vergeben (nach `git fetch`, `git log origin/main -1`), wird auf die nächste freie gewechselt. Der Wechsel wird im PR genannt, und S4 sowie der Hinweis in `STORE.md` werden mitgezogen.
8. Keine Reste der Proben und Worktrees:
   - `find test integration_test -name 'zz_fn709_*'` ohne Ausgabe;
   - `git diff --cached --name-only | grep -E 'zz_fn709|^\.quality/|^build/'` ohne Ausgabe;
   - `git worktree list` zeigt nur den Hauptarbeitsbaum;
   - Kontrolle der Schutzregeln (Status, Index, `shasum -c`) bestanden.
9. Aufräumen nach dem Code-Gate und nach dem Erstellen des PR (Hinweis security A F-1): `rm -rf build/fn709 build/fn709-belege`. Danach liefert `ls -d build/fn709 build/fn709-belege` „No such file or directory“. Die Belege stehen dann als Auszug im PR-Text, auch die neu erhobenen `o1.txt` und `o2.txt` und, falls gelaufen, `o7.txt`. Die Rohdaten enthalten keine Geheimnisse, die CI-Logs sind von GitHub maskiert.

**Ausgeführt (Orchestrator, 12.12.2026, Option B; Rohdaten unter `build/fn709-belege/`, außer für O-1 und O-2, siehe „Neu-Erhebung O-1 und O-2“):**

| # | Beleg | Ausgeführt | Ergebnis |
|---|---|---|---|
| O-1 | AC-004: Rot-Lauf des Wächters auf `3016bd43` | Worktree `build/wt709`, nur `test/tool/removed_paths_test.dart` (Zielfassung) kopiert, `flutter test test/tool/removed_paths_test.dart` | `+2 -2: Some tests failed.`, Exit 1. T1 rot mit genau den 20 Dateien, T2 rot mit `[/store/, /docs/export-compliance/]`, T3 und T4 grün (B-2) |
| O-2 | AC-004: Rot-Lauf der Zustandstests auf `3016bd43` | Worktree `build/wt709`, nur `test/tool/removed_paths_state_test.dart` | `+0 -6`, Exit 1; S1 bis S6 mit den Ursachen aus B-2 |
| – | AC-005, Wegwerf-Probe | Worktree `build/wt709` mit Ziel-Teststand, Kommentar in die eingecheckte `test/l10n/wording_test.dart` | T1 vorher `+1: All tests passed!`, danach rot mit `Actual: ['test/l10n/wording_test.dart: store/privacy']`, Exit 1 (B-3 Nr. 3) |
| O-3 | AC-036: Vorher-Namen per `--reporter json` auf `3016bd43`, Nachher auf dem Teilstand | `before_all.json`, `before_names.tsv`; `after_shortened.json`, `after_names.tsv` | Kein vorher grüner Test entfällt; Zahlen je Datei in B-1b |
| O-4 | AC-035, AC-036: Läufe auf `96968b40` | Worktree `build/wt709b`, `flutter test --reporter json` für `cash_book_claims_test.dart` und die acht gelöschten Dateien → `o4.json`, `o4_names.tsv` | alle grün; Zahlen in „Gelöscht“ und B-0 Nr. 6; `cash_book` nachher 6 = 10 − 4, Namen identisch |
| O-5 | AC-039: Vorher-Lauf der ganzen Suite und Begründung 4972 gegenüber 4950 | Worktree `build/wt709`, `flutter test --no-pub --reporter json` → `before_all.json`; Vergleich `ci_ok.json` gegen `local_ok.json` | 4972/130/18/52, Exit 1; einzige Abweichung `sdk_registration_test.dart` (22 in der CI übersprungen, vodozemac) (B-8 Nr. 3) |
| – | Sauberkeit des Hauptarbeitsbaums | `git worktree remove --force` für beide, `git worktree prune`, `git worktree list` | nur der Hauptarbeitsbaum; `git status --short`, `git diff --stat` (leer), `git diff --cached --stat` (24 files, 394+, 1392−) vorher und nachher gleich |

**Neu-Erhebung O-1 und O-2 (Hinweis docs B F-2 aus Iteration 3).** Die Rohausgaben dieser beiden Läufe liegen nicht unter `build/fn709-belege/`. Der Orchestrator legt sie vor dem Schreiben des PR-Texts im Wegwerf-Worktree neu an, nach den Worktree-Regeln:
- `git worktree add --detach build/wt709 3016bd43`;
- nur `test/tool/removed_paths_test.dart` aus dem Hauptarbeitsbaum kopieren, `flutter test test/tool/removed_paths_test.dart` mit Ausgabe und Exit-Code nach `build/fn709-belege/o1.txt` des Hauptarbeitsbaums;
- die Datei im Worktree wieder entfernen, nur `test/tool/removed_paths_state_test.dart` kopieren, dasselbe nach `build/fn709-belege/o2.txt`;
- Worktree entfernen, Vergleich von Status und Diff des Hauptarbeitsbaums vorher und nachher.

Erwartet sind die Ergebnisse der Tabelle: `+2 -2` (T1 mit den 20 Dateien, T2 mit beiden Zeilen) bzw. `+0 -6`, je Exit 1. Der PR-Text zitiert aus `o1.txt` und `o2.txt`. Weicht ein Ergebnis ab, gilt die Zeile der Tabelle als nicht bestätigt: Der PR-Text nennt das neue Ergebnis, und der Orchestrator klärt die Ursache vor dem PR.

**Offen (nicht ausgeführt, im Bericht und im PR-Text einzeln zu nennen; O-7 geplant):**

| # | Beleg | Grund | Ersatz |
|---|---|---|---|
| O-6 | Teststrategie zu AC-026: Lauf von `architecture_contacts_test.dart` gegen eine fremde Marke | im Hauptarbeitsbaum nur über eingecheckte Dateien; in einem Wegwerf-Worktree möglich, bisher nicht ausgeführt | Review von `support/release_markers.dart` |
| O-7 | S3: Negativfälle über eine geänderte `.gitignore` oder einen geänderten Index | **geplant** (Design-Gate Iteration 3, security A F-1): Wegwerf-Worktree `build/wt709c` nach dem Fix, echtes `git add -f store/x.txt` und geänderte `.gitignore` (B-6 Nr. 7) | bis zum Lauf: Rot von (a) auf `3016bd43` (O-2) und auf dem Teilstand (B-2); `ls-files -ci` mit Ordnermuster (B-6 Nr. 6); Review. Nach dem Lauf das Ergebnis aus `o7.txt` |
| O-8 | S3: Lauf ohne `git` im `PATH`, falls `git` und `flutter` nicht trennbar sind | Umgebung | Review (R19) |
| O-9 | `semgrep`-Lauf (B-8 Nr. 6), nur falls das Werkzeug weiter fehlt | Werkzeug nicht installiert, Nachinstallieren nicht Teil des Laufs | `gitleaks`, Durchsicht |

Wird O-6 in einem Wegwerf-Worktree nachgeholt, gelten die Worktree-Regeln oben; für O-7 gilt B-6 Nr. 7. Der Entwurf ändert sich dadurch nicht.

## Dokumentationsplan

- Kein TSDoc, weil sich kein exportiertes Symbol ändert.
- Kein CHANGELOG, das Projekt führt keinen. Statt eines ADR gilt E-116 in `docs/ENTSCHEIDUNGEN.md` (Projektkonvention).
- Commit nach Conventional Commits, z. B. `fix(test): #709 Tests zu entfernten Ordnern entfernen, Wächter, Zustandstests und .gitignore`.
- PR mit `Closes #709` (Q-03 entschieden), kein Plattform-Pflichtschritt.
- Keine Nutzertexte, also keine l10n-Änderung.
- Die Kopfkommentare der neuen Testdateien erklären das Warum (STD-DOC-05) und folgen der Kommentarregel.
- In allen Dokumenten ändern sich nur die genannten Stellen. Der übrige Text bleibt Zeichen für Zeichen.
- Kein Dokument behauptet einen Lauf, der nicht ausgeführt ist. Repository-Dokumente nennen keine Zählzeilen und keine Ergebnisse auf `3016bd43`. Die ausgeführten Läufe und ihre Zahlen stehen im PR-Text (D11).

**Zählung der Wächter-Tests in Dokumenten.** E-116 (D1) und der Codetestplan (D10) nennen T1 und T2 als Kern und T3, T4 als Selbstprüfungen. Testnamen stehen sinngemäß ohne Anführungszeichen (Befund docs B F-6).

**D1 `docs/ENTSCHEIDUNGEN.md`** (AC-026). Am Dateiende, nach dem letzten Punkt von E-115 („- **Nachtrag Android (2026-12-02, Issue #666):** …“), folgt eine Leerzeile und dieser Eintrag (verbindlich):

```
## E-116 Store-Texte, Datenschutzerklärung und Exportunterlagen nur lokal, Tests zu diesen Dateien entfallen (2026-12-12, Issue #709, Entscheidungen des Herausgebers)

- **Frage:** `flutter test` scheitert auf `main` (CI-Lauf 48256372501, Stand `650d7aa8`: 4950 bestanden, 70 fehlgeschlagen), weil 18 Testdateien aus `store/` und `docs/export-compliance/` lesen; `4e5ee067` löscht `docs/export-compliance/` (5 Dateien), `650d7aa8` löscht `store/` (120 Dateien). Wo liegen die Dateien künftig, was ersetzt die Prüfungen, und was wird aus den Werkzeugen?
- **Entscheidung (Herausgeber):** Entscheidung vom 09.12.2026: Das Löschen von `store/` und `docs/export-compliance/` ist Absicht. **Die Tests entfallen mit den Dateien.** Entscheidung vom 10.12.2026: `docs/export-compliance/` (Unterlagen zur Verschlüsselungsdeklaration, ANSSI) bleibt nur lokal beim Herausgeber und wird über `.gitignore` vom Repository ausgeschlossen. Entscheidung vom 11.12.2026 (R2 in #636): Store-Texte, Release Notes und Datenschutzerklärung liegen künftig nur lokal beim Herausgeber, wie schon `docs/export-compliance/`. Maßgeblich nach außen ist die veröffentlichte Erklärung auf der Website (`lib/domain/privacy_policy_links.dart`). `store/` und `docs/export-compliance/` liegen nicht mehr im Repository, die Wächter entfallen mit den Dateien (#709); `.gitignore` schließt `/store/` und `/docs/export-compliance/` aus. Entscheidung vom 12.12.2026 (Option A): Der neue Wächter hat zwei Kerntests und zwei Selbstprüfungen; Zustände, die sich billig prüfen lassen (entfernte Testdateien, `.gitignore`-Abschnitt und seine Wirkung, dieser Eintrag, der Hinweis in `docs/STORE.md`, die Links im README), binden eigene Tests; für die übrigen Abnahmekriterien, die nur Befehle und Durchsicht belegen, gilt eine Ausnahme von der Regel „ein Test je Abnahmekriterium“, der Nachweis steht im PR zu #709.
- **Kein Test prüft mehr:**
  1. Gleichlauf der deutschen und englischen Datenschutzerklärung (Abschnitte, Zahlen, Stand).
  2. Abgleich der Erklärung mit den App-Texten (Herausgeber-Angaben, Meldungen, Kassenbuch, Avatar-Foto, Lesebestätigung, Geburts- und Gedenktage, zuletzt geöffnetes Gespräch, Avatar-Wahl als Metadatum).
  3. Store-Beschreibungen und Release Notes gegen den Code (`CashBookFlags`, `AvatarPhotoFlags`, aktuelle Version, Längen 500/4000, Wortregeln, Begriffe „Benutzer-ID“ und „Notfall-Schlüssel“, keine Zusage „nur auf dem Gerät“).
  4. Review-Notizen: zitierte Beschriftungen stehen so in der App.
  5. Play-Bilderpaket: Dateien, Format, Größe.
  6. Exportunterlagen nennen das Avatar-Foto.
  7. Übernahme der Kontakt-Entwürfe.

  Name, Anschrift mit Land und Kontaktadresse des Herausgebers im App-Text werden nicht mehr gegen eine Quelle geprüft. Der Ersatztest bindet nur „genau eine E-Mail-Adresse“.
- **Weiter geprüft:** die App-Texte selbst (alle `privacy*`-Zusicherungen der Claim-Tests, `privacy5Body` zu den Meldungen, `eventReadOnly`), `docs/STORE.md`, `README.md`, `Concept.md`, die Play-Überschriften. Neu: die Zustandstests in `test/tool/removed_paths_state_test.dart` (die acht entfernten Testdateien fehlen; der `.gitignore`-Abschnitt steht wörtlich; git schließt beide Ordner aus, aber weder Testquellen noch App-Code, und keine eingecheckte Datei ist ausgeschlossen, was auch ein `git add -f` aufdeckt; dieser Eintrag steht genau einmal und ohne Freigabemarke; der Hinweis am Anfang von `docs/STORE.md`; die Links im README auf die veröffentlichte Erklärung).
- **Zu den drei Fragen des Issues:** (1) Store-Texte, Release Notes, Datenschutzerklärung (Entscheidung vom 11.12.2026, R2 in #636) und Exportunterlagen (Entscheidung vom 10.12.2026) liegen nur lokal beim Herausgeber; beide Ordner sind in `.gitignore` ausgeschlossen. Maßgeblich nach außen ist die veröffentlichte Datenschutzerklärung (Adressen in `lib/domain/privacy_policy_links.dart`). (2) Die Wächter entfallen, einen Ersatz für den Abgleich zwischen App-Text und Erklärung gibt es nicht. (3) Die Werkzeuge bleiben im Repository unverändert, `tool/build_export_pdfs.py` liest den lokalen, nicht versionierten Ordner.
- **Ältere Einträge:** Ältere Einträge, die auf diese Pfade oder Tests verweisen, beschreiben den damaligen Stand und werden nicht nachgezogen.
- **Neuer Wächter:** `test/tool/removed_paths_test.dart`. Kern sind zwei Tests. Der erste liest alle `*.dart` unter `test/` und `integration_test/` (rekursiv), sich selbst ausgenommen, und erwartet, dass keine Datei eine der fünf Zeichenfolgen enthält: `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`. Der Wächter trifft auch Kommentare; ein vorangestelltes `test/` zählt nicht. Verweise auf frühere Dateien stehen deshalb nur mit Dateinamen ohne Ordner. Der zweite prüft, dass die Ordner der Store-Texte und der Exportunterlagen in `.gitignore` ausgeschlossen sind: Er erwartet je eine Zeile, die nach Abschneiden von Leerraum genau `/store/` bzw. genau `/docs/export-compliance/` lautet. Die Suchmuster und beide erwarteten Zeilen sind im Wächter aus zwei Teilen zusammengesetzt, damit er sich nicht selbst trifft, falls die Selbstausnahme einmal wegfällt. Die Meldung nennt Datei, Muster bzw. fehlende Zeile und #709. Dazu kommen zwei Selbstprüfungen: Der Wächter enthält keines der Muster als Literal, und seine Trefferlogik hält an Grenzfällen und an einer Kontrolldatei im temporären Ordner (fremder Pfad gemeldet, eigener nicht).
  - **Kein Test auf das Fehlen der Ordner im Arbeitsverzeichnis:** `tool/make_icons.py` und `tool/preview/compose_store_images.py` legen `store/graphics/` bzw. `store/screenshots/android` lokal an, und der Herausgeber führt beide Ordner lokal; ein Test auf das Fehlen der Ordner wäre dort rot, obwohl nichts eingecheckt ist. Das Einchecken verhindert stattdessen `.gitignore`, geprüft vom zweiten Wächter-Test.
  - **Bewusste Grenzen:** Der Wächter erkennt nur diese fünf Präfixe, keine anderen fehlenden Pfade und keine Pfade, die aus Variablen zusammengesetzt werden; er liest nur `*.dart` (heute nennt unter `test/` und `integration_test/` keine andere Dateiart diese Pfade). Für beide Ordner verhindert der `.gitignore`-Eintrag das versehentliche Einchecken; ein absichtliches `git add -f` erkennt der Wächter nur, wenn ein Test unter `test/` oder `integration_test/` wieder auf einen der fünf Präfixe verweist.
```

Herkunft der Punkte (für Review, nicht Teil des Eintrags):

| Punkt | AC-026 | Quelle |
|---|---|---|
| Frage | – | Fassung 4, 1. Ursache, mit Berichtigung der Prüfer zu Fassung 3, Nr. 2 |
| Entscheidung | (a) | Fassung 4 Kopf und 2.6; Fassung 5 Kopf (R2); Option A vom 12.12.2026 (`requirements.md`, Kontext) |
| Kein Test prüft mehr, Punkte 1 bis 7, Satz zu den Herausgeber-Angaben | (b) | Fassung 4, 2.6; Hinweis der Prüfer zu Fassung 3. Der Satz zu den Herausgeber-Angaben steht seit der Überarbeitung nach Iteration 3 im Wortlaut von AC-026 (b) |
| Weiter geprüft | (c) | Fassung 4, 2.6; neu der Satz zu den Zustandstests (AC-026 (c)) |
| Zu den drei Fragen | (d) | Fassung 5, 2.6 (1); Fassung 4, 2.6 (2), (3) |
| Ältere Einträge | (e) | Fassung 4, 2.6 |
| Neuer Wächter, Fehlen der Ordner, Bewusste Grenzen | (f) | Fassung 4 und 5, 2.4; Fassung 5, „Ebenfalls geändert“ Nr. 1 und 2 im Wortlaut. Kern und Selbstprüfungen nach Option A; Testname des zweiten Tests sinngemäß ohne Anführungszeichen (docs B F-6) |

Verbindlich für D1:
- Die Punkte (a) bis (f) sind vollständig enthalten.
- Keine Zeile beginnt (auch nach `trimLeft()`) mit `MARKE:` (S4, `architecture_contacts_test.dart`).
- „Gesprächsleiste“ kommt nicht vor (`docs_consistency_test.dart`).
- Keiner der überholten Sätze kommt vor (B-7 Nr. 3).
- Der Eintrag nennt `.gitignore` und `test/tool/removed_paths_test.dart` (S4) und hat keine Zeile, die mit `## ` beginnt.
- Der Satz unter „Bewusste Grenzen“ zu `git add -f` gilt für den Wächter, im Wortlaut von Fassung 5, Nr. 2. Dass `git add -f` nach dem Einchecken durch den Zustandstest auffällt, steht unter „Weiter geprüft“. Beides widerspricht sich nicht.
- „Bewusste Grenzen“ bleibt im Wortlaut von Fassung 5 (AC-026 (f)), also bei „keine Pfade, die aus Variablen zusammengesetzt werden“. Die Umgehung über benachbarte Literale (Hinweis docs B F-2) nennen D10 und der PR-Text ausdrücklich (R23). E-116 wird dafür nicht vom vorgegebenen Wortlaut gelöst.

**D2 `docs/STORE.md`** (AC-027). Nach Zeile 1 und der bestehenden Leerzeile werden eingefügt: eine Zeile mit dem Hinweis und eine Leerzeile. Danach folgt unverändert „Stand: 2026-12-04. …“ (heute Zeile 3, geprüft). Der Hinweis ist eine einzige Zeile:

```
> **Hinweis (#709, E-116):** Die Ordner `store/` und `docs/export-compliance/` liegen seit dem 09.12.2026 nicht mehr im Repository, sondern nur lokal beim Herausgeber, und sind in `.gitignore` ausgeschlossen. Die Pfadangaben in diesem Dokument beschreiben den lokalen Ablageort. Die im Dokument genannten Tests zu diesen Dateien sind entfallen. `privacyPublisherBody` wird nicht mehr gegen die Erklärung geprüft; ein Test bindet nur noch genau eine E-Mail-Adresse. Nach außen maßgeblich ist die veröffentlichte Datenschutzerklärung auf der Website; die Angabe „(maßgeblich)“ bei der deutschen Erklärung bezieht sich nur noch auf die lokale Vorlage. `tool/make_icons.py` und `tool/preview/compose_store_images.py` schreiben ihre Ausgaben lokal unter `store/`; eingecheckt wird davon nichts.
```

- Der Satz zu `privacyPublisherBody` betrifft die Regel von heute Zeile 31 (Befund docs B F-5).
- Keine Zeile des Hinweises beginnt mit `Stand: ` (S5).
- `git diff --numstat` zeigt `2 0` (B-7 Nr. 7).
- Der übrige Text bleibt Zeichen für Zeichen, weil mehrere Tests Wendungen daraus verlangen: Kassenbuch-Zeile, Lesestatus, Gedenktage, Abschnitt 4b, beide Website-Adressen in Backticks (`privacy_full_policy_link_test.dart`).

**D3 `README.md`** (AC-028):
- **„## Release“, heute Zeile 151:** „[`docs/STORE.md`](docs/STORE.md); contents of the listings under `store/`. Release bundles:“ wird zu „[`docs/STORE.md`](docs/STORE.md). Release bundles:“.
- **„## Own server, privacy“, heute Zeile 157:** „- [Privacy policy / Datenschutzerklärung (Deutsch)](store/privacy/privacy-policy.de.md) for iOS, macOS, Windows,“ wird zu: `- Privacy policy (published on the website): [Datenschutzerklärung (Deutsch)](https://familynexus.inneso.de/datenschutz.html) and [English translation](https://familynexus.inneso.de/en/datenschutz.html), for iOS, macOS, Windows,`
  - Zeile 158 bleibt.
  - Die Adressen sind zeichengleich mit `PrivacyPolicyLinks.de`/`.en` (S6, geprüft).
- Im Arbeitsbaum ist Zeile 157 heute der einzige Treffer des Linkmusters aus S6 (geprüft; O-2 und B-2 melden genau einen Treffer `](store/`).
- Die von `docs_consistency_test.dart` (heute Zeile 41, 176) verlangten und die von `private_events_claim_test.dart` verbotenen Wendungen sind nicht berührt.

**D4 `docs/ARCHITEKTUR.md`** (AC-029). Abschnitt „## Kontakte und Gruppen (…)“, heute Zeile 119. Der Halbsatz „die Store-Texte und die Datenschutzerklärung sind übernommen (`store/metadata/`, `store/privacy/`), `store/drafts/1.3.0-kontakte/` ist nur noch der Entwurfsstand (der Entwurf für `docs/STORE.md` darin ist noch offen)“ wird zu „die Store-Texte und die Datenschutzerklärung liegen nicht mehr im Repository (#709)“. „Grenzen“ und „freigeschaltet“ bleiben. „in Entwicklung“, „liegen als Entwurf“ und „ContactFlags.enabled == false“ kommen nicht vor.

**D5 `docs/TESTPLAN_KONTAKTE.md`** (AC-030), Abschnitt „## 7. Freigabe (Herausgeber)“. Der Vermerk steht überall wörtlich klein geschrieben als „entfällt seit #709 (Dateien und Tests nicht mehr im Repository)“ (Hinweis docs A F-3):
- Zeile 101: hinter „`store/drafts/1.3.0-kontakte/STORE.md.contacts.md`“ steht „, entfällt seit #709 (Dateien und Tests nicht mehr im Repository)“.
- Zeile 104 („4. Entwürfe aus `store/drafts/1.3.0-kontakte/` übernommen; `test/store/contacts_drafts_test.dart` im Zweig `ContactFlags.enabled == true` grün.“): vor dem abschließenden Punkt wird eingefügt „ (entfällt seit #709 (Dateien und Tests nicht mehr im Repository))“. Die Zeile endet dann mit „… grün (entfällt seit #709 (Dateien und Tests nicht mehr im Repository)).“
- Zeile 105: „`release_notes_test`, `privacy_policy_parity_test`: Datum und Zahlen)“ wird zu „`release_notes_test` und `privacy_policy_parity_test` (beide: entfällt seit #709 (Dateien und Tests nicht mehr im Repository)): Datum und Zahlen)“. `test/l10n/*_claims_test.dart` und `metadata_claims_test` bleiben ohne Vermerk.

**D6 `docs/KONTAKTE.md`** (AC-030):
- Zeile 58 (B11): „`store/metadata/*/review_notes.txt`, Datenschutz, STORE.md“ wird zu „`store/metadata/*/review_notes.txt` (entfällt seit #709 (Dateien und Tests nicht mehr im Repository)), Datenschutz, STORE.md“.
- Zeile 536 und 538: am Ende der Spalte „Stand (K6)“ wird angehängt „; entfällt seit #709 (Dateien und Tests nicht mehr im Repository)“.
- Zeile 536, zusätzlich in der Spalte „Änderung“ (Vollständigkeitsprüfung Iteration 3): „`test/store/review_notes_test.dart` beachten.“ wird zu „`test/store/review_notes_test.dart` beachten (entfällt seit #709 (Dateien und Tests nicht mehr im Repository)).“ Die Anweisung nennt den entfallenen Test im Präsens; der Vermerk am Ende der Zeile allein stünde in einer anderen Spalte.
- Kein „Gesprächsleiste“.

**D7 `docs/OFFEN.md`** (AC-031). Heute Zeile 38–39: „(`docs/STORE.md` und `store/` sind noch iPhone-only und unverändert)“ wird zu „(`docs/STORE.md` ist noch iPhone-only und unverändert; `store/`: nicht mehr im Repository (#709))“.

**D8 `User E2E Test/Testplan_FamilyNexus.md`** (AC-032; Nummern geprüft):
- **Zeile 3:** „**Planversion: 1.66** (04.12.2026)“ wird zu „**Planversion: 1.67** (12.12.2026)“, der Rest der Zeile bleibt.
- **G-03 (Zeile 267):** `| G-03 | – | **Entfallen (#709):** früher `flutter test test/store/review_notes_test.dart` (Review-Notizen gegen die App, #13); der Test ist mit den Review-Notizen aus dem Repository entfernt (E-116) | entfällt | | – | |`. Die Schrittnummer bleibt.
- **G-06 (Zeile 270):** „`store/metadata/ios/review_notes.txt` (bzw. `macos/`) Schritt für Schritt in der App nachvollziehen“ wird zu „die beim Store eingereichten Review-Notizen (liegen beim Herausgeber) für iOS bzw. macOS Schritt für Schritt in der App nachvollziehen; ohne diese Vorlage ist der Schritt nicht ausführbar und gilt dann als nicht getestet“. Die Klammer steht wörtlich wie in AC-032, die Plattform außerhalb (Befund docs A F-1 aus Iteration 3).
- **B-19 (Zeile 160):**
  - (a) „(#296; dieselben Aussagen stehen in der Store-Fassung `store/privacy/privacy-policy.*.md`, Test `privacy_policy_notifications_test.dart`)“ wird zu „(#296; den App-Text prüft `test/l10n/notifications_claim_test.dart`)“.
  - (b) „die Store-Fassungen `store/privacy/privacy-policy.de.md` und `.en.md` tragen „Stand: 2. Dezember 2026“ bzw. „Last updated: 2 December 2026““ wird zu „die veröffentlichte Datenschutzerklärung (Adressen aus `lib/domain/privacy_policy_links.dart`, de und en) nennt einen Stand; der Tester notiert den dort angegebenen Stand, statt ein Datum vorauszusetzen (ist die Seite nicht abrufbar, gilt dieser Teil als nicht getestet)“.
  - (c) „(Name, Anschrift und E-Mail für Datenschutzanfragen wie in der Store-Fassung)“ wird zu „(Name, Anschrift und E-Mail für Datenschutzanfragen wie in der veröffentlichten Datenschutzerklärung; ist die Seite nicht abrufbar, gilt dieser Vergleich als nicht getestet)“.
- **I-34 (Zeile 387):** der Satz zur Store-Seite mit „Stand: 2. Dezember 2026“ wird wie B-19 (b) gefasst.
- **Abdeckungsmatrix:** Zeile 502 „| Review | Review-Notizen automatisch und manuell (#13), Person ohne Vorwissen | G-03, G-06, G-07 |“ wird zu „| Review | Review-Notizen automatisch (entfallen (#709)) und manuell (#13), Person ohne Vorwissen | G-03 (entfallen (#709)), G-06, G-07 |“ („automatisch“ meint G-03, Vollständigkeitsprüfung Iteration 3), Zeile 567 „| TC-15 | G-03, G-06 |“ wird zu „| TC-15 | G-03 (entfallen (#709)), G-06 |“.
- **Anhang E, neue Zeile direkt nach P-111 (Zeile 733):** `| P-112 | G-03, G-06, B-19, I-34, Abdeckungsmatrix | Store-Texte, Review-Notizen und Datenschutzerklärung liegen seit #709 nicht mehr im Repository (nur lokal beim Herausgeber, E-116); der Plan verwies auf Pfade unter `store/` und auf entfernte Tests | G-03 als entfallen gekennzeichnet, die Schrittnummer bleibt; G-06 nennt die beim Store eingereichten Review-Notizen (liegen beim Herausgeber), ohne diese Vorlage nicht getestet; B-19 nennt für die Meldungen `test/l10n/notifications_claim_test.dart`, Stand sowie Name, Anschrift und E-Mail gelten gegen die veröffentlichte Erklärung (Adressen aus `lib/domain/privacy_policy_links.dart`), der Tester notiert den Stand; I-34 wie B-19 für den Stand; Abdeckungsmatrix: G-03 und die automatische Prüfung der Review-Notizen entfallen. Unverändert: P-93, P-111 und die Versionshistorie (Verlauf) |`
- **Versionshistorie, neue Zeile direkt nach `| 1.66 | 04.12.2026 | …` (Zeile 923):** `| 1.67 | 12.12.2026 | Basis `main` @ `3016bd43` + #709 | Store-Texte, Review-Notizen und Datenschutzerklärung nur lokal beim Herausgeber (#709, E-116, P-112): G-03 entfallen, G-06 mit der eingereichten Vorlage, B-19 und I-34 gegen die veröffentlichte Erklärung, Abdeckungsmatrix |`
- Unverändert bleiben P-93 (Zeile 717), P-111 (Zeile 733) und die Versionshistorie-Zeile mit „Store-Fassung“ (Zeile 895).
- Keine neue Zeile enthält „KN1b“ (`testplan_1_56_test.dart`). Höhere Planversionen lässt der Test zu.

**D9 `User E2E Test/Checkliste_Geraetenachtests.md`** (AC-033). Punkt „#119 K6 …“ (Zeile 58), Teil (3): „Entwürfe in `store/drafts/1.3.0-kontakte/` lesen, …, im Freigabe-PR übernehmen“ erhält den Vermerk „(entfällt seit #709)“ direkt hinter „lesen“ und hinter „übernehmen“. Die übrigen Teile bleiben.

**D10 `User E2E Test/Codetestplan_Offene_Issues.md`** (AC-034):
- **Zeile 3:** „Stand: 2026-12-04 (Einträge #655, #659, #635), zuvor …“ wird zu „Stand: 2026-12-12 (Eintrag #709), 2026-12-04 (Einträge #655, #659, #635), zuvor …“.
- **Neue Zeile am Ende der Tabelle Gruppe A, nach „| #653 …“ (Zeile 74):**
  > `| #709 Tests zu den entfernten Ordnern der Store-Texte und Exportunterlagen, Wächter, Zustandstests und `.gitignore` (E-116) | `test/tool/removed_paths_test.dart`: zwei Kerntests (Testquellen `*.dart` unter `test/` und `integration_test/` ohne die fünf Präfixe `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`, ein vorangestelltes `test/` zählt nicht; die zwei `.gitignore`-Zeilen `/store/` und `/docs/export-compliance/`) und zwei Selbstprüfungen (der Wächter enthält keines der Muster als Literal; Grenzfälle und Kontrollfall mit einer Datei im temporären Ordner). `test/tool/removed_paths_state_test.dart`: sechs Zustandstests (die acht entfernten Testdateien fehlen; `.gitignore`-Abschnitt wörtlich; Wirkung per `git check-ignore --no-index` und `git ls-files -ci --exclude-standard`; E-116 genau einmal ohne Freigabemarke; Hinweis am Anfang von `docs/STORE.md`; Links im README auf die veröffentlichte Erklärung). Rot ohne und grün mit Fix, Belege im PR zu #709. Ersatztests ohne entfernte Datei: `test/l10n/notifications_claim_test.dart` (`privacy5Body`), `test/l10n/wording_test.dart` (`eventReadOnly`), `privacy_summary_claims_test.dart` (`privacyPublisherBody`: genau eine E-Mail-Adresse), `terminology_test.dart` (Test 6), `test/store/play_screenshots_test.dart` (Reihenfolge) | Bewusste Grenzen siehe E-116 (nur diese fünf Präfixe; zusammengesetzte Pfade fallen nicht auf, auch nicht aus benachbarten Literalen; nur `*.dart`); der Zustandstest zur Wirkung braucht `git`, fehlt es, ist er rot. Kein Test prüft mehr die Inhalte der lokalen Ordner (Liste in E-116). Pflichtteil `flutter analyze`, `flutter test`; kein Matrix-Ablauf, daher kein `tool/e2e.sh` | keiner |`
  >
  > Die fünf Präfixe stehen nur in dieser Datei unter `User E2E Test/`, nicht unter `test/`. Der Wächter liest sie nicht.
  - Der Satz „Rot ohne und grün mit Fix, Belege im PR zu #709“ ist jetzt durch Läufe gedeckt:
    - Rot ohne Fix ist auf `3016bd43` im Wegwerf-Worktree ausgeführt (O-1, O-2).
    - Grün mit Fix belegt B-2 nach der Implementierung, vor dem Commit. Ohne bestandenen Grün-Lauf wird nicht committet. Der Satz kommt also nie ohne ausgeführten Lauf ins Repository.
    - Zählzeilen, Stände und Befehle nennt das Dokument nicht. Sie stehen im PR-Text (D11).
  - Der Teil „auch nicht aus benachbarten Literalen“ übernimmt den Hinweis docs B F-2 (R23).
- **Vermerke „Test seit #709 entfallen“**, je direkt am betroffenen Test:
  - Zeile 28 (#637): hinter `test/store/privacy_policy_contact_test.dart (…)` und am Ende des ganzen Stand-Datum-Teils, also hinter „… `read_receipts_claim_test.dart`, `restore_chat_claim_test.dart` nachgezogen“. Die Stand-Datum-Prüfungen aller vier dort genannten Dateien entfallen: `privacy_policy_parity_test.dart` ganz, in `cash_book_claims_test.dart`, `read_receipts_claim_test.dart` und `restore_chat_claim_test.dart` nach AC-014, AC-020 und AC-021 (Befund docs B F-1 aus Iteration 3);
  - Zeile 38 (#655): in der Spalte „Code-Test“ hinter `test/store/release_notes_test.dart (…)` und `test/store/description_test.dart (#655)`; in der Spalte „Lücke“ hinter „Zusätzlicher Wächter: iOS und macOS tragen dieselben Release Notes“ (vor dem Satzpunkt);
  - Zeile 39 (#659): in der Spalte „Code-Test“ hinter „T5 Beschreibungen und Release Notes unter `store/metadata/**`“ steht „(Test seit #709 entfallen; Ersatz: Test 6, der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009))“; in der Spalte „Lücke“ je „(Test seit #709 entfallen)“ hinter „T5 prüft `promotional_text.txt`, `subtitle.txt`, `keywords.txt`, `review_notes.txt` nicht“ (vor dem Satzpunkt), hinter „Der Store-Wächter (Test 5)“ und hinter „verworfener Begriff in `promotional_text`/`review_notes` (nicht unter den vier Dateinamen)“;
  - Zeile 40 (#635): hinter dem Teil zu `privacyPublisherBody` mit Name, Anschrift und E-Mail aus der Erklärung steht „(Test seit #709 entfallen; Ersatz: genau eine E-Mail-Adresse, je ARB genau einmal)“;
  - Zeile 44 (#486): hinter `test/store/store_wording_test.dart`;
  - Zeile 56 (#526) und 57 (#516): hinter `test/store/privacy_policy_parity_test.dart`;
  - Zeile 62 (#348): hinter `test/store/description_test.dart`;
  - Zeile 88 (#446): hinter `test/store/release_notes_test.dart (vorhanden, PR #474)`;
  - Zeile 89 (#447): hinter `test/store/privacy_policy_parity_test.dart` und `privacy_policy_notifications_test.dart`;
  - Zeile 128 (#119): hinter „`contacts_drafts_test` (Entwürfe, Übernahmezweig)“.
  - Übrige Spalten geprüft (Hinweis docs B F-1 aus Iteration 2, erneut in der Vollständigkeitsprüfung Iteration 3), im Dokument selbst: Die Zeilen 28, 40, 44, 56, 57, 61, 62, 88 und 89 beschreiben in den Spalten „Lücke“ und „Plattform-Pflichtschritt“ keinen entfallenen Test als bestehend; Zeile 128 hat nur die Spalte „Grund“, der Vermerk steht dort am Test. Ohne Vermerk bleiben Protokolle früherer Gegenproben, weil sie den damaligen Lauf beschreiben: Zeile 38 „Im Test (13 Mutationen) ungefangen …“, Zeile 39 „Rot-Gegenprobe … T5 ist auch ohne Fix grün (Schutz für #655)“ (in derselben Zelle direkt hinter dem T5-Vermerk) und Zeile 40 „Rot-Gegenprobe …“. Zeile 40 „Lücke“ nennt `store/privacy/*.md` nur als Vergleichsgegenstand der Website, keinen Test; der Satz bleibt.
- **Zeile 61 (#349):** hinter `test/store/play_screenshots_test.dart` steht „(seit #709: Bildprüfung entfallen, Überschriften und Aufnahmedaten bleiben)“.
- **Zeile 37 (#658):** „Exportunterlagen (`docs/export-compliance/`)“ wird zu „Exportunterlagen (`docs/export-compliance/`, Ordner seit #709 nur lokal beim Herausgeber)“ (Q-02).

`Sprint/sprint_1.3.md` (Vorgabe des Herausgebers) und alle Verlaufsdokumente (Out of Scope) bleiben unverändert. Ebenso `tool/`, `.github/`, `.claude/`, `.quality/`, `.githooks/` und `lib/`.

**D11 PR-Text** (kein Repository-Inhalt). Er enthält:
- **Kopf:** `Closes #709` (Q-03 entschieden, 12.12.2026). Grundlage ist die Abnahmeregel Code-Test (E-103): Regressionstest rot ohne und grün mit Fix, `flutter analyze`, `flutter test`, CI grün. Kein Plattform-Pflichtschritt.
- **Ursache:** 70 Fehlschläge, 52 `PathNotFoundException`, 18 `existsSync`-Fehler.
- **Änderungen:**
  - Übersicht nach „Erwartete Änderungsbereiche“;
  - Testnamen mit AC-ID (Q-01), als Abweichung vom Wortlaut des Issues;
  - Wächter mit zwei Kerntests und zwei Selbstprüfungen, Zustandstests, Hinweis zur Ausnahme von STD-TEST-01 (Option A);
  - Vermerk Codetestplan Zeile 37 (Q-02).
- **Pflichtangaben (AC-040):**
  - (a) Abweichung: `Sprint/sprint_1.3.md` bleibt unverändert, weil der Sprintplan vom 12.12.2026 (PR #739) R2 und D1 schon enthält. Die Sprintplan-Änderungen aus Fassung 4/5 entfallen.
  - (b) Zeile 12 des Sprintplans („**`main` ist rot:** …, Behebung #709“) ist mit dem Merge überholt und wird hier nicht geändert.
- **Belege:**
  - B-0 bis B-9 mit der Tabelle „Abschnitt 3 des Issues → Belegplan“;
  - **ausgeführte Läufe in Wegwerf-Worktrees** (Option B, Tabelle „Ausgeführt“), je mit Befehl, Zählzeile und Exit-Code:
    - Rot auf `3016bd43`: Wächter `+2 -2` (T1 mit den 20 Dateien, T2 mit beiden Zeilen), Zustandstests `+0 -6` mit den Ursachen je Test, zitiert aus den neu erhobenen `o1.txt` und `o2.txt` (Absatz „Neu-Erhebung O-1 und O-2“);
    - Wegwerf-Probe zu AC-005 an der eingecheckten `test/l10n/wording_test.dart` im Worktree;
    - Vorher-Namen per JSON auf `3016bd43` und der Namensvergleich je gekürzter Datei;
    - Läufe auf `96968b40` mit den Zahlen je Datei;
    - erneute Vorher-Messung der ganzen Suite.
    - Dazu der Ort (`build/wt709`, `build/wt709b`, nicht `/tmp`, mit Grund), das Entfernen der Worktrees und der Vergleich von Status und Diff des Hauptarbeitsbaums vorher und nachher;
  - zusätzlich der Teilstand im Hauptarbeitsbaum (`+3 -1`, `+1 -5`) und Grün mit Fix (`+4`, `+6`);
  - O-7 mit dem Ergebnis aus B-6 Nr. 7 (`o7.txt`: echtes `git add -f store/x.txt` und geänderte `.gitignore` im Worktree `build/wt709c`); ist der Schritt nicht gelaufen, als nicht ausgeführt;
  - Nachweis der 25 AC aus der Ausnahme;
  - vollständige Liste der entfallenen Zusicherungen (B-1a);
  - lokale Vorher-Zahl mit Begründung der Abweichung 4972 zu 4950. Ursache: 22 OAuth-Tests in `test/data/sdk_registration_test.dart`, in der CI ohne vodozemac übersprungen. Erwartet nach dem Fix: lokal 4996, CI 4974;
  - **nicht ausgeführte Belege O-6 und O-8 einzeln** (und O-9, falls `semgrep` fehlt), je mit Grund und Ersatz;
  - Prüfung der git-Historie (Hinweis security B F-2): Die entfernten Review-Notizen sind in `650d7aa8~1` noch lesbar und enthalten nur den Platzhalter für den Notfall-Schlüssel, kein echtes Geheimnis.
  - Historie der Exportunterlagen (Hinweis security A F-2 aus Iteration 3, B-8 Nr. 6): Die Historie wird bewusst nicht umgeschrieben. Die Exportunterlagen in `4e5ee067~1` beschreiben die Verschlüsselung und enthalten keine Geheimnisse; der PR-Text nennt das Ergebnis der Durchsicht, keine Inhalte.
- **Risiken**, Fassung 4, 4., mit diesen Anpassungen:
  - Punkt 3 nach Fassung 5, Nr. 3, **berichtigt um den Zustandstest:** „Beide Ordner können nur noch mit `git add -f` ins Repository zurückkommen. Geschieht das, meldet der Zustandstest zur Wirkung von `.gitignore` die eingecheckten Dateien; die alten inhaltlichen Prüfungen fehlen trotzdem. Der Eintrag E-116 in `docs/ENTSCHEIDUNGEN.md` beschreibt, was entfallen ist.“ Der Wortlaut der Fassung 5 („ohne dass ein Test das meldet“) wäre mit S3 (c) nicht mehr zutreffend.
  - Ergänzt: der überholte Kommentar in `.github/workflows/release.yml:498`;
  - „Wer `store/` oder `docs/export-compliance/` künftig doch versionieren will, muss die Zeile in `.gitignore`, den Teil des zweiten Wächter-Tests und die Zustandstests zum Abschnitt und zu seiner Wirkung anpassen; die Meldungen nennen #709.“
  - Neu: Die Testsuite braucht `git` und einen git-Arbeitsbaum (S3; reqcheck F-3). `git` wird über den geerbten `PATH` aufgelöst, unter Windows zusätzlich im Arbeitsverzeichnis. Die Umgebung (`GIT_DIR`, `GIT_INDEX_FILE`, `core.excludesFile`) wird geerbt (R15, R17; Hinweise security A F-2, B F-3, standards B F-3).
  - Neu: `Process.runSync` ist nicht durch das Zeitlimit von `flutter test` unterbrechbar (R14).
  - Neu: Der CI-Job `build` in `.github/workflows/dart.yml` setzt kein `timeout-minutes`. Ein hängendes `git` in S3 bräche dort erst nach dem Standard von 360 Minuten ab (R14; Hinweis performance B F-1 aus Iteration 3).
  - Neu: Ein Pfad aus benachbarten Literalen (`'store/' 'privacy/x.md'`) umgeht den Wächter (R23).
  - Neu: Groß- und Kleinschreibung der Ordnernamen (Hinweis security B F-2 aus Iteration 2). Unter Linux und in der CI vergleicht git die Muster `/store/` und `/docs/export-compliance/` mit genau dieser Schreibweise; ein Ordner `Store/` oder `docs/Export-Compliance/` wäre dort nicht ausgeschlossen, und der Wächter sucht ebenfalls nur die kleine Schreibweise. Unter macOS mit `core.ignorecase=true` greifen die Muster auch für andere Schreibweisen.
  - Neu: Ein symbolischer Link namens `store` in der Wurzel wird von `/store/` nicht erfasst, weil ein Muster mit Schrägstrich am Ende nur Ordner trifft. `git add -A` nähme den Link auf (den Verweis, nicht die Inhalte des Ziels), und S3 (c) meldet ihn nicht (Hinweis security B F-1 aus Iteration 3).
- **Bewusst ausgeschlossen:** Fassung 5, Nr. 4 im Wortlaut. Dazu der Sprintplan (Vorgabe) und die nicht erweiterte britische Wortliste.
- **Offen beim Herausgeber:** `.claude/agents/review-consistency.md:19`; `docs/qg-auftraege-*.md`; Kommentar in `.github/workflows/release.yml:498`.
  - Folgepunkte aus dem Design-Gate Iteration 2 (alle INFO, außerhalb dieses Laufs, weil die Testdateien eingefroren sind oder die Stelle außerhalb des Umfangs bzw. in einem gesperrten Pfad liegt):
    - Kopfkommentar von `removed_paths_test.dart`: benachbarte Literale ausdrücklich als Umgehung nennen (R23; docs B F-2);
    - TSDoc von `PrivacyPolicyLinks` in `lib/domain/privacy_policy_links.dart`: `README.md` als zweite Stelle der Adressen nennen (docs B F-3);
    - `git add -f` vorbeugend sperren, etwa per gitleaks-Regel oder Pfadsperre für `store/` und `docs/export-compliance/` im pre-commit; heute wird es nur nachträglich durch S3 (c) erkannt (security B F-1);
    - T4 um einen Fall erweitern, der eine Aufweitung des Lookbehinds auf `(?<!/)` erkennt (standards B F-1);
    - Kopfkommentar von `removed_paths_state_test.dart` vom Doc-Kommentar von `_removedTests` lösen, z. B. als `library`-Kommentar (standards B F-3);
    - Zerlegung der `check-ignore`-Ausgabe in S3 als Helfer mit benannten Indizes (standards A F-2, standards B F-2).
  - Folgepunkte aus dem Design-Gate Iteration 3 (alle INFO, aus denselben Gründen außerhalb dieses Laufs):
    - `docs/STORE.md` Zeile 30 „Längen sind gegen die Store-Grenzen geprüft“ bleibt nach AC-027 Zeichen für Zeichen; der Hinweis am Anfang erklärt die im Dokument genannten Tests für entfallen. Den Satz selbst nachzuziehen ist ein Folgepunkt (docs B F-3);
    - Kopfkommentar von `removed_paths_test.dart`: „aus zwei Literalen“ trifft auf die drei- und vierteiligen Beispiele in Test 4 nicht wörtlich zu, etwa „aus mindestens zwei Literalen“ (docs B F-5);
    - Befund standards B F-1 zu `_storeLine` (Testdatei eingefroren);
    - Meldung ohne `$lang` in `privacy_summary_claims_test.dart` (standards B F-2, Testdatei eingefroren);
    - symbolischen Link `store` vorbeugend erfassen, etwa mit einer zusätzlichen Zeile ohne Schrägstrich am Ende; AC-024 legt den Abschnitt wörtlich fest (security B F-1);
    - `timeout-minutes` für den CI-Job `build` setzen; `.github/` ist gesperrt (performance B F-1).
- **Nach dem Merge (nicht Teil des QG-Laufs):** Kommentare in #684, #685, #563 und #636 mit Verweis auf #709. Der Auftrag sagt „nach dem PR“, die Anforderungen „nach dem Merge“; beides liegt nach dem Commit (reqcheck F-4).
- Keiner der überholten Sätze (B-7 Nr. 3).

## Behandlung früherer Befunde und Hinweise

**Design-Gate Iteration 3 (dieser Run; Ergebnis FAIL nur durch docs A und docs B, je ein MINOR):**

| Prüfer, Befund | Schwere | Behandlung |
|---|---|---|
| docs A F-1: D8 G-06 weicht vom Wortlaut „die beim Store eingereichten Review-Notizen (liegen beim Herausgeber)“ aus AC-032 ab (STD-DOC-05) | MINOR | Behoben in D8: Klammer wörtlich, „für iOS bzw. macOS“ außerhalb. P-112 angeglichen („G-06 nennt die beim Store eingereichten Review-Notizen (liegen beim Herausgeber)“). Die Zeile 1.67 zitiert den Wortlaut nicht („G-06 mit der eingereichten Vorlage“) und bleibt. |
| docs B F-1: Codetestplan Zeile 28, der Vermerk stand nur hinter `privacy_policy_parity_test.dart`, obwohl die Stand-Datum-Prüfungen aller vier Dateien entfallen (STD-DOC-05, AC-034) | MINOR | Behoben in D10: Vermerk ans Ende des ganzen Stand-Datum-Teils hinter „… nachgezogen“, der Vermerk hinter `privacy_policy_contact_test.dart` bleibt. B-7 Nr. 1 mit Aufschlüsselung je Zeile (Zeile 28 weiter 2, Summe 18). Die Vollständigkeitsprüfung unten fand zwei gleichartige Stellen in anderen Dokumenten (Testplan Zeile 502, `KONTAKTE.md` Zeile 536), beide in D8 bzw. D6 behoben. |
| docs B F-2: Rohausgaben von O-1 und O-2 liegen nicht unter `build/fn709-belege/` | INFO | Übernommen: Absatz „Neu-Erhebung O-1 und O-2“ unter „Ausgeführt“ (Worktree, `o1.txt`, `o2.txt`, vor dem PR-Text); Bezug, Belegplan „Ablage“, B-9 Nr. 9, R8 und D11 nachgezogen. |
| docs B F-3: `docs/STORE.md` Zeile 30 „Längen sind gegen die Store-Grenzen geprüft“ | INFO | Bleibt nach AC-027 unverändert. Folgepunkt in D11. |
| docs B F-5: Kopfkommentar N1 „aus zwei Literalen“ bei drei- oder vierteiligen Beispielen | INFO | Testdatei eingefroren. Folgepunkt in D11. |
| standards B F-1 (`_storeLine`) | INFO | Testdatei eingefroren. Folgepunkt in D11. |
| standards B F-2: Meldung ohne `$lang` in `privacy_summary_claims_test.dart` | INFO | Testdatei eingefroren. Folgepunkt in D11. |
| security A F-1: O-7 lässt sich im Wegwerf-Worktree nach dem Fix ausführen | INFO | Übernommen als B-6 Nr. 7 (Worktree `build/wt709c`, echtes `git add -f store/x.txt`, dazu geänderte `.gitignore` für (a) und (b), danach entfernen). O-7 steht jetzt als „geplant“ (Bezug, Reihenfolge Schritt 6, B-3 Nr. 5, STRIDE-Tabelle, Abbildung AC-025, Tabelle „Offen“, Offene Punkte, D11). |
| security A F-2: Historie wird nicht umgeschrieben, Exportunterlagen in `4e5ee067~1` | INFO | Übernommen: Satz unter „Datenfluss und Vertrauensgrenzen“, Prüfschritt B-8 Nr. 6 (`git show --stat`, Durchsicht ohne Ausgabe in Dateien), D11 bei den Belegen. Dieser Agent hat keinen git-Zugriff; die Aussage „keine Geheimnisse“ beruht auf dem Prüfer und wird durch B-8 Nr. 6 bestätigt. |
| security B F-1: symbolischer Link `store` wird von `/store/` nicht erfasst | INFO | In D11 bei den Risiken und als Folgepunkt. |
| performance B F-1: CI-Job `build` ohne `timeout-minutes` (Standard 360 min), betrifft R14 | INFO | In D11 bei den Risiken und als Folgepunkt. |

**Vollständigkeitsprüfung Iteration 3 (Fix-Liste Nr. 3).** Grundlage: die Zieldokumente im Arbeitsbaum (seit `3016bd43` unverändert), jede in D4 bis D10 genannte Zeile ganz, über alle Spalten gelesen; requirements.md AC-026 bis AC-034.

*(a) Wortlaut, den AC-026 bis AC-034 vorgeben, gegen D1 bis D10:*

| AC, Wortlaut | Stand im Entwurf | Behandlung |
|---|---|---|
| AC-032 G-06 „die beim Store eingereichten Review-Notizen (liegen beim Herausgeber)“ | D8 hatte „(liegen beim Herausgeber; iOS bzw. macOS)“ | angeglichen (D8, P-112) |
| AC-026 (b) „Name, Anschrift mit Land und Kontaktadresse des Herausgebers im App-Text werden nicht mehr gegen eine Quelle geprüft. Der Ersatztest bindet nur „genau eine E-Mail-Adresse“.“ | D1 hatte „und die Kontaktadresse …; der Ersatztest …“ | angeglichen (D1), Herkunftstabelle ergänzt |
| AC-026 (b) Punkte 1 bis 7 (Kurzbezeichnungen ohne Anführungszeichen, „aus Fassung 4, 2.6“) | D1 Punkt 1 „Datenschutzerklärung“ statt „Erklärung“, Punkte 2 bis 5 mit Ergänzung in Klammer bzw. nach Doppelpunkt | begründet, unverändert: kein wörtlich vorgegebener Text; D1 folgt Fassung 4, 2.6, jede Kurzbezeichnung ist sinngleich enthalten, Punkte 6 und 7 wörtlich |
| AC-026 „kein Test prüft mehr“, „Weiter geprüft“; überholte Sätze „Ablageort nicht entschieden“, „`.gitignore` nimmt `store/` nicht aus“ | D1 „**Kein Test prüft mehr:**“, „**Weiter geprüft:**“; überholte Sätze fehlen | gleich (Großschreibung am Listenanfang); B-7 Nr. 3 |
| AC-027 „# Veröffentlichung in Google Play und App Store“, „Stand: 2026-12-04. …“, „(maßgeblich)“ | D2, S5 | gleich |
| AC-028 „contents of the listings under `store/`“ | D3 | gleich |
| AC-029 Alt und Neu „die Store-Texte und die Datenschutzerklärung liegen nicht mehr im Repository (#709)“ | D4 | gleich |
| AC-030 „entfällt seit #709 (Dateien und Tests nicht mehr im Repository)“ | D5, D6 an allen Stellen | gleich |
| AC-031 „nicht mehr im Repository (#709)“ | D7 | gleich |
| AC-032 `**Planversion: 1.67** (12.12.2026)`, `| 1.67 | 12.12.2026 | Basis `main` @ `3016bd43` + #709 | … |`, `| P-112 | G-03, G-06, B-19, I-34, Abdeckungsmatrix | … |`, „entfallen (#709)“ | D8 | gleich; G-03 ist als „**Entfallen (#709):**“ gekennzeichnet (AC verlangt die Kennzeichnung, keinen Wortlaut) |
| AC-033 „entfällt seit #709“ | D9 „(entfällt seit #709)“ | gleich, in Klammern |
| AC-034 „Test seit #709 entfallen“, „Ordner seit #709 nur lokal beim Herausgeber“, „Bildprüfung entfallen, Überschriften und Aufnahmedaten bleiben“ | D10; Zeile 61 als „(seit #709: Bildprüfung entfallen, …)“ | gleich; der Wortlaut steht vollständig, „seit #709: “ davor nennt den Bezug, B-7 Nr. 1 grept den Wortlaut |

*(b) Aussagen über entfallene oder gekürzte Tests in den Zeilen aus D4 bis D10:*

| Zeile | Aussage | Behandlung |
|---|---|---|
| Codetestplan 28 | „Stand-Datum 2. Dezember 2026 in `…parity_test.dart`, `cash_book_claims_test.dart`, `read_receipts_claim_test.dart`, `restore_chat_claim_test.dart` nachgezogen“ | Vermerk ans Ende des Teils (D10, docs B F-1) |
| Codetestplan 28 | `privacy_policy_contact_test.dart` (… rot ohne Fix) | Vermerk (D10) |
| Codetestplan 37 | „Unverändert grün bleiben müssen `avatar_photo_claims_test.dart` (Halbsatz … wörtlich) und `private_events_claim_test.dart`“ | kein Vermerk: der Halbsatz hängt am Tupel zu `Concept.md`, das bleibt (AC-017); `private_events_claim_test.dart` bleibt mit `Concept.md` und den ARB-Tests (AC-016). Exportunterlagen: Vermerk Q-02 |
| Codetestplan 38 | Code-Test: `release_notes_test.dart`, `description_test.dart`; „Zusätzlicher Wächter: …“ | drei Vermerke (D10) |
| Codetestplan 38 | „Die Tests prüfen Stichwörter, nicht den Wortlaut …“; „Review-Notizen, Kurzbeschreibung … sind unverändert“; „Im Test (13 Mutationen) ungefangen …“ | kein Vermerk: der erste Satz gilt weiter für den bleibenden `docs_consistency_test.dart` (#655), die entfallenen Tests sind in derselben Zeile vermerkt; der zweite beschreibt Dateien zum Stand von #655, keinen Test; der dritte ist ein Protokoll |
| Codetestplan 39 | T5 (Code-Test), „T5 prüft … nicht“, „Der Store-Wächter (Test 5) …“, „verworfener Begriff in `promotional_text`/`review_notes` …“ | vier Vermerke (D10) |
| Codetestplan 39 | „Gruppe „#659“ (5 Tests)“; „Rot-Gegenprobe … T5 ist auch ohne Fix grün“; „Store-Datenschutzerklärung unverändert („Matrix-Konto-ID“)“ | kein Vermerk: die Gruppe hat nach dem Fix wieder 5 Tests (T5 entfällt, Test 6 kommt hinzu, der T5-Vermerk nennt den Ersatz); Protokoll; Aussage über eine Datei, keinen Test |
| Codetestplan 40 | `privacyPublisherBody` mit Name, Anschrift und E-Mail aus der Erklärung | Vermerk mit Ersatz (D10) |
| Codetestplan 40 | „Der Begriffswächter aus #659 … bleibt grün“; „Die Website ist nicht geprüft: … `store/privacy/*.md`“; „der Claims-Test prüft Pflichtwendungen“; „Store-Datenschutzerklärung unverändert“ | kein Vermerk: `terminology_test.dart` und die übrigen Claims-Tests bleiben; der Website-Satz nennt keinen Test; Aussage über eine Datei |
| Codetestplan 44, 62, 88 | `store_wording_test.dart`, `description_test.dart`, `release_notes_test.dart` | je ein Vermerk; Zeile 88 „Rot-Gegenprobe im Issue vermerkt“ ist ein Protokoll |
| Codetestplan 56, 57 | `privacy_policy_parity_test.dart`; `read_receipts_claim_test.dart` bzw. `restore_chat_claim_test.dart` | Vermerk an `privacy_policy_parity_test.dart`; die gekürzten Dateien bleiben, die Zeilen beschreiben ihre entfallenen Tests nicht; die Rot-Gegenproben betreffen Gateway-, Mapper- und Sortiertests |
| Codetestplan 61 | `play_screenshots_test.dart` | Vermerk „Bildprüfung entfallen, …“ (D10) |
| Codetestplan 89 | `privacy_policy_parity_test.dart`, `privacy_policy_notifications_test.dart`; Lücke „Test für „Kalender-Themen“ …“ | zwei Vermerke; die Lücke nennt einen fehlenden Test, keinen bestehenden |
| Codetestplan 128 | `contacts_drafts_test` (Entwürfe, Übernahmezweig); `privacy_sections_test` (beide Zweige) | Vermerk an `contacts_drafts_test`; `privacy_sections_test.dart` bleibt (AC-011) |
| Codetestplan 3, 74 | Stand-Zeile, Einfügeort | keine Aussage über entfallene Tests |
| Testplan 160 (B-19) | Store-Fassung mit Test `privacy_policy_notifications_test.dart`; Stand der Store-Fassungen; Herausgeber „wie in der Store-Fassung“ | (a) bis (c) in D8 |
| Testplan 267 (G-03) | `flutter test …review_notes_test.dart`, „Grün; jede zitierte Beschriftung …“ | als entfallen gekennzeichnet (D8) |
| Testplan 270 (G-06) | Pfad der Review-Notizen; Erwartung „wie in den Review-Notizen beschrieben“ | Pfad ersetzt (D8); die Erwartung meint die eingereichte Vorlage, keinen Test |
| Testplan 387 (I-34) | Stand der Store-Seite | wie B-19 (b) (D8) |
| Testplan 502 | „Review-Notizen automatisch und manuell (#13)“ | **neu**: „automatisch“ meint G-03, Vermerk „(entfallen (#709))“ ergänzt (D8, P-112, B-7 Nr. 1) |
| Testplan 567 | `G-03` | Vermerk (D8) |
| Testplan 3, 733, 895, 923 | Kopfzeile; P-111, Versionshistorie | Kopfzeile in D8; P-111, Zeile 895 und 1.66 bleiben als Verlauf (Out of Scope), neue Zeilen danach |
| TESTPLAN_KONTAKTE 101, 104 | Entwurf unter `store/drafts/…`; `contacts_drafts_test.dart` „grün“ | Vermerke (D5) |
| TESTPLAN_KONTAKTE 105 | „Claim-Tests nach der Übernahme grün (`test/l10n/*_claims_test.dart`, `metadata_claims_test`, `release_notes_test`, `privacy_policy_parity_test`: Datum und Zahlen); Datum der Datenschutzerklärung (de und en) angepasst“ | Vermerk an den zwei entfallenen Tests (D5); dadurch hängt „Datum und Zahlen“ an ihnen. Die Claims-Tests bleiben ohne Vermerk (AC-030 wörtlich) und laufen nach einer Übernahme weiter. „Datum … angepasst“ ist ein Arbeitsschritt an der lokalen Vorlage, kein Test |
| KONTAKTE 58 | `store/metadata/*/review_notes.txt` | Vermerk (D6) |
| KONTAKTE 536 | Spalte „Änderung“: „`test/store/review_notes_test.dart` beachten.“; Spalte „Stand (K6)“: Entwurf unter `store/drafts/…` | **neu**: Vermerk auch in der Spalte „Änderung“ (D6, B-7 Nr. 1); Vermerk am Ende der Spalte „Stand (K6)“ wie bisher |
| KONTAKTE 538 | Store-Datenschutzerklärung, Entwurf | Vermerk (D6); keine Testaussage |
| ARCHITEKTUR 119 | übernommene Store-Texte, Entwurfsstand | Halbsatz ersetzt (D4); keine Testaussage |
| OFFEN 38–39 | `store/` iPhone-only | Vermerk (D7); keine Testaussage |
| Checkliste 58 | Teil (3) Entwürfe lesen, übernehmen | zwei Vermerke (D9); Teile (1) und (2) betreffen bleibende Tests |

**Design-Gate Iteration 2 (dieser Run, Stand `a22adc50…`; Ergebnis FAIL nur durch docs B, F-1 MINOR):**

| Prüfer, Befund | Schwere | Behandlung |
|---|---|---|
| docs B F-1: Codetestplan Zeile 38 und 39 beschreiben in der Spalte „Lücke“ gelöschte Wächter weiter im Präsens (STD-DOC-05, AC-034) | MINOR | Behoben in D10, im Dokument selbst geprüft: Zeile 38 „Lücke“ mit Vermerk hinter „Zusätzlicher Wächter …“; Zeile 39 „Code-Test“ mit Ersatz Test 6 (Testname „6 der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009)“), „Lücke“ mit drei Vermerken. Die übrigen vermerkten Zeilen sind geprüft, ohne weitere Fundstelle (Begründung unter D10). B-7 Nr. 1 zählt jetzt `18` Vermerke. |
| docs A F-1: Bezug schreibt die echten Tests zu AC-025 bis AC-027 allein der Entscheidung vom 12.12.2026 zu | INFO | Übernommen: Abschnitt „Bezug“ nennt Option A (Ausnahmeliste) und die Teststrategie der Anforderungen als Grundlage. |
| docs B F-2: Kopfkommentar von N1 nennt benachbarte Literale nicht | INFO | Nicht übernommen, die Testdatei bleibt eingefroren. Gedeckt durch R23, D10 und den PR-Text; Folgepunkt in D11. |
| docs B F-3: TSDoc in `lib/domain/privacy_policy_links.dart` nennt `README.md` nicht | INFO | Nicht übernommen, `lib/` liegt außerhalb des Umfangs (B-9 Nr. 3). Folgepunkt in D11. |
| security B F-1: `git add -f` wird nur nachträglich erkannt (S3 (c)) | INFO | Nicht übernommen, eine gitleaks-Regel oder eine Pfadsperre im pre-commit läge in gesperrten Pfaden. Folgepunkt in D11. |
| security B F-2: Groß- und Kleinschreibung der Ordnernamen unter Linux | INFO | Übernommen in den PR-Text (D11, Risiken). |
| standards B F-1: T4 erkennt eine Aufweitung des Lookbehinds auf `(?<!/)` nicht | INFO | Nicht übernommen, die Testdatei bleibt eingefroren. Folgepunkt in D11. |
| standards B F-3: Kopfkommentar der Zustandstests hängt am Doc-Kommentar von `_removedTests` | INFO | Nicht übernommen, die Testdatei bleibt eingefroren. Folgepunkt in D11. |
| standards B F-4: `dart format` nicht geprüft | INFO | Übernommen als informativer Beleg B-8 Nr. 7 (`dart format --output=none --set-exit-if-changed` auf den drei neuen Dateien), keine Abnahme. |
| standards A F-2, standards B F-2: Zerlegung der `check-ignore`-Ausgabe in S3 dicht geschrieben | INFO | Nicht übernommen, die Testdatei bleibt eingefroren (wie standards A F-1 aus Iteration 1, unter S3 vermerkt). Folgepunkt in D11. |
| performance A F-1: Begründung „kein Budget mit Lastbezug“ zu STD-TEST-07 unzutreffend | INFO | Übernommen: Absatz „Gesamtsuite“ nennt B-8 Nr. 4 als die Messung, die STD-TEST-07 für das Budget der NFR verlangt. |
| performance A F-2: Indexgröße „rund 2 000 Einträge“ zu niedrig | INFO | Übernommen: unter S3 als Schätzung gekennzeichnet (einige tausend Einträge, rund 224 KB Ausgabe von `git ls-files`); B-8 Nr. 4 zählt die Einträge. |

**Design-Gate Iteration 1 (dieser Run, Stand `cf1f42fe…`; Ergebnis FAIL durch docs A und docs B, STD-TEST-02):**

| Prüfer, Befund | Schwere | Behandlung |
|---|---|---|
| docs A F-1: AC-004, AC-005 (Wegwerf-Probe), AC-036 (Vorher-JSON) und AC-039 (Ableitung, Begründung 4972/4950) werden wegen „kein Worktree“ nicht erfüllt | MAJOR | Behoben über den zweiten Weg der Fix-Liste. Der Herausgeber hat Worktrees erlaubt (Option B), die Anforderungen bleiben unverändert. Der Orchestrator hat O-1 bis O-5 und die Wegwerf-Probe in Worktrees unter `build/` ausgeführt. Bezug, Reihenfolge Schritt 1 bis 4, B-0, B-1a, B-1b, B-2, B-3 Nr. 3, B-8 Nr. 3, die Tabellen „Ausgeführt“ und „Offen“, die Abbildung AC → Umsetzung und STD-TEST-02 nennen die Läufe. Q-03 ist entschieden (`Closes #709`). |
| docs A F-2: Die D10-Zeile sagt „Rot ohne und grün mit Fix“, für T1 und S1 war das Rot nur abgeleitet | INFO | D10 behält den Satz, er ist jetzt durch O-1, O-2 und den Grün-Lauf vor dem Commit gedeckt. Begründung unter D10. Zahlen und Stände stehen nur im PR-Text. |
| docs A F-3: Vermerk in D5 Zeile 104 beginnt mit „Entfällt“ statt „entfällt“, das Grep in B-7 träfe ihn nicht | INFO | D5 Zeile 104 setzt den Vermerk jetzt wörtlich klein als Klammer vor den Satzpunkt. B-7 Nr. 1 nennt das Grep mit Wortlaut und erwarteter Anzahl je Datei. |
| docs B F-1: Abweichung bei AC-004/005/036/039 ohne Änderung der Anforderungen | MAJOR | Wie docs A F-1: Die AC sind durch die Läufe in Worktrees erfüllt, ohne Änderung der Anforderungen. Der vorgeschlagene `git clone` ist nicht nötig. |
| docs B F-2: Grenzen des Wächters nennen benachbarte Literale nicht | INFO | D10 nennt sie jetzt ausdrücklich, der PR-Text bei den Risiken, neu ist R23, dazu die Festlegungen zu N1. Nicht geändert sind der Kopfkommentar von N1 (Testdateien eingefroren) und E-116 „Bewusste Grenzen“ (Wortlaut nach AC-026 (f)). Begründung unter D1. Im Abschlussbericht steht das als möglicher Folgepunkt. |
| docs B F-3: Abgleichstabelle (AM, ??, MM, V-1 offen) und Zeilenangabe `existsSync` (72 statt 76) veraltet | INFO | Abschnitt „Abgleich mit dem Index“ auf den gestagten Stand nachgezogen, mit V-1 und V-2 als erledigt. `existsSync` steht in Zeile 76 (S1, Tabelle, B-9 Nr. 2). Nachgezogen sind auch „Zielzustand und Index“, N1 bis N3, R11 und B-9 Nr. 2 und 6. |
| standards A F-1: Zerlegung der `check-ignore`-Ausgabe dicht geschrieben | INFO | Nicht übernommen, der Hinweis ist optional und die Testdatei eingefroren. Unter S3 vermerkt. |
| standards A F-2: Rot-Lauf auf `3016bd43` nur abgeleitet | INFO | Erledigt durch O-1 und O-2. |
| standards B F-1: Zeilenangabe `existsSync` veraltet | INFO | Auf Zeile 76 gesetzt, siehe docs B F-3. |
| standards B F-2: AC-004 nur abgeleitet, Q-03 beim Menschen | INFO | Erledigt: O-1, O-2 ausgeführt, Q-03 entschieden. |
| standards B F-3: S3 hängt von git-Umgebung und -Konfiguration ab | INFO | Keine Änderung, wie empfohlen. Die Voraussetzung steht im PR-Text bei den Risiken, ebenso unter R14, R15, R17 und R18. |
| security A F-1: Kein Aufräumschritt für `/tmp/fn709/` | INFO | Die Belegdaten liegen jetzt unter `build/fn709/` und `build/fn709-belege/`. B-9 Nr. 9 entfernt beide nach dem Code-Gate und dem PR. |
| security A F-2: `git` wird über den geerbten `PATH` aufgelöst | INFO | Steht in R17 und im PR-Text bei den Risiken. |
| security A F-3: `semgrep` lokal nicht verfügbar | INFO | B-8 Nr. 6 nennt `gitleaks` und `semgrep`. Fehlt `semgrep`, wird der Lauf als nicht ausgeführt vermerkt (O-9). |
| security B F-1: Erkennung von `git add -f` durch S3 (c) ohne Negativtest | INFO | Übernommen als B-6 Nr. 6 (`git ls-files -ci --exclude=/test/store/`, nur lesend), als Teilersatz für O-7. Steht auch in der STRIDE-Tabelle. |
| security B F-2: Die git-Historie enthält die Review-Notizen, darin nur Platzhalter | INFO | Im Abschnitt „Datenfluss und Vertrauensgrenzen“ vermerkt, der PR-Text nennt die Prüfung. |
| security B F-3: Unter Windows sucht `Process.runSync('git', …)` auch im Arbeitsverzeichnis | INFO | In R17, in der STRIDE-Tabelle und im PR-Text bei den Risiken. Keine Änderung, AC-025 legt den Aufruf fest. |
| security B F-4: `semgrep` lokal nicht verfügbar | INFO | Wie security A F-3 (B-8 Nr. 6, O-9). |
| performance A F-1: `Process.runSync` ohne Zeitlimit | INFO | Keine Änderung (AC-025). Steht in R14 und im PR-Text bei den Risiken. |
| performance A F-2: Budget von S3 erst nach dem Fix vollständig messbar | INFO | B-8 Nr. 4 läuft ausdrücklich erst nach dem Fix, dreimal je Datei, mit den Summen in ms im Beleg. |
| performance B F-1: `Process.runSync` nicht durch das Zeitlimit unterbrechbar | INFO | Wie performance A F-1 (R14). |
| performance B F-2: `_occurrences` allokiert je Startindex | INFO | Keine Änderung, vernachlässigbar. Unter „Algorithmen“ bei S2 vermerkt. |

**Hinweise für den Entwurf aus `requirements.md`:**

| Hinweis | Behandlung |
|---|---|
| Verworfene Alternative „Kontrollfall mit Temp-Datei“ berichtigen; das Vorbild nutzt `Directory.systemTemp` (standards B F-1) | Tabelle „Verworfene Alternativen“: Verworfen ist nur der Ort `test/`, das Vorbild ist richtig beschrieben (geprüft: `material_ui_guard_test.dart` Zeile 49–50), T4 folgt ihm. |
| Lint-Konfiguration berichtigen (standards B F-3) | Abschnitt „Betroffene Komponenten“, Absatz „Lint-Konfiguration“: flutter_lints plus `strict-casts`, `strict-raw-types`, `strict-inference` und zwölf Regeln, mit Folgen für N1 und N3. |
| Index-Stand und Reihenfolge Schritt 2 nachziehen (standards B F-4) | Erledigt: Alle 24 Testpfade sind gestaged (V-2), Reihenfolge Schritt 2 und „Abgleich mit dem Index“ sind nachgezogen. Kontrolle in B-9 Nr. 6. |
| O-6, O-7, O-8 als entschieden führen (docs B F-1, F-2) | Siehe „Offene Punkte“: entschieden durch Option A. |
| Vollständige Liste entfallener Zusicherungen in den PR-Beleg; E-116 (b) bleibt bei sieben (docs A F-4, security A INFO) | B-1a, Absatz „Vollständige Liste …“; D1 unverändert sieben Punkte. |
| Rot-Gegenproben und Wegwerf-Probe im Worktree (docs A F-5) | Nach Option B umgesetzt: Rot-Läufe und Wegwerf-Probe liefen in Worktrees (O-1, O-2, B-3 Nr. 3). Die übrigen Gegenproben (B-3 Nr. 2, 4, 5; B-4; B-5) ändern nur eigene, nicht eingecheckte Dateien oder Kopien. Deshalb bleiben sie im Hauptarbeitsbaum unter den Schutzregeln: Sicherung, `cmp`, Kontrolle von Status und Index. Was eine eingecheckte Datei bräuchte, läuft im Worktree oder bleibt offen (O-6, O-7). |

**INFO-Hinweise der Gegenprüfung der Anforderungen (reqcheck, Iteration 2, Datei `.quality/state/20261212-125346-709-v2-tests-zu-geloschten-ordnern-store/verdicts/req-req-a-4299f1c2642f-ac8832b5a25aac003.json`, Ergebnis PASS):**

| Befund | Behandlung |
|---|---|
| F-1: AC-025 (c) prüft das ganze Repository und hängt von der lokalen git-Konfiguration ab | Erwogen, nicht übernommen: AC-025 (c) gibt den Befehl ohne Pfadangabe vor. Die breite Prüfung deckt die STRIDE-Bedrohung `git add -f` ab. Die Meldung nennt die Dateien, ein Fehlalarm aus `core.excludesFile` ist damit erkennbar. Siehe Verworfene Alternativen und R15. Der Beleg B-6 Nr. 5 bleibt über das ganze Repository. |
| F-2: AC-027 „nicht leer“ ohne Angabe zum Leerraum | Übernommen: S5 prüft `note.trim()` auf nicht leer. Die heutige Leerzeile zählt nicht. |
| F-3: Echte Tests für AC-025 und AC-027 bringen einen git-Prozessaufruf in die Suite | Im PR-Text (D11, Risiken) und im Abschlussbericht dem Herausgeber genannt. Abhängigkeit und Fehlerverhalten unter „Abhängigkeiten“ und „Fehlerbehandlung“. |
| F-4: „nach dem Merge“ statt „nach dem PR“ für die Kommentare in #684, #685, #563, #636 | Im PR-Text (D11, „Nach dem Merge“) und im Abschlussbericht als offener Folgeschritt außerhalb des QG-Laufs. |
| F-5: Literalregel sagt „keine Datei“, T1 prüft nur `*.dart` | Klargestellt: Die Literalregel dieses Entwurfs spricht von Dart-Dateien. Alle neuen und geänderten Testquellen sind Dart-Dateien. A-03 belegt, dass keine andere Dateiart unter `test/` und `integration_test/` die Präfixe nennt. Keine Änderung am Test. |

**Befunde des Design-Gates aus dem ersten Run (Iteration 1):** In die Anforderungen v2 eingearbeitet und hier umgesetzt:
- docs B F-1: Rot `+2 -2`, siehe B-2 (ausgeführt im Worktree, O-1);
- docs B F-2: Option A, Zählung in Dokumenten;
- docs B F-3: Kopfkommentar beschreibt Test 4 richtig, Hinweis statt Block;
- docs B F-4: Kommentar zur britischen Liste, K1;
- docs B F-5: `privacyPublisherBody` im Hinweis, D2;
- docs B F-6: Testnamen sinngemäß, D1 und D10;
- standards B F-1: Kontrollfall mit Datei, T4;
- standards B F-2: Hinweis am Ende von N1.

**Fertigstellung am 12.12.2026 (abgebrochene Sitzung):**
- Abgleich mit dem Arbeitsbaum ergänzt, Entwurf von N3 an die vorliegende Datei angepasst (Namen, Zerlegung in S3, Meldungen), Vorgaben V-1 und V-2.
- Belegplan auf die damalige Randbedingung ohne Worktree umgestellt (Teilstand, git-Objekte, CI-Log, Probekopien, Schutzregeln, Liste „Offen“).
- D10 ohne Aussage über einen nicht ausgeführten Lauf.

**Überarbeitung nach Design-Gate Iteration 1 (12.12.2026, Option B):**
- Belegplan auf die ausgeführten Worktree-Läufe umgestellt (O-1 bis O-5 erledigt, Tabelle „Ausgeführt“), Ablage unter `build/`, Aufräumschritt, B-6 Nr. 6 und B-8 Nr. 6 neu.
- Gemessene Laufzeit-Zahlen der gelöschten Dateien (`release_notes_test.dart` 65 statt abgeleitet 59, Summe 157).
- Abgleich mit dem Index, V-1 und V-2 als erledigt.
- D5, D10 und D11 nachgezogen, R2, R8, R11, R17 und R22 aktualisiert, R23 neu, Q-03 entschieden.

## Risiken

| # | Risiko | Gegenmaßnahme |
|---|---|---|
| R1 | Die Liste „kein Test prüft mehr“ in E-116 nennt nicht jede entfallende Zusicherung einzeln. | E-116 bleibt bei den sieben Punkten (AC-026 (b)). Die vollständige Liste steht im PR-Beleg (B-1a). |
| R2 | Die lokale Vorher-Zahl (`+4972`) weicht von der CI-Zahl (4950) ab. | Begründet (O-5): Die einzige Abweichung je Datei ist `test/data/sdk_registration_test.dart` (CI 42, lokal 64). 22 Tests der Gruppe `OAuth (SdkMatrixGateway)` sind in der CI übersprungen, weil die vodozemac-Bibliothek fehlt (`skip: _vodAvailable ? false : …`, Zeile 567). Lokal ist sie vorhanden. Die lokalen Ordner `store/` und `docs/export-compliance/` beeinflussen die Zahl nicht: Der saubere Worktree ohne sie ergibt dasselbe Ergebnis. Restrisiko: Nach dem Fix weichen lokal und CI um dieselben 22 ab (4996 gegenüber 4974). Das wird im PR so genannt und nicht als Befund gewertet. |
| R3 | Der Lookbehind lässt jeden Verweis hinter `test/` durch, auch hinter `integration_test/`. | Von AC-001 gewollt. Grenze im Kopfkommentar, T4 hält das Verhalten fest. |
| R4 | Der Analyzer meldet ein Konstrukt in N1 oder N3 (z. B. benachbarte Literale, `unnecessary_brace_in_string_interps`, dynamische Aufrufe). | Vorgaben im Absatz „Lint-Konfiguration“. `flutter analyze` war auf dem gestagten Stand ohne Befund (Prüfer standards A und B). Fällt trotzdem ein Befund an, werden Teile als eigene Konstanten deklariert und interpoliert (`const _store = 'store' '/';` → `'${_store}privacy'`). Jede Zeichenfolge bleibt aus zwei Teilen, T3 bleibt grün. Kein `ignore`-Kommentar. |
| R5 | Doku-Änderungen brechen doku-gebundene Tests. | Wortlaute in D1 bis D10 geprüft. B-7 Nr. 6 lässt sie einzeln laufen, B-8 die ganze Suite. |
| R6 | T2 toleriert führenden Leerraum, den git nicht ignoriert, und sieht keine spätere Negation. | AC-002. S2 prüft den Wortlaut ohne Toleranz, S3 die Wirkung. |
| R7 | Die Zahlenbilanz weicht ab (lokal 4996, CI 4974). | Keine Vorgabe der Zahl. Ableitung je Datei aus `before_all.json` bzw. `o4.json` und dem Nachher-Lauf. Jeder vorher grüne entfallende Test muss in AC-013 bis AC-022 genannt sein. Auf dem Teilstand entfällt keiner (O-3). |
| R8 | Läufe auf alten Ständen (`3016bd43`, `96968b40`) fehlen. | Erledigt durch Option B: O-1 bis O-5 und die Wegwerf-Probe sind in Wegwerf-Worktrees unter `build/` ausgeführt. Die Worktrees sind entfernt, der Hauptarbeitsbaum ist vorher und nachher gleich. Restrisiko: Die Rohdaten unter `build/fn709-belege/` sind unversioniert, und `flutter clean` löscht `build/`. Gegenmaßnahme: kein `flutter clean` vor dem PR-Text, und der PR-Text übernimmt die Auszüge. Gehen die Rohdaten trotzdem verloren, lassen sich die Läufe in einem neuen Worktree wiederholen, ohne den Entwurf zu ändern. Die Rohausgaben von O-1 und O-2 lagen dort nicht; sie werden vor dem PR-Text neu erhoben (Absatz „Neu-Erhebung O-1 und O-2“). Der PR trägt `Closes #709` (Q-03). |
| R9 | Proben verändern eingecheckte oder fremde Dateien oder hinterlassen Reste. | Schutzregeln im Belegplan: nur eigene, nicht eingecheckte Dateien (Prüfung mit `git cat-file -e 3016bd43:<pfad>`) oder neue Kopien `zz_fn709_*`; Sicherung, `cmp`, Vergleich von Status und Index vorher und nachher; B-9 Nr. 8. Kein `git checkout --` und kein `git stash` im Hauptarbeitsbaum. Proben an eingecheckten Dateien nur in Wegwerf-Worktrees unter `build/`, danach `git worktree remove --force` und `git worktree prune`. |
| R10 | Wegfall von Prüfungen, gewollt und dauerhaft. | Entscheidung des Herausgebers, in E-116 gelistet. Manuelle Prüfung gegen die veröffentlichte Erklärung in B-19 und I-34 (Testplan 1.67). |
| R11 | Index und Arbeitsbaum laufen auseinander; ein Commit enthält eine alte Fassung. | Heute sind alle 24 Testpfade gestaged, ohne ungestagten Rest (V-2). Nach jeder weiteren Änderung werden die Dateien mit Pfad neu gestaged. B-9 Nr. 6 prüft vor dem Commit alle 35 Pfade. |
| R12 | T3 und T4 sind auf `3016bd43` grün (STD-TEST-02). | Nach Option A Selbstprüfungen, keine Regressionstests des Fixes. Auf `3016bd43` grün bestätigt (O-1). Rot-Fähigkeit belegt durch B-3 Nr. 4. |
| R13 | Der Hinweis am Ende von N1 wird als Testabdeckung missverstanden. | Er nennt ausdrücklich die Ausnahme und den Nachweis im PR. Die AC-Liste ist fest (25 IDs), keine Zahlen, die sich ändern. |
| R14 | `Process.runSync` blockiert das Isolate. Ein hängendes `git` kann deshalb vom Zeitlimit von `package:test` nicht unterbrochen werden, weil der Timer erst nach der Rückkehr feuert. Die NFR-Aussage „lässt ihn am Zeitlimit von `flutter test` scheitern“ trifft für `runSync` nicht zu; es greift erst das Zeitlimit des CI-Jobs. | Die Befehle lesen nur, fragen nichts ab, nutzen keinen Pager (Ausgabe ist kein Terminal), brauchen kein Netz und keine Sperren. Ein Hängen ist praktisch ausgeschlossen. AC-025 verlangt `runSync`, daher keine Änderung. Gemeldet unter „Offene Punkte“ als Hinweis und im PR-Text bei den Risiken. Wird AC-025 später gelockert, ist `Process.run` mit `.timeout()` die Alternative. |
| R15 | Lokale git-Konfiguration (`core.excludesFile`, `.git/info/exclude`) macht S3 (c) auf einer Entwicklermaschine rot, wenn sie eine eingecheckte Datei ausschließt (reqcheck F-1). | Die Meldung nennt die Dateien. In der CI gibt es keine globalen Ausnahmen. Für (a) hat `.gitignore` Vorrang vor globalen Ausnahmen, (a) bleibt eindeutig. Kein Eingriff in die Argumentliste (AC-025). |
| R16 | T4 erkennt eine Selbstausnahme nicht, die zusätzlich ganze Ordner außer dem von `test/x_test.dart` ausnimmt. | Im Rahmen von AC-005. Eine solche Änderung fällt im Review auf, weil `_findings` die einzige Stelle der Ausnahme ist. |
| R17 | `git` wird über den geerbten `PATH` aufgelöst. Unter Windows sucht `CreateProcess` zusätzlich im Arbeitsverzeichnis, also im Paketstamm. Umgebungsvariablen wie `GIT_DIR` oder `GIT_INDEX_FILE` (etwa beim Testlauf aus einem git-Hook) lenken `git` auf einen anderen Stand. | Im Projekt läuft `flutter test` nicht aus einem Hook (`pre-commit` ruft nur `qg.mjs`). Lokal und in der CI sind die Variablen nicht gesetzt. `flutter test` läuft in der CI nur auf `ubuntu-latest`. Ein eigenes `git.exe` im Repository verlangt Schreibzugriff auf das Repository, und wer den hat, kontrolliert ohnehin den Testcode. Das ist keine neue Angriffsfläche. Hinweis im PR-Text, kein Eingriff (feste Argumentliste nach AC-025). |
| R18 | Ein Testlauf außerhalb eines git-Arbeitsbaums (Quellarchiv, Paketbau) macht S3 rot. | Gewollt (AC-040, kein Überspringen). Im PR-Text als neue Voraussetzung genannt. Heute führt kein Build-Skript `flutter test` außerhalb eines Checkouts aus. Ein Worktree ist ein git-Arbeitsbaum, S3 läuft dort (O-2). |
| R19 | Der Fall „git fehlt“ lässt sich lokal nicht ausführen, wenn `git` und `flutter` im selben Ordner des `PATH` liegen oder `flutter` selbst `git` braucht. | B-3 Nr. 5 versucht ihn, sonst wird er als nicht ausgeführt vermerkt (O-8) und nur per Review belegt. Er zählt nicht als bestanden. |
| R20 | Parallel vergibt ein anderer Lauf E-116, 1.67 oder P-112. | B-9 Nr. 7 prüft vor dem Commit gegen `origin/main`. Bei Kollision wird die nächste freie Nummer gewählt, S4 und der Hinweis in `STORE.md` werden mitgezogen, der PR nennt den Wechsel. |
| R21 | Eine Probekopie unter `test/` bleibt liegen und läuft in der ganzen Suite mit (verfälschte Erwartung, rot) oder wird versehentlich gestaged. | Kopien tragen den Präfix `zz_fn709_` und werden direkt nach ihrem Lauf gelöscht. Vor jedem Lauf der ganzen Suite und vor dem Commit prüft B-9 Nr. 8 auf Reste. Staging nur mit Pfad. |
| R22 | Die Vorher-Namen sind unvollständig oder falsch zugeordnet. | Nicht mehr vom CI-Log abhängig: Die Vorher-Namen stammen aus dem JSON-Lauf auf `3016bd43` (O-3), für `cash_book_claims_test.dart` aus dem Lauf auf `96968b40` (O-4). Das CI-Log dient nur dem Zahlenvergleich je Datei (O-5). Seine Summen stimmen mit dem Lauf überein (4950 ✅, 70 ❌). Gegenkontrolle der Namen aus dem Quelltext bleibt möglich (`git show 3016bd43:<pfad>`). |
| R23 | Ein künftiger Test setzt einen Pfad unter den entfernten Ordnern aus benachbarten Literalen zusammen (`File('store/' 'privacy/x.md')`). T1 ist dann grün, `flutter test` bricht aber auf einem frischen Checkout (Hinweis docs B F-2). | Bewusste Grenze: Der Wächter sucht wörtlich, und benachbarte Literale schreibt die Literalregel für Pfade in Testquellen gerade vor. Ein solcher Test wäre auf einem frischen Checkout und in der CI sofort rot (`PathNotFoundException`), der Schaden fällt also auf. Genannt in D10 und im PR-Text. Der Kopfkommentar von N1 sagt nur „zur Laufzeit zusammengesetzte Pfade“ und bleibt unverändert, weil die Testdatei eingefroren ist. E-116 bleibt beim Wortlaut von Fassung 5. Eine Präzisierung des Kopfkommentars ist ein Folgepunkt für den Herausgeber (D11, „Offen beim Herausgeber“). |

## Offene Punkte

- **Entschieden durch Option A (12.12.2026), nicht mehr offen:**
  - O-6 (vier statt zwei Wächter-Tests): Der Wächter hat 2 Kerntests und 2 Selbstprüfungen, ohne Fix `+2 -2`, mit Fix `+4`.
  - O-7 (T3, T4 ohne Rot-Fall auf `3016bd43`): Selbstprüfungen mit Gegenprobe, keine Regressionstests des Fixes.
  - O-8 (Kommentarblock statt AC-ID im Testnamen): ersetzt durch echte Zustandstests für AC-012 und AC-024 bis AC-028 und die freigegebene Ausnahme von STD-TEST-01 mit dem kurzen Hinweis in N1.

  (Diese O-Nummern stammen aus dem ersten Entwurf. Die Tabellen „Ausgeführt“ und „Offen“ im Belegplan zählen eigene Nummern O-1 bis O-9 für die Belege.)
- **Aus dem ersten Entwurf erledigt:**
  - O-1 (Liste in E-116): bleibt bei sieben Punkten, die vollständige Liste kommt in den PR-Beleg.
  - O-2 (Zahl der Wächter-Tests in Beleg 4): 4 plus 6 in AC-039.
  - O-3 (Bezugsstand): `3016bd43`, Inhaltsgleichheit belegt in B-0 Nr. 2.
  - O-4 (Testnamen mit AC-ID): Q-01.
  - O-5 (Sprintplan): Vorgabe, PR-Pflichtangabe.
- **Belege, Stand nach Option B:**
  - Ausgeführt (Orchestrator, 12.12.2026, Worktrees unter `build/`): O-1 bis O-5 und die Wegwerf-Probe (Tabelle „Ausgeführt“). Die Rohausgaben von O-1 und O-2 werden vor dem PR-Text neu erhoben (Absatz „Neu-Erhebung O-1 und O-2“).
  - Geplant: O-7 im Wegwerf-Worktree nach dem Fix (B-6 Nr. 7).
  - Weiter offen: O-6 und O-8, dazu O-9 nur, falls `semgrep` fehlt (Tabelle „Offen“). Sie gehen in den Bericht und den PR-Text und zählen nicht als bestanden; ebenso O-7, falls B-6 Nr. 7 nicht läuft. O-6 lässt sich in einem Wegwerf-Worktree nachholen, ohne den Entwurf zu ändern.
- **Hinweis ohne Entscheidungsbedarf (R14):** Die NFR „Sicherheit“ sagt, ein hängendes `git` lasse S3 „am Zeitlimit von `flutter test` scheitern“. Mit dem in AC-025 verlangten `Process.runSync` greift dieses Zeitlimit nicht, erst das des CI-Jobs. Der Entwurf folgt AC-025 und hält das Risiko für vernachlässigbar. Der Orchestrator nennt es im Abschlussbericht.
- **Hinweis ohne Entscheidungsbedarf (R23):** Der Kopfkommentar von N1 nennt benachbarte Literale nicht ausdrücklich als Umgehung. D10 und der PR-Text nennen sie. Eine Präzisierung der eingefrorenen Testdatei bleibt dem Herausgeber überlassen.
- **Q-03, entschieden (12.12.2026, mit Option B):** Der PR trägt `Closes #709`. Die Rot-Läufe auf `3016bd43` sind ausgeführt (O-1, O-2). Damit ist der Code-Test nach E-103 vollständig, sobald B-2 (Grün mit Fix), B-8 und die CI bestanden sind. Betroffen sind nur der PR-Text (D11) und der Dokumentationsplan, der Entwurf sonst nicht.

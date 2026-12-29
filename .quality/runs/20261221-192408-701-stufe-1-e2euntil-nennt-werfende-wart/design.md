# Lösungsentwurf: #701 Stufe 1 – E2e.until nennt werfende Wartebedingungen, null-sichere Bedingungen in gateway_invite, Regressionstests (T3 deaktiviert)

## Bezug
- Anforderungen v1 (`requirements.md`, gesperrt), AC-001 bis AC-011; Fragen Q-01 bis Q-04 beantwortet, keine offene Frage.
- Quellen: Lösung zu #701, Fassung 2, samt Nachtrag vom 11.12.2026 (`build/qg-input/issue-701.txt`); Vorlage `build/qg-input/701-stand-2026-12-21.patch` nur zur Orientierung. Maßgeblich sind die Kriterien in `requirements.md`; ihre verbindlichen Abweichungen von der Vorlage sind hier umgesetzt.
- Stand: `main` @ 1629fe1b, Arbeitsbranch `fix/701-e2e-until-wartebedingung` mit dem Vorlauf-Commit 862f20ed des Herausgebers (siehe „Vorgefundener Stand“). Alle Zeilenangaben gelten am Stand `main`, soweit nicht anders vermerkt; was der Arbeitsbaum beim Schreiben schon enthält, steht unter „Vorgefundener Stand“.
- Entstehung dieses Entwurfs: nur durch Lesen (Read, Grep, Glob). Es wurde nichts ausgeführt, kein `flutter analyze`, kein `flutter test`, kein `git`. Der Stand von Branch und Staging stammt aus der Mitteilung des Orchestrators (durch git belegt); die Inhalte der Dateien sind per Suche gegengelesen. Aussagen zu Analyzer und Testläufen sind Lesart, belegt erst durch den Tester (Abschnitt „Abbildung AC → Umsetzung“).
- Stufe medium: 5 Dateien, kein `lib/`, kein `tool/`, keine Sicherheits- oder Datenwirkung.
- **Phasenaufteilung (Entscheidung des Herausgebers, 2026-12-21, nach `qg design reopen`):** In `.quality/config.json` gilt `test/e2e/e2e_support.dart` nicht mehr als Testdatei (`testGlobs`; die Testdateien in `test/e2e` bleiben über `**/*_test.dart` erfasst). Die Änderung liegt als Commit 862f20ed des Herausgebers auf dem Branch. T1 ist damit Implementierung, keine Testdatei. Die Aufteilung steht unter „Lösungsansatz“; sie ändert keine Signatur, keinen Wortlaut und kein Kriterium.

## Lösungsansatz
Stufe 1 von #701 macht aus einer werfenden Wartebedingung im E2E-Test einen benannten, sofortigen Fehler und stellt die sieben Wartebedingungen in `gateway_invite_e2e_test.dart` auf „warten statt werfen“ um. Das Verhalten des Helfers belegen vier Tests ohne Docker. Der E2E-Test zu „A weiß später als B“ (T3) wird eingecheckt, ist aber auf Anweisung des Herausgebers per `skip:` deaktiviert und liefert keinen Beleg.

Bausteine (Bezeichnung wie in der Lösung):
- **T1** `test/e2e/e2e_support.dart`: `E2e.until` und `E2e.untilAsync` rufen die Bedingung über private Helfer auf. Wirft sie, gleich welchen Fehler, endet der Aufruf sofort mit `StateError('Wartebedingung wirft (<what>): <Fehler>')` und dem ursprünglichen Stack. Neue Konstante `E2e.waitTimeout` (30 s, Wert unverändert) als Default von `timeout`. **Phase Implementierung.**
- **T2** `test/e2e/gateway_invite_e2e_test.dart`: sieben Bedingungen `x.family!.member(y.userId!)!.request` werden `x.family?.member(y.userId!)?.request`. **Phase Tests** (gestaged vorhanden).
- **T3** ebenda: neuer, deaktivierter Test „A sieht die zweite Anfrage später als B“. **Phase Tests** (gestaged vorhanden).
- **T6** `test/e2e/e2e_support_test.dart`: vier Tests (Tests 1 bis 4), ohne Docker, mit den Teilfällen W1d und W2e. **Phase Tests** (gestaged vorhanden).
- **T7** Codetestplan: neuer Eintrag in der Zeile „Stand“ und neue Zeile `| #701`. **T8** Nachtrag zu E-36. **Phase Implementierung:** Beide Dokumente liegen nicht im Baum; der Implementierer legt sie nach dem verbindlichen Wortlaut (Komponenten 4 und 5) neu an und stagt sie.

### Aufteilung auf die Phasen
| Phase | Bausteine | Kriterien | Zustand danach |
|---|---|---|---|
| Tests (vor der Freigabe, Test-Autor) | T6 `e2e_support_test.dart` wie vom Design-Gate abgenommen, einschließlich der Teilfälle W1d (Test 1) und W2e (Test 2); T2; T3 (alle drei gestaged vorhanden und bleiben, wie sie sind) | Testbestand zu AC-001 bis AC-004 und AC-008; AC-006; AC-007 | `e2e_support.dart` bleibt der Stand von `main`: Test 1 und Test 2 sind rot, Test 3 und Test 4 grün (Charakterisierung). T2 und T3 ändern das nicht: Sie liegen in `gateway_invite_e2e_test.dart`, die Testdatei der Helfertests importiert nur `e2e_support.dart` (Testvertrag). Die Datei bleibt rot, solange T1 fehlt. |
| Implementierung (nach der Freigabe, Implementierer) | T1 in `test/e2e/e2e_support.dart`; die zwei Dokumente (Codetestplan, `ENTSCHEIDUNGEN.md`): Zeile „Stand“, Zeile `| #701` und Nachtrag zu E-36 nach dem Wortlaut dieses Entwurfs neu anlegen und mit `git add <Pfad>` stagen | AC-001 bis AC-005 (durch T1 grün bzw. unverändert grün), AC-009, AC-010 | Alle vier Tests grün |
| Abnahme (Tester) | keine Änderung am Code | AC-008 (beide Läufe), AC-005 (Suchen, `flutter analyze`), AC-011 (gemessen gegen die Basis 862f20ed), Pflichtteil | siehe „Abbildung AC → Umsetzung“ |

Begründung: `e2e_support.dart` ist nach `testGlobs` keine Testdatei und gehört deshalb nicht in die Phase Tests; `gateway_invite_e2e_test.dart` und `e2e_support_test.dart` sind Testdateien (`**/*_test.dart`). Die Tests werden gegen den Stand ohne T1 geschrieben und sind so test-first belegt (STD-TEST-02). Die Dokumente nennen Läufe des Testers (z. B. „rot ohne die Änderung“) und gehören deshalb zum Stand nach T1; sie liegen vorher nicht im Baum.

### Vorgefundener Stand im Arbeitsbaum
Stand zu Beginn von Iteration 2, durch git belegt (Mitteilung des Orchestrators) und durch Lesen und Suchen gegengeprüft. Für T2 und T3 sind weiter die Tabelle in Komponenten Punkt 2 und der Testvertrag in Punkt 3 maßgeblich, nicht dieser Schnappschuss.
- **Branch und Vorlauf-Commit:** Branch `fix/701-e2e-until-wartebedingung`; `git log main..HEAD` zeigt genau einen Commit, 862f20ed „chore(quality): e2e_support.dart nicht mehr in testGlobs (#701)“ des Herausgebers, mit `.quality/config.json` und `.quality/agents.manifest.json`. Im Arbeitsbaum ist an beiden Dateien nichts geändert (kein ungestagter Stand). `testGlobs` enthält `test/e2e/e2e_support.dart` nicht (gelesen). Der Commit 862f20ed ist ein separater Vorlauf des Herausgebers und **nicht Teil der fünf Dateien dieses Runs**; dieser Run stagt nichts davon. **Basis für AC-011:** Umfang und Dateiliste werden gegen 862f20ed gemessen (`git diff 862f20ed`, bzw. der gestagte Stand gegen HEAD mit `git diff --cached`, solange HEAD = 862f20ed). Im Diff gegen `main` erscheinen die zwei `.quality/`-Dateien zusätzlich; das ist der Vorlauf und kein Befund zur Dateiliste.
- **Gestaged ist nur:** `test/e2e/e2e_support_test.dart` (neu) und `test/e2e/gateway_invite_e2e_test.dart` (geändert).
- `test/e2e/e2e_support_test.dart`: gestaged (neu), vier `test(`-Aufrufe mit den Namen „#701 AC-001“ bis „#701 AC-004“ (Zeilen 115, 160, 208, 225), Teilfälle `W1d` (Zeile 151, `_syncExceptionCondition`) und `W2e` (Zeile 199, `_asyncExceptionCondition`) vorhanden; kein `skip:`, kein `waitTimeout` (Suche). Geschrieben hat sie der Test-Autor dieses Runs; sie bleibt wie vom Design-Gate abgenommen. Der Implementierer schreibt sie nicht neu und ändert sie nicht; ändert das Design-Gate etwas an ihr, gilt der Testvertrag.
- `test/e2e/gateway_invite_e2e_test.dart`: **T2 und T3 liegen gestaged vor.** T2: Die sieben Bedingungen der Tabelle in Komponenten Punkt 2 tragen `?.`; die Suche nach `family!.member` findet nur `expect`-Zeilen (107 in T3, 127 und 163), keine `E2e.until`-Bedingung. T3: Der Test „#701: A sieht die zweite Anfrage später als B; …“ steht hinter dem Test davor (Name in Zeile 64, `skip:` mit dem Text „Deaktiviert auf Anweisung des Herausgebers (#701, 2026-12-21)“ in Zeile 65, Merker `syncPaused` in den Zeilen 97 bis 111); das Gruppen-`skip:` steht in Zeile 31, die Datei hat damit zwei `skip:` (gelesen). Beide Teile bleiben, wie sie sind; das Design-Gate prüft sie gegen Tabelle und Codeblock in Komponenten Punkt 2.
- `test/e2e/e2e_support.dart`: unverändert, Stand `main` (Zeilen 131 und 140 tragen noch `const Duration(seconds: 30)`; `waitTimeout`, `_checked` und `Wartebedingung wirft` kommen nicht vor). T1 fehlt bis zur Freigabe.
- `User E2E Test/Codetestplan_Offene_Issues.md` und `docs/ENTSCHEIDUNGEN.md`: **unverändert, Stand `main`; die Änderungen für #701 liegen nicht im Baum.** Codetestplan: Die Zeile „Stand“ (Zeile 3) beginnt `Stand: 2026-12-15 (Eintrag #715, PR 2a), 2026-12-19 (Eintrag #686), …` ohne Eintrag zu #701; `| #744` steht in Zeile 76, `| #715` in Zeile 77, eine Zeile `| #701` gibt es nicht (Zeile 76 nennt „#701“ nur im Text und beginnt mit `| #744`; die Suche `^| #701` bleibt eindeutig). `ENTSCHEIDUNGEN.md`: Der Punkt zu E-36 (`tool/e2e.sh` startet …) steht in Zeile 218, danach folgen die Leerzeile 219 und `## E-37` in Zeile 220; es gibt keinen Nachtrag zu #701. Der Implementierer legt Eintrag, Zeile und Nachtrag in seiner Phase nach Komponenten Punkt 4 und 5 neu an und stagt beide Dateien mit `git add <Pfad>`.

### Entscheidungen und verworfene Alternativen
| Nr. | Entscheidung | Begründung | Verworfen |
|---|---|---|---|
| L-01 | Der Helfer fängt jeden Fehler (`catch (e, st)` ohne `on`-Klausel) und benennt ihn. | AC-001 (b): `firstWhere` ohne Treffer wirft `StateError`, `x!` einen `TypeError`; der Name der Wartebedingung soll für jeden Fehler erscheinen. | `on TypeError catch` (ließe `StateError` roh durch); Weiterwarten oder Wiederholen bei Fehler (verdeckt echte Fehler, ändert die Semantik für alle 516 Aufrufer); Verschlucken (STD-CODE-06). |
| L-02 | Typ bleibt `StateError`. | Die Zeitüberschreitung ist schon ein `StateError`; kein Aufrufer wertet den Typ aus (Suche in den Anforderungen: kein `expect(E2e.until`, kein `on StateError`, kein `on TypeError` auf `E2e.until`). | Neue Fehlerklasse (neue öffentliche API ohne Nutzen, STD-CODE-10). |
| L-03 | Ursprünglicher Stack per `Error.throwWithStackTrace`. | Der Stack führt zur Zeile der Bedingung im Test; das ist der Nutzen der Diagnose. | `throw StateError(...)` im `catch` (Stack zeigt nur den Helfer). |
| L-04 | Drei private statische Helfer `_checked`, `_checkedAsync`, `_conditionError`. | Der Meldungstext steht einmal; `_checkedAsync` braucht `cond()` und `await` beide im `try` (eine Bedingung ohne `async` wirft schon beim Aufruf, ein Fehler im `Future` entkäme sonst dem `catch`). | `try`/`catch` doppelt in beiden Schleifen (Text doppelt); eine generische Funktion für sync und async (verwischt den synchronen Wurf vor dem `Future`). |
| L-05 | `static const Duration waitTimeout` öffentlich. | Der Default eines benannten Parameters muss konstant sein; das Literal soll genau einmal stehen (AC-005); Stufe 2 und die Doku verweisen darauf. | Private Konstante (Stufe 2 und Nachtrag brauchen den Namen); Literal in beiden Signaturen (Status quo, doppelt). |
| L-06 | T2 ändert je Zeile nur `!` zu `?.`. | Es bleibt derselbe Zustand verlangt (`null == Wert` ist falsch, die Bedingung wartet weiter); Diff minimal und prüfbar. | Eigene Hilfsfunktion für „Anfrage geprüft“ (Erweiterung ohne Anlass, STD-CODE-09); vorgeschaltetes Warten auf `a` (zusätzlicher Wartepunkt mit eigenem `what`, ändert Tests). |
| L-07 | T3 erzeugt die Lage „A kennt D noch nicht, B schon“ durch angehaltenen Sync von A. | Unabhängig von Last und Zeit; wie in `gateway_invite_e2e_test.dart` Zeilen 153 bis 155 (`backgroundSync = false; await client.abortSync();`). | `Future.delayed` als Grundlage (lastabhängig, flackert); Attrappe des Homeservers (nicht Ziel dieses E2E-Tests). |
| L-08 | T3 wird per `skip:` am Test deaktiviert, unbedingt, mit Text. | Anweisung des Herausgebers (21.12.2026). Der Inhalt bleibt als Entwurf im Baum. | Auskommentieren (toter Code, STD-CODE-08); nicht einchecken (der Inhalt geht verloren); `@Skip` an der Bibliothek (würde alle bestehenden Tests der Datei überspringen); bedingtes `skip:` (der Auftrag verlangt unbedingte Deaktivierung). |
| L-09 | `e2e_support_test.dart` nutzt echte Zeit mit großzügigen Schranken. | A-02: Die Wartefunktion misst die Frist mit `DateTime.now()`; `fake_async` ersetzt diese Uhr nicht (nur Timer, Mikrotasks und die Uhr aus `package:clock`), und es steht nur transitiv in `pubspec.lock`. | `fake_async` (neue direkte Abhängigkeit, würde die Uhr dennoch nicht steuern); Änderung des Helfers für eine steuerbare Uhr (Umfang). |
| L-10 | Dokumentation als Nachtrag zu E-36, keine neue E-Nummer, kein `docs/adr/`. | Das Projekt führt Entscheidungen in `docs/ENTSCHEIDUNGEN.md`; ein Ordner `docs/adr/` und ein CHANGELOG existieren nicht (Glob ohne Treffer). | Neuer E-Eintrag (AC-010 verlangt einen Nachtrag). |
| L-11 | T1 gehört in die Phase Implementierung, T6, T2 und T3 in die Phase Tests; die Dokumente (T7, T8) in die Phase Implementierung, der Implementierer legt sie dort neu an. | Entscheidung des Herausgebers vom 2026-12-21: `e2e_support.dart` ist nach `testGlobs` keine Testdatei; die Tests entstehen gegen den Stand ohne T1 und sind damit test-first belegt. Die Dokumente nennen Läufe des Testers und gehören zum Stand nach T1; sie liegen vorher nicht im Baum. | T1 zusammen mit den Tests in der Test-Phase (vom Herausgeber verworfen, T1 ist Implementierung); die Dokumente schon als Testbestand zählen (sie sind kein Test). |
| L-12 | AC-011 wird gegen 862f20ed als Basis gemessen, nicht gegen `main`. | Der Commit 862f20ed (`.quality/config.json`, `.quality/agents.manifest.json`) ist ein separater Vorlauf des Herausgebers und nicht Teil der fünf Dateien dieses Runs; gegen `main` gemessen, stünden zwei Dateien außerhalb der Dateiliste im Diff, die dieser Run nicht verantwortet. Das Kriterium bleibt unverändert, die Messung legt nur die Basis fest. | Messung gegen `main` (zeigt den Vorlauf als Verstoß); die zwei `.quality/`-Dateien in die Dateiliste aufnehmen (änderte das gesperrte Kriterium). |

### Festlegungen zu den neun Punkten des Auftrags
| Punkt | Festlegung | Wo ausgeführt |
|---|---|---|
| 1 | Neuer Dart-Text enthält die Zeichenfolge `skip:` nur an einer Stelle: im Kopf von T3. Kommentare, Dartdoc, Testnamen, `reason:` und Zeichenketten in allen drei Dart-Dateien nennen das Überspringen mit „deaktiviert“, „Deaktivierung“, „übersprungen“ oder „die Angabe zum Überspringen“, nie mit `skip:` (auch nicht in Backticks oder Zitaten). | Komponenten 1 bis 3, Prüfung unter AC-007 |
| 2 | Das `skip:` von T3 ist ohne `FN_E2E` nicht per Lauf auf sein Verhalten belegbar. Beleg ist der Quelltext (Review, Suche); ergänzend gibt der Lauf `flutter test test/e2e/gateway_invite_e2e_test.dart` ohne `FN_E2E` für T3 den eigenen Text der Angabe zum Überspringen aus („Deaktiviert auf Anweisung des Herausgebers (#701, 2026-12-21)“), für die anderen Tests der Datei den Gruppentext. Diese Ausgabezeile ist ein ergänzender Beleg zum Quelltext, kein Beleg für das Verhalten von T3: Der Test bleibt „nicht getestet, kein Beleg“. | Komponenten 2, AC-007 |
| 3 | Der Nachtrag zu E-36 verweist nicht auf Q-02; Punkt (5) steht ohne diesen Verweis. | Komponenten 5 |
| 4 | Die Zeilen aus `package:test_api` 0.7.14 gelten als „vom Herausgeber geprüft“. | Komponenten 5, Dokumentationsplan |
| 5 | Wortlaut von Nachtrag und Codetestplan-Zeile (samt Zeile „Stand“) ist vorgegeben. | Komponenten 4 und 5 |
| 6 | AC-008 steht in der #701-Zeile als Lauf des Testers, nicht „per Review“. Es zählen nur AC-001 bis AC-011 dieses Runs; fremde Kriterien heißen „AC 092“ und „AC 029“ ohne Bindestrich. | Komponenten 4 |
| 7 | Ausnahmen von STD-TEST-04, -02, -01 (und Hinweise zu -05 und -07) sind unten begründet. | „Ausnahmen von Standards“ |
| 8 | Merker-Form in T3, Stack-Kriterium über benannte Top-Level-Funktionen, Null-Wert über eine Funktion. | Komponenten 2 und 3 |
| 9 | Grenzen und Wächter; Basis für AC-011 ist 862f20ed. | Komponenten 6 |

### Ausnahmen von Standards
- **STD-TEST-04 („kein `.only`/`.skip`“) für das `skip:` an T3.** Gründe: (1) Anweisung des Herausgebers vom 21.12.2026; (2) es betrifft einen neuen Test, kein bestehender Test wird abgeschwächt, deaktiviert oder gelöscht (AC-011); (3) der Inhalt bleibt im Baum und ist aktiv, sobald das `skip:` entfällt; die Deaktivierung geschieht per Angabe zum Überspringen statt durch Auskommentieren, der Test bleibt kompiliert und analysiert und ist daher kein toter Code im Sinn von STD-CODE-08; (4) der Text am `skip:` nennt `#701` und die Anweisung, Codetestplan (AC-009) und Nachtrag Punkt 6 (AC-010) führen den Test als „deaktiviert, nicht getestet, kein Beleg“. Reaktivieren heißt: `skip:` entfernen und die zurückgestellten Belege nachholen: Lauf von T3 gegen den lokalen Synapse (`flutter test test/e2e/gateway_invite_e2e_test.dart --plain-name …` unter `FN_E2E=1`), Rot-Gegenprobe mit einer Kopie des Tests, deren letzte Bedingung wieder im alten Wortlaut steht (ohne T1: „Null check operator used on a null value“ aus `E2e.until`; mit T1: `StateError` „Wartebedingung wirft (A sieht den verbrauchten Link ebenso): …“), und die Laufzeit unter der Testuhr des Test-Runners (Q-01).
- **STD-TEST-04 („keine echte Zeit, kein Netzwerk“) für `e2e_support_test.dart`** (echte Zeit, kein Netzwerk, kein Zufall): Die Wartefunktion ist selbst zeitgebunden (Abfrageintervall 150 ms, Frist über `DateTime.now()`); eine gesteuerte Uhr bräuchte eine Änderung des Helfers oder eine neue Abhängigkeit (L-09). Schranken 250 ms bis 5 s sind ein Vielfaches der erwarteten Werte. Dieselbe Begründung deckt `Stopwatch` im Test. T3 ist als E2E-Test gegen Synapse ohnehin an `FN_E2E` gebunden (E-36); echte Zeit und Netzwerk gehören dort zum Muster der bestehenden E2E-Tests.
- **STD-TEST-02 (test-first, rot ohne Implementierung):** Test 1 und Test 2 sind rot ohne T1 (der erste Teilfall scheitert, weil der rohe Fehler ohne Präfix durchkommt). In der Phase Tests ist das der Zustand des Arbeitsbaums selbst: `e2e_support.dart` ist dort der Stand von `main`, der Lauf der Testdatei ist der Rot-Beleg des Test-Autors (Befehl und Ergebniszeile, ohne Kopie). T2 und T3 machen Test 1 und Test 2 nicht grün; die Testdatei bleibt rot, bis T1 in der Phase Implementierung vorliegt. **Test 3 und Test 4 sind Charakterisierungstests** des unveränderten Verhaltens (Zeitüberschreitung, Rückkehr bei wahr werdender Bedingung) und schon ohne T1 grün; sie sichern, dass T1 das nicht ändert. **T3 ist kein Rot-Test:** Er schreibt alle Bedingungen null-sicher und wäre auch gegen `main` grün; außerdem läuft er nicht. Kein Kriterium hängt davon ab.
- **STD-TEST-01 (Test mit AC-ID im Namen) entfällt für AC-005, AC-006 und AC-008 bis AC-011:** Quelltext, Dokumente, Umfang oder Läufe des Testers. AC-007 hat einen Test mit der AC-ID im Namen, der aber nicht läuft; belegt wird AC-007 am Quelltext. AC-001 bis AC-004 haben je einen Test mit AC-ID im Namen.
- **STD-TEST-05 (Coverage geänderter Zeilen):** keine Messung im Nachweis der Anforderungen. Nach Lesart erreichen die vier Tests alle Zweige der geänderten Zeilen in `e2e_support.dart` (Wurf synchron und im `Future`, mit und ohne `what`, Zeitüberschreitung, Rückkehr). T2 und T3 laufen nur unter `FN_E2E` und zählen nicht.
- **STD-TEST-07 (Lasttest/Benchmark, wenn ein Performance-Budget existiert):** Es gibt keinen Benchmark. Das Budget der Anforderungen (jeder Test von `e2e_support_test.dart` unter 2 s, die Datei unter 5 s; Intervall 150 ms und Frist 30 s unverändert) betrifft nur Testcode; der Helfer fügt je 150-ms-Abfrage nur ein `try`/`catch` hinzu, gegenüber der Wartezeit vernachlässigbar (siehe „Algorithmen, Datenmengen und Ressourcen“). Das Budget sichern die Zeitgrenzen in `e2e_support_test.dart` (Abbruch unter 2 s, Fristen, Obergrenze 5 s) und die Messung des Testers; ein eigener Benchmark wäre ohne Nutzen.

## Betroffene Komponenten und Schnittstellen

### 1. `test/e2e/e2e_support.dart` (T1, Zeilen 130 bis 146 am Stand; Phase Implementierung)
Keine Testdatei nach `testGlobs`: Die Datei bleibt in der Phase Tests unverändert und wird erst nach der Freigabe vom Implementierer geändert; die Tests in `e2e_support_test.dart` sind bis dahin rot (Test 1 und 2).

Schnittstelle nach der Änderung (nur diese Signaturen ändern sich; Parameter, Rückgabetyp `Future<void>` und Reihenfolge bleiben):

```dart
static const Duration waitTimeout = Duration(seconds: 30);
static Future<void> until(bool Function() cond, {Duration timeout = waitTimeout, String? what}) async
static Future<void> untilAsync(Future<bool> Function() cond, {Duration timeout = waitTimeout, String? what}) async
static bool _checked(bool Function() cond, String? what)
static Future<bool> _checkedAsync(Future<bool> Function() cond, String? what) async
static StateError _conditionError(Object error, String? what)
```

Verbindliche Form der Logik (Dartdoc siehe unten; Formatierung im Bestandsstil, mehrzeilige Aufrufe mit nachgestelltem Komma wegen `require_trailing_commas`):

```dart
static Future<void> until(bool Function() cond, {Duration timeout = waitTimeout, String? what}) async {
  final end = DateTime.now().add(timeout);
  while (!_checked(cond, what)) {
    if (DateTime.now().isAfter(end)) throw StateError('Zeitüberschreitung${what == null ? '' : ': $what'}');
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
}

static bool _checked(bool Function() cond, String? what) {
  try {
    return cond();
  } catch (e, st) {
    Error.throwWithStackTrace(_conditionError(e, what), st);
  }
}

static Future<bool> _checkedAsync(Future<bool> Function() cond, String? what) async {
  try {
    return await cond(); // `cond()` und `await` beide im `try`
  } catch (e, st) {
    Error.throwWithStackTrace(_conditionError(e, what), st);
  }
}

static StateError _conditionError(Object error, String? what) =>
    StateError('Wartebedingung wirft${what == null ? '' : ' ($what)'}: $error');
```
`untilAsync` ist `until` mit `!await _checkedAsync(cond, what)`. Die Zeitüberschreitung bleibt außerhalb der Helfer und ist deshalb nie „Wartebedingung wirft“. Der Aufruf von `Error.throwWithStackTrace` hat den Typ `Never`; das `catch` braucht kein `return`. Dieselbe Form (`_checked` mit `throwWithStackTrace`) hat die Lösung (Abschnitt 2, T1) mit `flutter analyze` ohne Befund erprobt; der Entwurf hat das nicht wiederholt.

Dartdoc (STD-DOC-01, Dart-Form; Inhalt verbindlich, Wortlaut frei innerhalb der Verbote). **Jeder der drei Blöcke** (`waitTimeout`, `until`, `untilAsync`) nennt (a) den Zweck, (b) die Frist je Aufruf, nicht je Test, und dass ein einzelner Aufruf mit `timeout:` eine andere Frist setzt, (c) beide Fehlerfälle mit Meldungsformat, mit und ohne `what`. `until` und `untilAsync` nennen zusätzlich:
- **je einen Satz zu den drei Parametern** (Dartdoc-Verweise in eckigen Klammern): [cond] (die Bedingung; `true` beendet das Warten, bei `untilAsync` liefert sie ein `Future<bool>`), [timeout] (die Frist dieses Aufrufs; Standard ist `waitTimeout`) und [what] (Name der Wartebedingung; er steht in beiden Fehlermeldungen, ohne `what` entfällt er);
- **einen Satz zur Rückkehr bei wahrer Bedingung:** Der Aufruf endet ohne Fehler und ohne weitere Abfrage; er liefert keinen Wert (`Future<void>`);
- Abfrage sofort und dann alle 150 ms; ursprünglicher Stack; kein Weiterwarten, kein Verschlucken; bei `untilAsync` auch der synchrone Wurf einer Bedingung ohne `async`; null-sicher schreiben (`x?.y == z` statt `x!.y == z`); die Frist wird zwischen den Abfragen geprüft, eine Bedingung, die selbst hängt, wird nicht abgebrochen.

`waitTimeout` ergänzt: Die Testuhr des Test-Runners läuft unabhängig und kann vor dieser Frist greifen (Verweis auf E-36). Die Sätze halten die Verbote unten ein.

Verbote für `e2e_support.dart` (AC-005, Punkt 1), alle per Suche zu prüfen:
- Das Literal `Duration(seconds: 30)` steht genau einmal, an `waitTimeout`; auch Dartdoc und Kommentare schreiben „30 s“.
- Kein Treffer für `Minuten`, `minutes`, `@Timeout`; keine Aussage zu einer Grenze von mehreren Minuten und keine Behauptung, eine Annotation stehe am Kopf der E2E-Dateien.
- Kein Treffer für `skip:`.

Breaking Changes: keine in den Signaturen; alle 516 Aufrufer (15 E2E-Dateien und `pen-Test/tests/pt_invite_race_e2e_test.dart`, darunter fünf mit `timeout: const Duration(seconds: 60)`) übersetzen unverändert. Geändert ist Typ und Text des Fehlers einer werfenden Bedingung (vorher roher Fehler, jetzt benannter `StateError`); nach der Suche in den Anforderungen fängt und wertet das kein Aufrufer aus. Nachweis des Übersetzens: `flutter analyze` ohne Befund (`pen-Test/` ist nicht ausgenommen).

### 2. `test/e2e/gateway_invite_e2e_test.dart` (T2 und T3; Phase Tests, gestaged vorhanden)
Die Datei ist eine Testdatei (`**/*_test.dart`); T2 und T3 gehören dem Test-Autor und entstehen gegen `e2e_support.dart` aus `main`: Sie rufen nur `E2e.until` mit `what:` und bestehende Helfer der Datei auf, nicht `E2e.waitTimeout`; die Datei übersetzt daher vor und nach T1.

**T2, sieben Zeilen** (Zeilennummern am Stand `main`; Zeilenzahl bleibt gleich, Text hinter `what:` und der Wert unverändert):

| Zeile | `what` | Fragment vorher | Fragment nachher |
|---|---|---|---|
| 48 | B erkennt den Link von A als gültig | `b.family!.member(c.userId!)!.request == RequestCheck.valid` | `b.family?.member(c.userId!)?.request == RequestCheck.valid` |
| 59 | verbrauchter Link gilt nicht mehr (B/D, erster Test) | `b.family!.member(d.userId!)!.request == RequestCheck.unknown` | `b.family?.member(d.userId!)?.request == RequestCheck.unknown` |
| 60 | A sieht den verbrauchten Link ebenso | `a.family!.member(d.userId!)!.request == RequestCheck.unknown` | `a.family?.member(d.userId!)?.request == RequestCheck.unknown` |
| 89 | verbrauchter Link gilt nicht mehr (A/D, E-78-Test) | `a.family!.member(d.userId!)!.request == RequestCheck.unknown` | `a.family?.member(d.userId!)?.request == RequestCheck.unknown` |
| 130 | A sieht den abgelaufenen Link | `a.family!.member(c.userId!)!.request == RequestCheck.expired` | `a.family?.member(c.userId!)?.request == RequestCheck.expired` |
| 175 | Link verbraucht | `a.family!.member(other.userId!)!.request == RequestCheck.unknown` | `a.family?.member(other.userId!)?.request == RequestCheck.unknown` |
| 188 | Anfrage per Code erkannt | `a.family!.member(c.userId!)!.request == RequestCheck.code` | `a.family?.member(c.userId!)?.request == RequestCheck.code` |

Das `!` hinter `userId` bleibt. Die `expect`-Zeilen (74, 110) und alle anderen Zeilen bleiben. Kein laufender Test fängt ein zurückgenommenes `?.`; die sieben Zeilen schützt nur der Review (AC-006).

**T3, Einfügestelle:** hinter der Leerzeile 62, vor dem Test „E-78: Anfrage mit gültigem Link wartet …“ (Zeile 63), gefolgt von einer Leerzeile; in derselben Gruppe „Einladungen gegen echten Synapse“. Die Aufrufform (mehrzeilig, die Angabe zum Überspringen in eigener Zeile vor dem Rumpf) folgt dem bestehenden Muster des `group(` in `test/e2e/gateway_account_e2e_test.dart` Zeilen 216 bis 219 (dort ein `group(`, `skip:` in Zeile 218, Rumpf in Zeile 219); bei T3 ist es ein `test(`. So steht das `skip:` allein in einer Zeile, und die Suche im Diff findet genau diese. Verbindlich sind Name, Text am `skip:`, Aufbau und Merker; der Wortlaut der Kommentare ist frei innerhalb der Verbote unten.

```dart
    test(
      '#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)',
      skip: 'Deaktiviert auf Anweisung des Herausgebers (#701, 2026-12-21)',
      () async {
        // Auf Anweisung des Herausgebers (2026-12-21, #701) deaktiviert: Der Test bleibt als Entwurf im Baum und gilt als nicht getestet. Er
        // schreibt jede Bedingung null-sicher und wäre deshalb auch gegen den Stand vor #701 grün; die sieben Bedingungen der Datei schützt er
        // nicht, er zeigt nur, dass die Bedingung auf A in dieser Lage wartet, statt zu werfen. Reaktivieren heißt: die Angabe zum Überspringen
        // entfernen und die zurückgestellten Belege nachholen (Lauf gegen den lokalen Synapse, Rot-Gegenprobe mit der letzten Bedingung im alten Wortlaut).

        // Aufbau wie im Test davor: A gründet, B wird zweiter Moderator, C verbraucht den Link von A.
        final a = await _login('insa');
        await a.createFamily('Spät-Familie');
        await E2e.until(() => a.family != null, what: 'Familie bei A');
        final b = await _login('insb');
        await _join(a, b);
        await a.promote(b.userId!);
        await E2e.until(() => b.family?.myRole == Role.moderator, what: 'B ist Moderator');
        final link = InviteLink.tryParse(await a.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
        final c = await _login('insc');
        await c.requestToJoin(link);
        await E2e.until(() => b.family?.member(c.userId!)?.status == MemberStatus.requested, what: 'B sieht die Anfrage');
        await E2e.until(() => b.family?.member(c.userId!)?.request == RequestCheck.valid, what: 'B erkennt den Link von A als gültig');
        await b.approveRequest(c.userId!);
        await E2e.until(() => c.invitations.isNotEmpty, what: 'C erhält die Einladung');
        await c.acceptInvitation(c.invitations.single.roomId);
        await E2e.until(() => c.family != null, what: 'C ist in der Familie');

        // D meldet sich an, bevor A's Sync angehalten wird: Nur die Anfrage selbst soll an A vorbeigehen, nicht die Anmeldung.
        final d = await _login('insd');

        // Die Lage „A kennt D noch nicht, B schon“ entsteht durch den angehaltenen Sync von A, nicht durch eine Wartezeit; so ist sie
        // unabhängig von Last und Zeit. Das Teardown schaltet den Sync nur ein, solange er noch angehalten ist (Abbruch zwischen Anhalten und
        // Wiedereinschalten); danach tut es nichts, damit nie zweimal eingeschaltet wird (die Wirkung eines zweiten `true` ist am SDK nicht belegt).
        final client = a.sdkClient!;
        var syncPaused = false;
        addTearDown(() {
          if (syncPaused) client.backgroundSync = true;
        });
        client.backgroundSync = false;
        syncPaused = true;
        await client.abortSync();
        await d.requestToJoin(link);
        await E2e.until(() => b.family?.member(d.userId!)?.status == MemberStatus.requested, what: 'B sieht die zweite Anfrage');
        await E2e.until(() => b.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'verbrauchter Link gilt nicht mehr');
        expect(a.family!.member(d.userId!), isNull, reason: 'Voraussetzung: A synchronisiert nicht und kennt die Anfrage von D noch nicht, B schon');

        // A holt auf, ohne dass der Test darauf wartet: Die Bedingung trifft zuerst auf ein fehlendes Mitglied und muss warten, nicht werfen.
        client.backgroundSync = true;
        syncPaused = false;
        await E2e.until(() => a.family?.member(d.userId!)?.request == RequestCheck.unknown, what: 'A sieht den verbrauchten Link ebenso');
      },
    );
```
Festlegungen zu T3:
- **Name** wörtlich `#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)`. **Text am `skip:`** wörtlich `Deaktiviert auf Anweisung des Herausgebers (#701, 2026-12-21)`; unbedingt (kein `E2e.enabled ? …`). Die Kommentare im Test formulieren „Auf Anweisung des Herausgebers deaktiviert“ anders als der Text am `skip:`, damit die Suche nach dessen Wortlaut genau eine Stelle findet.
- **Form des `addTearDown`-Merkers (A-04):** lokale Variable `var syncPaused = false;`; das Teardown wird zuerst eingetragen und schaltet den Sync nur ein, wenn `syncPaused` wahr ist. Der Merker wird **unmittelbar nach** `backgroundSync = false` und **vor** dem `await client.abortSync()` gesetzt (kein `await` dazwischen; scheitert `abortSync()`, wirkt das Teardown trotzdem; scheitert schon das Anhalten selbst, bleibt der Merker aus und das Teardown schaltet nichts ein). Im Test folgt `backgroundSync = true` und **danach, ohne `await` dazwischen**, `syncPaused = false`. So setzt der Test im Normalfall ein einziges `backgroundSync = true`, das Teardown tut dann nichts, und ein zweites Setzen kommt nie vor (A-04). Wirft ausnahmsweise das Wiedereinschalten selbst, bleibt der Merker an und das Teardown versucht es einmal erneut. Verworfen: unbedingtes `addTearDown(() => client.backgroundSync = true)` (setzt im Normalfall zweimal), `try`/`finally` um den Block (braucht denselben Merker und trennt Test und Aufräumen schlechter), Abfrage von `client.backgroundSync` im Teardown (Verhalten des Zugriffs am SDK nicht belegt).
- Kein `Future.delayed`, kein `timeout:`, keine `@Timeout`-Annotation (Q-01); die Lage entsteht durch den angehaltenen Sync, `expect(a.family!.member(d.userId!), isNull, …)` belegt sie zur Laufzeit. A's Sync wird wieder eingeschaltet, ohne darauf zu warten; erst die Bedingung wartet. Jede `E2e.until`-Bedingung im Test ist null-sicher.
- Der Test lässt die Zeile `expect(c.family!.myRole, Role.member)` des Vorgängers weg (für den Zweck ohne Belang); sonst gleicher Aufbau. Die Kontenpräfixe `insa` bis `insd` sind frei (die Nutzernamen enthalten Lauf- und Zählersuffix).
- **Kommentare in der Datei** enthalten weder `skip:` noch die alte Form `E2e.until(` mit `family!` in einer Zeile (AC-006 sucht danach); den alten Wortlaut der letzten Bedingung nennen sie höchstens als `a.family!.member(…)!.request` ohne `E2e.until(`.
- **Beleg für das `skip:` (Punkt 2):** Es ist ohne `FN_E2E` nicht per Lauf auf sein Verhalten zu beobachten. Das Gruppen-`skip:` überspringt alle Tests der Gruppe; die Zählung „übersprungen“ ist mit und ohne das eigene `skip:` an T3 gleich und steigt gegenüber `main` um genau 1, weil T3 ein neues Gruppenmitglied ist. Die Zahl belegt also, dass T3 in der Gruppe steht, nicht sein `skip:`. Beleg ist der Quelltext: (a) T3 trägt ein `skip:` mit `#701` und `Deaktiviert auf Anweisung des Herausgebers`; (b) die Datei hat zwei `skip:` (Gruppe und T3) statt eines; (c) in den drei Dart-Dateien gibt es keine weitere neue `skip:`-Angabe. **Ergänzend (d):** Der Lauf `flutter test test/e2e/gateway_invite_e2e_test.dart` ohne `FN_E2E` gibt für T3 den eigenen Text der Angabe zum Überspringen aus („Deaktiviert auf Anweisung des Herausgebers (#701, 2026-12-21)“), für die anderen Tests der Datei den Text der Gruppe (`E2e.skipReason`). Der Tester hält diese Ausgabezeile mit Befehl und Fundstelle fest (Lesart des Entwurfs, kein Lauf durch ihn). Sie ergänzt den Quelltext (a) bis (c) und belegt, dass der Test-Runner das `skip:` an T3 liest; **für das Verhalten von T3 ist sie kein Beleg**, T3 bleibt „nicht getestet, kein Beleg“. Ein Lauf unter `FN_E2E=1` käme als Beleg nicht in Frage: Fehlte das `skip:`, würde T3 gegen einen nicht vorhandenen Synapse laufen.

### 3. `test/e2e/e2e_support_test.dart` (T6; Phase Tests, gestaged vorhanden): Testvertrag
Die Datei des Test-Autors enthält die Teilfälle mit `Exception` (W1d in Test 1, W2e in Test 2; siehe unten) und bleibt in dieser Form, wie vom Design-Gate abgenommen; der Vertrag gilt für jede spätere Änderung. In der Phase Tests läuft sie gegen `e2e_support.dart` aus `main`: Test 1 und Test 2 rot, Test 3 und Test 4 grün.
- Genau vier `test(`-Aufrufe (je einer zu AC-001 bis AC-004), kein `group(`, kein `skip:`, keine Abhängigkeit von `E2e.enabled`, `E2e.init()`, `FN_E2E`, `FN_VOD_LIB`, Docker, Netzwerk. Importe nur `package:flutter_test/flutter_test.dart` und `e2e_support.dart` (Reihenfolge nach `directives_ordering`). Der Import von `e2e_support.dart` startet nichts: Die 15 bestehenden E2E-Dateien importieren denselben Helfer und laufen in der CI als übersprungen (A-03).
- Namen beginnen mit `#701` und tragen die AC-ID (`#701 AC-001: …` bis `#701 AC-004: …`).
- Die Tests 1 bis 4 verwenden `E2e.waitTimeout` nicht (Suche ohne Treffer), damit die Datei auch gegen `e2e_support.dart` aus `main` übersetzt (Phase Tests ohne T1 und Rot-Gegenprobe, AC-008). Jeder Aufruf der Tests 1 und 2 bekommt eine eigene Frist (`_guard`, 5 s), damit ein Weiterwarten nicht erst an der 30-s-Testuhr des Test-Runners auffällt.
- **Stack-Kriterium:** Die werfenden Bedingungen sind benannte Funktionen auf oberster Ebene der Testdatei (`_syncConditionThrows`, `_asyncConditionThrows`, `_syncStateErrorCondition`, `_asyncStateErrorCondition` sowie die der `Exception`-Teilfälle, siehe unten), kein Funktionsliteral im Testrumpf; der Test sucht den Funktionsnamen im Stack der gemeldeten Ausnahme. Nur dann trennt es den ursprünglichen Stack von einem neu erzeugten (ein neu geworfener Fehler kennt den Rahmen der Funktion nicht mehr). Die Suchwörter sind so gewählt, dass keines im anderen enthalten ist (`_syncConditionThrows` kommt in `_asyncConditionThrows` nicht vor).
- **Null-Wert über eine Funktion:** `int? _missing() => null;` liefert den Wert, die Bedingung schreibt `_missing()!`; der Analyzer meldet das `!` so nicht als immer fehlschlagend.
- Die Präfixprüfung verlangt `Wartebedingung wirft (<what>): ` (ohne `what`: `Wartebedingung wirft: `) am Anfang der Meldung, kein weiteres Leerzeichen dahinter und den Text des ursprünglichen Fehlers; ein `StateError` mit dem Originaltext allein genügt nicht, weil ihn auch der rohe Fehler erfüllt.
- **Teilfälle mit `Exception` (Design-Gate, Iteration 1; Präzisierung von AC-001 (b) und AC-002 (c), „jeden Fehler“):** Test 1 und Test 2 enthalten je einen Teilfall, in dem die Bedingung eine `Exception` wirft, die kein `Error` ist (z. B. `FormatException('Keine Zahl')`; in Test 1 synchron, in Test 2 im `Future` einer `async`-Bedingung). Der Teilfall verwendet wie die anderen eine benannte Funktion auf oberster Ebene (z. B. `_syncExceptionCondition`, `_asyncExceptionCondition`; die Suchwörter sind in keinem anderen Suchwort der Datei enthalten, `_syncExceptionCondition` kommt in `_asyncExceptionCondition` nicht vor), eine eigene `what`-Bezeichnung (z. B. `W1d`, `W2e`) und prüft über dieselbe Präfixprüfung: `StateError` mit `Wartebedingung wirft (<what>): ` am Anfang, der Text des ursprünglichen Fehlers (z. B. `FormatException`) dahinter, der Rahmen der benannten Funktion im Stack, Abbruch unter 2 s. Warum eigens: `StateError` und `TypeError` sind `Error`; die Fälle `W1c` und `W2d` trennen deshalb einen Helfer ohne `on`-Klausel nicht von einem mit `on Error catch`. Erst eine `Exception` tut das.

| Teilfall (`what`) | Was er von welchem Fehler trennt |
|---|---|
| Test 1 `W1`, ohne `what` | rohes Durchreichen (rot auf `main`), Verschlucken oder Weiterwarten (Zeitbedingung und Präfix), neuer Stack ohne Rahmen der Bedingung, leere Klammer oder doppeltes Leerzeichen ohne `what` |
| Test 1 `W1b`: zweimal `false`, dritter Aufruf wirft, `calls == 3` | zu frühes Abbrechen, Weiterfragen nach dem Fehler |
| Test 1 `W1c`: `StateError('Keine Daten')` statt `TypeError` | `on TypeError catch` (der rohe `StateError` hätte kein Präfix) |
| Test 1 `W1d` (Name frei): `FormatException` (eine `Exception`, kein `Error`), synchron | `on Error catch` (die `Exception` käme roh und ohne Präfix durch; `W1c` trennt davon nicht, weil `StateError` ein `Error` ist) und `on TypeError catch`; trennt den Helfer ohne `on`-Klausel von beiden |
| Test 2 `W2`, `W2b`, ohne `what` | wie Test 1 für `untilAsync` |
| Test 2 `W2c`: Bedingung ohne `async`, wirft synchron vor dem `Future` (Vorbedingung per `expect(…, throwsA(isA<TypeError>()))` im Test) | `cond()` außerhalb des `try` |
| Test 2 `W2d`: `async`-Bedingung mit `StateError` | `on TypeError catch` im asynchronen Pfad |
| Test 2 `W2e` (Name frei): `async`-Bedingung mit `FormatException` (eine `Exception`, kein `Error`) | `on Error catch` im asynchronen Pfad (wie `W1d`); trennt den Helfer ohne `on`-Klausel |
| Test 3: nie wahr, 300 ms, mit und ohne `what` (100 ms), beide Methoden | Verwechslung der Zeitüberschreitung mit „Wartebedingung wirft“; Frist nicht eingehalten (Untergrenze 250 ms bzw. 90 ms, Obergrenze 5 s) |
| Test 4: wahr ab dem dritten Aufruf, beide Methoden | Fehler bei wahr werdender Bedingung, Rückkehr nur nach mindestens drei Aufrufen, unter 5 s |

Die Spalte „trennt“ ist Lesart und die Absicht der Fälle; als Beleg gilt der Lauf: in der Phase Tests der Lauf im Arbeitsbaum ohne T1 (Test 1 und 2 rot, Test 3 und 4 grün), danach der Lauf mit T1 und die Rot-Gegenprobe des Testers (AC-008). Optionale Mutationsproben des Testers in einer Kopie (nicht Teil des Nachweises): `on TypeError catch` statt `catch`, `on Error catch` statt `catch`, `cond()` vor dem `try`, `throw StateError(...)` statt `Error.throwWithStackTrace`; jede muss mindestens einen Teilfall rot machen.

### 4. `User E2E Test/Codetestplan_Offene_Issues.md` (T7; Phase Implementierung), Wortlaut verbindlich
Die Datei ist im Arbeitsbaum unverändert (Stand `main`; siehe „Vorgefundener Stand“): Die Zeile „Stand“ hat keinen Eintrag zu #701, und eine Zeile `| #701` gibt es nicht. Der Implementierer legt beide in seiner Phase nach dem Wortlaut unten neu an (Eintrag in Zeile 3, neue Tabellenzeile hinter `| #744`) und stagt die Datei mit `git add <Pfad>`.

**Zeile „Stand“ (Zeile 3):** Es wird nur der Eintrag `2026-12-21 (Eintrag #701), ` unmittelbar hinter `Stand: 2026-12-15 (Eintrag #715, PR 2a), ` eingefügt. Die Zeile beginnt danach so (der Rest ist Zeichen für Zeichen unverändert):

```text
Stand: 2026-12-15 (Eintrag #715, PR 2a), 2026-12-21 (Eintrag #701), 2026-12-19 (Eintrag #686), 2026-12-13 (Eintrag #715), 2026-12-12 (Einträge #709, #744), 2026-12-04 (Einträge #655, #659, #635), …
```
Sie enthält weiter `2026-12-13` und `#715` und `2026-12-21 (Eintrag #701)` genau einmal; es gibt weiter genau eine Zeile mit `Stand:` am Anfang. Der Anfang bleibt, weil Wächter ihn prüfen (`test/docs/storage_domain_docs_test.dart`, Anforderung AC 092: `startsWith`; `test/docs/storage_format_docs_test.dart`, Anforderung AC 029: enthält `2026-12-13` und `#715`).

**Neue Tabellenzeile in Gruppe A**, eine Zeile, unmittelbar hinter der Zeile `| #744` (derzeit Zeile 76) und vor `| #715`; vier Spalten, kein `|` im Text (fünf Trennstriche je Zeile):

```text
| #701 Stufe 1: `E2e.until` und `E2e.untilAsync` nennen eine werfende Wartebedingung; sieben Wartebedingungen in `gateway_invite_e2e_test.dart` null-sicher (Nachtrag zu E-36) | `test/e2e/e2e_support_test.dart` (vier Tests, ohne Docker und ohne `FN_E2E`, laufen in `flutter test` und in der CI): Test 1 und Test 2 (AC-001, AC-002) prüfen, dass eine werfende Bedingung sofort mit `StateError` und der Meldung `Wartebedingung wirft (<what>): <Fehler>` endet, ohne `what` mit `Wartebedingung wirft: <Fehler>`, mit dem ursprünglichen Stack, in unter 2 s und ohne weiteres Abfragen (auch wenn sie erst beim dritten Aufruf wirft, wenn sie einen `StateError` statt eines `TypeError` wirft und bei `untilAsync` auch, wenn eine Bedingung ohne `async` schon beim Aufruf synchron wirft); sie sind rot ohne die Änderung an `e2e_support.dart` (roher `TypeError` bzw. roher `StateError` ohne Namen) und grün mit ihr. Test 3 und Test 4 (AC-003, AC-004: die Zeitüberschreitung bleibt `Zeitüberschreitung: <what>`, eine wahr werdende Bedingung kehrt zurück) sind Charakterisierungstests des unveränderten Verhaltens und schon ohne die Änderung grün (STD-TEST-02 gilt für sie nicht). `test/e2e/gateway_invite_e2e_test.dart`, Test „#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)“: deaktiviert, nicht getestet, kein Beleg (`skip:`, Anweisung des Herausgebers, 2026-12-21; er läuft weder in `flutter test` noch in `tool/e2e.sh`). Er schreibt jede Bedingung null-sicher und wäre auch gegen `main` grün; er schützt die sieben umgestellten Bedingungen nicht (AC-006) | Ohne Test mit der AC-ID im Namen (Ausnahme von STD-TEST-01 für Kriterien ohne eigenen Test): AC-005, AC-006, AC-009, AC-010 und AC-011 per Review; AC-007 per Review des Quelltexts (der Test ist deaktiviert und läuft nicht); AC-008 per Lauf des Testers (`flutter test test/e2e/e2e_support_test.dart` ohne Umgebungsvariablen: vier bestanden, keiner übersprungen; Rot-Gegenprobe mit `e2e_support.dart` aus `main`: Test 1 und Test 2 rot, Test 3 und Test 4 grün). Die sieben umgestellten Bedingungen schützt nur der Review: Nimmt jemand das `?.` in einer Zeile zurück, bleibt kein Test rot. Ausnahmen von STD-TEST-04: echte Zeit in `e2e_support_test.dart` (die Wartefunktion ist selbst zeitgebunden; Schranken 250 ms bis 5 s) und das `skip:` am Test in `gateway_invite_e2e_test.dart` (Anweisung des Herausgebers). Pflichtteil `flutter analyze`, `flutter test`; `tool/e2e.sh` nicht ausgeführt (optional, kein Beleg; es ändert sich kein Matrix-Ablauf der App). Offen (Stufe 2, nach #710): `@Timeout` in den E2E-Dateien, Test 5, Zeile P-4 dieses Plans; das Issue bleibt offen (`Refs #701`, nicht `Closes`), die Abnahme „mehrfach grün, auch unter Last“ ist damit nicht erreicht. Werfende Bedingungen in anderen Dateien bleiben unverändert (Liste im Nachtrag zu E-36) | keiner |
```
Regeln dazu:
- AC-Nummern in der Zeile sind nur AC-001 bis AC-011 dieses Runs, in der Nummerierung der Anforderungen; fremde Kriterien kommen in der Zeile nicht vor (sie hießen „AC 092“ oder „AC 029“, ohne Bindestrich). AC-008 steht als Lauf des Testers, nicht „per Review“, weil `e2e_support_test.dart` läuft.
- Die Aussagen „rot ohne die Änderung“ und „vier bestanden, keiner übersprungen“ sind Behauptungen über Läufe des Testers. Weicht ein Lauf ab, wird der Text angepasst, nicht der Lauf.
- Die Zeile P-4 und alle anderen Zeilen bleiben unverändert; kein Satz zu einer Grenze von mehreren Minuten.

### 5. `docs/ENTSCHEIDUNGEN.md`, E-36 (T8; Phase Implementierung), Wortlaut verbindlich
Die Datei enthält den Nachtrag nicht (unverändert, Stand `main`; siehe „Vorgefundener Stand“). Der Implementierer legt ihn in seiner Phase nach dem Wortlaut unten neu an und stagt die Datei mit `git add <Pfad>`.

Auf den bestehenden Punkt (`tool/e2e.sh` startet …, Zeile 218) folgt unmittelbar, ohne Leerzeile dazwischen und vor der Leerzeile und `## E-37`, genau dieser eine Listenpunkt in einer Zeile:

```text
- **Nachtrag (2026-12-21, Issue #701):** Wartebedingungen der E2E-Tests (`test/e2e/e2e_support.dart`). (1) `E2e.until` und `E2e.untilAsync` warten standardmäßig höchstens `E2e.waitTimeout` (30 s) je Wartebedingung und je Aufruf, nicht je Test; einzelne Aufrufe setzen ein längeres `timeout:` (60 s in `gateway_contacts_e2e_test.dart` und `gateway_avatar_photo_e2e_test.dart`); danach `StateError('Zeitüberschreitung: <what>')`; die Frist wird zwischen den Abfragen geprüft, eine Bedingung, die selbst hängt, wird nicht abgebrochen. (2) Eine Bedingung, die selbst wirft (typisch `x!` auf einen noch nicht synchronisierten Zustand), bricht sofort mit `StateError('Wartebedingung wirft (<what>): <Fehler>')` und dem ursprünglichen Stack ab; sie wird weder wiederholt noch verschluckt (vorher kam der rohe Fehler ohne den Namen der Wartebedingung an). (3) Neue und geänderte Wartebedingungen werden null-sicher (`?.`) geschrieben und auf die Seite gerichtet, die danach gelesen wird: Wer `a.family` liest, wartet auf `a`, nicht auf `b` (Anlass: #682, #701); in `gateway_invite_e2e_test.dart` sind die sieben Bedingungen der Form `x.family!.member(y)!.request` umgestellt; ein E2E-Test, der den Sync von A anhält, damit A später als B weiß, ist als Entwurf eingecheckt, aber deaktiviert (siehe Punkt 6). (4) Bekannte werfende Bedingungen, die Stufe 1 nicht umschreibt (sie melden im Fehlerfall jetzt `Wartebedingung wirft …`), mindestens, nach Datei und Muster: `mod.family!.member(…)!.displayName` in `gateway_registration_e2e_test.dart`; `firstWhere` auf `threads` in `gateway_contacts_e2e_test.dart` (Hilfsfunktion `idle` und „Weggang sichtbar, Senden frei“); `getEntry(…)!` in `gateway_cashbook_e2e_test.dart` („geschwärzte Datei gilt als fehlend“); `a.family!.member(…)!.request` in `pen-Test/tests/pt_invite_race_e2e_test.dart` („Link M gültig“); `_byBody` in `read_receipts_e2e_test.dart` (#682). (5) Die Testuhr des Test-Runners gilt davon unabhängig: Standard 30 s je Test (`defaultTimeout`); sie läuft seit dem letzten `heartbeat()`, nicht seit dem Teststart, und wird nicht durch `E2e.until` zurückgesetzt, sondern durch abgeschlossene Wartepunkte (`expectLater`, Teardowns); ein 30-s-Hänger ohne Heartbeat trifft deshalb zuerst die Testuhr, und die Meldung nennt dann nicht die Wartebedingung. Beleg: `package:test_api` 0.7.14 (Eintrag in `pubspec.lock`), `lib/src/backend/invoker.dart`: `:333–338` (`heartbeat()` beginnt in `:333`; darin steht in `:338` `defaultTimeout = Duration(seconds: 30)`); `heartbeat()` wird aufgerufen in `:278` (`removeOutstandingCallback`), `:289` (`runTearDowns`) und `:310` (`_waitForOutstandingCallbacks`). (6) Der E2E-Test „#701: A sieht die zweite Anfrage später als B; die Wartebedingung auf A übersteht das (AC-007)“ in `gateway_invite_e2e_test.dart` ist auf Anweisung des Herausgebers deaktiviert (`skip:`, Stand 2026-12-21); er läuft weder in `tool/e2e.sh` noch sonst, gilt als nicht getestet und liefert keinen Beleg, bis das `skip:` entfällt; das Verhalten von `E2e.until` und `E2e.untilAsync` belegen weiter die vier Tests in `test/e2e/e2e_support_test.dart`.
```
Regeln dazu:
- Die Klammerzahlen (1) bis (6) kommen je genau einmal vor, in dieser Reihenfolge; Querverweise ohne Klammern („siehe Punkt 6“). Sonst steht in dieser Zeile keine Klammer um eine einzelne Ziffer.
- Punkt (5) trägt keinen Verweis auf Q-02 und keine „Entscheidung“. Der Nachtrag enthält weder `Minuten` noch `minutes` noch `@Timeout`, keine Zeile `MARKE:` und keine der Freigabemarken aus `test/support/release_markers.dart`.
- Am Stand 1629fe1b gelesen und bestätigt: die fünf Aufrufe mit `timeout: const Duration(seconds: 60)` (drei in `gateway_contacts_e2e_test.dart`, zwei in `gateway_avatar_photo_e2e_test.dart`), `idle` (Zeile 155) und „Weggang sichtbar, Senden frei“ (Zeile 190) in `gateway_contacts_e2e_test.dart`, `mod.family!.member(…)!.displayName` (Zeile 109) in `gateway_registration_e2e_test.dart`, `getEntry(…)!` mit „geschwärzte Datei gilt als fehlend“ (Zeilen 175, 176) in `gateway_cashbook_e2e_test.dart`, „Link M gültig“ (Zeile 108) in `pen-Test/tests/pt_invite_race_e2e_test.dart`, `_byBody` (Zeile 52) in `read_receipts_e2e_test.dart`.
- **Herkunft der Zeilen in (5):** Die Angaben zu `package:test_api` 0.7.14 (`invoker.dart` `:333–338`, `:338`, `:278`, `:289`, `:310`) hat der Herausgeber am Pub-Cache geprüft (Mitteilung vom 20.12.2026, festgehalten in den Anforderungen unter Q-02). Kein Agent hat sie gelesen; auch dieser Entwurf nicht (kein Lesezugriff auf den Pub-Cache). Die Version 0.7.14 steht in `pubspec.lock` (Eintrag `test_api`, Zeilen 948 bis 955; gelesen). Gegenprobe des Testers am Pub-Cache, wo zugänglich, ist optional; weicht der Quelltext ab, werden die Zeilenangaben angepasst, nicht der Sinn von (5) (AC-010).

### 6. Grenzen und nicht betroffene Teile
- Geändert oder neu sind nur: `test/e2e/e2e_support.dart`, `test/e2e/gateway_invite_e2e_test.dart`, `test/e2e/e2e_support_test.dart`, `User E2E Test/Codetestplan_Offene_Issues.md`, `docs/ENTSCHEIDUNGEN.md` (zuzüglich der Artefakte dieses Runs unter `.quality/runs/`). Nichts unter `lib/`, `tool/` (auch nicht `tool/e2e.sh`), `.github/`, `pen-Test/`, `pubspec.*`, `dart_test.yaml`, `.claude/`, `.githooks/`, keine andere E2E-Datei, kein Scratch-Ordner unter `test/`. Der Arbeitsbaum enthält fremde, nicht versionierte Dateien (Artefakte anderer Runs): Es wird nur gestaged, was zu den fünf Dateien gehört (`git add <Pfad>`, nie `git add -A`).
- **Basis für AC-011 (Umfang, Dateiliste):** Der Commit 862f20ed (`.quality/config.json`, `.quality/agents.manifest.json`) liegt als Vorlauf des Herausgebers auf dem Branch. Er ist ein separater Vorlauf und nicht Teil der fünf Dateien dieses Runs. AC-011 wird gegen 862f20ed als Basis gemessen: `git diff 862f20ed` (Arbeitsbaum gegen die Basis; `e2e_support_test.dart` ist gestaged und damit verfolgt) bzw. `git diff --cached` (gestagter Stand gegen HEAD, solange HEAD = 862f20ed). Ein Diff gegen `main` zeigt die zwei `.quality/`-Dateien zusätzlich; das ist der Vorlauf, kein Befund zur Dateiliste. Das Kriterium selbst bleibt unverändert; die Festlegung betrifft nur die Basis der Messung.
- Zuordnung zu den Phasen: Die Testdateien (`e2e_support_test.dart`, `gateway_invite_e2e_test.dart`) gehören der Phase Tests, `e2e_support.dart` und die beiden Dokumente der Phase Implementierung. Keine Phase ändert eine Datei der anderen; der Implementierer ändert keine Testdatei (Ausnahme: ändert das Design-Gate etwas an ihnen, gilt der Testvertrag und der Test-Autor passt sie an).
- **Rot-Gegenprobe zu AC-008:** In der Phase Tests ist keine Kopie nötig, `e2e_support.dart` ist dort schon der Stand von `main` (Test-first-Beleg des Test-Autors, siehe „Ausnahmen von Standards“, STD-TEST-02). Nach T1 läuft die Rot-Gegenprobe des Testers in einer Kopie außerhalb des Arbeitsbaums oder mit vorübergehend ersetzter Datei (`e2e_support.dart` aus `main`); danach ist der Arbeitsbaum unverändert (Beleg mit `git status` und `git diff --stat`).
- **Wächter #709** (`test/tool/removed_paths_test.dart`): Neuer Text in den drei Dart-Dateien enthält keine der fünf verbotenen Zeichenfolgen (`store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`). Der Entwurf und die Wortlaute oben enthalten keine; der Wächter wird nicht verändert.
- **Wächter #715** (`test/docs/storage_domain_docs_test.dart`, Anforderung AC 092; `test/docs/storage_format_docs_test.dart`, Anforderung AC 029): Zeile „Stand“ beginnt weiter mit `Stand: 2026-12-15 (Eintrag #715, PR 2a)`, enthält `2026-12-13` und `#715`; genau eine Zeile `| #715`, genau eine Zeile `Stand:`.
- Weitere Dokumenttests, die `ENTSCHEIDUNGEN.md` lesen (`test/architecture_contacts_test.dart`, `test/docs/testplan_1_56_test.dart`, `test/tool/removed_paths_state_test.dart`): bleiben grün, weil der Nachtrag in E-36 steht, keine Freigabemarke und keine Zeile `MARKE:` enthält und keinen anderen Abschnitt berührt.
- `e2e_support_test.dart` heißt nicht `*_e2e_test.dart`: Eine spätere Prüfung „jede Datei `*_e2e_test.dart` trägt eine Annotation“ (Stufe 2, Test 5) erfasst sie nicht.

## Datenfluss und Vertrauensgrenzen
- Reiner Testcode; keine Vertrauensgrenze der App, keine Nutzereingabe, keine Autorisierung berührt. Kein `lib/`.
- Eingaben des Helfers: die Bedingung (Funktion des aufrufenden Tests), `timeout` und `what` (Konstanten im Testcode). Eine Schema-Validierung ist nicht nötig; es gibt keine externe Eingabe (STD-SEC-01 nicht einschlägig).
- Ausgabe: Der Text des ursprünglichen Fehlers steht in der neuen Meldung (`$error`). Er erscheint nur in der Ausgabe des Test-Runners; vorher wäre derselbe Fehler roh dort erschienen. Es entsteht keine neue Offenlegung. Die Konten der E2E-Tests sind künstlich und lokal (Synapse in Docker). Keine Geheimnisse, Zugangsdaten oder echten Konten in den neuen Dateien oder Dokumenten (STD-SEC-04; CLAUDE.md, „Grenzen“). Kein HTML oder andere Ausgabekodierung.
- T3 greift auf den SDK-Client von A zu (`a.sdkClient!`, wie `gateway_invite_e2e_test.dart` Zeile 153) und hält nur dessen Sync an; er verwendet die Konten der bestehenden E2E-Muster (`E2e.registerUser`), keine neuen Zugangsdaten.
- Fehler sind fail-closed im Sinn der Tests: Eine werfende Bedingung lässt den Test scheitern (STD-SEC-10).

## Algorithmen, Datenmengen und Ressourcen
- **Hot Path `E2e.until`/`untilAsync`:** unverändert eine Schleife mit Abfrageintervall 150 ms und Frist 30 s, also höchstens etwa 201 Abfragen je Aufruf. Je Abfrage kommt ein `try`/`catch` hinzu (bei `untilAsync` ein zusätzlicher `Future` der Helferfunktion). Gegenüber 150 ms Wartezeit je Abfrage ist das vernachlässigbar. Kein zusätzlicher Wartepunkt, keine Allokation je Abfrage außer dem `Future` im asynchronen Pfad. 516 Aufrufer; Komplexität je Aufruf O(Abfragen), unverändert (STD-PERF-02 bis -04 nicht einschlägig: keine Sammlungen, keine Datenbank). Es gibt keinen Benchmark (Begründung unter „Ausnahmen von Standards“, STD-TEST-07).
- **Zeitgrenzen:** Frist 30 s und Intervall 150 ms bleiben (Wert von `waitTimeout` unverändert). Eine hängende Bedingung wird nicht abgebrochen; das ist unverändert und in Dartdoc und Nachtrag Punkt 1 festgehalten (STD-PERF-06: Timeout vorhanden, kein Retry).
- **`e2e_support_test.dart`:** erwartete Dauer nach Lesart: Test 1 und Test 2 je rund 0,3 bis 0,4 s (zwei Wartezeiten von 150 ms im Fall „dritter Aufruf“), Test 3 rund 1 s (3 × 300 ms bis 450 ms sowie 2 × rund 150 ms), Test 4 rund 0,6 s; die ganze Datei etwa 2 bis 3 s, also unter den 5 s der Anforderung und jeder Test unter 2 s ohne Last. Alle Aufrufe tragen eine Frist unter 30 s, damit die Testuhr des Test-Runners nie vor dem Helfer greift. Keine Nebenläufigkeit im Test; der Test-Runner startet andere Dateien parallel, die Schranken sind großzügig (Abbruch unter 2 s gegen erwartete Millisekunden, Fristen bis 5 s). Diese Zeitgrenzen sichern das Budget; die Messung gehört dem Tester.
- **T3:** läuft nicht und wird nicht gemessen. Nach Entfernen des `skip:` läuft er ohne eigenes `timeout:` unter der 30-s-Testuhr (Q-01); die Vorlage brauchte unter Last 18 bis 19 s (Aussage der Lösung); die Messung gehört zum späteren Schritt.
- Speicher und Ressourcen: nichts Neues. Das Teardown in T3 gibt den Sync von A wieder frei (STD-PERF-07), ohne ihn doppelt zu starten.

## Fehlerbehandlung
| Fall | Verhalten nach außen |
|---|---|
| Bedingung wirft (synchron, im `Future`, vor dem `Future`; `Error` oder `Exception`, jeder Typ) | sofort `StateError('Wartebedingung wirft (<what>): <Fehler>')`, ohne `what`: `StateError('Wartebedingung wirft: <Fehler>')`; ursprünglicher Stack; kein Weiterwarten, kein Wiederholen, kein Verschlucken. Kein leerer `catch` (STD-CODE-06): Der Fehler wird mit Text und Stack weitergereicht. |
| Bedingung wird in der Frist nicht wahr | unverändert `StateError('Zeitüberschreitung: <what>')`, ohne `what` `StateError('Zeitüberschreitung')`; wird außerhalb der Helfer geworfen und ist nie „Wartebedingung wirft“ |
| Bedingung hängt selbst | unverändert: nicht abgebrochen, die Frist wird erst zwischen den Abfragen geprüft |
| `toString()` des ursprünglichen Fehlers wirft selbst | nicht eigens behandelt (pathologisch); auch dann endet der Aufruf mit einem Fehler (fail-closed), nur ohne den Namen |
| T3 bricht zwischen Anhalten und Wiedereinschalten ab | das Teardown schaltet den Sync von A wieder ein (Merker), im Normalfall tut es nichts |

Logging: keines. Der Helfer schreibt nicht in Logs (`avoid_print` ist aktiv); Fehlertext nur über die Ausnahme. Keine personenbezogenen Daten oder Geheimnisse (STD-SEC-04, -11).

## Abhängigkeiten
Keine. Kein neues Paket, keine Änderung an `pubspec.yaml` oder `pubspec.lock`. `fake_async` bleibt transitiv (über `flutter_test`) und wird nicht verwendet (L-09). `package:test_api` 0.7.14 wird nur als Beleg im Nachtrag genannt, nicht importiert.

## Abbildung AC → Umsetzung
Die Phase steht in Klammern bei der Komponente: „Tests“ = Phase Tests (Test-Autor, vor der Freigabe), „Impl.“ = Phase Implementierung (nach der Freigabe).

| AC | Komponente/Funktion | Testart |
|---|---|---|
| AC-001 | `E2e.until` mit `_checked` und `_conditionError` (T1; Impl.); Test `#701 AC-001` in `e2e_support_test.dart` (Tests) | Unit, ohne Docker; rot ohne T1 (in der Phase Tests im Arbeitsbaum belegt), grün mit T1 |
| AC-002 | `E2e.untilAsync` mit `_checkedAsync` (T1; Impl.); Test `#701 AC-002` (Tests) | Unit, ohne Docker; rot ohne T1 (in der Phase Tests im Arbeitsbaum belegt), grün mit T1 |
| AC-003 | unveränderte Zeitüberschreitung in beiden Methoden; Test `#701 AC-003` (Tests) | Unit (Charakterisierung), schon ohne T1 grün |
| AC-004 | unveränderte Rückkehr bei wahr werdender Bedingung; Test `#701 AC-004` (Tests) | Unit (Charakterisierung), schon ohne T1 grün |
| AC-005 | `E2e.waitTimeout`, Defaults, Dartdoc in `e2e_support.dart` (T1; Impl.) | Review und Suche (`Duration(seconds: 30)` genau einmal; `Minuten`, `minutes`, `@Timeout`, `skip:` ohne Treffer); `flutter analyze` ohne Befund (alle Aufrufer übersetzen) |
| AC-006 | sieben Zeilen in `gateway_invite_e2e_test.dart` (T2; Tests, gestaged vorhanden) | Review; `git diff` der Datei zeigt außer T3 nur die sieben Zeilen; Suche `E2e.until(.*family!` ohne Treffer in der Datei |
| AC-007 | Test „#701: A sieht die zweite Anfrage später als B …“ (T3; Tests, gestaged vorhanden), deaktiviert | Review des Quelltexts und Suche im Diff (Name, Text am `skip:`, genau ein neues `skip:` im Dart-Quelltext unter `test/`); `flutter analyze`; `flutter test test/e2e/gateway_invite_e2e_test.dart` ohne `FN_E2E` ohne Fehler, die Ausgabezeile für T3 (eigener Text der Angabe zum Überspringen) als ergänzender Beleg zum Quelltext; **kein Lauf des Tests, kein Rot- oder Grün-Beleg, T3 bleibt „nicht getestet, kein Beleg“ für sein Verhalten** |
| AC-008 | `e2e_support_test.dart` (T6; Tests, gestaged vorhanden) | Lauf des Testers: `flutter test test/e2e/e2e_support_test.dart` ohne Umgebungsvariablen (vier bestanden, keiner übersprungen; nach T1); Rot-Gegenprobe mit `e2e_support.dart` aus `main` (Test 1 und 2 rot, 3 und 4 grün); `flutter test` gesamt |
| AC-009 | Codetestplan: Zeile „Stand“ und Zeile `| #701` (T7; Impl., vom Implementierer neu angelegt und gestaged) | Review gegen den Wortlaut in Komponenten Punkt 4; Suchen: genau eine Zeile `^| #701`, genau eine `^| #715`, genau eine `^Stand:`; `2026-12-21 (Eintrag #701)` genau einmal in der Zeile „Stand“; Zeile `| #701` mit fünf `|`; `flutter test` (Wächter zu #715) |
| AC-010 | `docs/ENTSCHEIDUNGEN.md`, Nachtrag in E-36 (T8; Impl., vom Implementierer neu angelegt und gestaged) | Review gegen den Wortlaut in Komponenten Punkt 5; Suchen: Klammerzahlen (1) bis (6) je genau einmal, kein `Minuten`, `minutes`, `@Timeout`, `Q-02`, kein `MARKE:`; `flutter test` (Dokumenttests) |
| AC-011 | Umfang, Wächter, keine Abschwächung (beide Phasen); Basis 862f20ed (Komponenten 6) | Review des Diffs gegen die Basis 862f20ed (`git diff 862f20ed`, bzw. gestagter Stand gegen HEAD mit `git diff --cached`): Dateiliste, keine Zeile entfernt oder abgeschwächt, `skip:`-Zählung; der Vorlauf-Commit 862f20ed ist nicht Teil der fünf Dateien; `flutter test test/tool/removed_paths_test.dart test/tool/removed_paths_state_test.dart test/docs/storage_format_docs_test.dart test/docs/storage_domain_docs_test.dart`, danach `flutter test` gesamt |

Prüfbefehle für die Zählung der `skip:`-Angaben (Dart-Quelltext unter `test/`, Punkt 1 und AC-007, AC-011): In `test/e2e/e2e_support.dart` und `test/e2e/e2e_support_test.dart` gibt es keinen Treffer für `skip:`; in `test/e2e/gateway_invite_e2e_test.dart` stehen zwei (Gruppe, wie bisher, und T3); im Diff gegen die Basis 862f20ed hat unter den hinzugefügten Zeilen aus `test/**/*.dart` genau eine Zeile den Treffer `skip:`, nämlich die Zeile mit dem Text `Deaktiviert auf Anweisung des Herausgebers` (der Vorlauf-Commit berührt keine Datei unter `test/`, der Diff gegen `main` zählt dasselbe). Die Dokumente (AC-009, AC-010) und die Artefakte unter `.quality/runs/` enthalten das Wort absichtlich und zählen nicht. `e2e_support_test.dart` ist neu und gestaged; sie gehört damit in den Diff (`git diff --cached` bzw. `git diff 862f20ed`, sonst mit `git add -N`).

Reihenfolge der Umsetzung (nach Phasen):

**Phase Tests (vor der Freigabe, Test-Autor).**
1. `e2e_support_test.dart` bleibt wie abgenommen (vier Tests, W1d und W2e enthalten); keine Änderung.
2. T2: die sieben Zeilen nach der Tabelle in Komponenten Punkt 2 (gestaged vorhanden; keine Änderung nötig, solange das Design-Gate nichts verlangt).
3. T3: der deaktivierte Test nach dem Codeblock in Komponenten Punkt 2, an der dort genannten Einfügestelle (gestaged vorhanden; keine Änderung nötig, solange das Design-Gate nichts verlangt).
4. Test-first-Beleg im Arbeitsbaum, `e2e_support.dart` unverändert (Stand `main`): `flutter test test/e2e/e2e_support_test.dart` ohne Umgebungsvariablen. Erwartet: Test 1 und Test 2 rot (Meldung ohne das Präfix `Wartebedingung wirft`: roher `TypeError` bzw. `StateError`), Test 3 und Test 4 grün, keiner übersprungen. Die Datei bleibt rot, solange T1 fehlt; T2 und T3 ändern daran nichts.
5. `flutter analyze` ohne Befund und `flutter test test/e2e/gateway_invite_e2e_test.dart` ohne `FN_E2E` ohne fehlgeschlagenen Test (T2 und T3 übersetzen gegen `e2e_support.dart` aus `main`; T3 ist deaktiviert).

**Phase Implementierung (nach der Freigabe, Implementierer).**
6. T1 in `test/e2e/e2e_support.dart` nach Komponenten Punkt 1.
7. Codetestplan und `ENTSCHEIDUNGEN.md` (liegen nicht im Baum) nach dem Wortlaut in Komponenten Punkt 4 und 5 neu anlegen (Eintrag in der Zeile „Stand“, Zeile `| #701`, Nachtrag in E-36) und beide mit `git add <Pfad>` stagen.
8. Grün-Beleg: `flutter test test/e2e/e2e_support_test.dart` (vier bestanden), `flutter analyze` ohne Befund.

**Abnahme (Tester).**
9. Rot-Gegenprobe zu AC-008 mit `e2e_support.dart` aus `main` in einer Kopie; die Wächter-Tests; `flutter test` gesamt. Der Lauf von `flutter test` dauert etwa 13 bis 15 Minuten und wird als Hintergrundaufruf abgekoppelt. Ist auf `main` @ 1629fe1b schon ein Test rot, der nicht von diesem Run stammt, nennt der Tester beide Läufe; „dieselben Tests rot wie auf `main`, keiner mehr“ gilt als Befund, nicht als bestanden (Anforderungen). AC-011 misst der Tester gegen die Basis 862f20ed (Komponenten 6).

## Dokumentationsplan
- **Dartdoc (STD-DOC-01):** `E2e.waitTimeout`, `E2e.until`, `E2e.untilAsync` mit Zweck, Frist je Aufruf und beiden Fehlerfällen; bei `until` und `untilAsync` zusätzlich je ein Satz zu [cond], [timeout] und [what] und ein Satz zur Rückkehr bei wahrer Bedingung (Komponenten 1); die drei privaten Helfer erhalten einen kurzen Dartdoc-Satz zum Warum (Stack erhalten, `await` im `try`). Kommentare in den Tests erklären das Warum (STD-DOC-05): echte Zeit in `e2e_support_test.dart`, Stack-Kriterium und Null-Wert über eine Funktion, warum A's Sync angehalten wird, warum T3 deaktiviert ist und wie man ihn reaktiviert. Kein Kommentar enthält `skip:` (Punkt 1).
- **ENTSCHEIDUNGEN.md:** Nachtrag zu E-36 nach dem Wortlaut oben, vom Implementierer neu angelegt; er übernimmt die Rolle des ADR (STD-DOC-04), es gibt kein `docs/adr/`.
- **Codetestplan:** Zeile und Eintrag „Stand“ nach dem Wortlaut oben, vom Implementierer neu angelegt.
- **README, CHANGELOG, l10n:** entfallen (Test-Hilfscode, keine Nutzertexte; kein CHANGELOG im Projekt; STD-DOC-02 und -03 nicht einschlägig). Commit nach Conventional Commits (z. B. `test(e2e): …`), PR-Text `Refs #701`, nicht `Closes`; der PR-Text beschreibt T3 nur als „deaktiviert, nicht getestet, kein Beleg“, nie als bestanden, rot oder grün belegt und nie als Schutz der sieben Bedingungen.
- **Herkunft der test_api-Zeilen (Punkt 4):** In den Dokumenten steht sie als Beleg (`package:test_api` 0.7.14 mit Zeilen); dass der Herausgeber sie am Pub-Cache geprüft hat und kein Agent sie gelesen hat, steht hier und in den Anforderungen (Q-02), nicht im Nachtrag.

## Risiken
| Risiko | Gegenmaßnahme |
|---|---|
| Zeitabhängige Tests (STD-TEST-04) flackern unter CI-Last. | Schranken sind ein Vielfaches der erwarteten Werte (Abbruch unter 2 s gegen Millisekunden, Fristen bis 5 s). Flackert es dennoch, werden Obergrenzen angehoben; keine Untergrenzen senken, kein `retry:`. |
| Das Stack-Kriterium hängt am Funktionsnamen im Stack. | Nur benannte Top-Level-Funktionen, keine Funktionsliterale; die Tests laufen auf der VM (die Datei importiert `dart:io` über `e2e_support.dart`, kein Web). Läuft der Tester die optionale Mutationsprobe `throw StateError(...)`, muss sie rot werden. |
| T3 ist nicht getestet; Fehler im Entwurf (Reihenfolge, SDK-Verhalten von `backgroundSync`) bleiben bis zur Reaktivierung unentdeckt. | `flutter analyze` belegt nur das Übersetzen; die Ausgabezeile des Laufs ohne `FN_E2E` belegt nur das `skip:`, nicht das Verhalten; Review des Aufbaus; Codetestplan, Nachtrag Punkt 6 und PR-Text führen T3 als „nicht getestet, kein Beleg“; kein Kriterium hängt an einem Lauf. Beim Reaktivieren sind Lauf, Rot-Gegenprobe und Laufzeit unter der Testuhr nachzuholen (die Vorlage brauchte unter Last 18 bis 19 s; T3 ist bis #710 selbst ein Kandidat für die 30-s-Hänger M0 und M1). |
| Die sieben Bedingungen aus T2 sind nur durch Review geschützt (T3 schützt sie nicht). | Offen im Codetestplan und im Nachtrag genannt; der Review prüft jede der sieben Zeilen gegen die Tabelle in Komponenten Punkt 2. |
| Dokumentwächter schlagen an (Stand-Zeile, Zeilenzahl `| #715`, Zählung `Stand:`). | Wortlaut oben; Einfügung nur des einen Eintrags; die Wächter laufen im Pflichtteil `flutter test`. |
| Die Zeilen zu `package:test_api` stimmen am Pub-Cache nicht. | Sie sind Mitteilung des Herausgebers; Gegenprobe optional; bei Abweichung werden Zeilen angepasst, nicht der Sinn von (5). |
| Ein Aufrufer verlässt sich doch auf den Typ des geworfenen Fehlers. | Nach der Suche in den Anforderungen keiner; `flutter analyze` und `flutter test` fassen es nicht an; ein bisher bestandener Test kann nicht rot werden, weil nur Typ und Text einer ohnehin abbrechenden Ausnahme wechseln. |
| Fremde nicht versionierte Dateien im Arbeitsbaum geraten in den Commit. | Nur die fünf Dateien mit `git add <Pfad>` stagen; der Vorlauf-Commit 862f20ed des Herausgebers gehört nicht dazu und wird von diesem Run nicht angefasst. |
| Die Messung von AC-011 gegen `main` meldet den Vorlauf-Commit 862f20ed (zwei `.quality/`-Dateien) als Abweichung von der Dateiliste. | Die Basis der Messung ist festgelegt: 862f20ed (L-12, Komponenten 6); der Tester prüft `git diff 862f20ed` bzw. `git diff --cached`. Das Kriterium bleibt unverändert. |
| Die Testdatei des Test-Autors weicht von dem ab, was das Gate verlangt. | Der Testvertrag in Komponenten Punkt 3 ist maßgeblich; Änderungen daran laufen über das Gate. |
| Bis zur Freigabe fehlt T1: `e2e_support_test.dart` ist im Baum rot (Test 1 und 2). | Gewollt (Test-first, STD-TEST-02); Test 3 und 4 sind Charakterisierungstests und grün. Kein Commit vor dem Code-Gate; der rote Stand ist mit Befehl und Ergebniszeile belegt, der grüne folgt nach T1. |
| Die Dokumente nennen Läufe („rot ohne die Änderung“, „vier bestanden“), die beim Anlegen noch nicht stattgefunden haben. | Der Implementierer legt sie erst in seiner Phase an, nach der Freigabe und nach T1; sie zählen nicht als Beleg, die Sätze sind Behauptungen über Läufe des Testers (Regeln in Komponenten Punkt 4). Weicht ein Lauf ab, wird der Text angepasst. |
| T2 und T3 ändern sich nach dem Design-Gate noch (Nachbesserung durch den Test-Autor); dieser Entwurf beschreibt den gestagten Stand zu Beginn von Iteration 2. | Maßgeblich sind die Tabelle und der Codeblock in Komponenten Punkt 2; das Design-Gate prüft die Datei gegen sie, nicht gegen den Schnappschuss. |

### Offene Punkte und Hinweise an den Orchestrator
1. **Zählung „übersprungen“ in den Nachweisen der Anforderungen.** Dort heißt es, die E2E-Tests seien durch das Gruppen-`skip:` übersprungen, „dazu T3 durch sein eigenes `skip:`“, und die Zahl sei um genau 1 größer als auf `main`. Die Zahl steigt um 1, weil T3 ein neues Gruppenmitglied ist; sie belegt das eigene `skip:` nicht (Punkt 2, AC-007). Der Testplan des Testers soll das so lesen und für das `skip:` den Quelltext als Beleg führen, ergänzend die Ausgabezeile des Laufs ohne `FN_E2E` (eigener Text der Angabe zum Überspringen bei T3). Die Kriterien selbst brauchen keine Änderung.
2. **Testdatei und Phasenaufteilung (geklärt).** `test/e2e/e2e_support_test.dart` stammt vom Test-Autor dieses Runs und enthält die Teilfälle W1d und W2e (Zeilen 151 und 199 gelesen); es gibt keinen Fremdbestand zu klären. Sie bleibt wie vom Design-Gate abgenommen. Test-first-Beleg ist der Lauf im Arbeitsbaum ohne T1 am Ende der Phase Tests (Test 1 und 2 rot, Test 3 und 4 grün); die Rot-Gegenprobe des Testers (AC-008) mit `e2e_support.dart` aus `main` folgt nach T1 unverändert.
3. **Herkunftsangabe in Punkt (5) des Nachtrags** (Zeilen vom Herausgeber am Pub-Cache geprüft): Der Entwurf lässt sie im Nachtrag weg und führt sie hier. Wünscht der Herausgeber sie im Nachtrag, ist es ein Halbsatz hinter „Beleg“; er wäre keine Änderung der Kriterien.
4. **Kein Lauf in dieser Phase.** Alle Aussagen zu `flutter analyze` (u. a. das `Never` im `catch`, `lessThan` mit `Duration` in der vorhandenen Testdatei), zur Dauer der Tests, zur Ausgabezeile des Laufs ohne `FN_E2E` und zum Verhalten der Wächter sind Lesart oder Aussage der Lösung; belegt werden sie erst vom Tester mit Befehl und Ergebniszeile.
5. **„Die Tests bleiben rot“ gilt für Test 1 und Test 2, nicht für alle vier.** Der Auftrag sagt, T2 und T3 machten die Tests in `e2e_support_test.dart` nicht grün und sie blieben rot, solange T1 fehlt. Der Entwurf behält die Kriterien AC-003 und AC-004 bei: Test 3 und Test 4 prüfen das unveränderte Verhalten und sind schon ohne T1 grün (Charakterisierung, STD-TEST-02 gilt für sie nicht). Die Testdatei ist damit als Ganzes rot, nicht jeder ihrer vier Tests. Erwartet eine Prüfung in der Phase Tests „alle vier rot“, widerspricht das AC-003, AC-004 und der Ausnahme oben; dann ist die Rückfrage an den Herausgeber nötig, nicht eine Änderung der Tests.
6. **Vorlauf-Commit 862f20ed des Herausgebers.** `.quality/config.json` (testGlobs) und `.quality/agents.manifest.json` sind Teil dieses Commits, nicht ein ungestagter Arbeitsbaum-Stand; im Arbeitsbaum ist daran nichts geändert. AC-011 nennt genau fünf Dateien (zuzüglich der Artefakte unter `.quality/runs/`); der Commit gehört nicht dazu, und dieser Run ändert und stagt daran nichts. AC-011 wird gegen 862f20ed als Basis gemessen (L-12). Ob und wie der Vorlauf in den PR gehört (er liegt auf dem Branch und erscheint im PR-Diff gegen `main`), entscheidet der Herausgeber.

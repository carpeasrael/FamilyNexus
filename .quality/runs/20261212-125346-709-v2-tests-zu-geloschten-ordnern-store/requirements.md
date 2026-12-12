# Anforderung: #709 (v2) Tests zu gelöschten Ordnern `store/` und `docs/export-compliance/` entfernen, Wächter, Zustandstests und `.gitignore`

## Kontext

**Ziel:** `main` wieder grün machen. `flutter test` scheitert, weil 18 Testdateien aus Ordnern lesen, die nicht mehr im Repository liegen. Gleichzeitig soll ein Wächter verhindern, dass Testquellen wieder auf diese Ordner verweisen oder die Ordner versehentlich eingecheckt werden.

**Grundlage:** GitHub-Issue #709. Maßgeblich ist Lösung Fassung 5 (11.12.2026). Sie ergänzt Fassung 4 (10.12.2026), die vollständig gilt, soweit Fassung 5 sie nicht ersetzt (Abschnitt „Ebenfalls geändert“). Die „Hinweise der Prüfer für die Umsetzung“ zu Fassung 3 und zu Fassung 5 gelten beide. Dazu kommen die verbindlichen Vorgaben des Herausgebers für diesen Lauf (siehe Umfang).

**Fassung v2:** Diese Anforderungen ersetzen v1 aus dem abgebrochenen Run `20261212-110441-709-tests-zu-geloschten-ordnern-store-un` (40 AC, freigegeben). Das Design-Gate, Iteration 1, endete mit FAIL (docs B: F-1 und F-2 MAJOR, F-3 und F-4 MINOR; standards B: F-1 und F-2 MINOR). Grundlage von v2 ist die Entscheidung des Herausgebers vom 12.12.2026 (Option A):
- Der Wächter hat 2 Kerntests und 2 Selbstprüfungen.
- AC-012, AC-024 und AC-028 bekommen echte Tests.
- Für die reinen Beleg-AC gilt eine freigegebene Ausnahme von STD-TEST-01.
- Die Befunde des Design-Gates sind eingearbeitet.

AC-Nummern bleiben. Es gibt keine neuen AC.

**Ursache (belegt):**
- `4e5ee067` löscht `docs/export-compliance/` (5 Dateien), `650d7aa8` löscht `store/` (120 Dateien). `git ls-files store docs/export-compliance` ist leer.
- Auf dem Repository-Stand `3016bd43` (Branch `fix/709-tests-geloeschte-ordner`) nennen 20 Dart-Dateien unter `test/` und `integration_test/` eines der fünf Präfixe `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`. Das sind 18 lesende Testdateien und zwei Kommentarstellen (`test/architecture_contacts_test.dart`, Kopfkommentar „`store/privacy` und den App-Texten stützt sich darauf“; `integration_test/store_screenshots_test.dart`, Kommentar „Siehe store/screenshots/README.md …“).
- CI-Lauf 48256372501 (Stand `650d7aa8`): 4950 bestanden, 70 fehlgeschlagen. Alle 70 scheitern an einer fehlenden Datei oder einem fehlenden Ordner:
  - 52 mit `PathNotFoundException`;
  - 18 mit `expect(…existsSync(), isTrue)`, davon 17 in `play_screenshots_test.dart` und 1 in `store_wording_test.dart`.
- Lokale Vorher-Messung auf `3016bd43` (erster Run, gilt weiter): `flutter test` ergibt `+4972 ~130 -70`, Exit-Code 1.
- Sieben Dateien lesen schon beim Laden (in `main()` oder in einem `group`-Rumpf) und fallen ganz aus. Darunter ist `test/l10n/cash_book_claims_test.dart` mit der Gruppe „Store-Datenschutzerklärung“ (`File('store/privacy/privacy-policy.de.md')` im Gruppenrumpf).
- Seit `bedc3825`, dem Stand der Lösung, haben sich `test/`, `integration_test/`, `docs/` (außer `docs/qg-auftraege-*.md`), `README.md`, `User E2E Test/` und `.gitignore` nicht geändert.
- Zeilenangaben „heute Zeile N“ beziehen sich auf `3016bd43` und sind zusätzlich über den Inhalt verankert (Testname oder zitierter Text). „Gestagter Stand“ bezeichnet die Teständerungen aus dem ersten Run, die im Index liegen.

**Entscheidungen des Herausgebers:**
- 09.12.2026: Das Löschen ist Absicht. „Die Tests entfallen mit den Dateien.“
- 10.12.2026: `docs/export-compliance/` bleibt nur lokal und wird über `.gitignore` ausgeschlossen.
- 11.12.2026 (R2 in #636): Store-Texte, Release Notes und Datenschutzerklärung bleiben ebenfalls nur lokal. Nach außen maßgeblich ist die veröffentlichte Erklärung (`lib/domain/privacy_policy_links.dart`).
- 12.12.2026 (Option A): siehe „Fassung v2“ oben. Dazu gehört die Ausnahme von STD-TEST-01 für die reinen Beleg-AC (siehe Teststrategie).

**Grundsatz:** Es entfällt genau das, was eine gelöschte Datei liest. Jede Zusicherung, die ohne die gelöschten Dateien auskommt, bleibt. Das gilt für App-Texte, `docs/STORE.md`, `README.md`, `Concept.md` und `tool/preview/`.
- Kein Test wird übersprungen, gelockert oder auf „Datei fehlt, dann grün“ umgestellt.
- Das Entfernen ist eine ausdrückliche Entscheidung des Herausgebers und keine Abschwächung im Sinne von STD-TEST.

**Betroffene Komponenten:**
- Testquellen unter `test/store/`, `test/l10n/` und `test/tool/`, dazu `test/architecture_contacts_test.dart` und `integration_test/store_screenshots_test.dart`;
- `.gitignore`;
- Dokumentation unter `docs/`, `README.md` und `User E2E Test/`.

Kein App-Code unter `lib/`.

## Umfang

- **In Scope:**
  - 8 Testdateien ganz löschen.
  - 10 Testdateien kürzen.
  - 2 Kommentarstellen anpassen.
  - Ersatztests für die Zusicherungen anlegen, die keine gelöschte Datei lesen. Das sind die vier Ausnahmen aus Fassung 3, Abschnitt 2.1, und die Ersatztests aus 2.2.
  - Den Kommentar zur Liste britischer Formen in `test/store/play_screenshots_test.dart` berichtigen (AC-013).
  - Der neue Wächter `test/tool/removed_paths_test.dart` hat **vier Tests**: zwei Kerntests (AC-001, AC-002) und zwei Selbstprüfungen (AC-003, AC-005). Am Ende steht ein kurzer, dauerhafter Hinweis auf die Ausnahme von STD-TEST-01 (AC-003). Der große Kommentarblock „Rückverfolgbarkeit #709“ aus dem gestagten Stand entfällt.
  - Neue Datei `test/tool/removed_paths_state_test.dart` mit **sechs Zustandstests** für AC-012, AC-024, AC-025, AC-026, AC-027 und AC-028.
  - `.gitignore`: zwei Zeilen in einem neuen Abschnitt.
  - Dokumentation nach Fassung 4/5, 2.6, außer dem Sprintplan.
  - Belege nach Fassung 4/5, Abschnitt 3.
- **Out of Scope:**
  - `Sprint/sprint_1.3.md` bleibt unverändert. Vorgabe des Herausgebers: Der Sprintplan ist neu gefasst und enthält R2 und D1 schon. Alle Sprintplan-Änderungen aus Fassung 4/5 entfallen.
  - `tool/`, `.github/`, `.claude/`, `.quality/` und `.githooks/` bleiben unverändert, ebenso die Lint-, Test- und Build-Konfiguration. Insbesondere bleiben diese Werkzeuge unverändert: `tool/make_icons.py`, `tool/preview/compose_store_images.py`, `tool/preview/play_captions.json`, `tool/set_export_compliance.sh`, `tool/build_export_pdfs.py`.
  - `.github/workflows/release.yml:498` und `.claude/agents/review-consistency.md:19` bleiben beim Herausgeber.
  - Die lokalen Ordner `store/` und `docs/export-compliance/` werden nicht angefasst und nicht gestaged. Dasselbe gilt für lokale, nicht eingecheckte Änderungen, z. B. an `tool/build_export_pdfs.py`.
  - Gelöschte Dateien werden nicht wiederhergestellt, auch nicht als Testdaten.
  - Es gibt keinen Ersatz für den Abgleich zwischen App-Text und Erklärung.
  - Die Wortliste britischer Formen in `play_screenshots_test.dart` wird nicht erweitert, auch nicht um „at the weekend“. Nur ihr Kommentar wird berichtigt.
  - Ältere Dokumente bleiben als Verlauf unverändert:
    - `Sprint/` allgemein, `docs/release-reviews/`, `User E2E Test Report/` und ältere Release-Tests;
    - `docs/WHATSAPP_KONTAKTE*.md` und ältere Einträge in `docs/ENTSCHEIDUNGEN.md`;
    - im Testplan die Zeilen P-93 und P-111 sowie die Versionshistorie-Zeile mit „Store-Fassung“ (heute Zeile 895).
  - `docs/qg-auftraege-*.md` (Reihenfolge der Aufträge) ist Sache des Herausgebers.
  - Die Kommentare in #684, #685, #563 und #636 mit Verweis auf #709 entstehen nach dem Merge und sind nicht Teil dieses Laufs.
  - `test/store/docs_consistency_test.dart` und `test/features/settings_recommend_test.dart` bleiben unverändert. Die zweite Datei nennt nur `play.google.com/store/apps`.
- Der Umfang bleibt im Verhältnis zum Ticket. Zusätzliche Befunde aus der Analyse stehen als offene Frage Q-xx, unter Out of Scope oder unter „Hinweise für den Entwurf“.

## Abnahmekriterien

**Namensregel für neue Tests (Q-01, beantwortet, aus v1):** Die vorgegebenen Testnamen behalten ihren Wortlaut und erhalten am Ende ein Leerzeichen und die AC-ID in Klammern. Beispiele: „#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)“, „E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)“.
- Die Regel gilt für die Tests zu AC-001 bis AC-003, AC-005 bis AC-010, AC-012, AC-024 bis AC-028.
- Bestehende Testnamen werden nicht umbenannt (Namensvergleich AC-036).
- Kein Testname und kein Suffix enthält eines der fünf Präfixe.

**Literalregel für alle neuen und geänderten Testquellen:**
- Keine Datei unter `test/` oder `integration_test/` enthält eines der fünf Präfixe als zusammenhängende Zeichenfolge (Wächter-Test 1). Ausgenommen ist ein Vorkommen direkt hinter `test/`.
- Frühere Dateien in diesen Ordnern werden nur mit Dateinamen ohne Ordner genannt. Gebraucht ein Test einen solchen Pfad, setzt er ihn aus zwei Literalen oder per Interpolation zusammen.
- **Kommentarregel (Vorgabe des Herausgebers: „neue Kommentare nennen nur Dateinamen ohne Ordner“):** Neue Kommentare und neu formulierte Teile bestehender Kommentare in Testquellen nennen jede Datei nur mit ihrem Dateinamen ohne Ordner, z. B. `wording_test.dart` statt `test/l10n/wording_test.dart`, `STORE.md` statt `docs/STORE.md`, `app_de.arb` statt `lib/l10n/app_de.arb`.
  - Die Regel gilt für jeden Kommentar, den ein AC neu vorgibt oder nachziehen lässt: Kopfkommentar und Hinweis des Wächters (AC-003), Kommentare von `notifications_claim_test.dart` (AC-006), Kopfkommentar von `privacy_summary_claims_test.dart` (AC-008), Kopfkommentar von `removed_paths_state_test.dart` (AC-012, AC-024 bis AC-028), Kopfkommentar und Kommentar zur britischen Liste in `play_screenshots_test.dart` (AC-013), die nachgezogenen Kommentare in AC-014, AC-015, AC-018 und AC-020.
  - Ausgenommen sind Dateinennungen, die in einem bestehenden Kommentar unverändert stehen bleiben. Beispiel: „Siehe tool/preview/README.md.“ in `integration_test/store_screenshots_test.dart` (AC-023) ist der verbleibende Rest des bisherigen Kommentars.
  - Die Regel gilt nur für Kommentare, nicht für Testnamen (bestehende Namen bleiben, AC-036), Pfad-Literale im Code und Meldungstexte.

### Wächter (Regressionstest)

- **AC-001** – Wächter-Test 1 (Kerntest): Testquellen ohne die fünf Präfixe
  - Gegeben ist die neue Datei `test/tool/removed_paths_test.dart`. Sie importiert neben `flutter_test` nur `dart:io`.
  - Wenn der erste Test läuft, liest er rekursiv alle Dateien `*.dart` unter `test/` und `integration_test/`. Er nimmt sich selbst aus und sucht die fünf Zeichenfolgen `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots` und `docs/export-compliance`.
  - Dann ist er genau dann grün, wenn keine Datei eine dieser Zeichenfolgen enthält. Kommentare zählen mit.
  - Ein Vorkommen, dem unmittelbar `test/` vorangeht, zählt nicht als Treffer. Beispiel: `test/store/privacy_policy_x_test.dart` zählt nicht, `'store/privacy/x.md'` zählt.
  - Die Fehlermeldung nennt jede betroffene Datei (Pfad relativ zum Repository), das getroffene Muster und `#709`. Sie gibt den Hinweis, Verweise auf frühere Dateien nur mit Dateinamen ohne Ordner zu schreiben.
  - Der Testname lautet „#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)“.
- **AC-002** – Wächter-Test 2 (Kerntest): `.gitignore` schließt beide Ordner aus
  - Gegeben ist `.gitignore` in der Wurzel des Repositorys.
  - Der zweite Test heißt „#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen (AC-002)“.
  - Dann ist er genau dann grün, wenn `.gitignore` je eine Zeile enthält, die nach Abschneiden von Leerraum genau `/store/` bzw. genau `/docs/export-compliance/` lautet. Den genauen Wortlaut ohne Toleranz prüft AC-024.
  - Bei Fehlen nennt die Meldung jede fehlende Zeile und `#709`.
  - Der Test liest nur `.gitignore`. Er prüft nicht, ob die Ordner lokal vorhanden sind, und ein lokaler Ordner stört ihn nicht.
- **AC-003** – Wächter-Test 3 (Selbstprüfung): Selbstschutz des Wächters, Kommentare der Datei
  - Gegeben ist der Quelltext von `removed_paths_test.dart`. Jedes der fünf Suchmuster und jede der zwei erwarteten `.gitignore`-Zeilen ist aus zwei Teilen zusammengesetzt.
  - Der dritte Test heißt „#709 der Wächter enthält keines der Muster als Literal (AC-003)“. Er liest den eigenen Quelltext ganz, mit allen Kommentaren.
  - Dann ist er genau dann grün, wenn keine der fünf Zeichenfolgen und keine der Zeilen `/store/` bzw. `/docs/export-compliance/` als zusammenhängende Zeichenfolge im Quelltext steht.
  - Die Meldung nennt `#709`, die Datei und jede gefundene Zeichenfolge.
  - Folge: Würde die Selbstausnahme entfernt, bliebe Test 1 auf dem Stand mit Fix grün.
  - Der Kopfkommentar beschreibt die vier Tests richtig. Test 4 prüft die Trefferlogik an Zeichenketten und an einer Kontrolldatei im temporären Ordner des Systems (AC-005). Kopfkommentar und Hinweis nennen Dateien nur mit Dateinamen ohne Ordner (Kommentarregel).
  - Statt des Kommentarblocks „Rückverfolgbarkeit #709“ steht am Ende der Datei ein dauerhafter Hinweis von höchstens fünf Kommentarzeilen.
    - Er nennt `#709` und die Ausnahme von STD-TEST-01, die der Herausgeber am 12.12.2026 freigegeben hat.
    - Er sagt, dass der Nachweis dieser AC im PR zu #709 steht.
    - Er schreibt diese 25 AC-IDs einzeln aus: AC-004, AC-011, AC-013, AC-014, AC-015, AC-016, AC-017, AC-018, AC-019, AC-020, AC-021, AC-022, AC-023, AC-029, AC-030, AC-031, AC-032, AC-033, AC-034, AC-035, AC-036, AC-037, AC-038, AC-039, AC-040.
    - Er macht keine Aussagen zu einzelnen Dateien, Prüfschritten oder Commits.
- **AC-004** – Rot ohne Fix, grün mit Fix (Beleg)
  - *Wächter:*
    - Gegeben ist Stand `3016bd43` plus nur die Datei `test/tool/removed_paths_test.dart` in der Fassung v2.
    - Wenn `flutter test test/tool/removed_paths_test.dart` läuft, dann lautet die Zählzeile `+2 -2`. Test 1 und Test 2 sind rot, Test 3 und Test 4 grün.
    - Test 1 nennt die 20 Dateien aus dem Kontext: 18 lesende Testdateien und die zwei Kommentarstellen. Test 2 nennt beide fehlenden Zeilen.
    - Mit vollständigem Fix ist derselbe Befehl grün: 4 von 4 bestanden (`+4`, „All tests passed!“).
  - *Zustandstests:*
    - Gegeben ist Stand `3016bd43` plus nur die Datei `test/tool/removed_paths_state_test.dart`.
    - Wenn `flutter test test/tool/removed_paths_state_test.dart` läuft, dann sind alle sechs Tests rot (`+0 -6`).
    - Mit vollständigem Fix sind 6 von 6 bestanden.
  - Alle vier Läufe sind mit Ausgabe belegt, die Rot-Läufe in einem Wegwerf-Worktree.
  - Der Rot-Beleg aus dem ersten Run (alte Fassung mit 2 Tests: `+0 -2`) gilt nur als Verlauf. Für v2 wird `+2 -2` neu erhoben.
- **AC-005** – Wächter-Test 4 (Selbstprüfung): Grenzfälle des Musters und Kontrollfall
  - Der vierte Test heißt „#709 Grenzfälle des Musters (AC-005)“. Er prüft dieselbe Trefferlogik, die Test 1 benutzt, keine Nachbildung.
  - *Zeichenketten:* Diese Vorkommen ergeben keinen Treffer:
    - `https://play.google.com/store/apps/…` (heute in `test/features/settings_recommend_test.dart`),
    - `test/store/privacy_policy_x_test.dart`,
    - `test/store/docs_consistency_test.dart`,
    - der Ordner `test/store/` selbst.
  - Ein Kommentar `// store/privacy/x.md` ergibt genau den Treffer `store/privacy`.
  - *Zusammengesetzte Beispiele (wegen AC-003):* Jede Beispiel-Zeichenkette im Quelltext des Wächters, die eines der fünf Präfixe oder `/store/` enthält, ist aus Teilen zusammengesetzt (zwei Literale oder Interpolation). Das betrifft mindestens:
    - `https://play.google.com/store/apps/…` (enthält `/store/`),
    - `test/store/privacy_policy_x_test.dart` (enthält `/store/` und `store/privacy`),
    - `test/store/docs_consistency_test.dart` und `test/store/` (enthalten `/store/`),
    - `// store/privacy/x.md` (enthält `store/privacy`), auch als Inhalt der Kontrolldatei.

    Keine dieser Zeichenketten steht als zusammenhängende Zeichenfolge im Quelltext, sonst wird Test 3 rot.
  - *Kontrollfall mit Datei:* Der Test folgt dem Muster von `test/tool/material_ui_guard_test.dart`, Test „Kontrollfall …“. Er legt mit `Directory.systemTemp.createTempSync` eine Datei mit dem Kommentar aus dem vorigen Punkt an und räumt sie mit `addTearDown` wieder auf. Dann wendet er die Befundfunktion von Test 1 auf zwei Einträge mit dieser Datei an:
    - einmal mit einem beliebigen Pfad unter `test/` (z. B. `test/x_test.dart`),
    - einmal mit dem eigenen Pfad des Wächters.
  - Dann ist das Ergebnis genau ein Befund im Meldungsformat von Test 1: der fremde Pfad mit dem Muster `store/privacy`. Der eigene Pfad wird nicht gemeldet.
  - Damit fällt auf, wenn die Selbstausnahme mehr als die eigene Datei ausnimmt oder umgekehrt ist. Auch eine Änderung des Meldungsformats fällt auf.
  - Unter `test/` und `integration_test/` legt der Test keine Datei an.
  - *Zusätzliche einmalige Probe:* Ein Kommentar `// store/privacy/x.md` wird in einem Wegwerf-Worktree in eine beliebige Datei unter `test/` eingefügt. Er macht Test 1 rot, mit genau dieser Datei in der Meldung. Die Probe wird lokal einmal ausgeführt und nicht eingecheckt.

### Ersatztests (Zusicherungen ohne gelöschte Datei)

- **AC-006** – `privacy5Body` zu den Meldungen (Ausnahme 2, aus `privacy_policy_notifications_test.dart`, Test „Begriffe der In-App-Fassung (privacy5Body) stehen auch im Store-Abschnitt 6“)
  - Gegeben ist die neue Datei `test/l10n/notifications_claim_test.dart`. Sie liest `lib/l10n/app_de.arb` und `lib/l10n/app_en.arb`.
  - Dann enthält sie je Sprache genau einen Test „#296, E-88: privacy5Body nennt Meldungen zu Chat und Einkauf, ‚ohne Absender‘ und die Zahl am App-Symbol (AC-006)“. Er prüft, dass `privacy5Body` jeden der fünf Begriffe enthält:
    - de: „Neue Nachrichten“, „Einkaufszettel“, „ohne Absender“, „App-Symbol“, „auf Mobilgeräten können sie im Hintergrund ausbleiben“;
    - en: “New messages”, “shopping list”, “without sender”, “app icon”, “on mobile devices they may not arrive in the background”.
  - Fehlt ein Begriff, nennt die Meldung Sprache und Begriff.
  - Kommentare der Datei nennen Herkunftsdateien und alle anderen Dateien nur mit Dateinamen ohne Ordner (Kommentarregel).
- **AC-007** – `eventReadOnly` nennt Moderatoren (Ausnahme 3, aus `release_notes_test.dart`, heute Zeile 184)
  - Gegeben ist `test/l10n/wording_test.dart`.
  - Dann enthält die Datei einen neuen Test „E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)“.
    - Er prüft `eventReadOnly` der deutschen Lokalisierung mit `contains('Moderatoren')`.
    - Er nutzt die vorhandene Variable `de` (heute Zeile 19) oder gleichwertig `AppLocalizationsDe()`.
    - Geprüft wird wie bisher nur Deutsch.
  - Alle übrigen Tests der Datei bleiben unverändert, mit Namen und Erwartungen.
- **AC-008** – `privacyPublisherBody` ohne Abgleich mit der Erklärung (`privacy_summary_claims_test.dart`)
  - Gegeben ist `test/l10n/privacy_summary_claims_test.dart`.
  - Dann ersetzt je Sprache ein neuer Test den Test „privacyPublisherBody: Name, Anschrift und E-Mail wie in der Erklärung“ (heute Zeile 75). Der neue Test heißt „privacyPublisherBody: nicht leer, genau eine E-Mail-Adresse, sie steht je ARB genau einmal (AC-008)“. Er prüft:
    - (a) `privacyPublisherBody` ist nach `trim()` nicht leer;
    - (b) das Muster `[\w.+-]+@[\w-]+(\.[\w-]+)+` hat im Text genau einen Treffer;
    - (c) dieser Treffer kommt im Rohtext von `lib/l10n/app_<lang>.arb` genau einmal vor.
  - Grenzfall: Stehen zwei Adressen im Text oder steht eine Adresse zweimal im ARB, ist der Test rot.
  - Der Helfer `_publisher` (heute Zeile 16–30) entfällt.
  - Der Kopfkommentar (heute Zeile 6–7) sagt, dass der Abgleich mit der Erklärung seit #709 entfällt. Er nennt keines der fünf Präfixe und Dateien nur mit Dateinamen ohne Ordner (Kommentarregel).
- **AC-009** – Selbstprüfung des Begriffsmusters (`terminology_test.dart`)
  - Gegeben ist die Gruppe „#659: die Matrix-ID einer Person heißt „Benutzer-ID“ / “user ID”“.
  - Dann enthält sie einen neuen Test „6 der gewählte Begriff ist in beiden Sprachen erlaubt (AC-009)“. Er hat genau die beiden Erwartungen aus dem bisherigen Test 5 (heute Zeile 210–211):
    - `rejectedDe.hasMatch('Deine Benutzer-ID sieht so aus.')` ist `false`;
    - `rejectedEn.hasMatch('Your user ID looks like this.')` ist `false`.
- **AC-010** – Reihenfolge der Play-Bilder (`play_screenshots_test.dart`)
  - Dann gibt es einen eigenen Test „#349 die Reihenfolge beginnt mit den vier Funktionen des Issues (AC-010)“. Er hat genau die Erwartung aus heute Zeile 87: Die ersten vier Einträge von `_expected` ohne Nummer und Endung sind `['kalender', 'chat', 'einkauf', 'datenschutz']`.
- **AC-011** – Ausnahmen 1 und 4 ohne neuen Test (Beleg)
  - Dann bleiben `test/features/privacy_sections_test.dart` und seine Tests unverändert. Sie decken die In-App-Erklärung in beiden Zweigen ab:
    - Ein-Zweig: Ausnahme 1, aus `contacts_drafts_test.dart`, Test „mit eingeschaltetem Bereich enthält die In-App-Erklärung die Sektion …“;
    - Aus-Zweig: Ausnahme 4, Test „Kernsätze fehlen in … (aus)“.
  - Der Beleg (AC-035) nennt dazu Testnamen und Zeilen.

### Ganz gelöschte Testdateien

- **AC-012** – Acht Dateien gelöscht
  - Dann existieren die folgenden Dateien nicht mehr:
    - `test/store/description_test.dart`
    - `test/store/privacy_policy_contact_test.dart`
    - `test/store/privacy_policy_notifications_test.dart`
    - `test/store/privacy_policy_parity_test.dart`
    - `test/store/release_notes_test.dart`
    - `test/store/review_notes_test.dart`
    - `test/store/store_wording_test.dart`
    - `test/store/contacts_drafts_test.dart`
  - *Test:* Ein Test in `test/tool/removed_paths_state_test.dart` heißt „#709 die acht entfernten Testdateien gibt es nicht mehr (AC-012)“.
    - Er führt die acht Dateinamen ohne Ordner als Liste und setzt den Pfad unter `test/store/` zur Laufzeit zusammen.
    - Er ist genau dann grün, wenn keine der acht Dateien existiert.
    - Die Meldung nennt jede noch vorhandene Datei und `#709`.
  - *Beleg (Diff, AC-040):* Keine andere Datei unter `test/store/` wird gelöscht.

### Gekürzte Testdateien (je Datei)

Allgemein für AC-013 bis AC-022: Jeder Test, der nicht als entfallend genannt ist, bleibt mit unverändertem Namen und unveränderten Erwartungen bestehen. Neue und nachgezogene Kommentare enthalten keines der fünf Präfixe und nennen Dateien nur mit Dateinamen ohne Ordner (Kommentarregel). Nachweis per Beleg und Review (Ausnahme von STD-TEST-01, siehe Teststrategie).

- **AC-013** – `test/store/play_screenshots_test.dart`
  - Entfallen:
    - die beiden Gruppen „#349 Play-Bilder de-DE“ und „#349 Play-Bilder en-US“ (je 8 Tests zur Laufzeit);
    - im Test „#349 DE und EN sind verschiedene Bilder, die Reihenfolge beginnt …“ der Bildvergleich (heute Zeile 81–86). Der Test selbst wird durch AC-010 ersetzt;
    - die dann ungenutzten `_locales`, `_maxBytes`, `_dir`, `_chunks` und der Import `dart:typed_data`.
  - Bleiben: die Gruppe „#349 Überschriften (tool/preview/play_captions.json)“ (16 Tests zur Laufzeit), die Gruppe „#349 Aufnahmedaten sind erfunden …“ (2 Tests) und `_expected`.
  - Der Kopfkommentar (heute Zeile 7) nennt den Pfad der Bilder nicht mehr. Er nennt Dateien nur mit Dateinamen ohne Ordner (Kommentarregel), also `play_captions.json` statt `tool/preview/play_captions.json`. Der Gruppenname „#349 Überschriften (tool/preview/play_captions.json)“ ist ein Testname und bleibt.
  - *Kommentar zur Liste britischer Formen (berichtigt, Befund docs B F-4):*
    - Heute (Zeile 100) lautet er „Liste wie in test/store/store_wording_test.dart“. Im gestagten Stand (Zeile 39) lautet er „Britische Formen wie in test/l10n/wording_test.dart, dazu „defence“ und „ticks“/„ticked“.“ Das ist sachlich falsch: `wording_test.dart` (heute Zeile 29) enthält zusätzlich „at the weekend“, die Liste hier nicht.
    - Der neue Kommentar sagt sinngemäß: Die Liste stammt aus dem früheren Store-Wortlisten-Test. Gegenüber `wording_test.dart` fehlt „at the weekend“, dafür kommen „defence“ und „ticks“/„ticked“ hinzu.
    - Der Kommentar nennt jede Datei nur mit Dateinamen ohne Ordner (Kommentarregel): `wording_test.dart`, nicht `test/l10n/wording_test.dart`. Die gelöschte Datei nennt er höchstens so (`store_wording_test.dart`). Er behauptet nicht, die Liste sei gleich oder eine Obermenge von `wording_test.dart`.
    - Der reguläre Ausdruck `british` bleibt Zeichen für Zeichen unverändert.
- **AC-014** – `test/l10n/cash_book_claims_test.dart`
  - Entfallen:
    - die Gruppe „Store-Datenschutzerklärung“ (heute Zeile 99–144, 3 Tests);
    - der Test „solange das Kassenbuch gesperrt ist, nennen weder Beschreibung noch Release-Notes noch Store-Metadaten die Funktion“ (heute Zeile 154–162);
    - der Import `package:family_nexus/domain/cash_book.dart`.
  - Bleiben: alle übrigen Tests mit unverändertem Namen. Ausdrücklich gehören dazu:
    - „accountDeleteBody bleibt frei von „Matrix-ID“ (wording_test), die Wortlisten des Stores gelten auch hier“,
    - „docs/STORE.md: Kassenbuch-Zeile …“,
    - „logoutBody: …“.
  - `_flat` bleibt.
  - Der Kopfkommentar (heute Zeile 10, „App und Store … Wächter für die Store-Texte, solange die Funktion gesperrt ist“) beschreibt den neuen Inhalt.
  - Die Datei lädt wieder, ihre Tests laufen grün.
- **AC-015** – `test/l10n/terminology_test.dart`
  - Entfallen:
    - der Test „Store-Beschreibungen: kein „Wiederherstellungsschlüssel“ / „recovery key““ (heute Zeile 38);
    - der Test „5 Store-Beschreibungen und Release Notes: kein verworfener Personenbegriff“ (heute Zeile 181–212). Seine Selbstprüfung ersetzt AC-009.
  - Bleiben: die sieben übrigen Tests zur Laufzeit. `dart:io` bleibt.
  - Der Kommentar „Der Store-Test prüft nur …“ (heute Zeile 64–66) ist nachgezogen.
- **AC-016** – `test/l10n/private_events_claim_test.dart`
  - Dann enthält `_files` genau `lib/l10n/app_de.arb`, `lib/l10n/app_en.arb`, `README.md` und `Concept.md`. Die sechs Einträge zu den Store-Beschreibungen (heute Zeile 23–28) entfallen.
  - `_forbidden` und die zwei ARB-Tests bleiben unverändert.
- **AC-017** – `test/l10n/avatar_photo_claims_test.dart`
  - Entfallen:
    - im Test mit den Dokumenttupeln (heute Zeile 136) die zwei Tupel zu den Exportunterlagen (heute Zeile 149–150);
    - der Test „Store-Datenschutzerklärungen …“ (heute Zeile 159) ganz.
  - Bleiben: im Test von Zeile 136 die Tupel zu `docs/STORE.md`, `docs/EIGENER_SERVER.md` und `Concept.md` mit unveränderten Erwartungen, dazu alle anderen Tests.
- **AC-018** – `test/l10n/metadata_claims_test.dart`
  - Entfallen: die zwei Tests, die die Datenschutzerklärung lesen (heute Zeile 71 und 77).
  - Bleiben: die übrigen acht Tests und `dart:io`.
  - Der Kopfkommentar (heute Zeile 6) ist nachgezogen.
- **AC-019** – `test/l10n/privacy_summary_claims_test.dart`
  - Dann gilt AC-008. Die übrigen 16 Tests zur Laufzeit bleiben unverändert.
- **AC-020** – `test/l10n/read_receipts_claim_test.dart`
  - Entfallen: die zwei Tests, die die Erklärung lesen (heute Zeile 79 und 89), und der dann ungenutzte Helfer `_flat`.
  - Bleiben: die übrigen acht Tests.
  - Der Kommentar „Store-Angaben“ (heute Zeile 10) ist nachgezogen.
- **AC-021** – `test/l10n/restore_chat_claim_test.dart`
  - Entfallen: die zwei Tests, die die Erklärung lesen (heute Zeile 39 und 46), und `_flat`.
  - Bleiben: die übrigen vier Tests.
- **AC-022** – `test/l10n/anniversaries_claim_test.dart`
  - Entfallen: die zwei Tests, die die Erklärung lesen (heute Zeile 41 und 49), und `_flat`.
  - Bleiben: die übrigen sechs Tests.
- **AC-023** – Nur Kommentare
  - In `test/architecture_contacts_test.dart` ist der Halbsatz zu `store/privacy` im Kopfkommentar (heute Zeile 10) gestrichen.
  - In `integration_test/store_screenshots_test.dart` nennt der Kommentar (heute Zeile 10) nur noch `tool/preview/README.md`. Das ist der unverändert verbleibende Rest des bisherigen Kommentars (Ausnahme der Kommentarregel).
  - Kein Code und kein Test dieser Dateien ändert sich.

### `.gitignore`

- **AC-024** – Neuer Abschnitt
  - Dann endet `.gitignore` nach dem bestehenden Abschnitt „# Quality-Gate: lokale Arbeitsstände (nicht versionieren)“ / `.quality/state/` mit einer Leerzeile und genau diesem Abschnitt:
    ```
    # Store-Texte, Release Notes, Datenschutzerklärung, Store-Grafiken und Exportunterlagen:
    # nur lokal beim Herausgeber, seit #709 nicht im Repository (Entscheidungen vom 10. und 11.12.2026)
    /store/
    /docs/export-compliance/
    ```
  - *Test:* Ein Test in `test/tool/removed_paths_state_test.dart` heißt „#709 .gitignore enthält den Abschnitt zu den nur lokalen Ordnern wörtlich (AC-024)“. Er liest `.gitignore` zeilenweise ohne `trim()`. Er ist genau dann grün, wenn beide Bedingungen gelten:
    - die Folge aus Leerzeile und den vier Zeilen oben kommt genau einmal zusammenhängend und in dieser Reihenfolge vor;
    - die Zeilen `/store/` und `/docs/export-compliance/` kommen in der Datei je genau einmal vor.
  - Leerraum am Zeilenrand macht diesen Test rot. Die Zeile für die Exportunterlagen ist im Quelltext zusammengesetzt (Literalregel). Die Meldung nennt `#709` und die erste abweichende oder fehlende Zeile.
  - *Beleg (Diff):* Der Abschnitt steht am Ende der Datei, direkt nach `.quality/state/` und einer Leerzeile. Keine andere Zeile von `.gitignore` ändert sich. Lage und Unverändertheit binden keinen Test, damit spätere Ergänzungen von `.gitignore` den Test nicht brechen.
- **AC-025** – Wirkung belegt
  - *Test:* Ein Test in `test/tool/removed_paths_state_test.dart` heißt „#709 git schließt beide Ordner über .gitignore aus, Testquellen und App-Code nicht (AC-025)“. Er ruft `git` mit fester Argumentliste über `Process.runSync` ohne Shell auf, mit dem Paketstamm als Arbeitsverzeichnis.
    - (a) `git check-ignore -v --no-index store/graphics/x.png docs/export-compliance/x.md` endet mit Exit-Code 0. Die Ausgabe hat für jeden der beiden Pfade eine Zeile mit der Quelle `.gitignore` und als Muster genau `/store/` bzw. `/docs/export-compliance/`. Der zweite Pfad und das zweite Muster sind im Quelltext zusammengesetzt.
    - (b) `git check-ignore --no-index test/store/play_screenshots_test.dart lib/data/platform/store_launcher.dart` gibt nichts aus und endet mit Exit-Code 1.
    - (c) `git ls-files -ci --exclude-standard` endet mit Exit-Code 0 und leerer Ausgabe.
  - Ist `git` nicht aufrufbar, ist der Test rot, mit einer Meldung, die `git` und `#709` nennt. Er wird nicht übersprungen (AC-040).
  - `--no-index` sorgt dafür, dass (b) die Muster auch für eingecheckte Dateien auswertet. Ohne diese Option wäre (b) für eingecheckte Dateien immer leer.
  - *Beleg:* Die v1-Befehle ohne `--no-index` werden zusätzlich einmal mit Ausgabe und Exit-Code ausgeführt (Fassung 5, Abschnitt 3).

### Dokumentation

- **AC-026** – `docs/ENTSCHEIDUNGEN.md`, neuer Eintrag E-116
  - Dann steht am Ende ein Eintrag `## E-116 …` (2026-12-12, Issue #709, Entscheidungen des Herausgebers) im Format der vorhandenen Einträge. Er enthält:
    - (a) Die Entscheidungen vom 09.12., 10.12. und 11.12.2026 (R2 in #636) und vom 12.12.2026 (Option A):
      - `store/` und `docs/export-compliance/` liegen nur lokal beim Herausgeber und sind in `.gitignore` ausgeschlossen;
      - nach außen maßgeblich ist die veröffentlichte Datenschutzerklärung (Adressen in `lib/domain/privacy_policy_links.dart`);
      - die Wächter entfallen mit den Dateien.
    - (b) Die Liste „kein Test prüft mehr“ mit den sieben Punkten aus Fassung 4, 2.6:
      1. Gleichlauf der deutschen und englischen Erklärung;
      2. Abgleich der Erklärung mit den App-Texten (mit den dort genannten Themen);
      3. Store-Beschreibungen und Release Notes gegen den Code;
      4. Review-Notizen;
      5. Play-Bilderpaket;
      6. Exportunterlagen nennen das Avatar-Foto;
      7. Übernahme der Kontakt-Entwürfe.

      Dazu ausdrücklich: Name, Anschrift mit Land und Kontaktadresse des Herausgebers im App-Text werden nicht mehr gegen eine Quelle geprüft. Der Ersatztest bindet nur „genau eine E-Mail-Adresse“.
    - (c) „Weiter geprüft“:
      - die App-Texte: alle `privacy*`-Zusicherungen der Claim-Tests, `privacy5Body` zu den Meldungen und `eventReadOnly`;
      - `docs/STORE.md`, `README.md`, `Concept.md` und die Play-Überschriften;
      - neu: die Zustandstests aus `test/tool/removed_paths_state_test.dart` (entfernte Testdateien, `.gitignore`-Abschnitt und seine Wirkung, E-116, Hinweis in `docs/STORE.md`, Links im README).
    - (d) Antworten auf die drei Fragen des Issues:
      1. Ablageort: nur lokal, wie unter (a);
      2. kein Ersatz für den Abgleich zwischen App-Text und Erklärung;
      3. Werkzeuge bleiben im Repository unverändert, `tool/build_export_pdfs.py` liest den lokalen Ordner.
    - (e) Ältere Einträge mit Verweisen auf diese Pfade oder Tests beschreiben den damaligen Stand und werden nicht nachgezogen.
    - (f) Der Wächter `test/tool/removed_paths_test.dart` mit seinen Grenzen, im Wortlaut nach Fassung 5, „Ebenfalls geändert“ Nr. 1 und 2.
      - Test 1 und Test 2 sind der Kern; Test 3 und Test 4 werden als Selbstprüfungen genannt.
      - Testnamen stehen sinngemäß ohne Anführungszeichen oder wörtlich einschließlich des AC-Suffixes (Befund docs B F-6).
  - Der Eintrag enthält keine Zeile, die mit `MARKE: ` beginnt. Sonst bricht `test/architecture_contacts_test.dart`, Test „Freigabemarken … genau einmal“.
  - Der Eintrag enthält keinen der Sätze, die Fassung 5 als überholt nennt, etwa „Ablageort nicht entschieden“ oder „`.gitignore` nimmt `store/` nicht aus“.
  - *Test (Entscheidung, siehe Teststrategie):* Ein Test in `test/tool/removed_paths_state_test.dart` heißt „#709 E-116 steht genau einmal in ENTSCHEIDUNGEN.md und enthält keine Freigabemarke (AC-026)“. Er ist genau dann grün, wenn alle drei Bedingungen gelten:
    - genau eine Zeile beginnt mit `## E-116 `, und diese Zeile enthält `#709`;
    - im Abschnitt von dieser Zeile bis zur nächsten Zeile, die mit `## ` beginnt (oder bis zum Dateiende), beginnt keine Zeile nach `trimLeft()` mit `MARKE:`;
    - der Abschnitt nennt `.gitignore` und `test/tool/removed_paths_test.dart`.
  - *Review/Beleg:* Inhalt (a) bis (f), die Lage am Ende und das Fehlen überholter Sätze.
- **AC-027** – `docs/STORE.md`
  - Dann steht direkt unter der Überschrift „# Veröffentlichung in Google Play und App Store“ ein Hinweis, vor der Zeile „Stand: 2026-12-04. …“. Er sagt:
    - `store/` und `docs/export-compliance/` liegen seit dem 09.12.2026 nicht mehr im Repository, sondern nur lokal beim Herausgeber, und sind in `.gitignore` ausgeschlossen (Verweis auf E-116 und #709);
    - die Pfadangaben im Dokument beschreiben den lokalen Ablageort;
    - die im Dokument genannten Tests zu diesen Dateien sind entfallen;
    - `privacyPublisherBody` wird nicht mehr gegen die Erklärung geprüft, gebunden ist nur genau eine E-Mail-Adresse (Befund docs B F-5; betrifft die Regel in heute Zeile 31);
    - nach außen ist die veröffentlichte Datenschutzerklärung auf der Website maßgeblich. „(maßgeblich)“ bei der deutschen Erklärung bezieht sich nur noch auf die lokale Vorlage;
    - `tool/make_icons.py` und `tool/preview/compose_store_images.py` schreiben ihre Ausgaben lokal unter `store/`. Eingecheckt wird davon nichts.
  - *Test:* Ein Test in `test/tool/removed_paths_state_test.dart` heißt „#709 docs/STORE.md beginnt mit dem Hinweis auf die nur lokalen Ordner (AC-027)“.
    - Die erste Zeile ist unverändert die Überschrift.
    - Der Text zwischen ihr und der ersten Zeile, die mit `Stand: ` beginnt, ist nicht leer.
    - Er enthält `#709`, `E-116`, `.gitignore`, `privacyPublisherBody`, `tool/make_icons.py` und `tool/preview/compose_store_images.py`.
  - *Beleg (Diff):* Der übrige Text bleibt Zeichen für Zeichen unverändert. `git diff --numstat 3016bd43 -- docs/STORE.md` zeigt 0 gelöschte Zeilen. Unverändert bleiben auch die von Tests verlangten Wendungen, unter anderem beide Website-Adressen in Backticks und die Kassenbuch-Zeile.
- **AC-028** – `README.md`
  - Im Abschnitt „## Release“ ist der Halbsatz „contents of the listings under `store/`“ gestrichen (heute Zeile 151). Der Satz bleibt grammatisch vollständig.
  - Im Abschnitt „## Own server, privacy“ zeigt der Link auf die Erklärung (heute Zeile 157) nicht mehr auf eine Datei unter `store/`. Er wird durch zwei Links ersetzt:
    - die deutsche Fassung `https://familynexus.inneso.de/datenschutz.html`,
    - die englische Fassung `https://familynexus.inneso.de/en/datenschutz.html`.

    Das sind dieselben Adressen wie in `lib/domain/privacy_policy_links.dart`.
  - *Test:* Ein Test in `test/tool/removed_paths_state_test.dart` heißt „#709 README verlinkt die veröffentlichte Datenschutzerklärung, keine Datei im Repository (AC-028)“. Er ist genau dann grün, wenn beide Bedingungen gelten:
    - der reguläre Ausdruck `\]\(\s*(\./|/)?store/` (im Quelltext als Raw-String `r'\]\(\s*(\./|/)?store/'`) hat in `README.md` keinen Treffer. Leerraum ist nur zwischen `](` und dem Linkziel zugelassen, nicht vor `](`. Das Muster trifft Linkziele, die mit `store/`, `./store/` oder `/store/` beginnen; es trifft nicht `](https://…/store/…)` und nicht `](test/store/…)`;
    - `README.md` enthält die Linkziele `](<PrivacyPolicyLinks.de>)` und `](<PrivacyPolicyLinks.en>)`.
  - Die Adressen liest der Test aus `PrivacyPolicyLinks` (Import `package:family_nexus/domain/privacy_policy_links.dart`), nicht aus eigenen Literalen.
  - *Review/Beleg:* Halbsatz in „## Release“ gestrichen, übriger Text unverändert. Die Tests `docs_consistency_test.dart` (README-Tests, heute Zeile 41 und 176) und `private_events_claim_test.dart` (verbotene Wendungen) bleiben grün.
- **AC-029** – `docs/ARCHITEKTUR.md`
  - Im Abschnitt „## Kontakte und Gruppen“ (heute Zeile 119) wird ein Halbsatz ersetzt.
    - Alt: „die Store-Texte und die Datenschutzerklärung sind übernommen (`store/metadata/`, `store/privacy/`), `store/drafts/1.3.0-kontakte/` ist nur noch der Entwurfsstand (…)“.
    - Neu: „die Store-Texte und die Datenschutzerklärung liegen nicht mehr im Repository (#709)“.
  - Der Abschnitt enthält weiter „Grenzen“ und „freigeschaltet“. Er enthält weder „in Entwicklung“ noch „liegen als Entwurf“ noch „ContactFlags.enabled == false“. Die Gruppe „ARCHITEKTUR.md folgt dem Code (#657)“ bleibt grün.
- **AC-030** – `docs/TESTPLAN_KONTAKTE.md` und `docs/KONTAKTE.md`
  - An den Stellen, die `store/drafts/…`, `store/metadata/…`, `store/privacy/…`, `contacts_drafts_test`, `release_notes_test`, `privacy_policy_parity_test` oder `review_notes_test` nennen, steht der Vermerk „entfällt seit #709 (Dateien und Tests nicht mehr im Repository)“. Heute sind das:
    - `docs/TESTPLAN_KONTAKTE.md` Zeile 101, 104, 105;
    - `docs/KONTAKTE.md` Zeile 58 (`store/metadata/*/review_notes.txt`), 536 (`store/metadata/…`, `review_notes_test`, `store/drafts/…`), 538 (`store/privacy/…`).
  - In `TESTPLAN_KONTAKTE.md` Zeile 105 gilt der Vermerk nur für `release_notes_test` und `privacy_policy_parity_test`. Die dort genannten `test/l10n/*_claims_test.dart` und `metadata_claims_test` bleiben ohne Vermerk.
  - `docs_consistency_test.dart` (KONTAKTE.md ohne „Gesprächsleiste“) bleibt grün.
- **AC-031** – `docs/OFFEN.md`
  - In der Zeile „`docs/STORE.md` und `store/` sind noch iPhone-only“ (heute Zeile 38) trägt der Teil zu `store/` den Vermerk „nicht mehr im Repository (#709)“. Der Teil zu `docs/STORE.md` bleibt.
- **AC-032** – `User E2E Test/Testplan_FamilyNexus.md`
  - Die Kopfzeile lautet `**Planversion: 1.67** (12.12.2026)`.
  - Die Versionshistorie hat eine neue Zeile `| 1.67 | 12.12.2026 | Basis `main` @ `3016bd43` + #709 | … |`.
  - Anhang E hat eine neue Zeile `| P-112 | G-03, G-06, B-19, I-34, Abdeckungsmatrix | … |` im Stil von P-111.
  - Geändert sind:
    - **G-03** (heute Zeile 267, `flutter test …review_notes_test.dart`): als entfallen gekennzeichnet (#709), die Schrittnummer bleibt.
    - **G-06** (heute Zeile 270): Statt des Pfads unter `store/metadata/` steht „die beim Store eingereichten Review-Notizen (liegen beim Herausgeber)“. Ohne diese Vorlage ist der Schritt nicht ausführbar und gilt dann als nicht getestet.
    - **B-19** (heute Zeile 160), alle drei Stellen:
      - (a) Statt des Verweises auf die Store-Fassung und `privacy_policy_notifications_test.dart` steht `test/l10n/notifications_claim_test.dart` (App-Text);
      - (b) die Erwartung zum Stand bezieht sich auf die veröffentlichte Erklärung (Adressen aus `lib/domain/privacy_policy_links.dart`). Der Tester notiert den dort angegebenen Stand, statt ein Datum vorauszusetzen;
      - (c) „Name, Anschrift und E-Mail … wie in der Store-Fassung“ gilt gegen die veröffentlichte Erklärung.
      - Ist die Seite nicht abrufbar, gilt der Teil als nicht getestet.
    - **I-34** (heute Zeile 387): wie B-19 (b).
    - **Abdeckungsmatrix** (heute Zeile 502 und 567, Verweise auf G-03): derselbe Vermerk „entfallen (#709)“.
  - P-93, P-111 und die Versionshistorie-Zeile mit „Store-Fassung“ (heute Zeile 717, 733, 895) bleiben unverändert.
  - `test/docs/testplan_1_56_test.dart` bleibt grün.
- **AC-033** – `User E2E Test/Checkliste_Geraetenachtests.md`
  - Im Punkt #119 K6 (heute Zeile 58) trägt der Teil „Entwürfe in `store/drafts/1.3.0-kontakte/` … übernehmen“ den Vermerk „entfällt seit #709“. Die übrigen Teile des Punkts bleiben.
- **AC-034** – `User E2E Test/Codetestplan_Offene_Issues.md`
  - Eine neue Zeile #709 (in Gruppe A) nennt zwei Code-Tests:
    - `test/tool/removed_paths_test.dart` mit zwei Kerntests (Testquellen ohne die fünf Präfixe; die zwei `.gitignore`-Zeilen) und zwei Selbstprüfungen (Quelltext ohne Muster als Literal; Grenzfälle und Kontrollfall);
    - `test/tool/removed_paths_state_test.dart` mit sechs Zustandstests (entfernte Testdateien, `.gitignore`-Abschnitt, Wirkung per `git check-ignore`, E-116, Hinweis in `docs/STORE.md`, Links im README).
  - Pflichtteil sind `flutter analyze` und `flutter test`. Es gibt keinen Matrix-Ablauf, daher kein `tool/e2e.sh`. Plattform-Pflichtschritt: keiner. Testnamen stehen sinngemäß (wie AC-026 (f)).
  - Die „Stand:“-Zeile (heute Zeile 3) ist um den Eintrag #709 mit Datum 2026-12-12 ergänzt.
  - An den Zeilen, die einen gelöschten Test oder Pfad nennen, steht „Test seit #709 entfallen“. Heute sind das die Zeilen 28, 38, 39, 40, 44, 56, 57, 61, 62, 88, 89 und 128. Bei Zeilen mit mehreren Tests steht der Vermerk nur am betroffenen Test.
  - In Zeile 61 (`play_screenshots_test.dart`) steht „Bildprüfung entfallen, Überschriften und Aufnahmedaten bleiben“.
  - Zeile 37 (Verweis auf `docs/export-compliance/`, #684) erhält den Vermerk „Ordner seit #709 nur lokal beim Herausgeber“ (Q-02, beantwortet, aus v1).

### Qualität und Belege

- **AC-035** – Beleg je ganz gelöschter Datei
  - Für jede der acht Dateien aus AC-012 nennt der Beleg im PR-Text bzw. Testbericht jeden Test und jedes `expect`, dessen Eingabe eine gelöschte Datei ist.
  - Ausgenommen sind nur die vier Ausnahmen, je mit Verbleib und grünem Lauf:
    - Ausnahme 1 → `privacy_sections_test.dart`, Ein-Zweig (heute Zeile 120–134; „Titel genau einmal“ heute Zeile 124);
    - Ausnahme 2 → AC-006;
    - Ausnahme 3 → AC-007;
    - Ausnahme 4 → `privacy_sections_test.dart`, Aus-Zweig (heute Zeile 105–118). Der Test endet heute sofort, und die Kernsätze stammen teilweise aus Entwurfsdateien (heute Zeile 76–77).
- **AC-036** – Namensvergleich je gekürzter Datei
  - Für jede Datei aus AC-013 bis AC-022 liegen die Testnamen vorher und nachher vor, ermittelt mit `flutter test --reporter json <Datei>`. „Vorher“ heißt Stand `3016bd43`; für `test/` ist er inhaltsgleich mit `650d7aa8`.
  - Jeder Test, der vorher grün war, ist nachher mit gleichem Namen vorhanden und grün. Andernfalls ist er in AC-013 bis AC-022 als entfallend genannt.
  - `cash_book_claims_test.dart` lädt vorher nicht. Für diese Datei gilt der Vergleich gegen `96968b40`, abzüglich der vier plangemäß entfallenden Tests: drei aus der Gruppe „Store-Datenschutzerklärung“ und der Test von heute Zeile 154.
  - Neue Testnamen (AC-007 bis AC-010) sind als Zugänge ausgewiesen.
- **AC-037** – Wirkungslose Tests benannt
  - Der Beleg nennt die zwei Tests, die heute sofort zurückkehren und plangemäß mit entfallen. Grund ist `CashBookFlags.enabled == true` bzw. `ContactFlags.enabled == true`:
    - `cash_book_claims_test.dart`, „solange das Kassenbuch gesperrt ist …“ (heute Zeile 154–162);
    - `contacts_drafts_test.dart`, „der Altsatz der Review-Notizen und der Altabsatz zu Blockierungen stehen noch (Ausgangslage)“ (heute Zeile 241–248).
  - Zusätzlich nennt er:
    - den in der Analyse gefundenen dritten Fall `contacts_drafts_test.dart`, „der Prüfzweig selbst: …“ (heute Zeile 257, `if (ContactFlags.enabled) return;`);
    - Ausnahme 4 (heute Zeile 218).
- **AC-038** – `flutter analyze`
  - Dann meldet `flutter analyze` keine Befunde (0 errors, 0 warnings, 0 infos). Insbesondere gibt es keine ungenutzten Importe, Helfer oder Konstanten in den gekürzten Dateien und keine Befunde in den beiden neuen Dateien unter `test/tool/`.
- **AC-039** – `flutter test` ganze Suite
  - Dann meldet `flutter test` 0 fehlgeschlagene Tests und 0 Ladefehler.
  - Der Beleg nennt die Zahl bestandener Tests und vergleicht sie mit zwei Werten:
    - 4950 aus CI-Lauf 48256372501;
    - der lokal erhobenen Vorher-Zahl auf `3016bd43`: `+4972 ~130 -70`, Exit-Code 1. Sie ist im ersten Run erhoben und gilt, eine neue Messung ist nicht nötig.
  - Die Differenz wird je Datei aus dem JSON-Reporter abgeleitet. Sie setzt sich zusammen aus:
    - den entfernten Tests;
    - 4 Wächter-Tests und 6 Zustandstests;
    - den Ersatztests aus AC-006 bis AC-010;
    - den wieder ladenden Tests aus `cash_book_claims_test.dart`.
  - Die Abweichung der lokalen Vorher-Zahl 4972 von 4950 wird begründet.
- **AC-040** – Keine Abschwächung, kein Übergriff
  - Der Diff gegen `3016bd43` ändert nur die in „Erwartete Änderungsbereiche“ genannten Dateien.
  - In geänderten Testdateien kommt nichts davon hinzu: kein `skip:`, kein `.skip`, kein neues `if (… existsSync()) return` und keine neue Bedingung „Datei fehlt, dann grün“. Das ist per Grep im Diff belegt.
  - Klarstellung: Der Zustandstest zu AC-012 prüft ausdrücklich das Fehlen der acht Dateien. Das ist seine Zusicherung und keine Umstellung eines bestehenden Tests.
  - Kein neuer Test überspringt sich bei fehlender Umgebung (z. B. fehlendem `git`), auch nicht bedingt.
  - Kein Pfad unter `tool/`, `.github/`, `.claude/`, `.quality/`, `.githooks/`, `Sprint/` oder `lib/` ist geändert.
  - Nichts unter `store/` oder `docs/export-compliance/` ist gestaged. `git diff --cached --name-only` enthält nur eigene Dateien.
  - *Pflichtangaben im PR-Text (Auftrag):* Der PR-Text enthält beide Angaben ausdrücklich:
    - (a) Abweichung von der Lösung: `Sprint/sprint_1.3.md` bleibt unverändert, weil der Sprintplan vom 12.12.2026 (PR #739) R2 und D1 schon enthält. Die Sprintplan-Änderungen aus Fassung 4/5 entfallen deshalb.
    - (b) Zeile 12 des Sprintplans („**`main` ist rot:** CI `build` mit 70 roten Tests, … Behebung #709“) ist mit dem Merge dieses PR überholt. Sie wird in diesem Lauf nicht geändert.

## Nicht-funktionale Anforderungen

- **Performance:**
  - Der Wächter liest alle Dart-Dateien unter `test/` und `integration_test/` (heute einige hundert Dateien), `.gitignore`, den eigenen Quelltext und eine Kontrolldatei im temporären Ordner.
  - Die Zustandstests lesen fünf Dateien (`.gitignore`, `README.md`, `docs/STORE.md`, `docs/ENTSCHEIDUNGEN.md`, die Dateiliste unter `test/store/`) und rufen `git` dreimal auf.
  - Budget je Datei auf dem lokalen Mac, nur Laufzeit der Tests (ohne Übersetzen und Start von `flutter_tester`):
    - `removed_paths_test.dart`: Summe der Testdauern der vier Tests unter 5 s;
    - `removed_paths_state_test.dart`: Summe der Testdauern der sechs Tests unter 5 s, einschließlich der drei `git`-Aufrufe.
  - *Messweg:* `flutter test --reporter json <Datei> > <Datei>.json`. Je Test ist die Dauer `time` des Ereignisses `testDone` minus `time` des Ereignisses `testStart` mit derselben Test-ID. Ereignisse mit `hidden: true` (Ladevorgang) zählen nicht. Der Beleg nennt die Summe je Datei in Millisekunden.
  - Kein Speicherbudget: Der Speicherbedarf eines Laufs wird vom Prozess `flutter_tester` bestimmt und ist für diese Tests nicht sinnvoll begrenzbar. Prüfbar per Review ist stattdessen: Jede Datei wird einzeln gelesen und nach der Suche verworfen, nichts wird zwischengespeichert. Im Speicher stehen nur der Inhalt der gerade geprüften Datei und die Befundliste.
  - Die Laufzeit der ganzen Suite steigt nicht messbar. Sie sinkt eher, weil Tests entfallen. Kein Lasttest nötig.
- **Sicherheit:**
  - Es gibt keine Eingaben aus untrusted Quellen und keine Änderung an App-Code, Berechtigungen oder Daten der Nutzer.
  - Datenklassen: Die lokalen Ordner enthalten interne Unterlagen, darunter Entwürfe der Erklärung, Exportunterlagen und Review-Notizen. Die Review-Notizen können einen Platzhalter für den Notfall-Schlüssel des Prüfkontos enthalten.
  - Kurzes Bedrohungsmodell (STRIDE) je Vertrauensgrenze:
    - *Grenze lokaler Arbeitsbaum → Repository (git):*
      - Information Disclosure: Lokale Unterlagen werden versehentlich mit `git add -A` veröffentlicht. Abgewehrt durch `.gitignore` (AC-024) und den Wächter-Test 2 (AC-002). Die Wirkung prüft AC-025.
      - Tampering bzw. absichtliches `git add -f`: nicht verhindert, bewusste Grenze. Der Wächter erkennt es nur über Verweise in Testquellen. `git ls-files -ci --exclude-standard` (AC-025 (c)) meldet eingecheckte Dateien, die ignoriert sein müssten.
      - Spoofing, Repudiation, DoS, Elevation of Privilege: nicht berührt.
    - *Grenze Test → `git`-Prozess (AC-025):*
      - Tampering bzw. Elevation of Privilege: Die Argumentliste ist fest, der Aufruf läuft über `Process.runSync` ohne Shell und ohne Werte aus Dateien. Die Befehle lesen nur (`check-ignore`, `ls-files`).
      - Denial of Service: Ein fehlendes oder hängendes `git` macht den Test rot bzw. lässt ihn am Zeitlimit von `flutter test` scheitern. Keine Wirkung auf App oder Daten.
    - *Grenze Test → temporärer Ordner (AC-005):*
      - Die Kontrolldatei wird mit `createTempSync` unter einem eindeutigen Namen angelegt und mit `addTearDown` gelöscht. Ihr Inhalt ist fest und enthält keine Geheimnisse. Unter `test/` wird nichts geschrieben.
    - *Grenze README → externe Website:*
      - Tampering bzw. Spoofing: Der Link zeigt auf die festen HTTPS-Adressen aus `privacy_policy_links.dart`, den einzigen Ort dieser URLs im Code. Der Test zu AC-028 bindet README und Code aneinander. Ob die Seite erreichbar und inhaltsgleich ist, prüft kein Test (Bestand, kein Netzwerk im Test nach STD-TEST-04).
  - In Repository, Issue und PR stehen keine Geheimnisse.
- **Dokumentation:**
  - Zu ändern sind:
    - `docs/ENTSCHEIDUNGEN.md` (E-116, statt eines ADR unter `docs/adr/` nach Projektkonvention);
    - `docs/STORE.md`, `README.md`, `docs/ARCHITEKTUR.md`, `docs/TESTPLAN_KONTAKTE.md`, `docs/KONTAKTE.md`, `docs/OFFEN.md`;
    - unter `User E2E Test/`: `Testplan_FamilyNexus.md` (1.67, P-112), `Checkliste_Geraetenachtests.md` und `Codetestplan_Offene_Issues.md`.
  - Kein TSDoc nötig, weil sich kein exportiertes Symbol ändert. Die Kopfkommentare der neuen Testdateien erklären das Warum (STD-DOC-05) und nennen Dateien nur mit Dateinamen ohne Ordner (Kommentarregel).
  - Kommentare in Testquellen beschreiben keine Prüfschritte dieses Laufs. Ausnahme ist der kurze Hinweis aus AC-003.
  - Einen CHANGELOG führt das Projekt nicht. Der Commit folgt Conventional Commits (`fix(test): …`).
  - Es gibt keine Nutzertexte, also keine l10n-Änderung.

## Teststrategie

- **Regressionstest (Unit, test-first, STD-TEST-02):**
  - Zuerst entstehen `test/tool/removed_paths_test.dart` (AC-001 bis AC-003, AC-005) und `test/tool/removed_paths_state_test.dart` (AC-012, AC-024 bis AC-028).
  - Jede Datei wird für sich auf `3016bd43` ohne weitere Änderung in einem Wegwerf-Worktree ausgeführt: Der Wächter ergibt `+2 -2`, die Zustandstests ergeben `+0 -6` (AC-004).
  - Danach folgt der Fix. Dann ergibt der Wächter `+4` und die Zustandstests `+6`.
- **Selbstprüfungen des Wächters (AC-003, AC-005):** Test 3 und Test 4 hängen nicht vom Fix ab und sind schon auf `3016bd43` grün. Ihre Rot-Fähigkeit belegt je eine einmalige lokale Gegenprobe, nicht eingecheckt:
  - Test 3: ein zusammenhängendes Präfix in einen Kommentar der Wächter-Datei einfügen ⇒ rot;
  - Test 4: die Selbstausnahme umkehren (`!=` statt `==`) ⇒ der Kontrollfall wird rot (Gegenbeispiel aus Befund standards B F-1);
  - Test 4: das Meldungsformat ändern ⇒ rot.
- **Negativ- und Grenzfälle des Wächters (AC-005, AC-002, AC-024):**
  - vorangestelltes `test/` ergibt keinen Treffer;
  - `play.google.com/store/apps` ergibt keinen Treffer;
  - ein Kommentar mit Präfix ergibt einen Treffer (Kontrolldatei; zusätzlich einmalig im Wegwerf-Worktree);
  - der eigene Pfad wird nicht gemeldet, ein fremder schon;
  - eine `.gitignore`-Zeile mit Leerraum am Rand: Test 2 toleriert sie, der Test zu AC-024 wird rot;
  - fehlt eine der zwei Zeilen, nennt die Meldung genau diese.
- **Zustandstests (AC-012, AC-024 bis AC-028):** Sie sind deterministisch und brauchen kein Netzwerk. Nur der Test zu AC-025 braucht `git`, das lokal und in der CI vorhanden ist (A-05). Rot-Gegenproben einmalig lokal:
  - eine der acht Dateien wieder anlegen;
  - eine Zeile des `.gitignore`-Abschnitts mit Leerzeichen am Ende versehen;
  - in E-116 eine Zeile `MARKE: x` einfügen;
  - im README einen Link auf einen Pfad unter `store/` setzen.
- **Ersatztests (Unit, AC-006 bis AC-010):** Jeder Ersatztest wird gegen den heutigen ARB-Stand grün ausgeführt. Rot-Gegenprobe je Test einmalig lokal, nicht eingecheckt:
  - einen Begriff in der erwarteten Liste verfälschen ⇒ rot;
  - für AC-008 eine zweite Adresse in einen Probetext einfügen ⇒ rot.
- **Gegenproben (AC-035 bis AC-037):**
  - Namensvergleich per `flutter test --reporter json` vor und nach je gekürzter Datei;
  - für `cash_book_claims_test.dart` gegen `96968b40` in einem Wegwerf-Worktree;
  - Beleg je gelöschter Datei als Liste.
- **Dokumentation (AC-029 bis AC-034, Teile von AC-026 bis AC-028):** Prüfung per Review und Grep: Vermerk vorhanden, keine überholten Sätze.
  - Mittelbar gebunden durch bestehende Tests, die grün bleiben müssen: `docs_consistency_test.dart`, `privacy_full_policy_link_test.dart`, `testplan_1_56_test.dart`, `architecture_contacts_test.dart`, `read_receipts_claim_test.dart`, `restore_chat_claim_test.dart`, `private_events_claim_test.dart` und der Kassenbuch-Test zu `docs/STORE.md`.
- **Pflichtteil:**
  - `flutter analyze` ohne Befunde (AC-038);
  - `flutter test` ganze Suite mit 0 fehlgeschlagenen Tests (AC-039);
  - CI-Job `build` auf dem PR grün.
  - Kein Matrix-Ablauf geändert, also kein `tool/e2e.sh`. Kein Plattform-Pflichtschritt, kein Lasttest (kein Budget mit Lastbezug).
- **STD-TEST-01 (Rückverfolgbarkeit):**
  - Tests mit AC-ID im Namen (Namensregel Q-01) gibt es für AC-001, AC-002, AC-003, AC-005, AC-006 bis AC-010, AC-012 und AC-024 bis AC-028.
  - **Ausnahme:** Für die reinen Beleg-AC gilt eine ausdrückliche Ausnahme von STD-TEST-01 (Regelkatalog `.quality/standards/STANDARDS.md`). Der Herausgeber hat sie am 12.12.2026 freigegeben (Option A). Sie betrifft AC-004, AC-011, AC-013 bis AC-023 und AC-029 bis AC-040.
    - Sie werden durch belegte Befehle mit Ausgabe (PR-Text bzw. Testbericht) und Review geprüft.
    - Der dauerhafte Hinweis im Wächter (AC-003) nennt die Ausnahme und schreibt diese AC-IDs einzeln aus.
    - Er ersetzt den Kommentarblock „Rückverfolgbarkeit #709“ und gilt nicht als Test.
  - **Entscheidung zu AC-026 (echter Test):**
    - `MARKE:`-Zeilen sind Freigabemarken, die `missingReleaseMarkers` auswertet.
    - Der Test in `architecture_contacts_test.dart` fängt nur Doppelungen bekannter Marken. Eine neue, fremde `MARKE:`-Zeile in E-116 fiele dort nicht auf.
    - Die Überschrift von E-116 ist billig und deterministisch prüfbar, so wie die Dokumentbindung in `docs_consistency_test.dart` und `testplan_1_56_test.dart`.
    - Der Wortlaut der Punkte (a) bis (f) bleibt Review. Ein Test auf Formulierungen wäre brüchig, ohne mehr Sicherheit zu bringen.
  - **Entscheidung zu AC-025 und AC-027 (echte Tests):** Beide stehen nicht in der freigegebenen Ausnahmeliste. Deshalb erhalten sie echte Tests, statt die Ausnahme ohne Freigabe zu erweitern.
    - AC-027: Hinweis in `docs/STORE.md`, Prüfung über feste Bezeichner.
    - AC-025: Wirkung per `git check-ignore --no-index` und `git ls-files -ci`.
  - **Ort der Zustandstests:** eine eigene Datei `test/tool/removed_paths_state_test.dart`, nicht im Wächter. Gründe:
    - Der Herausgeber legt für den Wächter genau vier Tests mit `+2 -2` ohne Fix fest. Zusätzliche Tests im Wächter würden diese Zählung ändern.
    - AC-001 begrenzt die Imports des Wächters auf `dart:io`. Der Test zu AC-028 braucht `PrivacyPolicyLinks`.
- **Teil-Belege in AC mit Test:** Wo ein AC mit Test zusätzlich einen Beleg verlangt (Lage und Unverändertheit in AC-012, AC-024, AC-027, AC-028; Inhalt in AC-026; v1-Befehle in AC-025), ist der Beleg Teil der Abnahme. Er braucht keine Ausnahme, weil das AC einen Test hat.

## Erwartete Änderungsbereiche

- **Gelöscht (8):** unter `test/store/` die Dateien `description_test.dart`, `privacy_policy_contact_test.dart`, `privacy_policy_notifications_test.dart`, `privacy_policy_parity_test.dart`, `release_notes_test.dart`, `review_notes_test.dart`, `store_wording_test.dart`, `contacts_drafts_test.dart`.
- **Gekürzt (10):**
  - `test/store/play_screenshots_test.dart`;
  - unter `test/l10n/`: `cash_book_claims_test.dart`, `terminology_test.dart`, `private_events_claim_test.dart`, `avatar_photo_claims_test.dart`, `metadata_claims_test.dart`, `privacy_summary_claims_test.dart`, `read_receipts_claim_test.dart`, `restore_chat_claim_test.dart`, `anniversaries_claim_test.dart`.
- **Erweitert (1):** `test/l10n/wording_test.dart`.
- **Nur Kommentar (2):** `test/architecture_contacts_test.dart`, `integration_test/store_screenshots_test.dart`.
- **Neu (3):** `test/tool/removed_paths_test.dart`, `test/tool/removed_paths_state_test.dart`, `test/l10n/notifications_claim_test.dart`.
- **Konfiguration (1):** `.gitignore`.
- **Dokumentation (10):** `docs/ENTSCHEIDUNGEN.md`, `docs/STORE.md`, `README.md`, `docs/ARCHITEKTUR.md`, `docs/TESTPLAN_KONTAKTE.md`, `docs/KONTAKTE.md`, `docs/OFFEN.md`, `User E2E Test/Testplan_FamilyNexus.md`, `User E2E Test/Checkliste_Geraetenachtests.md`, `User E2E Test/Codetestplan_Offene_Issues.md`.
- **Summe:** 35 Dateien.
  - Davon sind 8 Löschungen mit deutlich über 600 entfernten Zeilen.
  - Dazu kommen etwa 250 bis 350 neue oder geänderte Zeilen.
  - Kein `lib/`-Code.
  - `.quality/runs/<run>/` gehört dem Orchestrator und zählt nicht mit.

## Annahmen

- A-01 (aus v1): `flutter test` läuft mit dem Paketstamm als Arbeitsverzeichnis, wie alle vorhandenen Tests mit relativen Pfaden. Wächter und Zustandstests lesen deshalb relativ, und `git` läuft dort.
- A-02 (aus v1): Die Zahl 4950 stammt vom Stand `650d7aa8`. Weil sich `test/` seitdem nicht geändert hat, ist sie die Vorher-Referenz. Unterschiede durch die lokale Umgebung (4972) werden nach AC-039 begründet, nicht vorausgesetzt.
- A-03 (aus v1): Der Grep auf `3016bd43` findet genau 20 Dart-Dateien mit den fünf Präfixen, deckungsgleich mit Fassung 4. Weitere Dateiarten unter `test/` und `integration_test/` nennen die Präfixe nicht.
- A-04 (aus v1): Hinweis ohne Wirkung auf den Umfang. Der Text von `eventReadOnly` wird zusätzlich als Zeichenkette in `test/features/calendar_flow_test.dart` und `calendar_moderator_ui_test.dart` geprüft. Der Ersatztest aus AC-007 bleibt trotzdem, wie in der freigegebenen Lösung vorgesehen.
- A-05: `git` ist lokal und im CI-Job `build` vorhanden: `ubuntu-latest` mit `actions/checkout`, das `.git` anlegt, ohne Container. Das Projekt ruft in Tests schon externe Programme auf, z. B. `check_release_e2e_test.dart` und `web_smoke_lang_test.dart`.
- A-06: `Directory.systemTemp` ist beschreibbar (lokal und CI), wie schon für `material_ui_guard_test.dart`.

## Entscheidungen

- **Q-01** — beantwortet (aus v1; 12.12.2026, entschieden durch den Orchestrator, da die Sitzung headless ist; wird im Abschlussbericht dem Herausgeber genannt): Vorschlag angenommen.
  - Frage war: STD-TEST-01 verlangt die AC-ID im Testnamen. Die Lösung gibt die Namen der neuen Tests aber wörtlich vor, und das Projekt verwendet bisher keine AC-IDs in Testnamen.
  - Entscheidung: Neue Tests behalten den vorgegebenen Wortlaut und bekommen am Ende die AC-ID in Klammern. Beispiele: „#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)“, „E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)“.
  - Bestehende Testnamen werden nicht umbenannt, damit der Namensvergleich aus AC-036 stimmt. Das Suffix enthält keines der fünf Präfixe.
  - Begründung: im Einklang mit der freigegebenen Lösung und STD-TEST-01.
  - Eingearbeitet in die Namensregel am Anfang der Abnahmekriterien und in die Teststrategie (STD-TEST-01).
- **Q-02** — beantwortet (aus v1; 12.12.2026, entschieden durch den Orchestrator, gleiche Begründung wie Q-01; wird im Abschlussbericht dem Herausgeber genannt): Vorschlag angenommen.
  - Frage war, ob `Codetestplan_Offene_Issues.md` Zeile 37 vermerkt oder als Verlauf ausgenommen wird. Die Zeile betrifft #658 und verweist auf „Exportunterlagen (`docs/export-compliance/`) … eigenes Issue #684“.
  - Entscheidung: vermerken mit „Ordner seit #709 nur lokal beim Herausgeber“.
  - Begründung: Die Zeile beschreibt einen offenen Folgepunkt, keinen Verlauf. Der Hinweis der Prüfer zu Fassung 3 lässt ausdrücklich beide Varianten zu.
  - Eingearbeitet in AC-034.
- **Option A** — Entscheidung des Herausgebers vom 12.12.2026, verbindlich: eingearbeitet in Umfang, AC-003, AC-004, AC-005, AC-012, AC-024, AC-026, AC-028, AC-034, AC-039 und die Teststrategie.

## Offene Fragen

- Keine. Q-01 und Q-02 sind beantwortet, Option A ist entschieden.
- Zu AC-025 und AC-027 siehe die Entscheidung in der Teststrategie: echte Tests statt einer Erweiterung der Ausnahme.

## Änderungen gegenüber v1

- **Kontext:** Abschnitt „Fassung v2“ ergänzt, Entscheidung vom 12.12.2026 (Option A) ergänzt, lokale Vorher-Zahl `+4972 ~130 -70` (Exit 1) als erhoben aufgenommen.
- **Umfang:** Der Wächter hat vier Tests (2 Kerntests, 2 Selbstprüfungen) und einen kurzen Hinweis statt des Kommentarblocks. Neue Datei `removed_paths_state_test.dart` mit sechs Tests. Berichtigung des Kommentars in `play_screenshots_test.dart`. Out of Scope: keine Erweiterung der britischen Wortliste.
- **Namensregel:** Die Regel ist unverändert (Q-01). Ihr Geltungsbereich umfasst jetzt auch AC-003, AC-005, AC-012 und AC-024 bis AC-028. Neu ist die Literalregel für alle Testquellen.
- **Kommentarregel:** Neu ist die Vorgabe des Herausgebers „neue Kommentare nennen nur Dateinamen ohne Ordner“. Sie gilt für alle AC, die neue oder nachgezogene Kommentare vorgeben (AC-003, AC-006, AC-008, AC-012 und AC-024 bis AC-028, AC-013 bis AC-015, AC-018, AC-020). Unverändert verbleibende Dateinennungen sind ausgenommen (AC-023).
- **AC-001:** Testname mit Suffix festgelegt; als Kerntest bezeichnet.
- **AC-002:** Testname mit Suffix festgelegt; Verweis, dass AC-024 den genauen Wortlaut prüft.
- **AC-003:**
  - Ist jetzt echter Test 3 mit festem Namen statt Grep oder einmaligem Lauf.
  - Der Kopfkommentar beschreibt Test 4 richtig.
  - Der Kommentarblock ist ersetzt durch einen Hinweis von höchstens fünf Zeilen mit den 25 AC-IDs der Ausnahme. Befunde: standards B F-2, docs B F-3, standards A F-2.
- **AC-004:** Ohne Fix lautet die Zählung `+2 -2` (T1 und T2 rot, T3 und T4 grün), mit Fix 4 von 4. Dazu kommen Rot und Grün der Zustandstests (`+0 -6` bzw. `+6`). Der alte Rot-Beleg `+0 -2` gilt als Verlauf. Befund docs B F-1.
- **AC-005:** Ist jetzt echter Test 4. Neu ist der Kontrollfall mit einer Temp-Datei in `Directory.systemTemp` nach dem Muster von `material_ui_guard_test.dart`. Er prüft Befundfunktion, Meldungsformat und dass die Selbstausnahme nur die eigene Datei ausnimmt (Befund standards B F-1). Die Wegwerf-Probe läuft im Worktree (docs A F-5). Alle Beispiel-Zeichenketten mit einem der fünf Präfixe oder `/store/` sind im Quelltext aus Teilen zusammengesetzt, damit Test 3 grün bleibt.
- **AC-006 bis AC-010:** Die Testnamen sind ausdrücklich mit Suffix geschrieben, inhaltlich unverändert.
- **AC-011:** als Beleg gekennzeichnet, sonst unverändert.
- **AC-012:** Neuer Zustandstest (das Fehlen der acht Dateien). „Keine andere Datei gelöscht“ bleibt Beleg.
- **AC-013:** Neu ist die Berichtigung des Kommentars zur britischen Wortliste (Befund docs B F-4, standards A F-1, docs A F-3). Der reguläre Ausdruck bleibt unverändert. Der neue Kommentar und der Kopfkommentar nennen Dateien nur mit Dateinamen ohne Ordner (`wording_test.dart`, `play_captions.json`).
- **AC-014 bis AC-023:** inhaltlich unverändert; der Hinweis auf die Ausnahme von STD-TEST-01 steht im Vorspann.
- **AC-024:** Neuer Zustandstest: Wortlaut ohne Toleranz, zusammenhängend, je Zeile genau einmal. Lage und Unverändertheit bleiben Beleg. Deckt den Befund zur Leerraum-Toleranz ab (security A/B INFO).
- **AC-025:** Neuer Zustandstest mit `git check-ignore --no-index` und `git ls-files -ci`. `--no-index` macht die Negativprüfung für eingecheckte Dateien wirksam. Die v1-Befehle bleiben zusätzlich Beleg. Grund: AC-025 steht nicht in der Ausnahmeliste.
- **AC-026:**
  - Neuer Zustandstest: Überschrift genau einmal mit `#709`, keine `MARKE:`-Zeile, Nennung von `.gitignore` und des Wächters.
  - Inhalt (a) bis (f) bleibt Review. (a) nennt zusätzlich die Entscheidung vom 12.12.2026, (c) die Zustandstests.
  - (f) zählt Kern und Selbstprüfungen. Testnamen stehen sinngemäß oder mit Suffix (docs B F-6).
- **AC-027:**
  - Der Hinweis nennt zusätzlich `privacyPublisherBody` (Befund docs B F-5) und `#709`.
  - Neuer Zustandstest auf den Hinweis.
  - Die Unverändertheit belegt `git diff --numstat` mit 0 gelöschten Zeilen.
  - Grund: AC-027 steht nicht in der Ausnahmeliste.
- **AC-028:** Neuer Zustandstest: kein Linkziel unter `store/`, beide Adressen aus `PrivacyPolicyLinks`. Das Muster ist ausgeschrieben: `\]\(\s*(\./|/)?store/`, Leerraum nur zwischen `](` und dem Linkziel. Der Halbsatz in „## Release“ bleibt Review.
- **AC-029:** unverändert.
- **AC-030:** Die Auslöseliste für den Vermerk nennt zusätzlich `store/metadata/…` und `store/privacy/…`. So deckt sie die schon genannten Stellen `docs/KONTAKTE.md` Zeile 58 und 538 ab, die keinen der bisherigen Auslöser enthalten. Die Liste der Stellen ist unverändert.
- **AC-031 bis AC-033:** unverändert.
- **AC-034:** Die neue Zeile #709 nennt beide Testdateien: Wächter mit 2 Kerntests und 2 Selbstprüfungen, dazu 6 Zustandstests. Testnamen stehen sinngemäß.
- **AC-035 bis AC-037:** unverändert.
- **AC-038:** Die neuen Dateien unter `test/tool/` sind ausdrücklich genannt.
- **AC-039:** Die Vorher-Zahl `+4972 ~130 -70` gilt als erhoben. Die Differenz rechnet mit 4 Wächter-Tests und 6 Zustandstests statt mit 2 Wächter-Tests.
- **AC-040:** Klarstellung zum Zustandstest von AC-012. Neu: Verbot, sich bei fehlender Umgebung zu überspringen. Neu sind auch die zwei Pflichtangaben im PR-Text: Abweichung beim Sprintplan (PR #739) und die mit dem Merge überholte Zeile 12 des Sprintplans.
- **NFR:** Budget je Testdatei festgelegt, nur als Laufzeit der Tests mit Messweg über den JSON-Reporter. Das Speicherbudget aus v1 („unter 100 MB“) entfällt, weil es ohne Messweg nicht prüfbar ist; an seine Stelle tritt die per Review prüfbare Regel „jede Datei einzeln lesen, nichts zwischenspeichern“. STRIDE um die Grenzen `git`-Prozess und temporärer Ordner ergänzt. Regel gegen Lauf-Protokolle in Kommentaren. Kopfkommentare der neuen Testdateien folgen der Kommentarregel.
- **Teststrategie:** Rot und Grün beider Dateien. Gegenproben für T3, T4 und die Zustandstests. Ausnahme von STD-TEST-01 mit Freigabe des Herausgebers. Begründete Entscheidungen zu AC-025, AC-026, AC-027 und zum Ort der Zustandstests.
- **Erwartete Änderungsbereiche:** Neu sind jetzt 3 Dateien, Summe 35.
- **Annahmen:** A-05 (`git` vorhanden) und A-06 (Temp-Ordner) sind neu.

### Hinweise für den Entwurf (keine Anforderung)

- Die verworfene Alternative „Kontrollfall mit Temp-Datei“ in design.md ist zu berichtigen. Das Vorbild nutzt `Directory.systemTemp`, nicht `test/` (standards B F-1).
- Die Angabe zur Lint-Konfiguration ist zu berichtigen: flutter_lints plus die Regeln und strict-Optionen aus `analysis_options.yaml` (standards B F-3).
- Index-Stand und Reihenfolge Schritt 2 sind nachzuziehen. Die Wächter-Datei ist gestaged (`A`) und wird nach der Überarbeitung neu gestaged (standards B F-4).
- O-6, O-7 und O-8 des Entwurfs sind durch Option A entschieden und als entschieden zu führen (docs B F-1, F-2).
- Die vollständige Liste entfallener Zusicherungen gehört in den PR-Beleg (AC-035), einschließlich US-Englisch der Erklärung (#326), Website-Datenspeicher (#486) und PNG-Metadaten der Store-Bilder. E-116 (b) bleibt bei den sieben Punkten (docs A F-4, security A INFO).
- Rot-Gegenproben und die Wegwerf-Probe laufen in einem Worktree, nicht im Arbeitsbaum (docs A F-5).

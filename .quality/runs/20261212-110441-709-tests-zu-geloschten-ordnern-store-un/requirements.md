# Anforderung: #709 Tests zu gelöschten Ordnern `store/` und `docs/export-compliance/` entfernen, Wächter und `.gitignore`

## Kontext

**Ziel:** `main` wieder grün machen. `flutter test` scheitert, weil 18 Testdateien aus Ordnern lesen, die nicht mehr im Repository liegen. Gleichzeitig soll ein Wächter verhindern, dass Testquellen wieder auf diese Ordner verweisen oder die Ordner versehentlich eingecheckt werden.

**Grundlage:** GitHub-Issue #709. Maßgeblich ist Lösung Fassung 5 (11.12.2026). Sie ergänzt Fassung 4 (10.12.2026), die vollständig gilt, soweit Fassung 5 sie nicht ersetzt (Abschnitt „Ebenfalls geändert“). Die „Hinweise der Prüfer für die Umsetzung“ zu Fassung 3 und zu Fassung 5 gelten beide. Dazu kommen die verbindlichen Vorgaben des Herausgebers für diesen Lauf (siehe Umfang).

**Ursache (belegt):**
- `4e5ee067` löscht `docs/export-compliance/` (5 Dateien), `650d7aa8` löscht `store/` (120 Dateien). `git ls-files store docs/export-compliance` ist leer.
- Auf dem Repository-Stand `3016bd43` (Branch `fix/709-tests-geloeschte-ordner`) nennen 20 Dart-Dateien unter `test/` und `integration_test/` eines der fünf Präfixe `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`. Das sind 18 lesende Testdateien und zwei Kommentarstellen (`test/architecture_contacts_test.dart`, Kopfkommentar „`store/privacy` und den App-Texten stützt sich darauf“; `integration_test/store_screenshots_test.dart`, Kommentar „Siehe store/screenshots/README.md …“). Belegt mit Grep in dieser Analyse.
- CI-Lauf 48256372501 (Stand `650d7aa8`): 4950 bestanden, 70 fehlgeschlagen. Alle 70 scheitern an einer fehlenden Datei oder einem fehlenden Ordner: 52 mit `PathNotFoundException`, 18 mit `expect(…existsSync(), isTrue)`, davon 17 in `play_screenshots_test.dart` und 1 in `store_wording_test.dart` (Hinweis der Prüfer 2 zu Fassung 3).
- Sieben Dateien lesen schon beim Laden (in `main()` oder in einem `group`-Rumpf) und fallen ganz aus, darunter `test/l10n/cash_book_claims_test.dart`: Gruppe „Store-Datenschutzerklärung“, `File('store/privacy/privacy-policy.de.md')` im Gruppenrumpf.
- Seit `bedc3825`, dem Stand der Lösung, haben sich `test/`, `integration_test/`, `docs/` (außer `docs/qg-auftraege-*.md`), `README.md`, `User E2E Test/` und `.gitignore` nicht geändert (Vorgabe des Herausgebers). Zeilenangaben unten heißen „heute Zeile N“ und sind zusätzlich über den Inhalt verankert (Testname oder zitierter Text).

**Entscheidungen des Herausgebers:**
- 09.12.2026: Das Löschen ist Absicht. „Die Tests entfallen mit den Dateien.“
- 10.12.2026: `docs/export-compliance/` bleibt nur lokal und wird über `.gitignore` ausgeschlossen.
- 11.12.2026 (R2 in #636): Store-Texte, Release Notes und Datenschutzerklärung bleiben ebenfalls nur lokal. Nach außen maßgeblich ist die veröffentlichte Erklärung (`lib/domain/privacy_policy_links.dart`).

**Grundsatz:** Es entfällt genau das, was eine gelöschte Datei liest. Jede Zusicherung, die ohne die gelöschten Dateien auskommt, bleibt. Das gilt für App-Texte, `docs/STORE.md`, `README.md`, `Concept.md` und `tool/preview/`. Kein Test wird übersprungen, gelockert oder auf „Datei fehlt, dann grün“ umgestellt. Das Entfernen ist eine ausdrückliche Entscheidung des Herausgebers und keine Abschwächung im Sinne von STD-TEST.

**Betroffene Komponenten:** Testquellen unter `test/store/`, `test/l10n/`, `test/tool/`, `test/architecture_contacts_test.dart`, `integration_test/store_screenshots_test.dart`; `.gitignore`; Dokumentation unter `docs/`, `README.md`, `User E2E Test/`. Kein App-Code unter `lib/`.

## Umfang

- **In Scope:**
  - 8 Testdateien ganz löschen.
  - 10 Testdateien kürzen.
  - 2 Kommentarstellen anpassen.
  - Ersatztests für die Zusicherungen anlegen, die keine gelöschte Datei lesen. Das sind die vier Ausnahmen aus Fassung 3, Abschnitt 2.1, und die Ersatztests aus 2.2.
  - Neuer Wächter `test/tool/removed_paths_test.dart` mit zwei Tests.
  - `.gitignore`: zwei Zeilen in einem neuen Abschnitt.
  - Dokumentation nach Fassung 4/5, 2.6, außer dem Sprintplan.
  - Belege nach Fassung 4/5, Abschnitt 3.
- **Out of Scope:**
  - `Sprint/sprint_1.3.md` bleibt unverändert (Vorgabe des Herausgebers: Der Sprintplan ist neu gefasst und enthält R2 und D1 schon). Alle Sprintplan-Änderungen aus Fassung 4/5 entfallen.
  - `tool/`, `.github/`, `.claude/`, `.quality/`, `.githooks/` bleiben unverändert, ebenso Lint-, Test- und Build-Konfiguration. Insbesondere bleiben `tool/make_icons.py`, `tool/preview/compose_store_images.py`, `tool/preview/play_captions.json`, `tool/set_export_compliance.sh` und `tool/build_export_pdfs.py` unverändert.
  - `.github/workflows/release.yml:498` und `.claude/agents/review-consistency.md:19` bleiben beim Herausgeber.
  - Lokale Ordner `store/` und `docs/export-compliance/` sowie lokale, nicht eingecheckte Änderungen (z. B. `tool/build_export_pdfs.py`) werden nicht angefasst und nicht gestaged.
  - Gelöschte Dateien werden nicht wiederhergestellt, auch nicht als Testdaten.
  - Kein Ersatz für den Abgleich zwischen App-Text und Erklärung.
  - Ältere Dokumente bleiben als Verlauf unverändert: `Sprint/` allgemein, `docs/release-reviews/`, `User E2E Test Report/`, ältere Release-Tests, `docs/WHATSAPP_KONTAKTE*.md`, ältere Einträge in `docs/ENTSCHEIDUNGEN.md`, die Testplan-Zeilen P-93, P-111 und die Versionshistorie-Zeile mit „Store-Fassung“ (heute Zeile 895).
  - `docs/qg-auftraege-*.md` (Reihenfolge der Aufträge) ist Sache des Herausgebers.
  - Die Kommentare in #684, #685, #563 und #636 mit Verweis auf #709 entstehen nach dem Merge und sind nicht Teil dieses Laufs.
  - `test/store/docs_consistency_test.dart` und `test/features/settings_recommend_test.dart` (nennt nur `play.google.com/store/apps`) bleiben unverändert.
- Der Umfang bleibt im Verhältnis zum Ticket. Zusätzliche Befunde aus der Analyse stehen als offene Frage Q-xx oder unter Out of Scope.

## Abnahmekriterien

**Namensregel für neue Tests (Q-01, beantwortet):** Die in AC-001, AC-002 und AC-006 bis AC-010 vorgegebenen Testnamen behalten ihren Wortlaut und erhalten am Ende ein Leerzeichen und die AC-ID in Klammern, z. B. „#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)“ oder „E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)“. Bestehende Testnamen werden nicht umbenannt (Namensvergleich AC-036). Der Suffix enthält keines der fünf Präfixe.

### Wächter (Regressionstest)

- **AC-001** – Wächter-Test 1: Testquellen ohne die fünf Präfixe
  - Gegeben ist die neue Datei `test/tool/removed_paths_test.dart`. Sie importiert neben `flutter_test` nur `dart:io`.
  - Wenn der erste Test läuft, liest er rekursiv alle Dateien `*.dart` unter `test/` und `integration_test/`, nimmt sich selbst aus und sucht die fünf Zeichenfolgen `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`.
  - Dann ist er genau dann grün, wenn keine Datei eine dieser Zeichenfolgen enthält. Kommentare zählen mit.
  - Ein Vorkommen, dem unmittelbar `test/` vorangeht, zählt nicht als Treffer. Beispiel: `test/store/privacy_policy_x_test.dart` zählt nicht, `'store/privacy/x.md'` zählt.
  - Die Fehlermeldung nennt jede betroffene Datei (Pfad relativ zum Repository), das getroffene Muster und `#709`. Sie gibt den Hinweis, Verweise auf frühere Dateien nur mit Dateinamen ohne Ordner zu schreiben.
  - Der Testname enthält keine der fünf Zeichenfolgen, z. B. „#709 Testquellen verweisen nicht auf entfernte Ordner“.
- **AC-002** – Wächter-Test 2: `.gitignore` schließt beide Ordner aus
  - Gegeben ist `.gitignore` in der Wurzel des Repositorys.
  - Wenn der zweite Test läuft (Name sinngemäß „#709: die Ordner der Store-Texte und der Exportunterlagen sind in .gitignore ausgeschlossen“, ohne eines der fünf Präfixe), dann ist er genau dann grün, wenn `.gitignore` je eine Zeile enthält, die nach Abschneiden von Leerraum genau `/store/` bzw. genau `/docs/export-compliance/` lautet.
  - Bei Fehlen nennt die Meldung jede fehlende Zeile und `#709`.
  - Der Test liest nur `.gitignore`. Er prüft nicht, ob die Ordner lokal vorhanden sind, und ein lokaler Ordner stört ihn nicht.
- **AC-003** – Selbstschutz des Wächters
  - Gegeben ist der Quelltext von `removed_paths_test.dart`.
  - Dann ist jedes der fünf Suchmuster und jede der zwei erwarteten `.gitignore`-Zeilen im Quelltext aus zwei Teilen zusammengesetzt. Keine der fünf Zeichenfolgen und keine der Zeilen `/store/` bzw. `/docs/export-compliance/` steht als ein Literal im Quelltext.
  - Folge: Würde die Selbstausnahme entfernt, bliebe Test 1 auf dem Stand mit Fix grün. Belegt durch einen lokalen Lauf mit auskommentierter Selbstausnahme oder durch Grep, dass die Datei keine der Zeichenfolgen enthält.
- **AC-004** – Rot ohne Fix, grün mit Fix
  - Gegeben ist Stand `3016bd43` plus nur die neue Datei `test/tool/removed_paths_test.dart`.
  - Wenn `flutter test test/tool/removed_paths_test.dart` läuft, dann sind beide Tests rot.
  - Test 1 nennt die 20 Dateien aus dem Kontext: 18 lesende Testdateien und die zwei Kommentarstellen.
  - Test 2 nennt beide fehlenden Zeilen.
  - Mit vollständigem Fix ist derselbe Befehl grün, 2 von 2 bestanden. Beide Läufe sind mit Ausgabe belegt.
- **AC-005** – Grenzfälle des Musters
  - Dann treffen folgende Vorkommen auf dem Stand mit Fix keinen Test-1-Treffer:
    - `https://play.google.com/store/apps/…` (heute in `test/features/settings_recommend_test.dart`),
    - Pfade wie `test/store/docs_consistency_test.dart`,
    - der Ordner `test/store/` selbst.
  - Ein in einer Wegwerf-Kopie eingefügter Kommentar `// store/privacy/x.md` in einer beliebigen Datei unter `test/` macht Test 1 rot, mit genau dieser Datei in der Meldung. Belegt durch einen einmaligen lokalen Lauf, nicht eingecheckt.

### Ersatztests (Zusicherungen ohne gelöschte Datei)

- **AC-006** – `privacy5Body` zu den Meldungen (Ausnahme 2, aus `privacy_policy_notifications_test.dart`, Test „Begriffe der In-App-Fassung (privacy5Body) stehen auch im Store-Abschnitt 6“)
  - Gegeben ist die neue Datei `test/l10n/notifications_claim_test.dart`. Sie liest `lib/l10n/app_de.arb` und `lib/l10n/app_en.arb`.
  - Dann enthält sie je Sprache genau einen Test „#296, E-88: privacy5Body nennt Meldungen zu Chat und Einkauf, ‚ohne Absender‘ und die Zahl am App-Symbol“. Er prüft, dass `privacy5Body` jeden der fünf Begriffe enthält:
    - de: „Neue Nachrichten“, „Einkaufszettel“, „ohne Absender“, „App-Symbol“, „auf Mobilgeräten können sie im Hintergrund ausbleiben“;
    - en: “New messages”, “shopping list”, “without sender”, “app icon”, “on mobile devices they may not arrive in the background”.
  - Fehlt ein Begriff, nennt die Meldung Sprache und Begriff.
  - Kommentare der Datei nennen Herkunftsdateien nur mit Dateinamen ohne Ordner.
- **AC-007** – `eventReadOnly` nennt Moderatoren (Ausnahme 3, aus `release_notes_test.dart`, heute Zeile 184)
  - Gegeben ist `test/l10n/wording_test.dart`.
  - Dann enthält die Datei einen neuen Test „E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine“. Er prüft `eventReadOnly` der deutschen Lokalisierung, also die vorhandene Variable `de` (heute Zeile 19) oder gleichwertig `AppLocalizationsDe()`, mit `contains('Moderatoren')`. Geprüft wird wie bisher nur Deutsch.
  - Alle übrigen Tests der Datei bleiben unverändert, mit Namen und Erwartungen.
- **AC-008** – `privacyPublisherBody` ohne Abgleich mit der Erklärung (`privacy_summary_claims_test.dart`)
  - Gegeben ist `test/l10n/privacy_summary_claims_test.dart`.
  - Dann ersetzt je Sprache ein Test „privacyPublisherBody: nicht leer, genau eine E-Mail-Adresse, sie steht je ARB genau einmal“ den Test „privacyPublisherBody: Name, Anschrift und E-Mail wie in der Erklärung“ (heute Zeile 75). Er prüft:
    - (a) `privacyPublisherBody` ist nach `trim()` nicht leer;
    - (b) das Muster `[\w.+-]+@[\w-]+(\.[\w-]+)+` hat im Text genau einen Treffer;
    - (c) dieser Treffer kommt im Rohtext von `lib/l10n/app_<lang>.arb` genau einmal vor.
  - Grenzfall: Bei zwei Adressen im Text oder bei einer Adresse, die zweimal im ARB steht, ist der Test rot.
  - Der Helfer `_publisher` (heute Zeile 16–30) entfällt.
  - Der Kopfkommentar (heute Zeile 6–7) sagt, dass der Abgleich mit der Erklärung seit #709 entfällt, ohne eines der fünf Präfixe.
- **AC-009** – Selbstprüfung des Begriffsmusters (`terminology_test.dart`)
  - Gegeben ist die Gruppe „#659: die Matrix-ID einer Person heißt „Benutzer-ID“ / “user ID”“.
  - Dann enthält sie einen neuen Test „6 der gewählte Begriff ist in beiden Sprachen erlaubt“ mit genau den beiden Erwartungen aus dem bisherigen Test 5 (heute Zeile 210–211):
    - `rejectedDe.hasMatch('Deine Benutzer-ID sieht so aus.')` ist `false`;
    - `rejectedEn.hasMatch('Your user ID looks like this.')` ist `false`.
- **AC-010** – Reihenfolge der Play-Bilder (`play_screenshots_test.dart`)
  - Dann gibt es einen eigenen Test „#349 die Reihenfolge beginnt mit den vier Funktionen des Issues“ mit genau der Erwartung aus heute Zeile 87: Die ersten vier Einträge von `_expected` ohne Nummer und Endung sind `['kalender', 'chat', 'einkauf', 'datenschutz']`.
- **AC-011** – Ausnahmen 1 und 4 ohne neuen Test
  - Dann bleiben `test/features/privacy_sections_test.dart` und seine Tests unverändert. Sie decken den Ein-Zweig (Ausnahme 1, aus `contacts_drafts_test.dart`, Test „mit eingeschaltetem Bereich enthält die In-App-Erklärung die Sektion …“) und den Aus-Zweig (Ausnahme 4, Test „Kernsätze fehlen in … (aus)“) der In-App-Erklärung ab. Im Beleg (AC-035) ist das mit Testnamen und Zeilen belegt.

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
  - Keine andere Datei unter `test/store/` wird gelöscht.

### Gekürzte Testdateien (je Datei)

Allgemein für AC-013 bis AC-022: Jeder Test, der nicht als entfallend genannt ist, bleibt mit unverändertem Namen und unveränderten Erwartungen bestehen. Neue und nachgezogene Kommentare enthalten keines der fünf Präfixe.

- **AC-013** – `test/store/play_screenshots_test.dart`
  - Entfallen:
    - die beiden Gruppen „#349 Play-Bilder de-DE“ und „#349 Play-Bilder en-US“ (je 8 Tests zur Laufzeit);
    - im Test „#349 DE und EN sind verschiedene Bilder, die Reihenfolge beginnt …“ der Bildvergleich (heute Zeile 81–86). Der Test selbst wird durch AC-010 ersetzt;
    - die dann ungenutzten `_locales`, `_maxBytes`, `_dir`, `_chunks` und der Import `dart:typed_data`.
  - Bleiben: Gruppe „#349 Überschriften (tool/preview/play_captions.json)“ (16 Tests zur Laufzeit), Gruppe „#349 Aufnahmedaten sind erfunden …“ (2 Tests) und `_expected`.
  - Der Kopfkommentar (heute Zeile 7) nennt den Pfad der Bilder nicht mehr. Der Kommentar „Liste wie in test/store/store_wording_test.dart“ (heute Zeile 100) verweist nicht mehr auf die gelöschte Datei.
- **AC-014** – `test/l10n/cash_book_claims_test.dart`
  - Entfallen:
    - die Gruppe „Store-Datenschutzerklärung“ (heute Zeile 99–144, 3 Tests);
    - der Test „solange das Kassenbuch gesperrt ist, nennen weder Beschreibung noch Release-Notes noch Store-Metadaten die Funktion“ (heute Zeile 154–162);
    - der Import `package:family_nexus/domain/cash_book.dart`.
  - Bleiben: alle übrigen Tests mit unverändertem Namen, ausdrücklich auch „accountDeleteBody bleibt frei von „Matrix-ID“ (wording_test), die Wortlisten des Stores gelten auch hier“, „docs/STORE.md: Kassenbuch-Zeile …“ und „logoutBody: …“. `_flat` bleibt.
  - Der Kopfkommentar (heute Zeile 10, „App und Store … Wächter für die Store-Texte, solange die Funktion gesperrt ist“) beschreibt den neuen Inhalt.
  - Die Datei lädt wieder, ihre Tests laufen grün.
- **AC-015** – `test/l10n/terminology_test.dart`
  - Entfallen: der Test „Store-Beschreibungen: kein „Wiederherstellungsschlüssel“ / „recovery key““ (heute Zeile 38) und der Test „5 Store-Beschreibungen und Release Notes: kein verworfener Personenbegriff“ (heute Zeile 181–212). Ersatz für die Selbstprüfung: AC-009.
  - Bleiben: die sieben übrigen Tests zur Laufzeit. `dart:io` bleibt.
  - Der Kommentar „Der Store-Test prüft nur …“ (heute Zeile 64–66) ist nachgezogen.
- **AC-016** – `test/l10n/private_events_claim_test.dart`
  - Dann enthält `_files` genau `lib/l10n/app_de.arb`, `lib/l10n/app_en.arb`, `README.md` und `Concept.md`. Die sechs Einträge zu den Store-Beschreibungen (heute Zeile 23–28) entfallen.
  - `_forbidden` und die zwei ARB-Tests bleiben unverändert.
- **AC-017** – `test/l10n/avatar_photo_claims_test.dart`
  - Entfallen: im Test mit den Dokumenttupeln (heute Zeile 136) die zwei Tupel zu den Exportunterlagen (heute Zeile 149–150) und der Test „Store-Datenschutzerklärungen …“ (heute Zeile 159) ganz.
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
  - In `integration_test/store_screenshots_test.dart` nennt der Kommentar (heute Zeile 10) nur noch `tool/preview/README.md`.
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
  - Keine andere Zeile von `.gitignore` ändert sich.
- **AC-025** – Wirkung belegt
  - Wenn `git check-ignore -v store/graphics/x.png docs/export-compliance/x.md` läuft, dann nennt die Ausgabe für beide Pfade `.gitignore` mit der jeweiligen neuen Zeile.
  - `git check-ignore -v test/store/play_screenshots_test.dart lib/data/platform/store_launcher.dart` gibt nichts aus und endet mit Exit-Code 1.
  - `git ls-files -ci --exclude-standard` ist leer.

### Dokumentation

- **AC-026** – `docs/ENTSCHEIDUNGEN.md`, neuer Eintrag E-116
  - Dann steht am Ende ein Eintrag `## E-116 …` (2026-12-12, Issue #709, Entscheidungen des Herausgebers) im Format der vorhandenen Einträge. Er enthält:
    - (a) Die Entscheidungen vom 09.12., 10.12. und 11.12.2026 (R2 in #636): `store/` und `docs/export-compliance/` liegen nur lokal beim Herausgeber und sind in `.gitignore` ausgeschlossen. Nach außen maßgeblich ist die veröffentlichte Datenschutzerklärung (Adressen in `lib/domain/privacy_policy_links.dart`). Die Wächter entfallen mit den Dateien.
    - (b) Die Liste „kein Test prüft mehr“ mit den sieben Punkten aus Fassung 4, 2.6:
      1. Gleichlauf der deutschen und englischen Erklärung;
      2. Abgleich der Erklärung mit den App-Texten (mit den dort genannten Themen);
      3. Store-Beschreibungen und Release Notes gegen den Code;
      4. Review-Notizen;
      5. Play-Bilderpaket;
      6. Exportunterlagen nennen das Avatar-Foto;
      7. Übernahme der Kontakt-Entwürfe.

      Dazu ausdrücklich: Name, Anschrift mit Land und Kontaktadresse des Herausgebers im App-Text werden nicht mehr gegen eine Quelle geprüft. Der Ersatztest bindet nur „genau eine E-Mail-Adresse“.
    - (c) „Weiter geprüft“: App-Texte (alle `privacy*`-Zusicherungen der Claim-Tests, `privacy5Body` zu den Meldungen, `eventReadOnly`), `docs/STORE.md`, `README.md`, `Concept.md`, die Play-Überschriften.
    - (d) Antworten auf die drei Fragen des Issues:
      1. Ablageort: nur lokal, wie unter (a);
      2. kein Ersatz für den Abgleich zwischen App-Text und Erklärung;
      3. Werkzeuge bleiben im Repository unverändert, `tool/build_export_pdfs.py` liest den lokalen Ordner.
    - (e) Ältere Einträge mit Verweisen auf diese Pfade oder Tests beschreiben den damaligen Stand und werden nicht nachgezogen.
    - (f) Der Wächter `test/tool/removed_paths_test.dart` mit seinen Grenzen, im Wortlaut nach Fassung 5, „Ebenfalls geändert“ Nr. 1 und 2.
  - Der Eintrag enthält keine Zeile, die mit `MARKE: ` beginnt. Sonst bricht `test/architecture_contacts_test.dart`, Test „Freigabemarken … genau einmal“.
  - Der Eintrag enthält keinen der Sätze, die Fassung 5 als überholt nennt, etwa „Ablageort nicht entschieden“ oder „`.gitignore` nimmt `store/` nicht aus“.
- **AC-027** – `docs/STORE.md`
  - Dann steht direkt unter der Überschrift „# Veröffentlichung in Google Play und App Store“ ein Hinweis. Er sagt:
    - `store/` und `docs/export-compliance/` liegen seit dem 09.12.2026 nicht mehr im Repository, sondern nur lokal beim Herausgeber, und sind in `.gitignore` ausgeschlossen (Verweis auf E-116);
    - die Pfadangaben im Dokument beschreiben den lokalen Ablageort;
    - die im Dokument genannten Tests zu diesen Dateien sind entfallen;
    - nach außen ist die veröffentlichte Datenschutzerklärung auf der Website maßgeblich, „(maßgeblich)“ bei der deutschen Erklärung bezieht sich nur noch auf die lokale Vorlage;
    - `tool/make_icons.py` und `tool/preview/compose_store_images.py` schreiben ihre Ausgaben unter `store/` lokal, eingecheckt wird davon nichts.
  - Der übrige Text bleibt Zeichen für Zeichen unverändert. Dazu gehören die von Tests verlangten Wendungen, unter anderem beide Website-Adressen in Backticks und die Kassenbuch-Zeile.
- **AC-028** – `README.md`
  - Im Abschnitt „## Release“ ist der Halbsatz „contents of the listings under `store/`“ gestrichen (heute Zeile 151). Der Satz bleibt grammatisch vollständig.
  - Im Abschnitt „## Own server, privacy“ zeigt der Link auf die Erklärung (heute Zeile 157) nicht mehr auf eine Datei unter `store/`. Er wird durch je einen Link auf die deutsche (`https://familynexus.inneso.de/datenschutz.html`) und die englische Fassung (`https://familynexus.inneso.de/en/datenschutz.html`) ersetzt. Das sind dieselben Adressen wie in `lib/domain/privacy_policy_links.dart`.
  - Der übrige Text bleibt. Die Tests `docs_consistency_test.dart` (README-Tests, heute Zeile 41 und 176) und `private_events_claim_test.dart` (verbotene Wendungen) bleiben grün.
- **AC-029** – `docs/ARCHITEKTUR.md`
  - Im Abschnitt „## Kontakte und Gruppen“ (heute Zeile 119) ist der Halbsatz „die Store-Texte und die Datenschutzerklärung sind übernommen (`store/metadata/`, `store/privacy/`), `store/drafts/1.3.0-kontakte/` ist nur noch der Entwurfsstand (…)“ ersetzt durch „die Store-Texte und die Datenschutzerklärung liegen nicht mehr im Repository (#709)“.
  - Der Abschnitt enthält weiter „Grenzen“ und „freigeschaltet“. Er enthält weder „in Entwicklung“ noch „liegen als Entwurf“ noch „ContactFlags.enabled == false“. Die Gruppe „ARCHITEKTUR.md folgt dem Code (#657)“ bleibt grün.
- **AC-030** – `docs/TESTPLAN_KONTAKTE.md` und `docs/KONTAKTE.md`
  - An den Stellen, die `store/drafts/…`, `contacts_drafts_test`, `release_notes_test`, `privacy_policy_parity_test` oder `review_notes_test` nennen, steht der Vermerk „entfällt seit #709 (Dateien und Tests nicht mehr im Repository)“. Heute ist das `docs/TESTPLAN_KONTAKTE.md` Zeile 101, 104, 105 und `docs/KONTAKTE.md` Zeile 58, 536, 538.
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
      - (b) die Erwartung zum Stand bezieht sich auf die veröffentlichte Erklärung (Adressen aus `lib/domain/privacy_policy_links.dart`), und der Tester notiert den dort angegebenen Stand, statt ein Datum vorauszusetzen;
      - (c) „Name, Anschrift und E-Mail … wie in der Store-Fassung“ gilt gegen die veröffentlichte Erklärung.
      - Ist die Seite nicht abrufbar, gilt der Teil als nicht getestet.
    - **I-34** (heute Zeile 387): wie B-19 (b).
    - **Abdeckungsmatrix** (heute Zeile 502 und 567, Verweise auf G-03): derselbe Vermerk „entfallen (#709)“.
  - P-93, P-111 und die Versionshistorie-Zeile mit „Store-Fassung“ (heute Zeile 717, 733, 895) bleiben unverändert.
  - `test/docs/testplan_1_56_test.dart` bleibt grün.
- **AC-033** – `User E2E Test/Checkliste_Geraetenachtests.md`
  - Im Punkt #119 K6 (heute Zeile 58) trägt der Teil „Entwürfe in `store/drafts/1.3.0-kontakte/` … übernehmen“ den Vermerk „entfällt seit #709“. Die übrigen Teile des Punkts bleiben.
- **AC-034** – `User E2E Test/Codetestplan_Offene_Issues.md`
  - Eine neue Zeile #709 (in Gruppe A) nennt als Code-Test `test/tool/removed_paths_test.dart` mit beiden Tests: Testquellen ohne die fünf Präfixe und die zwei `.gitignore`-Zeilen. Pflichtteil `flutter analyze`, `flutter test`; kein Matrix-Ablauf, daher kein `tool/e2e.sh`. Plattform-Pflichtschritt: keiner.
  - Die „Stand:“-Zeile (heute Zeile 3) ist um den Eintrag #709 mit Datum 2026-12-12 ergänzt.
  - An den Zeilen, die einen gelöschten Test oder Pfad nennen (heute Zeile 28, 38, 39, 40, 44, 56, 57, 61, 62, 88, 89, 128), steht „Test seit #709 entfallen“. Bei Zeilen mit mehreren Tests steht der Vermerk nur am betroffenen Test.
  - In Zeile 61 (`play_screenshots_test.dart`) steht „Bildprüfung entfallen, Überschriften und Aufnahmedaten bleiben“.
  - Zeile 37 (Verweis auf `docs/export-compliance/`, #684) erhält den Vermerk „Ordner seit #709 nur lokal beim Herausgeber“ (Q-02, beantwortet).

### Qualität und Belege

- **AC-035** – Beleg je ganz gelöschter Datei
  - Für jede der acht Dateien aus AC-012 nennt der Beleg im PR-Text bzw. Testbericht jedes `expect` bzw. jeden Test mit seiner Eingabe, die eine gelöschte Datei ist.
  - Ausgenommen sind nur die vier Ausnahmen, je mit Verbleib und grünem Lauf:
    - Ausnahme 1 → `privacy_sections_test.dart`, Ein-Zweig (heute Zeile 120–134; „Titel genau einmal“ heute Zeile 124);
    - Ausnahme 2 → AC-006;
    - Ausnahme 3 → AC-007;
    - Ausnahme 4 → `privacy_sections_test.dart`, Aus-Zweig (heute Zeile 105–118). Der Test endet heute sofort, und die Kernsätze stammen teilweise aus Entwurfsdateien (heute Zeile 76–77).
- **AC-036** – Namensvergleich je gekürzter Datei
  - Für jede Datei aus AC-013 bis AC-022 liegen die Testnamen vorher und nachher vor, ermittelt mit `flutter test --reporter json <Datei>`. Vorher heißt Stand `3016bd43`, inhaltsgleich mit `650d7aa8` für `test/`.
  - Jeder Test, der vorher grün war, ist nachher mit gleichem Namen vorhanden und grün, oder er ist in AC-013 bis AC-022 als entfallend genannt.
  - Für `cash_book_claims_test.dart` (lädt vorher nicht) gilt der Vergleich gegen `96968b40`, abzüglich der vier plangemäß entfallenden Tests: drei aus der Gruppe „Store-Datenschutzerklärung“ und der Test von heute Zeile 154.
  - Neue Testnamen (AC-007 bis AC-010) sind als Zugänge ausgewiesen.
- **AC-037** – Wirkungslose Tests benannt
  - Der Beleg nennt die zwei Tests, die heute wegen `CashBookFlags.enabled == true` bzw. `ContactFlags.enabled == true` sofort zurückkehren und plangemäß mit entfallen:
    - `cash_book_claims_test.dart`, „solange das Kassenbuch gesperrt ist …“ (heute Zeile 154–162);
    - `contacts_drafts_test.dart`, „der Altsatz der Review-Notizen und der Altabsatz zu Blockierungen stehen noch (Ausgangslage)“ (heute Zeile 241–248).
  - Zusätzlich nennt er den in der Analyse gefundenen dritten Fall `contacts_drafts_test.dart`, „der Prüfzweig selbst: …“ (heute Zeile 257, `if (ContactFlags.enabled) return;`), und Ausnahme 4 (heute Zeile 218).
- **AC-038** – `flutter analyze`
  - Dann meldet `flutter analyze` keine Befunde: 0 errors, 0 warnings, 0 infos, insbesondere keine ungenutzten Importe, Helfer oder Konstanten in den gekürzten Dateien.
- **AC-039** – `flutter test` ganze Suite
  - Dann meldet `flutter test` 0 fehlgeschlagene Tests und 0 Ladefehler.
  - Der Beleg nennt die Zahl bestandener Tests und vergleicht sie mit 4950 (CI-Lauf 48256372501) und mit der lokal gemessenen Vorher-Zahl auf `3016bd43`.
  - Die Differenz ist je Datei aus dem JSON-Reporter abgeleitet: entfernte Tests, 2 Wächter-Tests, Ersatztests aus AC-006 bis AC-010, wieder ladende Tests aus `cash_book_claims_test.dart`. Eine Abweichung der lokalen Vorher-Zahl von 4950 wird begründet.
- **AC-040** – Keine Abschwächung, kein Übergriff
  - Der Diff gegen `3016bd43` ändert nur die in „Erwartete Änderungsbereiche“ genannten Dateien.
  - In geänderten Testdateien kommt kein `skip:`, kein `.skip`, kein neues `if (… existsSync()) return` und keine neue Bedingung „Datei fehlt, dann grün“ hinzu. Belegt per Grep im Diff.
  - Kein Pfad unter `tool/`, `.github/`, `.claude/`, `.quality/`, `.githooks/`, `Sprint/`, `lib/` ist geändert.
  - Nichts unter `store/` oder `docs/export-compliance/` ist gestaged. `git diff --cached --name-only` enthält nur eigene Dateien.

## Nicht-funktionale Anforderungen

- **Performance:**
  - Der Wächter liest alle Dart-Dateien unter `test/` und `integration_test/`, heute in der Größenordnung von einigen hundert Dateien, und `.gitignore`.
  - Budget: beide Wächter-Tests zusammen unter 5 s Laufzeit auf dem lokalen Mac, Speicher unter 100 MB. Jede Datei wird einzeln gelesen, nichts wird zwischengespeichert.
  - Die Laufzeit der ganzen Suite steigt nicht messbar; sie sinkt eher, weil Tests entfallen.
  - Kein Lasttest nötig.
- **Sicherheit:**
  - Keine Eingaben aus untrusted Quellen und keine Änderung an App-Code, Berechtigungen oder Daten der Nutzer.
  - Datenklassen: Die lokalen Ordner enthalten interne Unterlagen. Dazu gehören Entwürfe der Erklärung, Exportunterlagen und Review-Notizen, die einen Platzhalter für den Notfall-Schlüssel des Prüfkontos enthalten können.
  - Kurzes Bedrohungsmodell (STRIDE) je Vertrauensgrenze:
    - *Grenze lokaler Arbeitsbaum → Repository (git):*
      - Information Disclosure: lokale Unterlagen werden versehentlich mit `git add -A` veröffentlicht. Abgewehrt durch `.gitignore` (AC-024) und den Wächter-Test 2 (AC-002).
      - Tampering bzw. absichtliches `git add -f`: nicht verhindert, bewusste Grenze; der Wächter erkennt es nur über Verweise in Testquellen.
      - Spoofing, Repudiation, DoS, Elevation of Privilege: nicht berührt.
    - *Grenze README → externe Website:*
      - Tampering bzw. Spoofing: Der Link zeigt auf die festen HTTPS-Adressen aus `privacy_policy_links.dart`, den einzigen Ort dieser URLs im Code. Ob die Seite erreichbar und inhaltsgleich ist, prüft kein Test (Bestand).
  - In Repository, Issue und PR stehen keine Geheimnisse.
- **Dokumentation:**
  - `docs/ENTSCHEIDUNGEN.md` (E-116, statt eines ADR unter `docs/adr/`, Projektkonvention), `docs/STORE.md`, `README.md`, `docs/ARCHITEKTUR.md`, `docs/TESTPLAN_KONTAKTE.md`, `docs/KONTAKTE.md`, `docs/OFFEN.md`, `User E2E Test/Testplan_FamilyNexus.md` (1.67, P-112), `User E2E Test/Checkliste_Geraetenachtests.md`, `User E2E Test/Codetestplan_Offene_Issues.md`.
  - Kein TSDoc nötig, weil sich kein exportiertes Symbol ändert. Die Kopfkommentare der neuen Testdateien erklären das Warum (STD-DOC-05).
  - Einen CHANGELOG führt das Projekt nicht. Der Commit folgt Conventional Commits (`fix(test): …`).
  - Keine Nutzertexte, also keine l10n-Änderung.

## Teststrategie

- **Regressionstest (Unit, test-first, STD-TEST-02):** Zuerst entsteht `test/tool/removed_paths_test.dart` (AC-001 bis AC-003). Er wird auf `3016bd43` ohne weitere Änderung ausgeführt: beide Tests rot (AC-004). Danach folgt der Fix, dann ist er grün.
- **Negativ- und Grenzfälle des Wächters (AC-005, AC-003):**
  - vorangestelltes `test/` (kein Treffer);
  - `play.google.com/store/apps` (kein Treffer);
  - eingefügter Kommentar mit Präfix (Treffer, Wegwerf-Kopie);
  - Selbstausnahme entfernt (kein Selbsttreffer);
  - `.gitignore`-Zeile ohne führenden Schrägstrich oder mit Leerraum (nur Leerraum am Rand wird toleriert);
  - fehlende eine von zwei Zeilen (Meldung nennt genau diese).
- **Ersatztests (Unit, AC-006 bis AC-010):** Jeder Ersatztest wird gegen den heutigen ARB-Stand grün ausgeführt. Rot-Gegenprobe je Test einmalig lokal, nicht eingecheckt:
  - einen Begriff in der erwarteten Liste verfälschen ⇒ rot;
  - für AC-008 eine zweite Adresse in einen Probetext ⇒ rot.
- **Gegenproben (AC-035 bis AC-037):** Namensvergleich per `flutter test --reporter json` vor und nach je gekürzter Datei; für `cash_book_claims_test.dart` gegen `96968b40` in einem Wegwerf-Worktree. Beleg je gelöschter Datei als Liste.
- **`.gitignore` (AC-024, AC-025):** Befehle `git check-ignore -v` positiv und negativ sowie `git ls-files -ci --exclude-standard`, Ausgabe und Exit-Code belegt.
- **Dokumentation (AC-026 bis AC-034):** Prüfung per Review und Grep: Vermerk vorhanden, keine überholten Sätze, keine `MARKE: `-Zeile. Mittelbar gebunden durch bestehende Tests, die grün bleiben müssen: `docs_consistency_test.dart`, `privacy_full_policy_link_test.dart`, `testplan_1_56_test.dart`, `architecture_contacts_test.dart`, `read_receipts_claim_test.dart`, `restore_chat_claim_test.dart`, `private_events_claim_test.dart`, Kassenbuch-Test zu `docs/STORE.md`.
- **Pflichtteil:** `flutter analyze` ohne Befunde (AC-038), `flutter test` ganze Suite mit 0 fehlgeschlagenen Tests (AC-039), CI-Job `build` auf dem PR grün. Kein Matrix-Ablauf geändert, also kein `tool/e2e.sh`. Kein Plattform-Pflichtschritt, kein Lasttest (kein Budget mit Lastbezug).
- **STD-TEST-01:** Tests, die in diesem Lauf neu entstehen (AC-001, AC-002, AC-006 bis AC-010), tragen die AC-ID im Namen nach der Namensregel am Anfang der Abnahmekriterien (Q-01, beantwortet): vorgegebener Wortlaut, am Ende die AC-ID in Klammern; bestehende Testnamen werden nicht umbenannt. ACs ohne Testcode (Löschungen, Kürzungen, Doku, Belege) werden durch belegte Befehle und Review geprüft.

## Erwartete Änderungsbereiche

- **Gelöscht (8):** `test/store/description_test.dart`, `privacy_policy_contact_test.dart`, `privacy_policy_notifications_test.dart`, `privacy_policy_parity_test.dart`, `release_notes_test.dart`, `review_notes_test.dart`, `store_wording_test.dart`, `contacts_drafts_test.dart`.
- **Gekürzt (10):** `test/store/play_screenshots_test.dart`, `test/l10n/cash_book_claims_test.dart`, `terminology_test.dart`, `private_events_claim_test.dart`, `avatar_photo_claims_test.dart`, `metadata_claims_test.dart`, `privacy_summary_claims_test.dart`, `read_receipts_claim_test.dart`, `restore_chat_claim_test.dart`, `anniversaries_claim_test.dart`.
- **Erweitert (1):** `test/l10n/wording_test.dart`.
- **Nur Kommentar (2):** `test/architecture_contacts_test.dart`, `integration_test/store_screenshots_test.dart`.
- **Neu (2):** `test/tool/removed_paths_test.dart`, `test/l10n/notifications_claim_test.dart`.
- **Konfiguration (1):** `.gitignore`.
- **Dokumentation (10):** `docs/ENTSCHEIDUNGEN.md`, `docs/STORE.md`, `README.md`, `docs/ARCHITEKTUR.md`, `docs/TESTPLAN_KONTAKTE.md`, `docs/KONTAKTE.md`, `docs/OFFEN.md`, `User E2E Test/Testplan_FamilyNexus.md`, `User E2E Test/Checkliste_Geraetenachtests.md`, `User E2E Test/Codetestplan_Offene_Issues.md`.
- **Summe:** 34 Dateien, davon 8 Löschungen (deutlich über 600 entfernte Zeilen), etwa 150 bis 250 neue oder geänderte Zeilen. Kein `lib/`-Code.

## Annahmen

- A-01: `flutter test` läuft mit dem Paketstamm als Arbeitsverzeichnis (wie alle vorhandenen Tests mit relativen Pfaden). Der Wächter liest deshalb relativ `test/`, `integration_test/` und `.gitignore`.
- A-02: Die Zahl 4950 stammt vom Stand `650d7aa8`. Weil sich `test/` seitdem nicht geändert hat, ist sie die Vorher-Referenz. Unterschiede durch die lokale Umgebung werden nach AC-039 begründet, nicht vorausgesetzt.
- A-03: Der Grep dieser Analyse auf `3016bd43` findet genau 20 Dart-Dateien mit den fünf Präfixen, deckungsgleich mit Fassung 4. Weitere Dateiarten unter `test/` und `integration_test/` nennen die Präfixe nicht.
- A-04: Hinweis ohne Wirkung auf den Umfang: Der Text von `eventReadOnly` wird zusätzlich als Zeichenkette in `test/features/calendar_flow_test.dart` und `calendar_moderator_ui_test.dart` geprüft. Der Ersatztest aus AC-007 bleibt trotzdem, wie in der freigegebenen Lösung vorgesehen.

## Entscheidungen

- **Q-01** — beantwortet (12.12.2026, entschieden durch den Orchestrator, da die Sitzung headless ist; wird im Abschlussbericht dem Herausgeber genannt): Vorschlag angenommen. Frage war: STD-TEST-01 verlangt die AC-ID im Testnamen, die Lösung gibt die Namen der neuen Tests wörtlich vor, und das Projekt verwendet bisher keine AC-IDs in Testnamen. Entscheidung: Neue Tests behalten den vorgegebenen Wortlaut und bekommen am Ende die AC-ID in Klammern, z. B. „#709 Testquellen verweisen nicht auf entfernte Ordner (AC-001)“, „E-112: eventReadOnly nennt Moderatoren als Bearbeiter geteilter Termine (AC-007)“. Bestehende Testnamen werden nicht umbenannt, damit der Namensvergleich aus AC-036 stimmt. Der Suffix enthält keines der fünf Präfixe. Begründung: im Einklang mit der freigegebenen Lösung und STD-TEST-01. Eingearbeitet in die Namensregel am Anfang der Abnahmekriterien und in die Teststrategie (STD-TEST-01).
- **Q-02** — beantwortet (12.12.2026, entschieden durch den Orchestrator, gleiche Begründung wie Q-01; wird im Abschlussbericht dem Herausgeber genannt): Vorschlag angenommen. Frage war: `Codetestplan_Offene_Issues.md` Zeile 37 (#658, Verweis „Exportunterlagen (`docs/export-compliance/`) … eigenes Issue #684“) vermerken oder als Verlauf ausnehmen. Entscheidung: vermerken mit „Ordner seit #709 nur lokal beim Herausgeber“. Die Zeile beschreibt einen offenen Folgepunkt, keinen Verlauf; der Hinweis der Prüfer zu Fassung 3 lässt ausdrücklich beide Varianten zu. Eingearbeitet in AC-034.

## Offene Fragen

- Keine. Q-01 und Q-02 sind beantwortet (siehe Entscheidungen).

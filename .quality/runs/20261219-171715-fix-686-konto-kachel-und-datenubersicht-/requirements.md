# Anforderung: #686 Konto-Kachel und Datenübersicht beschriften die volle Matrix-ID mit „Benutzer-ID“ statt „Benutzername“

## Kontext
Ziel: Die volle Matrix-ID (`@name:server`) heißt in der Konto-Kachel (Einstellungen → Konto) und in beiden Datenübersichten
(lokal und online) „Benutzer-ID“ (de) bzw. “User ID” (en), wie überall sonst seit #659 (z. B. `contactsMyId`
„Meine Benutzer-ID“). „Benutzername“ / “Username” bleibt für den kurzen Namen im Anmeldefeld (und in der Kontoanlage).
Nutzen: Eine Sache hat in der App einen Namen. Heute steht neben derselben ID einmal „Benutzername: @anna:server“ und einmal
„Meine Benutzer-ID: @anna:server“.

Ursache (belegt am Stand `main` @ `766cf3ef`): Der l10n-Schlüssel `accountUsername` („Benutzername“ / “Username”,
`lib/l10n/app_de.arb` und `app_en.arb`, jeweils Zeile 113) beschriftet an vier Stellen zwei verschiedene Dinge. Drei davon zeigen die
**volle** ID:

| Stelle (nach Inhalt, Zeile am Stand 766cf3ef) | gezeigter Wert | Soll |
|---|---|---|
| `lib/features/onboarding/widgets/login_parts.dart`, `InputDecoration(labelText: l.accountUsername)` (:88, Anmeldefeld) | Eingabe des kurzen Namens | „Benutzername“ bleibt |
| `lib/features/settings/widgets/settings_account_parts.dart`, `ListTile(title: Text(l.accountUsername), subtitle: Text(gateway.userId ?? '–'))` (:12, Konto-Kachel) | `gateway.userId` | „Benutzer-ID“ |
| `lib/features/settings/data_report.dart`, `DataReport.local`, `'${l.accountUsername}: ${matrix.userId} (${matrix.deviceId})'` (:196) | volle ID und Geräte-ID | „Benutzer-ID“ |
| `lib/features/settings/data_report.dart`, `DataReport.online`, `'${l.accountUsername}: ${inventory.userId}'` (:232) | volle ID | „Benutzer-ID“ |

Dass es unbemerkt blieb: Der Begriffswächter `test/l10n/terminology_test.dart` (Gruppe „#659“) prüft nur die Texte in den ARB-Dateien
auf verworfene Begriffe und verlangt den Begriff in einer Pflichtliste; ob ein Text „Benutzername“ für die volle ID verwendet, erkennt
er nicht. Der Testkommentar nennt das selbst als Grenze (Verweis auf dieses Issue). Weil „Benutzername“ im Anmeldefeld richtig ist
(rund zehn Anmeldetests suchen `find.widgetWithText(TextField, 'Benutzername')`), ist eine Umbenennung von `accountUsername` falsch;
es braucht einen neuen Schlüssel.

Stand gegenüber der Lösung im Issue (am aktuellen Stand geprüft, Stellen deshalb nach Inhalt anzusprechen, Zeilen nur als Orientierung):
- Die Lösung nennt `main` @ `0e2a4a02` bzw. `bedc3825`; der Branch steht auf `766cf3ef` (u. a. #709, #744, #715 PR 1 gemergt).
- `test/l10n/terminology_test.dart` nach #709: die Tests 1, 2, 3, 4 und 6 der Gruppe „#659“ (Test 5 entfällt, Test 6 ist neu); der Kommentar
  zu den Grenzen steht jetzt bei Zeile 38–49 (Aufzählungspunkt zur vollen ID bei Zeile 44–45; Lösung: 60–61), die Pflichtliste ist Test 3
  (Zeile 103–135; Lösung: 118–151). Der neue Fundstellen-Test heißt deshalb „7 …“.
- `docs/ENTSCHEIDUNGEN.md`: der Nachtrag Begriffe zu #659 steht bei Zeile 658–666 (Lösung: 645–651); die Zeile „Wächter“ ist Zeile 663,
  die Zeile „Bekannte offene Abweichung (Folge-Issue #686)“ ist Zeile 664.
- `User E2E Test/Testplan_FamilyNexus.md`: Planversion 1.67 (12.12.2026) und P-112 sind belegt (#709); B-22 steht in Zeile 164,
  die Abdeckungszeile „Konto“ in Zeile 501, P-110 in Zeile 732. Nächste freie Werte: Planversion 1.68, P-113.
- `User E2E Test/Codetestplan_Offene_Issues.md`: Gruppe A endet mit der Zeile #715 (Zeile 77); die Zeile „Stand“ ist Zeile 3.
- `pubspec.yaml` steht auf `1.3.0+34` (die Lösung spricht von Builds bis 1.3.0 (32); siehe Q-03).

## Umfang
- In Scope:
  - Neuer l10n-Schlüssel `accountUserId` („Benutzer-ID“ / “User ID”) in `lib/l10n/app_de.arb` und `app_en.arb`, in beiden Dateien
    unmittelbar hinter `accountUsername`; `lib/l10n/gen/*` mit `flutter gen-l10n` neu erzeugt (die erzeugten Dateien sind versioniert).
  - `l.accountUsername` → `l.accountUserId` an den drei Stellen mit der vollen ID (Konto-Kachel, `DataReport.local`, `DataReport.online`).
  - Regressionstests: Fundstellen-Wächter (Test 7 in `terminology_test.dart`), Schlüssel- und Werte-Test (Test 8), Pflichtliste
    18 → 19 (Test 3), Bericht-Test in `test/features/data_report_event_types_test.dart`, Konto-Kachel-Test (de und en, neue Testdatei).
  - Anpassung des bestehenden Schnappschusses `test/features/ap4e_settings_structure_test.dart` an den neuen Text (Erwartung geändert,
    nichts abgeschwächt).
  - Ersetzen des Kommentars zur Grenze des Wächters in `terminology_test.dart` (Punkt zur vollen ID) und Kommentar an der Pflichtliste.
  - Doku: `docs/ENTSCHEIDUNGEN.md` (Nachtrag Begriffe zu #659), `User E2E Test/Testplan_FamilyNexus.md` (B-22, Abdeckungsmatrix,
    Anhang E, Versionstabelle, Kopf), `User E2E Test/Codetestplan_Offene_Issues.md` (Zeile #686, Zeile „Stand“).
- Out of Scope:
  - Umbenennen von `accountUsername`; Änderungen am Anmeldefeld und an der Kontoanlage (`regUsernameLabel` u. a.).
  - Ein allgemeiner Wächter, der „Benutzername“ neben einer vollen ID in beliebigen Texten erkennt (nicht sicher automatisch entscheidbar).
    Neue Schlüssel mit „Benutzername“ für die volle ID erkennt der Wächter weiter nicht; das steht im Kommentar und in der Doku.
  - Angleichen der Datenschutzerklärung selbst (de „Kennungen anderer Konten“, en “contact IDs of other accounts”). Sie liegt seit der
    Entscheidung des Herausgebers vom 11.12.2026 (#636, R2) nur lokal beim Herausgeber; keine Datei der lokalen Store- und
    Exportordner wird angefasst. Die Übergabe an #636 ist bereits erledigt (Kommentar „Aus #686 übergeben“ vom 04.12.2026, Aufnahme in
    die lokale Änderungsliste am 11.12.2026): keine neue Übergabe in diesem Run. Ob die veröffentlichte Erklärung dieselbe Abweichung
    hat, ist nicht geprüft.
  - Der E-83-Absatz zur Store-Datenschutzerklärung („Matrix-Konto-ID“) in `docs/ENTSCHEIDUNGEN.md` und die Zeile #659 im Codetestplan
    (Verlauf) bleiben unverändert; ebenso P-110 im Testplan (Verlauf).
  - Veraltete Screenshots und Store-Bilder mit „Benutzername“ in der Konto-Kachel.
  - Verhalten ohne Matrix-Daten (`matrix == null` in `DataReport.local`: Hinweis `reportMatrixUnavailable`, keine ID-Zeile) bleibt
    unverändert; kein neuer Test dazu (der bestehende Test `sql_data_inventory_test.dart` baut den Bericht so).
  - Folgeaufträge der Kette (#685, #727, #728, #729) und die Datenübersicht-Änderung aus #604 (`_eventType`): gleiche Dateien, andere
    Stellen; wer später kommt, verankert nach Inhalt.
  - Matrix-Abläufe, `tool/e2e.sh`, `tool/`, Workflows, `pubspec.*`, `.quality/`, `.claude/`. Kein Commit, kein Push, kein PR in diesem Run.
- Der Umfang bleibt im Verhältnis zum Ticket: 14 Dateien, davon 3 Doku, 5 erzeugt oder ARB, 2 Quelltext, 4 Test (eine neu).

## Abnahmekriterien
Die Abnahmekriterien sind AC-001 bis AC-006 (Verhalten und Tests). Die Testnamen der neuen oder geänderten Tests enthalten `#686` und die
AC-ID (STD-TEST-01). Nachweis-, Doku- und Prozesspunkte stehen unter „Nachweise (Definition of Done)“ und heißen DoD-NN.
Pfade in Tests sind relativ zum Projektstamm (wie in den bestehenden Tests; `flutter test` läuft im Projektstamm).

- **AC-001** – Schlüssel `accountUserId` in beiden ARB-Dateien, `accountUsername` unverändert
  - Gegeben `lib/l10n/app_de.arb` und `lib/l10n/app_en.arb` (als JSON gelesen, Schlüsselreihenfolge der Datei)
  - Wenn Wert und Position von `accountUserId` und der Wert von `accountUsername` gelesen werden
  - Dann ist `accountUserId` in de genau „Benutzer-ID“ und in en genau „User ID“; in beiden Dateien ist `accountUserId` der Schlüssel
    unmittelbar hinter `accountUsername` (Position = Position von `accountUsername` + 1); `accountUsername` ist weiter genau
    „Benutzername“ (de) und „Username“ (en). Ohne den Schlüssel rot (Test 8 der Gruppe „#659“, Name enthält `#686` und `AC-001`).
  - Die Tests 1 und 2 der Gruppe (verworfene Begriffe in den ARB-Dateien) bleiben grün: „Benutzer-ID“ und „User ID“ sind erlaubt.

- **AC-002** – Konto-Kachel nennt die volle ID „Benutzer-ID“ / “User ID”
  - Gegeben die App mit `buildTestApp()` (angemeldet als `@anna:fake.test`), Einstellungen geöffnet, einmal mit Sprache de, einmal mit en
  - Wenn der Abschnitt „Konto“ / “Account” angezeigt wird
  - Dann gibt es genau eine `ListTile` mit dem Titel „Benutzer-ID“ (de) bzw. „User ID“ (en) und dem Untertitel `@anna:fake.test`;
    der Text „Benutzername“ (de) bzw. „Username“ (en) kommt auf dem Einstellungsbildschirm nicht vor.
    Ohne Fix rot (Titel ist „Benutzername“ / “Username”).
  - Der Semantik-Schnappschuss in `ap4e_settings_structure_test.dart` (de) erwartet die Zeile `L=Benutzer-ID | @anna:fake.test` anstelle
    von `L=Benutzername | @anna:fake.test`; alle anderen Zeilen bleiben unverändert; der Test bleibt grün.
  - Neuer Test: je ein `testWidgets` für de und en, Name enthält `#686` und `AC-002`.

- **AC-003** – Lokale Datenübersicht nennt die volle ID als „Benutzer-ID“ / “User ID”
  - Gegeben `DataReport.local` mit `matrix != null` (`userId` `@ida:fake.test`, `deviceId` `GERAET`), einmal de, einmal en
  - Wenn der Bericht erzeugt wird
  - Dann enthält er im Abschnitt „Matrix-Datenbank (Zwischenspeicher)“ / “Matrix database (cache)” die Zeile
    `Benutzer-ID: @ida:fake.test (GERAET)` (de) bzw. `User ID: @ida:fake.test (GERAET)` (en) und weder `Benutzername:` noch `Username:`.
    Ohne Fix rot.
  - Test in `test/features/data_report_event_types_test.dart` (die Datei ruft `DataReport.local` und `DataReport.online` schon mit
    `matrix != null` auf), Name enthält `#686` und `AC-003`.

- **AC-004** – Online-Datenübersicht nennt die volle ID als „Benutzer-ID“ / “User ID”
  - Gegeben `DataReport.online` mit `inventory.userId` `@ida:fake.test`, einmal de, einmal en
  - Wenn der Bericht erzeugt wird
  - Dann enthält er im Abschnitt „Konto“ / “Account” die Zeile `Benutzer-ID: @ida:fake.test` (de) bzw. `User ID: @ida:fake.test` (en) und
    weder `Benutzername:` noch `Username:`. Ohne Fix rot.
  - Test in derselben Datei wie AC-003 (ein Test je Bericht oder ein gemeinsamer Test; der Name enthält `#686` und `AC-004`).

- **AC-005** – Wächter: `accountUsername` beschriftet nur das Anmeldefeld
  - Gegeben alle `.dart`-Dateien unter `lib/` ohne `lib/l10n/gen/`
  - Wenn jede Fundstelle des Zugriffs `.accountUsername` gezählt wird (Pfade relativ zum Projektstamm, mit `/` verglichen, auch unter
    Windows; der Bezeichner endet an der Wortgrenze, `.accountUserId` ist keine Fundstelle)
  - Dann gibt es genau eine Fundstelle, in `lib/features/onboarding/widgets/login_parts.dart`.
  - Ohne Fix rot mit vier Fundstellen in drei Dateien (`login_parts.dart`, `settings_account_parts.dart`, `data_report.dart` zweimal);
    mit Fix grün. Die Fehlermeldung nennt Erwartung und Fundstellen.
  - Test 7 der Gruppe „#659“ (Name beginnt mit „7 “, enthält `#686` und `AC-005`). Testname oder Kommentar sagen, dass der Test absichtlich
    streng ist (jede neue Verwendung von `accountUsername` macht ihn rot); der Kommentar nennt die Grenzen: erkannt wird nur der Zugriff mit
    Punkt, nicht andere Schreibweisen, und neue Schlüssel mit „Benutzername“ für die volle ID bleiben unerkannt.

- **AC-006** – Pflichtliste des Begriffswächters nennt `accountUserId`
  - Gegeben Test 3 der Gruppe „#659“ (Positivliste: Texte mit der Matrix-ID einer Person nennen den Begriff)
  - Wenn der Test läuft
  - Dann enthält `keys` 19 verschiedene Schlüssel einschließlich `accountUserId` (`hasLength(19)`); der Testname lautet „3 Positivliste: die
    19 Texte …“ und enthält `#686` und `AC-006`; der de-Wert enthält „Benutzer-ID“, der en-Wert ohne Beachtung der Groß-/Kleinschreibung
    „user id“. Der Kommentar an der Liste sagt: `accountUserId` ist ein Titel, kein Satz. Ohne den Schlüssel in den ARB-Dateien rot.

## Nachweise (Definition of Done)
Diese Punkte sind Nachweis-, Doku- und Prozessschritte, kein Verhalten. Sie heißen DoD-NN: Jede Schreibweise AC mit Bindestrich und
drei Ziffern zählt `qg.mjs` als Abnahmekriterium dieses Runs. Sie fallen nicht unter STD-TEST-01; belegt werden sie durch Befehl und
Ausgabe im Abschlussbericht bzw. durch Review des Diffs.

- **DoD-01** – Rot-/Grün-Beleg und Pflichtläufe
  - Gegenprobe 1: Die drei Code-Stellen lokal auf `l.accountUsername` zurücksetzen (Schlüssel und ARB bleiben): rot sind AC-002 (beide
    Sprachen), AC-003, AC-004, AC-005 und der angepasste Schnappschuss; AC-001 und AC-006 bleiben grün. Mit dem Fix alles grün.
  - Gegenprobe 2: `accountUserId` nur aus beiden ARB-Dateien entfernen (erzeugte Dateien unverändert): rot sind AC-001 und AC-006.
  - Der Bericht nennt je Gegenprobe Befehl und Ergebniszeile; für AC-005 die Meldung mit „Expected: [lib/features/onboarding/widgets/login_parts.dart]“
    und den vier Fundstellen.
  - `flutter analyze` ohne Befunde; `flutter test` (ganze Suite) 0 fehlgeschlagen; kein bestehender Test übersprungen oder abgeschwächt.
    Geändert werden an bestehenden Tests nur die Erwartung in `ap4e_settings_structure_test.dart`, Name und Liste von Test 3 und der
    Kommentar in `terminology_test.dart` (DoD-03). Zahl der Tests vorher und nachher im Bericht (neu: Tests 7 und 8, zwei Konto-Kachel-Tests,
    mindestens ein Bericht-Test). Kein `tool/e2e.sh`, kein Matrix-Ablauf.
  - Unverändert grün bleiben insbesondere: `ap4e_login_structure_test.dart`, `account_create_structure_test.dart`,
    `expansion_tile_structure_test.dart` (der Schnappschuss `expansion_tile_structure.snapshot.txt` enthält „Benutzername“ nur an Anmelde- und
    Kontoanlagefeldern und bleibt unverändert), `data_report_*_test.dart`, `sql_data_inventory_test.dart`, `l10n_test.dart`, Tests 1, 2, 4
    und 6 der Gruppe „#659“, `test/tool/removed_paths_test.dart` und `removed_paths_state_test.dart`.

- **DoD-02** – `flutter gen-l10n`
  - Gegeben die ARB-Änderung
  - Dann sind `lib/l10n/gen/app_localizations.dart`, `app_localizations_de.dart` und `app_localizations_en.dart` mit `flutter gen-l10n`
    neu erzeugt, und der Diff dieser drei Dateien enthält nur den neuen Schlüssel `accountUserId` (Getter mit Dokumentationskommentar,
    Wert „Benutzer-ID“ bzw. „User ID“). Weicht die Erzeugung sonst ab, steht das im Bericht; es wird nicht stillschweigend eingecheckt.
    Veraltete erzeugte Dateien fängt kein Test; Tests zu AC-002 bis AC-004 belegen nur den neuen Schlüssel.

- **DoD-03** – Kommentar in `terminology_test.dart`
  - Der Aufzählungspunkt zur vollen ID im Kommentar zu den Grenzen („Er erkennt nicht, wenn ein neuer Text die volle ID „Benutzername“ /
    “username” nennt (so heute `accountUsername` … Folge-Issue #686)“) ist ersetzt: Test 7 deckt die bekannte Stelle ab; neue Schlüssel
    mit „Benutzername“ für die volle ID werden weiter nicht erkannt. Das Wort „Folge-Issue“ als offene Abweichung steht dort nicht mehr.
  - Neue Testtexte und Kommentare unter `test/` enthalten keines der fünf Ordnermuster, die `test/tool/removed_paths_test.dart` sperrt
    (Unterordner `privacy`, `metadata`, `drafts`, `screenshots` des Store-Ordners und der Exportordner unter `docs/`).

- **DoD-04** – `docs/ENTSCHEIDUNGEN.md`, Nachtrag Begriffe zu #659 (Anker nach Inhalt)
  - Die Zeile „Wächter“: „18 Texten“ wird „19 Texten“; auf den Teilsatz „prüft Beschreibungen und Release Notes unter `store/metadata/**`“
    folgt der Zusatz „(seit #709 entfallen)“; die Grenze ist eingeschränkt: die bekannte Stelle ist durch den Fundstellen-Test abgedeckt,
    neue Schlüssel mit „Benutzername“ für die volle ID erkennt der Wächter weiter nicht.
  - Die Zeile „Bekannte offene Abweichung (Folge-Issue #686)“ wird zu „Erledigt mit #686“: Konto-Kachel und Datenübersicht beschriften die
    volle ID mit `accountUserId` („Benutzer-ID“ / “User ID”); „Benutzername“ nur noch für den kurzen Namen bei Anmeldung und Kontoanlage.
  - Dieselbe Zeile enthält den Satz: „Die Datenschutzerklärung (letzter versionierter Stand ‚2. Dezember 2026‘, seit der Entscheidung des
    Herausgebers vom 11.12.2026 (#636, R2) nur lokal beim Herausgeber, nach außen maßgeblich die veröffentlichte Erklärung) weicht in de und
    en weiter ab (de ‚Kennungen anderer Konten‘, en ‚contact IDs of other accounts‘); angeglichen wird sie mit dem nächsten Stand, verfolgt in
    #636 (übergeben und für die lokale Änderungsliste vorgesehen). Ob die veröffentlichte Erklärung dieselbe Abweichung hat, ist nicht
    geprüft.“ Der neue Text enthält keinen Pfad unter `store/` und nicht die Kurzform „#709/R2“.
  - Keine Freigabemarke ergänzt, E-116 und E-83 unverändert.

- **DoD-05** – `User E2E Test/Testplan_FamilyNexus.md`
  - B-22 („Version und Konto“): „„Benutzername“ = `@fnt-MMTT-n1:matrix.chaostribunal.de`“ wird „„Benutzer-ID“ = `@fnt-MMTT-n1:matrix.chaostribunal.de`“,
    mit dem Zusatz, dass Builds bis einschließlich 1.3.0 (34) „Benutzername“ zeigen (Hinweis zu älteren Builds mit Verweis auf #686, in der
    Form der übrigen Hinweise dieser Zeile; siehe Q-03).
  - Abdeckungsmatrix, Zeile „Konto“: „Server und Benutzername“ wird „Server und Benutzer-ID“; der Rest der Zeile bleibt. B-21 erwartet die
    Zeile nicht und bleibt unverändert.
  - Anhang E: neue Zeile P-113 hinter P-112 mit den Schritten „B-22, Abdeckungsmatrix (Zeile „Konto“)“; sie verweist auf P-110 und sagt,
    dass sie die dort genannte Abweichung (Folge-Issue #686) erledigt. P-110 bleibt unverändert.
  - Versionstabelle: neue Zeile 1.68 (Datum 19.12.2026, Basis `main` @ `766cf3ef` + #686, Kurztext mit #686, P-113, B-22, Abdeckungsmatrix);
    im Kopf wird „**Planversion: 1.67** (12.12.2026)“ zu „**Planversion: 1.68** (19.12.2026)“ (der Test `testplan_1_56_test.dart` verlangt das
    Muster `**Planversion: 1.<56 bis 99>**`).
  - Vergeben wird die nächste freie Planversion und P-Nummer am Stand der Umsetzung; ist 1.68 oder P-113 dann belegt, die nächste freie.

- **DoD-06** – `User E2E Test/Codetestplan_Offene_Issues.md`
  - Die Zeile „Stand“ beginnt mit „Stand: 2026-12-19 (Eintrag #686), 2026-12-13 (Eintrag #715), …“: die bisherigen Angaben bleiben, denn
    `test/docs/storage_format_docs_test.dart` verlangt in dieser Zeile „2026-12-13“ und „#715“.
  - Gruppe A bekommt hinter der Zeile #715 genau eine neue Zeile, die mit „| #686“ beginnt: Code-Tests (Test 7, Test 8, Test 3, Bericht-Test,
    Konto-Kachel-Test, angepasster Schnappschuss), rot ohne und grün mit Fix, Grenze des Wächters für neue Schlüssel, nicht per Test belegt
    (erzeugte Dateien, Anzeige auf dem Gerät), Pflichtteil `flutter analyze` und `flutter test`, kein Matrix-Ablauf, daher kein `tool/e2e.sh`;
    Plattform-Pflichtschritt: Testplan B-22 (Konto-Kachel) im Release-E2E je Plattform. Die Zeile #659 (Verlauf) bleibt unverändert.

- **DoD-07** – Begrenzter Diff
  - Der Diff ändert nur: `lib/l10n/app_de.arb`, `lib/l10n/app_en.arb`, `lib/l10n/gen/app_localizations.dart`, `app_localizations_de.dart`,
    `app_localizations_en.dart`, `lib/features/settings/widgets/settings_account_parts.dart`, `lib/features/settings/data_report.dart`,
    `test/l10n/terminology_test.dart`, `test/features/ap4e_settings_structure_test.dart`, `test/features/data_report_event_types_test.dart`,
    eine neue Testdatei für AC-002, `docs/ENTSCHEIDUNGEN.md`, `User E2E Test/Testplan_FamilyNexus.md`,
    `User E2E Test/Codetestplan_Offene_Issues.md` (die Run-Dateien unter `.quality/runs/` zählen nicht).
  - `login_parts.dart`, `tool/`, Workflows, `pubspec.*`, `.quality/`, `.claude/` bleiben unberührt; fremde unversionierte Dateien im
    Arbeitsbaum werden nicht angefasst und nicht gestaged.

- **DoD-08** – Hinweise für den PR-Text (macht die normale Sitzung, nicht dieser Run)
  - Der PR trägt `Closes #686`, nennt die Kette (nach #709, vor #685) und den Plattform-Pflichtschritt B-22. Zur Übergabe der Abweichung der
    Datenschutzerklärung genügt der Verweis auf den vorhandenen Kommentar „Aus #686 übergeben“ in #636. Die alten Pfadangaben aus der Lösung
    vom 04.12.2026 (`…/privacy-policy.de.md:3`, `:66`, en `:68`) werden als Stand vor `650d7aa8` gekennzeichnet. Abweichungen von der Lösung
    (siehe Q-03, der Werte-Test 8 und der zusätzliche Konto-Kachel-Test für de und en) werden genannt.

## Nicht-funktionale Anforderungen
- **Performance:** Keine datenintensive Änderung, nur eine Beschriftung. Der Fundstellen-Test liest rund 330 `.dart`-Dateien unter `lib/`
  einmal und synchron (Größenordnung: wie `removed_paths_test.dart` mit über 200 Dateien); Laufzeit des Tests unter 5 s auf dem Mac,
  kein Lasttest nötig.
- **Sicherheit:** Keine neue Vertrauensgrenze, keine neuen Eingaben, keine neue Datenklasse: Dieselbe ID erscheint an denselben Stellen
  (Konto-Kachel, Datenübersicht, die kopiert werden kann; Verhalten der Zwischenablage unverändert). Der Fundstellen-Test liest nur
  Quelltext im Projekt. Keine Geheimnisse in Tests (Testkonto `@anna:fake.test`, `@ida:fake.test`).
- **Dokumentation:** DoD-03 bis DoD-06; Kommentare in den Tests erklären das Warum (Strenge und Grenzen von Test 7, Titel statt Satz in
  der Pflichtliste); kein README, kein CHANGELOG (das Projekt führt keinen), kein neuer E-Eintrag (Nachtrag zu #659); Commit später als
  `fix(l10n): …` nach Conventional Commits (macht die normale Sitzung).

## Teststrategie
- Unit ohne App (`test/l10n/terminology_test.dart`, Gruppe „#659“):
  - AC-001: Test 8 (Wert, Position, `accountUsername` unverändert; liest nur die ARB-Dateien, damit er ohne Fix an der Assertion rot ist
    und nicht erst an einem fehlenden Getter).
  - AC-005: Test 7 (Fundstellen; Negativfall: jede Verwendung außerhalb von `login_parts.dart`; Grenzfall: `lib/l10n/gen/` ausgenommen).
  - AC-006: Test 3 (19 Schlüssel).
- Widget (neue Testdatei, z. B. `test/features/settings_account_label_test.dart`): AC-002 in de und en mit `buildTestApp()` und
  `buildTestApp(lang: 'en')`; Navigation wie in `settings_recommend_test.dart` (de: Tooltip „Menü öffnen“ und „Einstellungen“; en: „Open menu“
  und „Settings“); Negativprüfung: „Benutzername“ / „Username“ nicht vorhanden. Der Schnappschuss `ap4e_settings_structure_test.dart` prüft
  zusätzlich die Semantik (Titel und Untertitel in einer Zeile).
- Unit (`test/features/data_report_event_types_test.dart`): AC-003 und AC-004 mit `DataReport.local` (mit `matrix != null`) und
  `DataReport.online`, je de und en, positive Zeile und Negativprüfung auf „Benutzername:“ / „Username:“.
- Rot ohne Fix, grün mit Fix: siehe DoD-01 (zwei Gegenproben). Ganze Suite einmal durch den Implementierer; die Prüfer führen gezielt die
  genannten Testdateien aus und starten keinen eigenen Lauf der ganzen Suite (Laufzeit 13 bis 15 Minuten).
- Nicht code-testbar: Anzeige auf den Geräten (B-22 im Release-E2E, Plattform-Pflichtschritt).
- Determinismus (STD-TEST-04): keine echte Zeit, kein Netzwerk; nur Dateien im Projekt und `FakeMatrixServer`.

## Erwartete Änderungsbereiche
- `lib/l10n/app_de.arb`, `app_en.arb`: je eine Zeile hinter `accountUsername` (:113); `lib/l10n/gen/*`: je ein Getter (erzeugt).
- `lib/features/settings/widgets/settings_account_parts.dart` (:12) und `lib/features/settings/data_report.dart` (:196, :232): je ein Bezeichner.
- `test/l10n/terminology_test.dart`: Kommentar (:44–45), Test 3 (:103–135), neue Tests 7 und 8 am Ende der Gruppe.
- `test/features/ap4e_settings_structure_test.dart` (:53), `test/features/data_report_event_types_test.dart` (neuer Test), eine neue
  Testdatei für die Konto-Kachel.
- `docs/ENTSCHEIDUNGEN.md` (:663–664), `User E2E Test/Testplan_FamilyNexus.md` (:3, :164, :501, Anhang E hinter :734, Versionstabelle hinter :925),
  `User E2E Test/Codetestplan_Offene_Issues.md` (:3, neue Zeile hinter :77).
- Handgeschrieben voraussichtlich unter 150 Zeilen (Tests etwa 100, Quelltext 5, Doku und ARB den Rest); Tier medium.

## Annahmen
- A-01 Zeilenangaben in dieser Datei gelten für `main` @ `766cf3ef`; maßgeblich ist der Inhalt. Kommt vorher ein Issue der Kette
  (#604 an `data_report.dart`, #727 bis #729 an den ARB-Dateien) auf `main`, wird nach Inhalt verankert und `lib/l10n/gen/*` neu erzeugt.
- A-02 `flutter gen-l10n` mit dem installierten Flutter (3.50.1, `l10n.yaml`: Vorlage `app_de.arb`, Ausgabe `lib/l10n/gen`) erzeugt
  für die drei Dateien nur den neuen Schlüssel als Differenz.
- A-03 `json.decode` behält die Schlüsselreihenfolge der Datei (Dart-Map), sodass „unmittelbar hinter“ prüfbar ist.
- A-04 `buildTestApp()` meldet als `@anna:fake.test` an (der bestehende Schnappschuss belegt es); `buildTestApp(lang: 'en')` stellt die
  App auf Englisch.
- A-05 Die Begriffsmuster `rejectedDe` und `rejectedEn` der Gruppe lassen „Benutzer-ID“ und „User ID“ zu (Test 6 belegt es), ein Eintrag in
  die Ausnahmeliste ist nicht nötig.

## Entscheidungen
Quelle von Q-01, Q-04 und Q-05: die Lösung vom 04.12.2026 mit der Neubewertung vom 11.12.2026 und deren Hinweisen im Issue (Auftrag des
Herausgebers). Q-02 und Q-03 beantwortet der Anforderungsanalyst aus dem Repository-Stand; sie stehen im Abschlussbericht, weil sie die
Lösung im Issue ergänzen oder von ihr abweichen. Endgültig bestätigt der Herausgeber alle mit `qg req lock`.
- **Q-01** — beantwortet: Der neue Fundstellen-Test heißt „7 …“ (Neubewertung, Hinweis 4: nach #709 ist die Gruppe 1 bis 4 und 6
  nummeriert). Am Stand `766cf3ef` geprüft: Tests 1, 2, 3, 4, 6 vorhanden. Eingearbeitet in AC-005; der Werte-Test heißt „8 …“ (AC-001).
- **Q-02** — beantwortet: Planversion 1.68 und P-113. Die Lösung sagt, beide werden erst nach dem Merge von #709 vergeben; #709 ist
  gemergt und belegt 1.67 und P-112 (Testplan Zeile 925 und 734). Ist beides bei der Umsetzung belegt, gilt die nächste freie
  (Stand-Kommentar: „Planversion und P-Nummer erst beim Merge“). Eingearbeitet in DoD-05.
- **Q-03** — beantwortet: In B-22 steht „Builds bis einschließlich 1.3.0 (34)“ statt „bis 1.3.0 (32)“. Die Lösung schrieb (32) zu einer Zeit,
  als Lauf 40 mit 1.3.0 (32) lief; `pubspec.yaml` steht inzwischen auf `1.3.0+34`, und die Builds 33 und 34 sind nach dem Sprintplan vom
  13.12.2026 erstellt und enthalten den Fix nicht. „(32)“ wäre für die Builds 33 und 34 falsch. Abweichung von der Lösung; eingearbeitet
  in DoD-05.
- **Q-04** — beantwortet: Der Satz zur Abweichung der Datenschutzerklärung in `docs/ENTSCHEIDUNGEN.md` lautet wie in DoD-04 (Neubewertung
  Abschnitt 2.3 mit den Änderungen aus Hinweis 2: „Entscheidung des Herausgebers vom 11.12.2026 (#636, R2)“ statt „#709/R2“, „nicht geprüft“,
  „übergeben und für die lokale Änderungsliste vorgesehen“). Eingearbeitet in DoD-04.
- **Q-05** — beantwortet: Die Übergabe an #636 (Punkt 8 der Lösung) ist erledigt (Neubewertung 2.4); keine Aufgabe in diesem Run, im PR
  genügt der Verweis auf den vorhandenen Kommentar. Eingearbeitet in Umfang und DoD-08.

## Offene Fragen
- Keine.

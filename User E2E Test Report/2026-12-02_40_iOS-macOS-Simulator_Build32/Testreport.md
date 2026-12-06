# Testreport Lauf 40: iOS-Simulator und macOS, Build 1.3.0 (32)

- **Datum:** 02.12.2026, ca. 09:25 bis 10:20
- **Plan:** TP-FN-001 v1.61 (`User E2E Test/Testplan_FamilyNexus.md`), **Teilumfang** (siehe „Nicht ausgeführt“)
- **Stand:** `main` @ `6aefd06b59e8f2b44916da1a11b07eeb6144d1f8`, Version 1.3.0+32, Fingerabdruck `f5c0f65dbd5b88678146b03ac2edd15900f7dc81`, Flutter 3.50.1
- **G1:** iPhone 18 Pro (Simulator), iOS 27.2, `flutter build ios --simulator --debug`, frisch installiert
- **G2:** MacBook, macOS 27.3, `flutter build macos --debug`, Bundle-ID `de.inneso.familynexus.e2e` (nur in der Build-Kopie), mit lokalen Daten aus Lauf 39
- **Server:** lokaler Docker-Synapse `https://localhost:18448` (Abweichung vom Plan), frisch aufgesetzt
- **Konto:** `fnt-1202-n1` (Wegwerfkonto), auf G1 angelegt, auf G2 als zweites Gerät angemeldet
- **Bedienung:** Testtreiber über den Dart-VM-Service (Zeiger und Text), Screenshots mit `simctl` bzw. `screencapture`; keine Eingaben von Hand
- **Tester:** Claude (Agent)

## Ergebnis

| Plattform | Ergebnis |
|---|---|
| iOS (Simulator) | **nicht belegt** (Nachtrag 05.12.2026, siehe unten): 15 ✅, 4 ⚠️, 0 ❌, 4 ⏳. Ursprünglich gemeldet: „bestanden mit Befunden“, 20 ✅, 3 ⚠️, 0 ❌. |
| macOS | **nicht bestanden**: 5 ✅, 1 ⚠️, 2 ❌ (Altdaten eines früheren Kontos sichtbar, #671) |

Gesamt nach dem Nachtrag: 20 ✅, 5 ⚠️, 2 ❌, 4 ⏳ (nach `Ergebnisse.tsv`). Ursprünglich gemeldet: 25 ✅, 4 ⚠️, 2 ❌.

## Nachtrag 05.12.2026: Bilder der Kontoanlage auf iOS belegen ihre Schritte nicht (#702, #670)

Bei der Analyse von #670 wurden alle 36 Bilder des Laufs einzeln angesehen. Acht der 27 iOS-Bilder belegen ihren Schritt nicht; die neun macOS-Bilder sind in Ordnung.

| Bild | Zeigt | Schritt |
|---|---|---|
| `A-03-G1` | „Willkommen“ mit verschobener Karte statt „Anbieter wählen“ | A-03 |
| `A-04-G1` | nur Titel und Fortschrittsbalken, die Fehlermeldung fehlt | A-04 |
| `A-05-G1` | nur Hintergrund; bytegleich mit `A-08-G1` | A-05 |
| `A-06-G1` | nur Hintergrund | A-06 |
| `A-08-G1` | nur Hintergrund; bytegleich mit `A-05-G1` | A-08 |
| `A-09-G1` | nur Hintergrund; bytegleich mit `R663-Erweitert-G1` | A-09 |
| `A-11a-G1` | nur Hintergrund | A-11 |
| `R663-Erweitert-G1` | nur Hintergrund; bytegleich mit `A-09-G1` | R663-ExpansionTile (Teil Kontoanlage) |

- Die Ergebnisse dieser Schritte hatte der Treiber über den Widget-Baum festgestellt, nicht über das Bild. Die Bilder wurden während des Laufs nicht angesehen.
- Geändert in `Ergebnisse.tsv` und in der Tabelle „Schritte“: A-04, A-06, A-08, A-09 von ✅ auf ⏳ (nicht belegt, gilt als nicht getestet); R663-ExpansionTile von ✅ auf ⚠️ (Teil Kontoanlage nicht belegt, Teil „Mitglied einladen“ belegt); A-03, A-05, A-11 bleiben ⚠️ mit Hinweis. Die ursprünglichen Beobachtungen stehen unverändert da, der Hinweis ist jeweils angehängt.
- Damit ist die gesamte Kontoanlage auf iOS (09:27:40 bis 09:34:16) durch Bilder nicht belegt. Ob die App dabei falsch dargestellt hat oder nur die Aufnahme gestört war, ist offen (#670).
- Lauf 40 war und ist kein Beleg für `docs/release-e2e/1.3.0+32.md`.

## Befunde

| Issue | Schritt | Befund |
|---|---|---|
| #671 | C-03, C-05 (G2) | ❌ Nach beendeter Sitzung und Anmeldung eines anderen Kontos zeigt die Mac-App Termine (auch private) und Einkaufseinträge des früheren Kontos. Widerspricht E-32. Einzelheiten nur in `secure/release-e2e/`. Ob das auch iOS betrifft, wurde nicht geprüft (G1 war frisch installiert). |
| #670 | A-05 (G1) | ⚠️ Einmalig rote Flutter-Fehlerseite (`debugNeedsLayout`) im Schritt „Konto erstellen“; in sechs Wiederholungen nicht wieder aufgetreten. Einfluss des Testtreibers nicht ausgeschlossen. |
| #669 | A-11 (G1) | ⚠️ Nach „Familie gründen“ fehlt die Erfolgsansicht „Jetzt einladen“ (Bestand mit freigeschalteten Kontakten). |
| – | A-03 (G1) | ⚠️ Schritt „Anbieter wählen“ weicht im Aufbau vom Planwortlaut ab; einmaliger, nicht wiederholbarer Rücksprung auf „Willkommen“. |
| – | V-04 (G2) | ⚠️ Lokale Daten der Mac-Test-App vor dem Lauf nicht gelöscht (Abweichung von der Vorbereitung; dadurch wurde #671 sichtbar). |

## Plattform-Pflichtschritte aus #663 (Umstellung auf `material_ui`)

- Sichtprüfung der Material-Widgets: Datumswahl, „Erweitert“ (Kontoanlage, Anmeldung, „Mitglied einladen“), Auswahlfelder, Schalter, Navigationsleiste unten (iOS) und am Rand (macOS), Kalender: ohne Auffälligkeit.
- **Nachtrag 05.12.2026:** „Erweitert“ in der Kontoanlage ist auf iOS nicht belegt (Bild `R663-Erweitert-G1` zeigt nur den Hintergrund); auf macOS ist es durch `R663-Erweitert-G2` belegt.
- **Nicht geprüft:** VoiceOver (Vorlesestruktur, Rolle der Navigationsleiste), helles Design.

## Schritte

| ID | Gerät | Erg. | Beobachtet | Screenshots |
|---|---|---|---|---|
| V-01 | – | ✅ | main = origin/main @ 6aefd06b, version 1.3.0+32, Fingerabdruck f5c0f65d… (logs/V-01.txt) | – |
| V-02 | G1 | ✅ | Simulator: 1.3.0 (32) nach Neuinstallation (vorher 1.2.3 (31)); logs/V-02.txt | – |
| V-04 | G1 | ✅ | App deinstalliert, Simulator-Schlüsselbund zurückgesetzt, Build 32 installiert; Start zeigt „Willkommen“ | A-01-G1 |
| A-01 | G1 | ✅ | Willkommen mit drei Wegen, drei Hinweisen und Sprachwahl (dunkel). Kaltstart-Zeit und heller Modus hier nicht geprüft. | A-01-G1 |
| A-02 | G1 | ✅ | English: Texte sofort englisch; Deutsch: sofort wieder deutsch, ohne Neustart | A-02a-G1, A-02b-G1 |
| A-03 | G1 | ⚠️ | Schritt 1 von 4 „Anbieter wählen“ mit „matrix.org (empfohlen)“ und „Anderer Anbieter oder eigener Server“ (Aufbau weicht vom Planwortlaut „Erweitert“ ab). Beobachtung, nicht wiederholbar: Beim allerersten Öffnen nach dem ersten Sprachwechsel stand die App wenige Sekunden später wieder auf „Willkommen“; vier Wiederholungen (auch nach Neuinstallation) ohne Befund. **Nachtrag 05.12.2026 (#702, #670):** Das Bild A-03-G1 zeigt „Willkommen“ mit verschobener Karte, nicht „Anbieter wählen“. Der Schritt ist durch das Bild nicht belegt. | A-03-G1 |
| A-04 | G1 | ⏳ | nicht-vorhanden.invalid: „… ist gerade nicht erreichbar. Prüfe deine Internetverbindung.“ (beim ersten Versuch erschien die Meldung nicht innerhalb von 4 s) **Nachtrag 05.12.2026 (#702, #670):** Das Bild A-04-G1 zeigt nur Titel und Fortschrittsbalken, die gemeldete Fehlermeldung fehlt. Ergebnis war ✅ (über den Widget-Baum festgestellt); der Schritt ist nicht belegt und gilt als nicht getestet. | A-04-G1 |
| A-05 | G1 | ⚠️ | localhost:18448 (lokaler Synapse statt Hetzner-Testserver, Abweichung vom Plan): „Betreiber: localhost“, „Kontakt: nicht angegeben“, Metadaten-Hinweis; Schritt 2 von 4 mit allen Feldern. BEFUND, nicht wiederholbar: Beim allerersten „Weiter“ zeigte „Konto erstellen“ eine rote Flutter-Fehlerseite (Assertion object.dart:4329 debugNeedsLayout, Debug-Build); Zurück und erneut „Weiter“ zeigte das Formular. Sechs Wiederholungen (auch nach Neuinstallation und mit angehaltener Serverprüfung) ohne Fehler. Issue #670. **Nachtrag 05.12.2026 (#702, #670):** Das Bild A-05-G1 zeigt nur den Hintergrund und ist bytegleich mit A-08-G1. Das Formular ist durch kein Bild belegt; A-05-G1-Fehler (rote Fehlerseite) belegt den Befund. | A-05-G1-Fehler, A-05-G1 |
| A-06 | G1 | ⏳ | Jörg Müßig → joerg.muessig, „Der Benutzername ist frei.“ **Nachtrag 05.12.2026 (#702, #670):** Das Bild A-06-G1 zeigt nur den Hintergrund. Ergebnis war ✅ (über den Widget-Baum festgestellt); der Schritt ist nicht belegt und gilt als nicht getestet. | A-06-G1 |
| A-08 | G1 | ⏳ | Benutzername fnt-1202-n1 bleibt nach Namensänderung auf „Test N1“; abweichende Wiederholung: „Die Passwörter stimmen nicht überein.“, Knopf aus; gleich: Knopf an. Teilumfang (7 Zeichen, Augen-Symbol nicht geprüft) **Nachtrag 05.12.2026 (#702, #670):** Das Bild A-08-G1 zeigt nur den Hintergrund und ist bytegleich mit A-05-G1. Ergebnis war ✅ (über den Widget-Baum festgestellt); der Schritt ist nicht belegt und gilt als nicht getestet. | A-08-G1 |
| A-09 | G1 | ⏳ | Konto angelegt, kein Zusatzschritt, „Dein Notfall-Schlüssel“, Schritt 3 von 4 **Nachtrag 05.12.2026 (#702, #670):** Das Bild A-09-G1 zeigt nur den Hintergrund und ist bytegleich mit R663-Erweitert-G1. Ergebnis war ✅ (über den Widget-Baum festgestellt); der Schritt ist nicht belegt und gilt als nicht getestet. | A-09-G1 |
| A-10 | G1 | ✅ | Schlüssel erscheint (12 Gruppen) und bleibt 20 s stehen; „Kopiert. …“; Häkchen schaltet „Weiter“ frei. „Als Datei speichern“ nicht ausgeführt (Systemdialog) | – |
| A-11 | G1 | ⚠️ | Hinweise zu Moderator und Einwilligung vorhanden, darunter der Abschnitt „Ohne Familie fortfahren (nur Kontakte)“. Nach „Familie gründen“ erscheint NICHT „Fertig! … Später / Jetzt einladen“, sondern direkt die Einführungstour (Bestand mit freigeschalteten Kontakten, schon vor #663; Issue #669) **Nachtrag 05.12.2026 (#702, #670):** Das Bild A-11a-G1 zeigt nur den Hintergrund; die Hinweise zu Moderator und Einwilligung sind durch kein Bild belegt. A-11-G1 ist in Ordnung. | A-11a-G1, A-11-G1 |
| A-12 | G1 | ✅ | Tour Kalender/Chat/Einkauf (Schritt 1 bis 3 von 3), „Los geht’s“, danach „Heute“ mit Karten und Navigationsleiste (Heute, Kalender, Chat, Einkauf, Aufgaben) | A-12-G1 |
| B-Termin | G1 | ✅ | Neuer Termin „Lauf 40 geteilt“ am 3.12., Material-Datumswahl deutsch und korrekt dargestellt; zuerst als Privat gespeichert (Tipp auf „Geteilt“ kam beim ersten Mal nicht an, vermutlich Treiber nach Schließen der Tastatur), über „Termin bearbeiten“ auf Geteilt gestellt: Detail zeigt Geteilt, Antwort-Knöpfe, „Im Chat teilen“, Erinnerungen | B-Datumswahl-G1, B-Termin-G1, B-Termin-geteilt-G1 |
| B-Chat | G1 | ✅ | Familien-Chat „Ende-zu-Ende-verschlüsselt“; Nachricht gesendet und mit Uhrzeit angezeigt | B-Chat-G1 |
| B-Einkauf | G1 | ✅ | „Milch“ hinzugefügt, „Zu besorgen (1)“ | B-Einkauf-G1 |
| B-Aufgaben | G1 | ✅ | Aufgaben-Bereich leer mit Hinweis und „Neue Aufgabenliste“ (Liste nicht angelegt) | – |
| R663-ExpansionTile | G1 | ⚠️ | Sichtprüfung material_ui: „Erweitert“ in Kontoanlage und in „Mitglied einladen“ klappt auf und zu, Darstellung ohne Auffälligkeit; Feld „Per Benutzer-ID einladen“ und „Einladen“ sichtbar. VoiceOver nicht geprüft (Simulator, kein Screenreader-Lauf) **Nachtrag 05.12.2026 (#702, #670):** Das Bild R663-Erweitert-G1 zeigt nur den Hintergrund und ist bytegleich mit A-09-G1. Ergebnis war ✅; der Teil „Erweitert in der Kontoanlage“ auf iOS ist nicht belegt. R663-Familie-Erweitert-G1 („Mitglied einladen“) ist in Ordnung. | R663-Erweitert-G1, R663-Familie-Erweitert-G1 |
| B-Menue | G1 | ✅ | Menü: Familie, Einstellungen, Datenschutzerklärung; „Version 1.3.0 (32)“ | B-Menue-G1 |
| B-Einstellungen | G1 | ✅ | Darstellung (Sprache, Design, Akzentfarbe), Konto (Server localhost, @fnt-1202-n1:localhost), „Dieses Gerät ist verifiziert.“, Erinnerungen, Benachrichtigungen, Kassenbuch, Kontakte, Datenschutz. Design steht auf „Dunkel“; helles Design auf G1 nicht geprüft | B-Einstellungen-G1 |
| I-Einschalten | G1 | ✅ | „Kontakte einschalten?“ mit Erklärung; nach dem Einschalten: Gruppen, Deine Kontakte, Meine Kontakt-ID, „Kontakt hinzufügen“ | I-Kontakte-G1, I-Kontakte-an-G1 |
| J-Kassenbuch | G1 | ✅ | Kassenbuch-Bereich öffnet: „Noch kein Kassenbuch. …“, „Neues Kassenbuch“ (keines angelegt) | J-Kassenbuch-G1 |
| V-02 | G2 | ✅ | Mac-Test-App (Debug, Bundle-ID de.inneso.familynexus.e2e, nur in der Build-Kopie geändert): 1.3.0 (32); macOS 27.3 | – |
| V-04 | G2 | ⚠️ | Nach dem Entsperren startet die Mac-Test-App; sie hatte noch lokale Daten aus Lauf 39 (Konto des abgebauten Servers) und zeigt „Deine Sitzung wurde beendet … Melde dich neu an.“ statt „Willkommen“. Lokale Daten nicht vorab gelöscht (Abweichung); die Meldung selbst ist das erwartete Verhalten bei ungültiger Sitzung. | V-04-G2 |
| C-01 | G2 | ✅ | Anmelden → Erweitert → „Anderen Anbieter verwenden“ → localhost:18448: „Dein Konto liegt bei localhost.“; Benutzername und Passwort von N1; „Anmelden“ | R663-Erweitert-G2, C-01-G2 |
| C-02 | G2 | ✅ | „Dieses Gerät freischalten“, Schritt 2 von 3: „Mit „FamilyNexus iOS“ bestätigen“ und Feld Notfall-Schlüssel; mit dem Schlüssel aus A-10 freigeschaltet, danach Hauptansicht (Bestätigung über das andere Gerät nicht geprüft) | C-02-G2 |
| C-03 | G2 | ❌ | Hauptansicht mit Navigationsleiste am Rand; geteilter Termin „Lauf 40 geteilt“ von G1 ist da. BEFUND: Zusätzlich erscheinen zwei Termine „Test Serie“ (Privat, wöchentlich, „Von „Ehemaliges Mitglied““) aus den lokalen Daten des Kontos von Lauf 39 (anderes Konto, abgebauter Server). Laut E-32 müssen lokale Termine des Vorgängers beim Kontowechsel gelöscht sein. Bleibt nach Neustart der App bestehen. Auf G1 nicht vorhanden. Issue #671. | C-03-G2, C-03b-Altdaten-G2 |
| C-04 | G1, G2 | ✅ | Chat in beide Richtungen: Nachricht von G1 auf G2 lesbar (nach Freischalten mit Notfall-Schlüssel), Antwort von G2 auf G1 lesbar; Chat zeigt nach dem Einschalten der Kontakte die Reiter „Familie“ und „Kontakte“ | C-04-Chat-G2, C-04-Chat-G1 |
| C-05 | G1, G2 | ❌ | Einkaufszettel gleicht in beide Richtungen ab („Milch“ von G1 auf G2, „Brot vom Mac“ von G2 auf G1). BEFUND: G2 zeigt zusätzlich „Mehl“ und „Salz“ (Gruppe Aldi, „zuletzt von „Ehemaliges Mitglied““) aus den lokalen Daten des Kontos von Lauf 39; auf G1 erscheinen sie nicht. Issue #671. | C-05-Einkauf-G2, C-05-Einkauf-G1 |
| C-06 | G2 | ✅ | Kalender in der breiten Ansicht (Navigationsleiste am Rand, Monat, Tag/Woche/Monat/Agenda): Darstellung der material_ui-Widgets ohne Auffälligkeit. Punkte am 30.11., 2.12. und 16.12. stammen aus den Altdaten (#671), der 3.12. ist „Lauf 40 geteilt“. VoiceOver an der Navigationsleiste nicht geprüft. | C-06-Kalender-G2 |

## Nicht ausgeführt (gilt als nicht getestet)

- Abschnitte D bis H des Plans, Zusammenspiel zweier Nutzer (Einladung, Beitritt, Zu- und Absagen), Kontakte und Gruppen über das Einschalten hinaus (Abschnitt I), Kassenbuch über das Öffnen hinaus (Abschnitt J).
- A-07, A-08b, Teile von A-08 und A-10 („Als Datei speichern“), B-Schritte zu Erinnerungen, App-Sperre, Avataren, Dateien, Löschen lokaler Daten.
- Benachrichtigungen (Berechtigung nicht erteilt), Systemdialoge, VoiceOver, helles Design, große Schrift.
- Echtes iPhone, signierte Release-Builds, matrix.org, `tool/e2e.sh` in diesem Lauf (zuletzt beim Test zu #663 bestanden).
- Aufräumen (F-06 bis F-08): Konto und Familie bestehen auf dem lokalen Test-Server weiter, bis er abgebaut wird.

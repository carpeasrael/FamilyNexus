# Veröffentlichung in Google Play und App Store

> **Hinweis (#709, E-116):** Die Ordner `store/` und `docs/export-compliance/` liegen seit dem 09.12.2026 nicht mehr im Repository, sondern nur lokal beim Herausgeber, und sind in `.gitignore` ausgeschlossen. Die Pfadangaben in diesem Dokument beschreiben den lokalen Ablageort. Die im Dokument genannten Tests zu diesen Dateien sind entfallen. `privacyPublisherBody` wird nicht mehr gegen die Erklärung geprüft; ein Test bindet nur noch genau eine E-Mail-Adresse. Nach außen maßgeblich ist die veröffentlichte Datenschutzerklärung auf der Website; die Angabe „(maßgeblich)“ bei der deutschen Erklärung bezieht sich nur noch auf die lokale Vorlage. `tool/make_icons.py` und `tool/preview/compose_store_images.py` schreiben ihre Ausgaben lokal unter `store/`; eingecheckt wird davon nichts.

Stand: 2026-12-04. Alles, was sich ohne Konten und Zugangsdaten vorbereiten lässt, ist erledigt. Was der Herausgeber noch
tun muss, steht in Abschnitt 1. Rechtliche Angaben sind Hinweise, keine Rechtsberatung.

## 1. Was der Herausgeber noch beisteuern muss (nicht automatisierbar)

| # | Punkt | Wo |
|---|---|---|
| 1 | **Entwicklerkonten:** Google Play Console, Apple Developer Program (kostenpflichtig; Organisationskonten brauchen u. a. eine D-U-N-S-Nummer) | Play Console / developer.apple.com |
| 2 | **Verantwortlicher, Anschrift, Kontakt** (Impressum): in `store/privacy/privacy-policy.de.md` eingetragen; die englische Fassung ist eine Übersetzung davon und übernimmt die Angaben unverändert | `store/privacy/` |
| 3 | **Datenschutzerklärung öffentlich hosten** (feste URL); URL in beiden Stores eintragen. Die App verlinkt seit #635 bei deutscher App-Sprache die deutsche und sonst die englische Fassung auf der Website (`https://familynexus.inneso.de/datenschutz.html`, `https://familynexus.inneso.de/en/datenschutz.html`; Vorgabe des Issues #635; eine ausdrückliche Bestätigung des Herausgebers für die englische Fassung liegt nicht vor). Maßgeblich bleibt die deutsche Fassung. Zusätzlich Support-URL und Support-Mail | Hosting des Herausgebers |
| 4 | **Upload-Schlüssel erzeugen**: `tool/create_upload_key.sh` (legt `android/key.properties` an, nicht eingecheckt) und den Schlüssel mehrfach sichern | lokal |
| 5 | **Apple-Team-ID** in `ios/ExportOptions.plist` (`HIER_TEAM_ID_EINTRAGEN`) eintragen; in Xcode mit dem Apple-Konto anmelden; Bundle-ID `de.inneso.familynexus` bei Apple registrieren | lokal / developer.apple.com |
| 6 | **Prüfkonto** für die Review: ein Matrix-Konto (z. B. auf matrix.org) mit eingerichteter Schlüsselsicherung, Moderator einer Beispielfamilie mit zweitem Mitglied und Beispieldaten (#15); Benutzername und Passwort in App Store Connect („Anmeldeinformationen“) und in der Play Console („App-Zugriff“), den **Notfall-Schlüssel** in den Review-Notizen (Platzhalter ersetzen, Punkt 4.8) hinterlegen. Neuer Schlüssel: Einstellungen → „Notfall-Schlüssel und Geräte“ → „Neuen Notfall-Schlüssel erstellen“ (E-72) | Stores |
| 7 | **Test auf echten Geräten** (Android und iPhone): Anmeldung, Verifizierung, Chat, Erinnerungen, Deep Link, App-Sperre, Backup-Verhalten. Bisher nur Emulator/Simulator und Ende-zu-Ende-Tests gegen Synapse (siehe OFFEN.md) | Geräte |
| 8 | **Screenshots** (`store/screenshots/`, siehe Abschnitt 5) prüfen bzw. mit eigenen Daten ersetzen | `store/` |
| 9 | **Rechtliche Prüfung AGPL ↔ App-Store-Bedingungen** (Abschnitt 6) | Herausgeber/Rechtsberatung |
| 10 | **Exportnachweis Verschlüsselung** (Apple/US-Ausfuhrrecht) beantworten (Abschnitt 4) | App Store Connect |

## 2. Vorbereitet im Repository

| Bereich | Stand |
|---|---|
| Version | `pubspec.yaml`: `1.2.2+23` (Name+Buildnummer). Jeder Upload braucht eine **höhere Buildnummer** (`+2`, …) |
| Kennungen | Android `de.inneso.familynexus`; iOS/macOS `de.inneso.familynexus` (vereinheitlicht) |
| Symbole | `tool/make_icons.py` erzeugt alle Größen (Android adaptiv + Legacy, iOS ohne Alpha, macOS) sowie `store/graphics/` (Play-Symbol 512, App-Store-Symbol 1024, Funktionsgrafik 1024×500) |
| Android | Release: R8/Shrink, `--obfuscate`, Symbole für native Bibliotheken, unsigniert ohne `key.properties`; **App Bundle:** `tool/build_release.sh aab` (≈ 79 MB) |
| iOS | iPhone-only (`TARGETED_DEVICE_FAMILY=1`, keine iPad-Screenshots nötig), Mindestversion iOS 15, `PrivacyInfo.xcprivacy` (kein Tracking, keine Datenerhebung), Face-ID-Hinweistext, `ios/ExportOptions.plist`, Build `tool/build_ios_release.sh` (`--check` ohne Signatur) |
| Store-Texte | `store/metadata/android/{de-DE,en-US}` (Titel, Kurz-/Langbeschreibung) und `store/metadata/ios/{de-DE,en-US}` (Name, Untertitel, Beschreibung, Schlüsselwörter, Werbetext, Neuerungen) + `review_notes.txt` (je für iOS und macOS, englisch und deutsch; `test/store/review_notes_test.dart` prüft, dass jede zitierte Beschriftung in der App vorkommt); Längen sind gegen die Store-Grenzen geprüft |
| Datenschutz | `store/privacy/privacy-policy.de.md` (maßgeblich) und `privacy-policy.en.md` (Übersetzung); beide sind eigene Fassungen und nicht identisch zum Text in der App (`privacy*`-Schlüssel in `lib/l10n/`). Der Text in der App ist eine Zusammenfassung: Er darf der Erklärung nicht widersprechen und verlinkt sie in der letzten Karte der Datenschutzseite (#635, Nachtrag zu E-84). Die App verlinkt seit #635 bei deutscher App-Sprache die deutsche und sonst die englische Fassung auf der Website (`https://familynexus.inneso.de/datenschutz.html`, `https://familynexus.inneso.de/en/datenschutz.html`; Vorgabe des Issues #635; eine ausdrückliche Bestätigung des Herausgebers für die englische Fassung liegt nicht vor). Maßgeblich bleibt die deutsche Fassung. Die Aussagen der Zusammenfassung sichert `test/l10n/privacy_summary_claims_test.dart`, den Link `test/features/privacy_full_policy_link_test.dart` (er verlangt beide Adressen wörtlich in diesem Dokument; ob die Website erreichbar und inhaltsgleich mit `store/privacy/*.md` ist, prüft kein Test). Regel: Ändern sich Herausgeber, Anschrift oder Kontakt in der Erklärung, ändert sich `privacyPublisherBody` (de und en) im selben PR; der Test liest Name, Anschrift und E-Mail aus `store/privacy/privacy-policy.<lang>.md` und erzwingt es. Weiter gilt: Strukturgleichheit sichert `test/store/privacy_policy_parity_test.dart`; dass Abschnitt 6 die Meldungen zu Chat und Einkauf und die Zahl am App-Symbol nennt (wie `privacy5Body`, E-88), sichert `test/store/privacy_policy_notifications_test.dart` (#296) |

## 3. Google Play

1. **Schlüssel:** `tool/create_upload_key.sh`. Play App Signing aktivieren (Google verwaltet den App-Signaturschlüssel, du lädst mit dem Upload-Schlüssel hoch).
2. **Bauen:** `tool/build_release.sh aab` → `build/app/outputs/bundle/release/app-release.aab`. Obfuskierungs-Symbole aus `debug-info/` aufbewahren und in der Play Console hochladen (Deobfuskierungsdatei: `build/app/outputs/mapping/release/mapping.txt`).
3. **Store-Eintrag:** Texte aus `store/metadata/android/`, Symbol/Funktionsgrafik aus `store/graphics/`, Screenshots: das fertige Play-Bilderpaket `store/screenshots/android/<de-DE|en-US>/phoneScreenshots/` (7 Telefonbilder je Sprache, 1080×1920, PNG ohne Alpha, mit Überschrift; Play verlangt mind. 2, Telefon, Seitenverhältnis höchstens 2:1; **Vorgaben aus dem Kenntnisstand, nicht gegen die Konsole geprüft**), Hochladen von Hand je Sprache.
4. **App-Inhalt (Fragebögen):**
   - *Datenschutzerklärung:* URL aus Punkt 1.3.
   - *Werbung:* enthält keine Werbung.
   - *Zielgruppe:* **18+ (Erwachsene)** – empfohlen, um die Families-Richtlinien zu vermeiden. Kinder können nur über Einladung eines Moderators Mitglied sein (Hinweis in der App). Entscheidung E-47; bei anderer Wahl gelten zusätzliche Anforderungen.
   - *App-Zugriff:* eingeschränkt → Prüfkonto angeben (Punkt 1.6).
   - *Inhaltseinstufung (IARC):* Kommunikations-App ohne Gewalt/Sexualität/Glücksspiel; Nutzer können Nachrichten austauschen.
   - *Berechtigungen:* `USE_EXACT_ALARM` – **Begründung:** Kalender-App, Erinnerungen an Termine müssen zur eingestellten Zeit erscheinen (zulässiger Kernzweck laut Richtlinie); `POST_NOTIFICATIONS` für diese Erinnerungen; `RECEIVE_BOOT_COMPLETED` zum Neuplanen nach Neustart; `INTERNET` für die Matrix-Verbindung.
   - *Datensicherheit:* siehe Tabelle unten.
5. **Test:** Neue private Entwicklerkonten müssen laut Google zunächst einen **geschlossenen Test mit einer Mindestzahl an Testern über mehrere Wochen** durchlaufen, bevor die Produktion freigegeben wird (aktuelle Zahlen in der Play Console prüfen).

### Datensicherheit (Vorschlag – Verantwortung für die endgültigen Angaben liegt beim Herausgeber)

Der Herausgeber betreibt keinen Server und erhält keine Daten. Die App sendet Daten ausschließlich an den **vom Nutzer gewählten Matrix-Server**; Inhalte sind Ende-zu-Ende-verschlüsselt, Metadaten (Benutzer-ID, Zeitpunkte, Raumgröße, Geräte, Raum- und Profilnamen, öffentliche Lesebestätigungen, die Wahl eines der zwölf eingebauten Avatare als nicht verschlüsselter Raumzustand, Größe und Zeitpunkt eines verschlüsselten Avatar-Fotos, bei Kassenbüchern Mitglieder, Zeitpunkte und Größen der Ereignisse) sieht der Serverbetreiber. „Daten werden nicht erhoben“ bleibt zutreffend: der Herausgeber erhält nichts.

| Datentyp | Erfasst? | Geteilt? | Hinweis |
|---|---|---|---|
| Nachrichten, Dateien, Kalenderereignisse, Kalender-Themen (Name, Farbe), Geburts- und Gedenktage (Name, Datum, auch Dritter und Verstorbener; angelegte Einträge bleiben nach Kontolöschung für die Familie bestehen), Ferien und Urlaub (Name, Zeitraum; beim Urlaub das Mitglied; für alle Familienmitglieder sichtbar), Einkaufsliste, Aufgabenlisten | ja, auf Wunsch des Nutzers an den gewählten Matrix-Server | nein (an Familienmitglieder, vom Nutzer gesteuert) | Ende-zu-Ende-verschlüsselt, „Daten werden bei der Übertragung verschlüsselt“: ja |
| Nutzer-ID (Matrix-ID), Anzeigename | ja (Anmeldung am gewählten Server) | nein | nötig für die App-Funktion, nicht optional |
| Avatar-Wahl (eine Kennung aus zwölf, kein Bild) | ja, als Raumzustand im Familienraum beim gewählten Matrix-Server, nicht Ende-zu-Ende-verschlüsselt | nein (sichtbar für Familienmitglieder und den Serverbetreiber) | optional; bleibt nach Entfernen oder Kontolöschung im Raum stehen (E-101) |
| Avatar-Foto (freiwillig gewählt, quadratisch zugeschnitten, klein, ohne Ortsangaben und Kameradaten) | ja, Ende-zu-Ende-verschlüsselt als Ereignis im Familienraum beim gewählten Matrix-Server; der Betreiber sieht nur Größe und Zeitpunkt | nein (nur Familienmitglieder, vom Nutzer gesteuert) | optional; Moderatoren können es aus der Anzeige nehmen; bleibt nach Kontolöschung verschlüsselt im Raumverlauf, vorher in der App entfernbar („Foto zuerst entfernen“); Hinweis zur Einwilligung bei Kindern vor jeder Auswahl (E-111) |
| Kassenbuch (Datum, Geschäft, Betrag, Währung, Notiz; optional ein verkleinertes Foto des Bons ohne Kameradaten und Ortsangaben) | ja, Ende-zu-Ende-verschlüsselt als Ereignisse in einem eigenen Raum je Buch beim gewählten Matrix-Server; der Betreiber sieht Mitglieder, Zeitpunkte, Größen und dass der Raum ein Kassenbuch der Familie ist | nein (nur Mitglieder des Buchs, vom Nutzer gesteuert) | optional, nur Moderatoren; neu Eingeladene sehen den bisherigen Verlauf; Löschen erzeugt ein neues Ereignis, frühere Fassungen bleiben im Verlauf, nur die eigene Bon-Datei wird nach bestem Bemühen geschwärzt; nach Kontolöschung bleiben Einträge im Buch bei den Mitgliedern (E-113). **Funktion freigeschaltet (`CashBookFlags.enabled = true`); Store-Beschreibung und Release-Notes nennen sie seit 1.3.0 (#655), die Screenshots zeigen sie nicht** |
| Lesestatus (öffentlicher Lesemarker: bis zu welcher Nachricht jemand gelesen hat, mit Zeitpunkt) | ja, beim gewählten Matrix-Server, nicht Ende-zu-Ende-verschlüsselt | nein (sichtbar für den Serverbetreiber und den Anbieter der Gesprächspartner) | optional, Standard an, unter „Lesebestätigung senden“ abschaltbar; bereits gesendete Marker lassen sich nicht zurücknehmen (E-106) |
| Standort, Kontakte, Fotos (automatisch), Gesundheit, Zahlungs- und Kontodaten | nein | – | „Finanzen“ im Sinne von Zahlungs- und Kontodaten; vom Nutzer von Hand notierte Beträge eines Kassenbuchs sind Nutzerinhalt (Kassenbuch-Zeile). Die endgültige Einstufung (z. B. „Finanzinformationen“ in Google Play) trifft der Herausgeber in der Konsole |
| Kennungen für Werbung / Analyse / Absturzberichte | nein | – | keine Telemetrie, keine SDKs |
| Löschung | Nutzer löscht lokale Daten in der App („Alle lokalen Daten löschen“) und das Konto beim Anbieter („Konto löschen“, E-73); übrige Serverdaten beim Betreiber des Matrix-Servers | | Konto-Löschung in der App angestoßen |

## 4. App Store (iOS)

1. **Vorbereiten:** Bundle-ID registrieren, in Xcode anmelden, Team-ID eintragen (Punkt 1.5). App in App Store Connect anlegen (Name `FamilyNexus`, Primärsprache Deutsch, SKU frei).
2. **Bauen:** `tool/build_ios_release.sh` (erzeugt eine signierte IPA in `build/ios/ipa/`). Zum Hochladen: Xcode-Werkzeug **Transporter** oder `xcrun altool --upload-app`. Obfuskierungssymbole (`debug-info/`) aufbewahren.
3. **Eintrag:** Texte aus `store/metadata/ios/`, Symbol `store/graphics/app-store-icon-1024.png`, Screenshots für 6,9″ (1320×2868) und 6,1″/6,3″ (1179×2556 oder 1206×2622) – nur iPhone; App-Vorschauvideos (optional) 1920×886 bzw. 886×1920.
4. **App-Datenschutz (Nährwertkennzeichen):** „Daten werden nicht erhoben“ ist zutreffend, weil der Herausgeber keine Daten erhält; Inhalte gehen verschlüsselt an den vom Nutzer gewählten Server. Beim Ausfüllen die Abschnitte 3 (Tabelle) und die `PrivacyInfo.xcprivacy` zugrunde legen; Bibliotheken bringen eigene Manifeste mit (im Xcode-Datenschutzbericht des Archivs prüfen).
5. **Altersfreigabe:** Fragebogen: keine anstößigen Inhalte; Nachrichtenaustausch ja; kein freier Webzugang.
6. **Verschlüsselung (Exportnachweis):** Die App verwendet Ende-zu-Ende-Verschlüsselung (Standardverfahren, keine proprietäre Kryptografie). Bei „Verwendet Ihre App Verschlüsselung?“ → *Ja*, Standardalgorithmen → die Ausnahme für Massenmarkt-/Standardverschlüsselung ist typisch, kann aber eine jährliche Selbstklassifizierung gegenüber der US-Behörde verlangen. Bewusst **nicht** in der `Info.plist` hinterlegt (`ITSAppUsesNonExemptEncryption`), damit der Herausgeber die Antwort bei jedem Upload ausdrücklich gibt.
7. **Richtlinien:** *Konto-Löschung* (5.1.1 v): Die App legt Konten an (E-55), deshalb Einstellungen → Konto → „Konto löschen“ (E-73): bei Anbietern mit Passwort-Anmeldung direkt in der App mit Passwortbestätigung, bei Anmeldung beim Anbieter (matrix.org) über dessen Löschseite, die die App in einer eingebetteten Ansicht zeigt (`account_management_uri` mit `action=org.matrix.account_deactivate`, E-91, E-102); danach löscht die App alle lokalen Daten. Lokale Datenlöschung ist zusätzlich vorhanden. *Anmeldung mit Apple:* nur bei Drittanbieter-Anmeldung nötig → nicht anwendbar. *Nutzerinhalte* (1.2): Nachrichten gehen nur zwischen eingeladenen Familienmitgliedern; Moderatoren können Mitglieder entfernen; Nutzer können Nachrichten **melden** (Langdruck auf die Nachricht → „Nachricht melden“, Meldung an den Serverbetreiber) und Absender **blockieren** (Nachricht oder Mitgliederliste; Aufheben unter Einstellungen → Blockierte Mitglieder), siehe E-48. Die Review-Hinweise nennen den Weg dorthin.
8. **Review-Hinweise:** `store/metadata/ios/review_notes.txt` bzw. `store/metadata/macos/review_notes.txt` einfügen, den Platzhalter `<EMERGENCY KEY OF THE REVIEW ACCOUNT>` durch den Notfall-Schlüssel des Prüfkontos ersetzen (nie ins Repository) und Benutzername/Passwort unter „Anmeldeinformationen“ angeben (Punkt 1.6). Erst einreichen, wenn das Prüfkonto vorbereitet ist (#15). Vorher den Ablauf der Notizen einmal am Gerät mit genau diesem Build nachvollziehen; Notizen, Build und Bildschirmaufnahme müssen übereinstimmen. Die Notizen beschreiben die Anmeldung bei matrix.org in der eingebetteten Ansicht der Anbieterseite in der App (E-102; das Anmeldefenster des Systems aus E-91 nur noch als Ausweichweg bei einem Ladefehler). Die eingebettete Ansicht ist nicht gegen Apples Prüfung erprobt; lehnt Apple sie ab, ist `SFSafariViewController` als iOS-Rückfall vorgesehen (E-102).

### 4a. In Xcode zum Hochladen vorbereiten (iOS und macOS)

Einmalig je Plattform (Team-ID: developer.apple.com → Membership):

1. App-ID `de.inneso.familynexus` registrieren (Developer-Portal → Identifiers) und in App Store Connect je Plattform einen App-Eintrag anlegen (iOS und macOS können unter einem Eintrag mit derselben Bundle-ID laufen).
2. Team-ID in `ios/ExportOptions.plist` **und** `macos/ExportOptions.plist` eintragen (`HIER_TEAM_ID_EINTRAGEN` ersetzen).
3. Versionen kommen aus `pubspec.yaml` (`1.2.2+23` → Version 1.2.2, Build 23) und gelten für beide Plattformen; vor jedem Upload die Buildnummer erhöhen.
4. Vor jedem Build den Release-Review ausführen (`/release-review` in Claude Code) und den Bericht unter `docs/release-reviews/` mergen. Ohne passenden Bericht bricht der Workflow `Release` ab (E-75).

Archiv bauen (die Skripte setzen Obfuskierung und Debug-Symbole, ein reines „Product → Archive“ in Xcode ohne vorherigen Flutter-Build tut das nicht):

| Plattform | Befehl | Ergebnis |
|---|---|---|
| iOS | `tool/build_ios_release.sh` | signierte IPA in `build/ios/ipa/` |
| macOS | `tool/build_macos_release.sh` | signiertes Paket in `build/macos/export/` |
| macOS | `tool/build_macos_release.sh --xcode` | Archiv, das sich im Xcode-Organizer öffnet (Distribute App → App Store Connect → Upload) |
| beide | `… --check` | nur Übersetzbarkeit, ohne Signatur (kein Upload möglich) |
| macOS (Download) | `tool/build_macos_dmg.sh` | Developer-ID-signierte, notarisierte DMG in `build/macos/dmg/` |

**In der CI** (Job `apple` in `.github/workflows/release.yml`, läuft bei jedem Versions-Tag oder manuell mit `build=apple`): baut DMG, macOS-Paket und IPA auf einem macOS-Runner. Die DMG hängt am GitHub-Release, IPA und Paket liegen als Workflow-Artefakt `appstore-<tag>-run<n>` (zum Hochladen mit Transporter). Signiert wird cloudverwaltet über einen App-Store-Connect-API-Schlüssel, der zugleich die DMG notarisiert. Einmalig einrichten:

1. App Store Connect → Benutzer und Zugriff → Integrationen → App-Store-Connect-API: Schlüssel mit Rolle **Admin** anlegen (nötig, damit Xcode Distribution- und Developer-ID-Zertifikate cloudverwaltet anlegen darf), `.p8` herunterladen.
2. Repository-Secrets: `APPLE_API_KEY_BASE64` (`base64 -i AuthKey_XXXX.p8`), `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`.

Ohne diese Secrets baut der Job nur eine unsignierte DMG zum Testen (Artefakt `macos-unsigned-…`, nicht am Release).

Alternativ in Xcode: `ios/Runner.xcworkspace` bzw. `macos/Runner.xcworkspace` öffnen → Target *Runner* → *Signing & Capabilities* → Team wählen (*Automatically manage signing*) → *Product → Archive* → Organizer → *Distribute App*. Vorher einmal `tool/build_*_release.sh --check` laufen lassen.

Stand der Vorbereitung (ohne Signatur geprüft, 2026-10-22): iOS-Release 30 MB, macOS-Release 67 MB (arm64 + x86_64); Version 1.0.4 (5); macOS: App-Sandbox mit `network.client` und `files.user-selected.read-write`, Kategorie *Produktivität* (`LSApplicationCategoryType`), Mindestversion macOS 12; iOS: iPhone, Mindestversion iOS 15, `PrivacyInfo.xcprivacy` ohne Tracking. Offen bleiben Signatur, Team-ID und App-Store-Connect-Einträge, die ein Apple-Entwicklerkonto brauchen.

## 4b. Kontakte (seit 1.3.0 freigeschaltet, Entscheidungen des Herausgebers offen)

Die Kontakte außerhalb der Familie sind im Code **freigeschaltet** (`ContactFlags.enabled == true`, E-114) und für jeden Nutzer **standardmäßig aus** (Einstellungen → Kontakte). Die Store-Texte dazu sind übernommen: Beschreibung, Release-Notes, Review-Notizen und Datenschutzerklärung unter `store/metadata/` und `store/privacy/` enthalten die Entwürfe aus `store/drafts/1.3.0-kontakte/`; `test/store/contacts_drafts_test.dart` prüft Beschreibungen, Release-Notes und Review-Notizen auf Byte-Gleichheit und die Datenschutzerklärung darauf, dass sie die Einfügungen enthält; wer einen dieser Texte ändert, zieht den Entwurf im selben PR nach. **Nicht** angepasst sind die übrigen Aussagen in diesem Dokument (Zielgruppe 18+, Altersfreigabe, „Kontakte: nein“ unter Datensicherheit, Abschnitt 4 Nr. 7 zu Nutzerinhalten); sie bleiben bis zur Entscheidung des Herausgebers unverändert. Vor der Veröffentlichung zu entscheiden: (1) Altersfreigabe und Zielgruppe mit Chat unter Fremden; (2) Datensicherheit und Datenschutzkennzeichen (das Adressbuch wird weiter nicht gelesen; Kennungen und Anzeigenamen Dritter liegen verschlüsselt beim gewählten Server); (3) Richtlinie 1.2 (Apple) und die Richtlinie zu nutzergenerierten Inhalten (Play): Meldeweg (die Meldung geht an den Betreiber des **eigenen** Homeservers, E-48), Kontaktstelle, zeitnahe Reaktion. Entwurf für diese Punkte: `store/drafts/1.3.0-kontakte/STORE.md.contacts.md`; Freigabe-Checkliste: `docs/TESTPLAN_KONTAKTE.md` Abschnitt 7.

## 5. Screenshots

`store/screenshots/ios/` ist das **fertige Bilderpaket** für den App Store (de-DE und en-US, 1206×2622 und 1320×2868, mit kurzen Bildunterschriften nach den Asset-Best-Practices von Apple); die Rohaufnahmen liegen daneben. `store/screenshots/android/` ist das **fertige Play-Bilderpaket** (de-DE und en-US, je 7 Bilder 1080×1920 mit kurzer Überschrift, Reihenfolge Kalender, Chat, Einkauf, Datenschutz, Heute, Einzelchat, Familie; Emulator-Aufnahmen, erzeugt mit `tool/preview/decode_shots.py` und `compose_store_images.py --play`, Anleitung in `store/screenshots/README.md`; Play-Vorgaben aus dem Kenntnisstand, nicht gegen die Konsole geprüft). `store/screenshots/` enthält außerdem je sechs Rohaufnahmen für iPhone (6,9″ `ios-6.9/`, 6,3″ `ios-6.3/`) und Android-Telefon (`android-phone/`, Rohbestand, nicht hochladen) mit **erfundenen Beispieldaten** (Fake-Server, kein Netzwerk), erzeugt mit `tool/preview/` (siehe `store/screenshots/README.md`). Tablet-Aufnahmen (nicht nötig, solange iPad nicht unterstützt wird; Play verlangt sie nur optional). Für die Veröffentlichung prüfen oder durch eigene ersetzen; Pflichtgrößen siehe oben.

## 6. Rechtlicher Hinweis zur Lizenz (AGPL-3.0)

FamilyNexus steht unter AGPL-3.0 (E-02), weil die Matrix-Bibliothek und `vodozemac` AGPL-lizenziert sind. Die **Nutzungsbedingungen des App Stores** (zusätzliche Einschränkungen für Nutzer) gelten in der Open-Source-Gemeinschaft als schwer vereinbar mit GPL-Lizenzen, bei denen man nicht Urheber ist. Google Play ist weniger problematisch. Vor einer Veröffentlichung im App Store sollte der Herausgeber klären, ob (a) eine Ausnahme/kommerzielle Lizenz der Rechteinhaber der AGPL-Bibliotheken eingeholt wird oder (b) auf eine andere Verteilung (Google Play, F-Droid, direkter Download) beschränkt wird. Diese Frage kann hier nicht entschieden werden und ist in `docs/OFFEN.md` geführt.

## 7. Ablauf pro Release

1. `flutter analyze`, `flutter test`, `tool/e2e.sh`, `tool/device_tests.sh`, `tool/check_permissions.sh`.
2. Version in `pubspec.yaml` erhöhen (`1.2.1+15` …) und gleich in `lib/app/app_version.dart` (`appVersion`, `appBuild`; der Test `test/app/app_version_test.dart` schlägt sonst fehl). Bei einer neuen Versionsnummer (nicht bei einer reinen Build-Nummer) gehört der Eintrag `<release version="…" date="JJJJ-MM-TT" />` oben in `flatpak/de.inneso.familynexus.metainfo.xml` dazu, mit dem Datum der Änderung; der Test `test/platform/flatpak_metainfo_test.dart` wird bei jedem Versionswechsel rot, bis die Metainfo nachgezogen ist (gewollt, #656). Die App zeigt „Version 1.2.1 (15)“ im Menü, unter Einstellungen → Über die App und in den Datenberichten; Neuerungen in `store/metadata/*/*/release_notes.txt` (App Store höchstens 4000 Zeichen, Google Play höchstens 500 je Sprache) eintragen. Die Release-Notes nennen jede Funktion, deren Schalter in dieser Version auf `true` steht, und begründen „alle Geräte aktualisieren“ mit jeder Formatänderung. `test/store/release_notes_test.dart` (#655) bindet das für 1.3.0 an Stichwörter (Kassenbuch, Avatar-Foto, Terminbearbeitung, Update-Gründe), nicht an den Sinn; für künftige Schalter und Versionen ist die Regel von Hand einzuhalten.
3. Android: `tool/build_release.sh aab`; iOS: `tool/build_ios_release.sh`.
4. Hochladen, interne Tests/TestFlight, danach freigeben.

# Datenschutzerklärung für FamilyNexus

**Stand: 2. Dezember 2026**

**Plattform: native Apps für iOS, macOS, Windows, Linux, Flatpak und Android sowie Web-App.**

FamilyNexus ist ein Familienkalender und Messenger mit gemeinsamer Einkaufs- und
Aufgabenverwaltung. Diese Erklärung beschreibt die Verarbeitung personenbezogener
Daten auf den genannten Plattformen. Unterschiede sind ausdrücklich angegeben.
Anbieterseiten, die die App öffnet (Anmeldung, Kontoanlage, Kontoseiten), werden in
Abschnitt 8 berücksichtigt.

## 1. Herausgeber, Verantwortlichkeit und Kontakt

**Herausgeber und Kontakt für die in seinem Verantwortungsbereich liegende Verarbeitung:**

- Name bzw. Firma: **Alexander Ziemer**
- Postanschrift: **Nahestrasse 31 - 55593 Rüdesheim, Deutschland**
- E-Mail für Datenschutzanfragen: **data_protection@chaostribunal.de**

FamilyNexus ist freie Software unter der AGPL-3.0-or-later. Der Herausgeber erhält
über die App keine automatischen Nutzungsberichte und keine Kopien deiner
Chatnachrichten, Termine oder Dateien. Die Bereitstellung der Software allein
verschafft ihm keinen Zugriff auf deinen Matrix-Server oder deine lokalen Daten.
Wenn du ihn selbst kontaktierst, verarbeitet er deine Kontaktdaten und die von dir
übermittelten Inhalte zur Bearbeitung deiner Anfrage.

Für Kontoführung, Serverbetrieb und die dortige Verarbeitung ist der Betreiber des
von dir gewählten **Matrix-Homeservers** verantwortlich. Standardmäßig ist
`https://matrix.org` voreingestellt; du kannst einen anderen kompatiblen Anbieter
oder einen eigenen Server verwenden. Der Anbieter ist bei der Einrichtung im Schritt
„Anbieter wählen“ und unter „Erweitert“ sichtbar. Ergänzend gelten seine Datenschutzhinweise, insbesondere zu
Betreiberdaten, Protokollierung, Hosting, Löschfristen und Dienstleistern. Betreibt
der Herausgeber zugleich deinen Server, umfasst seine Verantwortung auch diesen
Betrieb. Ein Familienmoderator ist nicht automatisch der Serverbetreiber.

## 2. Datenarten, Zwecke und Herkunft

Die App verarbeitet deine Eingaben sowie Daten, die andere Mitglieder mit dir
teilen oder die dein Anbieter zur Synchronisierung bereitstellt.

| Daten | Zweck und Verarbeitung |
|---|---|
| Benutzername, Matrix-Konto-ID, Anzeigename, Anbieteradresse; bei Registrierung gegebenenfalls E-Mail-Adresse, Passwort und Bestätigungsschritte | Konto anlegen und anmelden, Profil zuordnen und Zugang zum Anbieter herstellen. Bei Anbietern mit eigener Anmeldeseite (z. B. matrix.org) werden die Angaben direkt auf dessen Seite eingegeben. |
| Gerätekennungen und -namen, Zugriffstoken, gegebenenfalls Aktualisierungstoken, Verifizierungsinformationen und kryptografische Schlüssel | Anmeldung aufrechterhalten, eigene Geräte verbinden, Inhalte ver- und entschlüsseln, Geräte überprüfen und Schlüssel wiederherstellen. |
| Nachrichten, Antworten, Reaktionen und ausgewählte Dateianhänge einschließlich Dateinamen | Familienchat und Einzelchats zwischen Familienmitgliedern. |
| Gemeinsame und private Termine, Titel, Orte, Notizen, Zeiten, Zeitzonen, Wiederholungen und Zu- oder Absagen | Kalender, Terminabstimmung und lokale Erinnerungen. Ein eingegebener Terminort ist keine Erfassung des Gerätestandorts. Geteilte Termine können auch Moderatoren ändern (Löschen und Sichtbarkeit bleiben beim Ersteller); bei einer Änderung durch einen Moderator wird dessen Kennung als „zuletzt geändert von“ mit dem Termin an die Familie gesendet. |
| Einkaufsartikel, Mengen, Gruppen und Bearbeitungszustände | Gemeinsamer Einkaufszettel. |
| Aufgabenlisten, Zuordnungen, Wiederholungsregeln, Erledigungen, Zeitpunkte und freiwillige Kommentare | Aufgaben verteilen und den Erledigungsverlauf anzeigen. Der Verlauf bleibt auch nach einem periodischen Neustart der Liste erhalten. |
| Familien- und Raumnamen, Mitgliedschaften, Rollen, Einladungen und Beitrittsanfragen | Familie verwalten und den Zugriff auf gemeinsame Inhalte steuern. |
| Online-/Offline-Status mit Zeitpunkt | Optional anderen Familienmitgliedern die Erreichbarkeit anzeigen. |
| Lesestatus (öffentlicher Lesemarker: bis zu welcher Nachricht ein Mitglied gelesen hat, mit Zeitpunkt) | Optional unter eigenen Nachrichten „Gesendet“ und „Gelesen“ bzw. „Gelesen von n“ anzeigen. Der Marker ist nicht Ende-zu-Ende-verschlüsselt und für den Anbieter sowie den Anbieter deiner Gesprächspartner sichtbar. Standardmäßig an, unter „Lesebestätigung senden“ abschaltbar; bereits gesendete Marker lassen sich nicht zurücknehmen. |
| Kalender-Themen (frei gewählter Name bis 30 Zeichen, Farbe) | Termine einem Thema zuordnen und farbig anzeigen. Themen werden wie Termine Ende-zu-Ende-verschlüsselt an die Familie gesendet. |
| Geburts- und Gedenktage (frei gewählter Name bis 60 Zeichen, Geburts- und Todesdatum, jeweils mit oder ohne Jahr; auch von Dritten und Verstorbenen) | Geburts- und Gedenktage der Familie im Kalender und auf „Heute“ anzeigen, mit Alter in Jahren. Die Einträge werden wie Termine Ende-zu-Ende-verschlüsselt an die Familie gesendet. Die Vorlaufzeit der Anzeige ist eine lokale Einstellung. |
| Kassenbücher (Datum, Geschäft, Betrag, Währung, Notiz, optional ein verkleinertes Foto des Bons ohne Kameradaten und Ortsangaben) | Haushaltsausgaben gemeinsam in einem Buch festhalten. Jedes Buch ist ein eigener Raum; Einträge und Bons werden Ende-zu-Ende-verschlüsselt an die Mitglieder des Buchs gesendet (nur Moderatoren der Familie). Alle Mitglieder eines Buchs sehen alle Einträge und Bons, auch den bisherigen Verlauf. Die App ist keine Buchhaltung. |
| Wahl eines der zwölf eingebauten Avatare (nur die Kennung, kein Bild, kein Text) | Den Avatar bei anderen Familienmitgliedern anzeigen, auch im Chat. Die Wahl liegt als Raumzustand im Familienraum und ist nicht Ende-zu-Ende-verschlüsselt. |
| Avatar-Foto (optional; quadratisch zugeschnitten, klein, ohne Ortsangaben und Kameradaten) | Das Foto bei anderen Familienmitgliedern anzeigen, auch im Chat. Es liegt Ende-zu-Ende-verschlüsselt als Ereignis im Familienraum; der Anbieter sieht nur Größe und Zeitpunkt. Moderatoren können es aus der Anzeige nehmen. Bei Kindern sollten Sorgeberechtigte einwilligen. |
| Sprache, Darstellung, Erinnerungs-, Meldungs- und Sicherheitseinstellungen, lokal blockierte Konten, vorgemerkte Einladungen und, nur wenn „Letztes Gespräch wieder öffnen“ eingeschaltet ist, die Kennung des zuletzt geöffneten Gesprächs | App konfigurieren und begonnene Abläufe fortsetzen. |
| IP-Adresse, Verbindungszeitpunkte, Konto-, Raum- und Gerätekennungen sowie technische Übertragungsdaten | Verbindung, Zustellung und Betrieb beim jeweils angesprochenen Server; dessen Protokollierung richtet sich nach seinen Datenschutzhinweisen. |

Du entscheidest, welche Inhalte du eingibst und teilst. Freitexte und Dateien können
auch Angaben über andere Personen oder besonders sensible Informationen, etwa zur
Gesundheit, enthalten. Teile solche Angaben nur mit entsprechender Berechtigung
und mit den vorgesehenen Empfängern.

**Kontakte und Gruppen (nur wenn du sie einschaltest).** Die App speichert dann Kennungen anderer Konten, deren Anzeigenamen, wie der Anbieter sie zeigt, einen Spitznamen, den du vergeben kannst, den Zustand je Kontakt (angefragt, bestätigt, blockiert) und die Gruppen, in denen du bist. Diese Liste liegt verschlüsselt im privaten Raum deines Kontos bei deinem Anbieter und verschlüsselt in der Datenbank auf deinen Geräten. Moderatoren deiner Familie können Kontakte außerhalb der Familie für ein Mitglied sperren; diese Einstellung ist ein Datensatz im Familienraum, verschlüsselt wie andere Familiendaten.

## 3. Lokale Speicherung und Schutz auf den Plattformen

Die Anwendungs- und Matrix-Datenbanken werden auf dem Gerät mit **SQLCipher
verschlüsselt** gespeichert, in der Web-App stattdessen mit SQLite3MultipleCiphers.
Darin liegen unter anderem synchronisierte Inhalte, Einstellungen und benötigte
Sitzungsdaten. Für die Datenbankschlüssel verwendet die App die sichere
Speicherlösung der jeweiligen Plattform, in der Web-App einen passwortgeschützten
Tresor im Browser.

| Plattform | Schlüsselablage und Besonderheiten |
|---|---|
| Android | Durch Android Keystore geschützte Ablage. Die App deaktiviert die vorgesehenen automatischen Android-App-Backups und schließt App-Daten über Sicherungsregeln aus. |
| iOS | Apple-Schlüsselbund mit gerätegebundener Zugänglichkeit nach dem ersten Entsperren. Die verwendete Schlüsselkonfiguration sieht keine Übertragung dieser Schlüssel auf andere Geräte vor. |
| macOS | Apple-Schlüsselbund; die App aktiviert für diese Schlüssel keine iCloud-Synchronisierung. |
| Windows | Sichere Ablage über `flutter_secure_storage` mit Schutz durch die Windows-Anmeldeinformationsverwaltung. Die Datenbanken liegen im lokalen Benutzerprofil. |
| Linux | Secret Service über `libsecret`, beispielsweise der Schlüsselbund deiner Desktopumgebung. Die Datenbanken liegen im App-Datenverzeichnis des Benutzerkontos. |
| Flatpak | Ablage innerhalb der Sandbox über `libsecret` und das Secret-Portal; die App erhält keinen Zugriff auf den gesamten Schlüsselbund deiner Desktopumgebung. Die Datenbanken liegen im App-Datenverzeichnis der Sandbox. |
| Web-App | Tresor im Browser-Speicher (`localStorage`), mit AES-256-GCM verschlüsselt. Der Schlüssel wird mit PBKDF2-SHA256 aus deinem Browser-Passwort abgeleitet; dieses wird nirgends gespeichert und kann nicht wiederhergestellt werden. Die Datenbanken liegen im Browser-Speicher (IndexedDB) dieser Webadresse. |

Für Anzeige und Bearbeitung werden Inhalte auf dem Gerät entschlüsselt. Auf
unterstützten Geräten nutzt die optionale App-Sperre die Geräteauthentifizierung,
beispielsweise Face ID, Touch ID oder Windows Hello. Die App erhält dabei das
Authentifizierungsergebnis, keine biometrischen Vorlagen und keine Geräte-PIN. Unter
Linux, im Flatpak und in der Web-App steht diese App-Sperre nicht zur Verfügung.

Die App-Sperre verdeckt die Oberfläche; sie ist keine zusätzliche, an jede
Entschlüsselung gekoppelte Schlüsselsperre. Bildschirmschutz und Schutz gegen
Aufnahmen unterscheiden sich je nach Betriebssystem und verhindern nicht jede Form
der Aufnahme. Die Web-App bietet keinen Bildschirmschutz; verwende sie nicht auf
fremden oder gemeinsam genutzten Rechnern. System-, Datenträger- und manuell
angelegte Sicherungen können je nach Plattform und Geräteeinstellung weiterhin Daten
enthalten. Ein genereller Ausschluss sämtlicher Backups auf allen Plattformen wird
nicht zugesagt.

## 4. Verschlüsselung, Empfänger und sichtbare Metadaten

Chatinhalte, Anhänge, Kalender-, Einkaufs-, Aufgaben-, Geburtstags- und Kassenbuchdaten werden vor der
Übertragung mit den Verschlüsselungsverfahren des Matrix-Protokolls geschützt.
Nachrichten verwenden Olm/Megolm; Anhänge werden vor dem Hochladen verschlüsselt.
Die Verbindungen zum Anbieter sind zusätzlich mit HTTPS/TLS geschützt.

- **Familienraum:** Gemeinsame Nachrichten, Termine, Einkaufszettel, Aufgaben
  einschließlich ihres Verlaufs sowie Geburts- und Gedenktage sind für berechtigte Familienmitglieder auf ihren
  freigeschalteten Geräten lesbar.
- **Kassenbuch:** Jedes Buch ist ein eigener verschlüsselter Raum. Einträge und Bon-Fotos sind für alle
  Mitglieder des Buchs lesbar, auch für später Eingeladene (bisheriger Verlauf, auch frühere Fassungen von
  Einträgen). Der Anbieter sieht Mitglieder, Zeitpunkte und Größen der Ereignisse sowie im Klartext, dass der Raum
  ein Kassenbuch der Familie ist, nicht den Inhalt.
- **Einzelchat:** Inhalte werden zwischen den beiden beteiligten Konten geteilt.
- **Private Termine:** Sie werden über einen gesonderten verschlüsselten Raum
  deines Kontos zwischen deinen eigenen Geräten synchronisiert. „Privat“ bedeutet
  daher nicht „ausschließlich auf diesem einen Gerät gespeichert“.
- **Einladungen:** Eine direkte Matrix-Einladung kann bereits zur Verteilung von
  Schlüsseln für neue Nachrichten an verifizierte Geräte des eingeladenen Kontos
  führen, bevor die Person die Einladung ausdrücklich annimmt. Lade nur die
  tatsächlich vorgesehenen Personen ein.

Ende-zu-Ende-Verschlüsselung verbirgt **nicht sämtliche Metadaten**. Der Anbieter
kann unter anderem Konto- und Gerätekennungen, Profilangaben, Raumnamen,
Mitgliedschaften und Rollen, Zeitpunkte, IP-Adressen sowie Größen und Zuordnungen
verschlüsselter Ereignisse verarbeiten. Dazu gehören öffentliche Lesebestätigungen (wer bis zu welcher Nachricht und wann gelesen hat), solange „Lesebestätigung senden“ eingeschaltet ist. Insbesondere Raumzustand und
Kontoverwaltung sind nicht wie Nachrichteninhalte Ende-zu-Ende-verschlüsselt. Dazu
gehört die Wahl deines Avatars (eines der zwölf eingebauten Avatare): Sie liegt als
Raumzustand im Familienraum, ist ausdrücklich nicht Ende-zu-Ende-verschlüsselt und
für den Anbieter sowie alle Familienmitglieder sichtbar. Ein eigenes Foto als Avatar ist
dagegen Ende-zu-Ende-verschlüsselt; der Anbieter sieht nur Größe und Zeitpunkt der
Ereignisse.

Bei serverübergreifender Kommunikation können über die Matrix-Föderation auch
Homeserver anderer beteiligter Konten verschlüsselte Ereignisse und die für die
Zustellung erforderlichen Metadaten erhalten. Ein eigener Homeserver ändert,
wer deinen Server betreibt; er beseitigt Metadaten und mögliche Föderation nicht.
Empfänger können gelesene Inhalte kopieren, exportieren oder weitergeben.

**Kontakte und Gruppen.** Der Inhalt von Nachrichten mit Kontakten und in Gruppen ist Ende-zu-Ende-verschlüsselt. Dein Anbieter und die Anbieter deiner Kontakte sehen aber, wer mit wem in welchem Raum und wann schreibt und wie groß ein Raum ist. Gruppennamen sind für die beteiligten Server im Klartext sichtbar. In einer Gruppe sieht jedes Mitglied Anzeigenamen und Kennung aller anderen Mitglieder. Termine, Listen und der Online-Status werden nie an Kontakte gesendet. Die Funktion „Prüfen“ fragt deinen Anbieter und den Anbieter der gesuchten Person; beide erfahren so, wen du suchst; höchstens 20 Prüfungen je Stunde sind möglich. Dein Adressbuch liest die App nicht.

## 5. Online-Status, Blockierungen und Meldungen

Der Online-Status wird als Ende-zu-Ende-verschlüsselte Gerätenachricht an Geräte
beigetretener Familienmitglieder gesendet. Die App hält den empfangenen Status
nur im Arbeitsspeicher und führt daraus keinen dauerhaften Verlauf. Für die
Zustellung kann der Server verschlüsselte Gerätenachrichten vorübergehend
vorhalten. Du kannst das Teilen unter **Einstellungen → Datenschutz →
Online-Status teilen** ausschalten. Der Anbieter kann dennoch Verbindungszeitpunkte
erkennen. Die Lesebestätigung („Gelesen“ unter eigenen Nachrichten) ist ein öffentlicher Lesemarker und kein Ende-zu-Ende-verschlüsselter Inhalt. Sie ist standardmäßig an und lässt sich unter **Einstellungen → Datenschutz → Lesebestätigung senden** ausschalten; dann sendest du nur private Lesemarker und siehst auch nicht, wer deine Nachrichten gelesen hat. Bereits gesendete öffentliche Marker lassen sich nicht zurücknehmen.

**Blockierungen.** Blockierte Konten werden lokal in der verschlüsselten Datenbank gespeichert. Mit eingeschalteten Kontakten wird zusätzlich ein Vermerk der Blockierung im privaten Raum deines Kontos gespeichert, damit sie auf allen deinen Geräten gilt. Das Blockieren verbirgt Inhalte auf deinem Gerät; es entfernt die betroffene Person nicht automatisch aus der Familie und nimmt bereits empfangene Inhalte nicht zurück. Entfernst du einen Kontakt oder verlässt du eine Gruppe, verlässt du den Raum; bereits gesendete Nachrichten bleiben bei der Gegenseite.

Wenn du eine Nachricht meldest, erhält dein Homeserver die Raum- und
Nachrichtenkennung, den gewählten Meldegrund und deinen optionalen Freitext.
Durch die angemeldete Anfrage ist die Meldung deinem Konto zuordenbar. Diese
Meldedaten sind für den Betreiber lesbar. Die App übermittelt dabei keine
entschlüsselte Kopie der gemeldeten Nachricht. Zitierst du Inhalte selbst im
Meldetext, werden diese Bestandteil der lesbaren Meldung.

## 6. Berechtigungen, lokale Erinnerungen und Meldungen

Die App benötigt Netzwerkzugriff für Kontofunktionen, Serverprüfung und
Synchronisierung. Bereits lokal vorhandene Inhalte lassen sich auch offline
nutzen; ausstehende Änderungen werden bei wiederhergestellter Verbindung
übertragen.

Erinnerungen werden lokal geplant und enthalten keinen Termintitel, Ort oder
Notiztext, sondern einen allgemeinen Hinweis wie „Termin in …“. Bei neuen
Chat-Nachrichten und neuen Einträgen auf dem Einkaufszettel zeigt die App eine
allgemeine Meldung („Neue Nachrichten“ bzw. „Neue Einträge auf dem
Einkaufszettel“) ohne Absender, Gespräch oder Inhalt, und nur, solange die App geöffnet ist (auf Mobilgeräten können sie im Hintergrund ausbleiben);
beide Meldungen lassen sich in den Einstellungen abschalten. Die Zahl ungelesener
Nachrichten kann am App-Symbol erscheinen; sie wird auf dem Gerät aus den bereits
abgerufenen Daten berechnet. FamilyNexus
bindet keinen eigenen Remote-Pushdienst und keine Chat-Pushübertragung über
Firebase Cloud Messaging oder Apple Push Notification Service ein.

| Zugriff | Verwendung |
|---|---|
| Benachrichtigungen | Lokale Erinnerungen an Termine sowie allgemeine Meldungen zu neuen Nachrichten und Einkaufseinträgen; je nach Betriebssystem mit vorheriger Freigabe. Auf Apple-Geräten fragt die App dabei auch die Freigabe für die Zahl am App-Symbol („Kennzeichen“) an. |
| Genaue Alarme und Neustart-Ereignisse unter Android | Erinnerungen zeitgerecht auslösen und nach einem Geräteneustart neu planen. |
| Geräteauthentifizierung auf unterstützten Plattformen | Freigabe der optionalen App-Sperre. |
| Systemdialoge für Dateien | Von dir ausgewählte Dateien einlesen oder von dir veranlasste Exporte speichern. |
| Zwischenablage | Von dir ausgelöstes Kopieren, etwa von Einladungen, Datenübersichten oder dem Notfall-Schlüssel. |

Unter Windows, Linux und im Flatpak werden Erinnerungen und Meldungen über die laufende
App ausgelöst; dafür fragt die App keine Berechtigung an. Die Web-App bietet keine Erinnerungen und Benachrichtigungen. Die App
verlangt keinen Zugriff auf Kontakte, Gerätestandort, Kamera oder Mikrofon. Ein
QR-Code kann mit einer externen Kamera-App gelesen werden; dadurch erhält FamilyNexus
keinen Kamerazugriff. Berechtigungen kannst du, soweit das System dies unterstützt,
dort widerrufen; betroffene Funktionen stehen dann gegebenenfalls nicht mehr zur
Verfügung.

## 7. Schlüsselsicherung, Dateien und Datenübersichten

Bei der Einrichtung wird eine verschlüsselte Matrix-Schlüsselsicherung eingerichtet.
Sie dient der Wiederherstellung auf weiteren oder neuen Geräten. Der Anbieter
speichert dabei verschlüsselte Schlüsseldaten. Bewahre deinen **Notfall-Schlüssel**
sicher auf und gib ihn nicht an Supportstellen oder andere Personen weiter.

Beim ausdrücklichen Speichern von Anhängen, Datenübersichten oder des
Notfall-Schlüssels entstehen **unverschlüsselte Dateien außerhalb der geschützten
App-Datenbanken**. Der gewählte Ordner kann mit einem Cloudspeicher synchronisiert
werden. Dann gelten zusätzlich dessen Zugriffs- und Datenschutzbedingungen.
Ausgewählte Originaldateien bleiben an ihrem bisherigen Speicherort; beim
Einlesen versucht die App, temporäre Auswahlkopien zu entfernen.

Beim Kopieren des Notfall-Schlüssels oder einer Datenübersicht versucht die App,
den entsprechenden Zwischenablageeintrag nach einer Minute zu entfernen. Hintergrundbeschränkungen
und Zwischenablageverläufe können eine vollständige Entfernung verhindern.
Andere Apps oder Systemdienste können kopierte Inhalte je nach Plattform verarbeiten.

In den Einstellungen kannst du Übersichten der lokal bzw. online gespeicherten
Daten anzeigen, kopieren oder speichern. Sie enthalten unter anderem Speicherorte,
Kontoinformationen und Datenbestände, aber keine Schlüsselwerte oder Zugriffstoken.
Sie können dennoch persönliche Angaben enthalten und sind keine vollständige
Auskunft über sämtliche Serverprotokolle oder Backups deines Anbieters.

## 8. Externe Seiten, Stores und weitere Anbieter

Bei Anbietern mit eigener Anmeldeseite zeigt die App für Anmeldung, Kontoanlage,
Kontolöschung und Passwortänderung sowie für Bedingungen und CAPTCHA die vom
gewählten Anbieter bereitgestellte Seite. Auf iOS, macOS und Android zeigt die App
sie in einer eingebetteten Ansicht (WebView) innerhalb der App; die Seite läuft dabei
im Prozess der App, nicht in einem Browser. Die App zeigt Host und Pfad der Seite,
aber keine Zertifikatsdetails, und erlaubt der Seite keinen Zugriff auf Kamera,
Mikrofon oder Standort. Cookies, Zwischenspeicher und lokalen Speicher dieser
Ansicht löscht die App vor dem Laden und beim Schließen, auf iOS und macOS zusätzlich, soweit WebKit
es zulässt, den gesamten Website-Datenspeicher (auch IndexedDB und Service Worker) und dort auch
beim vollständigen Zurücksetzen der App. Der Datenspeicher der Ansicht ist nicht ephemer: Beendest
du die App während der Seite, bleibt ein Rest bis zur nächsten eingebetteten Seite (auf iOS und
macOS auch bis zum vollständigen Zurücksetzen) bestehen und lässt sich bis dahin nicht vollständig
löschen. Unter Android ist die vollständige Löschung am Gerät nicht bestätigt.
Setzt du die Seite bei einem Fehler im Browser fort, öffnet die App sie dann in einem
Anmeldefenster des Systems (iOS und macOS, ASWebAuthenticationSession; dessen
Standardausführung ohne gemeinsame Browserdaten) bzw. auf Android in der Regel
in einem Custom Tab des Standardbrowsers, wenn dieser Custom Tabs anbietet (mit den
Cookies dieses Browsers), sonst im Standardbrowser selbst; auf Linux und Windows
öffnet die App die Seite immer im Browser. In der Ansicht und im Browser können
weitere Dienste für Anmeldung, E-Mail-Bestätigung oder CAPTCHA beteiligt sein; ein
CAPTCHA lädt dabei Skripte eines Drittanbieters in die Ansicht der App. Diese
Verarbeitung richtet sich nach den Hinweisen des jeweiligen Anbieters.

Einladungslinks können die GitHub-Pages-Seite
`https://carpeasrael.github.io/FamilyNexus/join/` öffnen. Beim Seitenabruf werden
technisch notwendige Verbindungsdaten wie IP-Adresse und Browserinformationen an
den Hostinganbieter übermittelt. Die von der App erzeugten Einladungsdaten stehen
im URL-Fragment nach `#`; dieser Teil wird beim üblichen HTTP-Seitenabruf nicht an
den Webserver gesendet, aber im Browser verarbeitet und kann im Browserverlauf
stehen. Die Seite übergibt den Link auf deine Aktion an die App.

Die Web-App wird unter `https://carpeasrael.github.io/FamilyNexus/` über GitHub Pages
bereitgestellt und kann auch selbst gehostet werden. Beim Seitenabruf werden technisch
notwendige Verbindungsdaten wie IP-Adresse und Browserinformationen an den jeweiligen
Hostinganbieter übermittelt. Die Seite lädt nichts von Drittanbietern nach.

Die öffentliche Projektseite dient außerdem als OAuth-Client-Webseite. Optional
kann die App auf Element als externen Matrix-Client verweisen. Beim Teilen per
E-Mail oder Öffnen anderer externer Programme erhalten diese die von dir
übergebenen Daten. Für Hosting, Browser, E-Mail-Dienste und externe Programme
gelten jeweils deren Datenschutzhinweise.

Download, Installation und Updates über einen App-Store oder eine Downloadplattform
können dort Konto-, Geräte- und Abrufdaten auslösen. FamilyNexus enthält keine
Werbung, Analyse-SDKs, Telemetrie oder automatische Übermittlung von
Absturzberichten an den Herausgeber. Technische Fehler können lokal protokolliert
werden; die App maskiert dabei sensible Kennungen und Geheimnisse. Unabhängige
Betriebssystemdiagnosen richten sich nach deinen Systemeinstellungen.

## 9. Verarbeitungsorte und mögliche Drittlandübermittlungen

Lokale App-Daten werden auf deinen Geräten verarbeitet. Wo Serverdaten liegen,
hängt von deinem Homeserver, dessen Hosting und gegebenenfalls den Servern anderer
Beteiligter ab. Die App erzwingt keinen ausschließlichen Speicherort innerhalb
Deutschlands, der EU oder des Europäischen Wirtschaftsraums.

Auch beim Aufruf externer Webseiten oder bei selbst gewählten Cloudexporten kann
eine Verarbeitung außerhalb dieses Gebiets stattfinden. Der jeweils verantwortliche
Anbieter muss über konkrete Empfänger, Länder und einschlägige Garantien informieren.
Soweit die DSGVO anwendbar ist, sind bei Drittlandübermittlungen die Voraussetzungen
der Art. 44 ff. zu beachten, etwa ein einschlägiger Angemessenheitsbeschluss oder
geeignete Garantien. Verschlüsselung allein ersetzt diese Voraussetzungen nicht.

## 10. Zwecke und Rechtsgrundlagen

Die technische Verarbeitung dient den von dir gewählten Kommunikations-,
Organisations- und Sicherheitsfunktionen. Welche Rechtsgrundlage dafür im
Einzelfall gilt, richtet sich nach dem tatsächlich Verantwortlichen und dem
Nutzungsverhältnis. Die Nutzung freier Software ist keine pauschale Einwilligung
in beliebige Datenverarbeitungen.

- Für ein vereinbartes Konto- und Kommunikationsangebot erforderliche Verarbeitung
  kann auf **Art. 6 Abs. 1 Buchst. b DSGVO** beruhen. Der Serveranbieter benennt die
  für sein Angebot geltende Grundlage.
- Soweit eine Verarbeitung auf deiner Einwilligung beruht, gilt **Art. 6 Abs. 1
  Buchst. a DSGVO**. Sie ist für die Zukunft widerruflich. Eine
  Betriebssystemberechtigung allein ersetzt nicht automatisch eine
  datenschutzrechtliche Einwilligung.
- Bei einer von dir veranlassten Supportanfrage verarbeitet der Herausgeber deine
  Angaben zur Bearbeitung. Bei Vertragsbezug gilt **Art. 6 Abs. 1 Buchst. b DSGVO**,
  sonst **Art. 6 Abs. 1 Buchst. f DSGVO**; das berechtigte Interesse ist die
  Beantwortung der Anfrage und Behebung gemeldeter Probleme.
- Für serverseitige Sicherheitsprotokolle und Missbrauchsmeldungen muss der
  Betreiber seine konkrete Rechtsgrundlage und gegebenenfalls seine berechtigten
  Interessen in seinen eigenen Hinweisen erläutern.

Für unbedingt erforderliche lokale Speicherung und Zugriffe zur Bereitstellung
von dir ausdrücklich gewünschter App-Funktionen ist in Deutschland **§ 25 Abs. 2
Nr. 2 TDDDG** maßgeblich, soweit diese Vorschrift anwendbar ist. Es werden keine
zusätzlichen Speicherzugriffe zu Werbe- oder Analysezwecken eingesetzt.
Gesetzestexte:
[DSGVO](https://eur-lex.europa.eu/legal-content/DE/TXT/?uri=CELEX%3A32016R0679) und
[§ 25 TDDDG](https://www.gesetze-im-internet.de/ttdsg/__25.html).

Konto- und Verbindungsdaten sind für Anmeldung und Synchronisierung erforderlich.
Ohne sie sind die Onlinefunktionen nicht nutzbar. Inhalte, Anhänge, Kommentare und
das Teilen des Online-Status bestimmst du selbst; einzelne Registrierungsangaben
kann dein Anbieter voraussetzen. FamilyNexus führt kein Profiling und keine
automatisierten Entscheidungen mit rechtlicher oder vergleichbar erheblicher
Wirkung über dich durch.

## 11. Speicherdauer und Löschung

**Auf deinem Gerät:** Daten bleiben gespeichert, solange sie für die Nutzung
vorgehalten werden und du sie nicht über die vorgesehenen Funktionen entfernst. Es
gibt keine allgemeine automatische Löschfrist für Nachrichten, Termine oder
Aufgabenverläufe. In der Web-App kann der Browser Website-Daten auch von sich aus
löschen, etwa bei Speichermangel; bei vergessenem Browser-Passwort lassen sich die
lokalen Daten nur noch löschen. Unter **Einstellungen → Datenschutz → Alle lokalen
Daten löschen** werden die App- und Matrix-Datenbanken, die zugehörigen lokal
abgelegten Schlüssel und die durch die App verwalteten Erinnerungen und Meldungen entfernt.

**Abmelden:** Beim Abmelden unter **Einstellungen → Konto → Abmelden** entfernt die
App die Termine (auch private), Einkaufszettel, Aufgaben, Geburts- und Gedenktage, Avatar-Fotos und Kassenbücher dieses Kontos vom Gerät
und bricht geplante Erinnerungen ab, entfernt Meldungen und setzt die Zahl am App-Symbol
zurück. Das gilt auch, wenn die Sitzung auf andere
Weise endet, etwa weil das Gerät von einem anderen Gerät aus abgemeldet wurde.
Die gemerkte Kennung des zuletzt geöffneten Gesprächs wird gelöscht. App-Einstellungen wie Sprache und Darstellung bleiben erhalten. Bereits gesendete
Inhalte werden nach der nächsten Anmeldung wieder synchronisiert; noch nicht
gesendete Änderungen gehen verloren.

**Kontakte.** Unter **Einstellungen → Datenschutz → Alle lokalen Daten löschen** entfernt die App auch die Kontaktliste und die Gruppen vom Gerät; der Datensatz im privaten Raum deines Kontos beim Anbieter wird dadurch nicht entfernt. Ein Familienwechsel löscht Kontakte nicht. Ausschalten löscht nichts.

**Auf dem Server:** Lokale Löschung ist keine Kontolöschung. Nach erneuter Anmeldung
können noch vorhandene Serverdaten wieder synchronisiert werden. Speicherfristen
für Konto-, Inhalts-, Verbindungs- und Meldedaten sowie Backups bestimmt der
jeweilige Betreiber. Die App legt keine einheitliche Frist für fremde Server fest.

**Konto löschen:** Unter **Einstellungen → Konto → Konto löschen** kannst du die
Löschung beim Anbieter anstoßen. Bei klassischer Matrix-Anmeldung fordert die App
eine Kontodeaktivierung mit Löschwunsch (`erase`) an. Bei Kontoverwaltung
auf der Seite des Anbieters erfolgt die Bestätigung auf der Anbieterseite. Nach bestätigtem
Abschluss werden die lokalen Kontodaten bereinigt. Welche Serverdaten tatsächlich
gelöscht oder weiter aufbewahrt werden, richtet sich nach dem Anbieter und
gegebenenfalls bestehenden gesetzlichen Pflichten. Die Wahl deines Avatars (ein Wert
aus zwölf) bleibt auch nach dem Entfernen aus der Familie oder der Kontolöschung als
Raumzustand im Familienraum stehen; die App blendet sie für Personen aus, die nicht
mehr Mitglied sind. Ein Avatar-Foto bleibt verschlüsselt im Raumverlauf, bei den Mitgliedern,
die es schon haben; es lässt sich vorher in der App entfernen („Foto zuerst entfernen“). Beim
Ändern oder Entfernen werden frühere Kopien beim Anbieter nur nach bestem Bemühen geschwärzt;
wer das Foto schon erhalten hat, behält es, auch ausgetretene Mitglieder. Geburts- und
Gedenktage, die du angelegt hast, bleiben für die Familie bestehen (gemeinsame Familiendaten,
jedes Mitglied darf sie ändern). Einträge und Bons, die du in Kassenbüchern angelegt hast, bleiben verschlüsselt
im Buch bei den Mitgliedern, auch frühere Fassungen; Löschen oder Ändern eines Eintrags erzeugt ein neues
Ereignis, frühere Fassungen bleiben im Verlauf, nur die eigene Bon-Datei wird nach bestem Bemühen geschwärzt.
Der Ersteller kann ein Buch nicht von Hand verlassen; wechselt er die Familie, verlässt sein Gerät das Buch
automatisch, danach kann niemand mehr einladen oder entfernen. Tritt jemand aus der Familie aus, kann er im
Buch bleiben und neue Einträge sehen, bis der Abgleich auf dem Gerät des Erstellers (online, selbst in der
Familie) ihn entfernt; das gilt auch, wenn er nicht mehr Moderator ist.

**Verbleibende Kopien:** Weder lokale Löschung noch Kontolöschung garantieren die
Entfernung bereits zugestellter Inhalte auf Geräten anderer Personen, föderierten
Servern oder in deren Sicherungen. Selbst exportierte Dateien, Ausdrucke,
Zwischenablageverläufe und externe Backups werden nicht durch die App gelöscht.
Auch eine Deinstallation ersetzt die gezielte Kontolöschung nicht.

**Anfragen an den Herausgeber:** Angaben aus Datenschutz- oder Supportanfragen
werden nur so lange aufbewahrt, wie es für die Bearbeitung und gegebenenfalls die
Erfüllung gesetzlicher Pflichten oder die Geltendmachung, Ausübung oder
Verteidigung von Rechtsansprüchen erforderlich ist; anschließend werden sie gelöscht.

## 12. Kinder und Jugendliche

FamilyNexus kann innerhalb einer Familie auch von Kindern genutzt werden.
Sorgeberechtigte sollen die Einrichtung begleiten, die Bedingungen des gewählten
Kontoanbieters beachten und mit dem Kind besprechen, wer gemeinsame Inhalte sehen
kann.

Soweit bei einem direkt an Kinder gerichteten Onlineangebot eine Einwilligung
nach Art. 6 Abs. 1 Buchst. a DSGVO erforderlich ist, gelten die Voraussetzungen des
**Art. 8 DSGVO**. In Deutschland ist dafür bei unter 16-Jährigen grundsätzlich die
Einwilligung oder Zustimmung der Sorgeberechtigten erforderlich; andere Länder
können im gesetzlichen Rahmen andere Altersgrenzen vorsehen. Die Bestätigung durch
einen Familienmoderator ist keine automatische Prüfung von Alter, Sorgeberechtigung
oder rechtlich wirksamer Einwilligung.

**Kontakte außerhalb der Familie.** Die App prüft kein Alter. Moderatoren einer Familie können Kontakte außerhalb der Familie für jedes Mitglied sperren. Die Sperre setzt nur diese App durch; eine andere Matrix-App kann das Konto weiter nutzen.

## 13. Deine Datenschutzrechte

Soweit die gesetzlichen Voraussetzungen erfüllt sind, hast du insbesondere
folgende Rechte gegenüber dem jeweils Verantwortlichen:

- **Auskunft** über deine personenbezogenen Daten (Art. 15 DSGVO).
- **Berichtigung** unrichtiger und Vervollständigung unvollständiger Angaben
  (Art. 16 DSGVO).
- **Löschung** und **Einschränkung der Verarbeitung** (Art. 17 und 18 DSGVO).
- **Datenübertragbarkeit** bei den dafür vorgesehenen Verarbeitungen (Art. 20 DSGVO).
- **Widerspruch** aus Gründen deiner besonderen Situation gegen eine auf
  Art. 6 Abs. 1 Buchst. e oder f DSGVO gestützte Verarbeitung (Art. 21 DSGVO).
- **Widerruf einer Einwilligung** mit Wirkung für die Zukunft; die Rechtmäßigkeit
  der Verarbeitung bis zum Widerruf bleibt unberührt (Art. 7 Abs. 3 DSGVO).
- **Beschwerde bei einer Datenschutzaufsichtsbehörde**, insbesondere am Ort deines
  gewöhnlichen Aufenthalts, deines Arbeitsplatzes oder des vermuteten Verstoßes
  (Art. 77 DSGVO).

Für Verarbeitungen des Herausgebers nutze den Kontakt in Abschnitt 1; für Konto-
und Serverdaten wende dich an deinen Anbieter. Der Herausgeber kann Daten auf
fremden Servern nicht selbst löschen oder entschlüsseln. Sende für eine Anfrage
niemals dein Passwort, Zugriffstoken oder deinen Notfall-Schlüssel. Die Rechte
ergeben sich aus der
[Datenschutz-Grundverordnung](https://eur-lex.europa.eu/legal-content/DE/TXT/?uri=CELEX%3A32016R0679).

## 14. Änderungen dieser Erklärung

Diese Erklärung wird angepasst, wenn sich die tatsächliche Verarbeitung oder die
rechtlichen Anforderungen ändern. Das Stand-Datum oben zeigt, auf welche Fassung sie
sich bezieht. Neue Verarbeitungszwecke oder einwilligungspflichtige Funktionen werden
nicht allein durch eine Änderung dieses Textes erlaubt.
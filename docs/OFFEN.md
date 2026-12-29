# Offene Punkte und Einschränkungen

Stand: 2026-11-18. Alles, was nicht (oder nur eingeschränkt) umgesetzt ist, mit Begründung und Weg dorthin.

## Nicht umgesetzt (bewusst)

| Punkt | Grund / Hinweis |
|---|---|
| Push-Benachrichtigungen für Chat (UnifiedPush/FCM) | Würde Dritt-Infrastruktur oder Telemetrie-SDKs verlangen; „Später denkbar“ im Konzept. Seit E-88 (#254) gibt es lokale, generische Meldungen zu Chat und Einkauf, aber nur, solange die App geöffnet ist; bei beendeter App kommt nichts, und auf Mobilgeräten (gemessen: Android 16 im Emulator, #273) können sie im Hintergrund ausbleiben. |
| In-App-QR-Scanner | `mobile_scanner`/ML Kit kann Daten an Google senden (E-34). Scan mit der Kamera-App öffnet den Deep Link. Alternative auf ZXing-Basis ohne Google-Dienste prüfen. |
| ICS-/Archiv-Export | Nur verschlüsselt möglich („nie unverschlüsselt speichern“). Das Dateiformat dafür gibt es seit #563 (E-120, Feld „Art“); Export und Import selbst sind nicht umgesetzt. |
| Geräte sperren / fremde Sitzungen abmelden | Benötigt Server-Passwortbestätigung (UIA) für Geräteverwaltung; Verifizierungsstatus wird angezeigt. |
| Kontolöschung bei matrix.org (OAuth) ohne Anbieterseite | Bei Anbietern mit eigener Anmeldeseite bestätigt man die Löschung auf der Seite des Anbieters, die in der App öffnet (E-91); die App prüft danach nur, ob das Konto noch angenommen wird (E-73). Seit E-102 (#441) erscheint die Seite auf iOS, macOS und Android in einer eingebetteten Ansicht der App; Cookies, Cache und lokaler Speicher werden vor dem Laden und beim Schließen gelöscht, auf iOS und macOS zusätzlich der gesamte Website-Datenspeicher (auch beim vollständigen Zurücksetzen, #486; Gerätenachtest TP-OAUTH-14 offen); der Datenspeicher ist aber nicht ephemer (Rest, wenn die App während der Seite beendet wird; Android am Gerät unbestätigt), man meldet sich für die Löschung dort in der Regel erneut beim Anbieter an. Sitzung (iOS/macOS) und Custom Tab (Android) sind nur noch Rückfall und „Im Browser fortsetzen“ (dort gelten die Angaben aus E-91). Gegen matrix.org noch nicht auf einem Gerät geprüft (#15). Kennt ein OAuth-Anbieter keine Kontoseite, ist keine Löschung aus der App möglich. |
| Eingebettete Anmeldeseite auf Linux und Windows (#528) | Bleibt der externe Browser (E-102, Nachtrag #528): Für Windows gibt es nur Pakete mit eigener API (`webview_flutter_windows` 1.3.1, `flutter_inappwebview` 6.1.5), für Linux nur Vorabversionen (`webview_flutter_linux` 0.1.0-dev.2, WPE, nicht in der Flatpak-Laufzeit); hier nicht baubar und nicht testbar. Jeder Server mit OAuth sowie Captcha und Bedingungen der Registrierung öffnen dort im Browser. Neubewertung: gepflegtes, im CI baubares und am Gerät prüfbares Paket. |
| Serverwechsel mit Migration | Serverwechsel = neu anmelden; Daten migrieren nicht. |
| Anmeldung im Browser (OAuth) in der Browser-App | Die Web-Version bietet keine OAuth-Rückkehr (Seitenwechsel verliert die Sitzung); dort gibt es Kontoanlage in der App (klassische Anbieter) oder den Weg über die Webseite des Anbieters und die Passwort-Anmeldung (E-55). |
| Einladungslink als verifizierter App-/Universal-Link (https) | Es gibt eine Landingpage (E-68), aber keine automatische Übergabe vom Browser an die App ohne Tipp: Verifizierte Links brauchen `/.well-known/assetlinks.json` bzw. `apple-app-site-association` im Wurzelverzeichnis einer eigenen Domain (GitHub Pages unter `/FamilyNexus/` kann das nicht). Mail-Programme zeigen den https-Link anklickbar; „App öffnen“ auf der Seite startet `familynexus://`. Windows trägt das Schema beim Start selbst ein und nutzt eine Einzelinstanz (E-69, noch nicht auf einem Windows-Gerät geprüft). |
| Registrierung mit Telefonnummer, SSO-Registrierung | Nicht unterstützte Abläufe führen zum Hinweis „auf der Webseite des Anbieters anlegen“ (E-55). |
| Verifizierung per QR-Code | Nur Emoji-Vergleich (SAS). |
| Lokalisierte Emoji-Namen bei der Verifizierung | Emojis werden mit englischen Namen angezeigt (Symbole sind maßgeblich). |
| EXIF-Entfernung bei „Datei anhängen“ | „Foto senden“ entfernt Orts- und Kameradaten (#626, E-19). „Datei anhängen“ und GIF werden unverändert (verschlüsselt) gesendet; das Vorschaubild dazu entsteht ohne diese Angaben (#705). |
| Mehrere Familien je Konto | Eine Familie je Konto. |
| Mehrere Einkaufslisten, eigene Gruppen-Datensätze, Preise | Eine gemeinsame Liste je Familie, freie Gruppennamen je Eintrag (E-40, #211). |
| Erinnerungen und Benachrichtigung zum Periodenwechsel bei Aufgabenlisten | Der Erinnerungs-Planer kennt nur Termine und ersetzt bei `replaceAll` alle geplanten Benachrichtigungen (E-51). |
| Nachträgliches Abhaken früherer Perioden, Fälligkeitszeiten, Unteraufgaben | Umfang (E-51). |
| Mehrere Wochentage je Liste (z. B. Montag und Donnerstag), „alle zwei Wochen“ | Nicht verlangt (Issue #1); Regeln sind genau eine Art je Liste (E-58). |
| Familie selbst verlassen | Mitglieder werden nur durch Moderatoren entfernt; Austritt (`leave`) fehlt in der Oberfläche. Das Recht auf Löschung wird über die lokale Löschung und „Konto löschen“ (E-73) wahrgenommen. |
| Server durch Moderator ändern | Der Server ist in den Einstellungen nur lesbar; Wechsel = neue Familie/neue Anmeldung. |
| Löschmarken beim „Alle lokalen Daten löschen“ | Geteilte Termine bleiben bei den anderen Geräten bestehen; vor dem Löschen sollten sie einzeln gelöscht werden. |
| Familienspeicher auf Nextcloud (E-74) | Abgestimmt und beschrieben (`docs/NEXTCLOUD_FAMILIENSPEICHER.md`), Umsetzung in den Phasen S1–S5 offen. Bekannte Grenzen nach Umsetzung: gemeinsames Konto (SA-9), Web-Version nur mit CORS-Freigabe am Nextcloud-Server, früher geöffnete Dateien bleiben bei entfernten Mitgliedern lesbar. |

## Bekannte Einschränkungen

- **Adaptive Tablet-Nutzung (REQ-TABLET-01, #274, E-92):** Umgesetzt und in Widget-Tests geprüft (Rail ab 600 dp, Zweispalter
  Kalender und Chat ab 1000 dp, iPad-Familie `1,2`, Android `resizeableActivity`). **Offen, nur am Zielgerät prüfbar:**
  echtes Android-Tablet und echtes iPad (Start in beiden Ausrichtungen, wiederholtes Drehen, Rotationssperre, Split View und
  Fenstergrößen), Bildschirmtastatur auf echten Geräten, Desktop-Fenster unter macOS, Windows und Linux. Für den App Store werden
  **iPad-Screenshots Pflicht**, sobald die App als iPad-fähig eingereicht wird (`docs/STORE.md` ist noch iPhone-only und
  unverändert; `store/`: nicht mehr im Repository (#709)). Der Nachtest steht als Schritt B-25 im Testplan.

- **Aufgabenlisten mit neuen Regeln oder Erklärung (E-58)** sind für App-Versionen vor dieser Änderung unsichtbar (Format v2); umgestellte Listen bleiben dort auf der letzten v1-Fassung stehen. Bearbeitet ein Moderator mit älterer App eine umgestellte Liste, gehen Regel und Erklärung verloren.

- **Beitritt per Einladungslink (E-78):**
  - **Alte Apps:** Links mit `auto: true` kann jede noch laufende alte Moderator-App weiter automatisch bestätigen, auch Links anderer Moderatoren. Lückenlos gilt die Moderator-Bestätigung erst, wenn kein Moderator-Gerät der Familie mehr eine alte Version nutzt. Eine Mindestversion gibt es nicht.
  - **Keine Benachrichtigung:** Moderatoren sehen offene Anfragen nur am Abzeichen am Menüknopf und am Menüeintrag Familie (seit E-105). Die Einladungsmail bittet deshalb, der einladenden Person Bescheid zu sagen.
  - **Zweite Moderatoren hängen am Vermerk:** Scheitert das Senden des Link-Vermerks, kann nur der Aussteller die Anfrage prüfen und bestätigen; andere Moderatoren sehen sie als „unbekannt“.
  - **Abgelaufene Links:** Eine rechtzeitige Anfrage lässt sich nach dem Ablauf nicht mehr bestätigen, nur ablehnen. Danach braucht es einen neuen Link oder die Einladung per Matrix-ID. Nach einem Neustart kann eine abgelaufene Anfrage als „unbekannt“ erscheinen.
  - **Anfragende nach Linkablauf:** Sie bleiben auf „wartet“, bis ein Moderator ablehnt; die Warteansicht gilt längstens 7 Tage.
  - **Erneutes Anklopfen:** Eine Ablehnung verbraucht den Link nicht. Dieselbe Person kann mit demselben Link erneut anfragen, solange er gültig ist.
  - **Mehrere Anfragen mit derselben Link-ID** zeigen beide „Gültiger Einladungslink“; ein eigenes Warnsignal gibt es nicht mehr. Der Moderator kann nur eine bestätigen.
  - **Verlorene Bestätigung:** Scheitert eine Bestätigung, weil der Link inzwischen verbraucht ist, meldet die App nur „Dafür fehlt die Berechtigung“.

- **Einladungslink Version 4 (E-79):**
  - **Kodierung, keine Verschlüsselung:** Wer den Link hat, kann ihn dekodieren. Der Link bleibt ein Inhaber-Token.
  - **Alte Apps:** Moderatoren mit älterer App erzeugen weiter v3 im Klartext; das Ziel gilt für neue Links erst, wenn alle Moderator-Apps aktualisiert sind.
  - **Reihenfolge beim Release:** Die neue Landingpage muss vor oder mit der ersten v4-App live sein, bei Teil-Builds zuerst `build=web`. Danach den Erfolg von `web-deploy` prüfen.
  - **QR-Code:** Er wird etwas dichter; die Lesbarkeit auf echten Geräten ist nicht geprüft.

- **Neuer Notfall-Schlüssel (E-72):** Der alte Schlüssel öffnet weiterhin den Master-Key (das SDK hält ihn nicht lokal vor, er
  lässt sich nicht unter den neuen Schlüssel umziehen). Ist der alte Schlüssel in fremde Hände geraten, hilft der neue daher
  nur bedingt; dafür bräuchte es ein Zurücksetzen der Identität, das die App nicht anbietet.

- **Identitätswechsel eines Mitglieds (E-37, #133):** Nach dem Akzeptieren gilt der neue Schlüssel lokal sofort, die Geräte bleiben
  entsperrt. Bleiben Geräte gesperrt (Neustart, zweites eigenes Gerät), zeigt die App weiter „Identität geändert“ und bietet
  „Akzeptieren“ an: Jedes Gerät bestätigt selbst, Kontodaten des Servers entsperren nichts. Der Pfad mit echten Geräteschlüsseln
  ist nicht getestet (Testlücke Identitätswechsel gegen echten Server). Die Pin-Map hat Last-Writer-Wins zwischen eigenen Geräten. Seit #142 gilt eine lokale Kopie der Vermerke je Gerät (E-37, Nachtrag #142): Der Homeserver kann sie weder ändern noch löschen; Grenzen: neues Gerät, Neuinstallation und Abmelden/Anmelden setzen den Schutz zurück, ein beschädigter oder unlesbarer Eintrag schaltet ihn ab bzw. zurück; der Fluss mit echten Geräteschlüsseln ist nur gegen einen Synapse prüfbar (Nachtest).

- **Klartext in verschlüsselten Räumen (E-30, #138):**
  - **Verschlüsselung, nicht Herkunft:** `arrivedEncrypted` belegt, dass ein Ereignis verschlüsselt ankam, nicht, von wem es stammt. Der Server kann für ein Mitglied ein eigenes Gerät anlegen und echt verschlüsselt senden. Der eigene Homeserver des Opfers kann sogar ohne Gerät eine selbst erzeugte Megolm-Sitzung in die Online-Schlüsselsicherung schreiben (der öffentliche Schlüssel genügt); das SDK lädt sie bei unbekannter Sitzung ohne Absenderprüfung. Dann besteht frei gewählter Inhalt mit frei gewähltem `sender` die Prüfung, auf diesem Gerät. Eine Prüfung der Sitzungsherkunft wäre eigene Arbeit.
  - **Absender nicht an die Sitzung gebunden:** Das SDK bindet die Sitzung beim Entschlüsseln nicht an den `sender`. Chiffretext mit gleicher ID und gleichem Zeitstempel lässt sich mit anderem Absender erneut zustellen, mit anderer ID oder anderem Zeitstempel nur beim ersten Empfang.
  - **Immer unverschlüsselt:** Zustandsereignisse, Redaktionen und In-Raum-Verifizierungsanfragen (nur Störung, der Emoji-Vergleich bleibt).
  - **Verschwinden lassen:** Der Server kann schon Empfangenes verschwinden lassen: Klartext mit gleicher `event_id` überschreibt den Eintrag in der SDK-Datenbank, `unsigned.transaction_id` löscht Einträge. Einen neuen Inhalt erzeugt das nicht.
  - **Bearbeitungen und Antworten:** Echte Bearbeitungen und Antworten lassen sich über die unverschlüsselte Hülle umlenken, die Reihenfolge über Zeitstempel. Das bleibt ohne Protokolländerung offen.
  - **Link-Vermerke in Kontodaten:** `_issuedInvites()` liest unverschlüsselte Kontodaten. Der Homeserver eines Moderators kann eine Anfrage auf dessen Gerät weiter als gültigen Link erscheinen lassen. Bestätigen muss weiterhin der Moderator.
  - **Eigene Nachrichten auf dem eigenen Gerät:** Der eigene Homeserver kann angebliche eigene Nachrichten im Zustand „wird gesendet“ oder „Fehler“ zeigen, auch als Anhang, bis zum Neustart oder länger; sie sind nicht wiederholbar. Eine eigene Nachricht im Zustand „gesendet“ lässt sich mit passendem Textende fälschen, solange der Server das Echo zurückhält, und mit frei gewähltem Text, solange er eine laufende Sendung hängen lässt. Das bleibt auf dem Gerät; eine Antwort darauf zitiert den Text durch den Nutzer. Anderes kommt als Antwortziel nicht in Frage: Was nicht verschlüsselt ankam und nicht nach diesen Regeln als eigene Sendung sichtbar ist, weist das Gateway ab. Gegenüber dem Stand davor keine Verschlechterung. Umgekehrt kann er eine gescheiterte eigene Nachricht mit einem gefälschten „gesendet“ unter ihrer Transaktions-ID ausblenden; das SDK behält den höheren Status, sie ist dann weder sichtbar noch wiederholbar. Zustellen müsste sie ohnehin derselbe Server.
  - **Altbestand:** Früher angenommene gefälschte Signale bleiben im lokalen Store. Gespeicherte Ereignisse ohne `original_source` gelten als Klartext; die Abhängigkeit steht seit Beginn auf `matrix` 14.2.0.
  - **Antwort verloren:** Kommt erst das Sync-Echo und dann der Fehler aus der Zeitüberschreitung, ersetzt das SDK den Eintrag durch einen mit `id = txid` ohne Quelle; die Nachricht fehlt bis zum Neustart.
  - **Nach einem Neustart:** Fehlgeschlagene Nachrichten werden nicht mehr wiederholt, sie bleiben mit „Nicht gesendet. Bitte erneut schreiben.“ sichtbar; Verwerfen gibt es weiterhin nicht. Anhänge gescheiterter Sendungen bleiben als `cache://`-Datei in der SDK-Datenbank liegen.

- **Verschlüsselte Reaktionen (E-86, #139):**
  - **Alte Reaktionen:** Vorhandene und von älteren App-Versionen gesendete `m.reaction` bleiben auf dem Server im Klartext. Für neue Reaktionen stimmt die Aussage der Datenschutzerklärungen, für diese nicht. Eine Bereinigung wäre eine Redaktion je Ereignis und ist nicht vorgesehen.
  - **Andere Versionen:** Ältere App-Versionen und andere Matrix-Clients zeigen neue Reaktionen nicht.
  - **Gefälschte Reaktionen:** Da `m.reaction` lesbar bleibt, kann der Server weiter Klartext-Reaktionen im Namen eines Mitglieds zeigen (nur Emoji, kein Inhalt). Über die Restrisiken aus #138 (Herkunft der Sitzung) gilt das auch für den neuen Typ.
  - **Metadaten:** Der Server sieht weiter Absender, Zeitpunkt und Größe. Kurze Ereignisse in zeitlicher Nähe zu einer Nachricht lassen vermuten, dass es Reaktionen sind. Die Aufzählung gilt für Nachrichten und Reaktionen; die Avatar-Wahl ist ein eigener, sichtbarer Raumzustand (E-101).
  - **Nicht entschlüsselbar:** Solche Reaktionen erscheinen als „nicht entschlüsselbar“ oder im Sammelhinweis (#35); bei Reaktionen ist das häufiger als bei Terminen.
  - **Hängende Sendung:** Eine durch App-Abbruch hängende Reaktion im Zustand `sending` zählt als gültig und blockiert die Wiederholung, bis das SDK sie beim nächsten Neustart nach Ablauf einer Minute auf Fehler setzt.
  - **Störung der Doppelprüfung:** Der eigene Homeserver kann mit gefälschtem Klartext die Doppelprüfung auslösen, sodass die echte Reaktion nicht gesendet wird. Das stört nur das eigene Gerät.
  - **Doppelsendungen:** Zwei Geräte desselben Kontos, eine Lücke nach einem `limited`-Sync und ein nicht entschlüsselbares eigenes Ereignis können zu einem zweiten Ereignis führen. Die Anzeige zählt es einmal.
  - **Ungelesen:** Reaktionen laufen unter den Regeln für verschlüsselte Ereignisse, `notificationCount` steigt. `unreadReadable` begrenzt die Anzeige. Die lokalen Meldungen (E-88) zählen nur neue sichtbare **Nachrichten**, Reaktionen lösen keine aus.
  - **Verlauf:** Reaktionen auf Nachrichten außerhalb des geladenen Verlaufs erscheinen erst, wenn beide geladen sind.
  - **Zurücknehmen:** Eine Reaktion zurücknehmen geht weiterhin nicht.

- **Eingebettete Anmeldeseite (E-102, #441):** Anmeldung, Kontoanlage, Bedingungen, Captcha und Kontoseiten laufen auf iOS, macOS und Android in einer eingebetteten WebView (`webview_flutter`), auf Linux/Windows im externen Browser (bewusst, #528, E-102 Nachtrag), im Web gibt es keine OAuth-Anmeldung. Offen und nur am Gerät prüfbar (Testplan TP-OAUTH-11/-12): echte Anmeldung bei matrix.org, Anmeldung über Fremdanbieter (Google blockiert eingebettete Ansichten; Ausweg „Im Browser fortsetzen“), Passkeys, Passwortmanager und Autofill, Android (Unterframes, POST und Absturz des Web-Prozesses sind für Dart unsichtbar, Captcha-iframes, Drittanbieter-Cookies), Annahme durch Apple. Der Datenspeicher der Ansicht ist nicht ephemer (auf iOS/macOS wird er beim Laden, Schließen und Zurücksetzen vollständig geleert, soweit WebKit es zulässt, #486; Rest bei Beenden während der Seite, Android unbestätigt), ein Zertifikat ist nicht sichtbar, die Seite läuft im Prozess der App, Downloads lassen sich nicht blockieren (Einzelheiten in E-102).
- **Einrichtung (E-55–E-57):** Zusatzschritte „Bedingungen“ und „kein Roboter“ (reCAPTCHA) sind nur gegen den Fake geprüft;
  der lokale Test-Synapse verlangt sie nicht. Die OAuth-Anmeldung (matrix.org) ist automatisch nur gegen den Fake geprüft,
  gegen den echten Anbieter manuell (Testplan TP-OAUTH-M1 auf iPhone, iPad, Mac und Android); der OAuth-Rücksprung braucht die
  Projektseite als `client_uri`. Beendet das System die App während der Anmeldung auf der Anbieterseite, ist die OAuth- bzw. UIA-Sitzung verloren (der Einladungslink
  bleibt erhalten); es genügt, erneut auf „Konto erstellen“ zu tippen. Ältere App-Versionen lehnen Einladungslinks neuerer
  Version ab und melden „neuere Version“ (`v=2` ab 1.1.0, `v=3` mit E-63, `v=4` mit E-79). Links von Servern im Heimnetz werden mit Warnung angenommen (E-59).
- **SA-8:** Notfall-Schlüssel in Zwischenablage (Android: als vertraulich markiert; iOS/macOS: nur auf diesem Gerät, kein Universal Clipboard, iOS lässt ihn nach 60 s verfallen, macOS markiert ihn als vertraulich; überall nach 60 s bzw. beim Zurückkehren in die App geleert – unter Android, Linux und Windows bleibt er liegen, wenn die Person nicht zurückkehrt) bzw. als unverschlüsselte Datei, nur auf ausdrücklichen Tipp.
- **SA-14 Kontaktbeziehungen (#119, E-114):** Mit eingeschalteten Kontakten (standardmäßig aus, derzeit ausgeschaltet) sehen der eigene und die fremden Homeserver, wer mit wem in welchem Raum schreibt, und Gruppennamen im Klartext; „Prüfen“ fragt beide Homeserver (höchstens 20 je Stunde). Der Inhalt bleibt Ende-zu-Ende-verschlüsselt, die Familie bleibt unsichtbar, Termine, Listen und Online-Status gehen nie an Kontakte.
- **Kontakte (E-114), Grenzen:** Die Sperre durch Moderatoren gilt nur in dieser App (ein anderes Matrix-Programm nutzt das Konto weiter) und endet mit dem Familienwechsel des Mitglieds; Gruppen haben höchstens 50 Mitglieder, bei größeren oder unbekannt großen Gruppen fehlen „Änderung akzeptieren“ und die vollständige Mitgliederliste; eine Meldung geht an den Betreiber des **eigenen** Homeservers (E-48), nicht an den Herausgeber; Föderation mit zwei Homeservern, Interop mit anderen Matrix-Programmen und matrix.org sind nicht getestet (Release-Gate, `docs/TESTPLAN_KONTAKTE.md`); Altersfreigabe, Zielgruppe und Datensicherheitsangaben für Kontakte entscheidet der Herausgeber vor der Freigabe.
- **SA-11 Datenprotokoll in der Zwischenablage (#157):** Das Protokoll mit allen Inhalten im Klartext wird beim Kopieren wie der Notfall-Schlüssel vertraulich behandelt und nach 60 s zu leeren versucht (ohne Rückkehr in die App bleibt es unter Android, Linux und Windows liegen). Gespeicherte Dateien sind seit #563 mit einem Passwort verschlüsselt (E-120); mit älteren Versionen gespeicherte Textdateien bleiben unverschlüsselt, wo sie liegen.
- **#563 (E-120), vor dem Store-Release nachziehen:** Exportunterlagen und Datenschutzerklärung (beide lokal beim Herausgeber) nennen die Passwortverschlüsselung der Datenübersichten (AES-256-GCM, Argon2id). Der Vermerk entfällt, sobald der Herausgeber beides bestätigt hat.
- **#563, Grenzen:** Geplante Erinnerungen liegen mit Titel und Zeit im Klartext beim Betriebssystem und sind kein Export der App (Entscheidung vom 05.12.2026). Ein vergessenes Passwort lässt sich nicht zurückholen. Dauer der Verschlüsselung auf schwachen Geräten, in Firefox und Safari ist nicht gemessen.
- **SA-10 App-Sperre = Sichtschutz (E-17, Pen-Test F-04):** Die Datenbankschlüssel sind nicht an die Geräteanmeldung gebunden (Hintergrund-Erinnerungen und Synchronisierung brauchen sie ohne Anmeldung). Eine optionale „starke Sperre“ (Wrapping-Schlüssel mit Benutzer-Authentifizierung: Android `BiometricPrompt` + `CryptoObject`, iOS `kSecAccessControlUserPresence`) ist nicht umgesetzt.
- **OAuth-Unit-Tests** (`test/data/sdk_registration_test.dart`, Gruppe OAuth) brauchen vodozemac und laufen deshalb in `tool/e2e.sh`, in CI werden sie übersprungen.

- **Online-Status (E-38):** Mehrere Geräte desselben Kontos werden einzeln geführt; die Person gilt als online, solange irgendein
  Gerät online meldet. Im Hintergrund oder bei beendeter App gilt man nach 5 Minuten als offline (kein Push, keine
  Hintergrunddienste). „Zuletzt online“ ist nur seit dem letzten App-Start bekannt (nicht gespeichert). Der Server
  sieht den Takt der Gerätenachrichten (Metadaten).
- **Einzelchats (E-39):** Entfernt man ein Mitglied, bleibt der gemeinsame Raum bestehen (er wird ausgeblendet, nichts wird
  mehr gesendet); das automatische Verlassen fehlt. Entsteht durch gleichzeitiges Anlegen ein zweiter Raum für dasselbe
  Paar, gilt auf beiden Seiten der mit der kleinsten Raum-ID; Nachrichten im anderen Raum sind dann unsichtbar.
  Einzelchats werden nur nach vollständig geladener Mitgliederliste angezeigt; Einladungen Fremder bleiben unbeantwortet
  liegen (nicht abgelehnt). Scheitert der Abruf der Liste, versucht die App es nach 1 bis 15 Minuten erneut (#135).
- **Aufgabenlisten (E-51):** Der „Reset“ ist ein abgeleiteter Zustand (Periodenschlüssel), kein Ereignis; er wirkt auf jedem Gerät beim nächsten Neuzeichnen (Minutentakt, beim Öffnen). Rechte (nur Moderatoren legen an, nur die zugewiesene Person hakt ab) werden bei manipulierten Geräten nur beim Empfang durchgesetzt. Wird die zugewiesene Person entfernt, bleibt die Liste bestehen, abgehakt werden kann erst nach Neuzuweisung. Ein Zeitzonenwechsel der Liste verschiebt Periodengrenzen. Der Backfill ist auf 20 Seiten/5000 Signale begrenzt; ältere Verlaufseinträge fehlen ggf. auf neuen Geräten. Empfangene Einträge, deren Liste oder Zuweisung noch nicht passt, liegen nur flüchtig im Puffer (#464); gespeicherte Einträge aus der Zeit vor #464 (auch unberechtigte oder zu unbekannten Listen) werden nicht bereinigt.
- **Einkaufszettel (E-40):** Ein Mitglied mit manipuliertem Gerät kann Einträge ändern oder löschen wie jedes Mitglied
  (Versionssprünge sind begrenzt); Schaden begrenzt auf die Liste. Sind 300 aktive Einträge erreicht, muss man
  erledigte entfernen. Der Resync für neue Mitglieder sendet nur Einträge, die man zuletzt selbst bearbeitet hat; Einträge
  eines ausgeschiedenen letzten Bearbeiters erreichen neue Mitglieder nur, soweit sie im nachgeladenen Verlauf liegen. Ein Gerät, das lange offline war und alte Bearbeitungen
  erneut sendet, kann neuere nicht überschreiben (Version), aber ein gleichzeitig gelöschter Eintrag kann bei gleicher
  Version wieder erscheinen (Zeitstempel entscheidet).

- **SA-2:** Eingeladene (noch nicht beigetretene) Personen erhalten Nachrichtenschlüssel (SDK-Verhalten); Mitigation siehe
  `docs/ENTSCHEIDUNGEN.md`.
- Die Ablehnung einer Beitrittsanfrage erkennt die App durch eine gezielte Abfrage des Servers für den einen Raum
  (alle 10 s, nur solange eine Anfrage offen ist; E-66). Ein `leave` im normalen Sync löst dieselbe Abfrage sofort aus,
  beim Start läuft sie einmal ohne Warten; entschieden wird immer über die Abfrage (E-81). Bis dahin (und bei
  fehlender Verbindung) zeigt die App noch „unterwegs“; die Anfrage läuft nach 7 Tagen ab oder wird zurückgezogen.
  **Auf macOS und echtem iPhone unbestätigt:** Lauf 17 ist ungeklärt, #116 und #75 bleiben bis zum Nachtest offen
  (Testplan, Anhang G). Ein tröpfelnder Antwortkörper bleibt unbegrenzt; „Details“ ist nicht erreichbar, solange der
  erste Abgleich hängt.
- Moderatoren können Chat- **und** Kalendernachrichten anderer redigieren (`redact` = 50, E-37).
- Nachladen alter Ereignisse ist begrenzt (≈ 600 Chatereignisse, 5000 Kalendersignale); bei sehr langer Offlinezeit
  oder sehr großen Familien können Termine fehlen, bis ihr Besitzer sie erneut veröffentlicht (Resync).
- Zwei Geräte desselben Kontos, die gleichzeitig den privaten Raum anlegen, können zwei Privaträume erzeugen
  (selten; Raum-ID wird gemerkt, bis Kontodaten eintreffen).
- Wenn der Server ein Passwort für die Cross-Signing-Einrichtung verlangt, wird es einmalig abgefragt und nicht gespeichert.
- Identitätsvermerke (Pinning) sind TOFU: ein bereits beim ersten Kontakt untergeschobener Schlüssel fällt nur durch
  persönliche Verifizierung auf – die Mitgliederliste zeigt „nicht persönlich geprüft“.
- Verifizierungsstatus-Hinweis nach dem Beitritt („jetzt persönlich prüfen“) ist nicht automatisch; Nutzung über Mitgliedermenü.
- Pflicht-Schlüsselsicherung wird von der Oberfläche erzwungen (Tor in `AppRoot`), nicht vom Gateway.
- Sackgassen bei Sonderfällen der Schlüsselsicherung (Zustand „unbekannt“ nach Netzwerkfehler, Neuversuch nach Teil-Einrichtung →
  „bereits vorhanden“) lösen sich über Neustart/Abmelden; kein eigener Reparaturdialog.
- Wird die App beim Anzeigen des Wiederherstellungsschlüssels beendet, ist der Schlüssel verloren (er wird nie gespeichert);
  die Einrichtung kann nur nach Zurücksetzen der Sicherung wiederholt werden.
- Einladungslink-Deep-Link: Der Intent bleibt bis zur Bestätigung erhalten; es wird nie automatisch gehandelt.
- Nicht automatisiert getestet: Deep-Link-/Kamera-Pfad (nur Verhalten des Parsers und der Oberfläche), Akku-Optimierungen
  einzelner Hersteller für Erinnerungen, Identitätswechsel gegen echten Server, Prozess-Tod bei Schlüsselanzeige.

- „Anhang speichern“ schreibt bewusst unverschlüsselt (SA-3). Der Klartext im temporären Ordner, den der Speicherdialog unter iOS anlegt, wird nach jedem Dialog entfernt (#141, E-19); Löschfehler meldet iOS nicht, und solange der Dialog offen ist, liegt die Datei dort.
- `USE_EXACT_ALARM` ist bei Verteilung über den Play Store richtlinienkritisch; für APK-Verteilung (E-02) vertretbar.
- Der Sichtbarkeitswechsel mit gleichzeitiger Textänderung läuft in zwei Schritten; zwischen ihnen kann die noch nicht
  überarbeitete Fassung veröffentlicht werden (Kalenderdienst-Funktion mit gemeinsamer Sperre fehlt).
- Beim Familienwechsel werden alle lokalen Termine (auch private, noch unveröffentlichte) gelöscht (E-37).
- `person_colors`/`setPersonColor` und `CalendarSync.resyncOwnShared` sind ungenutzt (Personenfarbe wird aus der ID abgeleitet).
- „Effekte reduzieren“ ist eine eigene Einstellung und folgt nicht automatisch der Systemeinstellung.

- Nicht als Unit-Test mit SDK-Fake abgedeckt (nur Synapse-E2E): `_onToDevice`. Die **Einstufung** der Einzelchats (`_eligibleDirectRooms`, `_acceptDirectInvites`, #119 K2a, E-114) ist seit K2a durch `ConversationPolicy` (`test/domain/conversation_policy_test.dart`) und Gateway-Harness-Tests (`test/data/book_gateway_sync_test.dart`, Gruppe „Einzelchat-Einstufung“, Test-Naht `encryptionAvailable`) belegt; die Kryptografie selbst bleibt dem E2E vorbehalten.

## Veröffentlichung (E-47, `docs/STORE.md`)

- **Nicht ohne den Herausgeber möglich:** Entwicklerkonten, Upload-Schlüssel (`tool/create_upload_key.sh`), Apple-Team-ID, Impressum/Kontakt und gehostete Datenschutzseite, Prüfkonto mit Wiederherstellungsschlüssel, Exportnachweis.
- **Lizenz:** AGPL-3.0 (E-02) und App-Store-Nutzungsbedingungen sind rechtlich zu klären (STORE.md, Abschnitt 6) – ggf. Ausnahme der Rechteinhaber der AGPL-Bibliotheken oder Verteilung nur über Google Play/F-Droid/Direktdownload.
- **Melden/Blockieren (E-48):** Melden geht an den Betreiber des Homeservers (nicht an Moderatoren der Familie); Blockieren gilt nur lokal auf diesem Gerät und wirkt auf Chatnachrichten und Einzelchats. Geteilte Termine, Einkaufszettel-Einträge, Reaktionen und der Online-Status blockierter Mitglieder bleiben sichtbar; die Zähler für Ungelesenes zählen ihre Nachrichten weiter mit. Eine Meldung an die Moderatoren der Familie gibt es nicht.
- Echtgerät-Tests (Android und iPhone) stehen aus; Store-Screenshots stammen von Emulator/Simulator mit Beispieldaten.

## iOS (E-43)

- Nur im **Simulator** gebaut und gestartet (`flutter build ios --simulator`); nicht auf echtem iPhone getestet (Schlüsselbund, Face ID, Benachrichtigungen, Deep Link per Kamera, Backup-Ausschluss, Verhalten im Hintergrund). Ein Gerätebuild braucht ein Apple-Entwicklerkonto und Signierung.
- Voraussetzungen: Xcode, CocoaPods, Rust-Ziele `aarch64-apple-ios`, `aarch64-apple-ios-sim` (`rustup target add …`).
- SA-5: kein Screenshot-Schutz. Erinnerungen: höchstens 60 geplant. Die Ende-zu-Ende- und Gerätetests laufen nur für Android/Host; auf iOS fehlen automatisierte Integrationstests.
- Exportnachweis (`ITSAppUsesNonExemptEncryption`) und App-Store-Angaben (Datenschutz-„Nährwertkennzeichen“) sind vor einer Veröffentlichung vom Herausgeber zu klären. Ohne Hintergrunddienst gilt der Online-Status im Hintergrund nach 5 Minuten als offline (iOS beendet Apps schneller).

## macOS (E-44)

- Gebaut (`flutter build macos --debug`) und gestartet; nicht ausführlich bedient oder getestet (Anmeldung gegen echten Server, Schlüsselbund bei signierter Verteilung, Benachrichtigungen, Deep Link, Touch ID, Time-Machine-Ausschluss). Keine Notarisierung/Signierung; Verteilung außerhalb des Entwicklerrechners braucht ein Apple-Entwicklerkonto.
- Adaptive Zwei-Spalten-Ansicht (Kalender + Chat, Concept) für große Fenster ist nicht umgesetzt; die Oberfläche ist für Telefonbreite entworfen.
- Rust-Ziel `aarch64-apple-darwin` (Apple Silicon) wird für die Krypto-Bibliothek gebraucht.

## Linux (E-50)

- Anmeldung über OAuth (matrix.org, Server mit MAS) und Captcha/Bedingungen der Registrierung öffnen im externen Browser; eingebettet wird bewusst nicht (#528, E-102 Nachtrag; Neubewertung dort).
- Flatpak gebaut und gestartet (`tool/build_flatpak.sh --install`); nicht ausführlich bedient (Anmeldung gegen echten Server, Erinnerungen, Einladungslink aus dem Browser, Secret-Portal auf KDE/anderen Desktops).
- **SA-6:** keine App-Sperre (keine Geräteanmeldung für Apps unter Linux) und kein Bildschirmschutz (Wayland/X11 bieten keinen).
- Nur **x86_64** (Flutter liefert kein Linux-SDK für arm64 als Archiv). Der Build braucht Netzzugriff (pub, crates, Flutter-Engine) und ist deshalb nicht Flathub-konform; Verteilung als Bundle über GitHub-Releases (`flatpak install --user FamilyNexus-v….flatpak`, Laufzeit kommt von Flathub).
- Erinnerungen erscheinen nur, solange die App läuft (keine Hintergrunddienste; Benachrichtigungen über `org.freedesktop.Notifications`). Ein Tray-Symbol (Concept) fehlt.
- Ohne Flatpak (`flutter run -d linux`) braucht das System `libsqlcipher.so` (Arch/Manjaro: `sqlcipher`, Debian/Ubuntu: `libsqlcipher-dev`), libsecret und einen Secret Service; ohne SQLCipher startet die App bewusst nicht. Das gilt auch für `flutter test` auf Linux-Hosts.
- Die adaptive Zwei-Spalten-Ansicht für große Fenster fehlt wie unter macOS.

## Windows (E-52)

- Anmeldung über OAuth (matrix.org, Server mit MAS) und Captcha/Bedingungen der Registrierung öffnen im externen Browser; eingebettet wird bewusst nicht (#528, E-102 Nachtrag; Neubewertung dort).
- Gebaut mit dem Release-Workflow (Job `windows`) und der Datenbank-Bibliothek geladen/geprüft; **nicht auf einem Windows-Gerät bedient** (Anmeldung gegen echten Server, Anmeldeinformationsverwaltung, Erinnerungen, App-Sperre mit Windows Hello).
- Bildschirmschutz (`SetWindowDisplayAffinity`, Pen-Test I-04) ist umgesetzt, aber **weder gebaut noch auf einem Windows-Gerät geprüft** (Screenshot, Teams/Zoom-Freigabe, Abschalten in den Einstellungen). Ob das Fenster in Alt-Tab und der Taskansicht verborgen ist, ist nicht belegt; der Einstellungstext verspricht es deshalb nicht (#144). Keine Code-Signatur: Windows SmartScreen warnt beim ersten Start („Weitere Informationen → Trotzdem ausführen“).
- Einladungslinks (E-69): Der Runner trägt das Schema `familynexus:` beim Start für den Benutzer ein (nur wenn der Eintrag fehlt oder auf einen anderen Pfad zeigt; unter einem Debugger nicht) und reicht Links an eine laufende Instanz weiter (eine Instanz je Sitzung). Das ist **nur im CI-Build übersetzt und nicht auf einem Windows-Gerät geprüft**. Vor dem nächsten Release (E-69): Zip entpacken, App starten, in Browser oder Mail einen Link anklicken, App minimiert und beendet testen. Grenzen: Wer den Ordner löscht, lässt den Registrierungseintrag zurück (entfernen mit `reg delete HKCU\Software\Classes\familynexus /f`); der Browser fragt je nach Einstellung vor dem Öffnen nach. Rückfall: Start mit `familynexus.exe familynexus://join?…` oder Link in der App einfügen.
- Nur **x64**. Erinnerungen erscheinen nur, solange die App läuft. Kein Installer (Zip zum Entpacken).
- Die Plugin-Vorlagen brauchen unter neueren Visual-Studio-Versionen `_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` (`windows/CMakeLists.txt`); entfällt, sobald `local_auth_windows` auf C++20-Coroutinen umgestellt ist.

## Web-Version (E-53)

- Gebaut und im Release-Workflow in Chrome (headless) geprüft: Datenbank-Verschlüsselung, Tresor, vodozemac, Start, Entsperren. **Nicht geprüft:** Anmeldung gegen einen echten Matrix-Server, Chat, Termine, Dateiauswahl, andere Browser (Firefox, Safari), Mobilbrowser, Installation als PWA.
- **SA-7:** Schutz hängt am Browser-Passwort; kein Bildschirmschutz, keine App-Sperre, kein Hardware-Schlüsselspeicher. Nicht auf fremden/gemeinsam genutzten Rechnern verwenden. Der Browser kann Website-Daten bei Speichermangel oder auf Wunsch löschen; dann ist die lokale Datenbank samt Tresor weg (Wiederherstellungsschlüssel der Matrix-Sicherung bereithalten).
- Passwort vergessen = alle lokalen Daten löschen. Keine Passwortänderung in der App.
- Der Matrix-Server muss Browseranfragen von `https://carpeasrael.github.io` erlauben (CORS; Synapse tut das standardmäßig) und per `https` erreichbar sein.
- Das Zip im Release ist für den Betrieb am Stamm einer Adresse gebaut (`<base href="/">`); für einen Unterpfad die Zeile in `index.html` anpassen. Auf GitHub Pages läuft die Fassung für `/FamilyNexus/`.
- Keine Erinnerungen und keine Benachrichtigungen (kein Hintergrunddienst im Browser), auch nicht bei offener Seite; die Bedienung ist dort ausgeblendet (#145, E-53). Einladungslinks (`familynexus://`) öffnen nichts automatisch: Link in der App einfügen. Keine Zwei-Spalten-Ansicht für große Fenster.
- Nur ein Tab gleichzeitig (Web Locks). Ältere Browser ohne Web Locks erzwingen das nicht.
- IndexedDB schreibt verzögert: Schließt man den Tab unmittelbar nach einer Änderung, kann sie fehlen.
- `'unsafe-eval'` in der Inhaltsrichtlinie (vodozemac-Anbindung); entfällt, sobald die Anbindung ohne `new Function` auskommt.
- Schutz vor Einbettung (Clickjacking, Pen-Test F-06): `frame-ancestors` geht nicht per `<meta>`, GitHub Pages setzt keine eigenen Header. Die App verweigert deshalb selbst den Start in einem fremden Rahmen (`isEmbedded`). Wer die Web-Version selbst hostet, sollte zusätzlich `Content-Security-Policy: frame-ancestors 'none'` setzen.
- Der Tresor nimmt nur Rundenzahlen ab 600 000 an (Pen-Test F-06); ein untergeschobener Tresor mit weniger Runden wird nicht entsperrt.
- Das SDK-Patch-Skript ist auf `matrix` 14.2.0 festgelegt und bricht bei jeder anderen Version ab (bewusst).

## Betrieb / Build

- Ende-zu-Ende-Tests laufen nur lokal gegen einen eigenen Synapse (`tool/e2e.sh`), nicht gegen Produktivserver.
- Obfuskierung wird nur durch `tool/build_release.sh` erzwungen (ein direktes `flutter build apk --release` ist nicht obfuskiert); Release stets über das Skript bauen.
- Release-Signierung braucht `android/key.properties` (nicht eingecheckt); ohne bleibt das APK unsigniert.
- Rust-Toolchain ist Build-Voraussetzung (vodozemac wird aus Quelltext gebaut).
- Dart-AOT-Symbole: `flutter build --obfuscate` warnt vor unobfuskierten DWARF-Informationen in der ELF-Bibliothek;
  Android-Release verwendet `--split-debug-info`, Code ist per R8 minimiert.

## Avatare (E-101, #422)

- **Server sieht die Wahl:** Der Avatar (ein Wert aus zwölf) ist ein nicht verschlüsselter Raumzustand; er bleibt nach dem Entfernen oder der Kontolöschung im Familienraum stehen, die Anzeige blendet Nicht-Mitglieder aus.
- **Aufblähen des Raumzustands:** Jedes Mitglied kann weitere Schlüssel dieses Typs anlegen (der Server verhindert es nicht); die App liest nur den Schlüssel der jeweiligen Person.
- **Freischaltung bestehender Familien:** erst nach dem Öffnen der App auf einem Moderator-Gerät; ein gleichzeitiges `promote` auf veraltetem Stand kann sie still entfernen (wird nach der Pause ergänzt); ein Ersteller auf Stufe 100 kann dabei einen frisch ernannten Moderator still herabstufen (Grenze aus E-60).
- **Hochladen eigener Fotos:** nicht umgesetzt, eigenes Issue (braucht Bildverarbeitung, Dekodiersicherheit, Moderation und Verschlüsselung).

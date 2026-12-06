# STATE Lauf 39 (G1 = iPhone-18-Pro-Simulator, G2 = MacBook), Plan TP-FN-001 v1.61 @ 34439737 (Branch feat/119-freigabe-kontakte, nicht main)

## Abschnitt 2 (Plattform)
| Angabe | G1 | G2 |
|---|---|---|
| Plattform | iOS (Simulator) | macOS 27.3 (dieser Mac) |
| Gerät | iPhone 18 Pro, iOS 27.2, UDID E40307AE-65CB-48E2-A45F-38EA6E7870F1 (Nutzer nannte „iPhone 18“; es gibt nur 18 Pro / 18 Pro Max) | Debug-Build, Bundle-ID de.inneso.familynexus.e2e (nur im Worktree geändert), ad hoc |
| Installationsquelle | `flutter build ios --simulator --debug` im Worktree @ 34439737 | `flutter build macos --debug` im Worktree @ 34439737 |
| Version Soll / Ist | 1.3.0 (Build offen) / 1.2.3 (31), pubspec steht noch auf 1.2.3+31 | dito |
| Gerätesprache | de-DE | de-DE |
| Tester / Beginn | Claude / 30.11.2026 | dito |

## Server (ABWEICHUNG vom Plan, Entscheidung des Nutzers am 30.11.2026: lokaler Docker-Synapse)
- https://localhost:18448, Servername `localhost`, Start mit `FN_SYNAPSE_DATA=<Scratchpad>/synapse-data tool/synapse/up.sh` (Container fn-synapse, fn-synapse-tls), frisch am 30.11.2026.
- Caddy-Root (SHA1 B5:32:53:9F:3F:65:4E:F1:D9:B5:00:42:A7:EA:C9:EA:40:45:40:3F): im Simulator eingetragen; im Mac-Schlüsselbund NOCH NICHT vertraut (Nutzer nötig).
- curl ist für Agenten gesperrt (auch gegen localhost). Nicht umgehen. V-05/V-06 ⏳ (Server frisch, `wait_ready.sh` meldete „Synapse bereit“).

## Konten (Datumsteil 1130)
N1 fnt-1130-n1, N2 fnt-1130-n12, I2 fnt-1130-i2, n9 fnt-1130-n9. Passwörter und Schlüssel nur in `secure/Lauf_1130.txt` (chmod 600).

## Stand
- V-01 ✅ protokolliert (logs/V-01.txt), V-02 G1/G2 Ist 1.2.3 (31), V-04 G1: App deinstalliert, Simulator-Schlüsselbund zurückgesetzt, neu installiert.
- BLOCKIERT: Diese Sitzung hat weder „Bedienungshilfen“ noch „Bildschirmaufnahme“ (AXIsProcessTrusted = false, CGPreflightScreenCaptureAccess = false); computer-use wurde deshalb abgelehnt. idb und cliclick sind nicht installiert.
- G-01 bis G-03 laufen im Worktree (logs/G-01.txt … G-03.txt). G-04 (`tool/e2e.sh`) erst ganz am Ende: Das Skript baut den Synapse ab.

## Nachtrag 21:35 (zweite Sitzung)
- computer-use: Zugriff auf „Device Hub“ (com.apple.dt.Devices, zeigt den Simulator; Simulator.app gibt es in diesem Xcode nicht) und die Mac-Test-App (de.inneso.familynexus.e2e) erteilt. Screenshots gehen jetzt (Bildschirmaufnahme erlaubt), auch `screencapture -l`.
- WEITER BLOCKIERT: Eingaben kommen nicht an. Klicks melden „Clicked“, der Mauszeiger bewegt sich nicht (cursor_position bleibt), keine App reagiert. `CGPreflightPostEventAccess` = false, AX-Schnittstelle liefert -25211 (kAXErrorAPIDisabled). Es fehlt „Bedienungshilfen“ für die App, in der Claude Code läuft (WebStorm-Terminal).
- V-04: G1 und G2 zeigen „Willkommen“ (screenshots/V-04-G1.png, V-04-G2.png, A-01-G1.png). Mac-Test-App startet ohne Schlüsselbund-Abfrage.
- Passwörter für N1, N2, I2, n9 liegen in `secure/Lauf_1130.txt`.
- Hilfsskripte (Scratchpad der Sitzung 387791b6…): `shot.sh G1|G2 <Name>` legt Screenshots im Lauf-Ordner ab.
- Mac-Schlüsselbund: Caddy-Root weiter nicht vertraut (Befehl dem Nutzer genannt).
- Noch kein Testschritt ab A-02 ausgeführt.

## Nachtrag 21:33
- Nutzer meldet „Bedienungshilfen ist an“. In der laufenden Sitzung (WebStorm PID 28612 nicht neu gestartet) unverändert: Klick ohne Wirkung, Mauszeiger bewegt sich nicht, `CGPreflightPostEventAccess` = false, AX -25211 (auch ohne Sandbox). Vermutung: Recht greift erst nach Neustart von WebStorm oder wurde einer anderen App erteilt.

## Nachtrag 21:45: Lauf läuft über Treiber (WICHTIG für Fortsetzung)
- Host-Eingaben (computer-use, CGEvent) gehen weiter nicht. Ersatz: Scratchpad /private/tmp/claude-501/-Users-carpeasrael-Documents-projects-FamilyNexus/387791b6-8522-4e3b-bbf3-98356a1c52fb/scratchpad
  - `d G1|G2 dump|taptext <Text> [n]|tap x y|long x y|type <Text>|append|action done|unfocus|drag x1 y1 x2 y2|back`: speist Zeiger/Text über den Dart-VM-Service in die Debug-App ein (Koordinaten in logischen Punkten; G1 402x874). Braucht laufendes `flutter attach` (Log attach-g1.log) und `G1.uri`/`G2.uri` (ws://127.0.0.1:PORT/TOKEN/ws).
  - `n tap x y|label <Text> [sb]|type <Text>|tree [sb]|home|activate`: nativer XCUITest-Treiber im Simulator (Projekt tapper/, läuft als xcodebuild test) für Systemdialoge.
  - `shot.sh G1|G2 <Name>`, `res ID Gerät Erg Beobachtet Screenshots` → Ergebnisse.tsv (maßgebliches Protokoll).
- Stand: A-01 bis A-12 fertig (siehe Ergebnisse.tsv). N1 = fnt-1130-n1 auf G1, Familie „Testfamilie 1130“. Nächster Schritt: B-01.
- G2 (Mac): noch nicht am Treiber; Mac-Schlüsselbund vertraut Caddy-Root noch nicht.

## Nachtrag 22:25
- Fertig laut Ergebnisse.tsv: A-01 bis A-12, B-01 bis B-27 (ohne B-12b, braucht G2/I2; B-25 ⏳), C-01, C-02, C-05 (vorgezogen). KN1 und KN1b in secure/Lauf_1130.txt.
- G2 (Mac-Test-App): N1 angemeldet und verifiziert, Hauptansicht. Treiber: `g2up` startet App + attach und setzt das Caddy-Zertifikat nur im App-Prozess (`trust-g2`), der Systemschlüsselbund bleibt unberührt.
- BLOCKIERT G2: Mac-Bildschirm gesperrt und Display schläft (CGSSessionScreenIsLocked=1). Die Mac-App rendert dann nicht (Tipps ohne Wirkung), screencapture schlägt fehl. Nutzer muss entsperren und Display wach halten.
- Offen zu prüfen auf G2: „Test geteilt 2“ fehlte nach C-02, Chat-Karte „Termin nicht verfügbar“.
- Nächste Schritte: C-03, C-04 (G2), C-06 (KN1 muss scheitern), C-07 (KN1b), C-08, dann D.
- Standard-Erinnerung steht seit B-20 auf 30 Minuten.

## Nachtrag 22:30: Lauf auf Anweisung des Nutzers GESTOPPT
- Hilfsprozesse beendet (flutter attach G1/G2, XCUITest-Helfer). Nicht angefasst: Simulator, beide Test-Apps (N1 auf G1 und G2 angemeldet), lokaler Synapse (fn-synapse, fn-synapse-tls), Worktree wt-l39.
- Nicht aufgeräumt (F-06 bis F-08 nicht ausgeführt): Konto fnt-1130-n1 und Familie „Testfamilie 1130“ bestehen auf dem lokalen Synapse weiter.
- Kein Testreport.md erstellt; Ergebnisse.tsv ist das Protokoll (47 Schritte).

## Nachtrag 22:50: aufgeräumt (Auftrag des Nutzers)
- Mac-Test-App beendet, Worktree wt-l39 entfernt, Container fn-synapse und fn-synapse-tls samt Netz und Daten entfernt (tool/synapse/down.sh). Die Konten des Laufs (fnt-1130-n1) existieren damit nicht mehr. Der Lauf ist nicht fortsetzbar; ein neuer Lauf braucht neue Builds und einen frischen Server.

## Nachtrag 05.12.2026: sechs Bilder nicht im Repository
- `A-10a-G1`, `A-10b-G1`, `A-10c-G1`, `A-10d-G1`, `C-05b-G1` und `C-05c-G1` zeigen einen Notfall-Schlüssel im Klartext. Sie bleiben nur lokal und werden nicht versioniert (CLAUDE.md: keine Notfall-Schlüssel im Repository). `Ergebnisse.tsv` nennt sie weiter als Beleg für A-10 und C-05.
- Die Schlüssel gehören zum Wegwerfkonto fnt-1130-n1 auf dem abgebauten lokalen Testserver.

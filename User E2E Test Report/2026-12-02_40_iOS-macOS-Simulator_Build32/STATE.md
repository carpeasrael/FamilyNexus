# STATE Lauf 40 (G1 = iPhone-18-Pro-Simulator, G2 = MacBook), Plan TP-FN-001 v1.61, Teilumfang, Stand main @ 6aefd06b

- Version 1.3.0+32, Fingerabdruck f5c0f65dbd5b88678146b03ac2edd15900f7dc81, Flutter 3.50.1.
- G1: iPhone 18 Pro, iOS 27.2, UDID E40307AE-65CB-48E2-A45F-38EA6E7870F1, `flutter build ios --simulator --debug` aus einer Kopie des Stands.
- G2: macOS 27.3, `flutter build macos --debug`, Bundle-ID de.inneso.familynexus.e2e (nur in der Kopie).
- Server: lokaler Docker-Synapse https://localhost:18448 (Abweichung vom Plan), frisch am 02.12.2026; Caddy-Root im Simulator eingetragen, auf dem Mac nur im Prozess der Test-App.
- Konten: fnt-1202-n1 (N1, G1), fnt-1202-i2 (I2, vorgesehen für G2). Passwörter und Notfall-Schlüssel nur in `secure/Lauf_1202.txt`.
- Bedienung über Treiber (Dart-VM-Service), siehe STATE.md von Lauf 39.

## Stand
- G1 fertig: V-01, V-02, V-04, A-01 bis A-12, Termin, Chat, Einkauf, Aufgaben, Menü, Einstellungen, Kontakte, Kassenbuch, Sichtprüfung #663. Befunde: #669 (A-11), #670 (A-05, nicht wiederholbar).
- G2 BLOCKIERT: Mac-Bildschirm gesperrt, App rendert nicht.
- Offen: G2 (Anmeldung, Geräteprüfung, Abgleich, breite Ansicht mit Navigationsleiste), Zusammenspiel zweier Nutzer, Testreport.md, Beleg docs/release-e2e/1.3.0+32.md.

## Nachtrag 10:25
- G2 nach Entsperren ausgeführt: C-01 bis C-06 (N1 als zweites Gerät, Abgleich Chat und Einkauf in beide Richtungen, Kalender breit).
- Befund #671 (❌ C-03, C-05): Altdaten des Kontos aus Lauf 39 auf G2 sichtbar. Einzelheiten in `secure/release-e2e/1.3.0+32-lauf40-altdaten.md`.
- Testreport.md geschrieben. macOS: nicht bestanden; iOS: bestanden mit Befunden. Kein Beleg `docs/release-e2e/1.3.0+32.md` geschrieben (Entscheidung des Herausgebers offen).
- Umgebung läuft weiter: Simulator-App (N1), Mac-Test-App (N1), Synapse fn-synapse/fn-synapse-tls, `flutter attach` für beide.

## Nachtrag: Lauf beendet und aufgeräumt
- Entscheidung des Herausgebers: erst #671 beheben, danach neuer Lauf auf dem neuen Stand. Lauf 40 bleibt als Beleg des Befunds bestehen; es gibt keinen Beleg `docs/release-e2e/1.3.0+32.md` aus diesem Lauf.
- Treiber (`flutter attach`), Mac-Test-App und Simulator-App beendet; Container fn-synapse und fn-synapse-tls samt Daten entfernt (`tool/synapse/down.sh`). Das Konto fnt-1202-n1 existiert damit nicht mehr.

## Nachtrag 05.12.2026: Bilder nachträglich gesichtet (#702, #670)
- Acht iOS-Bilder der Kontoanlage belegen ihren Schritt nicht (sechs nur Hintergrund, zwei Paare bytegleich); Einzelheiten im Testreport, Abschnitt „Nachtrag 05.12.2026“.
- `Ergebnisse.tsv` und Testreport geändert: A-04, A-06, A-08, A-09 von ✅ auf ⏳; R663-ExpansionTile von ✅ auf ⚠️; A-03, A-05, A-11 mit Hinweis. iOS: nicht belegt statt „bestanden mit Befunden“.
- Im Auftrag des Herausgebers nachgetragen. Die ursprünglichen Beobachtungen stehen unverändert in den Dateien, die Hinweise sind angehängt.

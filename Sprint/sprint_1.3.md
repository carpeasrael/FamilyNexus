# Sprintplan Release 1.3

Stand: **19.12.2026**, `main` @ `766cf3ef` (Version `1.3.0+34`). Milestone „Release v1.3“, **fällig am 09.04.2027** (gesetzt am 19.12.; vorher 31.12.2026). Vorige Fassung: 13.12.2026 @ `821ccdc7`. Umfang und Entscheidungen liegen beim Eigentümer; Aufwände und Termine sind Schätzungen.

## Ziel

**Entscheidung des Herausgebers vom 19.12.2026 (R7):** Alles, was dem Milestone „Release v1.3“ zugeordnet ist, kommt in Release 1.3 und wird ab heute geplant. Dazu hat der Herausgeber am 19.12. alle offenen Issues aus „Release v1.3.1“ und „Release v1.4“ sowie die Folge-Issues #734 bis #738 (bisher ohne Milestone) nach „Release v1.3“ verschoben. Damit sind R4 (nur S1 und C1 in 1.3.0) und F14 (Freeze 18.12.) überholt.

Release 1.3 liefert damit:
- Kontakte und Gruppen (#119) und das Kassenbuch (#311), beide auf `main` und eingeschaltet;
- den **Familienspeicher** S1 bis S5 (#715 bis #719, Sammel-Issue #120);
- **WhatsApp** Weg C, C0 bis C6 (#720 bis #726, Sammel-Issue #121);
- das Kryptografie-Inventar (#730) mit seinen Folge-Issues #731 bis #738;
- alle Fixes, Texte und Testkorrekturen aus Block A und D.

## Stand

- Milestone „Release v1.3“: **56 geschlossen, 52 offen** (am 13.12. waren es 27 offen; dazu kamen 25 Issues aus v1.3.1, v1.4 und ohne Milestone). „Release v1.3.1“ und „Release v1.4“ haben keine offenen Issues mehr.
- **`main` ist grün:** CI auf `766cf3ef` mit allen fünf Jobs (`build`, `android`, `linux`, `windows`, `apple`), dazu `quality-gate`.
- **Seit dem 13.12. gemergt:** #715 PR 1 von 2 (PR #751, 14.12.): Speicherformat FNX1, `StorageCrypto` mit `webcrypto` 0.6.4 (R6). Seit dem 14.12. gab es weder Commit noch PR. Der Freeze am 18.12. ist verfehlt.
- **#563 ist blockiert** (13.12.): STD-SEC-09 für `cryptography` 2.9.0 ist negativ. Das Paket wird nicht gepflegt, und Argon2id hat einen offenen Absturzfehler mit den Parametern der Lösung (dint-dev/cryptography#177). Am 19.12. hat der Herausgeber neu entschieden (E13, Weg B): AES-256-GCM über `webcrypto`, Argon2id über `hashlib`. Passphrase-Vorschlag ja, Mindestlänge 14 Zeichen. Die Lösung geht zurück zu Schritt 2, vorher kommen STD-SEC-09 für `hashlib`, die Testvektoren aus RFC 9106 und eine Messung (Kommentar in #563).
- **Orchestrator:** Der Run zu #701 Stufe 1 (`20261213-061106-701-…`) steht seit dem 13.12. in Phase `req`. Er wird nicht fortgesetzt, Stufe 1 bekommt einen neuen Run (E14, Kommentar in #701). Ab jetzt laufen zwei Spuren parallel (E15).
- **Ohne Lösungsvorschlag** sind noch: S3 bis S5 (#717 bis #719), C2 bis C6 (#722 bis #726; blockiert durch C0 #720), #714 und die Folge-Issues #731 bis #738. Ihre Aufwände sind grob geschätzt.
- **Projekt „FamilyNexus 1.3“:** Alle 52 offenen Issues haben seit dem 19.12. ein Start- und ein Zieldatum (Felder „Start date“, „Target date“) nach der Tabelle unten. #701 und #715 stehen auf „In progress“, alle anderen auf „Todo“.
- **Release-Stand:** Tag `v1.3.0` → `b9a33aa6` (`1.3.0+33`), Pre-Release vom 07.12. nur mit Android; APK/AAB seit 08.12. aus `b6e1d1ba` (`1.3.0+34`); iOS und macOS `1.3.0 (34)` am 10.12. an Transporter übergeben. Nach R1 werden Tag und Pre-Release beim endgültigen Release neu gesetzt (#636).
- **Release-Review** `1.3.0+34`: 0 Observations; für den Endstand erneut nötig. **E2E-Belege** für 1.3.x: keine.

## Planungsgrundlage

- **Zwei Orchestrator-Spuren (A, B)** laufen parallel in getrennten Worktrees (je ein Run). Die Spalte „H“ steht für Arbeit des Herausgebers (Entscheidungen, Testkonto, Geräte).
- **Aufwand** je Issue in Arbeitstagen, einschließlich Lösungsprüfung, Quality-Gate, Test und PR. Gemessen sind bisher etwa 0,5 bis 1 Tag für kleine Fixes (#709, #744) und ein Tag für #715 PR 1 (Stufe high). Für Issues ohne Lösung ist der Aufwand geschätzt: S3 bis S5 je 7, C2 10, C3 8, C4 6, C5 4, C6 5 Tage.
- **Reihenfolge:** zuerst die kritischen Ketten, also Familienspeicher S1 → S5 (29 Tage) und WhatsApp C1 → C6 (32 Tage ab C0). Davor kommen die release-relevanten Fixes (Texte zu Kontakten, #681, #702, #701/#710, #576, #664). Die übrige Arbeit füllt die Lücken.
- **Keine Arbeit:** am 24.–26.12.2026, am 31.12.2026 und 01.01.2027 sowie an Ostern (26. und 29.03.2027).
- **Annahme:** Die Runs laufen ohne Pausen. Zwischen dem 14. und dem 19.12. lief keiner; jede Woche Pause verschiebt alles um eine Woche.

## Zeitplan

| Spätestens | Meilenstein |
|---|---|
| 19.12.2026 | Entscheidungen E13 (Bibliothek #563), E14 (Run #701), E15 (Spuren): **erledigt** |
| 30.12.2026 | Texte zu Kontakten (#686 → #685 → #727 → #728 → #729), #681, #702, #715 PR 2 gemergt |
| 05.01.2027 | #701 und #710 gemergt; `tool/e2e.sh` stabil |
| 08.01.2027 | Produktentscheidung Push für #273 (E16) |
| 13.01.2027 | C0 (#720) mit Testkonto durch den Herausgeber; Voraussetzung für C2 |
| 11.02.2027 | Familienspeicher S5 (#719) gemergt, #120 schließt |
| 03.03.2027 | WhatsApp C6 (#726) gemergt, #121 schließt |
| **16.03.2027** | **Code-Freeze**, alle PRs gemergt, `main` grün |
| 18.03.2027 | Release-Review für den Endstand, Release-Test 1.3 beginnt |
| 22.03.2027 | E2E Android, Web, Linux |
| 25.03.2027 | E2E iOS, macOS, Windows; Belege #507, #576 und Plattform-Pflichtschritte |
| 30.03.2027 | Build aller Plattformen aus einem Commit, Build-Nummer erhöhen, Tag `v1.3.0` neu (R1), Freigabe |
| 09.04.2027 | Fälligkeit des Milestones; Puffer |

## Plan je Issue

Spur A/B: Orchestrator-Spur, H: Herausgeber, „-“: Sammel-Issue. Die Daten sind in TT.MM.JJ angegeben.

| Issue | Thema | Spur | Start | Ziel | Hinweis |
|---|---|---|---|---|---|
| #686 | Konto-Kachel und Datenübersicht beschriften die volle Ben… | B | 21.12.26 | 21.12.26 |  |
| #685 | Datenschutztexte: Meldedialog, „nie gespeichert“ in READM… | B | 21.12.26 | 22.12.26 |  |
| #715 | Familienspeicher S1: Domäne, Verschlüsselung | A | 21.12.26 | 22.12.26 | PR 2 von 2 |
| #120 | Integration NexCloud Speicher | - | 21.12.26 | 11.02.27 | Sammel-Issue, schließt nach S5 |
| #727 | Datenschutztext Kontakte: „speichert … Anzeigenamen“ stim… | B | 22.12.26 | 22.12.26 |  |
| #728 | Datenschutztext Kontakte: Lesebestätigungen, Gruppenverla… | A | 23.12.26 | 23.12.26 |  |
| #681 | Kassenbuch: Summen in SQL, Index für die Warteschlange, E… | B | 23.12.26 | 28.12.26 | Migration v11 |
| #729 | Gruppeneinladung annehmen: Hinweis sagt „ab dem Beitritt“… | A | 28.12.26 | 28.12.26 |  |
| #701 | Test: E2E-Zeitüberschreitungen in gateway_security | A | 28.12.26 | 05.01.27 | Stufe 1 und 2, dazwischen #710 |
| #702 | Release-Gate: E2E-Beleg prüft den Inhalt der Screenshots… | B | 29.12.26 | 30.12.26 |  |
| #710 | Raum anlegen und beitreten: Aufruf hängt 30 s, wenn der S… | A | 29.12.26 | 04.01.27 |  |
| #670 | Einrichtung: einmalige Fehlerseite | H | 30.12.26 | 30.12.26 | Beleg am iPhone-Simulator |
| #576 | [Review/Sicherheit] App-Sperre entsperrt ohne Abfrage, so… | B | 30.12.26 | 04.01.27 |  |
| #664 | Flatpak: Flutter-Archiv auf 3.50.1 heben, pub get mit --e… | B | 04.01.27 | 04.01.27 |  |
| #721 | WhatsApp Weg C, C1: Trennung | B | 05.01.27 | 07.01.27 | WhatsApp C1 |
| #716 | Familienspeicher S2: Einrichtung, gemeinsamer Bereich, An… | A | 05.01.27 | 13.01.27 | S2 |
| #121 | WhatsApp-Kontakte in FamilyNexus | - | 05.01.27 | 03.03.27 | Sammel-Issue, schließt nach C6 |
| #675 | Kontakte: Kennungen im Familienraum, die nicht beigetrete… | B | 08.01.27 | 11.01.27 |  |
| #720 | WhatsApp Weg C, C0: Vorprüfung mit Testkonto | H | 11.01.27 | 13.01.27 | Herausgeber mit Testkonto |
| #703 | Kontakte: Nicht beigetretene Kennungen im Familienraum in… | B | 12.01.27 | 14.01.27 |  |
| #717 | Familienspeicher S3: private Bereiche, Regel unter 14 | A | 13.01.27 | 22.01.27 | S3 |
| #734 | Pickle-Schlüssel des Matrix-SDK ist die Matrix-ID | H | 15.01.27 | 15.01.27 | extern, Issue bleibt ggf. offen |
| #722 | WhatsApp Weg C, C2: Go-Kern, Ablage, Kopplung | B | 15.01.27 | 28.01.27 | WhatsApp C2 |
| #718 | Familienspeicher S4: Mitgliederwechsel, Rotation, Wiederh… | A | 22.01.27 | 02.02.27 | S4 |
| #723 | WhatsApp Weg C, C3: Chat | B | 29.01.27 | 09.02.27 | C3 |
| #719 | Familienspeicher S5: Chat-Anhänge, Chunked Upload, E2E ge… | A | 02.02.27 | 11.02.27 | S5 |
| #724 | WhatsApp Weg C, C4: Kontakte, Gruppen | B | 10.02.27 | 17.02.27 | C4 |
| #725 | WhatsApp Weg C, C5: Status | A | 11.02.27 | 17.02.27 | C5 |
| #273 | Android: Keine Meldungen im Hintergrund – Netz nach 5 s g… | A | 17.02.27 | 24.02.27 | nur nach Produktentscheidung (E16) |
| #626 | Chat / picture upload | B | 18.02.27 | 19.02.27 |  |
| #563 | Backups and Exports | B | 22.02.27 | 26.02.27 | neue Lösung mit `webcrypto` und `hashlib` (E13), dann Umsetzung |
| #726 | WhatsApp Weg C, C6: Abschluss, Pen-Test, Freigabe | A | 24.02.27 | 03.03.27 | C6, Pen-Test (extern?) |
| #604 | Kalender Ferien  und Urlaub | B | 01.03.27 | 04.03.27 | Migration v12 |
| #730 | Verschlüsslung | A | 03.03.27 | 05.03.27 | schließt erst mit #731 |
| #704 | Avatar- und Bon-Foto: Pixelgrenze 12 000 000 liegt unter… | B | 05.03.27 | 05.03.27 |  |
| #711 | Identitäts-Pins bei inaktiver lokaler Ablage: Kontodaten… | A | 05.03.27 | 10.03.27 |  |
| #705 | Chat: Vorschaubild eines angehängten Fotos übernimmt EXIF | B | 08.03.27 | 08.03.27 |  |
| #688 | Test: avatar_photo_sync_test.dart scheitert unter hoher Last | B | 09.03.27 | 09.03.27 |  |
| #736 | Kandidat: Android-Schlüsselspeicher AES-128-GCM mit RSA-OAEP | B | 10.03.27 | 10.03.27 |  |
| #738 | Kandidat: macOS, Wechsel vom klassischen auf den Data-Pro… | A | 10.03.27 | 11.03.27 |  |
| #737 | Kandidat: Linux ohne Flatpak, Secret-Service-Sitzung von… | B | 11.03.27 | 11.03.27 |  |
| #733 | TLS: angebotene Gruppen von dart:io messen | A | 11.03.27 | 12.03.27 |  |
| #714 | Chat: WebP mit EXIF-Ausrichtung 5 bis 8 bekommt kein Vors… | B | 12.03.27 | 12.03.27 |  |
| #732 | Schlüssel-Backup: MSC3270 | A | 12.03.27 | 12.03.27 | bleibt ggf. offen (Beobachtung) |
| #682 | Test: read_receipts_e2e_test.dart liest A's Nachrichtenli… | B | 15.03.27 | 15.03.27 |  |
| #684 | Exportunterlagen: Aussage ‚One exception‘ zur Avatar-Wahl… | A | 15.03.27 | 15.03.27 |  |
| #694 | Test: book_gateway_sync_test.dart, Gruppe „Nachprüfung na… | B | 15.03.27 | 15.03.27 |  |
| #735 | Windows: SQLCipher aus vcpkg in release.yml auf eine fest… | A | 15.03.27 | 15.03.27 | `release.yml`: nur Herausgeber |
| #700 | Test: Sync-Klassen mit Entprell-Timer starten in Tests ei… | A | 16.03.27 | 16.03.27 |  |
| #731 | Post-Quanten-Fahrplan Matrix-E2E: Spezifikation, MSCs und… | B | 16.03.27 | 16.03.27 | bleibt offen bis Standard (FI-1) |
| #636 | Release 1.3.0: Sammel-Issue – ein Stand für alle Kanäle,… | H | 17.03.27 | 30.03.27 | Release-Phase, Herausgeber |
| #507 | Einführungstour erscheint nach erneuter Anmeldung desselb… | H | 23.03.27 | 25.03.27 | Gerätebeleg RT3-H-06 |

**Ketten, die nicht getauscht werden dürfen:**
- `#686 → #685 → #727 → #728 → #729`: l10n-Kette mit denselben ARB- und Testdateien. Nach jedem Stapeln `flutter gen-l10n` ausführen; Planversion und P-Nummer zuletzt vergeben.
- `#701 Stufe 1 → #710 → #701 Stufe 2`. Danach ergänzt der Herausgeber `tool/e2e.sh` um `test/data/room_ready_test.dart`.
- `#675 → #703 → #711`: gestapelt. `f4account` nachziehen, falls #703 vor #728 gemergt wird.
- `#715 → #716 → #717 → #718 → #719` (S1 bis S5).
- `#720 (C0) → #722 (C2) → #723 (C3) → #724, #725 → #726`. #721 (C1) hängt nicht an C0.
- `#681 (Migration v11) → #604 (Migration v12)`; `#626 → #704 → #705` (legt `photo_metadata.dart` an); `#688 → #700`; `#701 → #682`; `#702 → #670` (der Beleg von #670 braucht die Prüfung der Screenshots).

**Was ein Merge allein nicht schließt:**
- #731 und #732 sind Beobachtungsaufträge. Sie bleiben laut Issue offen, bis der Matrix-Standard hybride bzw. symmetrische Verfahren liefert. #730 schließt erst mit #731.
- #734 braucht die Antwort von Upstream.
- #273 braucht eine Produktentscheidung zu Push (E16).
- #507 und #670 brauchen einen Beleg am Gerät bzw. am Simulator.
- #636 ist die Auslieferung selbst.

Was bis zum Freeze daran nicht schließbar ist, behält einen Stand-Kommentar und wird mit Grund in den nächsten Milestone verschoben (E17).

## Voraussetzungen

| Nr. | Voraussetzung | Stand |
|---|---|---|
| V1 | Entscheidungen E16 und E17 | offen (E13 bis E15 entschieden am 19.12.) |
| V2 | `main` als Basis aller Branches, CI grün | **erfüllt:** CI auf `766cf3ef` grün |
| V3 | Android-Werkzeuge auf dem Mac (JDK 17, Android SDK, Emulator, Rust) | nicht geprüft; bis zum Freeze |
| V4 | Docker Desktop läuft (`tool/e2e.sh`) | **erfüllt 12.12.:** `tool/e2e.sh` auf `4c9678b6` grün (`+126`) |
| V5 | Testpersonen und Geräte für iPhone, Mac, Windows, Linux | nicht geprüft; Termine für den 19.–25.03.2027 festlegen |
| V6 | Arbeitsbaum vollständig lokal (iCloud lagert Dateien unter `Documents/` aus) | nicht geprüft; für zwei Spuren zwei Worktrees außerhalb von `Documents/` |
| V7 | WhatsApp-Testkonto und Telefon für C0 (#720) bis C6 (#726) | beim Herausgeber, nicht geprüft |
| V8 | Nextcloud-Testinstanz für S5 (#719, E2E gegen Nextcloud) | nicht geprüft |

## Entscheidungen

| Nr. | Frage | Stand 19.12. |
|---|---|---|
| E1 | Große Funktionen in 1.3 | **entschieden 11.12.:** Kontakte (#119) und Kassenbuch (#311) werden ausgeliefert |
| E2 | #273 | 05.12.: (a) bleibt; (b)/(c) jetzt in v1.3, siehe E16 |
| E3, E8 | #576, #563 | Lösungen geprüft; #563 zurück zu Schritt 2 (E13) |
| E4 | #528 | geschlossen „not planned“ (05.12.) |
| E5, E6, E7, E9 | #268, #431, #434, Workflows | erledigt |
| R1 | Tag und Version | **entschieden 11.12.:** `v1.3.0` wird beim endgültigen Release auf den Endstand neu gesetzt (nur Herausgeber) |
| R2 | Ablage von Store-Texten, Release Notes, Datenschutzerklärung | **entschieden 11.12.:** nur lokal beim Herausgeber; nach außen gilt die Website |
| R3 | macOS-Auslieferung | **entschieden 11.12.:** nur Mac App Store, kein DMG |
| R4 | #120 und #121 nur mit S1 und C1 in 1.3.0 | **überholt am 19.12.** durch R7 |
| F14 | Code-Freeze 18.12. | **überholt:** verfehlt; neuer Freeze am 16.03.2027 |
| R5 | #681 | **entschieden 11.12.:** in 1.3.0, Migration v11, kein Downgrade auf Builds vor 1.3.0 |
| R6 | Bibliothek für #715 | **entschieden 13.12.:** `webcrypto` 0.6.4 |
| R7 | Umfang 1.3 | **entschieden 19.12.:** alles im Milestone „Release v1.3“; Release-Ende anpassbar; Fälligkeit 09.04.2027 |
| E13 | Bibliothek für Argon2id und AES-GCM in #563 | **entschieden 19.12.:** Weg B, AES-256-GCM über `webcrypto`, Argon2id über `hashlib` (BSD-3-Clause). Alle Komponenten Open Source; rein symmetrisch, also kein Ansatzpunkt für Shor; STD-SEC-05 eingehalten. Verworfen: PBKDF2 nur über `webcrypto`, libsodium, `pointycastle`, `cryptography_plus`. Ebenfalls am 19.12. entschieden: Die App schlägt eine Passphrase vor, die Mindestlänge steigt auf 14 Zeichen (Kommentar in #563) |
| E14 | Run zu #701 Stufe 1 (seit 13.12. in `req`) | **entschieden 19.12.:** neu anlegen |
| E15 | Zwei Orchestrator-Spuren parallel | **entschieden 19.12.:** ja, in getrennten Worktrees außerhalb von `Documents/` (V6) |
| E16 | #273: Push (UnifiedPush, Drittinfrastruktur) oder kurzer Vordergrunddienst | **offen**, bis 08.01.2027 |
| E17 | Umgang mit Issues, die bis zum Freeze nicht schließbar sind (#731, #732, #734, ggf. #730, #273) | **offen:** Vorschlag: Stand-Kommentar, dann in den nächsten Milestone |

## Release-Gate (E-75, E-103)

Ohne passenden Release-Review und bestandenen E2E-Beleg je gebauter Plattform auf genau dem Release-Stand bricht `release.yml` ab. `skip_review` und `skip_e2e` sind nur für den Neubau alter Stände gedacht und für das endgültige Release nicht zu verwenden. Jede Codeänderung nach dem Freeze verlangt beides neu.

## Risiken

| Risiko | Folge | Gegenmaßnahme |
|---|---|---|
| Rund 115 Arbeitstage Umsetzung in zwei Spuren bis zum 16.03.; Pausen wie vom 14. bis 19.12. | Freeze verschiebt sich je Pause um deren Dauer | Runs ohne Pause; jede Woche den Stand gegen die Zieldaten im Projekt prüfen |
| Aufwände für S3 bis S5 und C2 bis C6 ohne Lösungsvorschlag geschätzt | Ketten dauern länger, das Release-Ende rückt | nach jeder Lösungsprüfung Aufwand und Zieldatum im Projekt nachziehen |
| C0 (#720) fällt negativ aus oder kommt später als am 13.01. | C2 bis C6 und #121 stehen | C0 früh; bei negativem Ergebnis entscheidet der Herausgeber über Weg C |
| C6 mit Pen-Test (#726) braucht ggf. externe Prüfer | Termin nicht in der Hand der Agenten | Prüfer bis Februar festlegen |
| Zwei Spuren ändern dieselben Dateien (`docs/ENTSCHEIDUNGEN.md`, Testplan, ARB-Dateien, `sdk_matrix_gateway.dart`) | Merge-Konflikte | Ketten in einer Spur halten; wer zuletzt merged, zieht nach |
| Kein Release seit 1.3.0+34 bis Ende März | Nutzer bleiben drei Monate auf dem Teststand | bewusst entschieden (R7); bei Bedarf Zwischen-Build aus einem stabilen Stand mit eigenem Review und E2E |
| Neues Tag `v1.3.0` auf anderem Stand als die Builds 33 und 34 | Stores verlangen eine höhere Build-Nummer | Build-Nummer beim Endstand erhöhen (Herausgeber) |
| Geräte und Testpersonen fehlen vom 19. bis 25.03. | Release-Gate nicht erfüllbar | V5 bis Anfang März |
| Code nach dem Freeze ändert den Fingerabdruck | Review und E2E-Belege ungültig | Merge-Stopp ab Freeze, nur Fixes für belegte Fehler |
| Check `verify` rot bei Commits außerhalb des Orchestrators | PRs nicht regulär mergebar | Umsetzung über den Orchestrator |

## Abnahme

- [ ] Jedes Issue im Milestone ist umgesetzt (Regressionstest rot ohne, grün mit Fix, getrennter Test, PR mit `Closes`) oder trägt einen Stand-Kommentar mit Grund und ist nach E17 verschoben.
- [ ] #120 (S1 bis S5) und #121 (C0 bis C6) sind vollständig; `StorageFlags` und die WhatsApp-Freischaltung stehen so, wie der Herausgeber es für die Auslieferung entscheidet.
- [ ] `flutter analyze` (0 Fehler, 0 Warnungen), `flutter test` und `tool/e2e.sh` sind grün; nicht ausgeführte Plattformen sind benannt.
- [ ] Release-Review und E2E-Beleg passen zum Endstand (`tool/check_release_review.sh`, `tool/check_release_e2e.sh <plattform>`).
- [ ] Ein Commit für alle Plattformen und Kanäle, Tag `v1.3.0` neu gesetzt (R1).
- [ ] Texte in de und en; Datenschutzerklärung und Release Notes lokal beim Herausgeber (R2) und auf der Website, einschließlich Familienspeicher und WhatsApp; `docs/ENTSCHEIDUNGEN.md` und Testplan nachgezogen.
- [ ] Release Notes nennen Änderungen mit Auswirkung auf bestehende Nutzer (Kontakte, Kassenbuch, Migration v11 und v12 ohne Downgrade, Familienspeicher, WhatsApp, „alle Geräte aktualisieren“).

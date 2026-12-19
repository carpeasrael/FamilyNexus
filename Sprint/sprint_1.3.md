# Sprintplan Release 1.3

Stand: **19.12.2026**, `main` @ `766cf3ef` (Version `1.3.0+34`). Milestone „Release v1.3“, auf gh noch fällig am 31.12.2026; **vorgeschlagen ist der 22.01.2027** (E11). Vorige Fassung: 13.12.2026 @ `821ccdc7`. Dieser Plan ist ein **Vorschlag**: Umfang und Entscheidungen liegen beim Eigentümer.

## Ziel

Release 1.3 schließt die offenen Punkte aus 1.2.2 und 1.2.3 ab und liefert Termine durch Moderatoren, eigene Avatar-Fotos, **Kontakte und Gruppen** (#119) und das **Kassenbuch** (#311). Beide sind umgesetzt und eingeschaltet (`lib/domain/contacts.dart:10`, `lib/domain/cash_book.dart:8`: `enabled = true`) und werden ausgeliefert (E1, 11.12.). Vom **Familienspeicher** (#120) kommt nur die Phase S1 (#715), ausgeliefert hinter `StorageFlags.enabled = false`. Von **WhatsApp** (#121) kommt nur die Phase C1 (#721), die Trennung ohne WhatsApp-Code und ohne Verhaltensänderung. Alle weiteren Phasen kommen in 1.3.1 oder 1.4.

## Stand

- **Der Code-Freeze am 18.12. ist verfehlt.** Seit dem 13.12. ist genau eine Umsetzung gemergt: #715 PR 1 von 2 (PR #751, 14.12.). Seit dem 14.12. gibt es weder Commit noch PR. Die Termine ab dem 21.12. sind damit nicht zu halten. Dieser Plan schlägt neue Termine und einen Kernumfang vor (E11, E12).
- Milestone „Release v1.3“: **56 geschlossen, 27 offen**, unverändert seit dem 13.12. (#715 bleibt offen bis PR 2). Milestone „Release v1.3.1“: #704, #705, #716 offen, #639 geschlossen. Milestone „Release v1.4“: 17 offen.
- **`main` ist grün:** CI auf `766cf3ef` mit allen fünf Jobs (`build`, `android`, `linux`, `windows`, `apple`), dazu `quality-gate`.
- **#715 PR 1 von 2** ist gemergt (PR #751): Speicherformat FNX1 und `StorageCrypto` mit `webcrypto` 0.6.4 (Entscheidung des Herausgebers vom 13.12., statt `cryptography`). Die Suite hat 5281 bestandene Tests (vorher 5001), `flutter analyze` ist ohne Befund. Es fehlt PR 2. Laut Issue stand vor dem Merge die Bestätigung von zwei Abweichungen aus (STD-CODE-06, STD-CODE-04).
- **#563 ist blockiert** (Kommentar vom 13.12.): Der Nachweis STD-SEC-09 für `cryptography` 2.9.0 ist negativ. Das Paket wird nicht gepflegt, und es gibt einen offenen Fehler in Argon2id mit genau den Parametern der Lösung (dint-dev/cryptography#177). Der Herausgeber entscheidet die Bibliothek neu (E13), danach geht die Lösung zurück zu Schritt 2.
- **Orchestrator:** Der Run zu #701 Stufe 1 (`20261213-061106-701-…`, Stufe medium) steht seit dem 13.12. in Phase `req`. Die Anforderungen sind nicht freigegeben, es gibt keinen Commit. Fortsetzen oder neu anlegen entscheidet der Eigentümer (E14).
- **Release-Stand ist gemischt:** Tag `v1.3.0` → `b9a33aa6` (`1.3.0+33`), Pre-Release vom 07.12. nur mit Android; APK/AAB am Release seit 08.12. aus `b6e1d1ba` (`1.3.0+34`); iOS und macOS `1.3.0 (34)` am 10.12. an Transporter übergeben (TestFlight-Testbuild, ohne E2E-Beleg). Nach R1 werden Tag und Pre-Release beim endgültigen Release neu gesetzt (#636).
- **Release-Review** `1.3.0+34`: 0 Observations, Bericht auf `main` (PR #712 gemergt). Für den Endstand nach dem Freeze erneut nötig.
- **E2E-Belege:** für 1.3.x keine (`docs/release-e2e/` enthält nur 1.2.3).
- **Offene PRs:** keine (vor diesem Plan-PR). Fast alle offenen Issues haben eine geprüfte Lösung im Issue, aber für 23 Umsetzungen gibt es weder Commit noch PR. Die Status-Spalte im Projekt „FamilyNexus 1.3“ ist nicht gepflegt (41 Todo, 4 Done; geschlossene Issues wie #744 stehen nicht auf Done).
- Die Umsetzung läuft über `claude --agent qg-orchestrator`; normale Sitzungen dürfen keinen Code committen (Quality-Gate-Hook). Reihenfolge und Aufträge: Kommentare in den Issues, Auftragstexte in `docs/qg-auftraege-block-a.md` und `docs/qg-auftraege-release-1.3.md`.

## Umfang

Vorschlag (E12): **Kern** wird bis zum neuen Freeze umgesetzt; **optional** nur, wenn der Kern vor dem 04.01. steht; **nach 1.3.1** wandert mit Grund im Issue.

### Block A: Reste aus 1.2.2 und 1.2.3

| Issue | Thema | Stand 19.12. | Vorschlag |
|---|---|---|---|
| #576 | App-Sperre unter Windows (Review-Fund) | Lösung geprüft (04.12.), nicht begonnen | Kern; Windows-Gerätebeleg im Release-Test |
| #563 | Backups und Exporte verschlüsseln | **blockiert:** STD-SEC-09 negativ (13.12.), Bibliothek offen (E13) | nach 1.3.1, außer E13 fällt bis 22.12. und die neue Lösung ist bis 30.12. geprüft |
| #507 | Einführungstour nach erneuter Anmeldung | Regressionstest auf `main` grün, Ursache nicht belegt | Gerätebeleg RT3-H-06 im Release-Test, danach Entscheidung „gewollt oder Fehler“ |

### Block B: Entwicklung in 1.3

| Issue | Thema | Stand 19.12. |
|---|---|---|
| #431, #434, #568, #569 | Moderatoren, Avatar-Foto, CI, Hilfsskripte | geschlossen |
| #273 | Android: Meldungen im Hintergrund | Variante (a) auf `main`; (b)/(c) in **Release v1.4** |

### Block C: große Funktionen

| Issue | Thema | Stand 19.12. | Umfang in 1.3.0 |
|---|---|---|---|
| #119 | Kontakte und Gruppen | umgesetzt, eingeschaltet; Folge-Issues #675, #703, #711, #727, #728, #729 | ausliefern (E1) |
| #311 | Kassenbuch | umgesetzt, eingeschaltet; #681 (Summen in SQL, Migration v11) ausdrücklich für 1.3.0 | ausliefern (E1) |
| #120 | Familienspeicher (Nextcloud) | Sammel-Issue in v1.4; **#715 PR 1 gemergt (14.12.)**, PR 2 offen | **nur S1 (#715)** hinter `StorageFlags.enabled = false`; S2 (#716) in v1.3.1 (F14), S3 bis S5 (#717 bis #719) in v1.4 |
| #121 | WhatsApp, Weg C | Sammel-Issue in v1.4; rechtliche Freigabe G0 laut Herausgeber erteilt (11.12.) | **nur C1 (#721)**, ohne WhatsApp-Code; C0 (#720, nur Herausgeber und Testperson) und C2 bis C6 (#722 bis #726) in v1.4 |

### Block D: Issues aus Reviews, Testläufen und Analysen

Alle mit geprüfter Lösung im Issue (zwei unabhängige Prüfer, `OK`), Umsetzung über `claude --agent qg-orchestrator`. Reihenfolge:

| Nr. | Issues | Thema | Vorschlag | Hinweis |
|---|---|---|---|---|
| D1 | #709 | 70 rote Tests nach dem Löschen von `store/` | erledigt | gemergt am 12.12. (PR #747) |
| D1a | #744 | Gateway nach `dispose` benutzt | erledigt | gemergt am 13.12. (PR #748) |
| D2 | #701 (Stufe 1, `Refs`), #710 | E2E-Zeitüberschreitungen, Hängen beim Raumbeitritt | Kern | #701 Stufe 1 hängt seit 13.12. in `req` (E14); #710 nicht begonnen; Stufe 2 von #701 erst nach dem Merge von #710. Danach `tool/e2e.sh` um `test/data/room_ready_test.dart` ergänzen (nur Herausgeber) |
| D3 | #675 → #703 → #711 | Kontakte: Kennungen im Familienraum, Identitäts-Pins | optional | gestapelt, genau in dieser Reihenfolge |
| D3a | #686 → #685 → #727 → #728 → #729 | Beschriftung der Benutzer-ID, Datenschutz- und Hinweistexte zu Kontakten und Gruppen | Kern (Texte zu ausgelieferten Funktionen, E1) | **l10n-Kette**, genau in dieser Reihenfolge (gleiche ARB-Dateien und Testdateien), gemergt oder gestapelt; nach jedem Stapeln `flutter gen-l10n`, Planversion und P-Nummer zuletzt vergeben. Den Satz `f4account` nachziehen, falls #703 vor #728 gemergt wird |
| D4 | #694, #688, #700, #682 | Tests, die unter Last scheitern | nach 1.3.1 | Zeitnot-Klausel greift |
| D5 | #626 | Foto senden im Chat | nach 1.3.1 | zusammen mit #704/#705 (legt `photo_metadata.dart` an) |
| D6 | #681 | Kassenbuch-Leistung, Migration v11 | Kern (R5) | – |
| D6 | #664 | Flatpak auf Flutter 3.50.1 | Kern (sonst kein Linux-Flatpak aus dem Endstand) | – |
| D6 | #684, #604 | Exportunterlagen, Kalender Ferien | nach 1.3.1 | #604 nimmt Migration v12 (drei PRs) |
| D7 | #702 | Release-Gate prüft Screenshots | Kern (vor den E2E-Läufen) | README-Text trägt der Herausgeber selbst ein (geschützter Pfad) |
| D8 | #715 (PR 2), #721 | Familienspeicher S1, WhatsApp C1 | Kern | #715 PR 1 gemergt (PR #751); Überschneidung mit #563 entfällt, weil #715 `webcrypto` statt `cryptography` nutzt |
| – | #730 | Verschlüsselung | v1.4 | Folge-Issues #731 bis #733 in v1.4, #734 bis #738 ohne Milestone |
| – | #704, #705, #716 | Pixelgrenze/HEIC, EXIF im Vorschaubild, Familienspeicher S2 | v1.3.1 | – |

**Kern, offen am 19.12.:** 12 Issues: #701, #710, #686, #685, #727, #728, #729, #681, #664, #702, #576, #721, dazu PR 2 von #715. **Optional:** D3 (3 Issues). **Nach 1.3.1 (Vorschlag):** #563, #694, #688, #700, #682, #626, #684, #604.

Nicht umsetzbar ohne weiteren Schritt: **#670** (Fehlerseite in der Einrichtung, Ursache nicht belegt; Beleg von Hand am iPhone-Simulator), **#507** (Gerätebeleg), **#636** (Auslieferung durch den Herausgeber).

## Voraussetzungen

| Nr. | Voraussetzung | Stand |
|---|---|---|
| V1 | Entscheidungen bis zum Freeze | offen: E11 bis E14 (siehe unten) |
| V2 | `main` als Basis aller Branches, CI grün | **erfüllt:** CI auf `766cf3ef` grün |
| V3 | Android-Werkzeuge auf dem Mac (JDK 17, Android SDK, Emulator, Rust) | nicht geprüft; bis 08.01. |
| V4 | Docker Desktop läuft (`tool/e2e.sh`) | **erfüllt 12.12.:** `tool/e2e.sh` auf `4c9678b6` grün (`+126`), vermerkt in #701 |
| V5 | Testpersonen und Geräte für iPhone, Mac, Windows, Linux | nicht geprüft; Termine für 14. bis 19.01. bis 08.01. festlegen |
| V6 | Arbeitsbaum vollständig lokal (iCloud lagert Dateien unter `Documents/` aus, Lesen hängt) | nicht geprüft |

## Entscheidungen

| Nr. | Frage | Stand 19.12. |
|---|---|---|
| E1 | Große Funktionen in 1.3 | **entschieden 11.12.:** Kontakte (#119) und Kassenbuch (#311) werden ausgeliefert; Datenschutz, Datenübersicht und Store-Angaben ziehen nach |
| E2 | #273 | entschieden 05.12.: (a) bleibt, (b)/(c) nach v1.4 |
| E3, E8 | #576, #563 | Lösungen geprüft; #563 nach dem negativen STD-SEC-09 zurück zu Schritt 2 (siehe E13) |
| E4 | #528 | geschlossen „not planned“ (05.12.) |
| E5, E6, E7, E9 | #268, #431, #434, Workflows | erledigt |
| E10 | Version und Build | überholt, ersetzt durch R1 |
| R1 | Tag und Version des endgültigen Releases | **entschieden 11.12.:** `v1.3.0` wird beim endgültigen Release auf den Endstand neu gesetzt, Tag und Pre-Release „Build 33“ neu angelegt (Release-Schritt nur durch den Herausgeber) |
| R2 | Ablage von Store-Texten, Release Notes, Datenschutzerklärung | **entschieden 11.12.:** nur lokal beim Herausgeber; nach außen gilt die Erklärung auf der Website |
| R3 | macOS-Auslieferung | **entschieden 11.12.:** nur Mac App Store, kein DMG; die Website zeigt den App-Store-Link |
| R4 | #120 und #121 | **entschieden 11.12. und 12.12.:** in 1.3.0 nur S1 (#715) und C1 (#721), S2 (#716) in v1.3.1, C0 (#720) in v1.4 |
| F14 | Code-Freeze | entschieden 11.12. für den 18.12.; **verfehlt**, neuer Termin in E11 |
| R5 | #681 | **entschieden 11.12.:** in 1.3.0, mit Migration v11; kein Downgrade auf Builds vor 1.3.0 |
| R6 | Bibliothek für #715 | **entschieden 13.12.:** `webcrypto` 0.6.4 statt `cryptography` |
| E11 | Neue Termine | **offen, Vorschlag:** Freeze 08.01.2027, Build und Freigabe 20.01.2027, Fälligkeit des Milestones 22.01.2027 (Zeitplan unten). Die Fälligkeit auf gh ändert der Eigentümer |
| E12 | Kernumfang | **offen, Vorschlag:** Kern laut Block D, D3 optional, D4, D5, #684, #604 und #563 nach 1.3.1 |
| E13 | Bibliothek für Argon2id und AES-GCM in #563 | **offen:** denkbar (nicht geprüft) sind AES-GCM über `webcrypto` wie in #715 und PBKDF2-SHA256 (wie der Browser-Tresor, E-53) oder eine gepflegte Argon2id-Umsetzung |
| E14 | Run zu #701 Stufe 1, seit 13.12. in `req` | **offen:** fortsetzen oder neu anlegen |

## Aufgaben

| Nr. | Bis | Aufgabe | Abhängig von |
|---|---|---|---|
| 1 | erledigt | D1 (#709) am 12.12., D1a (#744) am 13.12., #715 PR 1 am 14.12. | – |
| 2 | 22.12. | Entscheidungen E11 bis E14; Fälligkeit des Milestones auf gh anpassen; nach 1.3.1 verschobene Issues umhängen und im Issue begründen | – |
| 3 | 23.12. | D2 (#701, #710), `tool/e2e.sh` ergänzen; D7 (#702) | 2 (E14) |
| 4 | 30.12. | D3a (#686 → #685 → #727 → #728 → #729), #681 (Migration v11) | 2 |
| 5 | 07.01. | #715 PR 2, #721, #576, #664; D3 (#675 → #703 → #711) nur, wenn 3 und 4 stehen | 2 |
| 6 | 08.01. | **Code-Freeze**, alle PRs gemergt, `main` grün; V3, V5, V6 geklärt | 3 bis 5 |
| 7 | 12.01. | Release-Review für den Endstand, Release-Test 1.3 (Ordner nach dem Muster `User E2E Test/Release_1.2.3_v01/`, Grundlage Testplan v1.66 mit den Abschnitten I und J) | 6 |
| 8 | 14.01. | E2E Android, Web, Linux | 7, V3 |
| 9 | 19.01. | E2E iOS, macOS, Windows; Belege für Block A (#507, #576) und die Plattform-Pflichtschritte (unter anderem „Migration mit großem Bestand“ für #681) | 7, V5 |
| 10 | 19.01. | Release Notes und Datenschutzerklärung lokal beim Herausgeber (R2); Website, macOS-Link zum Mac App Store (R3) | E1 |
| 11 | 20.01. | Build aller Plattformen aus einem Commit, Build-Nummer erhöhen, Tag `v1.3.0` neu (R1), Freigabe durch den Eigentümer | 7 bis 10 |

## Zeitplan

Vorschlag (E11). Bisherige Termine in Klammern.

| Spätestens | Meilenstein |
|---|---|
| 22.12.2026 | Entscheidungen E11 bis E14 |
| 23.12.2026 | D2 und #702 gemergt |
| 30.12.2026 | D3a und #681 gemergt |
| 08.01.2027 (18.12.2026) | **Code-Freeze**, alle PRs gemergt |
| 12.01.2027 (21.12.2026) | Release-Review für den Endstand, Release-Test 1.3 |
| 14.01.2027 (23.12.2026) | E2E Android, Web, Linux |
| 19.01.2027 (29.12.2026) | E2E iOS, macOS, Windows; Texte und Datenschutzerklärung |
| 20.01.2027 (30.12.2026) | Build und Freigabe durch den Eigentümer |
| 22.01.2027 (31.12.2026) | Fälligkeit; Puffer |

24. bis 27.12. und 31.12. bis 01.01. sind Puffer (Feiertage). Grundlage der Schätzung: 13 Kern-Umsetzungen in rund 12 Arbeitstagen bis zum Freeze, also etwa eine Umsetzung je Arbeitstag. Bisher gemessen: #709 und #744 je rund 9 bis 12 Stunden vom Start des Runs bis zum Merge, #715 PR 1 rund einen Tag (Run am 13.12. um 18:23, Merge am 14.12. um 17:24). Zwischen dem 14. und dem 19.12. lief keine Umsetzung. Hält das Tempo nicht, fällt zuerst D3 weg, danach verschiebt sich der Freeze.

## Release-Gate (E-75, E-103)

Ohne passenden Release-Review und bestandenen E2E-Beleg je gebauter Plattform auf genau dem Release-Stand bricht `release.yml` ab. `skip_review` und `skip_e2e` sind nur für den Neubau alter Stände gedacht und für das endgültige Release nicht zu verwenden (alle vier Release-Läufe seit dem 07.12. liefen ohne beide Prüfungen). Jede Codeänderung nach dem Freeze verlangt beides neu.

## Risiken

| Risiko | Folge | Gegenmaßnahme |
|---|---|---|
| 13 Kern-Umsetzungen in rund 12 Arbeitstagen bis zum 08.01.; zwischen dem 14. und dem 19.12. lief keine | Freeze erneut verfehlt | Kernumfang (E12), Reihenfolge laut Aufgaben, Runs ohne Pause fortsetzen; D3 zuerst streichen |
| Hängender Run (#701 seit 13.12. in `req`) blockiert D2 | E2E-Läufe bleiben unzuverlässig | E14 bis 22.12. |
| #563 ohne Bibliothek | Backups und Exporte bleiben unverschlüsselt in 1.3.0 | E13; sonst nach 1.3.1 mit Hinweis in den Release Notes |
| Gestapelte und überlappende PRs (#675/#703/#711, #727/#728, #681/#604 mit Migration v11/v12) | Merge-Konflikte, Texte und Tests passen nicht zusammen | Reihenfolge laut Issues einhalten; wer zuletzt merged, zieht nach |
| Neues Tag `v1.3.0` auf anderem Stand als die ausgegebenen Builds 33 und 34 | Stores verlangen für dieselbe Version eine höhere Build-Nummer | Build-Nummer beim Endstand erhöhen (Herausgeber) |
| Geräte und Testpersonen fehlen vom 14. bis 19.01. | Release-Gate nicht erfüllbar | Termine bis 08.01. festlegen (V5); sonst Release nur für Plattformen mit Beleg |
| Code nach dem Freeze ändert den Fingerabdruck | Review und E2E-Belege ungültig | Merge-Stopp ab Freeze, nur Fixes für belegte Fehler |
| Check `verify` rot bei Commits außerhalb des Orchestrators | PRs nicht regulär mergebar | Umsetzung über den Orchestrator; Ausnahmen bewusst entscheiden |
| Arbeitsbaum von iCloud ausgelagert | Sitzungen hängen beim Lesen | V6 |

## Abnahme

- [ ] Block A: #576 umgesetzt mit Code-Test; #563 umgesetzt oder mit Grund nach 1.3.1 verschoben (E13); #507 Gerätebeleg im Release-Test geführt.
- [x] Block B: erledigt; #273 in v1.4.
- [ ] Block C: E1 entschieden; #715 (beide PRs, hinter `StorageFlags.enabled = false`) und #721 (ohne WhatsApp-Code) umgesetzt; übrige Phasen von #120 und #121 außerhalb von v1.3.
- [ ] Block D: jedes umgesetzte Issue mit Regressionstest (rot ohne, grün mit Fix), getrenntem Test und PR; nicht umgesetzte mit Grund nach 1.3.1 verschoben.
- [ ] `flutter analyze` (0 Fehler, 0 Warnungen), `flutter test` und `tool/e2e.sh` grün; nicht ausgeführte Plattformen benannt.
- [ ] Release-Review und E2E-Beleg passen zum Endstand (`tool/check_release_review.sh`, `tool/check_release_e2e.sh <plattform>`).
- [ ] Ein Commit für alle Plattformen und Kanäle, Tag `v1.3.0` neu gesetzt (R1).
- [ ] Texte in de und en; Datenschutzerklärung und Release Notes lokal beim Herausgeber (R2) und auf der Website; `docs/ENTSCHEIDUNGEN.md` und Testplan nachgezogen.
- [ ] Release Notes nennen Änderungen mit Auswirkung auf bestehende Nutzer (Kontakte, Kassenbuch, Migration v11 ohne Downgrade, Ereignisformat, „alle Geräte aktualisieren“).

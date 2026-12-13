# Sprintplan Release 1.3

Stand: **13.12.2026**, `main` @ `821ccdc7` (Version `1.3.0+34`). Milestone „Release v1.3“, fällig am 31.12.2026. Vorige Fassung: 12.12.2026 @ `bedc3825`. Dieser Plan ist ein **Vorschlag**: Umfang und Entscheidungen liegen beim Eigentümer.

## Ziel

Release 1.3 schließt die offenen Punkte aus 1.2.2 und 1.2.3 ab und liefert Termine durch Moderatoren, eigene Avatar-Fotos, **Kontakte und Gruppen** (#119) und das **Kassenbuch** (#311). Beide sind umgesetzt und eingeschaltet (`lib/domain/contacts.dart:10`, `lib/domain/cash_book.dart:8`: `enabled = true`) und werden ausgeliefert (E1, 11.12.). Vom **Familienspeicher** (#120) kommt nur die Phase S1 (#715), ausgeliefert hinter `StorageFlags.enabled = false`. Von **WhatsApp** (#121) kommt nur die Phase C1 (#721), die Trennung ohne WhatsApp-Code und ohne Verhaltensänderung. Alle weiteren Phasen kommen in 1.3.1 oder 1.4.

## Stand

- Milestone „Release v1.3“: **56 geschlossen, 27 offen** (seit 12.12.: #709 und #744 geschlossen, #730 steht in v1.4). Milestone „Release v1.3.1“: #704, #705, #716 offen. Milestone „Release v1.4“: 17 offen.
- **`main` ist grün seit #709** (PR #747, gemergt am 12.12. um 22:52; CI auf `d5e48435` mit allen fünf Jobs grün). Vorher waren 70 Tests rot, weil `store/` und `docs/export-compliance/` gelöscht sind (gewollt, Entscheidungen vom 09.12. und R2). #744 ist seit 13.12. um 07:10 gemergt (PR #748, `821ccdc7`). Auf diesem Stand sind `build` (Analyze und Tests), `linux` und `windows` grün; `android` ist rot, weil Maven Central beim Gradle-Download HTTP 429 meldet (laut Log ein Netzfehler, keine Codeänderung betroffen; Wiederholung offen); `apple` lief beim Schreiben dieses Plans noch.
- **Release-Stand ist gemischt:** Tag `v1.3.0` → `b9a33aa6` (`1.3.0+33`), Pre-Release vom 07.12. nur mit Android; APK/AAB am Release seit 08.12. aus `b6e1d1ba` (`1.3.0+34`); iOS und macOS `1.3.0 (34)` am 10.12. an Transporter übergeben (TestFlight-Testbuild, ohne E2E-Beleg). Nach R1 werden Tag und Pre-Release beim endgültigen Release neu gesetzt (#636).
- **Release-Review** `1.3.0+34`: 0 Observations, Bericht auf `main` (PR #712 gemergt). Für den Endstand nach dem Freeze erneut nötig.
- **E2E-Belege:** für 1.3.x keine (`docs/release-e2e/` enthält nur 1.2.3).
- **Offene PRs:** keine (vor diesem Plan-PR). Fast alle offenen Issues haben eine geprüfte Lösung im Issue. Umgesetzt und gemergt sind seit dem 10.12. nur #709 und #744; für die übrigen 24 Umsetzungen (Block A, D2 bis D8) gibt es weder Commit noch PR. **Begonnen:** #701 Stufe 1 über den Orchestrator (Run angelegt, noch kein Commit; Branch `fix/701-e2e-wartebedingungen`, Stufe medium; aktueller Stand des Runs: `node .quality/bin/qg.mjs status`).
- Die Umsetzung läuft über `claude --agent qg-orchestrator`; normale Sitzungen dürfen keinen Code committen (Quality-Gate-Hook). Reihenfolge und Aufträge: Kommentare in den Issues, Auftragstexte in `docs/qg-auftraege-block-a.md` und `docs/qg-auftraege-release-1.3.md` (PR #741).

## Umfang

### Block A: Reste aus 1.2.2 und 1.2.3

| Issue | Thema | Stand 13.12. | Was fehlt |
|---|---|---|---|
| #576 | App-Sperre unter Windows (Review-Fund) | Lösung geprüft (04.12.) | Umsetzung; Windows-Gerätebeleg im Release-Test |
| #563 | Backups und Exporte verschlüsseln | Lösung geprüft (05.12.), Neubewertung 11.12., drei gestapelte PRs | Umsetzung |
| #507 | Einführungstour nach erneuter Anmeldung | Regressionstest auf `main` grün, Ursache nicht belegt | Gerätebeleg RT3-H-06, danach Entscheidung „gewollt oder Fehler“ |

### Block B: Entwicklung in 1.3

| Issue | Thema | Stand 13.12. |
|---|---|---|
| #431, #434, #568, #569 | Moderatoren, Avatar-Foto, CI, Hilfsskripte | geschlossen |
| #273 | Android: Meldungen im Hintergrund | Variante (a) auf `main`; (b)/(c) in **Release v1.4** |

### Block C: große Funktionen

| Issue | Thema | Stand 13.12. | Umfang in 1.3.0 |
|---|---|---|---|
| #119 | Kontakte und Gruppen | umgesetzt, eingeschaltet; Folge-Issues #675, #703, #711, #727, #728, #729 | ausliefern (E1) |
| #311 | Kassenbuch | umgesetzt, eingeschaltet; #681 (Summen in SQL, Migration v11) ausdrücklich für 1.3.0 | ausliefern (E1) |
| #120 | Familienspeicher (Nextcloud) | Sammel-Issue in v1.4; Phasen-Issues angelegt | **nur S1 (#715)** hinter `StorageFlags.enabled = false`; S2 (#716) in v1.3.1 (F14), S3 bis S5 (#717 bis #719) in v1.4 |
| #121 | WhatsApp, Weg C | Sammel-Issue in v1.4; rechtliche Freigabe G0 laut Herausgeber erteilt (11.12.) | **nur C1 (#721)**, ohne WhatsApp-Code; C0 (#720, nur Herausgeber und Testperson) und C2 bis C6 (#722 bis #726) in v1.4 |

Die Verschiebung von #715 und #721 nach v1.4 am 12.12. ist zurückgenommen; beide stehen wieder in „Release v1.3“.

### Block D: Issues aus Reviews, Testläufen und Analysen

Alle mit geprüfter Lösung im Issue (zwei unabhängige Prüfer, `OK`), Umsetzung über `claude --agent qg-orchestrator`. Reihenfolge:

| Nr. | Issues | Thema | Hinweis |
|---|---|---|---|
| D1 | #709 | 70 rote Tests nach dem Löschen von `store/` | **erledigt:** gemergt am 12.12. (PR #747), `main` grün; `/store/` steht zusätzlich in `.gitignore` (R2) |
| D1a | #744 | Gateway nach `dispose` benutzt (Fehler unter Last im E2E-Lauf vom 12.12.) | **erledigt:** gemergt am 13.12. (PR #748); nimmt der Abnahme von #701 einen Fehler ab; Lösung geprüft (3 Iterationen) |
| D2 | #701 (Stufe 1, `Refs`), #710 | E2E-Zeitüberschreitungen, Hängen beim Raumbeitritt | **begonnen (13.12.):** #701 Stufe 1 (Run angelegt, noch kein Commit), #710 ist nicht begonnen, Stufe 2 von #701 folgt erst nach dem Merge von #710. Danach `tool/e2e.sh` um `test/data/room_ready_test.dart` ergänzen (nur Herausgeber) |
| D3 | #675 → #703 → #711 | Kontakte: Kennungen im Familienraum, Identitäts-Pins | gestapelt, genau in dieser Reihenfolge |
| D3a | #686 → #685 → #727 → #728 → #729 | Beschriftung der Benutzer-ID, Datenschutz- und Hinweistexte zu Kontakten und Gruppen | **l10n-Kette**, genau in dieser Reihenfolge (gleiche ARB-Dateien und Testdateien), gemergt oder gestapelt; nach jedem Stapeln `flutter gen-l10n`, Planversion und P-Nummer zuletzt vergeben. Den Satz `f4account` nachziehen, falls #703 vor #728 gemergt wird |
| D4 | #694, #688, #700, #682 | Tests, die unter Last scheitern | bei Zeitnot nach 1.3.1 |
| D5 | #626 | Foto senden im Chat | vor #704/#705 (legt `photo_metadata.dart` an) |
| D6 | #684, #681, #664, #604 | Exportunterlagen, Kassenbuch-Leistung, Flatpak, Kalender Ferien | #681 nimmt Migration v11, #604 Migration v12 (drei PRs); #604 bei Zeitnot nach 1.3.1, #681 ist für 1.3.0 entschieden |
| D7 | #702 | Release-Gate prüft Screenshots | README-Text trägt der Herausgeber selbst ein (geschützter Pfad) |
| D8 | #715, #721 | Familienspeicher S1, WhatsApp C1 | Lösungen geprüft; Überschneidungen mit #563 und #716 laut Nachträgen in den Issues (#730 ist in v1.4 und nimmt den Stand auf) |
| D9 | ~~#730~~ | Verschlüsselung: Inventar, Entscheidung, Wächtertest | **seit 12.12. in v1.4** (Herausgeber), nicht Teil von 1.3.0. Lösung (Option A) bleibt gültig; Folge-Issues #731 bis #733 in v1.4, #734 bis #738 ohne Milestone |
| – | #704, #705, #716 | Pixelgrenze/HEIC, EXIF im Vorschaubild, Familienspeicher S2 | Milestone v1.3.1 |

**Stand 13.12.:** D1 und D1a sind gemergt, D2 ist begonnen, alle übrigen Zeilen sind offen (weder Commit noch PR).

Nicht umsetzbar ohne weiteren Schritt: **#670** (Fehlerseite in der Einrichtung, Ursache nicht belegt; Beleg von Hand am iPhone-Simulator), **#507** (Gerätebeleg), **#636** (Auslieferung durch den Herausgeber).

## Voraussetzungen

| Nr. | Voraussetzung | Stand |
|---|---|---|
| V1 | Entscheidungen bis zum Freeze | entschieden bis auf Einzelpunkte in den Issues (siehe unten) |
| V2 | `main` als Basis aller Branches, CI grün | **erfüllt 12.12.:** CI auf `d5e48435` (nach #709) grün |
| V3 | Android-Werkzeuge auf dem Mac (JDK 17, Android SDK, Emulator, Rust) | nicht geprüft |
| V4 | Docker Desktop läuft (`tool/e2e.sh`) | **erfüllt 12.12.:** `tool/e2e.sh` auf `4c9678b6` grün (`+126`), vermerkt in #701 |
| V5 | Testpersonen und Geräte für iPhone, Mac, Windows, Linux | nicht geprüft |
| V6 | Arbeitsbaum vollständig lokal (iCloud lagert Dateien unter `Documents/` aus, Lesen hängt) | nicht geprüft |

## Entscheidungen

| Nr. | Frage | Stand 12.12. |
|---|---|---|
| E1 | Große Funktionen in 1.3 | **entschieden 11.12.:** Kontakte (#119) und Kassenbuch (#311) werden ausgeliefert; Datenschutz, Datenübersicht und Store-Angaben ziehen nach |
| E2 | #273 | entschieden 05.12.: (a) bleibt, (b)/(c) nach v1.4 |
| E3, E8 | #576, #563 | Lösungen geprüft |
| E4 | #528 | geschlossen „not planned“ (05.12.) |
| E5, E6, E7, E9 | #268, #431, #434, Workflows | erledigt |
| E10 | Version und Build | überholt, ersetzt durch R1 |
| R1 | Tag und Version des endgültigen Releases | **entschieden 11.12.:** `v1.3.0` wird beim endgültigen Release auf den Endstand neu gesetzt, Tag und Pre-Release „Build 33“ neu angelegt (Release-Schritt nur durch den Herausgeber) |
| R2 | Ablage von Store-Texten, Release Notes, Datenschutzerklärung | **entschieden 11.12.:** nur lokal beim Herausgeber; nach außen gilt die Erklärung auf der Website. Entwürfe für Release Notes und die Änderungsliste der Datenschutzerklärung haben Agenten vorbereitet |
| R3 | macOS-Auslieferung | **entschieden 11.12.:** nur Mac App Store, kein DMG; die Website zeigt den App-Store-Link |
| R4 | #120 und #121 | **entschieden 11.12. und 12.12.:** Sammel-Issues in v1.4; in 1.3.0 nur S1 (#715) und C1 (#721), S2 (#716) in v1.3.1 (F14), C0 (#720) in v1.4 |
| F14 | Code-Freeze | **entschieden 11.12.:** Freeze am 18.12. bleibt |
| R5 | #681 | **entschieden 11.12.:** in 1.3.0, mit Migration v11; kein Downgrade auf Builds vor 1.3.0 |

## Aufgaben

| Nr. | Bis | Aufgabe | Abhängig von |
|---|---|---|---|
| 1 | sofort | D1 (#709), damit `main` grün ist (Termin 11.12. um einen Tag verpasst). **Erledigt am 12.12.**, dazu D1a (#744) am 13.12. | – |
| 2 | 13.12. | D2 (#701, #710), `tool/e2e.sh` ergänzen. **Stand 13.12.:** #701 Stufe 1 begonnen, #710 offen; der Termin ist voraussichtlich nicht zu halten, ein neuer Termin liegt beim Eigentümer | 1 |
| 3 | 16.12. | D3 und D3a, D5 (#626), D7 (#702), D8 (#715, #721), Block A (#576, #563) | 1 |
| 4 | 18.12. | D6 und D4, soweit bis zum Freeze machbar; Rest nach 1.3.1 (außer #681) | 1 |
| 5 | 18.12. | **Code-Freeze**, alle PRs gemergt, `main` grün | 1 bis 4 |
| 6 | 21.12. | Release-Review für den Endstand, Release-Test 1.3 (Ordner nach dem Muster `User E2E Test/Release_1.2.3_v01/`, Grundlage Testplan v1.66 mit den Abschnitten I und J) | 5 |
| 7 | 23.12. | E2E Android, Web, Linux | 6, V3 |
| 8 | 29.12. | E2E iOS, macOS, Windows; Belege für Block A (#507, #576) und die Plattform-Pflichtschritte (unter anderem „Migration mit großem Bestand“ für #681) | 6, V5 |
| 9 | 29.12. | Release Notes und Datenschutzerklärung lokal beim Herausgeber (R2); Website, macOS-Link zum Mac App Store (R3) | E1 |
| 10 | 30.12. | Build aller Plattformen aus einem Commit, Tag `v1.3.0` neu (R1), Freigabe durch den Eigentümer | 6 bis 9 |

## Zeitplan

| Spätestens | Meilenstein |
|---|---|
| sofort | `main` grün (#709), **erreicht am 12.12.** |
| 18.12.2026 | **Code-Freeze**, alle PRs gemergt |
| 21.12.2026 | Release-Review für den Endstand, Release-Test 1.3 |
| 23.12.2026 | E2E Android, Web, Linux |
| 29.12.2026 | E2E iOS, macOS, Windows; Texte und Datenschutzerklärung |
| 30.12.2026 | Build und Freigabe durch den Eigentümer |
| 31.12.2026 | Fälligkeit; Puffer |

24. bis 26.12. sind Puffer (Feiertage).

## Release-Gate (E-75, E-103)

Ohne passenden Release-Review und bestandenen E2E-Beleg je gebauter Plattform auf genau dem Release-Stand bricht `release.yml` ab. `skip_review` und `skip_e2e` sind nur für den Neubau alter Stände gedacht und für das endgültige Release nicht zu verwenden (alle vier Release-Läufe seit dem 07.12. liefen ohne beide Prüfungen). Jede Codeänderung nach dem Freeze verlangt beides neu.

## Risiken

| Risiko | Folge | Gegenmaßnahme |
|---|---|---|
| 24 offene Umsetzungen in 5 Tagen bis zum Freeze (Stand 13.12.), darunter #715 und #721. Gemessen seit dem 12.12.: #709 und #744 brauchten je rund 9 bis 12 Stunden vom Start des Runs bis zum Merge | Freeze nicht haltbar | Reihenfolge D1 bis D8; D4 und #604 nach 1.3.1 |
| `main` bleibt rot | Kein PR lässt sich sauber prüfen | #709 zuerst |
| Gestapelte und überlappende PRs (#675/#703/#711, #727/#728, #681/#604 mit Migration v11/v12, #715/#563; #730 in v1.4 nimmt den Stand auf) | Merge-Konflikte, Texte und Tests passen nicht zusammen | Reihenfolge laut Issues einhalten; wer zuletzt merged, zieht nach |
| Neues Tag `v1.3.0` auf anderem Stand als die ausgegebenen Builds 33 und 34 | Stores verlangen für dieselbe Version eine höhere Build-Nummer | Build-Nummer beim Endstand erhöhen (Herausgeber) |
| Geräte und Testpersonen fehlen in den Feiertagen | Release-Gate nicht erfüllbar | Termine früh festlegen (V5); sonst Release nur für Plattformen mit Beleg |
| Code nach dem Freeze ändert den Fingerabdruck | Review und E2E-Belege ungültig | Merge-Stopp ab Freeze, nur Fixes für belegte Fehler |
| Check `verify` rot bei Commits außerhalb des Orchestrators | PRs nicht regulär mergebar | Umsetzung über den Orchestrator; Ausnahmen bewusst entscheiden |
| Arbeitsbaum von iCloud ausgelagert | Sitzungen hängen beim Lesen | V6 |

## Abnahme

- [ ] Block A: #576 und #563 umgesetzt mit Code-Test; #507 Gerätebeleg im Release-Test geführt.
- [x] Block B: erledigt; #273 in v1.4.
- [ ] Block C: E1 entschieden; #715 (hinter `StorageFlags.enabled = false`) und #721 (ohne WhatsApp-Code) umgesetzt; übrige Phasen von #120 und #121 außerhalb von v1.3.
- [ ] Block D: jedes umgesetzte Issue mit Regressionstest (rot ohne, grün mit Fix), getrenntem Test und PR; nicht umgesetzte mit Grund nach 1.3.1 verschoben.
- [ ] `flutter analyze` (0 Fehler, 0 Warnungen), `flutter test` und `tool/e2e.sh` grün; nicht ausgeführte Plattformen benannt.
- [ ] Release-Review und E2E-Beleg passen zum Endstand (`tool/check_release_review.sh`, `tool/check_release_e2e.sh <plattform>`).
- [ ] Ein Commit für alle Plattformen und Kanäle, Tag `v1.3.0` neu gesetzt (R1).
- [ ] Texte in de und en; Datenschutzerklärung und Release Notes lokal beim Herausgeber (R2) und auf der Website; `docs/ENTSCHEIDUNGEN.md` und Testplan nachgezogen.
- [ ] Release Notes nennen Änderungen mit Auswirkung auf bestehende Nutzer (Kontakte, Kassenbuch, Migration v11 ohne Downgrade, Ereignisformat, „alle Geräte aktualisieren“).

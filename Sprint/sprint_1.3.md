# Sprintplan Release 1.3

Stand: **10.12.2026**, `main` @ `650d7aa8` (Version `1.3.0+34`). Milestone „Release v1.3“, fällig am 31.12.2026. Vorige Fassung: 21.11.2026 @ `6562801` (1.2.3+31). Dieser Plan ist ein **Vorschlag**: Umfang und Entscheidungen liegen beim Eigentümer.

## Ziel

Release 1.3 schließt die offenen Punkte aus 1.2.2 und 1.2.3 ab und liefert Termine durch Moderatoren, eigene Avatar-Fotos, **Kontakte und Gruppen** (#119) und das **Kassenbuch** (#311). Abweichend von der Fassung vom 21.11. sind Kontakte und Kassenbuch nicht nur vorbereitet, sondern umgesetzt und eingeschaltet (`lib/domain/contacts.dart:10`, `lib/domain/cash_book.dart:8`: `enabled = true`). Familienspeicher (#120) und WhatsApp (#121) kommen nicht in 1.3.

## Stand

- Milestone „Release v1.3“: **30 geschlossen, 25 offen**. Milestone „Release v1.3.1“: #704, #705 offen.
- **`main` ist rot:** CI `build` mit 70 roten Tests, weil `store/` und `docs/export-compliance/` gelöscht sind (gewollt, Entscheidung vom 09.12.; Behebung #709).
- **Release-Stand ist gemischt:** Tag `v1.3.0` → `b9a33aa6` (`1.3.0+33`), Pre-Release vom 07.12. nur mit Android; APK/AAB am Release seit 08.12. aus `b6e1d1ba` (`1.3.0+34`); iOS und macOS `1.3.0 (34)` am 10.12. an Transporter übergeben (Lieferung durch den Eigentümer; TestFlight-Testbuild, ohne E2E-Beleg). Analyse und Entscheidungen dazu in #636.
- **Release-Review** `1.3.0+34`: 0 Observations, Bericht in PR #712 (nicht gemergt). Für den Endstand nach dem Freeze erneut nötig.
- **E2E-Belege:** für 1.3.x keine (`docs/release-e2e/` enthält nur 1.2.3).
- Die Umsetzung läuft über `claude --agent qg-orchestrator`; normale Sitzungen dürfen nicht committen (Quality-Gate-Hook). Reihenfolge und Aufträge: Kommentare in den Issues und Liste der QG-Aufträge.

## Umfang

### Block A: Reste aus 1.2.2 und 1.2.3

| Issue | Thema | Stand 10.12. | Was fehlt |
|---|---|---|---|
| #576 | App-Sperre unter Windows (Review-Fund) | Lösung geprüft (04.12.) | Umsetzung; Windows-Gerätebeleg im Release-Test |
| #563 | Backups und Exporte verschlüsseln | Lösung geprüft (05.12.), drei gestapelte PRs | Umsetzung |
| #507 | Einführungstour nach erneuter Anmeldung | Regressionstest auf `main` grün (10.12. erneut geprüft), Ursache nicht belegt | Gerätebeleg RT3-H-06, danach Entscheidung „gewollt oder Fehler“ |
| #554, #317, #325, #330, #254, #268, #15 | – | geschlossen (bis 04.12.) | – |
| #528 | Anmeldung ohne Browser | geschlossen „not planned“ (05.12., E-102) | – |

### Block B: Entwicklung in 1.3

| Issue | Thema | Stand 10.12. |
|---|---|---|
| #431 | Moderatoren ändern geteilte Termine | geschlossen 04.12. |
| #434 | Eigenes Avatar-Foto | geschlossen 04.12. |
| #568, #569 | CI-Festnagelung, Python-Hilfsskripte | geschlossen 21.11. |
| #273 | Android: Meldungen im Hintergrund | Variante (a) „ehrlicher Text“ auf `main`; (b)/(c) nach **Release v1.4** verschoben (05.12.) |

### Block C: große Funktionen

| Issue | Thema | Stand 10.12. | Vorschlag |
|---|---|---|---|
| #119 | Kontakte und Gruppen | **umgesetzt**, geschlossen 01.12., eingeschaltet; Folge-Issues #675, #703, #711 offen | in 1.3 ausliefern (E1 bestätigen) |
| #311 | Haushaltsbuch / Kassenbuch | **umgesetzt**, geschlossen 24.11., eingeschaltet; Folge-Issue #681 offen | in 1.3 ausliefern (E1 bestätigen) |
| #120 | Familienspeicher (Nextcloud) | nicht umgesetzt, Milestone noch v1.3 | Milestone auf v1.4 |
| #121 | WhatsApp-Kontakte | nicht umgesetzt (rechtliche Freigabe fehlt), Milestone noch v1.3 | Milestone auf v1.4 oder später |

### Block D: neue Issues seit dem 21.11. (Reviews, Testläufe, Analysen)

Alle mit geprüfter Lösung im Issue (zwei unabhängige Prüfer, `OK`), Umsetzung über `claude --agent qg-orchestrator`. Reihenfolge:

| Nr. | Issues | Thema | Hinweis |
|---|---|---|---|
| D1 | #709 | 70 rote Tests nach dem Löschen von `store/` | **zuerst**, macht `main` grün. Vorher klären, ob `docs/export-compliance/` (wieder unversioniert im Arbeitsbaum) bleibt; der Wächter aus #709 verbietet den Pfad |
| D2 | #701 (Stufe 1, `Refs`), #710 | E2E-Zeitüberschreitungen, Hängen beim Raumbeitritt | danach `tool/e2e.sh` um `test/data/room_ready_test.dart` ergänzen (nur Herausgeber) |
| D3 | #675 → #703 → #711 | Kontakte: Kennungen im Familienraum, Identitäts-Pins | gestapelt, genau in dieser Reihenfolge |
| D4 | #694, #688, #700, #682 | Tests, die unter Last scheitern | bei Zeitnot nach 1.3.1 |
| D5 | #626 | Foto senden im Chat | vor #704/#705 (legt `photo_metadata.dart` an) |
| D6 | #686, #685, #684, #681, #664, #604 | Beschriftung, Datenschutztexte, Exportunterlagen, Kassenbuch-Leistung, Flatpak, Kalender Ferien | #604 und #681 bei Zeitnot nach 1.3.1 |
| D7 | #702 | Release-Gate prüft Screenshots | README-Text trägt der Herausgeber selbst ein (geschützter Pfad) |
| – | #704, #705 | Pixelgrenze/HEIC, EXIF im Vorschaubild | Milestone v1.3.1 |

Nicht umsetzbar ohne weiteren Schritt: **#670** (Fehlerseite in der Einrichtung, Ursache nicht belegt; Beleg von Hand am iPhone-Simulator), **#507** (Gerätebeleg), **#636** (Entscheidungen des Eigentümers).

## Voraussetzungen

| Nr. | Voraussetzung | Stand |
|---|---|---|
| V1 | Entscheidungen bis zum Freeze | E1 und die Entscheidungen aus #636 offen (siehe unten) |
| V2 | `main` als Basis aller Branches, CI grün | rot bis #709 |
| V3 | Android-Werkzeuge auf dem Mac (JDK 17, Android SDK, Emulator, Rust) | nicht geprüft |
| V4 | Docker Desktop läuft (`tool/e2e.sh`) | nicht geprüft |
| V5 | Testpersonen und Geräte für iPhone, Mac, Windows, Linux | nicht geprüft |
| V6 (neu) | Arbeitsbaum vollständig lokal | Die Dateien unter `Documents/` sind von iCloud ausgelagert („dataless“), Lesen hängt. Vor den Orchestrator-Sitzungen herunterladen (`brctl download …`) oder „Mac-Speicher optimieren“ ausschalten |

## Entscheidungen

| Nr. | Frage | Stand 10.12. |
|---|---|---|
| E1 | Welche großen Funktionen kommen in 1.3? | **durch Umsetzung überholt:** #119 und #311 sind umgesetzt und eingeschaltet. Offen ist nur die Bestätigung, beide auszuliefern (dann ziehen Datenschutz, Datenübersicht und Store-Angaben nach), oder sie vor dem Freeze abzuschalten |
| E2 | #273 | entschieden 05.12.: (a) bleibt, (b)/(c) nach v1.4 |
| E3 | #576 | Lösung geprüft 04.12. |
| E4 | #528 | entschieden: geschlossen „not planned“ (05.12.) |
| E5 | echtes matrix.org-Konto für #268 | erledigt: #268 geschlossen 04.12. |
| E6 | #431 | entschieden 22.11.: ändern ja, löschen und Sichtbarkeit nein |
| E7 | #434 | entschieden 21.11.: Ende-zu-Ende verschlüsselt im Familienraum |
| E8 | #563 | Lösung geprüft 05.12. (drei gestapelte PRs) |
| E9 | Workflows durch Agenten | erledigt mit #568 |
| E10 | Version und Build | **überholt** (`1.3.0+32` gilt nicht mehr); ersetzt durch R1 |
| R1 | Tag und Version des endgültigen Releases (#636, Entscheidung 1) | offen. Nach der Regel in #636: neues Tag mit neuem Versionsnamen (z. B. `v1.3.1`), `v1.3.0` bleibt Pre-Release |
| R2 | Ablage von Store-Texten, Release Notes, Datenschutzerklärung und Exportangaben nach dem Löschen von `store/` (#636, Entscheidung 2) | offen; daran hängen die übergebenen Punkte aus #635, #637, #685, #686 und der Hinweis aus #626 |
| R3 | macOS: Developer-ID-Zertifikat bzw. API-Rolle im Apple-Konto oder „nur Mac App Store“ (#636, Entscheidung 4) | offen; das DMG scheitert an „No signing certificate "Developer ID Application" found“ |
| R4 | #120 und #121 aus dem Milestone v1.3 nehmen | offen |

## Aufgaben

| Nr. | Bis | Aufgabe | Abhängig von |
|---|---|---|---|
| 1 | sofort | Entscheidungen E1, R1 bis R4; PR #712 (Release-Review 1.3.0+34) mergen oder verwerfen | – |
| 2 | 11.12. | D1 (#709), damit `main` grün ist | Klärung `docs/export-compliance/` |
| 3 | 13.12. | D2 (#701, #710), `tool/e2e.sh` ergänzen | 2 |
| 4 | 16.12. | D3 (#675 → #703 → #711), D5 (#626), D7 (#702), Block A (#576, #563) | 2 |
| 5 | 18.12. | D6 und D4, soweit bis zum Freeze machbar; Rest nach 1.3.1 | 2 |
| 6 | 18.12. | **Code-Freeze**, alle PRs gemergt, `main` grün | 2 bis 5 |
| 7 | 21.12. | Release-Review für den Endstand, Release-Test 1.3 (Ordner nach dem Muster `User E2E Test/Release_1.2.3_v01/`, Grundlage Testplan v1.66 mit den Abschnitten I und J) | 6 |
| 8 | 23.12. | E2E Android, Web, Linux | 7, V3 |
| 9 | 29.12. | E2E iOS, macOS, Windows; Belege für Block A (#507, #576) und die Plattform-Pflichtschritte | 7, V5 |
| 10 | 29.12. | Store-Texte, Release Notes, Datenschutzerklärung am neuen Ablageort; Website | R2, E1 |
| 11 | 30.12. | Version nach R1, Build aller Plattformen aus einem Commit, Freigabe durch den Eigentümer | 7 bis 10, R1, R3 |

## Zeitplan

| Spätestens | Meilenstein |
|---|---|
| 11.12.2026 | Entscheidungen E1, R1 bis R4; `main` grün (#709) |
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
| 20 Umsetzungen in 8 Tagen bis zum Freeze | Freeze nicht haltbar | Reihenfolge D1 bis D7; D4, #604, #681 nach 1.3.1 |
| `main` bleibt rot | Kein PR lässt sich sauber prüfen | #709 zuerst |
| R1 zu spät | Kein eindeutiger Release-Stand, Stores und GitHub-Release zeigen verschiedene Builds | Entscheidung vor dem Freeze |
| R2 zu spät | Datenschutzerklärung und Store-Texte passen nicht zur ausgelieferten App (Kontakte, Kassenbuch) | Entscheidung vor dem Freeze |
| Geräte und Testpersonen fehlen in den Feiertagen | Release-Gate nicht erfüllbar | Termine früh festlegen (V5); sonst Release nur für Plattformen mit Beleg |
| Code nach dem Freeze ändert den Fingerabdruck | Review und E2E-Belege ungültig | Merge-Stopp ab Freeze, nur Fixes für belegte Fehler |
| Check `verify` (Quality-Gate-Nachweise) rot bei Commits außerhalb des Orchestrators | PRs nicht regulär mergebar | Umsetzung über den Orchestrator; Ausnahmen bewusst entscheiden |
| Arbeitsbaum von iCloud ausgelagert | Sitzungen hängen beim Lesen | V6 |

## Abnahme

- [ ] Block A: #576 und #563 umgesetzt mit Code-Test; #507 Gerätebeleg im Release-Test geführt.
- [ ] Block B: erledigt; #273 in v1.4.
- [ ] Block C: E1 bestätigt; #120 und #121 aus dem Milestone v1.3 genommen.
- [ ] Block D: jedes umgesetzte Issue mit Regressionstest (rot ohne, grün mit Fix), getrenntem Test und PR; nicht umgesetzte mit Grund nach 1.3.1 verschoben.
- [ ] `flutter analyze` (0 Fehler, 0 Warnungen), `flutter test` und `tool/e2e.sh` grün; nicht ausgeführte Plattformen benannt.
- [ ] Release-Review und E2E-Beleg passen zum Endstand (`tool/check_release_review.sh`, `tool/check_release_e2e.sh <plattform>`).
- [ ] Ein Commit für alle Plattformen und Kanäle, Tag nach R1 (#636).
- [ ] Texte in de und en; Datenschutzerklärung, Store-Texte, Release Notes am Ablageort nach R2; `docs/ENTSCHEIDUNGEN.md` und Testplan nachgezogen.
- [ ] Release Notes nennen Änderungen mit Auswirkung auf bestehende Nutzer (Kontakte, Kassenbuch, Ereignisformat, „alle Geräte aktualisieren“).

# Aufträge für `claude --agent qg-orchestrator` (Block A)

Je Issue eine eigene Orchestrator-Sitzung (oder nacheinander in einer), in dieser Reihenfolge. Den Auftragstext unten einfügen und `<NR>` und `<BRANCH>` ersetzen.

| Reihenfolge | Issue | Branch | Hinweis |
|---|---|---|---|
| 1 | #688 | `fix/688-avatar-sync-test-unter-last` | zuerst: wackelige Tests stören jeden weiteren Gate-Lauf |
| 1b | #700 | `fix/700-avatar-verdrahtungstest-entprellzeit` | auf den Branch von #688 stapeln (braucht `kickDelay` in `AvatarPhotoSync`) und das im PR nennen; schmale Fassung, STD-TEST-04-Ausnahme im Gate nennen |
| 2 | #694 | `fix/694-nachpruefung-test-wartet-auf-zustand` | fertiger Diff steht im Issue-Kommentar |
| 3 | #576 | `fix/576-windows-hello-sperre` | ausführlicher Auftrag: `qg-auftrag-576.md` im selben Ordner |
| 4 | #686 | `fix/686-benutzer-id-beschriftung` | ändert l10n |
| 5 | #685 | `docs/685-datenschutztexte` | ändert l10n: erst nach Merge von #686 starten oder Branch auf #686 stapeln und im PR nennen |
| 6 | #684 | `docs/684-exportunterlagen` | PDFs neu erzeugen; Einreichung bei Apple bleibt beim Herausgeber |
| 7 | #675 | `fix/675-kontakte-hinweise` | Punkte 2 bis 5 (zwei Lösungskommentare im Issue: der lange für 3 bis 5, der vom 05.12.2026 für 2; Punkt 1 ist nach #703 ausgelagert). `inviteToGroup` ist ein Matrix-Ablauf: mit belegtem `tool/e2e.sh` PR mit `Closes #675`; `Refs #675` nur, wenn `tool/e2e.sh` aus einem Grund außerhalb der Änderung nicht läuft (siehe „E2E mit Docker“ in `qg-auftraege-release-1.3.md`) |
| 8 | #664 | `fix/664-flatpak-flutter-3-50-1` | sha256 von `flutter_linux_3.50.1-stable.tar.xz`: `4ad17fc8462fbcef2ba19ff4a78c0a16b7147fde1add8578e267ea62cdb92678` (steht auch im Issue) |
| 9 | #682 | `fix/682-lesebestaetigung-wartet-auf-a` | reine Teständerung; Beleg ist `tool/e2e.sh` (Rot ohne, Grün mit dem Fix), dann PR mit `Closes #682`; `Refs #682` nur, wenn der Lauf aus einem Grund außerhalb der Änderung nicht läuft |
| 10 | #563 | `feat/563-export-format`, darauf gestapelt `feat/563-uebersicht-verschluesselt`, `docs/563-exportunterlagen` | drei gestapelte PRs (Abschnitt 10 im Issue-Kommentar); vor PR 1 Nachweis nach STD-SEC-09 für `cryptography` 2.9.0 im Issue belegen; neue Abhängigkeit vom Herausgeber am 05.12.2026 freigegeben; PR 3 zusammen mit #684 |
| 11 | #702 | `fix/702-release-gate-bilder` | Entscheidungen des Herausgebers vom 05.12.2026 stehen im Issue (zweiter Kommentar): PR mit `Closes #702`, Zwilling sperrt, kein Windows-Schritt in `dart.yml`. `docs/release-e2e/README.md` **nicht anfassen**: Der Herausgeber trägt den Text selbst ein (geschützter Pfad); im PR nennen, ob der Eintrag auf `main` ist. Hinweise der Prüfer umsetzen (`od`-Prüfung, Abfang bei `git hash-object`, drei fehlende Tests). Prototyp von Skript und Test: `docs/qg-auftrag-702/` (nur Vorlage, nicht committen) |
| 12 | #626 | `feat/626-foto-senden-im-chat` | Lösungskommentar vom 06.12.2026 (3 Iterationen) samt „Hinweise der Prüfer“; die drei Entscheidungen des Herausgebers stehen am Anfang des Kommentars. Zwei Sätze der Lösung gelten laut Hinweisen anders (Pixelgrenze, Fail-closed-Satz zu JPEG). Offen beim Herausgeber: Pixelgrenze 50 000 000 oder knapp über 8192 × 6144 (ohne Antwort 50 000 000). Die Nebenbefunde #704 und #705 sind eigene Issues und nicht Teil. Kein Matrix-Ablauf geändert, also kein `tool/e2e.sh`; iOS und Android sind Plattform-Pflichtschritte |
| 13 | #681 | `fix/681-kassenbuch-summen-in-sql` | Lösungskommentar vom 06.12.2026 (2 Iterationen). Drei Aussagen der Lösung sind laut „Hinweise der Prüfer“ ungenau und gehören nicht wörtlich in den Nachtrag zu E-113. **Migration: nächste freie Nummer** (heute v11); vor #604 umsetzen, weil #604 ebenfalls eine Migration braucht. Der Sync ist ein Matrix-Ablauf: mit belegtem `tool/e2e.sh` `Closes #681`; `Refs #681` nur, wenn der Lauf aus einem Grund außerhalb der Änderung nicht läuft. **Vorher klären:** Das Issue steht im Milestone „Release v1.3“, die Schemaänderung war für 1.3.0 ausgeschlossen |
| 14 | #604 | `feat/604-ferien-urlaub-daten`, darauf gestapelt `feat/604-ferien-urlaub-oberflaeche`, `feat/604-ferien-urlaub-freigabe` | Lösung in zwei Kommentaren vom 06.12.2026 (Teil 1 und 2, 8 Iterationen); Entscheidungen 1 bis 15 des Herausgebers in den Kommentaren. Drei gestapelte PRs (Abschnitt L): PR 1 und 2 mit `Refs #604` und ausgeschaltetem Schalter; **PR 3 mit der Freigabe entsteht erst mit E2E-Beleg** (Entscheidung 10) und braucht das neue Standdatum der Datenschutzerklärung vom Herausgeber. Migration und E-116: jeweils die nächste freie Nummer, nach #681. Vier Stellen der Lösung gelten laut „Hinweise der Prüfer“ anders (`markPublished` mit `deleted`, `roleOf` statt `isModerator`, `timeOffEnabled`, eine bekannte Grenze). Offen beim Herausgeber: Löschen eines entfernten Urlaubs durch den Besitzer, „Keine Termine“ in der Wochenansicht, Milestone |

Die Zeilen 12 bis 14 sind am 06.12.2026 ergänzt; ihre Lösungen nennen ebenfalls den Stand `main` @ `0e2a4a02`.

## Auftragstext

Auftrag: GitHub-Issue #<NR> umsetzen. Vollständigen QG-Ablauf bis einschließlich Commit fahren.

Ausgangslage
- Die Lösung ist von zwei unabhängigen Agenten geprüft (beide OK) und steht als Kommentar im Issue: `gh issue view <NR> --comments`. Sie ist Anforderungs- und Entwurfsgrundlage (Ursache, Änderung je Datei, Tests, Risiken, Ausgeschlossenes, Hinweise der Prüfer). Der Kommentar nennt den Stand `main` @ `0e2a4a02`; ist `main` inzwischen weitergelaufen, Zeilenangaben vor der Umsetzung am aktuellen Stand prüfen.
- Der Arbeitsbaum enthält fremde, unversionierte Dateien (`User E2E Test Report/…`, `test/ui/enter_submits_test 2.dart`): nicht anfassen, nicht stagen. Nie `git add -A`.

Regeln
- Branch `<BRANCH>` ab aktuellem `main` (`git fetch` vorher).
- Bestehende Tests nicht abschwächen. Kein Release, kein Merge, keine Geheimnisse.
- Regressionstest rot ohne und grün mit dem Fix. Pflicht: `flutter analyze`, `flutter test`; `tool/e2e.sh` bei Matrix-Abläufen Pflicht (Docker ist verfügbar, seit 12.12.2026; Ablauf und Ausnahmen: Abschnitt „E2E mit Docker“ in `docs/qg-auftraege-release-1.3.md`).
- Danach nach CLAUDE.md Schritt 5 und 6: Testplan-Agent, getrennter Tester-Agent, PR mit `Closes #<NR>` (bei #675, #681 und #682 `Refs` nur, wenn `tool/e2e.sh` aus einem Grund außerhalb der Änderung nicht läuft), CI abwarten, Ergebnis im Issue vermerken.

Bericht am Ende: Stand des QG-Runs (Stufe, Iterationen je Gate), Commit-SHA, `git show --stat`, Rot- und Grün-Beleg mit Befehl und Ergebniszeile, Ergebniszeilen von `flutter analyze` und `flutter test`, Abweichungen von der Lösung im Issue, nicht Ausgeführtes.

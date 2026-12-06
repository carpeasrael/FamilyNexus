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
| 7 | #675 | `fix/675-kontakte-hinweise` | Punkte 2 bis 5 (zwei Lösungskommentare im Issue: der lange für 3 bis 5, der vom 05.12.2026 für 2; Punkt 1 ist nach #703 ausgelagert). `inviteToGroup` ist ein Matrix-Ablauf: mit belegtem `tool/e2e.sh` PR mit `Closes #675`, ohne Docker `Refs #675` |
| 8 | #664 | `fix/664-flatpak-flutter-3-50-1` | sha256 von `flutter_linux_3.50.1-stable.tar.xz`: `4ad17fc8462fbcef2ba19ff4a78c0a16b7147fde1add8578e267ea62cdb92678` (steht auch im Issue) |
| 9 | #682 | `fix/682-lesebestaetigung-wartet-auf-a` | reine Teständerung; ohne Docker kein E2E-Beleg, dann PR mit `Refs #682` |
| 10 | #563 | `feat/563-export-format`, darauf gestapelt `feat/563-uebersicht-verschluesselt`, `docs/563-exportunterlagen` | drei gestapelte PRs (Abschnitt 10 im Issue-Kommentar); vor PR 1 Nachweis nach STD-SEC-09 für `cryptography` 2.9.0 im Issue belegen; neue Abhängigkeit vom Herausgeber am 05.12.2026 freigegeben; PR 3 zusammen mit #684 |
| 11 | #702 | `fix/702-release-gate-bilder` | Entscheidungen des Herausgebers vom 05.12.2026 stehen im Issue (zweiter Kommentar): PR mit `Closes #702`, Zwilling sperrt, kein Windows-Schritt in `dart.yml`. `docs/release-e2e/README.md` **nicht anfassen**: Der Herausgeber trägt den Text selbst ein (geschützter Pfad); im PR nennen, ob der Eintrag auf `main` ist. Hinweise der Prüfer umsetzen (`od`-Prüfung, Abfang bei `git hash-object`, drei fehlende Tests). Prototyp von Skript und Test: `docs/qg-auftrag-702/` (nur Vorlage, nicht committen) |

## Auftragstext

Auftrag: GitHub-Issue #<NR> umsetzen. Vollständigen QG-Ablauf bis einschließlich Commit fahren.

Ausgangslage
- Die Lösung ist von zwei unabhängigen Agenten geprüft (beide OK) und steht als Kommentar im Issue: `gh issue view <NR> --comments`. Sie ist Anforderungs- und Entwurfsgrundlage (Ursache, Änderung je Datei, Tests, Risiken, Ausgeschlossenes, Hinweise der Prüfer). Der Kommentar nennt den Stand `main` @ `0e2a4a02`; ist `main` inzwischen weitergelaufen, Zeilenangaben vor der Umsetzung am aktuellen Stand prüfen.
- Der Arbeitsbaum enthält fremde, unversionierte Dateien (`User E2E Test Report/…`, `test/ui/enter_submits_test 2.dart`): nicht anfassen, nicht stagen. Nie `git add -A`.

Regeln
- Branch `<BRANCH>` ab aktuellem `main` (`git fetch` vorher).
- Bestehende Tests nicht abschwächen. Kein Release, kein Merge, keine Geheimnisse.
- Regressionstest rot ohne und grün mit dem Fix. Pflicht: `flutter analyze`, `flutter test`; `tool/e2e.sh` nur bei Matrix-Abläufen (auf diesem Rechner läuft derzeit kein Docker: dann als nicht getestet vermerken).
- Danach nach CLAUDE.md Schritt 5 und 6: Testplan-Agent, getrennter Tester-Agent, PR mit `Closes #<NR>` (bei #675 und #682 ohne E2E-Beleg `Refs`), CI abwarten, Ergebnis im Issue vermerken.

Bericht am Ende: Stand des QG-Runs (Stufe, Iterationen je Gate), Commit-SHA, `git show --stat`, Rot- und Grün-Beleg mit Befehl und Ergebniszeile, Ergebniszeilen von `flutter analyze` und `flutter test`, Abweichungen von der Lösung im Issue, nicht Ausgeführtes.

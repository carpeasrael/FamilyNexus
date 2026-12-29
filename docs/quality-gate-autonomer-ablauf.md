# Quality-Gate: autonomer Ablauf (Orchestrator, headless)

Stand: 2026-12-22. Ziel: Der Orchestrator holt ein Issue, analysiert, implementiert, testet, committet, pusht, legt den PR an und nimmt das nächste Issue. Der Merge bleibt beim Menschen (`CLAUDE.md`).

## Was die Infrastruktur erlaubt (`.quality/bin/qg.mjs`)

- Der Orchestrator darf `init`, `tier`, `req` (auch `lock`), `design` (auch `reopen`), `stage`, `checks`, `gate`, `escalate`, `finalize`, `status`, `metrics`, `abort` (`ORCH_QG_CMDS`).
- Er darf Shell, `git` und `gh` (Option B). Gesperrt bleiben `--no-verify`, `--amend`, `git commit -a/-n/-i/-o`, Commit mit Pfadangaben, Force-Push, `core.hooksPath`, Netzwerkwerkzeuge (`curl`, `ssh`, …) und Schreibzugriffe auf `.quality/`, `.claude/`, `.githooks/`.
- `git commit` prüft vor dem Commit `verifyStaged()`: Der Hash des gestagten Diffs muss dem `gate.stand` des Runs entsprechen. Der Git-Hook selbst steht auf `warn` (`.quality/config.json`, `gitHook.mode`).

## Was den headless Lauf heute stoppt (`.claude/settings.json`)

`permissions.ask` enthält `qg req`, `qg design`, `qg abort`, `git commit` und `git push`. Ein headless Lauf (`claude -p`) kann diese Rückfragen nicht beantworten und bricht an der Stelle ab. `gh:*`, `git add:*`, `flutter test/analyze` und die übrigen `qg`-Befehle sind erlaubt. Das ist eine bewusste Sicherung (Freigabe der Anforderungen, Commit, Push). Autonomie heißt deshalb: **Der Mensch verschiebt diese fünf Einträge einmalig von `ask` nach `allow`.** Zusatzrechte per `--allowedTools` blockiert die Sicherheitsprüfung von Claude Code, ein Agent ändert die Datei nicht selbst.

Empfohlen: `git commit`, `git push` und `qg req`/`qg design` nach `allow` (der Guard und `verifyStaged` prüfen Commits weiter), `qg abort` bleibt `ask`. Deny-Regeln (Force-Push, `--no-verify`, `--amend`, `git reset --hard`, `git config`) bleiben.

## Regeln für einen Commit, der durchgeht

1. **Ein Commit je Run.** Code, Tests, Dokumente (`docs/ENTSCHEIDUNGEN.md`, Testplan) und `.quality/runs/<run>/` liegen zusammen im Commit. `verify-commit` in der CI sucht die `gate.json` nur im eigenen Commit.
2. **Nur Dateien des Runs stagen**, nie `git add -A`. Der Prüfstand-Hash umfasst alles außer `.quality/runs` und `.quality/state`; jede Zusatzdatei bricht ihn.
3. **Keine geschützten Dateien im selben Run:** `.quality/**`, `.claude/**`, `.githooks/**`, `.gitleaks.toml`, Lint-/Test-/Build-Konfiguration, Workflows. Braucht ein Issue eine solche Änderung, bleibt es beim Menschen.
4. **Dateien, die Tests beschreiben, liegen in `testGlobs`**; sonst darf der Implementierer sie nicht schreiben. Die Konfiguration ändert der Mensch.
5. **gitleaks:** Die Ausnahme für `"key"` in `evidence/checks-*.json` steht in `.gitleaks.toml`. Schlägt der Commit still fehl, die Ausgabe in eine Datei umleiten und lesen. Nachweise nie aus dem Index nehmen, um durchzukommen.

## Commits ohne Issue-Lauf bleiben beim Menschen

`commitGuard` lässt `git commit` aus einer Claude-Sitzung nur im Rahmen eines aktiven Runs zu (`verifyStaged`). Konfigurations- und Dokumentations-Commits ohne Run (z. B. `.gitleaks.toml`, `.claude/settings.json`, `.quality/**`) setzt der Mensch im Terminal (`!`); der Git-Hook steht auf `warn`. Eine Ausnahme im Guard wurde am 2026-12-22 bewusst nicht eingeführt (Entscheidung des Herausgebers): Die Rolle `human` gilt auch für die Hauptsitzung, eine Ausnahme würde also auch Claude erlauben.

## Schleife je Issue

1. `gh issue list --state open --milestone <aktuell>`; Abhängigkeiten klären; Issue samt Kommentaren lesen.
2. Nur Code-lösbare Issues. Gerät, Konto, Apple, Testperson: im Issue kommentieren, am Ende melden, weiter zum nächsten.
3. Branch `fix/<nr>-<thema>` ab aktuellem `main`.
4. `qg init`, Anforderungen, `req lock --approved-by "qg-orchestrator (Auftrag des Herausgebers)"`, Design und Tests, `qg stage`, `qg checks`, Freigabe zur Implementierung, Implementierung, Code-Gate, `qg finalize`.
5. `git add <eigene Pfade> .quality/runs/<run>`; `git commit` (Pre-Hook und Guard prüfen; Fehlermeldung lesen, nicht umgehen).
6. Push: `GIT_TERMINAL_PROMPT=0 git push git@github.com:carpeasrael/FamilyNexus.git <branch>` (HTTPS scheitert in der Shell).
7. PR mit `Closes #<nr>` bzw. `Refs #<nr>`, CI abwarten (`gh pr checks`), Ergebnis im Issue vermerken. **Nicht mergen.**
8. Nächstes Issue. Baut es auf einem offenen PR auf: Branch stapeln und im PR nennen.

## Anhalten und melden (keine Umgehung)

- Nach 11 Iterationen ohne Einigung (`qg escalate` ab 5/8), bei Konflikten mit geschützten Dateien, bei roter CI aus unklarem Grund, bei nicht belegbaren Schritten (z. B. `tool/e2e.sh` ohne Docker).
- Bleibt ein Issue hängen, mit dem nächsten weitermachen, wenn es nicht davon abhängt.

## Auftragsvorlage (headless)

```
env -u CLAUDE_EFFORT CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0 nohup claude -p --agent qg-orchestrator \
  --permission-mode acceptEdits --output-format text < build/qg-input/auftrag-autonom.txt \
  > build/qg-input/orch-autonom.log 2>&1; echo EXIT=$? >> build/qg-input/orch-autonom.log
```

Inhalt von `auftrag-autonom.txt`: Milestone oder Issue-Liste, „Arbeite den Ablauf in docs/quality-gate-autonomer-ablauf.md je Issue ab“, „req lock mit dem oben genannten Freigebenden“, „kein Merge, kein Release, keine Geheimnisse“, „bei Blockade anhalten und melden“.

## Offene Voraussetzungen (einmalig, Mensch)

1. `.gitleaks.toml` auf `main` bringen (ohne Gate-Lauf). Bis dahin scheitert jeder Commit mit Nachweisen.
2. Die fünf `ask`-Einträge oben nach `allow` verschieben. Ohne das bricht der Orchestrator bei `req lock` ab.
3. Einen Probelauf mit einem kleinen Issue starten und das Ergebnis prüfen, bevor mehrere Issues am Stück laufen.

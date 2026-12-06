Auftrag: GitHub-Issue #576 umsetzen („App-Sperre entsperrt ohne Abfrage, sobald Windows Hello vorübergehend oder per Richtlinie nicht verfügbar ist“). Vollständigen QG-Ablauf bis einschließlich Commit fahren.

Ausgangslage
- Branch `main` ist aktuell. Der Arbeitsbaum enthält fremde, unversionierte Dateien (`User E2E Test Report/…`, `test/ui/enter_submits_test 2.dart`): nicht anfassen, nicht stagen. Nie `git add -A`.
- Die Lösung ist von zwei unabhängigen Agenten geprüft (beide OK) und steht als Kommentar im Issue: `gh issue view 576 --comments`. Sie ist Anforderungs- und Entwurfsgrundlage (Ursache, Änderung je Datei, Tests, Risiken, Ausgeschlossenes, „Hinweise der Prüfer für die Umsetzung“).
- Kurzfassung: `LocalDeviceAuth.lockAbsent()` (`lib/data/platform/device_auth.dart`) wertet unter Windows jedes „nicht Available“ als „keine Gerätesperre“. Neu: `lockAbsent(String reason)`, benannte Parameter `LocalDeviceAuth({LocalAuthentication? auth, bool? windows})`; unter Windows zählt nur `LocalAuthException` mit `noBiometricsEnrolled` als abwesend, alles andere hält gesperrt. `app_lock_controller.dart` reicht `reason` durch und setzt `_authenticating` schon vor `lockAbsent` (Prüferhinweis, mit Test). `test/support/fake_device_auth.dart`: Signatur. Neuer Test `test/data/platform/device_auth_test.dart` (rot ohne, grün mit Fix; Rot-Beleg wie im Issue beschrieben). Doku: Nachtrag zu E-17 in `docs/ENTSCHEIDUNGEN.md`, Windows-Schritt und Android-Schritt zu #549 in `User E2E Test/Testplan_FamilyNexus.md`, Zeile in `User E2E Test/Codetestplan_Offene_Issues.md`.

Regeln
- Branch `fix/576-windows-hello-sperre` ab aktuellem `main`.
- Bestehende Tests nicht abschwächen. Kein Release, kein Merge, keine Geheimnisse.
- Pflicht: `flutter analyze`, `flutter test`. Kein Matrix-Ablauf, also kein `tool/e2e.sh`.
- Danach nach CLAUDE.md Schritt 5 und 6: Testplan-Agent, getrennter Tester-Agent, PR mit `Closes #576`, CI abwarten, Ergebnis im Issue vermerken.

Bericht am Ende: Stand des QG-Runs (Stufe, Iterationen je Gate), Commit-SHA, `git show --stat`, Rot- und Grün-Beleg des Regressionstests mit Befehl und Ergebniszeile, Ergebniszeilen von `flutter analyze` und `flutter test`, Abweichungen von der Lösung im Issue, nicht Ausgeführtes.

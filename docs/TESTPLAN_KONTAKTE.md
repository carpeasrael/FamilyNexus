# Testplan: Kontakte und Gruppen außerhalb der Familie

Stand: 2026-11-30 · Issue #119, Phase K6 · Entscheidung E-114, Sicherheitsabweichung SA-14 · Konzept `docs/KONTAKTE.md` (§13, §14)

**Der Bereich ist im Code eingeschaltet** (`ContactFlags.enabled == true`, Freigabe-PR als Draft; für Nutzer standardmäßig aus, sie schalten ihn selbst ein). Dieser Plan hält fest, was im Code belegt ist, was nur auf Geräten, mit echten Konten oder auf mehreren Servern belegbar ist (Release-Gate) und was die Freigabe (Herausgeber) noch entscheiden muss. **Was hier nicht ausgeführt wurde, gilt als nicht getestet**, nie als bestanden.

## 1. Testumgebungen

| Kürzel | Umgebung | Ausführung |
|---|---|---|
| **U** | Unit-Tests (Domäne, reine Entscheidungen, Quelltextwächter) | `flutter test` |
| **F** | Fake-Matrix und Widget-Tests (`test/support/fake_matrix.dart`) | `flutter test` |
| **G** | Gateway-Harness: echtes `SdkMatrixGateway` gegen nachgestellten Homeserver (`test/data/book_gateway_sync_test.dart`) | `flutter test` |
| **S** | lokaler Synapse (Docker) mit echter vodozemac-Bibliothek, nur Testkonten | `tool/e2e.sh` (Dateien mit `FN_E2E=1`) |
| **P** | Plattform-Pflichtschritt: Gerät, Screenreader, Schriftgrößen, matrix.org mit Testkonten, zwei Homeserver | Release-Gate (`docs/release-e2e/<Version>.md`) |
| **M** | Matrix-Gegenstelle (Element, FluffyChat) | manuell, Abschnitt 5 |

Ergebnis: ✅ im Code belegt · ⏳ nicht getestet (nicht ausführbar oder nur Release-Gate) · ➖ nicht belegt (Lücke, ehrlich benannt).

## 2. Abnahmekriterien V1.4 (`docs/KONTAKTE.md` §14)

Pflichtteil bei jeder Änderung: `flutter analyze` (keine Fehler, keine Warnungen, keine neuen Infos), `flutter test` (Gesamtsuite), `dart run tool/check_lib_size.dart`.

| Nr. | Kriterium | Schritt / Befehl | Erwartung | Code-Test oder Plattform-Pflichtschritt | Stand |
|---|---|---|---|---|---|
| 1 | Nach dem Update ohne Einschalten wie 1.2.1 | `flutter test test/architecture_contacts_test.dart test/features/chat_contacts_test.dart test/data/book_invitation_test.dart` | Kontaktdienste entstehen nur hinter der Sperre, Einladungen Fremder wirken nicht, Chat-Tab unverändert | U, F, G | ✅ |
| 2 | Person ohne Familie auf anderem Konto hinzufügen, mit jedem Matrix-Client antworten | `flutter test test/data/contact_sync_test.dart`; E2E „Kontakt ohne Familie“ | Anfrage, Annahme, Einzelchat; Antwort aus anderem Client | U, F, G ✅; E2E S ⏳; Interop M ⏳ (Abschnitt 5) | teilweise |
| 3 | Einladungen Fremder erst nach Einschalten und Tipp, Blockierte unsichtbar | `flutter test test/domain/conversation_policy_test.dart test/security/contact_penetration_test.dart` | Fall 7 und 8 (Abschnitt 3) | U ✅; Gateway-Verhalten ➖ | teilweise (Einheitenebene) |
| 4 | Kontakt erhält keine Termine, Zusagen, Einkaufs- und Aufgabenereignisse, keinen Online-Status, keine Angaben zur Familie | `flutter test test/security/contact_penetration_test.dart test/architecture_i3_test.dart` und `flutter test test/data/book_gateway_sync_test.dart --plain-name "Pen-Test I4"`; E2E „Familiendaten erreichen Kontakte nie“ | kein Sendeweg mit Gesprächskennung (I3); Presence nur von beigetretenem Mitglied (I4) | U, G ✅; E2E am Empfängerkonto S ⏳ | teilweise |
| 5 | Ereignisse von Kontakten ändern Kalender, Einkauf, Aufgaben, Status nicht | `flutter test test/data/book_gateway_sync_test.dart --plain-name "Pen-Test I4"` | im Kontakt- und Gruppenraum kein Signal, im Familienraum (Kontrollfall) schon | G ✅ (Wächter gegen Verdrahten, siehe Fall 1) | teilweise (Gateway-Ebene) |
| 6 | Unverschlüsselte Räume nie, Kontakte ohne Cross-Signing „nicht erreichbar“ | `flutter test test/domain/conversation_policy_test.dart test/security/contact_penetration_test.dart`; E2E „ohne Cross-Signing“ | Fall 5; `peerNotReachable` | U ✅; E2E S ⏳ | teilweise |
| 7 | Gruppe mit drei Konten auf zwei Servern: Text, Antworten, Reaktionen, Anhänge | E2E „Gruppe“ (ein Server); zwei Server: Plattform-Pflichtschritt | | G ✅ (Harness); S ⏳; zwei Server P ⏳ | offen (Release-Gate) |
| 8 | Entfernte Person kann Späteres nicht entschlüsseln, neu Eingeladene nichts Früheres | E2E „Entfernen sperrt aus“ | | G ✅ (Schlüsselwisch); S ⏳; P ⏳ | offen (Release-Gate) |
| 9 | Gruppeneinladung nie als Familieneinladung | `flutter test test/security/contact_penetration_test.dart test/data/book_invitation_test.dart`; E2E (`join_rules` im Einladungszustand) | Fall 6 | U, G ✅; Beleg gegen echte Server S/P ⏳ | teilweise |
| 10 | Sperre durch Moderatoren schaltet den Bereich beim Mitglied ab, nur von Moderatoren annehmbar | `flutter test test/domain/member_policy_codec_test.dart test/domain/member_policy_rules_test.dart test/domain/member_policy_service_test.dart test/data/contact_sync_member_policy_test.dart` und die K5-Tests im Gateway-Harness | | U, F, G ✅; Zustellung zwischen zwei Geräten S ⏳ (E2E „Sperre“), P ⏳ | teilweise |
| 11 | Entwürfe je Gespräch getrennt, Kennzeichnung zweisprachig, für Screenreader | `flutter test test/features/chat_contacts_test.dart` | | F ✅; TalkBack/VoiceOver P ⏳ | teilweise |
| 12 | Keine Matrix-IDs oder Inhalte im Log, Datenauskunft nennt die neuen Räume | `flutter test test/security/contact_log_test.dart test/architecture_contacts_test.dart` | | U, F ✅ | ✅ |

## 3. Pen-Test-Einstufung (K6, `test/security/contact_penetration_test.dart`)

Jeder Test hat einen **Kontrollfall am echten Produktionscode** (dieselbe Eingabe über den zulässigen Pfad löst die Wirkung aus); die Mutationsprobe (Schutz kurz entfernen, Test rot, zurücknehmen) steht im PR-Text von K6.

| # | Fall | Ebene | Kontrollfall | Stand |
|---|---|---|---|---|
| 1 | Anwendungsereignisse (Kalender, Einkauf, Aufgaben, Thema, Geburtstag, Avatar, Sperre) im Kontakt- und Gruppenraum | G: `book_gateway_sync_test.dart` „Pen-Test I4 (K6)“; U: Typenliste in `contact_penetration_test.dart`; Wächter `architecture_contacts_test.dart` | derselbe Typ im Familienraum erzeugt ein Signal. **Ehrlich:** der Schutz ist, dass `_scanForSignals` nur auf Familien- und privater Zeitleiste verdrahtet ist (nicht auf Kontakt- und Gruppenzeitleisten); der Test ist ein Wächter gegen späteres Verdrahten, kein „Filter entfernen, Test rot“ | ✅ (Wächter) |
| 2 | `event_ref` in Kontakt- oder Gruppennachricht | U: `ChatMapper` (`allowEventRefs`) | `allowEventRefs: true` zeigt die Terminkarte | ✅ Mapper-Ebene; Gateway-Rendering ➖ (nur Wächter `event_ref_wiring_test.dart`) |
| 3 | Online-Status als To-Device von Kontakt, unverschlüsselt, Mitglied unverschlüsselt | U: `PresenceIntake.accepts` über alle Kombinationen (Entscheidung herausgelöst, Verhalten unverändert) | Mitglied, verschlüsselt: angenommen | ✅ Entscheidung; Eingang selbst (SDK-To-Device) ➖ (kein Harness, `gateway_phase6_e2e_test` S ⏳) |
| 4 | gefälschter `contact`-Datensatz (fremder Absender, Familienraum) | U: `ContactSignalScan.accepts` | eigener Absender, privater Raum: angenommen | ✅ |
| 5 | unverschlüsselter Raum, auf drei vergrößerter Zweierraum | U: `ConversationPolicy.classify` | verschlüsselter Zweierraum: `contactDirect` | ✅ Einstufung; Senden im Gateway ➖ |
| 6 | Gruppeneinladung ohne Familie | U: `classify`; G: `book_invitation_test.dart` | `knock`: Familieneinladung | ✅ |
| 7 | Fremdeinladung bei ausgeschaltetem Bereich | U: `classify` | eingeschaltet: Anfrage | ✅ Einheit; Gateway ➖ (Widget-Test `chat_contacts_test` bleibt) |
| 8 | blockierter Absender (Einzelchat, Anfrage, Gruppenanfrage) | U: `classify` | nicht blockiert: Anfrage | ✅ Einheit; Gateway ➖ |
| 9 | feindliche Kennungen (Steuerzeichen, Bidi, Überlänge, Raum-ID, fremde Hosts) | U: `ContactId.parse` | gültige Kennung: angenommen | ✅ |
| I3 | kein Sendeweg für Familiendaten nimmt `threadId` oder `roomId` | U: `test/architecture_i3_test.dart` (Allowlist der `MatrixGateway`-Schnittstelle) | Gegenprobe mit erfundener Methode | ✅ Schnittstelle; Implementierung durch andere Parameternamen ➖ |

**„Nicht belegt“ zählt nie als bestanden.** Die Lücken stehen im Release-Gate.

## 4. E2E gegen lokalen Synapse (`test/e2e/gateway_contacts_e2e_test.dart`)

Datei geschrieben, analysiert und gegen den lokalen Synapse ausgeführt (Stand unten); Muster `FN_E2E` aus `e2e_support.dart` (ohne die Variable übersprungen, `flutter test` bleibt ohne Docker grün). Umfang: Kontakt ohne Familie; Einzelchat verschlüsselt (der Server liefert `m.room.encrypted`); Familiendaten erreichen Kontakte nie; Kontakt ohne Cross-Signing; Gruppe mit Einladungszustand und Entfernen; Sperre durch Moderatoren. Nicht abgedeckt: zwei föderierte Homeserver (F5), Geräte.

Ausführung: `tool/e2e.sh` (Docker Desktop, `cargo`, danach `FN_E2E=1 FN_VOD_LIB=/tmp/vod-target/release/ flutter test test/e2e/gateway_contacts_e2e_test.dart --concurrency=1`).

**Stand: ✅ ausgeführt (2026-11-30, lokaler Synapse, echte vodozemac-Bibliothek).** Erster Lauf von `tool/e2e.sh` (ganze E2E-Suite): 124 bestanden, 1 fehlgeschlagen (Gruppen-Test dieser Datei: `GatewayException(groupBusy)` beim Senden nach `removeFromGroup`). Ursache im Test, nicht im Gateway: nach dem Entfernen hält das Gateway das Senden (`removing`), bis der Weggang im Raum sichtbar ist, die Momentaufnahme der Liste (`sendLock`) zeigte schon „frei“. Der Test wartet jetzt vor dem ersten Senden auf freie Gruppe und wiederholt das Senden nach dem Entfernen bei `groupBusy` (60 s Obergrenze); die Aussage (C liest die neue Nachricht nicht) bleibt unverändert. Danach `FN_E2E=1 FN_VOD_LIB=/tmp/vod-target/release/ flutter test test/e2e/gateway_contacts_e2e_test.dart --concurrency=1` dreimal hintereinander: je `+5: All tests passed!`.

| Testfall | Befehl | Ausgabe | Ergebnis |
|---|---|---|---|
| alle fünf (Kontakt ohne Familie, ohne Cross-Signing, Familiendaten erreichen Kontakte nie, Gruppe, Sperre durch Moderatoren) | siehe oben | `00:18 +5: All tests passed!` (3 Läufe) | ✅ |
| Wiederhinzufügen nach Weggang des Gegenübers (#647): B verlässt den Raum, A entfernt und fügt B wieder hinzu ⇒ neuer Raum, B erhält eine Anfrage für den neuen Raum, A hat den alten verlassen | `tool/e2e.sh` bzw. `FN_E2E=1 FN_VOD_LIB=/tmp/vod-target/release/ flutter test test/e2e/gateway_contacts_e2e_test.dart --concurrency=1` | ganzer Lauf `tool/e2e.sh` am 2026-12-03 auf `9203a317` und erneut am 2026-12-04 auf `0a8ce26a` (nach dem Merge von `main`): je `+126: All tests passed!`; Einzellauf dieses Tests ohne Fix rot (Zeile 115, „nie der Raum, den B verlassen hat“), mit Fix grün | ✅ |

Der Fall #647 belegt gegen Synapse auch, dass `m.direct` den Weggang des Gegenübers überlebt, und das echte `leave`. Nicht abgedeckt: Wiederhinzufügen direkt nach einem Neustart (Lazy Loading, Mitgliedszustand `unknown`); das ist ein Plattform-Pflichtschritt (Abschnitt 6, „Neustart, dann Wiederhinzufügen“).

Die Gateway-Lücken der Pen-Tests (Fälle 2, 3, 5, 7, 8) bleiben ➖; die E2E-Datei deckt sie nicht ab.

**Gesamtlauf auf dem Freigabe-Stand (2026-11-30, Branch `feat/119-freigabe-kontakte`, `ContactFlags.enabled = true`):** `tool/e2e.sh` komplett (OAuth-Teil der Gateway-Tests, danach alle Dateien unter `test/e2e` mit `FN_E2E=1 FN_E2E_PASSWORD_VARIANTS=1 --concurrency=1`): `07:26 +125: All tests passed!`, kein Fehlschlag, Exit 0. Das bleibt eine Einzelbeobachtung auf dem lokalen Synapse (ein Server); zwei Server, matrix.org und Geräte bleiben Release-Gate.

## 5. Interop (Release-Gate, nicht durch Agenten ausführbar)

Element Web (Docker `vectorim/element-web`, Konfiguration auf den lokalen Synapse) oder FluffyChat gegen `tool/synapse/up.sh` mit zwei Testkonten; matrix.org nur mit Testkonten des Herausgebers.

1. Element schreibt FamilyNexus an: Anfrage, Annahme, Antwort verschlüsselt in beide Richtungen.
2. FamilyNexus lädt das Element-Konto ein.
3. Gruppe mit drei Konten.
4. Emoji-Vergleich beidseitig (B8).
5. Element-Konto ohne Cross-Signing: „nicht erreichbar“ (B5).
6. Entfernen aus der Gruppe: neue Nachrichten sind für die entfernte Person unlesbar.
7. Element sendet einen `event_ref`-ähnlichen Inhalt: keine Terminkarte.

**Stand: ⏳ offen.** Jeder Schritt braucht Screenshots für `docs/release-e2e/<Version>.md`.

## 6. Plattform-Pflichtschritte (Release-Gate)

Je Plattform (Android, iOS, macOS, Linux, Windows, Web), mit Screenshots: Kontakte einschalten und ausschalten, Anfrage annehmen und blockieren, Gruppe anlegen und verwalten, Sperre durch Moderatoren auf zwei Geräten, Schriftgröße 200 % und Querformat ohne Überlauf, TalkBack und VoiceOver. Die einzelnen Schritte stehen in `User E2E Test/Checkliste_Geraetenachtests.md` (Einträge „#119 K3 bis K6“).

**Neustart, dann Wiederhinzufügen (#647), mit zwei Konten A und B, Screenshots je Schritt:** (1) A fügt B hinzu, B lehnt die Anfrage ab oder verlässt den Raum; bei A steht der Kontakt auf „nicht gesendet“. (2) A beendet die App und startet sie neu (Lazy Loading: Der Mitgliedszustand von B im alten Raum ist zunächst unbekannt). (3) A tippt „Erneut senden“ bzw. entfernt B und fügt B wieder hinzu. Solange das `leave` von B nicht bekannt ist, liefert der Aufruf noch den alten Raum und der Kontakt bleibt „nicht gesendet“ (das Nachladen läuft je Raum höchstens einmal je Minute). (4) A tippt „Erneut senden“ erneut, bei Bedarf nach einer Minute: Sobald das `leave` bekannt ist, legt die App den neuen Raum an; B erhält eine neue Anfrage, bei A wechselt der Kontakt auf „wartet“. Erwartung: kein Dauerhänger; der alte Raum taucht bei A nirgends mehr auf. Per Code-Test und E2E nicht belegt (Abschnitt 4).

## 7. Freigabe (Herausgeber)

Nicht Teil von K6, keine Marke. Reihenfolge im Freigabe-PR, mit `Closes #119` (E-114, K6-Eintrag):

1. Altersfreigabe und Zielgruppe entschieden (`docs/STORE.md`, Entwurf `store/drafts/1.3.0-kontakte/STORE.md.contacts.md`, entfällt seit #709 (Dateien und Tests nicht mehr im Repository)).
2. Datensicherheit und Datenschutzkennzeichen neu bewertet („Kontakte (Adressbuch)“ bleibt nein).
3. Richtlinie 1.2 (Meldeweg, Kontaktstelle) bewertet; die Meldung geht an den Betreiber des **eigenen** Homeservers (E-48), nicht an den Herausgeber.
4. Entwürfe aus `store/drafts/1.3.0-kontakte/` übernommen; `test/store/contacts_drafts_test.dart` im Zweig `ContactFlags.enabled == true` grün (entfällt seit #709 (Dateien und Tests nicht mehr im Repository)).
5. Claim-Tests nach der Übernahme grün (`test/l10n/*_claims_test.dart`, `metadata_claims_test`, `release_notes_test` und `privacy_policy_parity_test` (beide: entfällt seit #709 (Dateien und Tests nicht mehr im Repository)): Datum und Zahlen); Datum der Datenschutzerklärung (de und en) angepasst.
6. `test/features/privacy_sections_test.dart` und `privacy_platform_test.dart` für `enabled == true` angepasst (neue Sektion, Reihenfolge).
7. `ContactFlags.enabled = true`; Textwächter `test/architecture_contacts_test.dart` bewusst angepasst; die sechs Marken in `docs/ENTSCHEIDUNGEN.md` stehen.
8. Version 1.3.0 (`pubspec.yaml`, `lib/app/app_version.dart`, `app_version_test.dart`), Build-Nummer.
9. `release-review` und `docs/release-e2e/<Version>.md` mit Screenshots je Plattform.
10. `docs/OFFEN.md` (Zeile „Gruppenchats außer dem Familienchat“) streichen; `README.md` und `Concept.md` auf „verfügbar“.
11. Plattform-Pflichtschritte (Abschnitt 6) und Interop (Abschnitt 5) abgeschlossen; E2E (Abschnitt 4) ausgeführt und eingetragen.

# Architektur (Stand Phase 6)

```
lib/
  main.dart            Start: Bootstrap, App starten; Datenlöschung (onFullReset)
  app/                 App-Widget, AppServices/AppScope (InheritedWidget), bootstrap, calendar_factory
  core/                Querschnitt: AppLog (redigiert), Kontrastberechnung, CoalescedRun (ein Lauf zur Zeit)
  domain/              Reine Dart-Logik (per Architekturtest erzwungen): Termin, Wiederholung/Occurrence,
                       Event-Codec, Konflikte, Erinnerungsplaner, Kalenderdienst, Rechte, Einladungslink,
                       Familie, Chat (inkl. Gespräche), Online-Status (Format, Auswertung), Einkaufszettel
                       (Modell, Format, Konfliktregel, Dienst), Server/Matrix-IDs, Anhangsrichtlinie,
                       Textbereinigung, Einstellungen
    storage/           Format v1 des Familienspeichers (#715): FnxFormat, StorageFormatV1, StorageNames, StorageArea;
                       Domäne S1 (nicht verdrahtet): StorageFlags, StorageItem, ManifestCodec, ManifestGuard,
                       ManifestView, StorageTree, ManifestOps, StorageKeyRing, StorageQuota, PrivacyRule, StoragePaths
  data/
    db/                SQLCipher-Datenbank, Migrationen (v1 settings, v2 Kalender, v3 Einkaufszettel, v4 Aufgabenlisten, v5 Kalender-Themen, v6 Geburts- und Gedenktage, v7 Avatar-Fotos, v8 Kassenbücher, v9 Kontakte, v10 Sperre der Kontakte durch Moderatoren, v11 Kassenbuch: Datum und Betrag als Spalten, Indizes, v12 Ferien und Urlaub), SqlEventStore, SqlShoppingStore, SqlTaskStore, SqlEventThemeStore, SqlAnniversaryStore, SqlAvatarPhotoStore, SqlCashBookStore (#311, E-113), SqlContactStore (#119, E-114), SqlMemberPolicyStore (#119, K5, E-114), SqlTimeOffStore (#604, E-121), KeyValueStore
    matrix/            MatrixGateway (Schnittstelle) + SdkMatrixGateway (matrix-SDK, vodozemac), HttpsOnlyClient,
                       ServerProbe, ChatMapper, FamilyRoomSpec
    sync/              CalendarSync, ShoppingSync, TaskSync, EventThemeSync, AnniversarySync, TimeOffSync (Signale ↔ Dienst/Gateway, Warteschlange, Resync),
                       PresenceSync (eigene Statusmeldungen nach App-Lebenszyklus und Einstellung)
    platform/          Android-Adapter hinter Schnittstellen: KeyStore, ScreenProtection, FileAccess,
                       DeviceTimeZone, ReminderScheduler, LinkSource (Deep Links), DeviceAuth (App-Sperre)
    storage/           StorageCrypto (AES-256-GCM, Format v1, #715)
  features/            Präsentation: onboarding, shell, today, calendar, chat, family, security, lock,
                       settings, reminders, shopping, presence, common
  ui/                  Design-System: Tokens (AURORA), Theme, Glas-Widgets, QR-Anzeige
  l10n/                ARB-Quellen (de, en); generierter Code in l10n/gen
android/               MainActivity (FLAG_SECURE, Kanäle window/links), Manifest-Härtung, R8-Regeln
test/  integration_test/  tool/  docs/
```

## Schichten
`features` → `domain` ← `data`. Die Domäne kennt weder UI noch Datenbank noch Matrix. `features` greifen nie direkt auf
Datenbank, Schlüsselspeicher oder SDKs zu (Architekturtest); Android-spezifische Brücken liegen nur in `data/platform`
und `android/`. Für eine zweite Plattform sind nur die Adapter in `data/platform` und das Manifest zu ersetzen.

## Matrix-Anbindung
Alles geht durch `MatrixGateway`. Zusicherungen: Familienraum immer E2E-verschlüsselt (Raumversion 10, `knock`,
Power-Levels 0/50, Ersteller 100 = Administrator, in der App Moderator, E-61; einzige Ausnahme: der unverschlüsselte Raumzustand `de.inneso.familynexus.avatar`, den Mitglieder mit dem eigenen Schlüssel setzen dürfen, E-101), Senden nur bei nachweisbarer Megolm-Verschlüsselung, Rechte im Gateway **und** serverseitig,
Schlüsselweitergabe nur an cross-signierte Geräte (`ShareKeysWith.crossVerified`), Identitätsvermerke der Mitglieder,
Einladungen mit Zufalls-ID. `FakeMatrixGateway` (test/support) bildet das Verhalten für Widget-/Integrationstests nach;
`test/e2e` prüft das echte Gateway gegen Synapse.

## Kalender-Datenfluss
Termin → `CalendarService` (Regeln, Konflikte, Versionen) → `EventStore` (SQLCipher) → `CalendarSync` →
geteilt: Familienraum, privat: nur privater Raum des eigenen Kontos (Geräte-Sync); eingehend: `EventCodec`
(Format v1, Besitzer = Absender) → Dienst. Erinnerungen: `ReminderPlanner` → `ReminderScheduler` (lokal, ohne Inhalt).

## Einzelchats, Online-Status, Einkaufszettel (Phase 6)
- **Gespräche:** `MatrixGateway.threads` liefert den Familienchat (`ChatThread.familyId`) und je beigetretenem
  Mitglied höchstens einen verschlüsselten Einzelchat-Raum (`is_direct`, Megolm). Chatmethoden nehmen `threadId`
  (Standard Familienchat). Einladungen in Einzelchats werden nur von beigetretenen Familienmitgliedern automatisch
  angenommen und danach auf Megolm geprüft; andere werden ignoriert. Räume entfernter Mitglieder werden ausgeblendet
  und nicht mehr beschrieben.
- **Online-Status:** `PresenceSync` (Lebenszyklus, Einstellung) → `MatrixGateway.announcePresence` → Olm-verschlüsselte
  Gerätenachricht `de.inneso.familynexus.presence` an `encryptToDevice`-Geräte beigetretener Mitglieder. Empfang nur,
  wenn verschlüsselt angekommen und vom beigetretenen Mitglied; Auswertung in `PresenceBoard` (5 min gültig). Nur
  Arbeitsspeicher.
- **Einkaufszettel:** `ShoppingService` (Regeln, Versionen, Grenzen) → `ShoppingStore` (SQLCipher) → `ShoppingSync`
  → Familienraum (`de.inneso.familynexus.shopping`, E2EE); eingehend: `ShoppingCodec` (Format v1, `by` = Absender)
  → `ShoppingMerge`. Resync: der letzte Bearbeiter sendet seine aktiven Einträge bei neuen Mitgliedern erneut.
- **Reaktionen (E-86):** `MatrixGateway.sendReaction` → Familien- oder Einzelchat-Raum
  (`de.inneso.familynexus.reaction`, E2EE, ohne `m.relates_to`); eingehend: `ReactionCodec` (Format v1, `sender` = Absender)
  → `ChatMapper`, zusammen mit lesbaren alten `m.reaction`.
- **Avatare (E-101):** `AvatarPresets` (zwölf Kennungen) → `MatrixGateway.setMemberAvatar` → Raumzustand `de.inneso.familynexus.avatar` im Familienraum (Schlüssel = eigene Matrix-ID, nicht verschlüsselt); lesen: `avatarOf` (direktes Nachschlagen in `room.states`), Änderungsmeldung `avatarRevision`; `MemberAvatarView` in `features/family`. Freischaltung für Mitglieder bestehender Familien durch Moderator-Geräte (`avatars.dart`, liest die Power-Levels vom Server, E-60).
- **Aufgabenlisten (E-51):** `TaskService` (Rechte, Versionen, Grenzen) → `TaskStore` (SQLCipher: Listen + anfügendes Protokoll) → `TaskSync` → Familienraum (`tasklist`, `taskdone`). Der Reset ist abgeleitet: `TaskPeriod` bildet Periodenschlüssel in der Zeitzone der Liste, `TaskProgress` wertet das Protokoll für die laufende Periode aus. Oberfläche: `TasksController`, `TasksTab` (Tab „Aufgaben“, seit E-105).
- **Kalender-Themen (E-99):** `EventThemeService` (Rechte: nur Moderatoren, Grenzen: Name bis 30 Zeichen) → `SqlEventThemeStore` (Tabelle `event_themes`, Migration 5) → `EventThemeSync` → Familienraum (`de.inneso.familynexus.eventtheme`, E2EE, Format v1); eingehend: `EventThemeCodec`. Die Themen werden bei Abmeldung und Familienwechsel lokal gelöscht.
- **Geburts- und Gedenktage (E-104):** `AnniversaryService` (Rechte: jedes beigetretene Mitglied, keine Mitgliedsprüfung beim Empfang, E-40; Grenzen: Name bis 60 Zeichen, ≤ 200 aktive Personen) → `SqlAnniversaryStore` (Tabelle `anniversaries`, Migration 6) → `AnniversarySync` → Familienraum (`de.inneso.familynexus.anniversary`, E2EE, Format v1, ein Datensatz je Person mit optionalem Geburts- und Todesdatum); eingehend: `AnniversaryCodec`. Rechnung und Anzeigeregel stehen als reine Funktionen in `lib/domain/anniversary_calc.dart` (`AnniversaryCalc`, `anniversaryLines`), „heute“ kommt aus `CalendarController.today`. Anzeige im Kalender, in der Liste (`AnniversariesScreen`) und als Karte auf „Heute“; die Vorlaufzeit `anniversaryLeadDays` ist eine lokale Einstellung. Die Einträge werden bei Abmeldung, Konto löschen und Familienwechsel lokal gelöscht.
- **Ferien und Urlaub (#604, E-121, hinter der Sperre `TimeOffFlags.enabled`, derzeit aus):** `TimeOffService` (Rechte: Ferien und Entfernen nur Moderatoren, Urlaub nur der Besitzer; Grenzen je Schlüsselraum) → `SqlTimeOffStore` (Tabelle `time_off`, Migration 12, Schlüssel Art, Besitzer, `id`) → `TimeOffSync` → Familienraum (`de.inneso.familynexus.timeoff`, E2EE, Format v1); eingehend: `TimeOffCodec`. Welcher Tag in welchem Eintrag liegt, rechnet `TimeOffCalc`; der Kalender fragt `CalendarController.timeOffBetween`, die Pflege (`TimeOffScreen`, Einstellungen → Kalender) `timeOffEntries` und `ownRemovedLeaves`. Ist der Schalter aus, baut `buildCalendarController` weder Dienst noch Sync (`c.timeOff == null`). Die Einträge werden bei Abmeldung, Konto löschen und Familienwechsel lokal gelöscht.
- **Kassenbücher (#311, E-113, hinter der Sperre `CashBookFlags.enabled`):** je Buch ein eigener verschlüsselter Raum (`create`-Schlüssel `de.inneso.familynexus.book`, `history_visibility: shared`); `CashBookService` (Format, Versionen, Grenzen, Annahmeregel mit frisch gelesener Mitgliedschaft) → `CashBookStore` (SQLCipher: `cash_books`, `cash_entries`) → `CashBookSync` (Verlauf, Warteliste, Abgleich durch den Ersteller, Verlassen alter Bücher) und `CashBookReceipts` (Bon als Datei-Ereignis, Prüfung, Schwärzen) → `CashBookController` (Aufbau nur bei geänderter Gateway-Signatur, bei `onChanged` des Syncs oder nach eigener Aktion, #645) und die Bildschirme in `lib/features/cashbook/`. Datenübersicht: Raumart „Kassenbuch“. Seit v11 (#681) stehen Datum (`day`) und Betrag (`amount_cents`) je Eintrag als Spalten in `cash_entries`; Summen und die Zahl wartender Einträge entstehen in SQL ohne Dekodierung (Indizes `cash_entries_day`, `cash_entries_pending`).

## Einrichtung und Kontoanlage (E-55–E-57)
- `features/onboarding/onboarding_screen.dart` ist der Rahmen mit drei Wegen (`OnboardingPath`) und der Schrittanzeige je Weg;
  die Schritte sind eigene Widgets: `WelcomeStep`, `ServerStep` (Anbieter wählen, E-108), `InviteLinkStep`, `AccountCreateStep` (mit `RegistrationStageView` für
  Zusatzschritte), `LoginStep`, `SecurityPanel` (Notfall-Schlüssel, meldet `onReady`), `FamilyStep` (`FamilyStepMode`).
- `ProviderController` (ChangeNotifier) hält den gewählten Anbieter und prüft ihn automatisch (sofort bzw. nach 800 ms
  Pause bei eigener Eingabe): `MatrixGateway.probeServer` + `registrationOptions`; `resetToStandard()` setzt vor einer neuen Wegwahl auf den Standard zurück (E-108). `ProviderStatusLine` zeigt das Ergebnis, `ProviderSection`
  zusätzlich „Erweitert“.
- Domäne: `domain/registration.dart` (Modus, Zusatzschritte als `sealed`-Typen, Auswahl des Ablaufs, Bedingungen),
  `domain/username_suggestion.dart`.
- Daten: `ServerProbe.registrationOptions`/`oauthIssuer`/`checkUsername`; `SdkMatrixGateway.register`/`continueRegistration`
  (eigene UIA-Schleife, Passwort nur in `_RegistrationSession`), `startOAuth`/`completeOAuth` (SDK-Erweiterungen MSC2964/2966),
  `setDisplayName`. Plattform (E-91, E-102): `BrowserLauncher` (nur https; mit `inApp` in der App, sonst bzw. als Rückfall extern),
  `WebAuthSession` (iOS/macOS: ASWebAuthenticationSession über den Kanal `de.inneso.familynexus/webauth`), `OAuthRedirect`
  in vier Arten (`EmbeddedOAuthRedirect` iOS/macOS/Android: eingebettete Ansicht, fängt den Rücksprung ab; die alten Wege sind
  deren Rückfall und Ausweg: `SessionOAuthRedirect` iOS/macOS: Ergebnis der Sitzung; `AppLinkOAuthRedirect` Android: Custom Tab,
  App-Schema über `OAuthRedirectActivity` → `MainActivity` → `LinkSource`; `LoopbackOAuthRedirect` Linux/Windows: Empfänger auf
  `127.0.0.1`), gebaut allein von `buildInAppAuth` in `bootstrap()`; `features/onboarding/browser_sign_in.dart` verbindet
  Gateway und Rücksprung. Eingebettete Ansicht (E-102): `data/platform/embedded_auth.dart` (Opener-Vertrag,
  `EmbeddedBrowserLauncher`), `features/onboarding/embedded_browser_page.dart` (Seite, `decideNavigation`), `app/embedded_opener.dart`
  (schiebt die Seite auf `AppServices.navigatorKey`, der je Start in `bootstrap()` entsteht).
- Einladung vor der Anmeldung: `AppRoot` merkt geprüfte Links in `AppSettings.pendingInvite` vor und stellt sie beim Start
  wieder her; OAuth-Rücksprünge (`AppLinkOAuthRedirect.isCallback`) werden dort nicht als Einladung behandelt.

## Einladungen (E-49, E-56, E-79)
- Link: `InviteLink` (Format v4 mit kodierten Feldern, ohne Familienname; liest v1 bis v3) + Vermerk `InviteTicket` als verschlüsseltes Raumereignis; `SdkMatrixGateway` führt die
  Vermerke der Moderatoren (`_roomTickets`, `_usedTickets`) zusätzlich zu den eigenen Kontodaten und prüft damit
  Beitrittsanfragen (`RequestCheck`). Jede Anfrage bestätigt ein Moderator (`approveRequest`, E-78). Teilen: QR, Kopieren,
  `MailLauncher` (`data/platform/mail_launcher.dart`, `url_launcher`).
- Teilen über `features/family/invite_dialog.dart` (`showInviteDialog`: QR, E-Mail, Kopieren), genutzt von der
  Familienansicht und von „Jetzt einladen“ nach der Gründung.
- Einrichtung: `FamilyStep` zeigt bei vorhandener Einladung die Einladungskarte statt der Auswahl Gründen/Beitreten, bei einem
  vorgemerkten Link die Beitrittskarte; eigene, bestätigte Beitrittsanfragen werden automatisch angenommen.

## Kontakt-Dienste (#119, E-114, K3c-2)

`ContactSync` und `ContactController` bilden `ContactServices` (`lib/app/contact_factory.dart`, `buildContactServices`) und gehören
zum **Konto**, nicht zur Familie und nicht zum Kalender. `AppServices.contacts` (`openContacts`/`closeContacts`) steuert den
Lebenszyklus: `openCalendar` öffnet sie nach dem Anspruch der Familiendaten (`familyDataClaim`), idempotent je Konto; ein
Familienwechsel (`closeCalendar`/`openCalendar`) baut sie nicht neu auf. Geschlossen werden sie beim Abmelden, bei der lokalen
Löschung, beim Kontowechsel und in `wipeAccountData` vor dem Löschen. Start: Synchronisation, dann Controller; Ende: Controller,
dann Synchronisation (danach geht kein Aufruf mehr an Gateway oder Dienst). Ohne Freigabe (`ContactFlags.enabled`) oder Ablage
entsteht nichts; Oberflächen lesen `services.contacts?.controller`, nie über den Kalender.

**Ohne Familie (K3c-3):** Ein angemeldetes, gesichertes Konto ohne Familie öffnet die Dienste über `AppServices.openContactsAccount()`
(nur bei Freigabe; Anspruch auf die lokalen Daten für das Konto ohne Familie vor dem Start). `AppRoot` zeigt danach die Einrichtung
mit dem Knopf „Ohne Familie fortfahren (nur Kontakte)“ oder, nach dieser ausdrücklichen Wahl (`AppSettings.contactsOnly`), die schlanke
`ContactsHome`. Eine Familie gewinnt immer (`HomeShell`). `AppServices.contactsRevision` meldet Öffnen und Schließen.

## Kontakte und Gruppen (E-114, K1 bis K6; mit 1.3.0 freigeschaltet, für den Nutzer standardmäßig aus)
- **Module:** `domain/contacts.dart` (Zustand, Datensatz, `ContactId`, `ContactFlags.enabled`, seit 1.3.0 `true`), `domain/conversation_policy.dart` (eine Entscheidungsstelle für jeden Raum, Positivliste), `domain/member_policy.dart` (Sperre durch Moderatoren), `data/matrix/contact_signal_scan.dart` und `presence_intake.dart` (reine Entscheidungen), Gateway-Module `contact_*` und `gateway/contact_groups.dart`, `data/sync/contact_sync.dart`, `features/contacts`.
- **Invarianten (E-114):** I1 ohne Einschalten keine Wirkung; I2 unbekannte Räume werden ignoriert; I3 kein Sendeweg für Familiendaten nimmt eine Gesprächskennung (`test/architecture_i3_test.dart`); I4 Kontaktsignale nur aus dem privaten Raum vom eigenen Konto, Online-Status nur von beigetretenen Familienmitgliedern, verschlüsselt; I5 unverschlüsselte oder vergrößerte Räume werden nie genutzt; die Familie bleibt für Kontakte unsichtbar.
- **Grenzen:** Kontaktbeziehungen und Gruppennamen sind Homeservern sichtbar (SA-14); die Sperre durch Moderatoren gilt nur in der App; Ausschalten löscht nichts; die Store-Texte und die Datenschutzerklärung liegen nicht mehr im Repository (#709), die In-App-Datenschutzerklärung zeigt die Sektion nur bei eingeschaltetem Bereich (`privacySections(contactsEnabled:)`). Testplan: `docs/TESTPLAN_KONTAKTE.md`.

## Melden und Blockieren (E-48)
- `domain/moderation.dart`: `ReportRequest` (Kategorie + bereinigter Freitext → Grundtext), `BlockedUsers` (defensives Lesen,
  Obergrenze 200), `visibleMessages`/`visibleThreads` (Filter). Die Blockierliste liegt als `blockedUsers` in `AppSettings`
  (verschlüsselte Datenbank, nur lokal).
- `MatrixGateway.reportMessage` → Matrix `report`-Endpunkt; `features/moderation` enthält Meldedialog, Blockieren/Aufheben
  und die Liste der Blockierten. Chat und Familie filtern bei der Anzeige; der Raum selbst bleibt unverändert.

## Sicherheitsgrundlagen
- SQLCipher-Datenbank; 256-Bit-Zufallsschlüssel im Android Keystore (`flutter_secure_storage`), nie im Code/Dateien.
- `allowBackup=false`, Extraktionsregeln, TLS-Pflicht (Network-Security-Config **und** `HttpsOnlyClient` in Dart),
  minimale Berechtigungen (Manifest-Test, `tool/check_permissions.sh`).
- `FLAG_SECURE` standardmäßig; App-Sperre über die Geräteanmeldung; Pflicht-Schlüsselsicherung.
- `AppLog` redigiert Matrix-IDs/Token; kein `print` (Architekturtest).
- Familienspeicher (#715): Format v1 in `lib/domain/storage/` (reines Dart), `package:webcrypto` (AES-256-GCM; nativ
  BoringSSL, im Browser WebCrypto) dort nur in `lib/data/storage/storage_crypto.dart`, geprüft von
  `test/architecture_storage_test.dart`; `app`, `features` und `ui` importieren die Speicherschicht nicht (S1 nicht
  verdrahtet).
- Exportdatei mit Passwort (#563, E-120): Format in `lib/domain/encrypted_export.dart` (reines Dart), Verschlüsselung
  in `lib/data/crypto/export_cipher.dart` mit AES-256-GCM (`package:webcrypto`) und Argon2id (`package:hashlib`, nur dort
  importiert), geprüft von
  `test/architecture_test.dart` und `test/architecture_storage_test.dart`.
- Release: R8 + `--obfuscate`; Signatur nur aus `key.properties`.

## Tests
- `flutter test`: Domäne, Widgets, Sicherheits-, Manifest-, l10n- und Architekturtests (Fake-Gateway).
- `tool/e2e.sh`: Ende-zu-Ende gegen lokalen Synapse (echtes Gateway, echte Kryptografie), u. a. Kontoanlage und Beitritt
  eines Neulings (`gateway_registration_e2e_test.dart`).
- `tool/onboarding_screens.sh`: Bildschirmfotos aller Einrichtungsschritte (`test/manual/`, nur mit `FN_SCREENSHOTS=1`).
- Testplan für Einrichtung, Einladung und Beitritt: `docs/TESTPLAN_ONBOARDING.md`.
- `tool/device_tests.sh`: Emulator/Gerät (DB-Verschlüsselung, Keystore, Migration, SDK-Rauchtest, Erinnerungen).

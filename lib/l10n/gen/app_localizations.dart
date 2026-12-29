import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus'**
  String get appName;

  /// No description provided for @tabToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get tabToday;

  /// No description provided for @tabCalendar.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get tabCalendar;

  /// No description provided for @tabChat.
  ///
  /// In de, this message translates to:
  /// **'Chat'**
  String get tabChat;

  /// No description provided for @tabCalendarAndChat.
  ///
  /// In de, this message translates to:
  /// **'Kalender und Chat'**
  String get tabCalendarAndChat;

  /// No description provided for @tabFamily.
  ///
  /// In de, this message translates to:
  /// **'Familie'**
  String get tabFamily;

  /// No description provided for @tabSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get tabSettings;

  /// No description provided for @emptyToday.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Termine. Sobald Termine anstehen, erscheinen sie hier.'**
  String get emptyToday;

  /// No description provided for @emptyCalendar.
  ///
  /// In de, this message translates to:
  /// **'Der Kalender ist noch leer.'**
  String get emptyCalendar;

  /// No description provided for @emptyChat.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Nachrichten.'**
  String get emptyChat;

  /// No description provided for @emptyFamily.
  ///
  /// In de, this message translates to:
  /// **'Es ist noch keine Familie eingerichtet.'**
  String get emptyFamily;

  /// No description provided for @settingsSectionDisplay.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get settingsSectionDisplay;

  /// No description provided for @settingsSectionPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz'**
  String get settingsSectionPrivacy;

  /// No description provided for @settingsShareApp.
  ///
  /// In de, this message translates to:
  /// **'App teilen'**
  String get settingsShareApp;

  /// No description provided for @settingsShareAppHint.
  ///
  /// In de, this message translates to:
  /// **'Kopiert den Link zum Store-Eintrag, damit du ihn weitergeben kannst. Es werden keine Familiendaten geteilt.'**
  String get settingsShareAppHint;

  /// No description provided for @settingsShareAppText.
  ///
  /// In de, this message translates to:
  /// **'Ich nutze FamilyNexus, den Familienplaner mit Kalender, Chat und Einkaufsliste. Hier gibt es die App:'**
  String get settingsShareAppText;

  /// No description provided for @settingsShareAppCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert'**
  String get settingsShareAppCopied;

  /// No description provided for @settingsRateApp.
  ///
  /// In de, this message translates to:
  /// **'App bewerten'**
  String get settingsRateApp;

  /// No description provided for @settingsRateAppHint.
  ///
  /// In de, this message translates to:
  /// **'Öffnet den Eintrag im Play Store.'**
  String get settingsRateAppHint;

  /// No description provided for @settingsRateAppFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Store-Eintrag konnte nicht geöffnet werden.'**
  String get settingsRateAppFailed;

  /// No description provided for @tourStepOf.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step} von {total}'**
  String tourStepOf(int step, int total);

  /// No description provided for @tourNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get tourNext;

  /// No description provided for @tourBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get tourBack;

  /// No description provided for @tourSkip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get tourSkip;

  /// No description provided for @tourDone.
  ///
  /// In de, this message translates to:
  /// **'Los geht’s'**
  String get tourDone;

  /// No description provided for @tourCalendarTitle.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get tourCalendarTitle;

  /// No description provided for @tourCalendarBody.
  ///
  /// In de, this message translates to:
  /// **'Trage Termine ein, teile sie mit der Familie oder halte sie privat. „Heute“ zeigt dir, was als Nächstes ansteht.'**
  String get tourCalendarBody;

  /// No description provided for @tourChatTitle.
  ///
  /// In de, this message translates to:
  /// **'Chat'**
  String get tourChatTitle;

  /// No description provided for @tourChatBody.
  ///
  /// In de, this message translates to:
  /// **'Schreibe der ganzen Familie oder einzelnen Mitgliedern. Termine lassen sich im Chat teilen und direkt zu- oder absagen.'**
  String get tourChatBody;

  /// No description provided for @tourShoppingTitle.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get tourShoppingTitle;

  /// No description provided for @tourShoppingBody.
  ///
  /// In de, this message translates to:
  /// **'Eine gemeinsame Einkaufsliste für alle, auch ohne Netz. Abhaken, ergänzen, erledigt: Jeder sieht den aktuellen Stand.'**
  String get tourShoppingBody;

  /// No description provided for @settingsTourRestart.
  ///
  /// In de, this message translates to:
  /// **'Einführung erneut ansehen'**
  String get settingsTourRestart;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In de, this message translates to:
  /// **'Über die App'**
  String get settingsSectionAbout;

  /// No description provided for @settingsLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In de, this message translates to:
  /// **'Gerätesprache'**
  String get languageSystem;

  /// No description provided for @languageGerman.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get languageGerman;

  /// No description provided for @languageEnglish.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @settingsTheme.
  ///
  /// In de, this message translates to:
  /// **'Design'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In de, this message translates to:
  /// **'Wie Gerät'**
  String get themeSystem;

  /// No description provided for @themeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get themeLight;

  /// No description provided for @settingsReduceEffects.
  ///
  /// In de, this message translates to:
  /// **'Effekte reduzieren'**
  String get settingsReduceEffects;

  /// No description provided for @settingsReduceEffectsHint.
  ///
  /// In de, this message translates to:
  /// **'Weniger Unschärfe und Leuchten, deckendere Flächen.'**
  String get settingsReduceEffectsHint;

  /// No description provided for @settingsRestoreLastChat.
  ///
  /// In de, this message translates to:
  /// **'Letztes Gespräch wieder öffnen'**
  String get settingsRestoreLastChat;

  /// No description provided for @settingsRestoreLastChatHint.
  ///
  /// In de, this message translates to:
  /// **'Öffnet im Chat-Tab das zuletzt offene Gespräch statt der Liste. Wird nur auf diesem Gerät gemerkt und beim Abmelden gelöscht.'**
  String get settingsRestoreLastChatHint;

  /// No description provided for @settingsSecureScreen.
  ///
  /// In de, this message translates to:
  /// **'Bildschirmschutz'**
  String get settingsSecureScreen;

  /// No description provided for @settingsSecureScreenHint.
  ///
  /// In de, this message translates to:
  /// **'Blockiert Screenshots und verbirgt die App in der Übersicht.'**
  String get settingsSecureScreenHint;

  /// Hinweis zum Bildschirmschutz unter iOS: Screenshots lassen sich dort nicht verhindern (SA-5, E-43, #144).
  ///
  /// In de, this message translates to:
  /// **'Verdeckt die App im App-Umschalter und bei Bildschirmaufnahmen. Einzelne Screenshots lassen sich unter iOS nicht verhindern.'**
  String get settingsSecureScreenHintIos;

  /// Hinweis zum Bildschirmschutz unter Windows: nur, was SetWindowDisplayAffinity leistet (#144).
  ///
  /// In de, this message translates to:
  /// **'Nimmt die App von Screenshots, Bildschirmaufnahmen und Bildschirmfreigaben aus.'**
  String get settingsSecureScreenHintWindows;

  /// No description provided for @settingsLicense.
  ///
  /// In de, this message translates to:
  /// **'Lizenz: AGPL-3.0-or-later'**
  String get settingsLicense;

  /// No description provided for @settingsNoTelemetry.
  ///
  /// In de, this message translates to:
  /// **'Keine Telemetrie, keine Werbung, keine Analyse.'**
  String get settingsNoTelemetry;

  /// No description provided for @loading.
  ///
  /// In de, this message translates to:
  /// **'Lädt …'**
  String get loading;

  /// No description provided for @errorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen.'**
  String get errorGeneric;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @homeOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Deine Familiendaten konnten nicht geöffnet werden. Prüfe den freien Speicherplatz und versuche es erneut. Deine Daten bleiben auf dem Gerät.'**
  String get homeOpenFailed;

  /// No description provided for @startupFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Lokale Daten nicht lesbar'**
  String get startupFailedTitle;

  /// No description provided for @startupFailedBody.
  ///
  /// In de, this message translates to:
  /// **'Die verschlüsselte Datenbank konnte nicht geöffnet werden, zum Beispiel weil der Schlüssel des Geräts nicht mehr verfügbar ist. Aus Sicherheitsgründen wurde nichts verändert. Du kannst die lokalen Daten zurücksetzen und neu einrichten; Daten auf dem Server und anderen Geräten bleiben erhalten.'**
  String get startupFailedBody;

  /// No description provided for @startupSessionLostTitle.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung nicht wiederhergestellt'**
  String get startupSessionLostTitle;

  /// No description provided for @startupSessionLostBody.
  ///
  /// In de, this message translates to:
  /// **'Deine Anmeldung auf diesem Gerät konnte nicht geladen werden. Deine Familiendaten bleiben auf dem Gerät. Tippe auf „Erneut versuchen“ und melde dich gegebenenfalls neu an.'**
  String get startupSessionLostBody;

  /// No description provided for @startupRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get startupRetry;

  /// No description provided for @startupReset.
  ///
  /// In de, this message translates to:
  /// **'Lokale Daten zurücksetzen'**
  String get startupReset;

  /// No description provided for @startupResetConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Lokale Daten wirklich löschen?'**
  String get startupResetConfirmTitle;

  /// No description provided for @startupResetConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten dieser App auf diesem Gerät werden unwiderruflich gelöscht.'**
  String get startupResetConfirmBody;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get delete;

  /// No description provided for @next.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get next;

  /// No description provided for @back.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get back;

  /// No description provided for @done.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get done;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get close;

  /// No description provided for @onbStep.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}'**
  String onbStep(int current, int total);

  /// No description provided for @onbTitleLanguage.
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei FamilyNexus'**
  String get onbTitleLanguage;

  /// No description provided for @onbIntro.
  ///
  /// In de, this message translates to:
  /// **'Kalender und Chat für deine Familie – privat und verschlüsselt. Keine Werbung, keine Datensammelei.'**
  String get onbIntro;

  /// No description provided for @onbPoint1.
  ///
  /// In de, this message translates to:
  /// **'Keine Telemetrie, keine Werbung, keine Analyse.'**
  String get onbPoint1;

  /// No description provided for @onbPoint2.
  ///
  /// In de, this message translates to:
  /// **'Chat und geteilte Termine sind Ende-zu-Ende-verschlüsselt.'**
  String get onbPoint2;

  /// No description provided for @onbPoint3.
  ///
  /// In de, this message translates to:
  /// **'Private Termine siehst nur du; zwischen deinen eigenen Geräten werden sie verschlüsselt abgeglichen.'**
  String get onbPoint3;

  /// No description provided for @serverUrlInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige https-Adresse eingeben.'**
  String get serverUrlInvalid;

  /// No description provided for @serverOperator.
  ///
  /// In de, this message translates to:
  /// **'Betreiber: {name}'**
  String serverOperator(String name);

  /// No description provided for @serverNoPassword.
  ///
  /// In de, this message translates to:
  /// **'Bei diesem Anbieter ist keine Anmeldung mit Passwort möglich.'**
  String get serverNoPassword;

  /// No description provided for @serverMetadataNote.
  ///
  /// In de, this message translates to:
  /// **'Der Server sieht keine Inhalte, aber Metadaten wie wer wann mit wem schreibt, die Wahl deines Avatars (eines von zwölf Symbolen, als Raumzustand nicht Ende-zu-Ende-verschlüsselt), Größe und Zeitpunkt eines Avatar-Fotos (das Foto selbst ist verschlüsselt) sowie Raum- und Profilnamen (etwa den Familiennamen). Ein eigener Server bestimmt, wer sie sieht – er beseitigt sie nicht.'**
  String get serverMetadataNote;

  /// No description provided for @onbTitleAccount.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get onbTitleAccount;

  /// No description provided for @accountUsername.
  ///
  /// In de, this message translates to:
  /// **'Benutzername'**
  String get accountUsername;

  /// No description provided for @accountUserId.
  ///
  /// In de, this message translates to:
  /// **'Benutzer-ID'**
  String get accountUserId;

  /// No description provided for @accountPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get accountPassword;

  /// No description provided for @accountLogin.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get accountLogin;

  /// No description provided for @accountLoggingIn.
  ///
  /// In de, this message translates to:
  /// **'Melde an …'**
  String get accountLoggingIn;

  /// No description provided for @onbTitleFamily.
  ///
  /// In de, this message translates to:
  /// **'Familie'**
  String get onbTitleFamily;

  /// No description provided for @familyName.
  ///
  /// In de, this message translates to:
  /// **'Name der Familie'**
  String get familyName;

  /// No description provided for @familyCreate.
  ///
  /// In de, this message translates to:
  /// **'Familie gründen'**
  String get familyCreate;

  /// No description provided for @familyCreating.
  ///
  /// In de, this message translates to:
  /// **'Lege an …'**
  String get familyCreating;

  /// No description provided for @familyCreateHint.
  ///
  /// In de, this message translates to:
  /// **'Du wirst Moderator. Lade später einen zweiten Moderator ein, damit die Familie bei Geräteverlust handlungsfähig bleibt.'**
  String get familyCreateHint;

  /// No description provided for @familyMinorsNote.
  ///
  /// In de, this message translates to:
  /// **'Kinder können Mitglied werden. Bitte hole dafür die Einwilligung der Sorgeberechtigten ein.'**
  String get familyMinorsNote;

  /// No description provided for @familyRoleModerator.
  ///
  /// In de, this message translates to:
  /// **'Moderator'**
  String get familyRoleModerator;

  /// No description provided for @familyRoleMember.
  ///
  /// In de, this message translates to:
  /// **'Mitglied'**
  String get familyRoleMember;

  /// No description provided for @familyMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get familyMembers;

  /// No description provided for @familySecondModerator.
  ///
  /// In de, this message translates to:
  /// **'Empfehlung: Ernenne einen zweiten Moderator.'**
  String get familySecondModerator;

  /// No description provided for @statusInvited.
  ///
  /// In de, this message translates to:
  /// **'Eingeladen'**
  String get statusInvited;

  /// No description provided for @statusRequested.
  ///
  /// In de, this message translates to:
  /// **'Anfrage'**
  String get statusRequested;

  /// No description provided for @errInvalidCredentials.
  ///
  /// In de, this message translates to:
  /// **'Benutzername oder Passwort stimmen nicht.'**
  String get errInvalidCredentials;

  /// No description provided for @errServerUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Server nicht erreichbar. Prüfe die Verbindung.'**
  String get errServerUnreachable;

  /// No description provided for @errServerUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Dieser Anbieter wird von FamilyNexus nicht unterstützt. Bitte wähle unter „Erweitert“ einen anderen.'**
  String get errServerUnsupported;

  /// No description provided for @errPeerNotReachable.
  ///
  /// In de, this message translates to:
  /// **'Diese Person muss in ihrer App die Sicherheitsprüfung einrichten, bevor ihr euch schreiben könnt.'**
  String get errPeerNotReachable;

  /// No description provided for @errGroupNoOtherMembers.
  ///
  /// In de, this message translates to:
  /// **'In dieser Gruppe ist noch niemand. Lade zuerst jemanden ein.'**
  String get errGroupNoOtherMembers;

  /// No description provided for @errGroupBusy.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe wird gerade aktualisiert. Bitte warte einen Moment.'**
  String get errGroupBusy;

  /// No description provided for @errGroupFull.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe ist voll: Sie hat höchstens 50 Mitglieder, eingeladene mitgezählt.'**
  String get errGroupFull;

  /// No description provided for @contactsTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakte'**
  String get contactsTitle;

  /// No description provided for @contactsSettingsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Chats mit Personen außerhalb der Familie'**
  String get contactsSettingsSubtitle;

  /// No description provided for @contactsIntroTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakte einschalten?'**
  String get contactsIntroTitle;

  /// No description provided for @contactsIntroBody.
  ///
  /// In de, this message translates to:
  /// **'Mit Kontakten kannst du mit Personen außerhalb deiner Familie schreiben, auf jedem Matrix-Server.\n\nWas sich ändert:\n• Nachrichten sind Ende-zu-Ende verschlüsselt. Wer mit wem schreibt, sehen aber dein Server und der Server der anderen Person.\n• Termine, Listen, Zusagen und Online-Status werden nie mit Kontakten geteilt.\n• Die andere Person sieht deinen Anzeigenamen und deine Benutzer-ID.\n• „Prüfen“ fragt deinen Server und den Server der gesuchten Person. Beide erfahren so, wen du suchst. Es sind höchstens 20 Prüfungen je Stunde möglich.\n• Die Liste deiner Kontakte und diese Einstellung liegen verschlüsselt im privaten Raum deines Kontos und gelten auf allen deinen Geräten.\n• Ausschalten löscht nichts: Der Bereich wird verborgen und neue Anfragen werden ignoriert.\n• Die App prüft kein Alter.'**
  String get contactsIntroBody;

  /// No description provided for @contactsTurnOn.
  ///
  /// In de, this message translates to:
  /// **'Kontakte einschalten'**
  String get contactsTurnOn;

  /// No description provided for @contactsTurnOff.
  ///
  /// In de, this message translates to:
  /// **'Kontakte ausschalten'**
  String get contactsTurnOff;

  /// No description provided for @contactsTurnOffTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakte ausschalten?'**
  String get contactsTurnOffTitle;

  /// No description provided for @contactsTurnOffBody.
  ///
  /// In de, this message translates to:
  /// **'Der Bereich und neue Anfragen werden verborgen. Es wird nichts gelöscht.'**
  String get contactsTurnOffBody;

  /// No description provided for @contactsRequestsTitle.
  ///
  /// In de, this message translates to:
  /// **'Anfragen'**
  String get contactsRequestsTitle;

  /// No description provided for @contactsRequestFrom.
  ///
  /// In de, this message translates to:
  /// **'{name} möchte dir schreiben'**
  String contactsRequestFrom(String name);

  /// No description provided for @contactsRequestsMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere Anfragen: {count}'**
  String contactsRequestsMore(int count);

  /// No description provided for @contactsAccept.
  ///
  /// In de, this message translates to:
  /// **'Annehmen'**
  String get contactsAccept;

  /// No description provided for @contactsDecline.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get contactsDecline;

  /// No description provided for @contactsBlock.
  ///
  /// In de, this message translates to:
  /// **'Blockieren'**
  String get contactsBlock;

  /// No description provided for @contactsAcceptTitle.
  ///
  /// In de, this message translates to:
  /// **'Anfrage annehmen?'**
  String get contactsAcceptTitle;

  /// No description provided for @contactsAcceptBody.
  ///
  /// In de, this message translates to:
  /// **'{name} kann dir dann schreiben und sieht deinen Anzeigenamen und deine Benutzer-ID.\n\nAnfrage von: {id}'**
  String contactsAcceptBody(String name, String id);

  /// No description provided for @contactsBlockTitle.
  ///
  /// In de, this message translates to:
  /// **'Blockieren?'**
  String get contactsBlockTitle;

  /// No description provided for @contactsBlockBody.
  ///
  /// In de, this message translates to:
  /// **'{name} wird ausgeblendet und erfährt nichts davon. Benutzer-ID: {id}'**
  String contactsBlockBody(String name, String id);

  /// No description provided for @contactsListTitle.
  ///
  /// In de, this message translates to:
  /// **'Deine Kontakte'**
  String get contactsListTitle;

  /// No description provided for @contactsListEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Kontakte.'**
  String get contactsListEmpty;

  /// No description provided for @contactsAdd.
  ///
  /// In de, this message translates to:
  /// **'Kontakt hinzufügen'**
  String get contactsAdd;

  /// No description provided for @contactsMyId.
  ///
  /// In de, this message translates to:
  /// **'Meine Benutzer-ID'**
  String get contactsMyId;

  /// No description provided for @contactsCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get contactsCopy;

  /// No description provided for @contactsCopied.
  ///
  /// In de, this message translates to:
  /// **'Benutzer-ID kopiert'**
  String get contactsCopied;

  /// No description provided for @contactsStateWaiting.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf Annahme'**
  String get contactsStateWaiting;

  /// No description provided for @contactsStateConfirmed.
  ///
  /// In de, this message translates to:
  /// **'Bestätigt'**
  String get contactsStateConfirmed;

  /// No description provided for @contactsStateNotSent.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht gesendet'**
  String get contactsStateNotSent;

  /// No description provided for @contactsStateSearching.
  ///
  /// In de, this message translates to:
  /// **'Gespräch wird gesucht'**
  String get contactsStateSearching;

  /// No description provided for @contactsStateBlocked.
  ///
  /// In de, this message translates to:
  /// **'Blockiert'**
  String get contactsStateBlocked;

  /// No description provided for @contactsRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut senden'**
  String get contactsRetry;

  /// No description provided for @contactsRetryWait.
  ///
  /// In de, this message translates to:
  /// **'Bitte kurz warten, bevor du es erneut sendest.'**
  String get contactsRetryWait;

  /// No description provided for @contactsRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get contactsRemove;

  /// No description provided for @contactsRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakt entfernen?'**
  String get contactsRemoveTitle;

  /// No description provided for @contactsRemoveBody.
  ///
  /// In de, this message translates to:
  /// **'Du verlässt das Gespräch mit {name}. Benutzer-ID: {id}'**
  String contactsRemoveBody(String name, String id);

  /// No description provided for @contactsUnblock.
  ///
  /// In de, this message translates to:
  /// **'Entsperren'**
  String get contactsUnblock;

  /// No description provided for @contactsUnblockLocal.
  ///
  /// In de, this message translates to:
  /// **'Blockierung aufheben'**
  String get contactsUnblockLocal;

  /// No description provided for @contactsAddTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakt hinzufügen'**
  String get contactsAddTitle;

  /// No description provided for @contactsAddHint.
  ///
  /// In de, this message translates to:
  /// **'@name:server oder matrix.to-Link'**
  String get contactsAddHint;

  /// No description provided for @contactsCheck.
  ///
  /// In de, this message translates to:
  /// **'Prüfen'**
  String get contactsCheck;

  /// No description provided for @contactsCheckAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut prüfen'**
  String get contactsCheckAgain;

  /// No description provided for @contactsCheckPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Beim Prüfen werden dein Server und der Server der gesuchten Person gefragt. Beide erfahren, wen du suchst.'**
  String get contactsCheckPrivacy;

  /// No description provided for @contactsFoundTitle.
  ///
  /// In de, this message translates to:
  /// **'Gefunden'**
  String get contactsFoundTitle;

  /// No description provided for @contactsFoundName.
  ///
  /// In de, this message translates to:
  /// **'Name: {name}'**
  String contactsFoundName(String name);

  /// No description provided for @contactsFoundId.
  ///
  /// In de, this message translates to:
  /// **'Benutzer-ID: {id}'**
  String contactsFoundId(String id);

  /// No description provided for @contactsAddConfirm.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get contactsAddConfirm;

  /// No description provided for @contactsAdded.
  ///
  /// In de, this message translates to:
  /// **'Anfrage gesendet. Das Gespräch beginnt, sobald die Person beitritt.'**
  String get contactsAdded;

  /// No description provided for @contactsCheckInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine gültige Benutzer-ID. Sie sieht so aus: @name:server.'**
  String get contactsCheckInvalid;

  /// No description provided for @contactsCheckSelf.
  ///
  /// In de, this message translates to:
  /// **'Das ist deine eigene Benutzer-ID.'**
  String get contactsCheckSelf;

  /// No description provided for @contactsCheckDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Diese Person ist schon in deiner Liste.'**
  String get contactsCheckDuplicate;

  /// No description provided for @contactsCheckBlockedRecord.
  ///
  /// In de, this message translates to:
  /// **'Diese Person ist blockiert. Entsperre sie zuerst in der Liste.'**
  String get contactsCheckBlockedRecord;

  /// No description provided for @contactsCheckBlockedLocal.
  ///
  /// In de, this message translates to:
  /// **'Diese Person ist auf diesem Gerät blockiert.'**
  String get contactsCheckBlockedLocal;

  /// No description provided for @contactsCheckFamily.
  ///
  /// In de, this message translates to:
  /// **'Das ist ein Mitglied deiner Familie. Schreibe der Person über den Chat der Familie.'**
  String get contactsCheckFamily;

  /// No description provided for @contactsCheckFamilyPending.
  ///
  /// In de, this message translates to:
  /// **'Diese Person ist in deine Familie eingeladen oder möchte beitreten, gehört aber noch nicht dazu. Als Kontakt kannst du sie nicht hinzufügen.'**
  String get contactsCheckFamilyPending;

  /// No description provided for @contactsCheckNotFound.
  ///
  /// In de, this message translates to:
  /// **'Dieses Konto wurde nicht gefunden. Prüfe die Schreibweise.'**
  String get contactsCheckNotFound;

  /// No description provided for @contactsCheckNotReachable.
  ///
  /// In de, this message translates to:
  /// **'Diese Person muss in ihrer App die Sicherheitsprüfung einrichten, bevor ihr euch schreiben könnt.'**
  String get contactsCheckNotReachable;

  /// No description provided for @contactsCheckIdentity.
  ///
  /// In de, this message translates to:
  /// **'Der Sicherheitsschlüssel dieser Person hat sich geändert. Du kannst sie trotzdem hinzufügen; schreiben kannst du erst, nachdem du die Änderung geprüft und akzeptiert hast.'**
  String get contactsCheckIdentity;

  /// No description provided for @contactsCheckUnknown.
  ///
  /// In de, this message translates to:
  /// **'Die Person konnte gerade nicht geprüft werden. Bitte später erneut prüfen.'**
  String get contactsCheckUnknown;

  /// No description provided for @contactsCheckRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Prüfungen (höchstens 20 je Stunde). Bitte später erneut versuchen.'**
  String get contactsCheckRateLimited;

  /// No description provided for @contactsCheckNotReady.
  ///
  /// In de, this message translates to:
  /// **'Das ist gerade nicht möglich (die Familie wird noch geladen oder die Person ist gesperrt). Bitte kurz warten und erneut versuchen.'**
  String get contactsCheckNotReady;

  /// No description provided for @contactsLoading.
  ///
  /// In de, this message translates to:
  /// **'Kontakte werden geladen'**
  String get contactsLoading;

  /// No description provided for @contactErrInvalid.
  ///
  /// In de, this message translates to:
  /// **'Die Angabe ist ungültig.'**
  String get contactErrInvalid;

  /// No description provided for @contactErrNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Das ist nicht erlaubt.'**
  String get contactErrNotAllowed;

  /// No description provided for @contactErrNotFound.
  ///
  /// In de, this message translates to:
  /// **'Der Kontakt wurde nicht gefunden.'**
  String get contactErrNotFound;

  /// No description provided for @contactErrLimit.
  ///
  /// In de, this message translates to:
  /// **'Die Grenze für Kontakte ist erreicht.'**
  String get contactErrLimit;

  /// No description provided for @contactErrDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Diese Person ist schon in deiner Liste.'**
  String get contactErrDuplicate;

  /// No description provided for @familyContactsBlock.
  ///
  /// In de, this message translates to:
  /// **'Kontakte außerhalb der Familie sperren'**
  String get familyContactsBlock;

  /// No description provided for @familyContactsAllow.
  ///
  /// In de, this message translates to:
  /// **'Kontakte außerhalb der Familie erlauben'**
  String get familyContactsAllow;

  /// No description provided for @familyContactsBlockTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakte für {name} sperren?'**
  String familyContactsBlockTitle(String name);

  /// No description provided for @familyContactsBlockBody.
  ///
  /// In de, this message translates to:
  /// **'{name} sieht den Grund: Ein Moderator der Familie hat Kontakte außerhalb der Familie gesperrt. Chats, Gruppen und Anfragen mit anderen Personen verschwinden dann in der App von {name}. Nichts wird gelöscht, und Aufheben stellt alles wieder her.\n\nDie Sperre gilt nur in dieser App und nur, solange {name} in dieser Familie ist. Mit einem anderen Matrix-Programm lässt sich das Konto weiter nutzen.\n\nDie App prüft kein Alter; Moderatoren entscheiden je Mitglied.'**
  String familyContactsBlockBody(String name);

  /// No description provided for @familyContactsAllowTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakte für {name} erlauben?'**
  String familyContactsAllowTitle(String name);

  /// No description provided for @familyContactsAllowBody.
  ///
  /// In de, this message translates to:
  /// **'{name} kann Kontakte außerhalb der Familie dann wieder einschalten und nutzen. Bestehende Chats und Gruppen erscheinen wieder.'**
  String familyContactsAllowBody(String name);

  /// No description provided for @familyContactsBlockedBadge.
  ///
  /// In de, this message translates to:
  /// **'Kontakte gesperrt'**
  String get familyContactsBlockedBadge;

  /// No description provided for @contactsLockedTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakte sind gesperrt'**
  String get contactsLockedTitle;

  /// No description provided for @contactsLockedBody.
  ///
  /// In de, this message translates to:
  /// **'Ein Moderator deiner Familie hat Kontakte außerhalb der Familie für dich gesperrt. Chats und Gruppen mit anderen Personen sind ausgeblendet; nichts wurde gelöscht. Sprich mit einem Moderator.'**
  String get contactsLockedBody;

  /// No description provided for @contactErrStale.
  ///
  /// In de, this message translates to:
  /// **'Ein anderer Moderator hat diese Einstellung inzwischen geändert. Bitte versuche es noch einmal.'**
  String get contactErrStale;

  /// No description provided for @contactErrSenderChanged.
  ///
  /// In de, this message translates to:
  /// **'Die Einladung kommt inzwischen von einer anderen Person. Bitte prüfe sie noch einmal.'**
  String get contactErrSenderChanged;

  /// No description provided for @contactsNotYourFamily.
  ///
  /// In de, this message translates to:
  /// **'Nicht deine Familie: {id}'**
  String contactsNotYourFamily(String id);

  /// No description provided for @contactsConfirmNotFamily.
  ///
  /// In de, this message translates to:
  /// **'Ich weiß, dass das nicht meine Familie ist'**
  String get contactsConfirmNotFamily;

  /// No description provided for @chatScopeFamily.
  ///
  /// In de, this message translates to:
  /// **'Familie'**
  String get chatScopeFamily;

  /// No description provided for @chatScopeContacts.
  ///
  /// In de, this message translates to:
  /// **'Kontakte'**
  String get chatScopeContacts;

  /// No description provided for @chatScopeLabel.
  ///
  /// In de, this message translates to:
  /// **'{name}, {count} ungelesen'**
  String chatScopeLabel(String name, int count);

  /// No description provided for @chatOutsideBanner.
  ///
  /// In de, this message translates to:
  /// **'Außerhalb der Familie: {name}. Termine, Listen und Online-Status werden hier nicht geteilt.'**
  String chatOutsideBanner(String name);

  /// No description provided for @chatContactOpening.
  ///
  /// In de, this message translates to:
  /// **'Gespräch wird geöffnet'**
  String get chatContactOpening;

  /// No description provided for @chatContactOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Gespräch konnte nicht geöffnet werden.'**
  String get chatContactOpenFailed;

  /// No description provided for @chatContactRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get chatContactRetry;

  /// No description provided for @chatContactWaiting.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf Annahme. Du kannst schreiben, sobald die Person beigetreten ist.'**
  String get chatContactWaiting;

  /// No description provided for @contactsAddAnyway.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem hinzufügen'**
  String get contactsAddAnyway;

  /// No description provided for @contactsAddAnywayTitle.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem hinzufügen?'**
  String get contactsAddAnywayTitle;

  /// No description provided for @contactsAddAnywayBody.
  ///
  /// In de, this message translates to:
  /// **'Der Sicherheitsschlüssel von {name} ({id}) hat sich geändert oder wurde von der App gesperrt. Das kann ein neues Gerät sein, aber auch ein Angriff.\n\nEs entsteht ein Gespräch. Schreiben kannst du erst, nachdem du die Person geprüft (z. B. per Emoji-Vergleich) und die Änderung akzeptiert hast.'**
  String contactsAddAnywayBody(String name, String id);

  /// No description provided for @contactsHomeNoFamily.
  ///
  /// In de, this message translates to:
  /// **'Du nutzt die App ohne Familie. Hier gibt es nur Kontakte, keine Termine, Einkäufe oder Familienchat.'**
  String get contactsHomeNoFamily;

  /// No description provided for @contactsHomeSetupFamily.
  ///
  /// In de, this message translates to:
  /// **'Familie gründen oder beitreten'**
  String get contactsHomeSetupFamily;

  /// No description provided for @contactsHomeInviteTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladung in eine Familie'**
  String get contactsHomeInviteTitle;

  /// No description provided for @contactsHomeInviteBody.
  ///
  /// In de, this message translates to:
  /// **'„{name}“, eingeladen von {inviter}. Angenommen wird sie nur in der Einrichtung, nicht hier.'**
  String contactsHomeInviteBody(String name, String inviter);

  /// No description provided for @contactsHomeInviteAction.
  ///
  /// In de, this message translates to:
  /// **'Einrichtung öffnen'**
  String get contactsHomeInviteAction;

  /// No description provided for @contactsHomeJoinPending.
  ///
  /// In de, this message translates to:
  /// **'Deine Beitrittsanfrage wartet auf Bestätigung. Mehr dazu in der Einrichtung.'**
  String get contactsHomeJoinPending;

  /// No description provided for @contactsHomeJoinRejected.
  ///
  /// In de, this message translates to:
  /// **'Deine Beitrittsanfrage wurde abgelehnt. Mehr dazu in der Einrichtung.'**
  String get contactsHomeJoinRejected;

  /// No description provided for @contactsHomeRequests.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 neue Kontaktanfrage} other{{count} neue Kontaktanfragen}}'**
  String contactsHomeRequests(int count);

  /// No description provided for @contactsHomeRequestsAction.
  ///
  /// In de, this message translates to:
  /// **'Anfragen ansehen'**
  String get contactsHomeRequestsAction;

  /// No description provided for @contactsHomeAdd.
  ///
  /// In de, this message translates to:
  /// **'Kontakt hinzufügen'**
  String get contactsHomeAdd;

  /// No description provided for @contactsHomeSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen öffnen'**
  String get contactsHomeSettings;

  /// No description provided for @onbContactsOnly.
  ///
  /// In de, this message translates to:
  /// **'Ohne Familie fortfahren (nur Kontakte)'**
  String get onbContactsOnly;

  /// No description provided for @onbContactsOnlyHint.
  ///
  /// In de, this message translates to:
  /// **'Du kannst später jederzeit eine Familie gründen oder beitreten. Bis dahin gibt es nur Kontakte außerhalb der Familie.'**
  String get onbContactsOnlyHint;

  /// No description provided for @onbContactsOnlyFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Auswahl konnte nicht gespeichert werden. Versuche es noch einmal.'**
  String get onbContactsOnlyFailed;

  /// No description provided for @chatContactsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gespräche mit Kontakten.'**
  String get chatContactsEmpty;

  /// No description provided for @chatContactsManage.
  ///
  /// In de, this message translates to:
  /// **'Kontakte verwalten'**
  String get chatContactsManage;

  /// No description provided for @contactIdentityVerified.
  ///
  /// In de, this message translates to:
  /// **'Persönlich geprüft'**
  String get contactIdentityVerified;

  /// No description provided for @contactIdentityPinned.
  ///
  /// In de, this message translates to:
  /// **'Nicht persönlich geprüft'**
  String get contactIdentityPinned;

  /// No description provided for @contactIdentityUnknown.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Schlüssel bekannt'**
  String get contactIdentityUnknown;

  /// No description provided for @contactIdentityChangedBanner.
  ///
  /// In de, this message translates to:
  /// **'Der Sicherheitsschlüssel von {name} hat sich geändert. Prüft euch persönlich, bevor ihr weiterschreibt.'**
  String contactIdentityChangedBanner(String name);

  /// No description provided for @contactIdentityChangedComposer.
  ///
  /// In de, this message translates to:
  /// **'Der Sicherheitsschlüssel dieser Person hat sich geändert. Senden ist gesperrt, bis du die Änderung akzeptierst.'**
  String get contactIdentityChangedComposer;

  /// No description provided for @contactVerifyAction.
  ///
  /// In de, this message translates to:
  /// **'Person prüfen'**
  String get contactVerifyAction;

  /// No description provided for @contactAcceptChangeAction.
  ///
  /// In de, this message translates to:
  /// **'Änderung akzeptieren'**
  String get contactAcceptChangeAction;

  /// No description provided for @contactAcceptChangeConfirm.
  ///
  /// In de, this message translates to:
  /// **'Erst akzeptieren, wenn ihr euch persönlich geprüft habt (z. B. per Emoji-Vergleich). Fortfahren?'**
  String get contactAcceptChangeConfirm;

  /// No description provided for @contactSendBlockedChanged.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: Der Sicherheitsschlüssel dieser Person hat sich geändert.'**
  String get contactSendBlockedChanged;

  /// No description provided for @contactAcceptChangeFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Änderung konnte nicht akzeptiert werden.'**
  String get contactAcceptChangeFailed;

  /// No description provided for @errNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Dafür fehlt die Berechtigung.'**
  String get errNotAllowed;

  /// No description provided for @errAttachmentRejected.
  ///
  /// In de, this message translates to:
  /// **'Dieser Anhang ist nicht erlaubt (Typ oder Größe).'**
  String get errAttachmentRejected;

  /// No description provided for @errInvalidInput.
  ///
  /// In de, this message translates to:
  /// **'Bitte Eingabe prüfen.'**
  String get errInvalidInput;

  /// No description provided for @errNotFound.
  ///
  /// In de, this message translates to:
  /// **'Nicht gefunden.'**
  String get errNotFound;

  /// No description provided for @errEncryption.
  ///
  /// In de, this message translates to:
  /// **'Verschlüsselung nicht verfügbar. Es wird nichts gesendet.'**
  String get errEncryption;

  /// No description provided for @errUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekannter Fehler.'**
  String get errUnknown;

  /// No description provided for @chatHint.
  ///
  /// In de, this message translates to:
  /// **'Nachricht schreiben'**
  String get chatHint;

  /// No description provided for @chatSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get chatSend;

  /// No description provided for @chatAttach.
  ///
  /// In de, this message translates to:
  /// **'Datei anhängen'**
  String get chatAttach;

  /// No description provided for @chatAttachPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto senden'**
  String get chatAttachPhoto;

  /// No description provided for @chatPhotoFormat.
  ///
  /// In de, this message translates to:
  /// **'Dieses Bild lässt sich nicht senden. Unterstützt werden JPEG, PNG, GIF und WebP.'**
  String get chatPhotoFormat;

  /// No description provided for @chatPhotoTooManyPixels.
  ///
  /// In de, this message translates to:
  /// **'Dieses Foto ist zu groß (mehr als 50 Megapixel).'**
  String get chatPhotoTooManyPixels;

  /// No description provided for @chatReply.
  ///
  /// In de, this message translates to:
  /// **'Antworten'**
  String get chatReply;

  /// No description provided for @chatReplyingTo.
  ///
  /// In de, this message translates to:
  /// **'Antwort an {name}'**
  String chatReplyingTo(String name);

  /// No description provided for @chatCancelReply.
  ///
  /// In de, this message translates to:
  /// **'Antwort abbrechen'**
  String get chatCancelReply;

  /// No description provided for @chatReact.
  ///
  /// In de, this message translates to:
  /// **'Reagieren'**
  String get chatReact;

  /// No description provided for @chatRetry.
  ///
  /// In de, this message translates to:
  /// **'Senden fehlgeschlagen – tippen zum Wiederholen'**
  String get chatRetry;

  /// No description provided for @chatNotSent.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesendet. Bitte erneut schreiben.'**
  String get chatNotSent;

  /// No description provided for @chatSending.
  ///
  /// In de, this message translates to:
  /// **'Wird gesendet …'**
  String get chatSending;

  /// No description provided for @chatStatusSent.
  ///
  /// In de, this message translates to:
  /// **'Gesendet'**
  String get chatStatusSent;

  /// No description provided for @chatStatusRead.
  ///
  /// In de, this message translates to:
  /// **'Gelesen'**
  String get chatStatusRead;

  /// No description provided for @chatStatusReadBy.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Gelesen von 1} other{Gelesen von {count}}}'**
  String chatStatusReadBy(int count);

  /// No description provided for @chatReadByTitle.
  ///
  /// In de, this message translates to:
  /// **'Gelesen von'**
  String get chatReadByTitle;

  /// No description provided for @chatEncryptedNote.
  ///
  /// In de, this message translates to:
  /// **'Ende-zu-Ende-verschlüsselt'**
  String get chatEncryptedNote;

  /// No description provided for @chatAttachmentBlocked.
  ///
  /// In de, this message translates to:
  /// **'Anhang blockiert (Typ oder Größe nicht erlaubt)'**
  String get chatAttachmentBlocked;

  /// No description provided for @chatLoadAttachment.
  ///
  /// In de, this message translates to:
  /// **'Anhang laden'**
  String get chatLoadAttachment;

  /// No description provided for @chatSaveAttachment.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get chatSaveAttachment;

  /// No description provided for @chatMessageFrom.
  ///
  /// In de, this message translates to:
  /// **'Nachricht von {name}'**
  String chatMessageFrom(String name);

  /// No description provided for @chatMessageFromYou.
  ///
  /// In de, this message translates to:
  /// **'Nachricht von dir'**
  String get chatMessageFromYou;

  /// No description provided for @chatToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In de, this message translates to:
  /// **'Gestern'**
  String get chatYesterday;

  /// No description provided for @chatNewMessages.
  ///
  /// In de, this message translates to:
  /// **'Neue Nachrichten'**
  String get chatNewMessages;

  /// No description provided for @chatQuoteMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr anzeigen'**
  String get chatQuoteMore;

  /// No description provided for @chatQuoteLess.
  ///
  /// In de, this message translates to:
  /// **'Weniger anzeigen'**
  String get chatQuoteLess;

  /// No description provided for @chatReplyUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Antwort auf eine Nachricht, die hier nicht angezeigt wird'**
  String get chatReplyUnavailable;

  /// No description provided for @chatYou.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get chatYou;

  /// No description provided for @chatFormerMember.
  ///
  /// In de, this message translates to:
  /// **'Ehemaliges Mitglied'**
  String get chatFormerMember;

  /// No description provided for @chatFormerMemberQuoted.
  ///
  /// In de, this message translates to:
  /// **'„Ehemaliges Mitglied“'**
  String get chatFormerMemberQuoted;

  /// No description provided for @logout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get logout;

  /// No description provided for @logoutBody.
  ///
  /// In de, this message translates to:
  /// **'Termine, Einkaufszettel, Aufgaben, Geburts- und Gedenktage, Ferien und Urlaub, Avatar-Fotos, Kassenbücher und Kontakte werden beim Beenden der Sitzung von diesem Gerät entfernt. Was schon gesendet ist, bleibt verschlüsselt in deiner Familie und kommt nach der nächsten Anmeldung zurück; noch nicht gesendete Änderungen gehen verloren.'**
  String get logoutBody;

  /// No description provided for @settingsAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get settingsAccount;

  /// No description provided for @settingsServer.
  ///
  /// In de, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// No description provided for @serverContactUnknown.
  ///
  /// In de, this message translates to:
  /// **'Kontakt: nicht angegeben'**
  String get serverContactUnknown;

  /// No description provided for @serverContact.
  ///
  /// In de, this message translates to:
  /// **'Kontakt: {contact}'**
  String serverContact(String contact);

  /// No description provided for @errAlreadyExists.
  ///
  /// In de, this message translates to:
  /// **'Es gibt bereits eine Familie für dieses Konto.'**
  String get errAlreadyExists;

  /// No description provided for @errRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Anfragen. Bitte später erneut versuchen.'**
  String get errRateLimited;

  /// No description provided for @chatUndecryptable.
  ///
  /// In de, this message translates to:
  /// **'Nachricht kann nicht entschlüsselt werden'**
  String get chatUndecryptable;

  /// No description provided for @syncing.
  ///
  /// In de, this message translates to:
  /// **'Synchronisiere …'**
  String get syncing;

  /// No description provided for @reminderTitle.
  ///
  /// In de, this message translates to:
  /// **'Erinnerung'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In de, this message translates to:
  /// **'Termin in {duration}'**
  String reminderBody(String duration);

  /// No description provided for @reminderBodyNow.
  ///
  /// In de, this message translates to:
  /// **'Der Termin beginnt jetzt'**
  String get reminderBodyNow;

  /// No description provided for @activityChatBody.
  ///
  /// In de, this message translates to:
  /// **'Neue Nachrichten'**
  String get activityChatBody;

  /// No description provided for @activityShoppingBody.
  ///
  /// In de, this message translates to:
  /// **'Neue Einträge auf dem Einkaufszettel'**
  String get activityShoppingBody;

  /// No description provided for @activityChannelName.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten und Einkauf'**
  String get activityChannelName;

  /// No description provided for @activityChannelDescription.
  ///
  /// In de, this message translates to:
  /// **'Meldungen zu neuen Nachrichten und Einkaufseinträgen. Sie zeigen keine Inhalte an.'**
  String get activityChannelDescription;

  /// No description provided for @settingsActivity.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen'**
  String get settingsActivity;

  /// No description provided for @settingsNotifyChat.
  ///
  /// In de, this message translates to:
  /// **'Neue Chat-Nachrichten'**
  String get settingsNotifyChat;

  /// No description provided for @settingsNotifyShopping.
  ///
  /// In de, this message translates to:
  /// **'Neue Einträge auf dem Einkaufszettel'**
  String get settingsNotifyShopping;

  /// No description provided for @settingsActivityHint.
  ///
  /// In de, this message translates to:
  /// **'Meldungen ohne Inhalt, nur solange die App geöffnet ist. Auf Mobilgeräten können sie im Hintergrund und bei beendeter App ausbleiben (es gibt keinen Push-Dienst).'**
  String get settingsActivityHint;

  /// No description provided for @settingsActivityBadgeApple.
  ///
  /// In de, this message translates to:
  /// **'Die Zahl am App-Symbol erlaubst du in den Geräteeinstellungen unter Mitteilungen → FamilyNexus → Kennzeichen.'**
  String get settingsActivityBadgeApple;

  /// No description provided for @reminderChannelName.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen'**
  String get reminderChannelName;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen an Termine. Sie zeigen keine Inhalte an.'**
  String get reminderChannelDescription;

  /// No description provided for @durationNow.
  ///
  /// In de, this message translates to:
  /// **'0 Minuten'**
  String get durationNow;

  /// No description provided for @durationMinutes.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Minute} other{{count} Minuten}}'**
  String durationMinutes(int count);

  /// No description provided for @durationHours.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Stunde} other{{count} Stunden}}'**
  String durationHours(int count);

  /// No description provided for @durationDays.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tag} other{{count} Tage}}'**
  String durationDays(int count);

  /// No description provided for @reminderBefore.
  ///
  /// In de, this message translates to:
  /// **'{duration} vorher'**
  String reminderBefore(String duration);

  /// No description provided for @reminderAtStart.
  ///
  /// In de, this message translates to:
  /// **'Zur Startzeit'**
  String get reminderAtStart;

  /// No description provided for @remindersTitle.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen'**
  String get remindersTitle;

  /// No description provided for @remindersPermissionTitle.
  ///
  /// In de, this message translates to:
  /// **'Berechtigung fehlt'**
  String get remindersPermissionTitle;

  /// No description provided for @remindersHint.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen sind lokale Benachrichtigungen dieses Geräts. Sie zeigen nie Titel oder Ort.'**
  String get remindersHint;

  /// No description provided for @remindersPermissionNotifications.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen sind blockiert. Ohne sie erscheinen keine Erinnerungen.'**
  String get remindersPermissionNotifications;

  /// No description provided for @remindersPermissionExact.
  ///
  /// In de, this message translates to:
  /// **'Genaue Alarme sind nicht erlaubt. Erinnerungen können sich verspäten.'**
  String get remindersPermissionExact;

  /// No description provided for @remindersAllow.
  ///
  /// In de, this message translates to:
  /// **'Erlauben'**
  String get remindersAllow;

  /// No description provided for @remindersPermissionSystem.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen sind in den Geräteeinstellungen ausgeschaltet. Erlaube sie dort für FamilyNexus, sonst erscheinen keine Erinnerungen.'**
  String get remindersPermissionSystem;

  /// No description provided for @remindersOpenSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen öffnen'**
  String get remindersOpenSettings;

  /// No description provided for @todayAllEvents.
  ///
  /// In de, this message translates to:
  /// **'Alle Termine'**
  String get todayAllEvents;

  /// No description provided for @remindersOverview.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get remindersOverview;

  /// No description provided for @remindersDueHeader.
  ///
  /// In de, this message translates to:
  /// **'Fällig ({count})'**
  String remindersDueHeader(int count);

  /// No description provided for @remindersPlannedHeader.
  ///
  /// In de, this message translates to:
  /// **'Geplant ({count})'**
  String remindersPlannedHeader(int count);

  /// No description provided for @remindersDueCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Erinnerung fällig} other{{count} Erinnerungen fällig}}'**
  String remindersDueCount(int count);

  /// No description provided for @remindersAcknowledge.
  ///
  /// In de, this message translates to:
  /// **'Erinnerung an {title} bestätigen'**
  String remindersAcknowledge(String title);

  /// No description provided for @remindersAcknowledgeAll.
  ///
  /// In de, this message translates to:
  /// **'Alle bestätigen'**
  String get remindersAcknowledgeAll;

  /// No description provided for @remindersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Erinnerungen fällig oder geplant.'**
  String get remindersEmpty;

  /// No description provided for @remindersFiresAt.
  ///
  /// In de, this message translates to:
  /// **'Erinnerung: {time}'**
  String remindersFiresAt(String time);

  /// No description provided for @remindersPlanned.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Erinnerung geplant} =1{1 Erinnerung geplant} other{{count} Erinnerungen geplant}}'**
  String remindersPlanned(int count);

  /// No description provided for @remindersDefault.
  ///
  /// In de, this message translates to:
  /// **'Standard-Erinnerung'**
  String get remindersDefault;

  /// No description provided for @remindersNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get remindersNone;

  /// No description provided for @viewDay.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get viewDay;

  /// No description provided for @viewWeek.
  ///
  /// In de, this message translates to:
  /// **'Woche'**
  String get viewWeek;

  /// No description provided for @viewMonth.
  ///
  /// In de, this message translates to:
  /// **'Monat'**
  String get viewMonth;

  /// No description provided for @viewAgenda.
  ///
  /// In de, this message translates to:
  /// **'Agenda'**
  String get viewAgenda;

  /// No description provided for @calendarToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get calendarToday;

  /// No description provided for @calendarPrevious.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get calendarPrevious;

  /// No description provided for @calendarNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get calendarNext;

  /// No description provided for @calendarAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get calendarAll;

  /// No description provided for @calendarFilterPerson.
  ///
  /// In de, this message translates to:
  /// **'Nach Person filtern'**
  String get calendarFilterPerson;

  /// No description provided for @calendarNoEvents.
  ///
  /// In de, this message translates to:
  /// **'Keine Termine'**
  String get calendarNoEvents;

  /// No description provided for @calendarAllDay.
  ///
  /// In de, this message translates to:
  /// **'Ganztägig'**
  String get calendarAllDay;

  /// No description provided for @calendarNewEvent.
  ///
  /// In de, this message translates to:
  /// **'Neuer Termin'**
  String get calendarNewEvent;

  /// No description provided for @calendarEventsOnDay.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Termine} =1{1 Termin} other{{count} Termine}}'**
  String calendarEventsOnDay(int count);

  /// No description provided for @timeOffInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte Name (höchstens {count} Zeichen, bei Ferien Pflicht) und Zeitraum prüfen: Ende nicht vor dem Anfang, höchstens {days} Tage.'**
  String timeOffInvalid(int count, int days);

  /// No description provided for @timeOffLimit.
  ///
  /// In de, this message translates to:
  /// **'Es sind keine weiteren Einträge möglich.'**
  String get timeOffLimit;

  /// No description provided for @eventTypeTimeOff.
  ///
  /// In de, this message translates to:
  /// **'Ferien und Urlaub'**
  String get eventTypeTimeOff;

  /// No description provided for @settingsSectionCalendar.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get settingsSectionCalendar;

  /// No description provided for @timeOffSettingsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Ferien der Familie und Urlaub der Mitglieder'**
  String get timeOffSettingsSubtitle;

  /// No description provided for @timeOffHolidays.
  ///
  /// In de, this message translates to:
  /// **'Ferien'**
  String get timeOffHolidays;

  /// No description provided for @timeOffLeave.
  ///
  /// In de, this message translates to:
  /// **'Urlaub'**
  String get timeOffLeave;

  /// No description provided for @timeOffHolidayLine.
  ///
  /// In de, this message translates to:
  /// **'Ferien: {name}'**
  String timeOffHolidayLine(String name);

  /// No description provided for @timeOffLeaveLine.
  ///
  /// In de, this message translates to:
  /// **'Urlaub: {person}'**
  String timeOffLeaveLine(String person);

  /// No description provided for @timeOffLeaveNamedLine.
  ///
  /// In de, this message translates to:
  /// **'Urlaub: {person} · {name}'**
  String timeOffLeaveNamedLine(String person, String name);

  /// No description provided for @timeOffMore.
  ///
  /// In de, this message translates to:
  /// **'{n, plural, =1{und 1 weitere} other{und {n} weitere}}'**
  String timeOffMore(int n);

  /// No description provided for @timeOffHolidaysHint.
  ///
  /// In de, this message translates to:
  /// **'Ferien gelten für die ganze Familie.'**
  String get timeOffHolidaysHint;

  /// No description provided for @timeOffHolidaysModeratorsOnly.
  ///
  /// In de, this message translates to:
  /// **'Ferien pflegen die Moderatoren.'**
  String get timeOffHolidaysModeratorsOnly;

  /// No description provided for @timeOffHolidaysEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ferien eingetragen.'**
  String get timeOffHolidaysEmpty;

  /// No description provided for @timeOffLeaveVisible.
  ///
  /// In de, this message translates to:
  /// **'Alle Familienmitglieder sehen deinen Urlaub.'**
  String get timeOffLeaveVisible;

  /// No description provided for @timeOffLeaveEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keinen Urlaub eingetragen.'**
  String get timeOffLeaveEmpty;

  /// No description provided for @timeOffOthers.
  ///
  /// In de, this message translates to:
  /// **'Urlaub der anderen'**
  String get timeOffOthers;

  /// No description provided for @timeOffFormer.
  ///
  /// In de, this message translates to:
  /// **'{n, plural, =1{Ausgetretene (1 Eintrag)} other{Ausgetretene ({n} Einträge)}}'**
  String timeOffFormer(int n);

  /// No description provided for @timeOffPast.
  ///
  /// In de, this message translates to:
  /// **'Vergangen ({n})'**
  String timeOffPast(int n);

  /// No description provided for @timeOffHidden.
  ///
  /// In de, this message translates to:
  /// **'Von einem Moderator ausgeblendet'**
  String get timeOffHidden;

  /// No description provided for @timeOffHiddenCount.
  ///
  /// In de, this message translates to:
  /// **'{n, plural, =1{1 Eintrag} other{{n} Einträge}}'**
  String timeOffHiddenCount(int n);

  /// No description provided for @timeOffHiddenHint.
  ///
  /// In de, this message translates to:
  /// **'In der Familie ausgeblendet. Löschen entfernt ihn auch auf Geräten, die ihn noch zeigen.'**
  String get timeOffHiddenHint;

  /// No description provided for @timeOffHolidayAdd.
  ///
  /// In de, this message translates to:
  /// **'Ferien anlegen'**
  String get timeOffHolidayAdd;

  /// No description provided for @timeOffHolidayEdit.
  ///
  /// In de, this message translates to:
  /// **'Ferien ändern'**
  String get timeOffHolidayEdit;

  /// No description provided for @timeOffHolidayDelete.
  ///
  /// In de, this message translates to:
  /// **'Ferien löschen'**
  String get timeOffHolidayDelete;

  /// No description provided for @timeOffLeaveAdd.
  ///
  /// In de, this message translates to:
  /// **'Urlaub anlegen'**
  String get timeOffLeaveAdd;

  /// No description provided for @timeOffLeaveEdit.
  ///
  /// In de, this message translates to:
  /// **'Urlaub ändern'**
  String get timeOffLeaveEdit;

  /// No description provided for @timeOffLeaveDelete.
  ///
  /// In de, this message translates to:
  /// **'Urlaub löschen'**
  String get timeOffLeaveDelete;

  /// No description provided for @timeOffLeaveRemove.
  ///
  /// In de, this message translates to:
  /// **'Urlaub entfernen'**
  String get timeOffLeaveRemove;

  /// No description provided for @timeOffRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get timeOffRemove;

  /// No description provided for @timeOffDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ ({range}) für alle Familienmitglieder löschen?'**
  String timeOffDeleteBody(String name, String range);

  /// No description provided for @timeOffRemoveBody.
  ///
  /// In de, this message translates to:
  /// **'Urlaub von {person} ({range}) in der Familie ausblenden? Das lässt sich nicht rückgängig machen.'**
  String timeOffRemoveBody(String person, String range);

  /// No description provided for @timeOffSaved.
  ///
  /// In de, this message translates to:
  /// **'Eintrag gespeichert.'**
  String get timeOffSaved;

  /// No description provided for @timeOffDeleted.
  ///
  /// In de, this message translates to:
  /// **'Eintrag gelöscht.'**
  String get timeOffDeleted;

  /// No description provided for @timeOffRemoved.
  ///
  /// In de, this message translates to:
  /// **'Urlaub entfernt.'**
  String get timeOffRemoved;

  /// No description provided for @timeOffHolidayName.
  ///
  /// In de, this message translates to:
  /// **'Name der Ferien'**
  String get timeOffHolidayName;

  /// No description provided for @timeOffLeaveName.
  ///
  /// In de, this message translates to:
  /// **'Name (optional)'**
  String get timeOffLeaveName;

  /// No description provided for @timeOffFrom.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get timeOffFrom;

  /// No description provided for @timeOffTo.
  ///
  /// In de, this message translates to:
  /// **'Bis'**
  String get timeOffTo;

  /// No description provided for @timeOffNameEmpty.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get timeOffNameEmpty;

  /// No description provided for @timeOffNameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Name enthält unzulässige Zeichen.'**
  String get timeOffNameInvalid;

  /// No description provided for @timeOffOrder.
  ///
  /// In de, this message translates to:
  /// **'Das Ende darf nicht vor dem Anfang liegen.'**
  String get timeOffOrder;

  /// No description provided for @timeOffTooLong.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {days} Tage sind möglich.'**
  String timeOffTooLong(int days);

  /// No description provided for @calendarYearText.
  ///
  /// In de, this message translates to:
  /// **'Tag {day} von {total} · noch {left, plural, =0{0 Tage} =1{1 Tag} other{{left} Tage}} · {percent} % des Jahres verstrichen'**
  String calendarYearText(int day, int total, int left, int percent);

  /// No description provided for @calendarYearSemantics.
  ///
  /// In de, this message translates to:
  /// **'Jahresfortschritt: {percent} Prozent verstrichen'**
  String calendarYearSemantics(int percent);

  /// No description provided for @todayNext.
  ///
  /// In de, this message translates to:
  /// **'Nächste Termine'**
  String get todayNext;

  /// No description provided for @todayUnread.
  ///
  /// In de, this message translates to:
  /// **'Ungelesene Nachrichten'**
  String get todayUnread;

  /// No description provided for @todayUnreadCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine ungelesenen Nachrichten} =1{1 ungelesene Nachricht} other{{count} ungelesene Nachrichten}}'**
  String todayUnreadCount(int count);

  /// No description provided for @todayNoUpcoming.
  ///
  /// In de, this message translates to:
  /// **'In den nächsten 30 Tagen stehen keine Termine an.'**
  String get todayNoUpcoming;

  /// No description provided for @todayOpenChat.
  ///
  /// In de, this message translates to:
  /// **'Chat öffnen'**
  String get todayOpenChat;

  /// No description provided for @visibilityPrivate.
  ///
  /// In de, this message translates to:
  /// **'Privat'**
  String get visibilityPrivate;

  /// No description provided for @visibilityShared.
  ///
  /// In de, this message translates to:
  /// **'Geteilt'**
  String get visibilityShared;

  /// No description provided for @visibilityPrivateHint.
  ///
  /// In de, this message translates to:
  /// **'Nur für dich, verschlüsselt zwischen deinen eigenen Geräten. Wird nie an die Familie gesendet.'**
  String get visibilityPrivateHint;

  /// No description provided for @visibilitySharedHint.
  ///
  /// In de, this message translates to:
  /// **'Verschlüsselt an die Familie gesendet. Mitglieder sehen den Termin und können zu- oder absagen.'**
  String get visibilitySharedHint;

  /// No description provided for @visibilityChangeNote.
  ///
  /// In de, this message translates to:
  /// **'Bereits an die Familie gesendete Inhalte bleiben auf deren Geräten, auch wenn du den Termin später privat machst.'**
  String get visibilityChangeNote;

  /// No description provided for @eventNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Termin'**
  String get eventNew;

  /// No description provided for @eventEdit.
  ///
  /// In de, this message translates to:
  /// **'Termin bearbeiten'**
  String get eventEdit;

  /// No description provided for @eventTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get eventTitle;

  /// No description provided for @eventTitleRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Titel eingeben.'**
  String get eventTitleRequired;

  /// No description provided for @eventAllDay.
  ///
  /// In de, this message translates to:
  /// **'Ganztägig'**
  String get eventAllDay;

  /// No description provided for @eventStart.
  ///
  /// In de, this message translates to:
  /// **'Beginn'**
  String get eventStart;

  /// No description provided for @eventEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende'**
  String get eventEnd;

  /// No description provided for @eventEndBeforeStart.
  ///
  /// In de, this message translates to:
  /// **'Das Ende muss nach dem Beginn liegen.'**
  String get eventEndBeforeStart;

  /// No description provided for @eventLocation.
  ///
  /// In de, this message translates to:
  /// **'Ort'**
  String get eventLocation;

  /// No description provided for @eventNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get eventNote;

  /// No description provided for @eventColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get eventColor;

  /// No description provided for @eventColorName.
  ///
  /// In de, this message translates to:
  /// **'Farbe {number}'**
  String eventColorName(int number);

  /// No description provided for @eventAttendees.
  ///
  /// In de, this message translates to:
  /// **'Teilnehmer'**
  String get eventAttendees;

  /// No description provided for @eventVisibility.
  ///
  /// In de, this message translates to:
  /// **'Sichtbarkeit'**
  String get eventVisibility;

  /// No description provided for @eventTimeZone.
  ///
  /// In de, this message translates to:
  /// **'Zeitzone: {zone}'**
  String eventTimeZone(String zone);

  /// No description provided for @eventSaveError.
  ///
  /// In de, this message translates to:
  /// **'Der Termin konnte nicht gespeichert werden.'**
  String get eventSaveError;

  /// No description provided for @eventRepeat.
  ///
  /// In de, this message translates to:
  /// **'Wiederholung'**
  String get eventRepeat;

  /// No description provided for @repeatNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get repeatNone;

  /// No description provided for @repeatDaily.
  ///
  /// In de, this message translates to:
  /// **'Täglich'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In de, this message translates to:
  /// **'Wöchentlich'**
  String get repeatWeekly;

  /// No description provided for @repeatMonthly.
  ///
  /// In de, this message translates to:
  /// **'Monatlich'**
  String get repeatMonthly;

  /// No description provided for @repeatYearly.
  ///
  /// In de, this message translates to:
  /// **'Jährlich'**
  String get repeatYearly;

  /// No description provided for @repeatEvery.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get repeatEvery;

  /// No description provided for @repeatUnitDays.
  ///
  /// In de, this message translates to:
  /// **'Tage'**
  String get repeatUnitDays;

  /// No description provided for @repeatUnitWeeks.
  ///
  /// In de, this message translates to:
  /// **'Wochen'**
  String get repeatUnitWeeks;

  /// No description provided for @repeatUnitMonths.
  ///
  /// In de, this message translates to:
  /// **'Monate'**
  String get repeatUnitMonths;

  /// No description provided for @repeatUnitYears.
  ///
  /// In de, this message translates to:
  /// **'Jahre'**
  String get repeatUnitYears;

  /// No description provided for @repeatEnds.
  ///
  /// In de, this message translates to:
  /// **'Endet'**
  String get repeatEnds;

  /// No description provided for @repeatEndsNever.
  ///
  /// In de, this message translates to:
  /// **'Nie'**
  String get repeatEndsNever;

  /// No description provided for @repeatEndsOn.
  ///
  /// In de, this message translates to:
  /// **'Am Datum'**
  String get repeatEndsOn;

  /// No description provided for @repeatEndsAfter.
  ///
  /// In de, this message translates to:
  /// **'Nach Anzahl'**
  String get repeatEndsAfter;

  /// No description provided for @repeatCount.
  ///
  /// In de, this message translates to:
  /// **'Anzahl'**
  String get repeatCount;

  /// No description provided for @repeatUntil.
  ///
  /// In de, this message translates to:
  /// **'Letzter Tag'**
  String get repeatUntil;

  /// No description provided for @repeatSummaryDaily.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Täglich} other{Alle {count} Tage}}'**
  String repeatSummaryDaily(int count);

  /// No description provided for @repeatSummaryWeekly.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Wöchentlich} other{Alle {count} Wochen}}'**
  String repeatSummaryWeekly(int count);

  /// No description provided for @repeatSummaryMonthly.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Monatlich} other{Alle {count} Monate}}'**
  String repeatSummaryMonthly(int count);

  /// No description provided for @repeatSummaryYearly.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Jährlich} other{Alle {count} Jahre}}'**
  String repeatSummaryYearly(int count);

  /// No description provided for @weekdayMon.
  ///
  /// In de, this message translates to:
  /// **'Mo'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In de, this message translates to:
  /// **'Di'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In de, this message translates to:
  /// **'Mi'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In de, this message translates to:
  /// **'Do'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In de, this message translates to:
  /// **'Fr'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In de, this message translates to:
  /// **'Sa'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In de, this message translates to:
  /// **'So'**
  String get weekdaySun;

  /// No description provided for @eventDelete.
  ///
  /// In de, this message translates to:
  /// **'Termin löschen'**
  String get eventDelete;

  /// No description provided for @eventDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Diesen Termin wirklich löschen?'**
  String get eventDeleteConfirm;

  /// No description provided for @eventDeleteSeriesConfirm.
  ///
  /// In de, this message translates to:
  /// **'Alle Vorkommen oder nur dieses löschen?'**
  String get eventDeleteSeriesConfirm;

  /// No description provided for @eventDeleteThis.
  ///
  /// In de, this message translates to:
  /// **'Nur dieses'**
  String get eventDeleteThis;

  /// No description provided for @eventDeleteAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get eventDeleteAll;

  /// No description provided for @eventDeleteError.
  ///
  /// In de, this message translates to:
  /// **'Der Termin konnte nicht gelöscht werden.'**
  String get eventDeleteError;

  /// No description provided for @eventShareInChat.
  ///
  /// In de, this message translates to:
  /// **'Im Chat teilen'**
  String get eventShareInChat;

  /// No description provided for @eventShared.
  ///
  /// In de, this message translates to:
  /// **'Im Chat geteilt'**
  String get eventShared;

  /// No description provided for @eventOwner.
  ///
  /// In de, this message translates to:
  /// **'Von {name}'**
  String eventOwner(String name);

  /// No description provided for @eventOwnerYou.
  ///
  /// In de, this message translates to:
  /// **'Von dir'**
  String get eventOwnerYou;

  /// No description provided for @eventRsvp.
  ///
  /// In de, this message translates to:
  /// **'Antwort'**
  String get eventRsvp;

  /// No description provided for @rsvpAccept.
  ///
  /// In de, this message translates to:
  /// **'Zusagen'**
  String get rsvpAccept;

  /// No description provided for @rsvpDecline.
  ///
  /// In de, this message translates to:
  /// **'Absagen'**
  String get rsvpDecline;

  /// No description provided for @rsvpMaybe.
  ///
  /// In de, this message translates to:
  /// **'Vielleicht'**
  String get rsvpMaybe;

  /// No description provided for @rsvpAccepted.
  ///
  /// In de, this message translates to:
  /// **'Zugesagt'**
  String get rsvpAccepted;

  /// No description provided for @rsvpDeclined.
  ///
  /// In de, this message translates to:
  /// **'Abgesagt'**
  String get rsvpDeclined;

  /// No description provided for @rsvpMaybeStatus.
  ///
  /// In de, this message translates to:
  /// **'Vielleicht'**
  String get rsvpMaybeStatus;

  /// No description provided for @rsvpNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Antwort'**
  String get rsvpNone;

  /// No description provided for @eventHistory.
  ///
  /// In de, this message translates to:
  /// **'Letzte Änderungen auf diesem Gerät'**
  String get eventHistory;

  /// No description provided for @eventVersion.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String eventVersion(int version);

  /// No description provided for @eventRecurring.
  ///
  /// In de, this message translates to:
  /// **'Wiederholt'**
  String get eventRecurring;

  /// No description provided for @eventCancelled.
  ///
  /// In de, this message translates to:
  /// **'Gelöscht'**
  String get eventCancelled;

  /// No description provided for @eventReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur der Ersteller und Moderatoren können diesen Termin ändern.'**
  String get eventReadOnly;

  /// No description provided for @eventDeleteOccurrenceConfirm.
  ///
  /// In de, this message translates to:
  /// **'Dieses Vorkommen aus der Serie nehmen? Die Serie bleibt bestehen.'**
  String get eventDeleteOccurrenceConfirm;

  /// No description provided for @eventEditedLine.
  ///
  /// In de, this message translates to:
  /// **'{name} · {date} (laut Absender)'**
  String eventEditedLine(String name, String date);

  /// No description provided for @eventLastEditedBy.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt geändert von {name} · {date} (laut Absender)'**
  String eventLastEditedBy(String name, String date);

  /// No description provided for @eventYourReminders.
  ///
  /// In de, this message translates to:
  /// **'Deine Erinnerungen'**
  String get eventYourReminders;

  /// No description provided for @eventResetReminders.
  ///
  /// In de, this message translates to:
  /// **'Standard verwenden'**
  String get eventResetReminders;

  /// No description provided for @chatEventCard.
  ///
  /// In de, this message translates to:
  /// **'Termin'**
  String get chatEventCard;

  /// No description provided for @chatEventMissing.
  ///
  /// In de, this message translates to:
  /// **'Termin nicht verfügbar'**
  String get chatEventMissing;

  /// No description provided for @settingsReminders.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen'**
  String get settingsReminders;

  /// No description provided for @repeatUntilInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das letzte Datum der Wiederholung liegt vor dem ersten Termin.'**
  String get repeatUntilInvalid;

  /// No description provided for @errReauth.
  ///
  /// In de, this message translates to:
  /// **'Bitte bestätige dein Passwort.'**
  String get errReauth;

  /// No description provided for @securityTitle.
  ///
  /// In de, this message translates to:
  /// **'Notfall-Schlüssel und Geräte'**
  String get securityTitle;

  /// No description provided for @securityPasswordTitle.
  ///
  /// In de, this message translates to:
  /// **'Passwort bestätigen'**
  String get securityPasswordTitle;

  /// No description provided for @securityPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Der Server verlangt dein Passwort zur Bestätigung. Es wird nicht gespeichert.'**
  String get securityPasswordHint;

  /// No description provided for @securityStatusReady.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät ist verifiziert.'**
  String get securityStatusReady;

  /// No description provided for @securityStatusNeeds.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät ist noch nicht verifiziert.'**
  String get securityStatusNeeds;

  /// No description provided for @securityDevices.
  ///
  /// In de, this message translates to:
  /// **'Geräte deines Kontos'**
  String get securityDevices;

  /// No description provided for @securityDeviceThis.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät'**
  String get securityDeviceThis;

  /// No description provided for @securityDeviceVerified.
  ///
  /// In de, this message translates to:
  /// **'Verifiziert'**
  String get securityDeviceVerified;

  /// No description provided for @securityDeviceUnverified.
  ///
  /// In de, this message translates to:
  /// **'Nicht verifiziert'**
  String get securityDeviceUnverified;

  /// No description provided for @securityVerifyDevice.
  ///
  /// In de, this message translates to:
  /// **'Verifizieren'**
  String get securityVerifyDevice;

  /// No description provided for @securityVerifyPerson.
  ///
  /// In de, this message translates to:
  /// **'Verifizieren'**
  String get securityVerifyPerson;

  /// No description provided for @verifyTitle.
  ///
  /// In de, this message translates to:
  /// **'Verifizierung'**
  String get verifyTitle;

  /// No description provided for @verifyIncoming.
  ///
  /// In de, this message translates to:
  /// **'{peer} möchte die Verifizierung starten.'**
  String verifyIncoming(String peer);

  /// No description provided for @verifyWaiting.
  ///
  /// In de, this message translates to:
  /// **'Warte auf die Gegenseite …'**
  String get verifyWaiting;

  /// No description provided for @verifyCompare.
  ///
  /// In de, this message translates to:
  /// **'Vergleiche diese Symbole mit denen auf dem anderen Gerät. Sie müssen in gleicher Reihenfolge übereinstimmen.'**
  String get verifyCompare;

  /// No description provided for @verifyMatch.
  ///
  /// In de, this message translates to:
  /// **'Sie stimmen überein'**
  String get verifyMatch;

  /// No description provided for @verifyNoMatch.
  ///
  /// In de, this message translates to:
  /// **'Sie stimmen nicht überein'**
  String get verifyNoMatch;

  /// No description provided for @verifyWaitingConfirm.
  ///
  /// In de, this message translates to:
  /// **'Warte auf Bestätigung der Gegenseite …'**
  String get verifyWaitingConfirm;

  /// No description provided for @verifyDone.
  ///
  /// In de, this message translates to:
  /// **'Verifiziert.'**
  String get verifyDone;

  /// No description provided for @verifyCancelled.
  ///
  /// In de, this message translates to:
  /// **'Die Verifizierung wurde abgebrochen.'**
  String get verifyCancelled;

  /// No description provided for @accept.
  ///
  /// In de, this message translates to:
  /// **'Annehmen'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get decline;

  /// No description provided for @familyManage.
  ///
  /// In de, this message translates to:
  /// **'Verwaltung'**
  String get familyManage;

  /// No description provided for @familyInvite.
  ///
  /// In de, this message translates to:
  /// **'Mitglied einladen'**
  String get familyInvite;

  /// No description provided for @familyInviteLinkTitle.
  ///
  /// In de, this message translates to:
  /// **'Jemanden einladen'**
  String get familyInviteLinkTitle;

  /// No description provided for @familyInviteLinkHint.
  ///
  /// In de, this message translates to:
  /// **'Der Link ist {validity} gültig und nur einmal verwendbar. Ein Moderator bestätigt die Anfrage, bevor die Person aufgenommen wird; auch die Bestätigung muss in diese Zeit fallen. Gib ihn nur der Person, die du einladen willst.'**
  String familyInviteLinkHint(String validity);

  /// No description provided for @familyInviteShowQr.
  ///
  /// In de, this message translates to:
  /// **'QR-Code anzeigen'**
  String get familyInviteShowQr;

  /// No description provided for @familyInviteCopyLink.
  ///
  /// In de, this message translates to:
  /// **'Link kopieren'**
  String get familyInviteCopyLink;

  /// No description provided for @familyInviteCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert.'**
  String get familyInviteCopied;

  /// No description provided for @familyInviteById.
  ///
  /// In de, this message translates to:
  /// **'Per Benutzer-ID einladen'**
  String get familyInviteById;

  /// No description provided for @familyInviteByIdHint.
  ///
  /// In de, this message translates to:
  /// **'@name:server'**
  String get familyInviteByIdHint;

  /// No description provided for @familyInviteSend.
  ///
  /// In de, this message translates to:
  /// **'Einladen'**
  String get familyInviteSend;

  /// No description provided for @familyInviteInvalidId.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige Benutzer-ID eingeben, z. B. @anna:beispiel.de.'**
  String get familyInviteInvalidId;

  /// No description provided for @familyInviteSent.
  ///
  /// In de, this message translates to:
  /// **'Einladung gesendet.'**
  String get familyInviteSent;

  /// No description provided for @familyRequests.
  ///
  /// In de, this message translates to:
  /// **'Beitrittsanfragen'**
  String get familyRequests;

  /// No description provided for @familyRequestApprove.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get familyRequestApprove;

  /// No description provided for @familyRequestReject.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get familyRequestReject;

  /// No description provided for @familyMemberPromote.
  ///
  /// In de, this message translates to:
  /// **'Zum Moderator ernennen'**
  String get familyMemberPromote;

  /// No description provided for @familyMemberRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get familyMemberRemove;

  /// No description provided for @familyMemberRemoveConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} wirklich aus der Familie entfernen? Die Raumschlüssel werden erneuert; neue Inhalte kann {name} nicht mehr lesen.'**
  String familyMemberRemoveConfirm(String name);

  /// No description provided for @familyMemberPromoteConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} zum Moderator ernennen? Moderatoren können einladen, ernennen und entfernen.'**
  String familyMemberPromoteConfirm(String name);

  /// No description provided for @familyRename.
  ///
  /// In de, this message translates to:
  /// **'Familienname ändern'**
  String get familyRename;

  /// No description provided for @familyRenamed.
  ///
  /// In de, this message translates to:
  /// **'Name geändert.'**
  String get familyRenamed;

  /// No description provided for @familyDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigt.'**
  String get familyDone;

  /// No description provided for @familyOnlyModerators.
  ///
  /// In de, this message translates to:
  /// **'Nur Moderatoren verwalten die Familie.'**
  String get familyOnlyModerators;

  /// No description provided for @joinTitle.
  ///
  /// In de, this message translates to:
  /// **'Familie beitreten'**
  String get joinTitle;

  /// No description provided for @joinHint.
  ///
  /// In de, this message translates to:
  /// **'Füge den Einladungslink ein oder öffne den Link bzw. QR-Code mit der Kamera-App.'**
  String get joinHint;

  /// No description provided for @joinLinkLabel.
  ///
  /// In de, this message translates to:
  /// **'Einladungslink'**
  String get joinLinkLabel;

  /// No description provided for @joinSend.
  ///
  /// In de, this message translates to:
  /// **'Beitritt anfragen'**
  String get joinSend;

  /// No description provided for @joinPending.
  ///
  /// In de, this message translates to:
  /// **'Fast geschafft! Deine Anfrage ist unterwegs. Sobald sie bestätigt ist, bist du dabei.'**
  String get joinPending;

  /// No description provided for @joinCancel.
  ///
  /// In de, this message translates to:
  /// **'Anfrage zurückziehen'**
  String get joinCancel;

  /// No description provided for @invitationsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladungen'**
  String get invitationsTitle;

  /// No description provided for @invitationFrom.
  ///
  /// In de, this message translates to:
  /// **'Einladung von {inviter}'**
  String invitationFrom(String inviter);

  /// No description provided for @onbCreateOrJoin.
  ///
  /// In de, this message translates to:
  /// **'Gründe eine neue Familie oder tritt einer bestehenden bei.'**
  String get onbCreateOrJoin;

  /// No description provided for @onbCreateTab.
  ///
  /// In de, this message translates to:
  /// **'Gründen'**
  String get onbCreateTab;

  /// No description provided for @onbJoinTab.
  ///
  /// In de, this message translates to:
  /// **'Beitreten'**
  String get onbJoinTab;

  /// No description provided for @onbChangeAccount.
  ///
  /// In de, this message translates to:
  /// **'Anderes Konto verwenden'**
  String get onbChangeAccount;

  /// No description provided for @lockTitle.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus ist gesperrt'**
  String get lockTitle;

  /// No description provided for @lockHint.
  ///
  /// In de, this message translates to:
  /// **'Bestätige mit der Geräteanmeldung (PIN, Muster, Passwort oder Biometrie).'**
  String get lockHint;

  /// No description provided for @lockUnlock.
  ///
  /// In de, this message translates to:
  /// **'Entsperren'**
  String get lockUnlock;

  /// No description provided for @lockReason.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus entsperren'**
  String get lockReason;

  /// No description provided for @settingsLock.
  ///
  /// In de, this message translates to:
  /// **'App-Sperre'**
  String get settingsLock;

  /// No description provided for @settingsLockHint.
  ///
  /// In de, this message translates to:
  /// **'Sperrt die App nach Inaktivität. Die Bestätigung erfolgt mit der Sperre deines Geräts; die App speichert keine eigene PIN. Die Sperre ist ein Sichtschutz: Sie verdeckt die App, die Daten selbst schützt die Verschlüsselung und die Sperre deines Geräts.'**
  String get settingsLockHint;

  /// No description provided for @settingsLockUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät ist keine gesicherte Bildschirmsperre eingerichtet.'**
  String get settingsLockUnavailable;

  /// No description provided for @settingsLockUnavailableWindows.
  ///
  /// In de, this message translates to:
  /// **'Windows Hello ist gerade nicht verfügbar oder nicht eingerichtet.'**
  String get settingsLockUnavailableWindows;

  /// No description provided for @settingsLockFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Bestätigung war nicht erfolgreich.'**
  String get settingsLockFailed;

  /// No description provided for @settingsLockTimeout.
  ///
  /// In de, this message translates to:
  /// **'Sperren nach'**
  String get settingsLockTimeout;

  /// No description provided for @lockImmediately.
  ///
  /// In de, this message translates to:
  /// **'Sofort'**
  String get lockImmediately;

  /// No description provided for @lock1min.
  ///
  /// In de, this message translates to:
  /// **'1 Minute'**
  String get lock1min;

  /// No description provided for @lock5min.
  ///
  /// In de, this message translates to:
  /// **'5 Minuten'**
  String get lock5min;

  /// No description provided for @lock15min.
  ///
  /// In de, this message translates to:
  /// **'15 Minuten'**
  String get lock15min;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutzerklärung'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsDeleteData.
  ///
  /// In de, this message translates to:
  /// **'Alle lokalen Daten löschen'**
  String get settingsDeleteData;

  /// No description provided for @settingsDeleteDataHint.
  ///
  /// In de, this message translates to:
  /// **'Meldet dich ab und löscht Datenbank, Schlüssel und Erinnerungen auf diesem Gerät.'**
  String get settingsDeleteDataHint;

  /// Untertitel „Alle lokalen Daten löschen“ im Browser: dort gibt es keine Erinnerungen (E-53, #237).
  ///
  /// In de, this message translates to:
  /// **'Meldet dich ab und löscht Datenbank und Schlüssel in diesem Browser.'**
  String get settingsDeleteDataHintWeb;

  /// No description provided for @deleteDataTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle lokalen Daten löschen?'**
  String get deleteDataTitle;

  /// No description provided for @deleteDataBody.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten dieser App auf diesem Gerät werden unwiderruflich gelöscht und du wirst abgemeldet. Nachrichten und geteilte Termine auf Geräten anderer Familienmitglieder lassen sich technisch nicht löschen. Dein Konto beim Server bleibt bestehen; löschen kannst du es unter Einstellungen → Konto → „Konto löschen“.'**
  String get deleteDataBody;

  /// No description provided for @deleteDataConfirm.
  ///
  /// In de, this message translates to:
  /// **'Endgültig löschen'**
  String get deleteDataConfirm;

  /// No description provided for @privacyTitle.
  ///
  /// In de, this message translates to:
  /// **'Datenschutzerklärung'**
  String get privacyTitle;

  /// No description provided for @privacy1Title.
  ///
  /// In de, this message translates to:
  /// **'Wer verarbeitet deine Daten?'**
  String get privacy1Title;

  /// No description provided for @privacy1Body.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus ist freie Software (AGPL-3.0). Die App sendet keine Daten an den Herausgeber und enthält keine Telemetrie, Werbung oder Analyse. Für die Verarbeitung auf dem Server ist der Betreiber des von dir gewählten Anbieters (Matrix-Server) verantwortlich; du siehst ihn bei der Einrichtung im Schritt „Anbieter wählen“ und unter „Erweitert“. Legst du in der App ein Konto an, gehen Name, Benutzername, Passwort und – falls der Anbieter sie verlangt – deine E-Mail-Adresse nur an diesen Anbieter. Bei Anbietern mit eigener Anmeldeseite (z. B. matrix.org) gibst du diese Angaben direkt auf dessen Seite ein. Die App zeigt diese Seite in einer eingebetteten Ansicht (iOS, macOS, Android) oder im Browser (Linux, Windows); die Seite läuft dann im Prozess der App. Einladungslinks können eine Seite bei GitHub Pages öffnen (carpeasrael.github.io); öffnest du einen solchen Link im Browser, erhält GitHub als Hoster deine IP-Adresse.'**
  String get privacy1Body;

  /// No description provided for @privacy2Title.
  ///
  /// In de, this message translates to:
  /// **'Welche Daten gibt es?'**
  String get privacy2Title;

  /// No description provided for @privacy2Body.
  ///
  /// In de, this message translates to:
  /// **'Chatnachrichten, Dateien, geteilte und private Termine, Zusagen, Einkaufszettel, Aufgabenlisten mit ihrem Verlauf, Kalender-Themen (Name und Farbe), Geburts- und Gedenktage (Name und Datum, auch von Dritten und Verstorbenen), Ferien und Urlaub (Name und Zeitraum; beim Urlaub das Mitglied), Kassenbücher (Datum, Geschäft, Betrag, Währung, Notiz und optional ein Foto des Bons, verschlüsselt in einem eigenen Raum je Buch), Familienmitglieder samt der Wahl ihres Avatars (nur die Kennung eines der zwölf eingebauten Avatare) und, wenn gesetzt, ihr Avatar-Foto (quadratisch zugeschnitten und klein, verschlüsselt im Familienraum), den Lesestand der Mitglieder (bis zu welcher Nachricht jemand gelesen hat), das zuletzt geöffnete Gespräch (nur wenn eingeschaltet) und deine Einstellungen. Termine und Nachrichten liegen verschlüsselt ({cipher}) auf deinem Gerät. Der Schlüssel dafür liegt hier: {keyStore} – nicht in der Datenbankdatei.'**
  String privacy2Body(String keyStore, String cipher);

  /// No description provided for @privacy3Title.
  ///
  /// In de, this message translates to:
  /// **'Was sieht der Server?'**
  String get privacy3Title;

  /// No description provided for @privacy3Body.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten, Dateien und geteilte Termine werden Ende-zu-Ende-verschlüsselt (Matrix, Olm/Megolm); die Inhalte kann der Server nicht lesen. Sichtbar für den Betreiber bleiben Metadaten: Benutzer-ID, Geräte, Zeitpunkte, Raumgröße, Mitgliedschaften, öffentliche Lesebestätigungen (wer bis zu welcher Nachricht und wann gelesen hat; nur wenn „Lesebestätigung senden“ eingeschaltet ist, sie sind für den Server und den Anbieter deiner Gesprächspartner sichtbar), die Wahl deines Avatars (eines von zwölf Symbolen; ein Raumzustand, nicht Ende-zu-Ende-verschlüsselt), Größe und Zeitpunkt eines Avatar-Fotos (das Foto selbst ist Ende-zu-Ende-verschlüsselt), Mitglieder, Zeitpunkte und Größen der Ereignisse eines Kassenbuchs (nicht dessen Inhalt; dass ein Raum ein Kassenbuch der Familie ist, steht im Klartext im Raum) sowie Raum- und Profilnamen (etwa der Familienname). Mit einem eigenen Server bestimmst du selbst, wer diese Angaben sieht. Er beseitigt Metadaten und mögliche Föderation aber nicht: Bei serverübergreifender Kommunikation können über die Matrix-Föderation auch die Server anderer beteiligter Konten verschlüsselte Ereignisse und die für die Zustellung erforderlichen Metadaten erhalten.'**
  String get privacy3Body;

  /// No description provided for @privacy4Title.
  ///
  /// In de, this message translates to:
  /// **'Private Termine'**
  String get privacy4Title;

  /// No description provided for @privacy4Body.
  ///
  /// In de, this message translates to:
  /// **'Private Termine werden nie an die Familie gesendet. Zwischen deinen eigenen Geräten werden sie über einen privaten, verschlüsselten Raum abgeglichen, dem nur dein Konto angehört.'**
  String get privacy4Body;

  /// No description provided for @privacy5Title.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen und Benachrichtigungen'**
  String get privacy5Title;

  /// No description provided for @privacy5Body.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen sind lokale Benachrichtigungen. Sie zeigen nie Titel, Ort oder Notiz, nur „Termin in …“ oder „Der Termin beginnt jetzt“. Bei neuen Nachrichten und Einkaufseinträgen meldet die App nur „Neue Nachrichten“ bzw. „Neue Einträge auf dem Einkaufszettel“, ohne Absender oder Inhalt und nur, solange sie geöffnet ist (auf Mobilgeräten können sie im Hintergrund ausbleiben); die Zahl ungelesener Nachrichten kann am App-Symbol erscheinen. Es gibt keinen Push-Dienst eines Dritten.'**
  String get privacy5Body;

  /// No description provided for @privacy6Title.
  ///
  /// In de, this message translates to:
  /// **'Berechtigungen'**
  String get privacy6Title;

  /// No description provided for @privacy6Net.
  ///
  /// In de, this message translates to:
  /// **'Internet (Verbindung zum Server)'**
  String get privacy6Net;

  /// No description provided for @privacy6NotifAndroid.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen (Erinnerungen, neue Nachrichten und Einkaufseinträge) und genaue Alarme (Erinnerungen), Neustart-Meldung (Erinnerungen neu planen)'**
  String get privacy6NotifAndroid;

  /// No description provided for @privacy6NotifApple.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen und Kennzeichen am App-Symbol (Erinnerungen, neue Nachrichten und Einkaufseinträge)'**
  String get privacy6NotifApple;

  /// No description provided for @privacy6DesktopNote.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen und Meldungen zu neuen Nachrichten und Einkaufseinträgen erscheinen nur, solange die App läuft; dafür fragt die App keine Berechtigung an.'**
  String get privacy6DesktopNote;

  /// No description provided for @privacy6Lock.
  ///
  /// In de, this message translates to:
  /// **'Geräteanmeldung (App-Sperre)'**
  String get privacy6Lock;

  /// No description provided for @privacy6Tail.
  ///
  /// In de, this message translates to:
  /// **'Es werden keine Kontakte, kein Standort, keine Kamera und kein Mikrofon benötigt.'**
  String get privacy6Tail;

  /// No description provided for @privacy6BodyWeb.
  ///
  /// In de, this message translates to:
  /// **'Internet (Verbindung zum Server). Die Web-Version fragt keine Berechtigung für Benachrichtigungen, Erinnerungen oder eine Geräteanmeldung an. Es werden keine Kontakte, kein Standort, keine Kamera und kein Mikrofon benötigt.'**
  String get privacy6BodyWeb;

  /// No description provided for @privacy7Title.
  ///
  /// In de, this message translates to:
  /// **'Sicherung und Löschung'**
  String get privacy7Title;

  /// No description provided for @privacy7BackupAndroid.
  ///
  /// In de, this message translates to:
  /// **'Android-Backups sind ausgeschaltet.'**
  String get privacy7BackupAndroid;

  /// No description provided for @privacy7BackupIos.
  ///
  /// In de, this message translates to:
  /// **'Die Daten der App sind von Backups ausgenommen.'**
  String get privacy7BackupIos;

  /// No description provided for @privacy7BackupMacos.
  ///
  /// In de, this message translates to:
  /// **'Die Daten der App sind von Sicherungen (z. B. Time Machine) ausgenommen.'**
  String get privacy7BackupMacos;

  /// No description provided for @privacy7BackupOther.
  ///
  /// In de, this message translates to:
  /// **'Die App legt selbst keine Sicherung deiner Daten auf dem Gerät an.'**
  String get privacy7BackupOther;

  /// No description provided for @privacy7KeyBackup.
  ///
  /// In de, this message translates to:
  /// **'Unabhängig davon legt die App bei der Einrichtung beim Anbieter eine verschlüsselte Schlüsselsicherung (Schlüssel-Backup) an, mit deinem Notfall-Schlüssel verschlüsselt, mit der du deine Schlüssel auf weiteren oder neuen Geräten wiederherstellst.'**
  String get privacy7KeyBackup;

  /// No description provided for @privacy7Save.
  ///
  /// In de, this message translates to:
  /// **'Speicherst du einen Anhang bewusst über „Speichern“, liegt die entschlüsselte Datei außerhalb der App in dem von dir gewählten Ordner. Gespeicherte Datenübersichten verschlüsselt die App mit einem Passwort, das du beim Speichern festlegst. Kopierst du eine Datenübersicht, versucht die App, die Zwischenablage nach einer Minute zu leeren.'**
  String get privacy7Save;

  /// No description provided for @privacy7Logout.
  ///
  /// In de, this message translates to:
  /// **'Beim Abmelden (Einstellungen → Konto) entfernt die App die Familiendaten dieses Kontos vom Gerät, etwa Termine, Einkaufszettel, Aufgaben, Geburts- und Gedenktage, Avatar-Fotos und Kassenbücher, außerdem Kontakte und die Liste blockierter Mitglieder; App-Einstellungen wie Sprache und Darstellung bleiben erhalten.'**
  String get privacy7Logout;

  /// No description provided for @privacy7Wipe.
  ///
  /// In de, this message translates to:
  /// **'Mit „Alle lokalen Daten löschen“ entfernst du alle Daten, Schlüssel und Erinnerungen von diesem Gerät.'**
  String get privacy7Wipe;

  /// Abschnitt 7 im Browser: dort gibt es keine Erinnerungen (E-53, #225).
  ///
  /// In de, this message translates to:
  /// **'Mit „Alle lokalen Daten löschen“ entfernst du alle Daten und Schlüssel aus diesem Browser.'**
  String get privacy7WipeWeb;

  /// No description provided for @privacy7Rest.
  ///
  /// In de, this message translates to:
  /// **'Mit „Konto löschen“ (Einstellungen → Konto) löschst du dein Konto dauerhaft beim Anbieter und danach alle Daten auf diesem Gerät; bei Anbietern mit eigener Anmeldeseite (z. B. matrix.org) bestätigst du die Löschung auf dessen Seite. Cookies, Zwischenspeicher und lokalen Speicher der eingebetteten Seite löscht die App vor dem Laden und beim Schließen, auf iOS und macOS auch den übrigen Website-Datenspeicher (z. B. IndexedDB) und dort beim vollständigen Zurücksetzen, soweit WebKit es zulässt; beendest du die App während der Seite, kann ein Rest bis zur nächsten Seite (auf iOS und macOS auch bis zum Zurücksetzen) bleiben. Nachrichten auf Geräten anderer Mitglieder lassen sich technisch nicht zwangsweise löschen. Dein Notfall-Schlüssel ist das einzige Mittel, Nachrichten nach Verlust aller Geräte zu retten – bewahre ihn sicher auf. Kopierst du ihn, versucht die App, die Zwischenablage nach einer Minute zu leeren; bleibst du nicht in der App, kann der Schlüssel dort liegen bleiben – lösche sie dann selbst. Speicherst du ihn als Datei, liegt er unverschlüsselt an dem von dir gewählten Ort.'**
  String get privacy7Rest;

  /// No description provided for @privacy8Title.
  ///
  /// In de, this message translates to:
  /// **'Kinder'**
  String get privacy8Title;

  /// No description provided for @privacy8Body.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus kann innerhalb einer Familie auch von Kindern genutzt werden. Sorgeberechtigte sollen die Einrichtung begleiten, die Bedingungen des gewählten Anbieters beachten und mit dem Kind besprechen, wer gemeinsame Inhalte sehen kann. Soweit bei einem direkt an Kinder gerichteten Onlineangebot eine Einwilligung erforderlich ist, gelten die Voraussetzungen des Art. 8 DSGVO: In Deutschland ist dafür bei unter 16-Jährigen grundsätzlich die Einwilligung oder Zustimmung der Sorgeberechtigten erforderlich; andere Länder können andere Altersgrenzen vorsehen. Die Bestätigung durch einen Moderator der Familie ist keine automatische Prüfung von Alter, Sorgeberechtigung oder rechtlich wirksamer Einwilligung.'**
  String get privacy8Body;

  /// No description provided for @privacy9Title.
  ///
  /// In de, this message translates to:
  /// **'Deine Rechte'**
  String get privacy9Title;

  /// No description provided for @privacy9Body.
  ///
  /// In de, this message translates to:
  /// **'Soweit die gesetzlichen Voraussetzungen erfüllt sind, hast du gegenüber dem jeweils Verantwortlichen insbesondere das Recht auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, Datenübertragbarkeit, Widerspruch und Widerruf einer Einwilligung mit Wirkung für die Zukunft (Art. 15 bis 18, 20, 21 und 7 Abs. 3 DSGVO). Du kannst dich außerdem bei einer Datenschutzaufsichtsbehörde beschweren, insbesondere am Ort deines gewöhnlichen Aufenthalts, deines Arbeitsplatzes oder des vermuteten Verstoßes (Art. 77 DSGVO). Für Verarbeitungen des Herausgebers nutze den Kontakt unter „Herausgeber und Kontakt“; für Konto- und Serverdaten wende dich an deinen Anbieter. Der Herausgeber kann Daten auf fremden Servern nicht selbst löschen oder entschlüsseln. Lokale Daten verwaltest du in dieser App, dein Konto löschst du unter Einstellungen → Konto → „Konto löschen“. Weitere Serverdaten verwaltet der Betreiber deines Servers.'**
  String get privacy9Body;

  /// No description provided for @privacyPublisherTitle.
  ///
  /// In de, this message translates to:
  /// **'Herausgeber und Kontakt'**
  String get privacyPublisherTitle;

  /// No description provided for @privacyPublisherBody.
  ///
  /// In de, this message translates to:
  /// **'Herausgeber der App und Kontakt für die in seinem Verantwortungsbereich liegende Verarbeitung: Alexander Ziemer, Nahestrasse 31 - 55593 Rüdesheim, Deutschland. E-Mail für Datenschutzanfragen: data_protection@chaostribunal.de. Der Herausgeber erhält über die App keine automatischen Nutzungsberichte und keine Kopien deiner Chatnachrichten, Termine oder Dateien. Wenn du ihn selbst kontaktierst, verarbeitet er deine Kontaktdaten und die von dir übermittelten Inhalte zur Bearbeitung deiner Anfrage. Sende für eine Anfrage niemals dein Passwort, Zugriffstoken oder deinen Notfall-Schlüssel.'**
  String get privacyPublisherBody;

  /// No description provided for @privacyLegalTitle.
  ///
  /// In de, this message translates to:
  /// **'Rechtsgrundlagen und Verarbeitungsorte'**
  String get privacyLegalTitle;

  /// No description provided for @privacyLegalBody.
  ///
  /// In de, this message translates to:
  /// **'Welche Rechtsgrundlage im Einzelfall gilt, richtet sich nach dem tatsächlich Verantwortlichen und dem Nutzungsverhältnis. Für ein vereinbartes Konto- und Kommunikationsangebot erforderliche Verarbeitung kann auf Art. 6 Abs. 1 Buchst. b DSGVO beruhen; der Serveranbieter benennt die für sein Angebot geltende Grundlage. Soweit eine Verarbeitung auf deiner Einwilligung beruht, gilt Art. 6 Abs. 1 Buchst. a DSGVO; sie ist für die Zukunft widerruflich. Eine von dir veranlasste Supportanfrage verarbeitet der Herausgeber bei Vertragsbezug nach Art. 6 Abs. 1 Buchst. b DSGVO, sonst nach Art. 6 Abs. 1 Buchst. f DSGVO (berechtigtes Interesse: Beantwortung der Anfrage und Behebung gemeldeter Probleme). Für unbedingt erforderliche lokale Speicherung und Zugriffe zur Bereitstellung von dir ausdrücklich gewünschter App-Funktionen ist in Deutschland § 25 Abs. 2 Nr. 2 TDDDG maßgeblich, soweit diese Vorschrift anwendbar ist. Lokale App-Daten werden auf deinen Geräten verarbeitet. Wo Serverdaten liegen, hängt von deinem Anbieter, dessen Hosting und gegebenenfalls den Servern anderer Beteiligter ab. Die App erzwingt keinen ausschließlichen Speicherort innerhalb Deutschlands, der EU oder des Europäischen Wirtschaftsraums. Auch beim Aufruf externer Webseiten oder bei selbst gewählten Cloudexporten kann eine Verarbeitung außerhalb dieses Gebiets stattfinden. Der jeweils verantwortliche Anbieter muss über konkrete Empfänger, Länder und einschlägige Garantien informieren.'**
  String get privacyLegalBody;

  /// No description provided for @privacyFullTitle.
  ///
  /// In de, this message translates to:
  /// **'Vollständige Datenschutzerklärung'**
  String get privacyFullTitle;

  /// No description provided for @privacyFullHint.
  ///
  /// In de, this message translates to:
  /// **'Der Text in der App ist eine Zusammenfassung. Maßgeblich ist die vollständige Datenschutzerklärung auf der Website. Der Eintrag öffnet sie in deinem Browser.'**
  String get privacyFullHint;

  /// No description provided for @privacyFullOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Seite konnte nicht im Browser geöffnet werden. Adresse: {url}'**
  String privacyFullOpenFailed(String url);

  /// No description provided for @familyRequestCheckValid.
  ///
  /// In de, this message translates to:
  /// **'Gültiger Einladungslink'**
  String get familyRequestCheckValid;

  /// No description provided for @familyRequestCheckExpired.
  ///
  /// In de, this message translates to:
  /// **'Link abgelaufen – lehne die Anfrage ab und schicke einen neuen Link'**
  String get familyRequestCheckExpired;

  /// No description provided for @familyRequestCheckUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekannter oder bereits verwendeter Link'**
  String get familyRequestCheckUnknown;

  /// No description provided for @familyRequestApproveConfirm.
  ///
  /// In de, this message translates to:
  /// **'{user} in die Familie aufnehmen? Der Einladungslink wird dabei verbraucht.'**
  String familyRequestApproveConfirm(String user);

  /// No description provided for @identityVerified.
  ///
  /// In de, this message translates to:
  /// **'Verifiziert'**
  String get identityVerified;

  /// No description provided for @identityPinned.
  ///
  /// In de, this message translates to:
  /// **'Nicht persönlich geprüft'**
  String get identityPinned;

  /// No description provided for @identityUnknown.
  ///
  /// In de, this message translates to:
  /// **'Keine Schlüssel bekannt'**
  String get identityUnknown;

  /// No description provided for @identityChanged.
  ///
  /// In de, this message translates to:
  /// **'Identität geändert'**
  String get identityChanged;

  /// No description provided for @identityChangedWarning.
  ///
  /// In de, this message translates to:
  /// **'Der Sicherheitsschlüssel von {name} hat sich geändert. Die Geräte von {name} sind gesperrt, bis ihr euch persönlich per Emoji-Vergleich geprüft habt.'**
  String identityChangedWarning(String name);

  /// No description provided for @identityAccept.
  ///
  /// In de, this message translates to:
  /// **'Änderung akzeptieren'**
  String get identityAccept;

  /// No description provided for @identityAcceptConfirm.
  ///
  /// In de, this message translates to:
  /// **'Erst akzeptieren, wenn ihr euch persönlich (z. B. per Emoji-Vergleich) geprüft habt. Fortfahren?'**
  String get identityAcceptConfirm;

  /// No description provided for @invitationUnexpectedWarning.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung gehört zu keiner Beitrittsanfrage von dir. Nimm sie nur an, wenn du {inviter} kennst und die Einladung erwartet hast.'**
  String invitationUnexpectedWarning(String inviter);

  /// No description provided for @memberActionsTooltip.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für {name}'**
  String memberActionsTooltip(String name);

  /// No description provided for @familyInviteConfirm.
  ///
  /// In de, this message translates to:
  /// **'{user} einladen? Eingeladene erhalten bereits vor der Annahme die Nachrichtenschlüssel der Familie – lade nur Personen ein, die du sicher kennst.'**
  String familyInviteConfirm(String user);

  /// No description provided for @attachmentSaveWarning.
  ///
  /// In de, this message translates to:
  /// **'Die Datei wird entschlüsselt und unverschlüsselt im gewählten Ordner gespeichert. Sie bleibt dort auch nach dem Abmelden oder Löschen der App-Daten erhalten. Fortfahren?'**
  String get attachmentSaveWarning;

  /// No description provided for @tabShopping.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get tabShopping;

  /// No description provided for @settingsShareOnlineStatus.
  ///
  /// In de, this message translates to:
  /// **'Online-Status teilen'**
  String get settingsShareOnlineStatus;

  /// No description provided for @settingsShareReadReceipts.
  ///
  /// In de, this message translates to:
  /// **'Lesebestätigung senden'**
  String get settingsShareReadReceipts;

  /// No description provided for @settingsShareReadReceiptsHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt Familienmitgliedern, bis zu welcher deiner Nachrichten du gelesen hast, und dir, wer deine Nachrichten gelesen hat. Der Server und der Anbieter der Gesprächspartner sehen, wer wann gelesen hat. Ausgeschaltet sendest du nur private Lesemarker und siehst auch nicht, wer gelesen hat. Bereits gesendete Bestätigungen lassen sich nicht zurücknehmen; für schon Gelesenes wird nichts nachgesendet.'**
  String get settingsShareReadReceiptsHint;

  /// No description provided for @settingsShareOnlineStatusHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt der Familie, wann du die App nutzt. Die Meldung geht nur Ende-zu-Ende-verschlüsselt an Geräte von Familienmitgliedern. Ausgeschaltet giltst du für andere als offline.'**
  String get settingsShareOnlineStatusHint;

  /// No description provided for @presenceOnline.
  ///
  /// In de, this message translates to:
  /// **'Online'**
  String get presenceOnline;

  /// No description provided for @presenceOffline.
  ///
  /// In de, this message translates to:
  /// **'Offline'**
  String get presenceOffline;

  /// No description provided for @presenceUnknown.
  ///
  /// In de, this message translates to:
  /// **'Status unbekannt'**
  String get presenceUnknown;

  /// No description provided for @presenceLastSeen.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt online {ago}'**
  String presenceLastSeen(String ago);

  /// No description provided for @presenceSeenJustNow.
  ///
  /// In de, this message translates to:
  /// **'Eben noch online'**
  String get presenceSeenJustNow;

  /// No description provided for @presenceAgoMinutes.
  ///
  /// In de, this message translates to:
  /// **'vor {count} Min.'**
  String presenceAgoMinutes(int count);

  /// No description provided for @presenceAgoHours.
  ///
  /// In de, this message translates to:
  /// **'vor {count} Std.'**
  String presenceAgoHours(int count);

  /// No description provided for @presenceAgoDays.
  ///
  /// In de, this message translates to:
  /// **'vor {count} Tg.'**
  String presenceAgoDays(int count);

  /// No description provided for @presenceSelfHidden.
  ///
  /// In de, this message translates to:
  /// **'Dein Status wird nicht geteilt'**
  String get presenceSelfHidden;

  /// No description provided for @presenceSelf.
  ///
  /// In de, this message translates to:
  /// **'Du bist online'**
  String get presenceSelf;

  /// No description provided for @presenceOf.
  ///
  /// In de, this message translates to:
  /// **'{name}: {status}'**
  String presenceOf(String name, String status);

  /// No description provided for @chatThreads.
  ///
  /// In de, this message translates to:
  /// **'Gespräche'**
  String get chatThreads;

  /// No description provided for @chatThreadFamily.
  ///
  /// In de, this message translates to:
  /// **'Familienchat {name}'**
  String chatThreadFamily(String name);

  /// No description provided for @chatThreadContact.
  ///
  /// In de, this message translates to:
  /// **'Außerhalb der Familie: {name}'**
  String chatThreadContact(String name);

  /// No description provided for @chatContactNote.
  ///
  /// In de, this message translates to:
  /// **'Außerhalb der Familie. Termine, Listen und Online-Status werden hier nicht geteilt.'**
  String get chatContactNote;

  /// No description provided for @roomKindContact.
  ///
  /// In de, this message translates to:
  /// **'Kontakt-Chat'**
  String get roomKindContact;

  /// No description provided for @roomKindGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe'**
  String get roomKindGroup;

  /// No description provided for @chatThreadDirect.
  ///
  /// In de, this message translates to:
  /// **'Einzelchat mit {name}'**
  String chatThreadDirect(String name);

  /// No description provided for @chatUnreadCount.
  ///
  /// In de, this message translates to:
  /// **'{count} ungelesen'**
  String chatUnreadCount(int count);

  /// No description provided for @chatBackToList.
  ///
  /// In de, this message translates to:
  /// **'Zurück zu den Gesprächen'**
  String get chatBackToList;

  /// No description provided for @chatPreviewYou.
  ///
  /// In de, this message translates to:
  /// **'Du: {text}'**
  String chatPreviewYou(String text);

  /// No description provided for @chatPreviewAttachment.
  ///
  /// In de, this message translates to:
  /// **'Anhang'**
  String get chatPreviewAttachment;

  /// No description provided for @chatPreviewEvent.
  ///
  /// In de, this message translates to:
  /// **'Termin'**
  String get chatPreviewEvent;

  /// No description provided for @chatDirectNote.
  ///
  /// In de, this message translates to:
  /// **'Nur zwischen dir und {name}, Ende-zu-Ende-verschlüsselt'**
  String chatDirectNote(String name);

  /// No description provided for @chatDirectNotAvailable.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gespräch ist nicht mehr verfügbar.'**
  String get chatDirectNotAvailable;

  /// No description provided for @familyWriteMessage.
  ///
  /// In de, this message translates to:
  /// **'Nachricht schreiben'**
  String get familyWriteMessage;

  /// No description provided for @shoppingTitle.
  ///
  /// In de, this message translates to:
  /// **'Einkaufszettel'**
  String get shoppingTitle;

  /// No description provided for @shoppingNote.
  ///
  /// In de, this message translates to:
  /// **'Gemeinsam mit der Familie, Ende-zu-Ende-verschlüsselt'**
  String get shoppingNote;

  /// No description provided for @shoppingHintItem.
  ///
  /// In de, this message translates to:
  /// **'Was wird gebraucht?'**
  String get shoppingHintItem;

  /// No description provided for @shoppingHintQuantity.
  ///
  /// In de, this message translates to:
  /// **'Menge (optional)'**
  String get shoppingHintQuantity;

  /// No description provided for @shoppingHintGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe (optional)'**
  String get shoppingHintGroup;

  /// No description provided for @shoppingGroupHeader.
  ///
  /// In de, this message translates to:
  /// **'{name} ({count})'**
  String shoppingGroupHeader(String name, int count);

  /// No description provided for @shoppingNoGroup.
  ///
  /// In de, this message translates to:
  /// **'Ohne Gruppe ({count})'**
  String shoppingNoGroup(int count);

  /// No description provided for @shoppingUseGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe {name} übernehmen'**
  String shoppingUseGroup(String name);

  /// No description provided for @shoppingAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get shoppingAdd;

  /// No description provided for @shoppingEmpty.
  ///
  /// In de, this message translates to:
  /// **'Der Einkaufszettel ist leer. Füge oben etwas hinzu.'**
  String get shoppingEmpty;

  /// No description provided for @shoppingOpenHeader.
  ///
  /// In de, this message translates to:
  /// **'Zu besorgen ({count})'**
  String shoppingOpenHeader(int count);

  /// No description provided for @shoppingDoneHeader.
  ///
  /// In de, this message translates to:
  /// **'Erledigt ({count})'**
  String shoppingDoneHeader(int count);

  /// No description provided for @shoppingClearDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigte entfernen'**
  String get shoppingClearDone;

  /// No description provided for @shoppingClearConfirm.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 erledigten Eintrag für die ganze Familie entfernen?} other{{count} erledigte Einträge für die ganze Familie entfernen?}}'**
  String shoppingClearConfirm(int count);

  /// No description provided for @shoppingCleared.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag entfernt} other{{count} Einträge entfernt}}'**
  String shoppingCleared(int count);

  /// No description provided for @shoppingEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Eintrag bearbeiten'**
  String get shoppingEditTitle;

  /// No description provided for @shoppingEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get shoppingEdit;

  /// No description provided for @shoppingDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get shoppingDelete;

  /// No description provided for @shoppingMarkDone.
  ///
  /// In de, this message translates to:
  /// **'{name} als erledigt markieren'**
  String shoppingMarkDone(String name);

  /// No description provided for @shoppingMarkOpen.
  ///
  /// In de, this message translates to:
  /// **'{name} wieder auf die Liste setzen'**
  String shoppingMarkOpen(String name);

  /// No description provided for @shoppingLastBy.
  ///
  /// In de, this message translates to:
  /// **'zuletzt von {name}'**
  String shoppingLastBy(String name);

  /// No description provided for @shoppingLastByYou.
  ///
  /// In de, this message translates to:
  /// **'zuletzt von dir'**
  String get shoppingLastByYou;

  /// No description provided for @shoppingLimit.
  ///
  /// In de, this message translates to:
  /// **'Der Einkaufszettel ist voll (höchstens 300 Einträge). Entferne erledigte Einträge.'**
  String get shoppingLimit;

  /// No description provided for @shoppingInvalid.
  ///
  /// In de, this message translates to:
  /// **'Dieser Eintrag ist ungültig (leer, zu lang oder mit unzulässigen Zeichen).'**
  String get shoppingInvalid;

  /// No description provided for @todayOnlineHeader.
  ///
  /// In de, this message translates to:
  /// **'Wer ist online'**
  String get todayOnlineHeader;

  /// No description provided for @todayNobodyOnline.
  ///
  /// In de, this message translates to:
  /// **'Gerade ist sonst niemand online.'**
  String get todayNobodyOnline;

  /// No description provided for @todayShoppingOpen.
  ///
  /// In de, this message translates to:
  /// **'Einkaufszettel: {count} offen'**
  String todayShoppingOpen(int count);

  /// No description provided for @privacy10Title.
  ///
  /// In de, this message translates to:
  /// **'Online-Status, Lesebestätigung, Einzelchats, Einkaufszettel, Avatar'**
  String get privacy10Title;

  /// No description provided for @privacy10Body.
  ///
  /// In de, this message translates to:
  /// **'Der Online-Status („online“ oder „offline“ mit Zeitpunkt) wird nur als Ende-zu-Ende-verschlüsselte Gerätenachricht an Geräte beigetretener Familienmitglieder gesendet. Die App hält den empfangenen Status nur im Arbeitsspeicher und führt daraus keinen dauerhaften Verlauf; für die Zustellung kann der Server verschlüsselte Gerätenachrichten vorübergehend vorhalten. Du kannst das Teilen in den Einstellungen ausschalten; der Anbieter kann dennoch Verbindungszeitpunkte erkennen. Die Lesebestätigung („Gelesen“ unter deinen Nachrichten) ist als öffentlicher Lesemarker für den Server und den Anbieter deiner Gesprächspartner sichtbar (wer hat bis zu welcher Nachricht und wann gelesen); sie ist standardmäßig an, du kannst sie in den Einstellungen ausschalten, dann sendest du nur private Marker und siehst auch nicht, wer gelesen hat. Bereits gesendete Bestätigungen lassen sich nicht zurücknehmen. Einzelchats sind verschlüsselte Räume zwischen zwei Familienmitgliedern. Der Einkaufszettel wird wie geteilte Termine verschlüsselt im Familienraum übertragen und liegt verschlüsselt auf deinem Gerät; alle Familienmitglieder können ihn ändern. Geteilte Termine können außer dir auch Moderatoren ändern (löschen nur du); die Familie sieht dann, wer zuletzt geändert hat, laut Absender. Dein Avatar ist eine Ausnahme: Die Wahl eines der zwölf eingebauten Avatare liegt als Raumzustand im Familienraum und ist nicht Ende-zu-Ende-verschlüsselt. Ein eigenes Foto als Avatar ist dagegen Ende-zu-Ende-verschlüsselt: Alle Familienmitglieder sehen es, der Server nur Größe und Zeitpunkt. Moderatoren können es aus der Anzeige nehmen. Beim Ändern oder Entfernen werden frühere Kopien nur nach bestem Bemühen beim Server geschwärzt; wer das Foto schon erhalten hat, behält es, auch ausgetretene Mitglieder. Bei Kindern sollten Sorgeberechtigte einwilligen. Der Server und alle Familienmitglieder sehen, welches Symbol du gewählt hast; die Wahl bleibt im Raum stehen, auch wenn du entfernt wirst oder dein Konto gelöscht wird. Der Server sieht sonst nur die Metadaten, die er immer sieht (siehe „Was sieht der Server?“).'**
  String get privacy10Body;

  /// No description provided for @onbFamilyFound.
  ///
  /// In de, this message translates to:
  /// **'Familie „{name}“ gefunden – du bist bereits Mitglied. Die Einrichtung wird abgeschlossen.'**
  String onbFamilyFound(String name);

  /// No description provided for @settingsAccent.
  ///
  /// In de, this message translates to:
  /// **'Akzentfarbe'**
  String get settingsAccent;

  /// No description provided for @settingsAccentHint.
  ///
  /// In de, this message translates to:
  /// **'Neonfarbe für Schaltflächen, Auswahl und Hervorhebungen. Gilt im hellen und im dunklen Design.'**
  String get settingsAccentHint;

  /// No description provided for @accentTeal.
  ///
  /// In de, this message translates to:
  /// **'Türkis'**
  String get accentTeal;

  /// No description provided for @accentMagenta.
  ///
  /// In de, this message translates to:
  /// **'Magenta'**
  String get accentMagenta;

  /// No description provided for @accentViolet.
  ///
  /// In de, this message translates to:
  /// **'Violett'**
  String get accentViolet;

  /// No description provided for @accentSky.
  ///
  /// In de, this message translates to:
  /// **'Himmelblau'**
  String get accentSky;

  /// No description provided for @accentLime.
  ///
  /// In de, this message translates to:
  /// **'Limette'**
  String get accentLime;

  /// No description provided for @accentOrange.
  ///
  /// In de, this message translates to:
  /// **'Orange'**
  String get accentOrange;

  /// No description provided for @accentRose.
  ///
  /// In de, this message translates to:
  /// **'Rosé'**
  String get accentRose;

  /// No description provided for @accentGreen.
  ///
  /// In de, this message translates to:
  /// **'Grün'**
  String get accentGreen;

  /// No description provided for @menuOpen.
  ///
  /// In de, this message translates to:
  /// **'Menü öffnen'**
  String get menuOpen;

  /// No description provided for @menuVersion.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String menuVersion(String version);

  /// No description provided for @menuTitle.
  ///
  /// In de, this message translates to:
  /// **'Menü'**
  String get menuTitle;

  /// No description provided for @chatReport.
  ///
  /// In de, this message translates to:
  /// **'Nachricht melden'**
  String get chatReport;

  /// No description provided for @chatBlockSender.
  ///
  /// In de, this message translates to:
  /// **'{name} blockieren'**
  String chatBlockSender(String name);

  /// No description provided for @reportTitle.
  ///
  /// In de, this message translates to:
  /// **'Nachricht melden'**
  String get reportTitle;

  /// No description provided for @reportIntro.
  ///
  /// In de, this message translates to:
  /// **'Die Meldung geht an den Betreiber deines Servers ({server}). Er kann den verschlüsselten Inhalt nicht lesen. Übertragen werden die Kennung der Nachricht und die des Raums, der gewählte Grund und dein optionaler Text; die Meldung ist deinem Konto zuordenbar. Dein Text ist für den Betreiber lesbar.'**
  String reportIntro(String server);

  /// No description provided for @reportCategorySpam.
  ///
  /// In de, this message translates to:
  /// **'Spam oder Werbung'**
  String get reportCategorySpam;

  /// No description provided for @reportCategoryHarassment.
  ///
  /// In de, this message translates to:
  /// **'Belästigung oder Beleidigung'**
  String get reportCategoryHarassment;

  /// No description provided for @reportCategoryInappropriate.
  ///
  /// In de, this message translates to:
  /// **'Unangemessener Inhalt'**
  String get reportCategoryInappropriate;

  /// No description provided for @reportCategoryOther.
  ///
  /// In de, this message translates to:
  /// **'Anderer Grund'**
  String get reportCategoryOther;

  /// No description provided for @reportDetailsHint.
  ///
  /// In de, this message translates to:
  /// **'Optional: Was ist passiert?'**
  String get reportDetailsHint;

  /// No description provided for @reportSend.
  ///
  /// In de, this message translates to:
  /// **'Melden'**
  String get reportSend;

  /// No description provided for @reportDone.
  ///
  /// In de, this message translates to:
  /// **'Meldung gesendet.'**
  String get reportDone;

  /// No description provided for @reportBlockOffer.
  ///
  /// In de, this message translates to:
  /// **'Absender blockieren'**
  String get reportBlockOffer;

  /// No description provided for @blockConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} blockieren?'**
  String blockConfirmTitle(String name);

  /// No description provided for @blockConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten und der Einzelchat von {name} werden auf diesem Gerät ausgeblendet. {name} erfährt davon nichts und bleibt Mitglied der Familie. Du kannst die Blockierung jederzeit in den Einstellungen aufheben.'**
  String blockConfirmBody(String name);

  /// No description provided for @blockConfirmAction.
  ///
  /// In de, this message translates to:
  /// **'Blockieren'**
  String get blockConfirmAction;

  /// No description provided for @blockDone.
  ///
  /// In de, this message translates to:
  /// **'{name} ist blockiert.'**
  String blockDone(String name);

  /// No description provided for @unblockAction.
  ///
  /// In de, this message translates to:
  /// **'Blockierung aufheben'**
  String get unblockAction;

  /// No description provided for @unblockDone.
  ///
  /// In de, this message translates to:
  /// **'Blockierung von {name} aufgehoben.'**
  String unblockDone(String name);

  /// No description provided for @memberBlockedBadge.
  ///
  /// In de, this message translates to:
  /// **'Blockiert'**
  String get memberBlockedBadge;

  /// No description provided for @settingsBlockedUsers.
  ///
  /// In de, this message translates to:
  /// **'Blockierte Mitglieder'**
  String get settingsBlockedUsers;

  /// No description provided for @settingsBlockedUsersHint.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten blockierter Mitglieder werden ausgeblendet.'**
  String get settingsBlockedUsersHint;

  /// No description provided for @blockedUsersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du hast niemanden blockiert.'**
  String get blockedUsersEmpty;

  /// No description provided for @privacy11Title.
  ///
  /// In de, this message translates to:
  /// **'Melden und Blockieren'**
  String get privacy11Title;

  /// No description provided for @privacy11Body.
  ///
  /// In de, this message translates to:
  /// **'Blockierte Mitglieder merkt sich die App nur auf diesem Gerät (verschlüsselte Datenbank); sie werden nicht übertragen. Meldest du eine Nachricht, erhält der Betreiber deines Servers die Kennung der Nachricht und die des Raums, den gewählten Grund und deinen optionalen Text; die Meldung ist deinem Konto zuordenbar. Die App übermittelt dabei keine entschlüsselte Kopie der Nachricht; den verschlüsselten Inhalt kann der Betreiber nicht lesen.'**
  String get privacy11Body;

  /// No description provided for @privacyContactsTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontakte und Gruppen'**
  String get privacyContactsTitle;

  /// No description provided for @privacyContactsBody.
  ///
  /// In de, this message translates to:
  /// **'Kontakte und Gruppen sind optional und standardmäßig aus. Schaltest du sie ein, speichert die App eine Kontaktliste: je Kontakt die Benutzer-ID, ein Feld für einen Spitznamen, den Zustand (angefragt, bestätigt, blockiert) und, soweit bekannt, die Raumkennung des gemeinsamen Chats, je Gruppe deren Raumkennung, dazu ob Kontakte eingeschaltet sind, und zu jedem Eintrag den Zeitpunkt der letzten Änderung. Die Liste liegt verschlüsselt im privaten Raum deines Kontos und in der Datenbank auf deinen Geräten; im privaten Raum ist jede übertragene Änderung ein neues Ereignis, frühere Fassungen und Vermerke über entfernte Kontakte und verlassene Gruppen bleiben in dessen Verlauf. Anzeigenamen deiner Kontakte und der Mitglieder deiner Gruppen stammen aus deren Profil, stehen nicht in dieser Liste und liegen mit den Chats verschlüsselt in der Datenbank auf deinen Geräten, auch die von Personen, deren Anfrage oder Einladung noch nicht angenommen ist. Welchen Sicherheitsschlüssel deine Kontakte und Gruppenmitglieder verwenden, vermerkt die App, um Änderungen zu erkennen, verschlüsselt auf dem jeweiligen Gerät, höchstens bis zum Abmelden. Für Familienmitglieder kann der Vermerk zusätzlich in den Kontodaten deines Kontos beim Anbieter liegen, nicht Ende-zu-Ende-verschlüsselt; dort bleibt er auch, wenn sie später keine Familienmitglieder mehr sind, auch nach einem Familienwechsel. Aus früheren App-Versionen können dort auch Vermerke über Personen stehen, die damals in die Familie eingeladen waren oder eine Beitrittsanfrage gestellt hatten; auch sie bleiben dort. Für alle anderen liegt er nur auf dem Gerät. Der Inhalt von Nachrichten ist Ende-zu-Ende-verschlüsselt. Dein Server und die Server deiner Kontakte sehen aber, wer mit wem wann und in welchem Raum schreibt; Gruppennamen und Anzeigenamen sind für sie im Klartext sichtbar. In einer Gruppe sieht jedes Mitglied Anzeigenamen und Benutzer-ID aller anderen; neue Mitglieder können Nachrichten von vor ihrer Einladung nicht lesen. Termine, Listen und Online-Status werden nie an Kontakte gesendet und nie in Gruppen geteilt. In Chats mit Kontakten und in Gruppen sendet die App nie öffentliche Lesebestätigungen, an kein Mitglied, unabhängig von „Lesebestätigung senden“. „Prüfen“ fragt deinen Server und den Server der gesuchten Person, höchstens 20 Mal je Stunde. Die App liest dein Adressbuch nicht und prüft kein Alter; Moderatoren können Kontakte außerhalb der Familie für ein Mitglied sperren, und nur diese App setzt das durch.'**
  String get privacyContactsBody;

  /// No description provided for @privacy11BodyContacts.
  ///
  /// In de, this message translates to:
  /// **'Blockierte Konten merkt sich die App auf diesem Gerät (verschlüsselte Datenbank). Mit eingeschalteten Kontakten wird eine Blockierung im Bereich Kontakte (Kontakte, Anfragen, Gruppen) zusätzlich verschlüsselt im privaten Raum deines Kontos vermerkt, damit sie auf allen deinen Geräten gilt, aber nur, wenn die Person beim Blockieren nicht im Familienraum steht. Blockierst du Personen im Familienraum (Familienmitglieder, in die Familie Eingeladene und Personen mit Beitrittsanfrage) oder blockierst du jemanden im Familienchat oder in Einzelchats der Familie, gilt die Blockierung nur auf dem Gerät, auf dem du sie setzt. Meldest du eine Nachricht, erhält der Betreiber deines Servers die Kennung der Nachricht und die des Raums, den gewählten Grund und deinen optionalen Text; die Meldung ist deinem Konto zuordenbar. Die App übermittelt dabei keine entschlüsselte Kopie der Nachricht; den verschlüsselten Inhalt kann der Betreiber nicht lesen.'**
  String get privacy11BodyContacts;

  /// No description provided for @familyInviteMail.
  ///
  /// In de, this message translates to:
  /// **'Per E-Mail senden'**
  String get familyInviteMail;

  /// No description provided for @inviteMailSubject.
  ///
  /// In de, this message translates to:
  /// **'Einladung zu FamilyNexus'**
  String get inviteMailSubject;

  /// No description provided for @inviteMailBody.
  ///
  /// In de, this message translates to:
  /// **'Hallo,\n\nich lade dich in unsere Familie bei FamilyNexus ein – Familienkalender und Chat, privat und verschlüsselt.\n\nSo geht’s (ca. 2 Minuten):\n1. Installiere die App FamilyNexus.\n2. Tippe auf diesen Link – oder öffne die App, wähle „Ich wurde eingeladen“ und füge den Link ein:\n\n{link}\n\n3. Lege dein Konto an.\n4. Ein Moderator muss deine Anfrage bestätigen, bevor du aufgenommen wirst. Sag mir bitte kurz Bescheid, sobald du sie gestellt hast, denn Moderatoren werden nicht benachrichtigt.\n\nDer Link ist {validity} gültig. Auch die Bestätigung muss in diese Zeit fallen.'**
  String inviteMailBody(String link, String validity);

  /// No description provided for @familyInviteMailFailed.
  ///
  /// In de, this message translates to:
  /// **'Kein Mailprogramm gefunden. Der Link wurde stattdessen kopiert.'**
  String get familyInviteMailFailed;

  /// No description provided for @onbInvitedTitle.
  ///
  /// In de, this message translates to:
  /// **'Du wurdest eingeladen'**
  String get onbInvitedTitle;

  /// No description provided for @onbInvitedJoin.
  ///
  /// In de, this message translates to:
  /// **'„{family}“ beitreten'**
  String onbInvitedJoin(String family);

  /// No description provided for @onbInvitedOther.
  ///
  /// In de, this message translates to:
  /// **'Stattdessen eine neue Familie gründen oder einer anderen beitreten'**
  String get onbInvitedOther;

  /// No description provided for @tasksTitle.
  ///
  /// In de, this message translates to:
  /// **'Aufgaben'**
  String get tasksTitle;

  /// No description provided for @tasksNote.
  ///
  /// In de, this message translates to:
  /// **'Nur Moderatoren legen Listen an. Abhaken kann nur die zugewiesene Person.'**
  String get tasksNote;

  /// No description provided for @tasksEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Aufgabenlisten.'**
  String get tasksEmpty;

  /// No description provided for @tasksSectionMine.
  ///
  /// In de, this message translates to:
  /// **'Mir zugewiesen'**
  String get tasksSectionMine;

  /// No description provided for @tasksSectionOthers.
  ///
  /// In de, this message translates to:
  /// **'Weitere Listen'**
  String get tasksSectionOthers;

  /// No description provided for @tasksNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Aufgabenliste'**
  String get tasksNew;

  /// No description provided for @tasksEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Aufgabenliste bearbeiten'**
  String get tasksEditTitle;

  /// No description provided for @tasksFieldTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get tasksFieldTitle;

  /// No description provided for @tasksFieldAssignee.
  ///
  /// In de, this message translates to:
  /// **'Zugewiesen an'**
  String get tasksFieldAssignee;

  /// No description provided for @tasksFieldInterval.
  ///
  /// In de, this message translates to:
  /// **'Wiederholung'**
  String get tasksFieldInterval;

  /// No description provided for @tasksFieldItems.
  ///
  /// In de, this message translates to:
  /// **'Punkte (einer pro Zeile)'**
  String get tasksFieldItems;

  /// No description provided for @tasksIntervalDaily.
  ///
  /// In de, this message translates to:
  /// **'Täglich'**
  String get tasksIntervalDaily;

  /// No description provided for @tasksIntervalWeekly.
  ///
  /// In de, this message translates to:
  /// **'Wöchentlich'**
  String get tasksIntervalWeekly;

  /// No description provided for @tasksIntervalMonthly.
  ///
  /// In de, this message translates to:
  /// **'Monatlich'**
  String get tasksIntervalMonthly;

  /// No description provided for @tasksResetDaily.
  ///
  /// In de, this message translates to:
  /// **'Startet jeden Tag um Mitternacht neu'**
  String get tasksResetDaily;

  /// No description provided for @tasksAssignedTo.
  ///
  /// In de, this message translates to:
  /// **'Zugewiesen an {name}'**
  String tasksAssignedTo(String name);

  /// No description provided for @tasksAssignedToYou.
  ///
  /// In de, this message translates to:
  /// **'Zugewiesen an dich'**
  String get tasksAssignedToYou;

  /// No description provided for @tasksProgress.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total} erledigt'**
  String tasksProgress(int done, int total);

  /// No description provided for @tasksDelete.
  ///
  /// In de, this message translates to:
  /// **'Liste löschen'**
  String get tasksDelete;

  /// No description provided for @tasksDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Liste „{title}“ löschen?'**
  String tasksDeleteConfirm(String title);

  /// No description provided for @tasksMarkDone.
  ///
  /// In de, this message translates to:
  /// **'{item} als erledigt markieren'**
  String tasksMarkDone(String item);

  /// No description provided for @tasksMarkUndone.
  ///
  /// In de, this message translates to:
  /// **'Erledigung von {item} zurücknehmen'**
  String tasksMarkUndone(String item);

  /// No description provided for @tasksCommentTitle.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get tasksCommentTitle;

  /// No description provided for @tasksCommentHint.
  ///
  /// In de, this message translates to:
  /// **'Kommentar (optional)'**
  String get tasksCommentHint;

  /// No description provided for @tasksConfirmDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get tasksConfirmDone;

  /// No description provided for @tasksDoneOn.
  ///
  /// In de, this message translates to:
  /// **'Erledigt am {date} um {time}'**
  String tasksDoneOn(String date, String time);

  /// No description provided for @tasksHistory.
  ///
  /// In de, this message translates to:
  /// **'Verlauf'**
  String get tasksHistory;

  /// No description provided for @tasksHistoryEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einträge.'**
  String get tasksHistoryEmpty;

  /// No description provided for @tasksHistoryDone.
  ///
  /// In de, this message translates to:
  /// **'{item} erledigt'**
  String tasksHistoryDone(String item);

  /// No description provided for @tasksHistoryUndone.
  ///
  /// In de, this message translates to:
  /// **'{item} zurückgenommen'**
  String tasksHistoryUndone(String item);

  /// No description provided for @tasksHistoryLine.
  ///
  /// In de, this message translates to:
  /// **'{name} · {date}, {time}'**
  String tasksHistoryLine(String name, String date, String time);

  /// No description provided for @tasksInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte Titel, Person und mindestens einen Punkt angeben.'**
  String get tasksInvalid;

  /// No description provided for @tasksLimit.
  ///
  /// In de, this message translates to:
  /// **'Grenze erreicht: zu viele Aufgabenlisten, Punkte oder Einträge.'**
  String get tasksLimit;

  /// No description provided for @todayTasksOpen.
  ///
  /// In de, this message translates to:
  /// **'Aufgaben für dich: {count} offen'**
  String todayTasksOpen(int count);

  /// No description provided for @privacy12Title.
  ///
  /// In de, this message translates to:
  /// **'Aufgabenlisten'**
  String get privacy12Title;

  /// No description provided for @privacy12Body.
  ///
  /// In de, this message translates to:
  /// **'Aufgabenlisten und ihr Verlauf (wer wann welchen Punkt erledigt hat, inkl. optionalem Kommentar) werden wie geteilte Termine Ende-zu-Ende-verschlüsselt im Familienraum übertragen und liegen verschlüsselt auf deinem Gerät. Alle Familienmitglieder können sie lesen. Ebenso werden Geburts- und Gedenktage (Name der Person und Datum, auch von Dritten und Verstorbenen) sowie Kalender-Themen (Name und Farbe) Ende-zu-Ende-verschlüsselt im Familienraum übertragen. Ferien und Urlaub (Name und Zeitraum; beim Urlaub das Mitglied) werden ebenfalls Ende-zu-Ende-verschlüsselt im Familienraum übertragen und sind für alle Familienmitglieder sichtbar. Moderatoren können den Urlaub anderer ausblenden: Er wird dann im Kalender nicht mehr angezeigt, Name und Zeitraum bleiben aber auf den Geräten und im Raumverlauf gespeichert. Geräte, die den Verlauf erst lesen, nachdem der ausblendende Moderator die Familie verlassen oder seine Rolle verloren hat, können ihn wieder zeigen. Der Server sieht nur die Metadaten, die er immer sieht (siehe „Was sieht der Server?“), dazu die Wahl deines Avatars (Raumzustand, nicht Ende-zu-Ende-verschlüsselt). Ein Avatar-Foto sieht er nicht, nur Größe und Zeitpunkt der verschlüsselten Ereignisse. Kassenbücher: Einträge (Datum, Geschäft, Betrag, Währung, Notiz) und Fotos von Bons liegen Ende-zu-Ende-verschlüsselt in einem eigenen Raum je Buch und verschlüsselt auf deinem Gerät. Nur Moderatoren der Familie nutzen sie; alle Mitglieder eines Buchs sehen alle Einträge und Bons. Wer später eingeladen wird, sieht auch den bisherigen Verlauf, auch frühere Fassungen von Einträgen. Bons werden vor dem Senden verkleinert, Kameradaten und Ortsangaben (EXIF) entfernt; sie können trotzdem Karten- oder Personendaten zeigen. Löschen oder Ändern eines Eintrags erzeugt ein neues Ereignis: Frühere Fassungen bleiben verschlüsselt im Verlauf, bei den Mitgliedern und beim Server; nur die eigene Bon-Datei wird nach bestem Bemühen geschwärzt, wer sie schon erhalten hat, behält sie. Wer entfernt wird oder ein Buch verlässt, behält, was er schon erhalten hat. Der Ersteller kann ein Buch nicht von Hand verlassen; wechselt er die Familie, verlässt sein Gerät das Buch automatisch, danach kann niemand mehr einladen oder entfernen. Tritt jemand aus der Familie aus, kann er im Buch bleiben und neue Einträge sehen, bis der Abgleich auf dem Gerät des Erstellers (online, selbst in der Familie) ihn entfernt; das gilt auch, wenn er nicht mehr Moderator ist.'**
  String get privacy12Body;

  /// No description provided for @webUnlockTitleCreate.
  ///
  /// In de, this message translates to:
  /// **'Browser-Tresor einrichten'**
  String get webUnlockTitleCreate;

  /// No description provided for @webUnlockBodyCreate.
  ///
  /// In de, this message translates to:
  /// **'Dieser Browser speichert deine Daten verschlüsselt. Wähle dafür ein Passwort. Es wird nirgends gespeichert und kann nicht wiederhergestellt werden; wer es vergisst, kann nur alle lokalen Daten löschen und sich neu anmelden.'**
  String get webUnlockBodyCreate;

  /// No description provided for @webUnlockTitle.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus entsperren'**
  String get webUnlockTitle;

  /// No description provided for @webUnlockBody.
  ///
  /// In de, this message translates to:
  /// **'Gib das Passwort für diesen Browser ein.'**
  String get webUnlockBody;

  /// No description provided for @webPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get webPassword;

  /// No description provided for @webPasswordRepeat.
  ///
  /// In de, this message translates to:
  /// **'Passwort wiederholen'**
  String get webPasswordRepeat;

  /// No description provided for @webPasswordTooShort.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 10 Zeichen.'**
  String get webPasswordTooShort;

  /// No description provided for @webPasswordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein.'**
  String get webPasswordMismatch;

  /// No description provided for @webPasswordWrong.
  ///
  /// In de, this message translates to:
  /// **'Falsches Passwort.'**
  String get webPasswordWrong;

  /// No description provided for @webVaultFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Tresor konnte nicht geöffnet werden. Mögliche Gründe: Die Seite wird nicht über eine sichere Verbindung (https) geladen, oder der Speicher des Browsers ist voll oder gesperrt.'**
  String get webVaultFailed;

  /// No description provided for @webWipeFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Daten konnten nicht gelöscht werden. Prüfe, ob der Speicher des Browsers gesperrt ist, und versuche es erneut.'**
  String get webWipeFailed;

  /// No description provided for @webUnlockAction.
  ///
  /// In de, this message translates to:
  /// **'Entsperren'**
  String get webUnlockAction;

  /// No description provided for @webCreateAction.
  ///
  /// In de, this message translates to:
  /// **'Tresor anlegen'**
  String get webCreateAction;

  /// No description provided for @webUnlockBusy.
  ///
  /// In de, this message translates to:
  /// **'Wird entsperrt …'**
  String get webUnlockBusy;

  /// Beschriftung des Hauptknopfs im Browser, während „Alle lokalen Daten löschen“ läuft (#227).
  ///
  /// In de, this message translates to:
  /// **'Wird gelöscht …'**
  String get webWipeBusy;

  /// No description provided for @webForgotPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort vergessen? Alle lokalen Daten löschen'**
  String get webForgotPassword;

  /// No description provided for @webTabBusyTitle.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus ist schon geöffnet'**
  String get webTabBusyTitle;

  /// No description provided for @webTabBusyBody.
  ///
  /// In de, this message translates to:
  /// **'Die App läuft bereits in einem anderen Tab oder Fenster dieses Browsers. Zwei Tabs gleichzeitig würden die lokalen Daten beschädigen. Schließe den anderen Tab und versuche es erneut.'**
  String get webTabBusyBody;

  /// No description provided for @webEmbeddedTitle.
  ///
  /// In de, this message translates to:
  /// **'In fremder Seite geöffnet'**
  String get webEmbeddedTitle;

  /// No description provided for @webEmbeddedBody.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus lässt sich aus Sicherheitsgründen nicht eingebettet in einer anderen Website verwenden. Öffne die App direkt in einem eigenen Tab.'**
  String get webEmbeddedBody;

  /// No description provided for @privacy13Title.
  ///
  /// In de, this message translates to:
  /// **'Browser-Version'**
  String get privacy13Title;

  /// No description provided for @privacy13Body.
  ///
  /// In de, this message translates to:
  /// **'In der Web-Version liegen deine Daten verschlüsselt im Speicher dieses Browsers (IndexedDB, SQLite3MultipleCiphers). Der Schlüssel dafür ist mit deinem Browser-Passwort geschützt, das nirgends gespeichert wird. Es gibt keinen Bildschirmschutz, keine Erinnerungen und keine Benachrichtigungen, auch nicht bei geöffneter Seite. Auf einem fremden oder gemeinsam genutzten Rechner solltest du die Web-Version nicht verwenden. Die Seite lädt nichts von Drittanbietern nach.'**
  String get privacy13Body;

  /// No description provided for @startCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Neue Familie gründen'**
  String get startCreateTitle;

  /// No description provided for @startCreateBody.
  ///
  /// In de, this message translates to:
  /// **'Du richtest alles ein und lädst deine Familie danach ein.'**
  String get startCreateBody;

  /// No description provided for @startInvitedTitle.
  ///
  /// In de, this message translates to:
  /// **'Ich wurde eingeladen'**
  String get startInvitedTitle;

  /// No description provided for @startInvitedBody.
  ///
  /// In de, this message translates to:
  /// **'Du hast einen Link oder QR-Code bekommen.'**
  String get startInvitedBody;

  /// No description provided for @startLoginTitle.
  ///
  /// In de, this message translates to:
  /// **'Ich habe schon ein Konto'**
  String get startLoginTitle;

  /// No description provided for @startLoginBody.
  ///
  /// In de, this message translates to:
  /// **'Du nutzt FamilyNexus schon, z. B. auf einem anderen Gerät.'**
  String get startLoginBody;

  /// No description provided for @startHaveAccount.
  ///
  /// In de, this message translates to:
  /// **'Ich habe schon ein Konto'**
  String get startHaveAccount;

  /// No description provided for @regTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get regTitle;

  /// No description provided for @regNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Wie heißt du?'**
  String get regNameLabel;

  /// No description provided for @regNameHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Anna Müller'**
  String get regNameHint;

  /// No description provided for @regUsernameLabel.
  ///
  /// In de, this message translates to:
  /// **'Dein Benutzername'**
  String get regUsernameLabel;

  /// No description provided for @regUsernameHint.
  ///
  /// In de, this message translates to:
  /// **'Damit meldest du dich an. 3 bis 32 Zeichen: Kleinbuchstaben, Ziffern, Punkt, Unterstrich oder Bindestrich.'**
  String get regUsernameHint;

  /// No description provided for @regUsernameFree.
  ///
  /// In de, this message translates to:
  /// **'Der Benutzername ist frei.'**
  String get regUsernameFree;

  /// No description provided for @regUsernameTaken.
  ///
  /// In de, this message translates to:
  /// **'Dieser Benutzername ist schon vergeben.'**
  String get regUsernameTaken;

  /// No description provided for @regUsernameTakenSuggest.
  ///
  /// In de, this message translates to:
  /// **'Schon vergeben – wie wäre es mit „{suggestion}“?'**
  String regUsernameTakenSuggest(String suggestion);

  /// No description provided for @regUseSuggestion.
  ///
  /// In de, this message translates to:
  /// **'„{suggestion}“ verwenden'**
  String regUseSuggestion(String suggestion);

  /// No description provided for @regUsernameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte 3 bis 32 Zeichen: Kleinbuchstaben, Ziffern, Punkt, Unterstrich oder Bindestrich.'**
  String get regUsernameInvalid;

  /// No description provided for @regPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 8 Zeichen. Mit Benutzername und Passwort meldest du dich später auch auf einem neuen Gerät an.'**
  String get regPasswordHint;

  /// No description provided for @passwordShow.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get passwordShow;

  /// No description provided for @passwordHide.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get passwordHide;

  /// No description provided for @accountPasswordRepeat.
  ///
  /// In de, this message translates to:
  /// **'Passwort wiederholen'**
  String get accountPasswordRepeat;

  /// No description provided for @regPasswordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein.'**
  String get regPasswordMismatch;

  /// No description provided for @regPasswordTooShort.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort braucht mindestens 8 Zeichen.'**
  String get regPasswordTooShort;

  /// No description provided for @regNameMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib deinen Namen ein.'**
  String get regNameMissing;

  /// No description provided for @regProviderNotReady.
  ///
  /// In de, this message translates to:
  /// **'Der Anbieter ist noch nicht bereit. Warte einen Moment oder prüfe die Adresse.'**
  String get regProviderNotReady;

  /// No description provided for @passwordChangeTitle.
  ///
  /// In de, this message translates to:
  /// **'Passwort ändern'**
  String get passwordChangeTitle;

  /// No description provided for @passwordChangeCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktuelles Passwort'**
  String get passwordChangeCurrent;

  /// No description provided for @passwordChangeNew.
  ///
  /// In de, this message translates to:
  /// **'Neues Passwort'**
  String get passwordChangeNew;

  /// No description provided for @passwordChangeHint.
  ///
  /// In de, this message translates to:
  /// **'Das neue Passwort gilt für neue Anmeldungen, dein Notfall-Schlüssel bleibt gleich. In der Web-Version bleibt das Passwort für diesen Browser unverändert.'**
  String get passwordChangeHint;

  /// No description provided for @passwordChanging.
  ///
  /// In de, this message translates to:
  /// **'Ändere Passwort …'**
  String get passwordChanging;

  /// No description provided for @passwordChangeLogoutOthers.
  ///
  /// In de, this message translates to:
  /// **'Andere Geräte abmelden'**
  String get passwordChangeLogoutOthers;

  /// No description provided for @passwordChangeLogoutOthersHint.
  ///
  /// In de, this message translates to:
  /// **'Melde alle anderen Geräte ab, wenn jemand dein Passwort kennen könnte. Diese Geräte musst du neu anmelden und mit diesem Gerät oder dem Notfall-Schlüssel freischalten; dort noch nicht gesendete Änderungen gehen verloren.'**
  String get passwordChangeLogoutOthersHint;

  /// No description provided for @passwordChangeConfirm.
  ///
  /// In de, this message translates to:
  /// **'Passwort ändern'**
  String get passwordChangeConfirm;

  /// No description provided for @passwordChangeCurrentMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib dein aktuelles Passwort ein.'**
  String get passwordChangeCurrentMissing;

  /// No description provided for @passwordChangeTooLong.
  ///
  /// In de, this message translates to:
  /// **'Das neue Passwort darf höchstens 512 Zeichen haben.'**
  String get passwordChangeTooLong;

  /// No description provided for @passwordChangeSame.
  ///
  /// In de, this message translates to:
  /// **'Das neue Passwort muss sich vom aktuellen unterscheiden.'**
  String get passwordChangeSame;

  /// No description provided for @passwordChangeWrongCurrent.
  ///
  /// In de, this message translates to:
  /// **'Das aktuelle Passwort stimmt nicht.'**
  String get passwordChangeWrongCurrent;

  /// No description provided for @passwordChangeUncertain.
  ///
  /// In de, this message translates to:
  /// **'Keine Antwort vom Server. Wiederhole den Versuch. Meldet die App dann, das aktuelle Passwort stimme nicht, gilt dein neues Passwort bereits.'**
  String get passwordChangeUncertain;

  /// No description provided for @passwordChangeUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Dein Anbieter erlaubt keine Änderung des Passworts in der App.'**
  String get passwordChangeUnavailable;

  /// No description provided for @passwordChangeBrowserBody.
  ///
  /// In de, this message translates to:
  /// **'Dein Passwort liegt bei deinem Anbieter. Du änderst es auf seiner Kontoseite.'**
  String get passwordChangeBrowserBody;

  /// No description provided for @passwordChangeBrowserOpen.
  ///
  /// In de, this message translates to:
  /// **'Kontoseite öffnen'**
  String get passwordChangeBrowserOpen;

  /// No description provided for @passwordChanged.
  ///
  /// In de, this message translates to:
  /// **'Passwort geändert.'**
  String get passwordChanged;

  /// No description provided for @regCreate.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get regCreate;

  /// No description provided for @regCreating.
  ///
  /// In de, this message translates to:
  /// **'Erstelle Konto …'**
  String get regCreating;

  /// No description provided for @regExtraTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch ein kurzer Schritt'**
  String get regExtraTitle;

  /// No description provided for @regTermsBody.
  ///
  /// In de, this message translates to:
  /// **'Der Anbieter möchte, dass du seinen Bedingungen zustimmst.'**
  String get regTermsBody;

  /// No description provided for @regTermsAgree.
  ///
  /// In de, this message translates to:
  /// **'Ich habe die Bedingungen gelesen und stimme zu.'**
  String get regTermsAgree;

  /// No description provided for @regEmailBody.
  ///
  /// In de, this message translates to:
  /// **'Gib deine E-Mail-Adresse ein. Der Anbieter schickt dir einen Bestätigungslink. Die Adresse geht nur an den Anbieter, nicht an uns.'**
  String get regEmailBody;

  /// No description provided for @regEmailLabel.
  ///
  /// In de, this message translates to:
  /// **'E-Mail-Adresse'**
  String get regEmailLabel;

  /// No description provided for @regEmailInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige E-Mail-Adresse eingeben.'**
  String get regEmailInvalid;

  /// No description provided for @regEmailSend.
  ///
  /// In de, this message translates to:
  /// **'Bestätigung senden'**
  String get regEmailSend;

  /// No description provided for @regEmailSent.
  ///
  /// In de, this message translates to:
  /// **'Der Anbieter hat eine E-Mail an {email} geschickt. Öffne sie und tippe auf den Link. Komm danach hierher zurück.'**
  String regEmailSent(String email);

  /// No description provided for @regEmailConfirmed.
  ///
  /// In de, this message translates to:
  /// **'Ich habe bestätigt'**
  String get regEmailConfirmed;

  /// No description provided for @regEmailResend.
  ///
  /// In de, this message translates to:
  /// **'E-Mail erneut senden'**
  String get regEmailResend;

  /// No description provided for @regEmailNotYet.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht bestätigt. Bitte öffne den Link in der E-Mail (auch im Spam-Ordner nachsehen).'**
  String get regEmailNotYet;

  /// No description provided for @regTokenBody.
  ///
  /// In de, this message translates to:
  /// **'Dieser Anbieter gibt Konten nur mit einem Zugangscode frei. Du bekommst ihn vom Anbieter (nicht der Einladungslink der Familie).'**
  String get regTokenBody;

  /// No description provided for @regTokenLabel.
  ///
  /// In de, this message translates to:
  /// **'Zugangscode des Anbieters'**
  String get regTokenLabel;

  /// No description provided for @regTokenWrong.
  ///
  /// In de, this message translates to:
  /// **'Der Code passt nicht. Bitte prüfe ihn.'**
  String get regTokenWrong;

  /// No description provided for @regCaptchaBody.
  ///
  /// In de, this message translates to:
  /// **'Bitte bestätige auf der Seite des Anbieters kurz, dass du kein Roboter bist. Schließe die Seite danach (in der App über „Fertig“, im Browser einfach das Fenster); es geht hier automatisch weiter.'**
  String get regCaptchaBody;

  /// No description provided for @regCaptchaOpen.
  ///
  /// In de, this message translates to:
  /// **'Seite öffnen'**
  String get regCaptchaOpen;

  /// No description provided for @regCaptchaDone.
  ///
  /// In de, this message translates to:
  /// **'Ich bin fertig'**
  String get regCaptchaDone;

  /// No description provided for @regCaptchaNotYet.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht abgeschlossen. Bitte beende die Bestätigung auf der Seite des Anbieters.'**
  String get regCaptchaNotYet;

  /// Captcha bei der Kontoanlage: Die Seite des Anbieters ließ sich weder in der App noch extern öffnen (#268, E-91, E-102).
  ///
  /// In de, this message translates to:
  /// **'Die Seite konnte nicht geöffnet werden. Bitte versuche es noch einmal.'**
  String get regCaptchaNoPage;

  /// No description provided for @regOAuthIntro.
  ///
  /// In de, this message translates to:
  /// **'Bei {host} legst du dein Konto auf der Seite des Anbieters an. Danach kommst du automatisch hierher zurück.'**
  String regOAuthIntro(String host);

  /// No description provided for @regOAuthCreate.
  ///
  /// In de, this message translates to:
  /// **'Konto bei {host} erstellen'**
  String regOAuthCreate(String host);

  /// No description provided for @regExternalBody.
  ///
  /// In de, this message translates to:
  /// **'Bei {host} kann die App kein Konto anlegen. Erstelle es auf der Webseite des Anbieters und melde dich danach hier an.'**
  String regExternalBody(String host);

  /// No description provided for @regExternalOpen.
  ///
  /// In de, this message translates to:
  /// **'Webseite öffnen'**
  String get regExternalOpen;

  /// No description provided for @regExternalLogin.
  ///
  /// In de, this message translates to:
  /// **'Ich habe ein Konto – anmelden'**
  String get regExternalLogin;

  /// No description provided for @regElementOpen.
  ///
  /// In de, this message translates to:
  /// **'Element starten'**
  String get regElementOpen;

  /// No description provided for @regElementMissing.
  ///
  /// In de, this message translates to:
  /// **'Element ist nicht installiert. Du kannst es hier laden und dort ein Konto beim Server {host} anlegen. Danach hier „Ich habe ein Konto – anmelden“ wählen.'**
  String regElementMissing(String host);

  /// No description provided for @regElementDownload.
  ///
  /// In de, this message translates to:
  /// **'Element laden'**
  String get regElementDownload;

  /// No description provided for @familyRequestCheckCode.
  ///
  /// In de, this message translates to:
  /// **'Anfrage über den Familien-Code (ohne Link) – nur bestätigen, wenn du {id} kennst und erwartest'**
  String familyRequestCheckCode(String id);

  /// No description provided for @familyCodeTitle.
  ///
  /// In de, this message translates to:
  /// **'Familien-Code'**
  String get familyCodeTitle;

  /// No description provided for @familyCodeHint.
  ///
  /// In de, this message translates to:
  /// **'Wer deiner Familie ohne Link beitreten will, gibt diesen Code ein. Du musst die Anfrage danach ausdrücklich bestätigen.'**
  String get familyCodeHint;

  /// No description provided for @familyCodeCopy.
  ///
  /// In de, this message translates to:
  /// **'Code kopieren'**
  String get familyCodeCopy;

  /// No description provided for @familyCodeCopied.
  ///
  /// In de, this message translates to:
  /// **'Code kopiert'**
  String get familyCodeCopied;

  /// No description provided for @joinCodeTitle.
  ///
  /// In de, this message translates to:
  /// **'Ohne Link beitreten (Familien-Code)'**
  String get joinCodeTitle;

  /// No description provided for @joinCodeHint.
  ///
  /// In de, this message translates to:
  /// **'Frag einen Moderator nach dem Familien-Code. Er muss deine Anfrage bestätigen.'**
  String get joinCodeHint;

  /// No description provided for @joinCodeLabel.
  ///
  /// In de, this message translates to:
  /// **'Familien-Code'**
  String get joinCodeLabel;

  /// No description provided for @joinCodeInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein gültiger Familien-Code. Er beginnt mit „!“ und enthält einen Server, z. B. !abc:matrix.org.'**
  String get joinCodeInvalid;

  /// No description provided for @joinRejected.
  ///
  /// In de, this message translates to:
  /// **'Deine Anfrage wurde abgelehnt. Frag bei der Familie nach, ob sie dich einladen möchte, und versuche es dann mit einem neuen Link.'**
  String get joinRejected;

  /// No description provided for @joinRejectedOk.
  ///
  /// In de, this message translates to:
  /// **'Verstanden'**
  String get joinRejectedOk;

  /// No description provided for @joinDiagnosticDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get joinDiagnosticDetails;

  /// No description provided for @joinDiagnosticTitle.
  ///
  /// In de, this message translates to:
  /// **'Technische Angaben'**
  String get joinDiagnosticTitle;

  /// No description provided for @joinDiagnosticCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get joinDiagnosticCopy;

  /// No description provided for @joinDiagnosticCopied.
  ///
  /// In de, this message translates to:
  /// **'Kopiert'**
  String get joinDiagnosticCopied;

  /// No description provided for @tabFamilyRequests.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Familie – 1 offene Anfrage} other{Familie – {count} offene Anfragen}}'**
  String tabFamilyRequests(int count);

  /// No description provided for @tabTasksOpen.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Aufgaben – 1 offene} other{Aufgaben – {count} offene}}'**
  String tabTasksOpen(int count);

  /// No description provided for @familyInviteServerLabel.
  ///
  /// In de, this message translates to:
  /// **'Konto-Server für Neue'**
  String get familyInviteServerLabel;

  /// No description provided for @familyInviteServerHint.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Server legen Neulinge ihr Konto an und melden sich an. Leer lassen = dein Server. Der Familienraum bleibt, wo er ist.'**
  String get familyInviteServerHint;

  /// No description provided for @familyInviteServerApply.
  ///
  /// In de, this message translates to:
  /// **'Neuen Link erzeugen'**
  String get familyInviteServerApply;

  /// No description provided for @familyInviteServerInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine gültige Server-Adresse.'**
  String get familyInviteServerInvalid;

  /// Während der Anmeldung auf der Seite des Anbieters (OAuth; auf iOS, macOS und Android eingebettet in der App, auf Linux/Windows im Browser, E-91, E-102).
  ///
  /// In de, this message translates to:
  /// **'Bitte auf der Seite von {host} fortfahren … Danach geht es hier automatisch weiter.'**
  String oauthWaiting(String host);

  /// No description provided for @loginOAuthIntro.
  ///
  /// In de, this message translates to:
  /// **'Bei {host} meldest du dich auf der Seite des Anbieters an. Danach kommst du automatisch hierher zurück.'**
  String loginOAuthIntro(String host);

  /// No description provided for @loginOAuth.
  ///
  /// In de, this message translates to:
  /// **'Bei {host} anmelden'**
  String loginOAuth(String host);

  /// No description provided for @loginSessionEndedNotice.
  ///
  /// In de, this message translates to:
  /// **'Deine Sitzung wurde beendet, zum Beispiel weil das Konto oder die Anmeldung beim Anbieter nicht mehr gültig ist. Melde dich neu an.'**
  String get loginSessionEndedNotice;

  /// No description provided for @loginNoAccount.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Konto? Jetzt erstellen'**
  String get loginNoAccount;

  /// No description provided for @advTitle.
  ///
  /// In de, this message translates to:
  /// **'Erweitert'**
  String get advTitle;

  /// No description provided for @advServerInfo.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto liegt bei {host}.'**
  String advServerInfo(String host);

  /// No description provided for @advChecking.
  ///
  /// In de, this message translates to:
  /// **'Verbinde mit {host} …'**
  String advChecking(String host);

  /// No description provided for @advEnterProvider.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib die Adresse des Anbieters ein.'**
  String get advEnterProvider;

  /// No description provided for @advUnreachable.
  ///
  /// In de, this message translates to:
  /// **'{host} ist gerade nicht erreichbar. Prüfe deine Internetverbindung.'**
  String advUnreachable(String host);

  /// No description provided for @advExplain.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus nutzt das offene Matrix-Netz. Dein Konto liegt bei einem Anbieter deiner Wahl – oder auf einem eigenen Server.'**
  String get advExplain;

  /// No description provided for @advStandardProvider.
  ///
  /// In de, this message translates to:
  /// **'{host} (empfohlen)'**
  String advStandardProvider(String host);

  /// No description provided for @advOtherProvider.
  ///
  /// In de, this message translates to:
  /// **'Anderen Anbieter verwenden'**
  String get advOtherProvider;

  /// No description provided for @advProviderLabel.
  ///
  /// In de, this message translates to:
  /// **'Adresse des Anbieters'**
  String get advProviderLabel;

  /// No description provided for @advProviderHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. matrix.beispiel.de'**
  String get advProviderHint;

  /// No description provided for @keyTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Notfall-Schlüssel'**
  String get keyTitle;

  /// No description provided for @keyIntro.
  ///
  /// In de, this message translates to:
  /// **'Deine Nachrichten und Termine sind verschlüsselt. Damit du sie auch auf einem neuen Handy wieder öffnen kannst, bekommst du jetzt einen Notfall-Schlüssel – wie einen Ersatzschlüssel für die Haustür.'**
  String get keyIntro;

  /// No description provided for @keyCreate.
  ///
  /// In de, this message translates to:
  /// **'Notfall-Schlüssel erstellen'**
  String get keyCreate;

  /// No description provided for @keyCreating.
  ///
  /// In de, this message translates to:
  /// **'Erstelle …'**
  String get keyCreating;

  /// No description provided for @keyShownIntro.
  ///
  /// In de, this message translates to:
  /// **'Wenn du dein Handy verlierst, brauchst du diesen Schlüssel, um deine Nachrichten wiederzubekommen. Niemand sonst – auch wir nicht – kann ihn wiederherstellen. Er wird nur jetzt angezeigt.'**
  String get keyShownIntro;

  /// No description provided for @keyCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get keyCopy;

  /// No description provided for @keyCopied.
  ///
  /// In de, this message translates to:
  /// **'Kopiert. Füge ihn z. B. in deinen Passwort-Manager ein. Die App versucht, die Zwischenablage nach einer Minute zu leeren. Lösche sie im Zweifel selbst.'**
  String get keyCopied;

  /// No description provided for @keySave.
  ///
  /// In de, this message translates to:
  /// **'Als Datei speichern'**
  String get keySave;

  /// No description provided for @keySavedFile.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert. Bewahre die Datei sicher auf – am besten ausgedruckt.'**
  String get keySavedFile;

  /// No description provided for @keyPrintHint.
  ///
  /// In de, this message translates to:
  /// **'Tipp: Speichere die Datei und drucke sie aus – oder schreibe den Schlüssel auf Papier ab.'**
  String get keyPrintHint;

  /// No description provided for @keySavedCheck.
  ///
  /// In de, this message translates to:
  /// **'Ich habe den Notfall-Schlüssel sicher aufbewahrt.'**
  String get keySavedCheck;

  /// No description provided for @keyFileName.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus-Notfall-Schluessel.txt'**
  String get keyFileName;

  /// No description provided for @keyFileBody.
  ///
  /// In de, this message translates to:
  /// **'FamilyNexus – Notfall-Schlüssel\n\nKonto: {user}\nAnbieter: {provider}\nErstellt am: {date}\n\nNotfall-Schlüssel:\n{key}\n\nSo nutzt du ihn: Installiere FamilyNexus auf dem neuen Gerät, wähle „Ich habe schon ein Konto“, melde dich an und gib bei „Dieses Gerät freischalten“ den Notfall-Schlüssel ein.\n\nBewahre dieses Blatt sicher auf und gib es niemandem.'**
  String keyFileBody(String user, String provider, String key, String date);

  /// No description provided for @keyRestoreTitle.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät freischalten'**
  String get keyRestoreTitle;

  /// No description provided for @keyRestoreIntro.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto ist schon abgesichert. Schalte dieses Gerät frei – mit einem anderen Gerät, auf dem du angemeldet bist, oder mit deinem Notfall-Schlüssel.'**
  String get keyRestoreIntro;

  /// No description provided for @keyVerifyWithDevice.
  ///
  /// In de, this message translates to:
  /// **'Mit „{device}“ bestätigen'**
  String keyVerifyWithDevice(String device);

  /// No description provided for @keyNoOtherDevice.
  ///
  /// In de, this message translates to:
  /// **'Kein anderes Gerät gefunden. Nutze deinen Notfall-Schlüssel.'**
  String get keyNoOtherDevice;

  /// No description provided for @keyRestoreLabel.
  ///
  /// In de, this message translates to:
  /// **'Notfall-Schlüssel'**
  String get keyRestoreLabel;

  /// No description provided for @keyRestoreButton.
  ///
  /// In de, this message translates to:
  /// **'Freischalten'**
  String get keyRestoreButton;

  /// No description provided for @keyRestoring.
  ///
  /// In de, this message translates to:
  /// **'Schalte frei …'**
  String get keyRestoring;

  /// No description provided for @keyRestoreFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Notfall-Schlüssel passt nicht. Bitte prüfe ihn noch einmal.'**
  String get keyRestoreFailed;

  /// No description provided for @keyRenewTitle.
  ///
  /// In de, this message translates to:
  /// **'Neuer Notfall-Schlüssel'**
  String get keyRenewTitle;

  /// No description provided for @keyRenewIntro.
  ///
  /// In de, this message translates to:
  /// **'Du hast deinen Notfall-Schlüssel verloren oder willst ihn ersetzen? Dann erstelle hier einen neuen. Danach gilt in der App nur noch der neue – bewahre nur ihn auf. Ist der alte in fremde Hände geraten, schützt dich das nicht vollständig. Deine Nachrichten, Termine und Geräte bleiben, wie sie sind.'**
  String get keyRenewIntro;

  /// No description provided for @keyRenew.
  ///
  /// In de, this message translates to:
  /// **'Neuen Notfall-Schlüssel erstellen'**
  String get keyRenew;

  /// No description provided for @securityKeyRenewHint.
  ///
  /// In de, this message translates to:
  /// **'Falls du ihn verloren hast. In der App gilt danach nur der neue.'**
  String get securityKeyRenewHint;

  /// No description provided for @inviteStepTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladung'**
  String get inviteStepTitle;

  /// No description provided for @inviteStepBody.
  ///
  /// In de, this message translates to:
  /// **'Füge den Einladungslink ein, den du bekommen hast. Hast du einen QR-Code? Scanne ihn mit der Kamera-App – FamilyNexus öffnet sich dann von selbst.'**
  String get inviteStepBody;

  /// No description provided for @inviteStepNoLink.
  ///
  /// In de, this message translates to:
  /// **'Kein Link? Bitte die Person, die dich einlädt, dir einen zu schicken.'**
  String get inviteStepNoLink;

  /// No description provided for @joinCardBody.
  ///
  /// In de, this message translates to:
  /// **'Du trittst der Familie „{family}“ bei. Eingeladen hat dich {inviter} (Konto bei {server}).'**
  String joinCardBody(String family, String inviter, String server);

  /// No description provided for @joinCardBodyNoName.
  ///
  /// In de, this message translates to:
  /// **'Du trittst einer Familie bei. Eingeladen hat dich {inviter} (Konto bei {server}).'**
  String joinCardBodyNoName(String inviter, String server);

  /// No description provided for @joinCardNote.
  ///
  /// In de, this message translates to:
  /// **'Angaben laut Einladung. Ein Moderator muss deine Anfrage bestätigen, bevor du aufgenommen wirst.'**
  String joinCardNote(String inviter);

  /// No description provided for @joinCardDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get joinCardDetails;

  /// No description provided for @joinCardDetailsInviter.
  ///
  /// In de, this message translates to:
  /// **'Benutzer-ID der einladenden Person'**
  String get joinCardDetailsInviter;

  /// No description provided for @joinCardDetailsServer.
  ///
  /// In de, this message translates to:
  /// **'Server der Familie'**
  String get joinCardDetailsServer;

  /// No description provided for @joinDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get joinDiscard;

  /// No description provided for @joinSending.
  ///
  /// In de, this message translates to:
  /// **'Sende …'**
  String get joinSending;

  /// No description provided for @joinWaiting.
  ///
  /// In de, this message translates to:
  /// **'Fast geschafft! {inviter} muss dich noch bestätigen. Sag kurz Bescheid – du kannst die App so lange schließen.'**
  String joinWaiting(String inviter);

  /// No description provided for @joinAlreadyInFamily.
  ///
  /// In de, this message translates to:
  /// **'Du bist bereits in einer Familie.'**
  String get joinAlreadyInFamily;

  /// No description provided for @familyNameHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Familie Müller'**
  String get familyNameHint;

  /// No description provided for @familyCreatedTitle.
  ///
  /// In de, this message translates to:
  /// **'Fertig! „{name}“ ist eingerichtet.'**
  String familyCreatedTitle(String name);

  /// No description provided for @familyCreatedBody.
  ///
  /// In de, this message translates to:
  /// **'Lade jetzt deine Familie ein – per QR-Code, E-Mail oder Link. Du kannst das auch später unter „Familie“ tun.'**
  String get familyCreatedBody;

  /// No description provided for @familyInviteNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt einladen'**
  String get familyInviteNow;

  /// No description provided for @later.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get later;

  /// No description provided for @familySwitchToJoin.
  ///
  /// In de, this message translates to:
  /// **'Ich wurde doch eingeladen'**
  String get familySwitchToJoin;

  /// No description provided for @familySwitchToCreate.
  ///
  /// In de, this message translates to:
  /// **'Stattdessen eine neue Familie gründen'**
  String get familySwitchToCreate;

  /// No description provided for @familyInviteIntro.
  ///
  /// In de, this message translates to:
  /// **'Lade Familienmitglieder ein. Sie bekommen einen Link oder QR-Code und schicken dir eine Anfrage, die du bestätigst.'**
  String get familyInviteIntro;

  /// No description provided for @familyInviteSomeone.
  ///
  /// In de, this message translates to:
  /// **'Jemanden einladen'**
  String get familyInviteSomeone;

  /// No description provided for @familyInviteScanHint.
  ///
  /// In de, this message translates to:
  /// **'Lass die Person diesen Code mit der Kamera ihres Handys scannen – oder schick ihr den Link.'**
  String get familyInviteScanHint;

  /// No description provided for @familyRequestFrom.
  ///
  /// In de, this message translates to:
  /// **'{name} möchte beitreten'**
  String familyRequestFrom(String name);

  /// No description provided for @errUsernameTaken.
  ///
  /// In de, this message translates to:
  /// **'Dieser Benutzername ist schon vergeben.'**
  String get errUsernameTaken;

  /// No description provided for @errUsernameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Dieser Benutzername ist nicht erlaubt. Bitte wähle einen anderen.'**
  String get errUsernameInvalid;

  /// No description provided for @errWeakPassword.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort ist zu schwach. Bitte nimm ein sichereres Passwort.'**
  String get errWeakPassword;

  /// No description provided for @errRegistrationDisabled.
  ///
  /// In de, this message translates to:
  /// **'Bei diesem Anbieter kann die App kein Konto anlegen. Erstelle es auf seiner Webseite.'**
  String get errRegistrationDisabled;

  /// No description provided for @errEmailInUse.
  ///
  /// In de, this message translates to:
  /// **'Diese E-Mail-Adresse wird schon für ein anderes Konto verwendet.'**
  String get errEmailInUse;

  /// No description provided for @errOAuthCancelled.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung beim Anbieter wurde nicht abgeschlossen. Bitte versuche es noch einmal.'**
  String get errOAuthCancelled;

  /// No description provided for @errOAuthAborted.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung beim Anbieter wurde nicht abgeschlossen. Du kannst es jederzeit noch einmal versuchen.'**
  String get errOAuthAborted;

  /// No description provided for @joinCardServerMismatch.
  ///
  /// In de, this message translates to:
  /// **'Achtung: Die Familie liegt bei {family}, die einladende Person aber bei {inviter}. Tritt nur bei, wenn du diese Einladung wirklich erwartet hast.'**
  String joinCardServerMismatch(String family, String inviter);

  /// No description provided for @weekdayLongMon.
  ///
  /// In de, this message translates to:
  /// **'Montag'**
  String get weekdayLongMon;

  /// No description provided for @weekdayLongTue.
  ///
  /// In de, this message translates to:
  /// **'Dienstag'**
  String get weekdayLongTue;

  /// No description provided for @weekdayLongWed.
  ///
  /// In de, this message translates to:
  /// **'Mittwoch'**
  String get weekdayLongWed;

  /// No description provided for @weekdayLongThu.
  ///
  /// In de, this message translates to:
  /// **'Donnerstag'**
  String get weekdayLongThu;

  /// No description provided for @weekdayLongFri.
  ///
  /// In de, this message translates to:
  /// **'Freitag'**
  String get weekdayLongFri;

  /// No description provided for @weekdayLongSat.
  ///
  /// In de, this message translates to:
  /// **'Samstag'**
  String get weekdayLongSat;

  /// No description provided for @weekdayLongSun.
  ///
  /// In de, this message translates to:
  /// **'Sonntag'**
  String get weekdayLongSun;

  /// No description provided for @tasksBadgeWeekdays.
  ///
  /// In de, this message translates to:
  /// **'Mo–Fr'**
  String get tasksBadgeWeekdays;

  /// No description provided for @tasksFieldDescription.
  ///
  /// In de, this message translates to:
  /// **'Erklärung (optional)'**
  String get tasksFieldDescription;

  /// No description provided for @tasksDescriptionHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. was genau zu tun ist'**
  String get tasksDescriptionHint;

  /// No description provided for @tasksRepeatMonthlyWeekday.
  ///
  /// In de, this message translates to:
  /// **'Monatlich nach Wochentag'**
  String get tasksRepeatMonthlyWeekday;

  /// No description provided for @tasksRepeatMonthlyDate.
  ///
  /// In de, this message translates to:
  /// **'Monatlich nach Datum'**
  String get tasksRepeatMonthlyDate;

  /// No description provided for @tasksDailyAllDays.
  ///
  /// In de, this message translates to:
  /// **'Alle Wochentage (auch Samstag und Sonntag)'**
  String get tasksDailyAllDays;

  /// No description provided for @tasksDailyWeekdays.
  ///
  /// In de, this message translates to:
  /// **'Montag bis Freitag (ohne Wochenende)'**
  String get tasksDailyWeekdays;

  /// No description provided for @tasksFieldWeekday.
  ///
  /// In de, this message translates to:
  /// **'Wochentag'**
  String get tasksFieldWeekday;

  /// No description provided for @tasksFieldOrdinal.
  ///
  /// In de, this message translates to:
  /// **'Welcher'**
  String get tasksFieldOrdinal;

  /// No description provided for @tasksFieldDay.
  ///
  /// In de, this message translates to:
  /// **'Tag des Monats'**
  String get tasksFieldDay;

  /// No description provided for @tasksOrdinal1.
  ///
  /// In de, this message translates to:
  /// **'Erster'**
  String get tasksOrdinal1;

  /// No description provided for @tasksOrdinal2.
  ///
  /// In de, this message translates to:
  /// **'Zweiter'**
  String get tasksOrdinal2;

  /// No description provided for @tasksOrdinal3.
  ///
  /// In de, this message translates to:
  /// **'Dritter'**
  String get tasksOrdinal3;

  /// No description provided for @tasksOrdinal4.
  ///
  /// In de, this message translates to:
  /// **'Vierter'**
  String get tasksOrdinal4;

  /// No description provided for @tasksOrdinalLast.
  ///
  /// In de, this message translates to:
  /// **'Letzter'**
  String get tasksOrdinalLast;

  /// No description provided for @tasksOrdinalInText1.
  ///
  /// In de, this message translates to:
  /// **'ersten'**
  String get tasksOrdinalInText1;

  /// No description provided for @tasksOrdinalInText2.
  ///
  /// In de, this message translates to:
  /// **'zweiten'**
  String get tasksOrdinalInText2;

  /// No description provided for @tasksOrdinalInText3.
  ///
  /// In de, this message translates to:
  /// **'dritten'**
  String get tasksOrdinalInText3;

  /// No description provided for @tasksOrdinalInText4.
  ///
  /// In de, this message translates to:
  /// **'vierten'**
  String get tasksOrdinalInText4;

  /// No description provided for @tasksOrdinalInTextLast.
  ///
  /// In de, this message translates to:
  /// **'letzten'**
  String get tasksOrdinalInTextLast;

  /// No description provided for @tasksRuleWeekdays.
  ///
  /// In de, this message translates to:
  /// **'Montag bis Freitag'**
  String get tasksRuleWeekdays;

  /// No description provided for @tasksRuleWeekly.
  ///
  /// In de, this message translates to:
  /// **'Wöchentlich am {weekday}'**
  String tasksRuleWeekly(String weekday);

  /// No description provided for @tasksRuleMonthlyWeekday.
  ///
  /// In de, this message translates to:
  /// **'Monatlich am {ordinal} {weekday}'**
  String tasksRuleMonthlyWeekday(String ordinal, String weekday);

  /// No description provided for @tasksRuleMonthlyDate.
  ///
  /// In de, this message translates to:
  /// **'Monatlich am {day}.'**
  String tasksRuleMonthlyDate(int day);

  /// No description provided for @tasksResetWeekdays.
  ///
  /// In de, this message translates to:
  /// **'Startet montags bis freitags neu, nicht am Wochenende'**
  String get tasksResetWeekdays;

  /// No description provided for @tasksResetWeeklyOn.
  ///
  /// In de, this message translates to:
  /// **'Startet jeden {weekday} neu'**
  String tasksResetWeeklyOn(String weekday);

  /// No description provided for @tasksResetMonthlyWeekday.
  ///
  /// In de, this message translates to:
  /// **'Startet jeden Monat am {ordinal} {weekday} neu'**
  String tasksResetMonthlyWeekday(String ordinal, String weekday);

  /// No description provided for @tasksResetMonthlyDate.
  ///
  /// In de, this message translates to:
  /// **'Startet jeden Monat am {day}. neu'**
  String tasksResetMonthlyDate(int day);

  /// No description provided for @tasksResetMonthlyDateShort.
  ///
  /// In de, this message translates to:
  /// **'Startet jeden Monat am {day}. neu – in Monaten ohne diesen Tag am letzten Tag des Monats'**
  String tasksResetMonthlyDateShort(int day);

  /// No description provided for @tasksNextReset.
  ///
  /// In de, this message translates to:
  /// **'Nächster Neustart: {date}'**
  String tasksNextReset(String date);

  /// No description provided for @tasksDescriptionTooLong.
  ///
  /// In de, this message translates to:
  /// **'Die Erklärung ist zu lang. Bitte kürze sie etwas.'**
  String get tasksDescriptionTooLong;

  /// No description provided for @joinLinkNotALink.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein Einladungslink. Ein Einladungslink beginnt mit „https://carpeasrael.github.io/FamilyNexus/join/“ oder „familynexus://join“.'**
  String get joinLinkNotALink;

  /// No description provided for @joinLinkDamaged.
  ///
  /// In de, this message translates to:
  /// **'Der Link ist unvollständig oder beschädigt – oft passiert das beim Weiterleiten. Bitte kopiere ihn noch einmal vollständig oder scanne den QR-Code.'**
  String get joinLinkDamaged;

  /// No description provided for @joinLinkExpired.
  ///
  /// In de, this message translates to:
  /// **'Dieser Einladungslink ist abgelaufen. Bitte die Person, die dich einlädt, um einen neuen Link.'**
  String get joinLinkExpired;

  /// No description provided for @joinLinkNewerVersion.
  ///
  /// In de, this message translates to:
  /// **'Dieser Link stammt aus einer neueren Version von FamilyNexus. Bitte aktualisiere die App und versuche es noch einmal.'**
  String get joinLinkNewerVersion;

  /// No description provided for @joinCardLocalServer.
  ///
  /// In de, this message translates to:
  /// **'Achtung: Diese Familie liegt auf einem Server im Heimnetz ({server}). Er ist nur erreichbar, wenn dein Gerät im selben Netz ist (z. B. im WLAN der Familie). Fahre nur fort, wenn du diese Einladung erwartet hast.'**
  String joinCardLocalServer(String server);

  /// No description provided for @inviteValidityDays.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{1 Tag} other{{days} Tage}}'**
  String inviteValidityDays(int days);

  /// No description provided for @familyInviteValidityLabel.
  ///
  /// In de, this message translates to:
  /// **'Gültig für'**
  String get familyInviteValidityLabel;

  /// No description provided for @inviteValidityInSentence.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{einen Tag} other{{days} Tage}}'**
  String inviteValidityInSentence(int days);

  /// No description provided for @joinCardLocalOtherAccount.
  ///
  /// In de, this message translates to:
  /// **'Diese Familie liegt auf einem Server im Heimnetz ({family}). Mit deinem Konto bei {own} kannst du ihr nicht beitreten. Lege stattdessen ein Konto bei {family} an (dazu abmelden und „Ich wurde eingeladen“ wählen).'**
  String joinCardLocalOtherAccount(String family, String own);

  /// No description provided for @advLocalConsent.
  ///
  /// In de, this message translates to:
  /// **'Die Einladung verweist auf einen Server im Heimnetz ({host}). Verbinde dich nur, wenn du die Einladung erwartet hast und im selben Netz bist (z. B. im WLAN der Familie).'**
  String advLocalConsent(String host);

  /// No description provided for @advLocalConnect.
  ///
  /// In de, this message translates to:
  /// **'Mit {host} verbinden'**
  String advLocalConnect(String host);

  /// No description provided for @settingsStorageTitle.
  ///
  /// In de, this message translates to:
  /// **'Speicherorte'**
  String get settingsStorageTitle;

  /// No description provided for @settingsStorageDbDir.
  ///
  /// In de, this message translates to:
  /// **'Datenbank-Ordner'**
  String get settingsStorageDbDir;

  /// No description provided for @settingsStorageBrowser.
  ///
  /// In de, this message translates to:
  /// **'Browser-Speicher (IndexedDB) dieser Webadresse'**
  String get settingsStorageBrowser;

  /// No description provided for @settingsStorageAppDb.
  ///
  /// In de, this message translates to:
  /// **'App-Daten: Termine, Listen, Einstellungen (verschlüsselt)'**
  String get settingsStorageAppDb;

  /// No description provided for @settingsStorageMatrixDb.
  ///
  /// In de, this message translates to:
  /// **'Chat- und Abgleichsdaten: Matrix (verschlüsselt)'**
  String get settingsStorageMatrixDb;

  /// No description provided for @settingsStorageKeys.
  ///
  /// In de, this message translates to:
  /// **'Datenbankschlüssel'**
  String get settingsStorageKeys;

  /// No description provided for @settingsStorageOnline.
  ///
  /// In de, this message translates to:
  /// **'Online beim Matrix-Anbieter'**
  String get settingsStorageOnline;

  /// No description provided for @keyStoreAndroid.
  ///
  /// In de, this message translates to:
  /// **'Android Keystore (an dieses Gerät gebunden)'**
  String get keyStoreAndroid;

  /// No description provided for @keyStoreApple.
  ///
  /// In de, this message translates to:
  /// **'Schlüsselbund des Geräts (nicht in iCloud)'**
  String get keyStoreApple;

  /// No description provided for @keyStoreLinux.
  ///
  /// In de, this message translates to:
  /// **'Schlüsselbund des Systems (Secret Service)'**
  String get keyStoreLinux;

  /// No description provided for @keyStoreLinuxFlatpak.
  ///
  /// In de, this message translates to:
  /// **'Geschützte Ablage der Flatpak-Sandbox (Secret-Portal)'**
  String get keyStoreLinuxFlatpak;

  /// No description provided for @keyStoreWindows.
  ///
  /// In de, this message translates to:
  /// **'Windows-Anmeldeinformationsverwaltung'**
  String get keyStoreWindows;

  /// No description provided for @keyStoreBrowser.
  ///
  /// In de, this message translates to:
  /// **'Passwortgeschützter Tresor im Browser-Speicher (localStorage)'**
  String get keyStoreBrowser;

  /// No description provided for @settingsReportLocal.
  ///
  /// In de, this message translates to:
  /// **'Datenübersicht: alle lokal gespeicherten Daten zeigen'**
  String get settingsReportLocal;

  /// No description provided for @settingsReportOnline.
  ///
  /// In de, this message translates to:
  /// **'Datenübersicht: alle online gespeicherten Daten zeigen'**
  String get settingsReportOnline;

  /// No description provided for @settingsReportOpen.
  ///
  /// In de, this message translates to:
  /// **'Datenübersicht: gespeicherte Datei öffnen'**
  String get settingsReportOpen;

  /// No description provided for @reportLocalTitle.
  ///
  /// In de, this message translates to:
  /// **'Lokal gespeicherte Daten'**
  String get reportLocalTitle;

  /// No description provided for @reportOnlineTitle.
  ///
  /// In de, this message translates to:
  /// **'Online gespeicherte Daten'**
  String get reportOnlineTitle;

  /// No description provided for @reportWarning.
  ///
  /// In de, this message translates to:
  /// **'Die Übersicht zeigt deine Daten im Klartext. Beim Kopieren verlassen sie den verschlüsselten Speicher der App. Eine gespeicherte Datei verschlüsselt die App mit einem Passwort.'**
  String get reportWarning;

  /// No description provided for @reportCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get reportCopy;

  /// No description provided for @reportCopied.
  ///
  /// In de, this message translates to:
  /// **'Übersicht kopiert. Die App versucht, die Zwischenablage nach einer Minute zu leeren. Lösche sie im Zweifel selbst.'**
  String get reportCopied;

  /// No description provided for @reportSave.
  ///
  /// In de, this message translates to:
  /// **'Als Datei speichern'**
  String get reportSave;

  /// No description provided for @reportSaved.
  ///
  /// In de, this message translates to:
  /// **'Übersicht gespeichert.'**
  String get reportSaved;

  /// No description provided for @exportPwTitle.
  ///
  /// In de, this message translates to:
  /// **'Übersicht verschlüsseln'**
  String get exportPwTitle;

  /// No description provided for @exportPwHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne dieses Passwort kann niemand die Datei öffnen, auch du nicht. Die App speichert es nicht.'**
  String get exportPwHint;

  /// No description provided for @exportPwSuggested.
  ///
  /// In de, this message translates to:
  /// **'Vorgeschlagenes Passwort'**
  String get exportPwSuggested;

  /// No description provided for @exportPwSuggestedHint.
  ///
  /// In de, this message translates to:
  /// **'Sieben zufällige Wörter. Schreib sie genau so auf, mit den Bindestrichen.'**
  String get exportPwSuggestedHint;

  /// No description provided for @exportPwOther.
  ///
  /// In de, this message translates to:
  /// **'Anderes vorschlagen'**
  String get exportPwOther;

  /// No description provided for @exportPwNoted.
  ///
  /// In de, this message translates to:
  /// **'Ich habe das Passwort notiert'**
  String get exportPwNoted;

  /// No description provided for @exportPwOwn.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Passwort'**
  String get exportPwOwn;

  /// No description provided for @exportPwOwnHint.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 14 Zeichen'**
  String get exportPwOwnHint;

  /// No description provided for @exportPwRepeat.
  ///
  /// In de, this message translates to:
  /// **'Passwort wiederholen'**
  String get exportPwRepeat;

  /// No description provided for @exportPwTooShort.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort muss mindestens 14 Zeichen haben.'**
  String get exportPwTooShort;

  /// No description provided for @exportPwTooLong.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort darf höchstens 512 Zeichen haben.'**
  String get exportPwTooLong;

  /// No description provided for @exportPwMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein.'**
  String get exportPwMismatch;

  /// No description provided for @exportEncrypting.
  ///
  /// In de, this message translates to:
  /// **'Wird verschlüsselt … Das kann einige Sekunden dauern.'**
  String get exportEncrypting;

  /// No description provided for @exportDecrypting.
  ///
  /// In de, this message translates to:
  /// **'Wird entschlüsselt … Das kann einige Sekunden dauern.'**
  String get exportDecrypting;

  /// No description provided for @exportTooLargeSave.
  ///
  /// In de, this message translates to:
  /// **'Die Übersicht ist zu groß zum Speichern (höchstens 8 MiB).'**
  String get exportTooLargeSave;

  /// No description provided for @exportOpenTitle.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Übersicht'**
  String get exportOpenTitle;

  /// No description provided for @exportOpenPwTitle.
  ///
  /// In de, this message translates to:
  /// **'Passwort der Datei'**
  String get exportOpenPwTitle;

  /// No description provided for @exportOpenPwHint.
  ///
  /// In de, this message translates to:
  /// **'Gib das Passwort ein, das beim Speichern festgelegt wurde.'**
  String get exportOpenPwHint;

  /// No description provided for @exportOpenChoose.
  ///
  /// In de, this message translates to:
  /// **'Datei wählen'**
  String get exportOpenChoose;

  /// No description provided for @exportOpenedNote.
  ///
  /// In de, this message translates to:
  /// **'Aus einer Datei geöffnet, nicht der aktuelle Stand.'**
  String get exportOpenedNote;

  /// No description provided for @exportErrWrongPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort falsch oder Datei beschädigt.'**
  String get exportErrWrongPassword;

  /// No description provided for @exportErrNotExport.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine gespeicherte Datenübersicht von FamilyNexus.'**
  String get exportErrNotExport;

  /// No description provided for @exportErrVersion.
  ///
  /// In de, this message translates to:
  /// **'Die Datei stammt aus einer neueren Version der App.'**
  String get exportErrVersion;

  /// No description provided for @exportErrDamaged.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist beschädigt.'**
  String get exportErrDamaged;

  /// No description provided for @exportErrTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß.'**
  String get exportErrTooLarge;

  /// No description provided for @exportOpenAction.
  ///
  /// In de, this message translates to:
  /// **'Öffnen'**
  String get exportOpenAction;

  /// No description provided for @reportGenerated.
  ///
  /// In de, this message translates to:
  /// **'Erstellt: {time} · App-Version {version}'**
  String reportGenerated(String time, String version);

  /// No description provided for @reportSectionKeys.
  ///
  /// In de, this message translates to:
  /// **'Schlüsselspeicher'**
  String get reportSectionKeys;

  /// No description provided for @reportKeyPresent.
  ///
  /// In de, this message translates to:
  /// **'vorhanden (Wert wird nicht angezeigt)'**
  String get reportKeyPresent;

  /// No description provided for @reportKeyMissing.
  ///
  /// In de, this message translates to:
  /// **'nicht vorhanden'**
  String get reportKeyMissing;

  /// No description provided for @reportSectionAppDb.
  ///
  /// In de, this message translates to:
  /// **'App-Datenbank'**
  String get reportSectionAppDb;

  /// No description provided for @reportFileSize.
  ///
  /// In de, this message translates to:
  /// **'Dateigröße: {size}'**
  String reportFileSize(String size);

  /// No description provided for @reportRows.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Einträge} =1{1 Eintrag} other{{count} Einträge}}'**
  String reportRows(int count);

  /// No description provided for @reportSectionMatrixDb.
  ///
  /// In de, this message translates to:
  /// **'Matrix-Datenbank (Zwischenspeicher)'**
  String get reportSectionMatrixDb;

  /// No description provided for @reportMatrixSecrets.
  ///
  /// In de, this message translates to:
  /// **'Außerdem gespeichert, aber aus Sicherheitsgründen nicht angezeigt: Zugangstoken der Sitzung, Geräteschlüssel und Schlüssel der verschlüsselten Gespräche.'**
  String get reportMatrixSecrets;

  /// No description provided for @reportMatrixUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Nicht verfügbar (nicht angemeldet oder Fehler beim Lesen).'**
  String get reportMatrixUnavailable;

  /// No description provided for @reportMemoryOnly.
  ///
  /// In de, this message translates to:
  /// **'Nicht auf dem Gerät gespeichert, nur im Arbeitsspeicher: Online-Status der Familienmitglieder.'**
  String get reportMemoryOnly;

  /// No description provided for @reportOsReminders.
  ///
  /// In de, this message translates to:
  /// **'Geplante Erinnerungen liegen zusätzlich beim Betriebssystem.'**
  String get reportOsReminders;

  /// No description provided for @reportSectionAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get reportSectionAccount;

  /// No description provided for @reportHomeserver.
  ///
  /// In de, this message translates to:
  /// **'Homeserver (über .well-known ermittelt)'**
  String get reportHomeserver;

  /// No description provided for @reportDisplayName.
  ///
  /// In de, this message translates to:
  /// **'Anzeigename'**
  String get reportDisplayName;

  /// No description provided for @reportAvatar.
  ///
  /// In de, this message translates to:
  /// **'Profilbild'**
  String get reportAvatar;

  /// No description provided for @reportYes.
  ///
  /// In de, this message translates to:
  /// **'ja'**
  String get reportYes;

  /// No description provided for @reportNo.
  ///
  /// In de, this message translates to:
  /// **'nein'**
  String get reportNo;

  /// No description provided for @reportNotSet.
  ///
  /// In de, this message translates to:
  /// **'nicht gesetzt'**
  String get reportNotSet;

  /// No description provided for @reportSectionSecurity.
  ///
  /// In de, this message translates to:
  /// **'Verschlüsselung'**
  String get reportSectionSecurity;

  /// No description provided for @reportCrossSigning.
  ///
  /// In de, this message translates to:
  /// **'Cross-Signing-Schlüssel'**
  String get reportCrossSigning;

  /// No description provided for @reportKeyBackup.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel-Backup (mit deinem Notfall-Schlüssel verschlüsselt)'**
  String get reportKeyBackup;

  /// No description provided for @reportSetUp.
  ///
  /// In de, this message translates to:
  /// **'eingerichtet'**
  String get reportSetUp;

  /// No description provided for @reportNotSetUp.
  ///
  /// In de, this message translates to:
  /// **'nicht eingerichtet'**
  String get reportNotSetUp;

  /// No description provided for @reportSectionAccountData.
  ///
  /// In de, this message translates to:
  /// **'Kontodaten (nur Arten, Inhalte werden nicht angezeigt)'**
  String get reportSectionAccountData;

  /// No description provided for @reportSectionRooms.
  ///
  /// In de, this message translates to:
  /// **'Räume'**
  String get reportSectionRooms;

  /// No description provided for @reportNone.
  ///
  /// In de, this message translates to:
  /// **'keine'**
  String get reportNone;

  /// No description provided for @roomKindFamily.
  ///
  /// In de, this message translates to:
  /// **'Familie'**
  String get roomKindFamily;

  /// No description provided for @roomKindPrivate.
  ///
  /// In de, this message translates to:
  /// **'Privater Raum (Abgleich privater Termine)'**
  String get roomKindPrivate;

  /// No description provided for @roomKindDirect.
  ///
  /// In de, this message translates to:
  /// **'Einzelchat'**
  String get roomKindDirect;

  /// No description provided for @roomKindBook.
  ///
  /// In de, this message translates to:
  /// **'Kassenbuch'**
  String get roomKindBook;

  /// No description provided for @roomKindOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiger Raum'**
  String get roomKindOther;

  /// No description provided for @reportRoomEncrypted.
  ///
  /// In de, this message translates to:
  /// **'Ende-zu-Ende-verschlüsselt'**
  String get reportRoomEncrypted;

  /// No description provided for @reportRoomMembership.
  ///
  /// In de, this message translates to:
  /// **'Eigene Mitgliedschaft'**
  String get reportRoomMembership;

  /// No description provided for @reportRoomMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder: {joined} beigetreten, {invited} eingeladen'**
  String reportRoomMembers(int joined, int invited);

  /// No description provided for @reportRoomEvents.
  ///
  /// In de, this message translates to:
  /// **'Ereignisse auf diesem Gerät: {count}'**
  String reportRoomEvents(int count);

  /// No description provided for @reportRoomAttachments.
  ///
  /// In de, this message translates to:
  /// **'Anhänge: {count}'**
  String reportRoomAttachments(int count);

  /// No description provided for @reportFamilyMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder der Familie'**
  String get reportFamilyMembers;

  /// No description provided for @reportOnlineNote.
  ///
  /// In de, this message translates to:
  /// **'Inhalte von Nachrichten, Terminen, Listen und Anhängen liegen beim Anbieter nur Ende-zu-Ende-verschlüsselt vor. Lesbar für den Anbieter sind Metadaten: Konto, Geräte, Raummitglieder (auch in Kassenbüchern; deren Einträge und Bons sind verschlüsselt), Raum- und Profilnamen (Klartext), die Wahl des Avatars (ein Wert aus zwölf, Raumzustand im Klartext), Zeitpunkt und Größe eines Avatar-Fotos (das Foto selbst ist verschlüsselt), Zeitpunkte und Größe der Ereignisse sowie die Arten der Kontodaten. Die Ereigniszahlen beruhen auf dem Abgleich dieses Geräts; beim Anbieter können ältere Ereignisse zusätzlich liegen.'**
  String get reportOnlineNote;

  /// No description provided for @eventTypeMessage.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten'**
  String get eventTypeMessage;

  /// No description provided for @eventTypeReaction.
  ///
  /// In de, this message translates to:
  /// **'Reaktionen'**
  String get eventTypeReaction;

  /// No description provided for @eventTypeSharedEvent.
  ///
  /// In de, this message translates to:
  /// **'Termine (geteilt)'**
  String get eventTypeSharedEvent;

  /// No description provided for @eventTypePrivateEvent.
  ///
  /// In de, this message translates to:
  /// **'Termine (privat)'**
  String get eventTypePrivateEvent;

  /// No description provided for @eventTypeRsvp.
  ///
  /// In de, this message translates to:
  /// **'Zu- und Absagen'**
  String get eventTypeRsvp;

  /// No description provided for @eventTypeShopping.
  ///
  /// In de, this message translates to:
  /// **'Einkaufszettel'**
  String get eventTypeShopping;

  /// No description provided for @eventTypeTaskList.
  ///
  /// In de, this message translates to:
  /// **'Aufgabenlisten'**
  String get eventTypeTaskList;

  /// No description provided for @eventTypeTaskDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigte Aufgaben'**
  String get eventTypeTaskDone;

  /// No description provided for @eventTypeEncrypted.
  ///
  /// In de, this message translates to:
  /// **'Nicht entschlüsselbar'**
  String get eventTypeEncrypted;

  /// No description provided for @reportFile.
  ///
  /// In de, this message translates to:
  /// **'Datei: {path}'**
  String reportFile(String path);

  /// No description provided for @reportMembershipJoined.
  ///
  /// In de, this message translates to:
  /// **'beigetreten'**
  String get reportMembershipJoined;

  /// No description provided for @reportMembershipInvited.
  ///
  /// In de, this message translates to:
  /// **'eingeladen'**
  String get reportMembershipInvited;

  /// No description provided for @reportMembershipRequested.
  ///
  /// In de, this message translates to:
  /// **'Beitritt angefragt'**
  String get reportMembershipRequested;

  /// No description provided for @reportMembershipLeft.
  ///
  /// In de, this message translates to:
  /// **'verlassen'**
  String get reportMembershipLeft;

  /// No description provided for @reportMembershipBanned.
  ///
  /// In de, this message translates to:
  /// **'ausgeschlossen'**
  String get reportMembershipBanned;

  /// No description provided for @accountDelete.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen'**
  String get accountDelete;

  /// No description provided for @accountDeleteHint.
  ///
  /// In de, this message translates to:
  /// **'Matrix-Konto beim Anbieter dauerhaft löschen'**
  String get accountDeleteHint;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto {userId} wird bei {server} dauerhaft gelöscht. Die Benutzer-ID kann danach nicht wieder verwendet werden. Nachrichten, die du gesendet hast, bleiben für die anderen Familienmitglieder sichtbar, ebenso die Wahl deines Avatars (ein Wert aus zwölf), die im Familienraum stehen bleibt. Ein Avatar-Foto bleibt verschlüsselt im Raumverlauf, bei den Mitgliedern, die es schon haben; entferne es vorher, wenn du das nicht möchtest. Geburts- und Gedenktage, die du angelegt hast, bleiben für die Familie bestehen (gemeinsame Familiendaten, jedes Mitglied darf sie ändern). Urlaub, den du eingetragen hast, bleibt verschlüsselt im Raumverlauf, wird im Kalender aber nicht mehr angezeigt; Moderatoren sehen ihn unter Einstellungen → Kalender → Ferien und Urlaub, um ihn auszublenden. Löschst du ihn vorher, wird er in der App nirgends mehr angezeigt; frühere Fassungen bleiben dennoch verschlüsselt im Raumverlauf. Einträge und Bons, die du in Kassenbüchern angelegt hast, bleiben verschlüsselt im Buch bei den Mitgliedern, auch frühere Fassungen; lösche sie vorher, wenn du das nicht möchtest (frühere Fassungen bleiben dennoch im Verlauf). Anschließend werden alle Daten auf diesem Gerät gelöscht.'**
  String accountDeleteBody(String userId, String server);

  /// No description provided for @accountDeleteSoleModerator.
  ///
  /// In de, this message translates to:
  /// **'Du bist der einzige Moderator der Familie. Ernenne vorher ein anderes Mitglied zum Moderator, sonst kann niemand mehr die Familie verwalten.'**
  String get accountDeleteSoleModerator;

  /// No description provided for @accountDeletePassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort zur Bestätigung'**
  String get accountDeletePassword;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Konto endgültig löschen'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleteBrowserIntro.
  ///
  /// In de, this message translates to:
  /// **'Die Löschung bestätigst du auf der Kontoseite deines Anbieters.'**
  String get accountDeleteBrowserIntro;

  /// No description provided for @accountDeleteBrowserWait.
  ///
  /// In de, this message translates to:
  /// **'Bestätige die Löschung auf der Seite des Anbieters, schließe sie (in der App über „Fertig“, im Browser einfach das Fenster) und kehre dann hierher zurück.'**
  String get accountDeleteBrowserWait;

  /// No description provided for @accountDeleteOpen.
  ///
  /// In de, this message translates to:
  /// **'Zur Löschseite'**
  String get accountDeleteOpen;

  /// No description provided for @accountDeleteOpenAgain.
  ///
  /// In de, this message translates to:
  /// **'Seite erneut öffnen'**
  String get accountDeleteOpenAgain;

  /// No description provided for @accountDeleteCheck.
  ///
  /// In de, this message translates to:
  /// **'Löschung prüfen'**
  String get accountDeleteCheck;

  /// No description provided for @accountDeleteStillActive.
  ///
  /// In de, this message translates to:
  /// **'Das Konto besteht noch. Schließe die Löschung auf der Seite des Anbieters ab.'**
  String get accountDeleteStillActive;

  /// No description provided for @accountDeleteNoBrowser.
  ///
  /// In de, this message translates to:
  /// **'Die Seite des Anbieters konnte nicht geöffnet werden.'**
  String get accountDeleteNoBrowser;

  /// No description provided for @chatOpening.
  ///
  /// In de, this message translates to:
  /// **'Einzelchat wird geöffnet …'**
  String get chatOpening;

  /// No description provided for @chatOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Einzelchat konnte nicht geöffnet werden. Bitte versuche es erneut.'**
  String get chatOpenFailed;

  /// No description provided for @chatBeforeJoin.
  ///
  /// In de, this message translates to:
  /// **'Ältere Nachrichten aus der Zeit vor deinem Beitritt sind nicht lesbar.'**
  String get chatBeforeJoin;

  /// No description provided for @errWrongPassword.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort stimmt nicht.'**
  String get errWrongPassword;

  /// No description provided for @syncSlow.
  ///
  /// In de, this message translates to:
  /// **'Das dauert länger als üblich. Prüfe die Internetverbindung oder versuche es erneut.'**
  String get syncSlow;

  /// No description provided for @eventTheme.
  ///
  /// In de, this message translates to:
  /// **'Thema'**
  String get eventTheme;

  /// No description provided for @eventThemeNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Thema'**
  String get eventThemeNone;

  /// No description provided for @eventThemeSemantics.
  ///
  /// In de, this message translates to:
  /// **'Thema {name}'**
  String eventThemeSemantics(String name);

  /// No description provided for @eventThemePrivateHint.
  ///
  /// In de, this message translates to:
  /// **'Privat: immer blau'**
  String get eventThemePrivateHint;

  /// No description provided for @eventTypeEventTheme.
  ///
  /// In de, this message translates to:
  /// **'Kalender-Themen'**
  String get eventTypeEventTheme;

  /// No description provided for @familyThemes.
  ///
  /// In de, this message translates to:
  /// **'Kalender-Themen'**
  String get familyThemes;

  /// No description provided for @familyThemesHint.
  ///
  /// In de, this message translates to:
  /// **'Themen geben geteilten Terminen eine Farbe, z. B. Lila für Schule.'**
  String get familyThemesHint;

  /// No description provided for @themesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Themen. Lege das erste an.'**
  String get themesEmpty;

  /// No description provided for @themeAdd.
  ///
  /// In de, this message translates to:
  /// **'Thema anlegen'**
  String get themeAdd;

  /// No description provided for @themeEdit.
  ///
  /// In de, this message translates to:
  /// **'Thema ändern'**
  String get themeEdit;

  /// No description provided for @themeName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get themeName;

  /// No description provided for @themeColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get themeColor;

  /// No description provided for @themeDelete.
  ///
  /// In de, this message translates to:
  /// **'Thema löschen'**
  String get themeDelete;

  /// No description provided for @themeDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ löschen? Geteilte Termine mit diesem Thema zeigen danach wieder ihre bisherige Farbe.'**
  String themeDeleteBody(String name);

  /// No description provided for @themeSaved.
  ///
  /// In de, this message translates to:
  /// **'Thema gespeichert.'**
  String get themeSaved;

  /// No description provided for @themeDeleted.
  ///
  /// In de, this message translates to:
  /// **'Thema gelöscht.'**
  String get themeDeleted;

  /// No description provided for @themeLimit.
  ///
  /// In de, this message translates to:
  /// **'Es sind höchstens {count} aktive Themen möglich.'**
  String themeLimit(int count);

  /// No description provided for @themeInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben (höchstens {count} Zeichen).'**
  String themeInvalid(int count);

  /// No description provided for @themeColorTeal.
  ///
  /// In de, this message translates to:
  /// **'Türkis'**
  String get themeColorTeal;

  /// No description provided for @themeColorPink.
  ///
  /// In de, this message translates to:
  /// **'Rosa'**
  String get themeColorPink;

  /// No description provided for @themeColorViolet.
  ///
  /// In de, this message translates to:
  /// **'Lila'**
  String get themeColorViolet;

  /// No description provided for @themeColorAmber.
  ///
  /// In de, this message translates to:
  /// **'Gelb'**
  String get themeColorAmber;

  /// No description provided for @themeColorGreen.
  ///
  /// In de, this message translates to:
  /// **'Grün'**
  String get themeColorGreen;

  /// No description provided for @themeColorOrange.
  ///
  /// In de, this message translates to:
  /// **'Orange'**
  String get themeColorOrange;

  /// No description provided for @themeColorRed.
  ///
  /// In de, this message translates to:
  /// **'Rot'**
  String get themeColorRed;

  /// No description provided for @themeColorSky.
  ///
  /// In de, this message translates to:
  /// **'Himmelblau'**
  String get themeColorSky;

  /// No description provided for @avatarTitle.
  ///
  /// In de, this message translates to:
  /// **'Avatar'**
  String get avatarTitle;

  /// No description provided for @avatarChange.
  ///
  /// In de, this message translates to:
  /// **'Avatar ändern'**
  String get avatarChange;

  /// No description provided for @avatarInitials.
  ///
  /// In de, this message translates to:
  /// **'Initialen (kein Avatar)'**
  String get avatarInitials;

  /// No description provided for @avatarNeedsModerator.
  ///
  /// In de, this message translates to:
  /// **'Ein Moderator muss die Avatar-Funktion für diese Familie erst freischalten. Das geschieht, sobald ein Moderator die App öffnet.'**
  String get avatarNeedsModerator;

  /// No description provided for @avatarLoading.
  ///
  /// In de, this message translates to:
  /// **'Avatar-Funktion wird geprüft …'**
  String get avatarLoading;

  /// No description provided for @avatarSelected.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählt'**
  String get avatarSelected;

  /// No description provided for @avatarPreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau'**
  String get avatarPreview;

  /// No description provided for @avatarPending.
  ///
  /// In de, this message translates to:
  /// **'Wird übernommen …'**
  String get avatarPending;

  /// No description provided for @avatarSaved.
  ///
  /// In de, this message translates to:
  /// **'Avatar gespeichert'**
  String get avatarSaved;

  /// No description provided for @avatarVisibility.
  ///
  /// In de, this message translates to:
  /// **'Alle Familienmitglieder sehen deinen Avatar, auch im Chat. Der Server sieht, welches der zwölf Symbole du gewählt hast: Diese Wahl ist nicht Ende-zu-Ende-verschlüsselt. Sie bleibt im Familienraum stehen, auch wenn du entfernt oder dein Konto gelöscht wird.'**
  String get avatarVisibility;

  /// No description provided for @avatarPreset01.
  ///
  /// In de, this message translates to:
  /// **'Pfote'**
  String get avatarPreset01;

  /// No description provided for @avatarPreset02.
  ///
  /// In de, this message translates to:
  /// **'Hase'**
  String get avatarPreset02;

  /// No description provided for @avatarPreset03.
  ///
  /// In de, this message translates to:
  /// **'Vogel'**
  String get avatarPreset03;

  /// No description provided for @avatarPreset04.
  ///
  /// In de, this message translates to:
  /// **'Blume'**
  String get avatarPreset04;

  /// No description provided for @avatarPreset05.
  ///
  /// In de, this message translates to:
  /// **'Baum'**
  String get avatarPreset05;

  /// No description provided for @avatarPreset06.
  ///
  /// In de, this message translates to:
  /// **'Segelboot'**
  String get avatarPreset06;

  /// No description provided for @avatarPreset07.
  ///
  /// In de, this message translates to:
  /// **'Fahrrad'**
  String get avatarPreset07;

  /// No description provided for @avatarPreset08.
  ///
  /// In de, this message translates to:
  /// **'Pizza'**
  String get avatarPreset08;

  /// No description provided for @avatarPreset09.
  ///
  /// In de, this message translates to:
  /// **'Eis'**
  String get avatarPreset09;

  /// No description provided for @avatarPreset10.
  ///
  /// In de, this message translates to:
  /// **'Musik'**
  String get avatarPreset10;

  /// No description provided for @avatarPreset11.
  ///
  /// In de, this message translates to:
  /// **'Fußball'**
  String get avatarPreset11;

  /// No description provided for @avatarPreset12.
  ///
  /// In de, this message translates to:
  /// **'Rakete'**
  String get avatarPreset12;

  /// No description provided for @eventTypeAvatar.
  ///
  /// In de, this message translates to:
  /// **'Avatar-Wahl'**
  String get eventTypeAvatar;

  /// Titel der eingebetteten Seite bei der Anmeldung (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Anmeldung beim Anbieter'**
  String get embeddedTitleSignIn;

  /// Titel der eingebetteten Seite für Kontoseiten und Captcha (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Seite des Anbieters'**
  String get embeddedTitlePage;

  /// Schaltfläche der eingebetteten Seite bei der Anmeldung: beendet den Versuch (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get embeddedCancel;

  /// Schaltfläche der eingebetteten Seite für Kontoseiten und Captcha: schließt die Seite (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get embeddedDone;

  /// Schaltfläche im Hinweis der eingebetteten Seite: lädt die zuletzt bekannte Seite neu (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Neu laden'**
  String get embeddedReload;

  /// Schaltfläche im Hinweis der eingebetteten Seite: öffnet dieselbe Seite im Browser bzw. in der Systemsitzung (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Im Browser fortsetzen'**
  String get embeddedContinueExternally;

  /// Tooltip des Schließen-Knopfs im Hinweis der eingebetteten Seite (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Hinweis schließen'**
  String get embeddedDismiss;

  /// Neutraler Hinweis über der eingebetteten Seite bei HTTP- oder Ladefehlern (#441, E-102); die Seite bleibt sichtbar.
  ///
  /// In de, this message translates to:
  /// **'Die Seite meldet ein Problem oder lässt sich nicht vollständig laden. Du kannst sie neu laden oder im Browser fortsetzen.'**
  String get embeddedProblem;

  /// Hinweis über der eingebetteten Seite, wenn der Schleifenschutz eine wiederholte Navigation blockierte (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Die Seite hat sich immer wieder selbst aufgerufen; die App hat das angehalten. Du kannst neu laden oder im Browser fortsetzen.'**
  String get embeddedLoopBlocked;

  /// Hinweis im Banner der eingebetteten Seite, wenn „Im Browser fortsetzen“ scheiterte (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Die Seite konnte nicht im Browser geöffnet werden.'**
  String get embeddedOpenFailed;

  /// Neutraler Hinweis, wenn der Host der eingebetteten Seite vom Anbieter der Anmeldung abweicht (z. B. Anmeldung über einen Fremdanbieter; #441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Diese Seite gehört zu einem anderen Anbieter: {host}'**
  String embeddedForeignHost(String host);

  /// Kurzer Hinweis, wenn die eingebettete Seite eine Navigation nicht erlaubte (z. B. http oder unbekanntes Schema; #441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Dieser Link wurde nicht geöffnet.'**
  String get embeddedBlocked;

  /// Beschriftung (Semantik) des Schloss-Symbols vor dem Host der eingebetteten Seite (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Verbindung über https'**
  String get embeddedSecure;

  /// Beschriftung (Semantik) der Ladeanzeige der eingebetteten Seite (#441, E-102).
  ///
  /// In de, this message translates to:
  /// **'Seite lädt'**
  String get embeddedLoading;

  /// No description provided for @anniversariesTitle.
  ///
  /// In de, this message translates to:
  /// **'Geburtstage'**
  String get anniversariesTitle;

  /// No description provided for @anniversariesTodayTitle.
  ///
  /// In de, this message translates to:
  /// **'Geburtstage und Gedenktage'**
  String get anniversariesTodayTitle;

  /// No description provided for @anniversariesHint.
  ///
  /// In de, this message translates to:
  /// **'Geburts- und Todestage von Personen, auch von Verwandten ohne Konto und von Verstorbenen. Alle Familienmitglieder sehen und ändern die Einträge.'**
  String get anniversariesHint;

  /// No description provided for @anniversariesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einträge. Lege den ersten an.'**
  String get anniversariesEmpty;

  /// No description provided for @anniversaryAdd.
  ///
  /// In de, this message translates to:
  /// **'Person anlegen'**
  String get anniversaryAdd;

  /// No description provided for @anniversaryEdit.
  ///
  /// In de, this message translates to:
  /// **'Eintrag ändern'**
  String get anniversaryEdit;

  /// No description provided for @anniversaryDelete.
  ///
  /// In de, this message translates to:
  /// **'Eintrag löschen'**
  String get anniversaryDelete;

  /// No description provided for @anniversaryDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ für alle Familienmitglieder löschen?'**
  String anniversaryDeleteBody(String name);

  /// No description provided for @anniversarySaved.
  ///
  /// In de, this message translates to:
  /// **'Eintrag gespeichert.'**
  String get anniversarySaved;

  /// No description provided for @anniversaryDeleted.
  ///
  /// In de, this message translates to:
  /// **'Eintrag gelöscht.'**
  String get anniversaryDeleted;

  /// No description provided for @anniversaryName.
  ///
  /// In de, this message translates to:
  /// **'Name der Person'**
  String get anniversaryName;

  /// No description provided for @anniversaryBirth.
  ///
  /// In de, this message translates to:
  /// **'Geburtsdatum'**
  String get anniversaryBirth;

  /// No description provided for @anniversaryDeath.
  ///
  /// In de, this message translates to:
  /// **'Todesdatum'**
  String get anniversaryDeath;

  /// No description provided for @anniversaryDay.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get anniversaryDay;

  /// No description provided for @anniversaryMonth.
  ///
  /// In de, this message translates to:
  /// **'Monat'**
  String get anniversaryMonth;

  /// No description provided for @anniversaryYear.
  ///
  /// In de, this message translates to:
  /// **'Jahr (optional)'**
  String get anniversaryYear;

  /// No description provided for @anniversaryDatesHint.
  ///
  /// In de, this message translates to:
  /// **'Beide Daten sind optional, mindestens eines ist nötig. Ohne Jahr wird kein Alter angezeigt.'**
  String get anniversaryDatesHint;

  /// No description provided for @anniversaryNameEmpty.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get anniversaryNameEmpty;

  /// No description provided for @anniversaryNeedDate.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens ein Datum angeben.'**
  String get anniversaryNeedDate;

  /// No description provided for @anniversaryDateInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein gültiges Datum angeben (Tag, Monat, optional Jahr).'**
  String get anniversaryDateInvalid;

  /// No description provided for @anniversaryDateFuture.
  ///
  /// In de, this message translates to:
  /// **'Das Datum darf nicht in der Zukunft liegen.'**
  String get anniversaryDateFuture;

  /// No description provided for @anniversaryDeathBeforeBirth.
  ///
  /// In de, this message translates to:
  /// **'Das Todesdatum darf nicht vor dem Geburtsdatum liegen.'**
  String get anniversaryDeathBeforeBirth;

  /// No description provided for @anniversaryInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte Name (höchstens {count} Zeichen) und gültige Daten angeben.'**
  String anniversaryInvalid(int count);

  /// No description provided for @anniversaryLimit.
  ///
  /// In de, this message translates to:
  /// **'Es sind höchstens {count} Personen möglich.'**
  String anniversaryLimit(int count);

  /// No description provided for @anniversaryBirthdayOf.
  ///
  /// In de, this message translates to:
  /// **'Geburtstag von {name}'**
  String anniversaryBirthdayOf(String name);

  /// No description provided for @anniversaryDeathdayOf.
  ///
  /// In de, this message translates to:
  /// **'Todestag von {name}'**
  String anniversaryDeathdayOf(String name);

  /// No description provided for @anniversaryBirthdayLabel.
  ///
  /// In de, this message translates to:
  /// **'Geburtstag'**
  String get anniversaryBirthdayLabel;

  /// No description provided for @anniversaryDeathdayLabel.
  ///
  /// In de, this message translates to:
  /// **'Todestag'**
  String get anniversaryDeathdayLabel;

  /// No description provided for @anniversaryWillBe.
  ///
  /// In de, this message translates to:
  /// **'wird {n}'**
  String anniversaryWillBe(int n);

  /// No description provided for @anniversaryCurrentAge.
  ///
  /// In de, this message translates to:
  /// **'{k, plural, =1{aktuell 1 Jahr} other{aktuell {k} Jahre}}'**
  String anniversaryCurrentAge(int k);

  /// No description provided for @anniversaryIsAge.
  ///
  /// In de, this message translates to:
  /// **'{n, plural, =1{1 Jahr} other{{n} Jahre}}'**
  String anniversaryIsAge(int n);

  /// No description provided for @anniversaryWouldBe.
  ///
  /// In de, this message translates to:
  /// **'wäre {n}'**
  String anniversaryWouldBe(int n);

  /// No description provided for @anniversaryNthDeathDay.
  ///
  /// In de, this message translates to:
  /// **'{n}. Todestag'**
  String anniversaryNthDeathDay(int n);

  /// No description provided for @anniversaryYearsAgo.
  ///
  /// In de, this message translates to:
  /// **'{k, plural, =1{vor 1 Jahr} other{vor {k} Jahren}}'**
  String anniversaryYearsAgo(int k);

  /// No description provided for @anniversaryToday.
  ///
  /// In de, this message translates to:
  /// **'heute'**
  String get anniversaryToday;

  /// No description provided for @anniversaryTomorrow.
  ///
  /// In de, this message translates to:
  /// **'morgen'**
  String get anniversaryTomorrow;

  /// No description provided for @anniversaryInDays.
  ///
  /// In de, this message translates to:
  /// **'{d, plural, =1{in 1 Tag} other{in {d} Tagen}}'**
  String anniversaryInDays(int d);

  /// No description provided for @calendarAnniversariesOnDay.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Geburts- oder Gedenktag} other{{count} Geburts- oder Gedenktage}}'**
  String calendarAnniversariesOnDay(int count);

  /// No description provided for @settingsAnniversaryLead.
  ///
  /// In de, this message translates to:
  /// **'Geburtstage anzeigen'**
  String get settingsAnniversaryLead;

  /// No description provided for @anniversaryLeadOption.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =0{Nur am Tag selbst} =1{1 Tag vorher} other{{days} Tage vorher}}'**
  String anniversaryLeadOption(int days);

  /// No description provided for @eventTypeBookMeta.
  ///
  /// In de, this message translates to:
  /// **'Kassenbuch: Stammdaten'**
  String get eventTypeBookMeta;

  /// No description provided for @eventTypeCashEntry.
  ///
  /// In de, this message translates to:
  /// **'Kassenbuch: Einträge'**
  String get eventTypeCashEntry;

  /// No description provided for @eventTypeAnniversary.
  ///
  /// In de, this message translates to:
  /// **'Geburts- und Gedenktage'**
  String get eventTypeAnniversary;

  /// No description provided for @serverStepTitle.
  ///
  /// In de, this message translates to:
  /// **'Anbieter wählen'**
  String get serverStepTitle;

  /// No description provided for @serverStepIntro.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto liegt bei einem Anbieter. Wähle den empfohlenen oder trage die Adresse eines anderen ein, zum Beispiel die eines eigenen Servers.'**
  String get serverStepIntro;

  /// No description provided for @serverStandardBody.
  ///
  /// In de, this message translates to:
  /// **'Öffentlicher Dienst, in wenigen Minuten eingerichtet.'**
  String get serverStandardBody;

  /// No description provided for @serverOtherTitle.
  ///
  /// In de, this message translates to:
  /// **'Anderer Anbieter oder eigener Server'**
  String get serverOtherTitle;

  /// No description provided for @serverOtherBody.
  ///
  /// In de, this message translates to:
  /// **'Du hast ein Konto bei einem anderen Anbieter oder betreibst einen eigenen Server.'**
  String get serverOtherBody;

  /// No description provided for @errServerUnsupportedStep.
  ///
  /// In de, this message translates to:
  /// **'Dieser Anbieter wird von FamilyNexus nicht unterstützt. Bitte gib die Adresse eines anderen ein.'**
  String get errServerUnsupportedStep;

  /// No description provided for @avatarPhotoSection.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Foto'**
  String get avatarPhotoSection;

  /// No description provided for @avatarPhotoChoose.
  ///
  /// In de, this message translates to:
  /// **'Foto wählen'**
  String get avatarPhotoChoose;

  /// No description provided for @avatarPhotoChange.
  ///
  /// In de, this message translates to:
  /// **'Foto ändern'**
  String get avatarPhotoChange;

  /// No description provided for @avatarPhotoRemove.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get avatarPhotoRemove;

  /// No description provided for @avatarPhotoRemoveConfirm.
  ///
  /// In de, this message translates to:
  /// **'Dein Foto verschwindet für alle Familienmitglieder. Danach erscheint wieder dein gewählter Avatar oder dein Anfangsbuchstabe.'**
  String get avatarPhotoRemoveConfirm;

  /// No description provided for @avatarPhotoNoticeTitle.
  ///
  /// In de, this message translates to:
  /// **'Foto als Avatar'**
  String get avatarPhotoNoticeTitle;

  /// No description provided for @avatarPhotoNoticeBody.
  ///
  /// In de, this message translates to:
  /// **'Alle Familienmitglieder sehen dieses Foto, auch im Chat. Es ist Ende-zu-Ende-verschlüsselt: Der Server sieht nur Chiffretext sowie Größe und Zeitpunkt, nicht das Bild. Moderatoren können ein Foto aus der Anzeige nehmen. Bei Kindern sollten Sorgeberechtigte einwilligen.'**
  String get avatarPhotoNoticeBody;

  /// No description provided for @avatarPhotoNoticeConfirm.
  ///
  /// In de, this message translates to:
  /// **'Verstanden, weiter'**
  String get avatarPhotoNoticeConfirm;

  /// No description provided for @avatarPhotoCropTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausschnitt wählen'**
  String get avatarPhotoCropTitle;

  /// No description provided for @avatarPhotoCropHint.
  ///
  /// In de, this message translates to:
  /// **'Verschiebe und zoome das Bild, bis der Ausschnitt passt. Das Foto wird quadratisch und klein gespeichert; Ortsangaben und Kameradaten werden nicht übernommen.'**
  String get avatarPhotoCropHint;

  /// No description provided for @avatarPhotoPreparing.
  ///
  /// In de, this message translates to:
  /// **'Bild wird vorbereitet …'**
  String get avatarPhotoPreparing;

  /// No description provided for @avatarPhotoSaved.
  ///
  /// In de, this message translates to:
  /// **'Foto gespeichert'**
  String get avatarPhotoSaved;

  /// No description provided for @avatarPhotoRemoved.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernt'**
  String get avatarPhotoRemoved;

  /// No description provided for @avatarPhotoPending.
  ///
  /// In de, this message translates to:
  /// **'Das Foto wird an die Familie gesendet, sobald eine Verbindung besteht.'**
  String get avatarPhotoPending;

  /// No description provided for @avatarPhotoErrFormat.
  ///
  /// In de, this message translates to:
  /// **'Dieses Format wird nicht unterstützt. Bitte JPEG, PNG oder WebP wählen.'**
  String get avatarPhotoErrFormat;

  /// No description provided for @avatarPhotoErrTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß (höchstens 15 MiB).'**
  String get avatarPhotoErrTooLarge;

  /// No description provided for @avatarPhotoErrPixels.
  ///
  /// In de, this message translates to:
  /// **'Das Bild hat zu viele Pixel. Bitte ein kleineres Bild wählen.'**
  String get avatarPhotoErrPixels;

  /// No description provided for @avatarPhotoErrDecode.
  ///
  /// In de, this message translates to:
  /// **'Das Bild lässt sich nicht lesen.'**
  String get avatarPhotoErrDecode;

  /// No description provided for @avatarPhotoErrShrink.
  ///
  /// In de, this message translates to:
  /// **'Das Bild lässt sich nicht klein genug speichern. Bitte ein anderes wählen.'**
  String get avatarPhotoErrShrink;

  /// No description provided for @avatarPhotoErrClock.
  ///
  /// In de, this message translates to:
  /// **'Die Uhr dieses Geräts geht falsch. Bitte Datum und Uhrzeit prüfen.'**
  String get avatarPhotoErrClock;

  /// No description provided for @avatarPhotoWasReset.
  ///
  /// In de, this message translates to:
  /// **'Dein Foto wurde von einem Moderator zurückgesetzt. Du kannst ein neues Foto wählen.'**
  String get avatarPhotoWasReset;

  /// No description provided for @familyResetPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto zurücksetzen'**
  String get familyResetPhoto;

  /// No description provided for @familyResetPhotoTitle.
  ///
  /// In de, this message translates to:
  /// **'Foto von {name} zurücksetzen?'**
  String familyResetPhotoTitle(String name);

  /// No description provided for @familyResetPhotoBody.
  ///
  /// In de, this message translates to:
  /// **'Das Foto wird für alle ausgeblendet. {name} kann danach ein neues Foto wählen.'**
  String familyResetPhotoBody(String name);

  /// No description provided for @familyResetPhotoDone.
  ///
  /// In de, this message translates to:
  /// **'Foto zurückgesetzt'**
  String get familyResetPhotoDone;

  /// No description provided for @accountDeleteRemovePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto zuerst entfernen'**
  String get accountDeleteRemovePhoto;

  /// No description provided for @eventTypeAvatarPhoto.
  ///
  /// In de, this message translates to:
  /// **'Avatar-Fotos'**
  String get eventTypeAvatarPhoto;

  /// No description provided for @eventTypeContactRecord.
  ///
  /// In de, this message translates to:
  /// **'Kontakte (Datensätze)'**
  String get eventTypeContactRecord;

  /// No description provided for @eventTypeMemberPolicy.
  ///
  /// In de, this message translates to:
  /// **'Sperren der Kontakte durch Moderatoren'**
  String get eventTypeMemberPolicy;

  /// No description provided for @cashTitle.
  ///
  /// In de, this message translates to:
  /// **'Kassenbuch'**
  String get cashTitle;

  /// No description provided for @cashTodayTitle.
  ///
  /// In de, this message translates to:
  /// **'Kassenbuch'**
  String get cashTodayTitle;

  /// No description provided for @cashOpen.
  ///
  /// In de, this message translates to:
  /// **'Öffnen'**
  String get cashOpen;

  /// No description provided for @cashTodayBook.
  ///
  /// In de, this message translates to:
  /// **'{title}: {amount} in diesem Monat'**
  String cashTodayBook(String title, String amount);

  /// No description provided for @cashTodayNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Kassenbuch.'**
  String get cashTodayNone;

  /// No description provided for @cashSettingsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Gemeinsame Ausgaben mit anderen Moderatoren, Ende-zu-Ende-verschlüsselt'**
  String get cashSettingsSubtitle;

  /// No description provided for @cashBooksEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Kassenbuch. Lege eines an oder warte auf eine Einladung.'**
  String get cashBooksEmpty;

  /// No description provided for @cashNewBook.
  ///
  /// In de, this message translates to:
  /// **'Neues Kassenbuch'**
  String get cashNewBook;

  /// No description provided for @cashNewBookTitleHint.
  ///
  /// In de, this message translates to:
  /// **'Name des Buchs'**
  String get cashNewBookTitleHint;

  /// No description provided for @cashNewBookCurrency.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get cashNewBookCurrency;

  /// No description provided for @cashCreate.
  ///
  /// In de, this message translates to:
  /// **'Anlegen'**
  String get cashCreate;

  /// No description provided for @cashBookMine.
  ///
  /// In de, this message translates to:
  /// **'Von dir'**
  String get cashBookMine;

  /// No description provided for @cashBookBy.
  ///
  /// In de, this message translates to:
  /// **'Von {name}'**
  String cashBookBy(String name);

  /// No description provided for @cashBookPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Der Name dieses Buchs ist noch nicht bekannt.'**
  String get cashBookPlaceholder;

  /// No description provided for @cashIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Verlauf unvollständig – Summen unter Vorbehalt'**
  String get cashIncomplete;

  /// No description provided for @cashBlocked.
  ///
  /// In de, this message translates to:
  /// **'Im Buch ist jemand, der nicht berechtigt ist. Gesendet wird erst, wenn der Ersteller das bereinigt hat. Deine Einträge bleiben gespeichert.'**
  String get cashBlocked;

  /// No description provided for @cashPending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag noch nicht gesendet} other{{count} Einträge noch nicht gesendet}}'**
  String cashPending(int count);

  /// No description provided for @cashInvitationsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladungen'**
  String get cashInvitationsTitle;

  /// No description provided for @cashInvitationText.
  ///
  /// In de, this message translates to:
  /// **'Einladung zum Kassenbuch von {name}'**
  String cashInvitationText(String name);

  /// No description provided for @cashAccept.
  ///
  /// In de, this message translates to:
  /// **'Annehmen'**
  String get cashAccept;

  /// No description provided for @cashDecline.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get cashDecline;

  /// No description provided for @cashAcceptConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladung annehmen?'**
  String get cashAcceptConfirmTitle;

  /// No description provided for @cashAcceptConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Alle Mitglieder des Buchs sehen alle Einträge und Bons. Möchtest du beitreten?'**
  String get cashAcceptConfirmBody;

  /// No description provided for @cashMonthTotal.
  ///
  /// In de, this message translates to:
  /// **'Summe: {amount}'**
  String cashMonthTotal(String amount);

  /// No description provided for @cashMonthPrev.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Monat'**
  String get cashMonthPrev;

  /// No description provided for @cashMonthNext.
  ///
  /// In de, this message translates to:
  /// **'Nächster Monat'**
  String get cashMonthNext;

  /// No description provided for @cashNoEntries.
  ///
  /// In de, this message translates to:
  /// **'Keine Einträge in diesem Monat.'**
  String get cashNoEntries;

  /// No description provided for @cashAddEntry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag hinzufügen'**
  String get cashAddEntry;

  /// No description provided for @cashEditEntry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag bearbeiten'**
  String get cashEditEntry;

  /// No description provided for @cashEntryDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get cashEntryDate;

  /// No description provided for @cashEntryStore.
  ///
  /// In de, this message translates to:
  /// **'Geschäft'**
  String get cashEntryStore;

  /// No description provided for @cashEntryAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get cashEntryAmount;

  /// No description provided for @cashEntryNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get cashEntryNote;

  /// No description provided for @cashEntryAmountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Betrag größer als 0 und höchstens 999.999,99 eingeben.'**
  String get cashEntryAmountInvalid;

  /// No description provided for @cashEntryStoreRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Geschäft eingeben.'**
  String get cashEntryStoreRequired;

  /// No description provided for @cashEntrySave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get cashEntrySave;

  /// No description provided for @cashEntryDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get cashEntryDelete;

  /// No description provided for @cashEntryDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Der Eintrag wird bei den Mitgliedern entfernt, sobald ihr Gerät ihn empfängt. Die Bon-Datei wird nach Möglichkeit gelöscht.'**
  String get cashEntryDeleteConfirm;

  /// No description provided for @cashDiscardTitle.
  ///
  /// In de, this message translates to:
  /// **'Änderungen verwerfen?'**
  String get cashDiscardTitle;

  /// No description provided for @cashDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get cashDiscard;

  /// No description provided for @cashKeepEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get cashKeepEditing;

  /// No description provided for @cashEntryBy.
  ///
  /// In de, this message translates to:
  /// **'von {name}'**
  String cashEntryBy(String name);

  /// No description provided for @cashEntryByMe.
  ///
  /// In de, this message translates to:
  /// **'von dir'**
  String get cashEntryByMe;

  /// No description provided for @cashEntrySemantics.
  ///
  /// In de, this message translates to:
  /// **'{store}, {amount}, {date}'**
  String cashEntrySemantics(String store, String amount, String date);

  /// No description provided for @cashReceipt.
  ///
  /// In de, this message translates to:
  /// **'Bon'**
  String get cashReceipt;

  /// No description provided for @cashReceiptAdd.
  ///
  /// In de, this message translates to:
  /// **'Foto hinzufügen'**
  String get cashReceiptAdd;

  /// No description provided for @cashReceiptReplace.
  ///
  /// In de, this message translates to:
  /// **'Foto ersetzen'**
  String get cashReceiptReplace;

  /// No description provided for @cashReceiptRemove.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get cashReceiptRemove;

  /// No description provided for @cashReceiptPrivacyTitle.
  ///
  /// In de, this message translates to:
  /// **'Foto des Bons'**
  String get cashReceiptPrivacyTitle;

  /// No description provided for @cashReceiptPrivacyBody.
  ///
  /// In de, this message translates to:
  /// **'Bons können Karten- oder Personendaten zeigen. Das Foto wird verkleinert, ohne Ortsangaben gespeichert und ist für alle Mitglieder des Buchs sichtbar.'**
  String get cashReceiptPrivacyBody;

  /// No description provided for @cashReceiptContinue.
  ///
  /// In de, this message translates to:
  /// **'Foto wählen'**
  String get cashReceiptContinue;

  /// No description provided for @cashReceiptMissing.
  ///
  /// In de, this message translates to:
  /// **'Bon nicht verfügbar'**
  String get cashReceiptMissing;

  /// No description provided for @cashReceiptInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bon konnte nicht geprüft werden'**
  String get cashReceiptInvalid;

  /// No description provided for @cashReceiptUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Bon momentan nicht abrufbar'**
  String get cashReceiptUnavailable;

  /// No description provided for @cashRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get cashRetry;

  /// No description provided for @cashReceiptPreparing.
  ///
  /// In de, this message translates to:
  /// **'Foto wird vorbereitet …'**
  String get cashReceiptPreparing;

  /// No description provided for @cashReceiptSemantics.
  ///
  /// In de, this message translates to:
  /// **'Foto des Bons'**
  String get cashReceiptSemantics;

  /// No description provided for @cashReceiptAttached.
  ///
  /// In de, this message translates to:
  /// **'Bon angehängt'**
  String get cashReceiptAttached;

  /// No description provided for @cashPhotoErrFormat.
  ///
  /// In de, this message translates to:
  /// **'Dieses Format wird nicht unterstützt. Bitte JPEG, PNG oder WebP wählen.'**
  String get cashPhotoErrFormat;

  /// No description provided for @cashPhotoErrTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß (höchstens 15 MiB).'**
  String get cashPhotoErrTooLarge;

  /// No description provided for @cashPhotoErrPixels.
  ///
  /// In de, this message translates to:
  /// **'Das Bild hat zu viele Pixel. Bitte ein kleineres Bild wählen.'**
  String get cashPhotoErrPixels;

  /// No description provided for @cashPhotoErrDecode.
  ///
  /// In de, this message translates to:
  /// **'Das Bild lässt sich nicht lesen.'**
  String get cashPhotoErrDecode;

  /// No description provided for @cashPhotoErrShrink.
  ///
  /// In de, this message translates to:
  /// **'Das Foto lässt sich nicht klein genug speichern (höchstens 1 MiB). Bitte ein anderes wählen.'**
  String get cashPhotoErrShrink;

  /// No description provided for @cashErrInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte die Eingaben prüfen.'**
  String get cashErrInvalid;

  /// No description provided for @cashErrLimit.
  ///
  /// In de, this message translates to:
  /// **'Das Limit für Einträge in diesem Buch ist erreicht.'**
  String get cashErrLimit;

  /// No description provided for @cashMembersTitle.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get cashMembersTitle;

  /// No description provided for @cashMemberJoined.
  ///
  /// In de, this message translates to:
  /// **'Beigetreten'**
  String get cashMemberJoined;

  /// No description provided for @cashMemberInvited.
  ///
  /// In de, this message translates to:
  /// **'Eingeladen'**
  String get cashMemberInvited;

  /// No description provided for @cashMemberCreator.
  ///
  /// In de, this message translates to:
  /// **'Ersteller'**
  String get cashMemberCreator;

  /// No description provided for @cashInvite.
  ///
  /// In de, this message translates to:
  /// **'Mitglied einladen'**
  String get cashInvite;

  /// No description provided for @cashInviteNone.
  ///
  /// In de, this message translates to:
  /// **'Keine weiteren Moderatoren zum Einladen.'**
  String get cashInviteNone;

  /// No description provided for @cashInviteConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} einladen?'**
  String cashInviteConfirmTitle(String name);

  /// No description provided for @cashInviteConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Alle Mitglieder des Buchs sehen alle Einträge und Bons. Neu Eingeladene sehen auch den bisherigen Verlauf. Wer entfernt wird, behält den bisherigen Stand.'**
  String get cashInviteConfirmBody;

  /// No description provided for @cashInviteAction.
  ///
  /// In de, this message translates to:
  /// **'Einladen'**
  String get cashInviteAction;

  /// No description provided for @cashRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get cashRemove;

  /// No description provided for @cashRemoveConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} aus dem Buch entfernen?'**
  String cashRemoveConfirm(String name);

  /// No description provided for @cashLeave.
  ///
  /// In de, this message translates to:
  /// **'Buch verlassen'**
  String get cashLeave;

  /// No description provided for @cashLeaveConfirm.
  ///
  /// In de, this message translates to:
  /// **'Möchtest du dieses Buch verlassen? Ungesendete Einträge gehen verloren. Du kannst nur mit einer neuen Einladung wieder beitreten.'**
  String get cashLeaveConfirm;

  /// No description provided for @cashCreatorCannotLeave.
  ///
  /// In de, this message translates to:
  /// **'Als Ersteller kannst du das Buch nicht verlassen. Du kannst aber Mitglieder entfernen.'**
  String get cashCreatorCannotLeave;

  /// No description provided for @cashBookGone.
  ///
  /// In de, this message translates to:
  /// **'Das Kassenbuch ist nicht mehr verfügbar.'**
  String get cashBookGone;

  /// No description provided for @cashLoading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get cashLoading;

  /// No description provided for @contactsGroupRequestTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppe: {name}'**
  String contactsGroupRequestTitle(String name);

  /// No description provided for @contactsGroupRequestFrom.
  ///
  /// In de, this message translates to:
  /// **'Eingeladen von {name}'**
  String contactsGroupRequestFrom(String name);

  /// No description provided for @contactsGroupInviterFamily.
  ///
  /// In de, this message translates to:
  /// **'Familie'**
  String get contactsGroupInviterFamily;

  /// No description provided for @contactsGroupInviterFamilyHint.
  ///
  /// In de, this message translates to:
  /// **'Ein Familienmitglied lädt dich in eine Gruppe außerhalb der Familie ein. Die Gruppe ist nicht Teil deiner Familie.'**
  String get contactsGroupInviterFamilyHint;

  /// No description provided for @contactsGroupInviterKnown.
  ///
  /// In de, this message translates to:
  /// **'Dein Kontakt'**
  String get contactsGroupInviterKnown;

  /// No description provided for @contactsGroupInviterPending.
  ///
  /// In de, this message translates to:
  /// **'Dieser Kontakt ist noch nicht bestätigt.'**
  String get contactsGroupInviterPending;

  /// No description provided for @contactsGroupInviterUnknown.
  ///
  /// In de, this message translates to:
  /// **'Du hast mit dieser Person noch keinen Kontakt.'**
  String get contactsGroupInviterUnknown;

  /// No description provided for @contactsGroupAcceptTitle.
  ///
  /// In de, this message translates to:
  /// **'Der Gruppe beitreten?'**
  String get contactsGroupAcceptTitle;

  /// No description provided for @contactsGroupAcceptBody.
  ///
  /// In de, this message translates to:
  /// **'Du trittst der Gruppe {name} bei, eingeladen von {id}. Alle Mitglieder (bis zu 50) sehen deinen Anzeigenamen und deine Benutzer-ID. Nachrichten in der Gruppe sind Ende-zu-Ende-verschlüsselt. Nachrichten aus der Zeit vor deiner Einladung kannst du nicht lesen, spätere schon.'**
  String contactsGroupAcceptBody(String name, String id);

  /// No description provided for @contactsGroupsTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppen'**
  String get contactsGroupsTitle;

  /// No description provided for @contactsGroupsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du bist in keiner Gruppe.'**
  String get contactsGroupsEmpty;

  /// No description provided for @contactsGroupNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Gruppe'**
  String get contactsGroupNew;

  /// No description provided for @contactsGroupName.
  ///
  /// In de, this message translates to:
  /// **'Name der Gruppe'**
  String get contactsGroupName;

  /// No description provided for @contactsGroupNameHint.
  ///
  /// In de, this message translates to:
  /// **'Der Name ist für die Server sichtbar.'**
  String get contactsGroupNameHint;

  /// No description provided for @contactsGroupNameCounter.
  ///
  /// In de, this message translates to:
  /// **'{count} von 60 Zeichen'**
  String contactsGroupNameCounter(int count);

  /// No description provided for @contactsGroupPick.
  ///
  /// In de, this message translates to:
  /// **'Wen möchtest du einladen?'**
  String get contactsGroupPick;

  /// No description provided for @contactsGroupPickNone.
  ///
  /// In de, this message translates to:
  /// **'Es gibt noch niemanden zum Einladen: nur bestätigte Kontakte und Familienmitglieder sind möglich. Die Gruppe kannst du trotzdem anlegen.'**
  String get contactsGroupPickNone;

  /// No description provided for @contactsGroupPickLimit.
  ///
  /// In de, this message translates to:
  /// **'Mehr als 49 Einladungen sind nicht möglich.'**
  String get contactsGroupPickLimit;

  /// No description provided for @contactsGroupLimitReached.
  ///
  /// In de, this message translates to:
  /// **'Du hast die Höchstzahl von 50 Gruppen erreicht.'**
  String get contactsGroupLimitReached;

  /// No description provided for @contactsGroupCreate.
  ///
  /// In de, this message translates to:
  /// **'Gruppe anlegen'**
  String get contactsGroupCreate;

  /// No description provided for @contactsGroupCreated.
  ///
  /// In de, this message translates to:
  /// **'Gruppe angelegt.'**
  String get contactsGroupCreated;

  /// No description provided for @contactsGroupInvitePartial.
  ///
  /// In de, this message translates to:
  /// **'{ok} von {total} eingeladen'**
  String contactsGroupInvitePartial(int ok, int total);

  /// No description provided for @contactsGroupInviteFailedFor.
  ///
  /// In de, this message translates to:
  /// **'{name}: {error}'**
  String contactsGroupInviteFailedFor(String name, String error);

  /// No description provided for @contactsGroupPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Alle Mitglieder sehen gegenseitig Anzeigenamen und Benutzer-ID, auch Familienmitglieder und Personen außerhalb der Familie voneinander.'**
  String get contactsGroupPrivacy;

  /// No description provided for @contactsGroupInviteWarnFamily.
  ///
  /// In de, this message translates to:
  /// **'{name} gehört zu deiner Familie; die anderen Mitglieder sehen ihren Namen und ihre Benutzer-ID.'**
  String contactsGroupInviteWarnFamily(String name);

  /// No description provided for @contactsGroupUnread.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 ungelesen} other{{count} ungelesen}}'**
  String contactsGroupUnread(int count);

  /// No description provided for @contactsGroupInfoTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppeninfo'**
  String get contactsGroupInfoTitle;

  /// No description provided for @contactsGroupMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get contactsGroupMembers;

  /// No description provided for @contactsGroupMembersIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Liste möglicherweise unvollständig'**
  String get contactsGroupMembersIncomplete;

  /// No description provided for @contactsGroupJoined.
  ///
  /// In de, this message translates to:
  /// **'Beigetreten'**
  String get contactsGroupJoined;

  /// No description provided for @contactsGroupInvited.
  ///
  /// In de, this message translates to:
  /// **'Eingeladen'**
  String get contactsGroupInvited;

  /// No description provided for @contactsGroupAdmin.
  ///
  /// In de, this message translates to:
  /// **'Admin'**
  String get contactsGroupAdmin;

  /// No description provided for @contactsGroupMe.
  ///
  /// In de, this message translates to:
  /// **'Ich'**
  String get contactsGroupMe;

  /// No description provided for @contactsGroupFamily.
  ///
  /// In de, this message translates to:
  /// **'Familie'**
  String get contactsGroupFamily;

  /// No description provided for @contactsGroupInvite.
  ///
  /// In de, this message translates to:
  /// **'Person einladen'**
  String get contactsGroupInvite;

  /// No description provided for @contactsGroupInviteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Einladen'**
  String get contactsGroupInviteConfirm;

  /// No description provided for @contactsGroupRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get contactsGroupRemove;

  /// No description provided for @contactsGroupRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'Mitglied entfernen?'**
  String get contactsGroupRemoveTitle;

  /// No description provided for @contactsGroupRemoveBody.
  ///
  /// In de, this message translates to:
  /// **'{name} liest danach keine neuen Nachrichten der Gruppe mehr. Ältere Nachrichten bleiben für die Person lesbar. Die Person wird nicht blockiert.'**
  String contactsGroupRemoveBody(String name);

  /// No description provided for @contactsGroupRemoved.
  ///
  /// In de, this message translates to:
  /// **'Mitglied entfernt.'**
  String get contactsGroupRemoved;

  /// No description provided for @contactsGroupMakeAdmin.
  ///
  /// In de, this message translates to:
  /// **'Zum Admin machen'**
  String get contactsGroupMakeAdmin;

  /// No description provided for @contactsGroupRevokeAdmin.
  ///
  /// In de, this message translates to:
  /// **'Admin entziehen'**
  String get contactsGroupRevokeAdmin;

  /// No description provided for @contactsGroupAdminTitle.
  ///
  /// In de, this message translates to:
  /// **'Admin-Rolle ändern?'**
  String get contactsGroupAdminTitle;

  /// No description provided for @contactsGroupAdminBody.
  ///
  /// In de, this message translates to:
  /// **'Admins können Mitglieder einladen und entfernen. Die Rolle von {name} ändern?'**
  String contactsGroupAdminBody(String name);

  /// No description provided for @contactsGroupLeave.
  ///
  /// In de, this message translates to:
  /// **'Gruppe verlassen'**
  String get contactsGroupLeave;

  /// No description provided for @contactsGroupLeaveTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppe verlassen?'**
  String get contactsGroupLeaveTitle;

  /// No description provided for @contactsGroupLeaveBody.
  ///
  /// In de, this message translates to:
  /// **'Du liest danach keine neuen Nachrichten dieser Gruppe mehr. Zurück kommst du nur mit einer neuen Einladung.'**
  String get contactsGroupLeaveBody;

  /// No description provided for @contactsGroupLeaveLastAdmin.
  ///
  /// In de, this message translates to:
  /// **'Du bist der letzte Admin. Danach hat die Gruppe keinen Admin mehr, und niemand kann Mitglieder einladen oder entfernen.'**
  String get contactsGroupLeaveLastAdmin;

  /// No description provided for @contactsGroupMemberUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Nicht erreichbar: liest neue Nachrichten nicht mit'**
  String get contactsGroupMemberUnreachable;

  /// No description provided for @contactsGroupMemberIdentityChanged.
  ///
  /// In de, this message translates to:
  /// **'Der Sicherheitsschlüssel von {name} hat sich geändert.'**
  String contactsGroupMemberIdentityChanged(String name);

  /// No description provided for @contactsGroupGone.
  ///
  /// In de, this message translates to:
  /// **'Gruppe nicht mehr verfügbar'**
  String get contactsGroupGone;

  /// No description provided for @contactsGroupAcceptChangeFamilyNote.
  ///
  /// In de, this message translates to:
  /// **'Zeigt ein anderes deiner Geräte diese Änderung auch an, bestätige sie dort ebenfalls.'**
  String get contactsGroupAcceptChangeFamilyNote;

  /// No description provided for @contactsGroupLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Mitglieder konnten nicht geladen werden.'**
  String get contactsGroupLoadFailed;

  /// No description provided for @chatGroupInfo.
  ///
  /// In de, this message translates to:
  /// **'Gruppeninfo'**
  String get chatGroupInfo;

  /// No description provided for @chatGroupMembers.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Mitglied} other{{count} Mitglieder}}'**
  String chatGroupMembers(int count);

  /// No description provided for @chatGroupLockTooBig.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: Die Gruppe hat mehr als 50 Mitglieder.'**
  String get chatGroupLockTooBig;

  /// No description provided for @chatGroupLockSizeUnknown.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: Die Größe der Gruppe ist noch nicht bekannt.'**
  String get chatGroupLockSizeUnknown;

  /// No description provided for @chatGroupLockUnencrypted.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: Die Gruppe ist nicht verschlüsselt.'**
  String get chatGroupLockUnencrypted;

  /// No description provided for @chatGroupLockRule.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: Die Beitrittsregel der Gruppe wurde geändert.'**
  String get chatGroupLockRule;

  /// No description provided for @chatGroupLockHistory.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: Neue Mitglieder sehen ältere Nachrichten der Gruppe.'**
  String get chatGroupLockHistory;

  /// No description provided for @chatGroupLockNoMembers.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: In der Gruppe ist noch niemand. Lade zuerst jemanden ein.'**
  String get chatGroupLockNoMembers;

  /// No description provided for @chatGroupLockBusy.
  ///
  /// In de, this message translates to:
  /// **'Senden gesperrt: Die Gruppe wird gerade aktualisiert.'**
  String get chatGroupLockBusy;

  /// No description provided for @groupBlockHint.
  ///
  /// In de, this message translates to:
  /// **'Du bleibst in der Gruppe. Nachrichten von {name} werden bei dir ausgeblendet; die Person erfährt nichts davon.'**
  String groupBlockHint(String name);

  /// No description provided for @groupBlockLocalHint.
  ///
  /// In de, this message translates to:
  /// **'Die Blockierung gilt in der ganzen App und wird unter Einstellungen → Blockierte Mitglieder aufgehoben.'**
  String get groupBlockLocalHint;

  /// No description provided for @groupBlockFamilyHint.
  ///
  /// In de, this message translates to:
  /// **'{name} gehört zu deiner Familie. Die Blockierung gilt in der ganzen App, auch im Familienchat, und wird unter Einstellungen → Blockierte Mitglieder aufgehoben.'**
  String groupBlockFamilyHint(String name);

  /// No description provided for @contactsGroupOpenChat.
  ///
  /// In de, this message translates to:
  /// **'Gespräch öffnen'**
  String get contactsGroupOpenChat;

  /// No description provided for @chatThreadGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe außerhalb der Familie: {title}'**
  String chatThreadGroup(String title);

  /// No description provided for @chatGroupBanner.
  ///
  /// In de, this message translates to:
  /// **'Gruppe außerhalb der Familie: {name}. Termine, Listen und Online-Status werden hier nicht geteilt.'**
  String chatGroupBanner(String name);

  /// No description provided for @chatGroupUnreachable.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Mitglied liest neue Nachrichten nicht mit} other{{count} Mitglieder lesen neue Nachrichten nicht mit}}'**
  String chatGroupUnreachable(int count);

  /// No description provided for @chatGroupIdentityChanged.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Bei 1 Mitglied hat sich der Sicherheitsschlüssel geändert} other{Bei {count} Mitgliedern hat sich der Sicherheitsschlüssel geändert}}'**
  String chatGroupIdentityChanged(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'FamilyNexus';

  @override
  String get tabToday => 'Heute';

  @override
  String get tabCalendar => 'Kalender';

  @override
  String get tabChat => 'Chat';

  @override
  String get tabCalendarAndChat => 'Kalender und Chat';

  @override
  String get tabFamily => 'Familie';

  @override
  String get tabSettings => 'Einstellungen';

  @override
  String get emptyToday =>
      'Noch keine Termine. Sobald Termine anstehen, erscheinen sie hier.';

  @override
  String get emptyCalendar => 'Der Kalender ist noch leer.';

  @override
  String get emptyChat => 'Noch keine Nachrichten.';

  @override
  String get emptyFamily => 'Es ist noch keine Familie eingerichtet.';

  @override
  String get settingsSectionDisplay => 'Darstellung';

  @override
  String get settingsSectionPrivacy => 'Datenschutz';

  @override
  String get settingsShareApp => 'App teilen';

  @override
  String get settingsShareAppHint =>
      'Kopiert den Link zum Store-Eintrag, damit du ihn weitergeben kannst. Es werden keine Familiendaten geteilt.';

  @override
  String get settingsShareAppText =>
      'Ich nutze FamilyNexus, den Familienplaner mit Kalender, Chat und Einkaufsliste. Hier gibt es die App:';

  @override
  String get settingsShareAppCopied => 'Link kopiert';

  @override
  String get settingsRateApp => 'App bewerten';

  @override
  String get settingsRateAppHint => 'Öffnet den Eintrag im Play Store.';

  @override
  String get settingsRateAppFailed =>
      'Der Store-Eintrag konnte nicht geöffnet werden.';

  @override
  String tourStepOf(int step, int total) {
    return 'Schritt $step von $total';
  }

  @override
  String get tourNext => 'Weiter';

  @override
  String get tourBack => 'Zurück';

  @override
  String get tourSkip => 'Überspringen';

  @override
  String get tourDone => 'Los geht’s';

  @override
  String get tourCalendarTitle => 'Kalender';

  @override
  String get tourCalendarBody =>
      'Trage Termine ein, teile sie mit der Familie oder halte sie privat. „Heute“ zeigt dir, was als Nächstes ansteht.';

  @override
  String get tourChatTitle => 'Chat';

  @override
  String get tourChatBody =>
      'Schreibe der ganzen Familie oder einzelnen Mitgliedern. Termine lassen sich im Chat teilen und direkt zu- oder absagen.';

  @override
  String get tourShoppingTitle => 'Einkauf';

  @override
  String get tourShoppingBody =>
      'Eine gemeinsame Einkaufsliste für alle, auch ohne Netz. Abhaken, ergänzen, erledigt: Jeder sieht den aktuellen Stand.';

  @override
  String get settingsTourRestart => 'Einführung erneut ansehen';

  @override
  String get settingsSectionAbout => 'Über die App';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get languageSystem => 'Gerätesprache';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsTheme => 'Design';

  @override
  String get themeSystem => 'Wie Gerät';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeLight => 'Hell';

  @override
  String get settingsReduceEffects => 'Effekte reduzieren';

  @override
  String get settingsReduceEffectsHint =>
      'Weniger Unschärfe und Leuchten, deckendere Flächen.';

  @override
  String get settingsRestoreLastChat => 'Letztes Gespräch wieder öffnen';

  @override
  String get settingsRestoreLastChatHint =>
      'Öffnet im Chat-Tab das zuletzt offene Gespräch statt der Liste. Wird nur auf diesem Gerät gemerkt und beim Abmelden gelöscht.';

  @override
  String get settingsSecureScreen => 'Bildschirmschutz';

  @override
  String get settingsSecureScreenHint =>
      'Blockiert Screenshots und verbirgt die App in der Übersicht.';

  @override
  String get settingsSecureScreenHintIos =>
      'Verdeckt die App im App-Umschalter und bei Bildschirmaufnahmen. Einzelne Screenshots lassen sich unter iOS nicht verhindern.';

  @override
  String get settingsSecureScreenHintWindows =>
      'Nimmt die App von Screenshots, Bildschirmaufnahmen und Bildschirmfreigaben aus.';

  @override
  String get settingsLicense => 'Lizenz: AGPL-3.0-or-later';

  @override
  String get settingsNoTelemetry =>
      'Keine Telemetrie, keine Werbung, keine Analyse.';

  @override
  String get loading => 'Lädt …';

  @override
  String get errorGeneric => 'Etwas ist schiefgelaufen.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get homeOpenFailed =>
      'Deine Familiendaten konnten nicht geöffnet werden. Prüfe den freien Speicherplatz und versuche es erneut. Deine Daten bleiben auf dem Gerät.';

  @override
  String get startupFailedTitle => 'Lokale Daten nicht lesbar';

  @override
  String get startupFailedBody =>
      'Die verschlüsselte Datenbank konnte nicht geöffnet werden, zum Beispiel weil der Schlüssel des Geräts nicht mehr verfügbar ist. Aus Sicherheitsgründen wurde nichts verändert. Du kannst die lokalen Daten zurücksetzen und neu einrichten; Daten auf dem Server und anderen Geräten bleiben erhalten.';

  @override
  String get startupSessionLostTitle => 'Anmeldung nicht wiederhergestellt';

  @override
  String get startupSessionLostBody =>
      'Deine Anmeldung auf diesem Gerät konnte nicht geladen werden. Deine Familiendaten bleiben auf dem Gerät. Tippe auf „Erneut versuchen“ und melde dich gegebenenfalls neu an.';

  @override
  String get startupRetry => 'Erneut versuchen';

  @override
  String get startupReset => 'Lokale Daten zurücksetzen';

  @override
  String get startupResetConfirmTitle => 'Lokale Daten wirklich löschen?';

  @override
  String get startupResetConfirmBody =>
      'Alle Daten dieser App auf diesem Gerät werden unwiderruflich gelöscht.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get next => 'Weiter';

  @override
  String get back => 'Zurück';

  @override
  String get done => 'Fertig';

  @override
  String get save => 'Speichern';

  @override
  String get close => 'Schließen';

  @override
  String onbStep(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String get onbTitleLanguage => 'Willkommen bei FamilyNexus';

  @override
  String get onbIntro =>
      'Kalender und Chat für deine Familie – privat und verschlüsselt. Keine Werbung, keine Datensammelei.';

  @override
  String get onbPoint1 => 'Keine Telemetrie, keine Werbung, keine Analyse.';

  @override
  String get onbPoint2 =>
      'Chat und geteilte Termine sind Ende-zu-Ende-verschlüsselt.';

  @override
  String get onbPoint3 =>
      'Private Termine siehst nur du; zwischen deinen eigenen Geräten werden sie verschlüsselt abgeglichen.';

  @override
  String get serverUrlInvalid => 'Bitte eine gültige https-Adresse eingeben.';

  @override
  String serverOperator(String name) {
    return 'Betreiber: $name';
  }

  @override
  String get serverNoPassword =>
      'Bei diesem Anbieter ist keine Anmeldung mit Passwort möglich.';

  @override
  String get serverMetadataNote =>
      'Der Server sieht keine Inhalte, aber Metadaten wie wer wann mit wem schreibt, die Wahl deines Avatars (eines von zwölf Symbolen, als Raumzustand nicht Ende-zu-Ende-verschlüsselt), Größe und Zeitpunkt eines Avatar-Fotos (das Foto selbst ist verschlüsselt) sowie Raum- und Profilnamen (etwa den Familiennamen). Ein eigener Server bestimmt, wer sie sieht – er beseitigt sie nicht.';

  @override
  String get onbTitleAccount => 'Anmelden';

  @override
  String get accountUsername => 'Benutzername';

  @override
  String get accountUserId => 'Benutzer-ID';

  @override
  String get accountPassword => 'Passwort';

  @override
  String get accountLogin => 'Anmelden';

  @override
  String get accountLoggingIn => 'Melde an …';

  @override
  String get onbTitleFamily => 'Familie';

  @override
  String get familyName => 'Name der Familie';

  @override
  String get familyCreate => 'Familie gründen';

  @override
  String get familyCreating => 'Lege an …';

  @override
  String get familyCreateHint =>
      'Du wirst Moderator. Lade später einen zweiten Moderator ein, damit die Familie bei Geräteverlust handlungsfähig bleibt.';

  @override
  String get familyMinorsNote =>
      'Kinder können Mitglied werden. Bitte hole dafür die Einwilligung der Sorgeberechtigten ein.';

  @override
  String get familyRoleModerator => 'Moderator';

  @override
  String get familyRoleMember => 'Mitglied';

  @override
  String get familyMembers => 'Mitglieder';

  @override
  String get familySecondModerator =>
      'Empfehlung: Ernenne einen zweiten Moderator.';

  @override
  String get statusInvited => 'Eingeladen';

  @override
  String get statusRequested => 'Anfrage';

  @override
  String get errInvalidCredentials =>
      'Benutzername oder Passwort stimmen nicht.';

  @override
  String get errServerUnreachable =>
      'Server nicht erreichbar. Prüfe die Verbindung.';

  @override
  String get errServerUnsupported =>
      'Dieser Anbieter wird von FamilyNexus nicht unterstützt. Bitte wähle unter „Erweitert“ einen anderen.';

  @override
  String get errPeerNotReachable =>
      'Diese Person muss in ihrer App die Sicherheitsprüfung einrichten, bevor ihr euch schreiben könnt.';

  @override
  String get errGroupNoOtherMembers =>
      'In dieser Gruppe ist noch niemand. Lade zuerst jemanden ein.';

  @override
  String get errGroupBusy =>
      'Die Gruppe wird gerade aktualisiert. Bitte warte einen Moment.';

  @override
  String get errGroupFull =>
      'Die Gruppe ist voll: Sie hat höchstens 50 Mitglieder, eingeladene mitgezählt.';

  @override
  String get contactsTitle => 'Kontakte';

  @override
  String get contactsSettingsSubtitle =>
      'Chats mit Personen außerhalb der Familie';

  @override
  String get contactsIntroTitle => 'Kontakte einschalten?';

  @override
  String get contactsIntroBody =>
      'Mit Kontakten kannst du mit Personen außerhalb deiner Familie schreiben, auf jedem Matrix-Server.\n\nWas sich ändert:\n• Nachrichten sind Ende-zu-Ende verschlüsselt. Wer mit wem schreibt, sehen aber dein Server und der Server der anderen Person.\n• Termine, Listen, Zusagen und Online-Status werden nie mit Kontakten geteilt.\n• Die andere Person sieht deinen Anzeigenamen und deine Benutzer-ID.\n• „Prüfen“ fragt deinen Server und den Server der gesuchten Person. Beide erfahren so, wen du suchst. Es sind höchstens 20 Prüfungen je Stunde möglich.\n• Die Liste deiner Kontakte und diese Einstellung liegen verschlüsselt im privaten Raum deines Kontos und gelten auf allen deinen Geräten.\n• Ausschalten löscht nichts: Der Bereich wird verborgen und neue Anfragen werden ignoriert.\n• Die App prüft kein Alter.';

  @override
  String get contactsTurnOn => 'Kontakte einschalten';

  @override
  String get contactsTurnOff => 'Kontakte ausschalten';

  @override
  String get contactsTurnOffTitle => 'Kontakte ausschalten?';

  @override
  String get contactsTurnOffBody =>
      'Der Bereich und neue Anfragen werden verborgen. Es wird nichts gelöscht.';

  @override
  String get contactsRequestsTitle => 'Anfragen';

  @override
  String contactsRequestFrom(String name) {
    return '$name möchte dir schreiben';
  }

  @override
  String contactsRequestsMore(int count) {
    return 'Weitere Anfragen: $count';
  }

  @override
  String get contactsAccept => 'Annehmen';

  @override
  String get contactsDecline => 'Ablehnen';

  @override
  String get contactsBlock => 'Blockieren';

  @override
  String get contactsAcceptTitle => 'Anfrage annehmen?';

  @override
  String contactsAcceptBody(String name, String id) {
    return '$name kann dir dann schreiben und sieht deinen Anzeigenamen und deine Benutzer-ID.\n\nAnfrage von: $id';
  }

  @override
  String get contactsBlockTitle => 'Blockieren?';

  @override
  String contactsBlockBody(String name, String id) {
    return '$name wird ausgeblendet und erfährt nichts davon. Benutzer-ID: $id';
  }

  @override
  String get contactsListTitle => 'Deine Kontakte';

  @override
  String get contactsListEmpty => 'Noch keine Kontakte.';

  @override
  String get contactsAdd => 'Kontakt hinzufügen';

  @override
  String get contactsMyId => 'Meine Benutzer-ID';

  @override
  String get contactsCopy => 'Kopieren';

  @override
  String get contactsCopied => 'Benutzer-ID kopiert';

  @override
  String get contactsStateWaiting => 'Wartet auf Annahme';

  @override
  String get contactsStateConfirmed => 'Bestätigt';

  @override
  String get contactsStateNotSent => 'Noch nicht gesendet';

  @override
  String get contactsStateSearching => 'Gespräch wird gesucht';

  @override
  String get contactsStateBlocked => 'Blockiert';

  @override
  String get contactsRetry => 'Erneut senden';

  @override
  String get contactsRetryWait =>
      'Bitte kurz warten, bevor du es erneut sendest.';

  @override
  String get contactsRemove => 'Entfernen';

  @override
  String get contactsRemoveTitle => 'Kontakt entfernen?';

  @override
  String contactsRemoveBody(String name, String id) {
    return 'Du verlässt das Gespräch mit $name. Benutzer-ID: $id';
  }

  @override
  String get contactsUnblock => 'Entsperren';

  @override
  String get contactsUnblockLocal => 'Blockierung aufheben';

  @override
  String get contactsAddTitle => 'Kontakt hinzufügen';

  @override
  String get contactsAddHint => '@name:server oder matrix.to-Link';

  @override
  String get contactsCheck => 'Prüfen';

  @override
  String get contactsCheckAgain => 'Erneut prüfen';

  @override
  String get contactsCheckPrivacy =>
      'Beim Prüfen werden dein Server und der Server der gesuchten Person gefragt. Beide erfahren, wen du suchst.';

  @override
  String get contactsFoundTitle => 'Gefunden';

  @override
  String contactsFoundName(String name) {
    return 'Name: $name';
  }

  @override
  String contactsFoundId(String id) {
    return 'Benutzer-ID: $id';
  }

  @override
  String get contactsAddConfirm => 'Hinzufügen';

  @override
  String get contactsAdded =>
      'Anfrage gesendet. Das Gespräch beginnt, sobald die Person beitritt.';

  @override
  String get contactsCheckInvalid =>
      'Das ist keine gültige Benutzer-ID. Sie sieht so aus: @name:server.';

  @override
  String get contactsCheckSelf => 'Das ist deine eigene Benutzer-ID.';

  @override
  String get contactsCheckDuplicate =>
      'Diese Person ist schon in deiner Liste.';

  @override
  String get contactsCheckBlockedRecord =>
      'Diese Person ist blockiert. Entsperre sie zuerst in der Liste.';

  @override
  String get contactsCheckBlockedLocal =>
      'Diese Person ist auf diesem Gerät blockiert.';

  @override
  String get contactsCheckFamily =>
      'Das ist ein Mitglied deiner Familie. Schreibe der Person über den Chat der Familie.';

  @override
  String get contactsCheckFamilyPending =>
      'Diese Person ist in deine Familie eingeladen oder möchte beitreten, gehört aber noch nicht dazu. Als Kontakt kannst du sie nicht hinzufügen.';

  @override
  String get contactsCheckNotFound =>
      'Dieses Konto wurde nicht gefunden. Prüfe die Schreibweise.';

  @override
  String get contactsCheckNotReachable =>
      'Diese Person muss in ihrer App die Sicherheitsprüfung einrichten, bevor ihr euch schreiben könnt.';

  @override
  String get contactsCheckIdentity =>
      'Der Sicherheitsschlüssel dieser Person hat sich geändert. Du kannst sie trotzdem hinzufügen; schreiben kannst du erst, nachdem du die Änderung geprüft und akzeptiert hast.';

  @override
  String get contactsCheckUnknown =>
      'Die Person konnte gerade nicht geprüft werden. Bitte später erneut prüfen.';

  @override
  String get contactsCheckRateLimited =>
      'Zu viele Prüfungen (höchstens 20 je Stunde). Bitte später erneut versuchen.';

  @override
  String get contactsCheckNotReady =>
      'Das ist gerade nicht möglich (die Familie wird noch geladen oder die Person ist gesperrt). Bitte kurz warten und erneut versuchen.';

  @override
  String get contactsLoading => 'Kontakte werden geladen';

  @override
  String get contactErrInvalid => 'Die Angabe ist ungültig.';

  @override
  String get contactErrNotAllowed => 'Das ist nicht erlaubt.';

  @override
  String get contactErrNotFound => 'Der Kontakt wurde nicht gefunden.';

  @override
  String get contactErrLimit => 'Die Grenze für Kontakte ist erreicht.';

  @override
  String get contactErrDuplicate => 'Diese Person ist schon in deiner Liste.';

  @override
  String get familyContactsBlock => 'Kontakte außerhalb der Familie sperren';

  @override
  String get familyContactsAllow => 'Kontakte außerhalb der Familie erlauben';

  @override
  String familyContactsBlockTitle(String name) {
    return 'Kontakte für $name sperren?';
  }

  @override
  String familyContactsBlockBody(String name) {
    return '$name sieht den Grund: Ein Moderator der Familie hat Kontakte außerhalb der Familie gesperrt. Chats, Gruppen und Anfragen mit anderen Personen verschwinden dann in der App von $name. Nichts wird gelöscht, und Aufheben stellt alles wieder her.\n\nDie Sperre gilt nur in dieser App und nur, solange $name in dieser Familie ist. Mit einem anderen Matrix-Programm lässt sich das Konto weiter nutzen.\n\nDie App prüft kein Alter; Moderatoren entscheiden je Mitglied.';
  }

  @override
  String familyContactsAllowTitle(String name) {
    return 'Kontakte für $name erlauben?';
  }

  @override
  String familyContactsAllowBody(String name) {
    return '$name kann Kontakte außerhalb der Familie dann wieder einschalten und nutzen. Bestehende Chats und Gruppen erscheinen wieder.';
  }

  @override
  String get familyContactsBlockedBadge => 'Kontakte gesperrt';

  @override
  String get contactsLockedTitle => 'Kontakte sind gesperrt';

  @override
  String get contactsLockedBody =>
      'Ein Moderator deiner Familie hat Kontakte außerhalb der Familie für dich gesperrt. Chats und Gruppen mit anderen Personen sind ausgeblendet; nichts wurde gelöscht. Sprich mit einem Moderator.';

  @override
  String get contactErrStale =>
      'Ein anderer Moderator hat diese Einstellung inzwischen geändert. Bitte versuche es noch einmal.';

  @override
  String get contactErrSenderChanged =>
      'Die Einladung kommt inzwischen von einer anderen Person. Bitte prüfe sie noch einmal.';

  @override
  String contactsNotYourFamily(String id) {
    return 'Nicht deine Familie: $id';
  }

  @override
  String get contactsConfirmNotFamily =>
      'Ich weiß, dass das nicht meine Familie ist';

  @override
  String get chatScopeFamily => 'Familie';

  @override
  String get chatScopeContacts => 'Kontakte';

  @override
  String chatScopeLabel(String name, int count) {
    return '$name, $count ungelesen';
  }

  @override
  String chatOutsideBanner(String name) {
    return 'Außerhalb der Familie: $name. Termine, Listen und Online-Status werden hier nicht geteilt.';
  }

  @override
  String get chatContactOpening => 'Gespräch wird geöffnet';

  @override
  String get chatContactOpenFailed =>
      'Das Gespräch konnte nicht geöffnet werden.';

  @override
  String get chatContactRetry => 'Erneut versuchen';

  @override
  String get chatContactWaiting =>
      'Wartet auf Annahme. Du kannst schreiben, sobald die Person beigetreten ist.';

  @override
  String get contactsAddAnyway => 'Trotzdem hinzufügen';

  @override
  String get contactsAddAnywayTitle => 'Trotzdem hinzufügen?';

  @override
  String contactsAddAnywayBody(String name, String id) {
    return 'Der Sicherheitsschlüssel von $name ($id) hat sich geändert oder wurde von der App gesperrt. Das kann ein neues Gerät sein, aber auch ein Angriff.\n\nEs entsteht ein Gespräch. Schreiben kannst du erst, nachdem du die Person geprüft (z. B. per Emoji-Vergleich) und die Änderung akzeptiert hast.';
  }

  @override
  String get contactsHomeNoFamily =>
      'Du nutzt die App ohne Familie. Hier gibt es nur Kontakte, keine Termine, Einkäufe oder Familienchat.';

  @override
  String get contactsHomeSetupFamily => 'Familie gründen oder beitreten';

  @override
  String get contactsHomeInviteTitle => 'Einladung in eine Familie';

  @override
  String contactsHomeInviteBody(String name, String inviter) {
    return '„$name“, eingeladen von $inviter. Angenommen wird sie nur in der Einrichtung, nicht hier.';
  }

  @override
  String get contactsHomeInviteAction => 'Einrichtung öffnen';

  @override
  String get contactsHomeJoinPending =>
      'Deine Beitrittsanfrage wartet auf Bestätigung. Mehr dazu in der Einrichtung.';

  @override
  String get contactsHomeJoinRejected =>
      'Deine Beitrittsanfrage wurde abgelehnt. Mehr dazu in der Einrichtung.';

  @override
  String contactsHomeRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Kontaktanfragen',
      one: '1 neue Kontaktanfrage',
    );
    return '$_temp0';
  }

  @override
  String get contactsHomeRequestsAction => 'Anfragen ansehen';

  @override
  String get contactsHomeAdd => 'Kontakt hinzufügen';

  @override
  String get contactsHomeSettings => 'Einstellungen öffnen';

  @override
  String get onbContactsOnly => 'Ohne Familie fortfahren (nur Kontakte)';

  @override
  String get onbContactsOnlyHint =>
      'Du kannst später jederzeit eine Familie gründen oder beitreten. Bis dahin gibt es nur Kontakte außerhalb der Familie.';

  @override
  String get onbContactsOnlyFailed =>
      'Die Auswahl konnte nicht gespeichert werden. Versuche es noch einmal.';

  @override
  String get chatContactsEmpty => 'Noch keine Gespräche mit Kontakten.';

  @override
  String get chatContactsManage => 'Kontakte verwalten';

  @override
  String get contactIdentityVerified => 'Persönlich geprüft';

  @override
  String get contactIdentityPinned => 'Nicht persönlich geprüft';

  @override
  String get contactIdentityUnknown => 'Noch keine Schlüssel bekannt';

  @override
  String contactIdentityChangedBanner(String name) {
    return 'Der Sicherheitsschlüssel von $name hat sich geändert. Prüft euch persönlich, bevor ihr weiterschreibt.';
  }

  @override
  String get contactIdentityChangedComposer =>
      'Der Sicherheitsschlüssel dieser Person hat sich geändert. Senden ist gesperrt, bis du die Änderung akzeptierst.';

  @override
  String get contactVerifyAction => 'Person prüfen';

  @override
  String get contactAcceptChangeAction => 'Änderung akzeptieren';

  @override
  String get contactAcceptChangeConfirm =>
      'Erst akzeptieren, wenn ihr euch persönlich geprüft habt (z. B. per Emoji-Vergleich). Fortfahren?';

  @override
  String get contactSendBlockedChanged =>
      'Senden gesperrt: Der Sicherheitsschlüssel dieser Person hat sich geändert.';

  @override
  String get contactAcceptChangeFailed =>
      'Die Änderung konnte nicht akzeptiert werden.';

  @override
  String get errNotAllowed => 'Dafür fehlt die Berechtigung.';

  @override
  String get errAttachmentRejected =>
      'Dieser Anhang ist nicht erlaubt (Typ oder Größe).';

  @override
  String get errInvalidInput => 'Bitte Eingabe prüfen.';

  @override
  String get errNotFound => 'Nicht gefunden.';

  @override
  String get errEncryption =>
      'Verschlüsselung nicht verfügbar. Es wird nichts gesendet.';

  @override
  String get errUnknown => 'Unbekannter Fehler.';

  @override
  String get chatHint => 'Nachricht schreiben';

  @override
  String get chatSend => 'Senden';

  @override
  String get chatAttach => 'Datei anhängen';

  @override
  String get chatAttachPhoto => 'Foto senden';

  @override
  String get chatPhotoFormat =>
      'Dieses Bild lässt sich nicht senden. Unterstützt werden JPEG, PNG, GIF und WebP.';

  @override
  String get chatPhotoTooManyPixels =>
      'Dieses Foto ist zu groß (mehr als 50 Megapixel).';

  @override
  String get chatReply => 'Antworten';

  @override
  String chatReplyingTo(String name) {
    return 'Antwort an $name';
  }

  @override
  String get chatCancelReply => 'Antwort abbrechen';

  @override
  String get chatReact => 'Reagieren';

  @override
  String get chatRetry => 'Senden fehlgeschlagen – tippen zum Wiederholen';

  @override
  String get chatNotSent => 'Nicht gesendet. Bitte erneut schreiben.';

  @override
  String get chatSending => 'Wird gesendet …';

  @override
  String get chatStatusSent => 'Gesendet';

  @override
  String get chatStatusRead => 'Gelesen';

  @override
  String chatStatusReadBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gelesen von $count',
      one: 'Gelesen von 1',
    );
    return '$_temp0';
  }

  @override
  String get chatReadByTitle => 'Gelesen von';

  @override
  String get chatEncryptedNote => 'Ende-zu-Ende-verschlüsselt';

  @override
  String get chatAttachmentBlocked =>
      'Anhang blockiert (Typ oder Größe nicht erlaubt)';

  @override
  String get chatLoadAttachment => 'Anhang laden';

  @override
  String get chatSaveAttachment => 'Speichern';

  @override
  String chatMessageFrom(String name) {
    return 'Nachricht von $name';
  }

  @override
  String get chatMessageFromYou => 'Nachricht von dir';

  @override
  String get chatToday => 'Heute';

  @override
  String get chatYesterday => 'Gestern';

  @override
  String get chatNewMessages => 'Neue Nachrichten';

  @override
  String get chatQuoteMore => 'Mehr anzeigen';

  @override
  String get chatQuoteLess => 'Weniger anzeigen';

  @override
  String get chatReplyUnavailable =>
      'Antwort auf eine Nachricht, die hier nicht angezeigt wird';

  @override
  String get chatYou => 'Du';

  @override
  String get chatFormerMember => 'Ehemaliges Mitglied';

  @override
  String get chatFormerMemberQuoted => '„Ehemaliges Mitglied“';

  @override
  String get logout => 'Abmelden';

  @override
  String get logoutBody =>
      'Termine, Einkaufszettel, Aufgaben, Geburts- und Gedenktage, Ferien und Urlaub, Avatar-Fotos, Kassenbücher und Kontakte werden beim Beenden der Sitzung von diesem Gerät entfernt. Was schon gesendet ist, bleibt verschlüsselt in deiner Familie und kommt nach der nächsten Anmeldung zurück; noch nicht gesendete Änderungen gehen verloren.';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsServer => 'Server';

  @override
  String get serverContactUnknown => 'Kontakt: nicht angegeben';

  @override
  String serverContact(String contact) {
    return 'Kontakt: $contact';
  }

  @override
  String get errAlreadyExists =>
      'Es gibt bereits eine Familie für dieses Konto.';

  @override
  String get errRateLimited =>
      'Zu viele Anfragen. Bitte später erneut versuchen.';

  @override
  String get chatUndecryptable => 'Nachricht kann nicht entschlüsselt werden';

  @override
  String get syncing => 'Synchronisiere …';

  @override
  String get reminderTitle => 'Erinnerung';

  @override
  String reminderBody(String duration) {
    return 'Termin in $duration';
  }

  @override
  String get reminderBodyNow => 'Der Termin beginnt jetzt';

  @override
  String get activityChatBody => 'Neue Nachrichten';

  @override
  String get activityShoppingBody => 'Neue Einträge auf dem Einkaufszettel';

  @override
  String get activityChannelName => 'Nachrichten und Einkauf';

  @override
  String get activityChannelDescription =>
      'Meldungen zu neuen Nachrichten und Einkaufseinträgen. Sie zeigen keine Inhalte an.';

  @override
  String get settingsActivity => 'Benachrichtigungen';

  @override
  String get settingsNotifyChat => 'Neue Chat-Nachrichten';

  @override
  String get settingsNotifyShopping => 'Neue Einträge auf dem Einkaufszettel';

  @override
  String get settingsActivityHint =>
      'Meldungen ohne Inhalt, nur solange die App geöffnet ist. Auf Mobilgeräten können sie im Hintergrund und bei beendeter App ausbleiben (es gibt keinen Push-Dienst).';

  @override
  String get settingsActivityBadgeApple =>
      'Die Zahl am App-Symbol erlaubst du in den Geräteeinstellungen unter Mitteilungen → FamilyNexus → Kennzeichen.';

  @override
  String get reminderChannelName => 'Erinnerungen';

  @override
  String get reminderChannelDescription =>
      'Erinnerungen an Termine. Sie zeigen keine Inhalte an.';

  @override
  String get durationNow => '0 Minuten';

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String reminderBefore(String duration) {
    return '$duration vorher';
  }

  @override
  String get reminderAtStart => 'Zur Startzeit';

  @override
  String get remindersTitle => 'Erinnerungen';

  @override
  String get remindersPermissionTitle => 'Berechtigung fehlt';

  @override
  String get remindersHint =>
      'Erinnerungen sind lokale Benachrichtigungen dieses Geräts. Sie zeigen nie Titel oder Ort.';

  @override
  String get remindersPermissionNotifications =>
      'Benachrichtigungen sind blockiert. Ohne sie erscheinen keine Erinnerungen.';

  @override
  String get remindersPermissionExact =>
      'Genaue Alarme sind nicht erlaubt. Erinnerungen können sich verspäten.';

  @override
  String get remindersAllow => 'Erlauben';

  @override
  String get remindersPermissionSystem =>
      'Benachrichtigungen sind in den Geräteeinstellungen ausgeschaltet. Erlaube sie dort für FamilyNexus, sonst erscheinen keine Erinnerungen.';

  @override
  String get remindersOpenSettings => 'Einstellungen öffnen';

  @override
  String get todayAllEvents => 'Alle Termine';

  @override
  String get remindersOverview => 'Übersicht';

  @override
  String remindersDueHeader(int count) {
    return 'Fällig ($count)';
  }

  @override
  String remindersPlannedHeader(int count) {
    return 'Geplant ($count)';
  }

  @override
  String remindersDueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen fällig',
      one: '1 Erinnerung fällig',
    );
    return '$_temp0';
  }

  @override
  String remindersAcknowledge(String title) {
    return 'Erinnerung an $title bestätigen';
  }

  @override
  String get remindersAcknowledgeAll => 'Alle bestätigen';

  @override
  String get remindersEmpty => 'Keine Erinnerungen fällig oder geplant.';

  @override
  String remindersFiresAt(String time) {
    return 'Erinnerung: $time';
  }

  @override
  String remindersPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen geplant',
      one: '1 Erinnerung geplant',
      zero: 'Keine Erinnerung geplant',
    );
    return '$_temp0';
  }

  @override
  String get remindersDefault => 'Standard-Erinnerung';

  @override
  String get remindersNone => 'Keine';

  @override
  String get viewDay => 'Tag';

  @override
  String get viewWeek => 'Woche';

  @override
  String get viewMonth => 'Monat';

  @override
  String get viewAgenda => 'Agenda';

  @override
  String get calendarToday => 'Heute';

  @override
  String get calendarPrevious => 'Zurück';

  @override
  String get calendarNext => 'Weiter';

  @override
  String get calendarAll => 'Alle';

  @override
  String get calendarFilterPerson => 'Nach Person filtern';

  @override
  String get calendarNoEvents => 'Keine Termine';

  @override
  String get calendarAllDay => 'Ganztägig';

  @override
  String get calendarNewEvent => 'Neuer Termin';

  @override
  String calendarEventsOnDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Termine',
      one: '1 Termin',
      zero: 'Keine Termine',
    );
    return '$_temp0';
  }

  @override
  String timeOffInvalid(int count, int days) {
    return 'Bitte Name (höchstens $count Zeichen, bei Ferien Pflicht) und Zeitraum prüfen: Ende nicht vor dem Anfang, höchstens $days Tage.';
  }

  @override
  String get timeOffLimit => 'Es sind keine weiteren Einträge möglich.';

  @override
  String get eventTypeTimeOff => 'Ferien und Urlaub';

  @override
  String get settingsSectionCalendar => 'Kalender';

  @override
  String get timeOffSettingsSubtitle =>
      'Ferien der Familie und Urlaub der Mitglieder';

  @override
  String get timeOffHolidays => 'Ferien';

  @override
  String get timeOffLeave => 'Urlaub';

  @override
  String timeOffHolidayLine(String name) {
    return 'Ferien: $name';
  }

  @override
  String timeOffLeaveLine(String person) {
    return 'Urlaub: $person';
  }

  @override
  String timeOffLeaveNamedLine(String person, String name) {
    return 'Urlaub: $person · $name';
  }

  @override
  String timeOffMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'und $n weitere',
      one: 'und 1 weitere',
    );
    return '$_temp0';
  }

  @override
  String get timeOffHolidaysHint => 'Ferien gelten für die ganze Familie.';

  @override
  String get timeOffHolidaysModeratorsOnly => 'Ferien pflegen die Moderatoren.';

  @override
  String get timeOffHolidaysEmpty => 'Noch keine Ferien eingetragen.';

  @override
  String get timeOffLeaveVisible =>
      'Alle Familienmitglieder sehen deinen Urlaub.';

  @override
  String get timeOffLeaveEmpty => 'Du hast noch keinen Urlaub eingetragen.';

  @override
  String get timeOffOthers => 'Urlaub der anderen';

  @override
  String timeOffFormer(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ausgetretene ($n Einträge)',
      one: 'Ausgetretene (1 Eintrag)',
    );
    return '$_temp0';
  }

  @override
  String timeOffPast(int n) {
    return 'Vergangen ($n)';
  }

  @override
  String get timeOffHidden => 'Von einem Moderator ausgeblendet';

  @override
  String timeOffHiddenCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Einträge',
      one: '1 Eintrag',
    );
    return '$_temp0';
  }

  @override
  String get timeOffHiddenHint =>
      'In der Familie ausgeblendet. Löschen entfernt ihn auch auf Geräten, die ihn noch zeigen.';

  @override
  String get timeOffHolidayAdd => 'Ferien anlegen';

  @override
  String get timeOffHolidayEdit => 'Ferien ändern';

  @override
  String get timeOffHolidayDelete => 'Ferien löschen';

  @override
  String get timeOffLeaveAdd => 'Urlaub anlegen';

  @override
  String get timeOffLeaveEdit => 'Urlaub ändern';

  @override
  String get timeOffLeaveDelete => 'Urlaub löschen';

  @override
  String get timeOffLeaveRemove => 'Urlaub entfernen';

  @override
  String get timeOffRemove => 'Entfernen';

  @override
  String timeOffDeleteBody(String name, String range) {
    return '„$name“ ($range) für alle Familienmitglieder löschen?';
  }

  @override
  String timeOffRemoveBody(String person, String range) {
    return 'Urlaub von $person ($range) in der Familie ausblenden? Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get timeOffSaved => 'Eintrag gespeichert.';

  @override
  String get timeOffDeleted => 'Eintrag gelöscht.';

  @override
  String get timeOffRemoved => 'Urlaub entfernt.';

  @override
  String get timeOffHolidayName => 'Name der Ferien';

  @override
  String get timeOffLeaveName => 'Name (optional)';

  @override
  String get timeOffFrom => 'Von';

  @override
  String get timeOffTo => 'Bis';

  @override
  String get timeOffNameEmpty => 'Bitte einen Namen eingeben.';

  @override
  String get timeOffNameInvalid => 'Der Name enthält unzulässige Zeichen.';

  @override
  String get timeOffOrder => 'Das Ende darf nicht vor dem Anfang liegen.';

  @override
  String timeOffTooLong(int days) {
    return 'Höchstens $days Tage sind möglich.';
  }

  @override
  String calendarYearText(int day, int total, int left, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left Tage',
      one: '1 Tag',
      zero: '0 Tage',
    );
    return 'Tag $day von $total · noch $_temp0 · $percent % des Jahres verstrichen';
  }

  @override
  String calendarYearSemantics(int percent) {
    return 'Jahresfortschritt: $percent Prozent verstrichen';
  }

  @override
  String get todayNext => 'Nächste Termine';

  @override
  String get todayUnread => 'Ungelesene Nachrichten';

  @override
  String todayUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesene Nachrichten',
      one: '1 ungelesene Nachricht',
      zero: 'Keine ungelesenen Nachrichten',
    );
    return '$_temp0';
  }

  @override
  String get todayNoUpcoming =>
      'In den nächsten 30 Tagen stehen keine Termine an.';

  @override
  String get todayOpenChat => 'Chat öffnen';

  @override
  String get visibilityPrivate => 'Privat';

  @override
  String get visibilityShared => 'Geteilt';

  @override
  String get visibilityPrivateHint =>
      'Nur für dich, verschlüsselt zwischen deinen eigenen Geräten. Wird nie an die Familie gesendet.';

  @override
  String get visibilitySharedHint =>
      'Verschlüsselt an die Familie gesendet. Mitglieder sehen den Termin und können zu- oder absagen.';

  @override
  String get visibilityChangeNote =>
      'Bereits an die Familie gesendete Inhalte bleiben auf deren Geräten, auch wenn du den Termin später privat machst.';

  @override
  String get eventNew => 'Neuer Termin';

  @override
  String get eventEdit => 'Termin bearbeiten';

  @override
  String get eventTitle => 'Titel';

  @override
  String get eventTitleRequired => 'Bitte einen Titel eingeben.';

  @override
  String get eventAllDay => 'Ganztägig';

  @override
  String get eventStart => 'Beginn';

  @override
  String get eventEnd => 'Ende';

  @override
  String get eventEndBeforeStart => 'Das Ende muss nach dem Beginn liegen.';

  @override
  String get eventLocation => 'Ort';

  @override
  String get eventNote => 'Notiz';

  @override
  String get eventColor => 'Farbe';

  @override
  String eventColorName(int number) {
    return 'Farbe $number';
  }

  @override
  String get eventAttendees => 'Teilnehmer';

  @override
  String get eventVisibility => 'Sichtbarkeit';

  @override
  String eventTimeZone(String zone) {
    return 'Zeitzone: $zone';
  }

  @override
  String get eventSaveError => 'Der Termin konnte nicht gespeichert werden.';

  @override
  String get eventRepeat => 'Wiederholung';

  @override
  String get repeatNone => 'Keine';

  @override
  String get repeatDaily => 'Täglich';

  @override
  String get repeatWeekly => 'Wöchentlich';

  @override
  String get repeatMonthly => 'Monatlich';

  @override
  String get repeatYearly => 'Jährlich';

  @override
  String get repeatEvery => 'Alle';

  @override
  String get repeatUnitDays => 'Tage';

  @override
  String get repeatUnitWeeks => 'Wochen';

  @override
  String get repeatUnitMonths => 'Monate';

  @override
  String get repeatUnitYears => 'Jahre';

  @override
  String get repeatEnds => 'Endet';

  @override
  String get repeatEndsNever => 'Nie';

  @override
  String get repeatEndsOn => 'Am Datum';

  @override
  String get repeatEndsAfter => 'Nach Anzahl';

  @override
  String get repeatCount => 'Anzahl';

  @override
  String get repeatUntil => 'Letzter Tag';

  @override
  String repeatSummaryDaily(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Tage',
      one: 'Täglich',
    );
    return '$_temp0';
  }

  @override
  String repeatSummaryWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Wochen',
      one: 'Wöchentlich',
    );
    return '$_temp0';
  }

  @override
  String repeatSummaryMonthly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Monate',
      one: 'Monatlich',
    );
    return '$_temp0';
  }

  @override
  String repeatSummaryYearly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Jahre',
      one: 'Jährlich',
    );
    return '$_temp0';
  }

  @override
  String get weekdayMon => 'Mo';

  @override
  String get weekdayTue => 'Di';

  @override
  String get weekdayWed => 'Mi';

  @override
  String get weekdayThu => 'Do';

  @override
  String get weekdayFri => 'Fr';

  @override
  String get weekdaySat => 'Sa';

  @override
  String get weekdaySun => 'So';

  @override
  String get eventDelete => 'Termin löschen';

  @override
  String get eventDeleteConfirm => 'Diesen Termin wirklich löschen?';

  @override
  String get eventDeleteSeriesConfirm =>
      'Alle Vorkommen oder nur dieses löschen?';

  @override
  String get eventDeleteThis => 'Nur dieses';

  @override
  String get eventDeleteAll => 'Alle';

  @override
  String get eventDeleteError => 'Der Termin konnte nicht gelöscht werden.';

  @override
  String get eventShareInChat => 'Im Chat teilen';

  @override
  String get eventShared => 'Im Chat geteilt';

  @override
  String eventOwner(String name) {
    return 'Von $name';
  }

  @override
  String get eventOwnerYou => 'Von dir';

  @override
  String get eventRsvp => 'Antwort';

  @override
  String get rsvpAccept => 'Zusagen';

  @override
  String get rsvpDecline => 'Absagen';

  @override
  String get rsvpMaybe => 'Vielleicht';

  @override
  String get rsvpAccepted => 'Zugesagt';

  @override
  String get rsvpDeclined => 'Abgesagt';

  @override
  String get rsvpMaybeStatus => 'Vielleicht';

  @override
  String get rsvpNone => 'Keine Antwort';

  @override
  String get eventHistory => 'Letzte Änderungen auf diesem Gerät';

  @override
  String eventVersion(int version) {
    return 'Version $version';
  }

  @override
  String get eventRecurring => 'Wiederholt';

  @override
  String get eventCancelled => 'Gelöscht';

  @override
  String get eventReadOnly =>
      'Nur der Ersteller und Moderatoren können diesen Termin ändern.';

  @override
  String get eventDeleteOccurrenceConfirm =>
      'Dieses Vorkommen aus der Serie nehmen? Die Serie bleibt bestehen.';

  @override
  String eventEditedLine(String name, String date) {
    return '$name · $date (laut Absender)';
  }

  @override
  String eventLastEditedBy(String name, String date) {
    return 'Zuletzt geändert von $name · $date (laut Absender)';
  }

  @override
  String get eventYourReminders => 'Deine Erinnerungen';

  @override
  String get eventResetReminders => 'Standard verwenden';

  @override
  String get chatEventCard => 'Termin';

  @override
  String get chatEventMissing => 'Termin nicht verfügbar';

  @override
  String get settingsReminders => 'Erinnerungen';

  @override
  String get repeatUntilInvalid =>
      'Das letzte Datum der Wiederholung liegt vor dem ersten Termin.';

  @override
  String get errReauth => 'Bitte bestätige dein Passwort.';

  @override
  String get securityTitle => 'Notfall-Schlüssel und Geräte';

  @override
  String get securityPasswordTitle => 'Passwort bestätigen';

  @override
  String get securityPasswordHint =>
      'Der Server verlangt dein Passwort zur Bestätigung. Es wird nicht gespeichert.';

  @override
  String get securityStatusReady => 'Dieses Gerät ist verifiziert.';

  @override
  String get securityStatusNeeds => 'Dieses Gerät ist noch nicht verifiziert.';

  @override
  String get securityDevices => 'Geräte deines Kontos';

  @override
  String get securityDeviceThis => 'Dieses Gerät';

  @override
  String get securityDeviceVerified => 'Verifiziert';

  @override
  String get securityDeviceUnverified => 'Nicht verifiziert';

  @override
  String get securityVerifyDevice => 'Verifizieren';

  @override
  String get securityVerifyPerson => 'Verifizieren';

  @override
  String get verifyTitle => 'Verifizierung';

  @override
  String verifyIncoming(String peer) {
    return '$peer möchte die Verifizierung starten.';
  }

  @override
  String get verifyWaiting => 'Warte auf die Gegenseite …';

  @override
  String get verifyCompare =>
      'Vergleiche diese Symbole mit denen auf dem anderen Gerät. Sie müssen in gleicher Reihenfolge übereinstimmen.';

  @override
  String get verifyMatch => 'Sie stimmen überein';

  @override
  String get verifyNoMatch => 'Sie stimmen nicht überein';

  @override
  String get verifyWaitingConfirm => 'Warte auf Bestätigung der Gegenseite …';

  @override
  String get verifyDone => 'Verifiziert.';

  @override
  String get verifyCancelled => 'Die Verifizierung wurde abgebrochen.';

  @override
  String get accept => 'Annehmen';

  @override
  String get decline => 'Ablehnen';

  @override
  String get familyManage => 'Verwaltung';

  @override
  String get familyInvite => 'Mitglied einladen';

  @override
  String get familyInviteLinkTitle => 'Jemanden einladen';

  @override
  String familyInviteLinkHint(String validity) {
    return 'Der Link ist $validity gültig und nur einmal verwendbar. Ein Moderator bestätigt die Anfrage, bevor die Person aufgenommen wird; auch die Bestätigung muss in diese Zeit fallen. Gib ihn nur der Person, die du einladen willst.';
  }

  @override
  String get familyInviteShowQr => 'QR-Code anzeigen';

  @override
  String get familyInviteCopyLink => 'Link kopieren';

  @override
  String get familyInviteCopied => 'Link kopiert.';

  @override
  String get familyInviteById => 'Per Benutzer-ID einladen';

  @override
  String get familyInviteByIdHint => '@name:server';

  @override
  String get familyInviteSend => 'Einladen';

  @override
  String get familyInviteInvalidId =>
      'Bitte eine gültige Benutzer-ID eingeben, z. B. @anna:beispiel.de.';

  @override
  String get familyInviteSent => 'Einladung gesendet.';

  @override
  String get familyRequests => 'Beitrittsanfragen';

  @override
  String get familyRequestApprove => 'Bestätigen';

  @override
  String get familyRequestReject => 'Ablehnen';

  @override
  String get familyMemberPromote => 'Zum Moderator ernennen';

  @override
  String get familyMemberRemove => 'Entfernen';

  @override
  String familyMemberRemoveConfirm(String name) {
    return '$name wirklich aus der Familie entfernen? Die Raumschlüssel werden erneuert; neue Inhalte kann $name nicht mehr lesen.';
  }

  @override
  String familyMemberPromoteConfirm(String name) {
    return '$name zum Moderator ernennen? Moderatoren können einladen, ernennen und entfernen.';
  }

  @override
  String get familyRename => 'Familienname ändern';

  @override
  String get familyRenamed => 'Name geändert.';

  @override
  String get familyDone => 'Erledigt.';

  @override
  String get familyOnlyModerators => 'Nur Moderatoren verwalten die Familie.';

  @override
  String get joinTitle => 'Familie beitreten';

  @override
  String get joinHint =>
      'Füge den Einladungslink ein oder öffne den Link bzw. QR-Code mit der Kamera-App.';

  @override
  String get joinLinkLabel => 'Einladungslink';

  @override
  String get joinSend => 'Beitritt anfragen';

  @override
  String get joinPending =>
      'Fast geschafft! Deine Anfrage ist unterwegs. Sobald sie bestätigt ist, bist du dabei.';

  @override
  String get joinCancel => 'Anfrage zurückziehen';

  @override
  String get invitationsTitle => 'Einladungen';

  @override
  String invitationFrom(String inviter) {
    return 'Einladung von $inviter';
  }

  @override
  String get onbCreateOrJoin =>
      'Gründe eine neue Familie oder tritt einer bestehenden bei.';

  @override
  String get onbCreateTab => 'Gründen';

  @override
  String get onbJoinTab => 'Beitreten';

  @override
  String get onbChangeAccount => 'Anderes Konto verwenden';

  @override
  String get lockTitle => 'FamilyNexus ist gesperrt';

  @override
  String get lockHint =>
      'Bestätige mit der Geräteanmeldung (PIN, Muster, Passwort oder Biometrie).';

  @override
  String get lockUnlock => 'Entsperren';

  @override
  String get lockReason => 'FamilyNexus entsperren';

  @override
  String get settingsLock => 'App-Sperre';

  @override
  String get settingsLockHint =>
      'Sperrt die App nach Inaktivität. Die Bestätigung erfolgt mit der Sperre deines Geräts; die App speichert keine eigene PIN. Die Sperre ist ein Sichtschutz: Sie verdeckt die App, die Daten selbst schützt die Verschlüsselung und die Sperre deines Geräts.';

  @override
  String get settingsLockUnavailable =>
      'Auf diesem Gerät ist keine gesicherte Bildschirmsperre eingerichtet.';

  @override
  String get settingsLockUnavailableWindows =>
      'Windows Hello ist gerade nicht verfügbar oder nicht eingerichtet.';

  @override
  String get settingsLockFailed => 'Die Bestätigung war nicht erfolgreich.';

  @override
  String get settingsLockTimeout => 'Sperren nach';

  @override
  String get lockImmediately => 'Sofort';

  @override
  String get lock1min => '1 Minute';

  @override
  String get lock5min => '5 Minuten';

  @override
  String get lock15min => '15 Minuten';

  @override
  String get settingsPrivacyPolicy => 'Datenschutzerklärung';

  @override
  String get settingsDeleteData => 'Alle lokalen Daten löschen';

  @override
  String get settingsDeleteDataHint =>
      'Meldet dich ab und löscht Datenbank, Schlüssel und Erinnerungen auf diesem Gerät.';

  @override
  String get settingsDeleteDataHintWeb =>
      'Meldet dich ab und löscht Datenbank und Schlüssel in diesem Browser.';

  @override
  String get deleteDataTitle => 'Alle lokalen Daten löschen?';

  @override
  String get deleteDataBody =>
      'Alle Daten dieser App auf diesem Gerät werden unwiderruflich gelöscht und du wirst abgemeldet. Nachrichten und geteilte Termine auf Geräten anderer Familienmitglieder lassen sich technisch nicht löschen. Dein Konto beim Server bleibt bestehen; löschen kannst du es unter Einstellungen → Konto → „Konto löschen“.';

  @override
  String get deleteDataConfirm => 'Endgültig löschen';

  @override
  String get privacyTitle => 'Datenschutzerklärung';

  @override
  String get privacy1Title => 'Wer verarbeitet deine Daten?';

  @override
  String get privacy1Body =>
      'FamilyNexus ist freie Software (AGPL-3.0). Die App sendet keine Daten an den Herausgeber und enthält keine Telemetrie, Werbung oder Analyse. Für die Verarbeitung auf dem Server ist der Betreiber des von dir gewählten Anbieters (Matrix-Server) verantwortlich; du siehst ihn bei der Einrichtung im Schritt „Anbieter wählen“ und unter „Erweitert“. Legst du in der App ein Konto an, gehen Name, Benutzername, Passwort und – falls der Anbieter sie verlangt – deine E-Mail-Adresse nur an diesen Anbieter. Bei Anbietern mit eigener Anmeldeseite (z. B. matrix.org) gibst du diese Angaben direkt auf dessen Seite ein. Die App zeigt diese Seite in einer eingebetteten Ansicht (iOS, macOS, Android) oder im Browser (Linux, Windows); die Seite läuft dann im Prozess der App. Einladungslinks können eine Seite bei GitHub Pages öffnen (carpeasrael.github.io); öffnest du einen solchen Link im Browser, erhält GitHub als Hoster deine IP-Adresse.';

  @override
  String get privacy2Title => 'Welche Daten gibt es?';

  @override
  String privacy2Body(String keyStore, String cipher) {
    return 'Chatnachrichten, Dateien, geteilte und private Termine, Zusagen, Einkaufszettel, Aufgabenlisten mit ihrem Verlauf, Kalender-Themen (Name und Farbe), Geburts- und Gedenktage (Name und Datum, auch von Dritten und Verstorbenen), Ferien und Urlaub (Name und Zeitraum; beim Urlaub das Mitglied), Kassenbücher (Datum, Geschäft, Betrag, Währung, Notiz und optional ein Foto des Bons, verschlüsselt in einem eigenen Raum je Buch), Familienmitglieder samt der Wahl ihres Avatars (nur die Kennung eines der zwölf eingebauten Avatare) und, wenn gesetzt, ihr Avatar-Foto (quadratisch zugeschnitten und klein, verschlüsselt im Familienraum), den Lesestand der Mitglieder (bis zu welcher Nachricht jemand gelesen hat), das zuletzt geöffnete Gespräch (nur wenn eingeschaltet) und deine Einstellungen. Termine und Nachrichten liegen verschlüsselt ($cipher) auf deinem Gerät. Der Schlüssel dafür liegt hier: $keyStore – nicht in der Datenbankdatei.';
  }

  @override
  String get privacy3Title => 'Was sieht der Server?';

  @override
  String get privacy3Body =>
      'Nachrichten, Dateien und geteilte Termine werden Ende-zu-Ende-verschlüsselt (Matrix, Olm/Megolm); die Inhalte kann der Server nicht lesen. Sichtbar für den Betreiber bleiben Metadaten: Benutzer-ID, Geräte, Zeitpunkte, Raumgröße, Mitgliedschaften, öffentliche Lesebestätigungen (wer bis zu welcher Nachricht und wann gelesen hat; nur wenn „Lesebestätigung senden“ eingeschaltet ist, sie sind für den Server und den Anbieter deiner Gesprächspartner sichtbar), die Wahl deines Avatars (eines von zwölf Symbolen; ein Raumzustand, nicht Ende-zu-Ende-verschlüsselt), Größe und Zeitpunkt eines Avatar-Fotos (das Foto selbst ist Ende-zu-Ende-verschlüsselt), Mitglieder, Zeitpunkte und Größen der Ereignisse eines Kassenbuchs (nicht dessen Inhalt; dass ein Raum ein Kassenbuch der Familie ist, steht im Klartext im Raum) sowie Raum- und Profilnamen (etwa der Familienname). Mit einem eigenen Server bestimmst du selbst, wer diese Angaben sieht. Er beseitigt Metadaten und mögliche Föderation aber nicht: Bei serverübergreifender Kommunikation können über die Matrix-Föderation auch die Server anderer beteiligter Konten verschlüsselte Ereignisse und die für die Zustellung erforderlichen Metadaten erhalten.';

  @override
  String get privacy4Title => 'Private Termine';

  @override
  String get privacy4Body =>
      'Private Termine werden nie an die Familie gesendet. Zwischen deinen eigenen Geräten werden sie über einen privaten, verschlüsselten Raum abgeglichen, dem nur dein Konto angehört.';

  @override
  String get privacy5Title => 'Erinnerungen und Benachrichtigungen';

  @override
  String get privacy5Body =>
      'Erinnerungen sind lokale Benachrichtigungen. Sie zeigen nie Titel, Ort oder Notiz, nur „Termin in …“ oder „Der Termin beginnt jetzt“. Bei neuen Nachrichten und Einkaufseinträgen meldet die App nur „Neue Nachrichten“ bzw. „Neue Einträge auf dem Einkaufszettel“, ohne Absender oder Inhalt und nur, solange sie geöffnet ist (auf Mobilgeräten können sie im Hintergrund ausbleiben); die Zahl ungelesener Nachrichten kann am App-Symbol erscheinen. Es gibt keinen Push-Dienst eines Dritten.';

  @override
  String get privacy6Title => 'Berechtigungen';

  @override
  String get privacy6Net => 'Internet (Verbindung zum Server)';

  @override
  String get privacy6NotifAndroid =>
      'Benachrichtigungen (Erinnerungen, neue Nachrichten und Einkaufseinträge) und genaue Alarme (Erinnerungen), Neustart-Meldung (Erinnerungen neu planen)';

  @override
  String get privacy6NotifApple =>
      'Benachrichtigungen und Kennzeichen am App-Symbol (Erinnerungen, neue Nachrichten und Einkaufseinträge)';

  @override
  String get privacy6DesktopNote =>
      'Erinnerungen und Meldungen zu neuen Nachrichten und Einkaufseinträgen erscheinen nur, solange die App läuft; dafür fragt die App keine Berechtigung an.';

  @override
  String get privacy6Lock => 'Geräteanmeldung (App-Sperre)';

  @override
  String get privacy6Tail =>
      'Es werden keine Kontakte, kein Standort, keine Kamera und kein Mikrofon benötigt.';

  @override
  String get privacy6BodyWeb =>
      'Internet (Verbindung zum Server). Die Web-Version fragt keine Berechtigung für Benachrichtigungen, Erinnerungen oder eine Geräteanmeldung an. Es werden keine Kontakte, kein Standort, keine Kamera und kein Mikrofon benötigt.';

  @override
  String get privacy7Title => 'Sicherung und Löschung';

  @override
  String get privacy7BackupAndroid => 'Android-Backups sind ausgeschaltet.';

  @override
  String get privacy7BackupIos =>
      'Die Daten der App sind von Backups ausgenommen.';

  @override
  String get privacy7BackupMacos =>
      'Die Daten der App sind von Sicherungen (z. B. Time Machine) ausgenommen.';

  @override
  String get privacy7BackupOther =>
      'Die App legt selbst keine Sicherung deiner Daten auf dem Gerät an.';

  @override
  String get privacy7KeyBackup =>
      'Unabhängig davon legt die App bei der Einrichtung beim Anbieter eine verschlüsselte Schlüsselsicherung (Schlüssel-Backup) an, mit deinem Notfall-Schlüssel verschlüsselt, mit der du deine Schlüssel auf weiteren oder neuen Geräten wiederherstellst.';

  @override
  String get privacy7Save =>
      'Speicherst du einen Anhang bewusst über „Speichern“, liegt die entschlüsselte Datei außerhalb der App in dem von dir gewählten Ordner. Gespeicherte Datenübersichten verschlüsselt die App mit einem Passwort, das du beim Speichern festlegst. Kopierst du eine Datenübersicht, versucht die App, die Zwischenablage nach einer Minute zu leeren.';

  @override
  String get privacy7Logout =>
      'Beim Abmelden (Einstellungen → Konto) entfernt die App die Familiendaten dieses Kontos vom Gerät, etwa Termine, Einkaufszettel, Aufgaben, Geburts- und Gedenktage, Avatar-Fotos und Kassenbücher, außerdem Kontakte und die Liste blockierter Mitglieder; App-Einstellungen wie Sprache und Darstellung bleiben erhalten.';

  @override
  String get privacy7Wipe =>
      'Mit „Alle lokalen Daten löschen“ entfernst du alle Daten, Schlüssel und Erinnerungen von diesem Gerät.';

  @override
  String get privacy7WipeWeb =>
      'Mit „Alle lokalen Daten löschen“ entfernst du alle Daten und Schlüssel aus diesem Browser.';

  @override
  String get privacy7Rest =>
      'Mit „Konto löschen“ (Einstellungen → Konto) löschst du dein Konto dauerhaft beim Anbieter und danach alle Daten auf diesem Gerät; bei Anbietern mit eigener Anmeldeseite (z. B. matrix.org) bestätigst du die Löschung auf dessen Seite. Cookies, Zwischenspeicher und lokalen Speicher der eingebetteten Seite löscht die App vor dem Laden und beim Schließen, auf iOS und macOS auch den übrigen Website-Datenspeicher (z. B. IndexedDB) und dort beim vollständigen Zurücksetzen, soweit WebKit es zulässt; beendest du die App während der Seite, kann ein Rest bis zur nächsten Seite (auf iOS und macOS auch bis zum Zurücksetzen) bleiben. Nachrichten auf Geräten anderer Mitglieder lassen sich technisch nicht zwangsweise löschen. Dein Notfall-Schlüssel ist das einzige Mittel, Nachrichten nach Verlust aller Geräte zu retten – bewahre ihn sicher auf. Kopierst du ihn, versucht die App, die Zwischenablage nach einer Minute zu leeren; bleibst du nicht in der App, kann der Schlüssel dort liegen bleiben – lösche sie dann selbst. Speicherst du ihn als Datei, liegt er unverschlüsselt an dem von dir gewählten Ort.';

  @override
  String get privacy8Title => 'Kinder';

  @override
  String get privacy8Body =>
      'FamilyNexus kann innerhalb einer Familie auch von Kindern genutzt werden. Sorgeberechtigte sollen die Einrichtung begleiten, die Bedingungen des gewählten Anbieters beachten und mit dem Kind besprechen, wer gemeinsame Inhalte sehen kann. Soweit bei einem direkt an Kinder gerichteten Onlineangebot eine Einwilligung erforderlich ist, gelten die Voraussetzungen des Art. 8 DSGVO: In Deutschland ist dafür bei unter 16-Jährigen grundsätzlich die Einwilligung oder Zustimmung der Sorgeberechtigten erforderlich; andere Länder können andere Altersgrenzen vorsehen. Die Bestätigung durch einen Moderator der Familie ist keine automatische Prüfung von Alter, Sorgeberechtigung oder rechtlich wirksamer Einwilligung.';

  @override
  String get privacy9Title => 'Deine Rechte';

  @override
  String get privacy9Body =>
      'Soweit die gesetzlichen Voraussetzungen erfüllt sind, hast du gegenüber dem jeweils Verantwortlichen insbesondere das Recht auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, Datenübertragbarkeit, Widerspruch und Widerruf einer Einwilligung mit Wirkung für die Zukunft (Art. 15 bis 18, 20, 21 und 7 Abs. 3 DSGVO). Du kannst dich außerdem bei einer Datenschutzaufsichtsbehörde beschweren, insbesondere am Ort deines gewöhnlichen Aufenthalts, deines Arbeitsplatzes oder des vermuteten Verstoßes (Art. 77 DSGVO). Für Verarbeitungen des Herausgebers nutze den Kontakt unter „Herausgeber und Kontakt“; für Konto- und Serverdaten wende dich an deinen Anbieter. Der Herausgeber kann Daten auf fremden Servern nicht selbst löschen oder entschlüsseln. Lokale Daten verwaltest du in dieser App, dein Konto löschst du unter Einstellungen → Konto → „Konto löschen“. Weitere Serverdaten verwaltet der Betreiber deines Servers.';

  @override
  String get privacyPublisherTitle => 'Herausgeber und Kontakt';

  @override
  String get privacyPublisherBody =>
      'Herausgeber der App und Kontakt für die in seinem Verantwortungsbereich liegende Verarbeitung: Alexander Ziemer, Nahestrasse 31 - 55593 Rüdesheim, Deutschland. E-Mail für Datenschutzanfragen: data_protection@chaostribunal.de. Der Herausgeber erhält über die App keine automatischen Nutzungsberichte und keine Kopien deiner Chatnachrichten, Termine oder Dateien. Wenn du ihn selbst kontaktierst, verarbeitet er deine Kontaktdaten und die von dir übermittelten Inhalte zur Bearbeitung deiner Anfrage. Sende für eine Anfrage niemals dein Passwort, Zugriffstoken oder deinen Notfall-Schlüssel.';

  @override
  String get privacyLegalTitle => 'Rechtsgrundlagen und Verarbeitungsorte';

  @override
  String get privacyLegalBody =>
      'Welche Rechtsgrundlage im Einzelfall gilt, richtet sich nach dem tatsächlich Verantwortlichen und dem Nutzungsverhältnis. Für ein vereinbartes Konto- und Kommunikationsangebot erforderliche Verarbeitung kann auf Art. 6 Abs. 1 Buchst. b DSGVO beruhen; der Serveranbieter benennt die für sein Angebot geltende Grundlage. Soweit eine Verarbeitung auf deiner Einwilligung beruht, gilt Art. 6 Abs. 1 Buchst. a DSGVO; sie ist für die Zukunft widerruflich. Eine von dir veranlasste Supportanfrage verarbeitet der Herausgeber bei Vertragsbezug nach Art. 6 Abs. 1 Buchst. b DSGVO, sonst nach Art. 6 Abs. 1 Buchst. f DSGVO (berechtigtes Interesse: Beantwortung der Anfrage und Behebung gemeldeter Probleme). Für unbedingt erforderliche lokale Speicherung und Zugriffe zur Bereitstellung von dir ausdrücklich gewünschter App-Funktionen ist in Deutschland § 25 Abs. 2 Nr. 2 TDDDG maßgeblich, soweit diese Vorschrift anwendbar ist. Lokale App-Daten werden auf deinen Geräten verarbeitet. Wo Serverdaten liegen, hängt von deinem Anbieter, dessen Hosting und gegebenenfalls den Servern anderer Beteiligter ab. Die App erzwingt keinen ausschließlichen Speicherort innerhalb Deutschlands, der EU oder des Europäischen Wirtschaftsraums. Auch beim Aufruf externer Webseiten oder bei selbst gewählten Cloudexporten kann eine Verarbeitung außerhalb dieses Gebiets stattfinden. Der jeweils verantwortliche Anbieter muss über konkrete Empfänger, Länder und einschlägige Garantien informieren.';

  @override
  String get privacyFullTitle => 'Vollständige Datenschutzerklärung';

  @override
  String get privacyFullHint =>
      'Der Text in der App ist eine Zusammenfassung. Maßgeblich ist die vollständige Datenschutzerklärung auf der Website. Der Eintrag öffnet sie in deinem Browser.';

  @override
  String privacyFullOpenFailed(String url) {
    return 'Die Seite konnte nicht im Browser geöffnet werden. Adresse: $url';
  }

  @override
  String get familyRequestCheckValid => 'Gültiger Einladungslink';

  @override
  String get familyRequestCheckExpired =>
      'Link abgelaufen – lehne die Anfrage ab und schicke einen neuen Link';

  @override
  String get familyRequestCheckUnknown =>
      'Unbekannter oder bereits verwendeter Link';

  @override
  String familyRequestApproveConfirm(String user) {
    return '$user in die Familie aufnehmen? Der Einladungslink wird dabei verbraucht.';
  }

  @override
  String get identityVerified => 'Verifiziert';

  @override
  String get identityPinned => 'Nicht persönlich geprüft';

  @override
  String get identityUnknown => 'Keine Schlüssel bekannt';

  @override
  String get identityChanged => 'Identität geändert';

  @override
  String identityChangedWarning(String name) {
    return 'Der Sicherheitsschlüssel von $name hat sich geändert. Die Geräte von $name sind gesperrt, bis ihr euch persönlich per Emoji-Vergleich geprüft habt.';
  }

  @override
  String get identityAccept => 'Änderung akzeptieren';

  @override
  String get identityAcceptConfirm =>
      'Erst akzeptieren, wenn ihr euch persönlich (z. B. per Emoji-Vergleich) geprüft habt. Fortfahren?';

  @override
  String invitationUnexpectedWarning(String inviter) {
    return 'Diese Einladung gehört zu keiner Beitrittsanfrage von dir. Nimm sie nur an, wenn du $inviter kennst und die Einladung erwartet hast.';
  }

  @override
  String memberActionsTooltip(String name) {
    return 'Aktionen für $name';
  }

  @override
  String familyInviteConfirm(String user) {
    return '$user einladen? Eingeladene erhalten bereits vor der Annahme die Nachrichtenschlüssel der Familie – lade nur Personen ein, die du sicher kennst.';
  }

  @override
  String get attachmentSaveWarning =>
      'Die Datei wird entschlüsselt und unverschlüsselt im gewählten Ordner gespeichert. Sie bleibt dort auch nach dem Abmelden oder Löschen der App-Daten erhalten. Fortfahren?';

  @override
  String get tabShopping => 'Einkauf';

  @override
  String get settingsShareOnlineStatus => 'Online-Status teilen';

  @override
  String get settingsShareReadReceipts => 'Lesebestätigung senden';

  @override
  String get settingsShareReadReceiptsHint =>
      'Zeigt Familienmitgliedern, bis zu welcher deiner Nachrichten du gelesen hast, und dir, wer deine Nachrichten gelesen hat. Der Server und der Anbieter der Gesprächspartner sehen, wer wann gelesen hat. Ausgeschaltet sendest du nur private Lesemarker und siehst auch nicht, wer gelesen hat. Bereits gesendete Bestätigungen lassen sich nicht zurücknehmen; für schon Gelesenes wird nichts nachgesendet.';

  @override
  String get settingsShareOnlineStatusHint =>
      'Zeigt der Familie, wann du die App nutzt. Die Meldung geht nur Ende-zu-Ende-verschlüsselt an Geräte von Familienmitgliedern. Ausgeschaltet giltst du für andere als offline.';

  @override
  String get presenceOnline => 'Online';

  @override
  String get presenceOffline => 'Offline';

  @override
  String get presenceUnknown => 'Status unbekannt';

  @override
  String presenceLastSeen(String ago) {
    return 'Zuletzt online $ago';
  }

  @override
  String get presenceSeenJustNow => 'Eben noch online';

  @override
  String presenceAgoMinutes(int count) {
    return 'vor $count Min.';
  }

  @override
  String presenceAgoHours(int count) {
    return 'vor $count Std.';
  }

  @override
  String presenceAgoDays(int count) {
    return 'vor $count Tg.';
  }

  @override
  String get presenceSelfHidden => 'Dein Status wird nicht geteilt';

  @override
  String get presenceSelf => 'Du bist online';

  @override
  String presenceOf(String name, String status) {
    return '$name: $status';
  }

  @override
  String get chatThreads => 'Gespräche';

  @override
  String chatThreadFamily(String name) {
    return 'Familienchat $name';
  }

  @override
  String chatThreadContact(String name) {
    return 'Außerhalb der Familie: $name';
  }

  @override
  String get chatContactNote =>
      'Außerhalb der Familie. Termine, Listen und Online-Status werden hier nicht geteilt.';

  @override
  String get roomKindContact => 'Kontakt-Chat';

  @override
  String get roomKindGroup => 'Gruppe';

  @override
  String chatThreadDirect(String name) {
    return 'Einzelchat mit $name';
  }

  @override
  String chatUnreadCount(int count) {
    return '$count ungelesen';
  }

  @override
  String get chatBackToList => 'Zurück zu den Gesprächen';

  @override
  String chatPreviewYou(String text) {
    return 'Du: $text';
  }

  @override
  String get chatPreviewAttachment => 'Anhang';

  @override
  String get chatPreviewEvent => 'Termin';

  @override
  String chatDirectNote(String name) {
    return 'Nur zwischen dir und $name, Ende-zu-Ende-verschlüsselt';
  }

  @override
  String get chatDirectNotAvailable =>
      'Dieses Gespräch ist nicht mehr verfügbar.';

  @override
  String get familyWriteMessage => 'Nachricht schreiben';

  @override
  String get shoppingTitle => 'Einkaufszettel';

  @override
  String get shoppingNote =>
      'Gemeinsam mit der Familie, Ende-zu-Ende-verschlüsselt';

  @override
  String get shoppingHintItem => 'Was wird gebraucht?';

  @override
  String get shoppingHintQuantity => 'Menge (optional)';

  @override
  String get shoppingHintGroup => 'Gruppe (optional)';

  @override
  String shoppingGroupHeader(String name, int count) {
    return '$name ($count)';
  }

  @override
  String shoppingNoGroup(int count) {
    return 'Ohne Gruppe ($count)';
  }

  @override
  String shoppingUseGroup(String name) {
    return 'Gruppe $name übernehmen';
  }

  @override
  String get shoppingAdd => 'Hinzufügen';

  @override
  String get shoppingEmpty =>
      'Der Einkaufszettel ist leer. Füge oben etwas hinzu.';

  @override
  String shoppingOpenHeader(int count) {
    return 'Zu besorgen ($count)';
  }

  @override
  String shoppingDoneHeader(int count) {
    return 'Erledigt ($count)';
  }

  @override
  String get shoppingClearDone => 'Erledigte entfernen';

  @override
  String shoppingClearConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erledigte Einträge für die ganze Familie entfernen?',
      one: '1 erledigten Eintrag für die ganze Familie entfernen?',
    );
    return '$_temp0';
  }

  @override
  String shoppingCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge entfernt',
      one: '1 Eintrag entfernt',
    );
    return '$_temp0';
  }

  @override
  String get shoppingEditTitle => 'Eintrag bearbeiten';

  @override
  String get shoppingEdit => 'Bearbeiten';

  @override
  String get shoppingDelete => 'Löschen';

  @override
  String shoppingMarkDone(String name) {
    return '$name als erledigt markieren';
  }

  @override
  String shoppingMarkOpen(String name) {
    return '$name wieder auf die Liste setzen';
  }

  @override
  String shoppingLastBy(String name) {
    return 'zuletzt von $name';
  }

  @override
  String get shoppingLastByYou => 'zuletzt von dir';

  @override
  String get shoppingLimit =>
      'Der Einkaufszettel ist voll (höchstens 300 Einträge). Entferne erledigte Einträge.';

  @override
  String get shoppingInvalid =>
      'Dieser Eintrag ist ungültig (leer, zu lang oder mit unzulässigen Zeichen).';

  @override
  String get todayOnlineHeader => 'Wer ist online';

  @override
  String get todayNobodyOnline => 'Gerade ist sonst niemand online.';

  @override
  String todayShoppingOpen(int count) {
    return 'Einkaufszettel: $count offen';
  }

  @override
  String get privacy10Title =>
      'Online-Status, Lesebestätigung, Einzelchats, Einkaufszettel, Avatar';

  @override
  String get privacy10Body =>
      'Der Online-Status („online“ oder „offline“ mit Zeitpunkt) wird nur als Ende-zu-Ende-verschlüsselte Gerätenachricht an Geräte beigetretener Familienmitglieder gesendet. Die App hält den empfangenen Status nur im Arbeitsspeicher und führt daraus keinen dauerhaften Verlauf; für die Zustellung kann der Server verschlüsselte Gerätenachrichten vorübergehend vorhalten. Du kannst das Teilen in den Einstellungen ausschalten; der Anbieter kann dennoch Verbindungszeitpunkte erkennen. Die Lesebestätigung („Gelesen“ unter deinen Nachrichten) ist als öffentlicher Lesemarker für den Server und den Anbieter deiner Gesprächspartner sichtbar (wer hat bis zu welcher Nachricht und wann gelesen); sie ist standardmäßig an, du kannst sie in den Einstellungen ausschalten, dann sendest du nur private Marker und siehst auch nicht, wer gelesen hat. Bereits gesendete Bestätigungen lassen sich nicht zurücknehmen. Einzelchats sind verschlüsselte Räume zwischen zwei Familienmitgliedern. Der Einkaufszettel wird wie geteilte Termine verschlüsselt im Familienraum übertragen und liegt verschlüsselt auf deinem Gerät; alle Familienmitglieder können ihn ändern. Geteilte Termine können außer dir auch Moderatoren ändern (löschen nur du); die Familie sieht dann, wer zuletzt geändert hat, laut Absender. Dein Avatar ist eine Ausnahme: Die Wahl eines der zwölf eingebauten Avatare liegt als Raumzustand im Familienraum und ist nicht Ende-zu-Ende-verschlüsselt. Ein eigenes Foto als Avatar ist dagegen Ende-zu-Ende-verschlüsselt: Alle Familienmitglieder sehen es, der Server nur Größe und Zeitpunkt. Moderatoren können es aus der Anzeige nehmen. Beim Ändern oder Entfernen werden frühere Kopien nur nach bestem Bemühen beim Server geschwärzt; wer das Foto schon erhalten hat, behält es, auch ausgetretene Mitglieder. Bei Kindern sollten Sorgeberechtigte einwilligen. Der Server und alle Familienmitglieder sehen, welches Symbol du gewählt hast; die Wahl bleibt im Raum stehen, auch wenn du entfernt wirst oder dein Konto gelöscht wird. Der Server sieht sonst nur die Metadaten, die er immer sieht (siehe „Was sieht der Server?“).';

  @override
  String onbFamilyFound(String name) {
    return 'Familie „$name“ gefunden – du bist bereits Mitglied. Die Einrichtung wird abgeschlossen.';
  }

  @override
  String get settingsAccent => 'Akzentfarbe';

  @override
  String get settingsAccentHint =>
      'Neonfarbe für Schaltflächen, Auswahl und Hervorhebungen. Gilt im hellen und im dunklen Design.';

  @override
  String get accentTeal => 'Türkis';

  @override
  String get accentMagenta => 'Magenta';

  @override
  String get accentViolet => 'Violett';

  @override
  String get accentSky => 'Himmelblau';

  @override
  String get accentLime => 'Limette';

  @override
  String get accentOrange => 'Orange';

  @override
  String get accentRose => 'Rosé';

  @override
  String get accentGreen => 'Grün';

  @override
  String get menuOpen => 'Menü öffnen';

  @override
  String menuVersion(String version) {
    return 'Version $version';
  }

  @override
  String get menuTitle => 'Menü';

  @override
  String get chatReport => 'Nachricht melden';

  @override
  String chatBlockSender(String name) {
    return '$name blockieren';
  }

  @override
  String get reportTitle => 'Nachricht melden';

  @override
  String reportIntro(String server) {
    return 'Die Meldung geht an den Betreiber deines Servers ($server). Er kann den verschlüsselten Inhalt nicht lesen. Übertragen werden die Kennung der Nachricht und die des Raums, der gewählte Grund und dein optionaler Text; die Meldung ist deinem Konto zuordenbar. Dein Text ist für den Betreiber lesbar.';
  }

  @override
  String get reportCategorySpam => 'Spam oder Werbung';

  @override
  String get reportCategoryHarassment => 'Belästigung oder Beleidigung';

  @override
  String get reportCategoryInappropriate => 'Unangemessener Inhalt';

  @override
  String get reportCategoryOther => 'Anderer Grund';

  @override
  String get reportDetailsHint => 'Optional: Was ist passiert?';

  @override
  String get reportSend => 'Melden';

  @override
  String get reportDone => 'Meldung gesendet.';

  @override
  String get reportBlockOffer => 'Absender blockieren';

  @override
  String blockConfirmTitle(String name) {
    return '$name blockieren?';
  }

  @override
  String blockConfirmBody(String name) {
    return 'Nachrichten und der Einzelchat von $name werden auf diesem Gerät ausgeblendet. $name erfährt davon nichts und bleibt Mitglied der Familie. Du kannst die Blockierung jederzeit in den Einstellungen aufheben.';
  }

  @override
  String get blockConfirmAction => 'Blockieren';

  @override
  String blockDone(String name) {
    return '$name ist blockiert.';
  }

  @override
  String get unblockAction => 'Blockierung aufheben';

  @override
  String unblockDone(String name) {
    return 'Blockierung von $name aufgehoben.';
  }

  @override
  String get memberBlockedBadge => 'Blockiert';

  @override
  String get settingsBlockedUsers => 'Blockierte Mitglieder';

  @override
  String get settingsBlockedUsersHint =>
      'Nachrichten blockierter Mitglieder werden ausgeblendet.';

  @override
  String get blockedUsersEmpty => 'Du hast niemanden blockiert.';

  @override
  String get privacy11Title => 'Melden und Blockieren';

  @override
  String get privacy11Body =>
      'Blockierte Mitglieder merkt sich die App nur auf diesem Gerät (verschlüsselte Datenbank); sie werden nicht übertragen. Meldest du eine Nachricht, erhält der Betreiber deines Servers die Kennung der Nachricht und die des Raums, den gewählten Grund und deinen optionalen Text; die Meldung ist deinem Konto zuordenbar. Die App übermittelt dabei keine entschlüsselte Kopie der Nachricht; den verschlüsselten Inhalt kann der Betreiber nicht lesen.';

  @override
  String get privacyContactsTitle => 'Kontakte und Gruppen';

  @override
  String get privacyContactsBody =>
      'Kontakte und Gruppen sind optional und standardmäßig aus. Schaltest du sie ein, speichert die App eine Kontaktliste: je Kontakt die Benutzer-ID, ein Feld für einen Spitznamen, den Zustand (angefragt, bestätigt, blockiert) und, soweit bekannt, die Raumkennung des gemeinsamen Chats, je Gruppe deren Raumkennung, dazu ob Kontakte eingeschaltet sind, und zu jedem Eintrag den Zeitpunkt der letzten Änderung. Die Liste liegt verschlüsselt im privaten Raum deines Kontos und in der Datenbank auf deinen Geräten; im privaten Raum ist jede übertragene Änderung ein neues Ereignis, frühere Fassungen und Vermerke über entfernte Kontakte und verlassene Gruppen bleiben in dessen Verlauf. Anzeigenamen deiner Kontakte und der Mitglieder deiner Gruppen stammen aus deren Profil, stehen nicht in dieser Liste und liegen mit den Chats verschlüsselt in der Datenbank auf deinen Geräten, auch die von Personen, deren Anfrage oder Einladung noch nicht angenommen ist. Welchen Sicherheitsschlüssel deine Kontakte und Gruppenmitglieder verwenden, vermerkt die App, um Änderungen zu erkennen, verschlüsselt auf dem jeweiligen Gerät, höchstens bis zum Abmelden. Für Familienmitglieder kann der Vermerk zusätzlich in den Kontodaten deines Kontos beim Anbieter liegen, nicht Ende-zu-Ende-verschlüsselt; dort bleibt er auch, wenn sie später keine Familienmitglieder mehr sind, auch nach einem Familienwechsel. Aus früheren App-Versionen können dort auch Vermerke über Personen stehen, die damals in die Familie eingeladen waren oder eine Beitrittsanfrage gestellt hatten; auch sie bleiben dort. Für alle anderen liegt er nur auf dem Gerät. Der Inhalt von Nachrichten ist Ende-zu-Ende-verschlüsselt. Dein Server und die Server deiner Kontakte sehen aber, wer mit wem wann und in welchem Raum schreibt; Gruppennamen und Anzeigenamen sind für sie im Klartext sichtbar. In einer Gruppe sieht jedes Mitglied Anzeigenamen und Benutzer-ID aller anderen; neue Mitglieder können Nachrichten von vor ihrer Einladung nicht lesen. Termine, Listen und Online-Status werden nie an Kontakte gesendet und nie in Gruppen geteilt. In Chats mit Kontakten und in Gruppen sendet die App nie öffentliche Lesebestätigungen, an kein Mitglied, unabhängig von „Lesebestätigung senden“. „Prüfen“ fragt deinen Server und den Server der gesuchten Person, höchstens 20 Mal je Stunde. Die App liest dein Adressbuch nicht und prüft kein Alter; Moderatoren können Kontakte außerhalb der Familie für ein Mitglied sperren, und nur diese App setzt das durch.';

  @override
  String get privacy11BodyContacts =>
      'Blockierte Konten merkt sich die App auf diesem Gerät (verschlüsselte Datenbank). Mit eingeschalteten Kontakten wird eine Blockierung im Bereich Kontakte (Kontakte, Anfragen, Gruppen) zusätzlich verschlüsselt im privaten Raum deines Kontos vermerkt, damit sie auf allen deinen Geräten gilt, aber nur, wenn die Person beim Blockieren nicht im Familienraum steht. Blockierst du Personen im Familienraum (Familienmitglieder, in die Familie Eingeladene und Personen mit Beitrittsanfrage) oder blockierst du jemanden im Familienchat oder in Einzelchats der Familie, gilt die Blockierung nur auf dem Gerät, auf dem du sie setzt. Meldest du eine Nachricht, erhält der Betreiber deines Servers die Kennung der Nachricht und die des Raums, den gewählten Grund und deinen optionalen Text; die Meldung ist deinem Konto zuordenbar. Die App übermittelt dabei keine entschlüsselte Kopie der Nachricht; den verschlüsselten Inhalt kann der Betreiber nicht lesen.';

  @override
  String get familyInviteMail => 'Per E-Mail senden';

  @override
  String get inviteMailSubject => 'Einladung zu FamilyNexus';

  @override
  String inviteMailBody(String link, String validity) {
    return 'Hallo,\n\nich lade dich in unsere Familie bei FamilyNexus ein – Familienkalender und Chat, privat und verschlüsselt.\n\nSo geht’s (ca. 2 Minuten):\n1. Installiere die App FamilyNexus.\n2. Tippe auf diesen Link – oder öffne die App, wähle „Ich wurde eingeladen“ und füge den Link ein:\n\n$link\n\n3. Lege dein Konto an.\n4. Ein Moderator muss deine Anfrage bestätigen, bevor du aufgenommen wirst. Sag mir bitte kurz Bescheid, sobald du sie gestellt hast, denn Moderatoren werden nicht benachrichtigt.\n\nDer Link ist $validity gültig. Auch die Bestätigung muss in diese Zeit fallen.';
  }

  @override
  String get familyInviteMailFailed =>
      'Kein Mailprogramm gefunden. Der Link wurde stattdessen kopiert.';

  @override
  String get onbInvitedTitle => 'Du wurdest eingeladen';

  @override
  String onbInvitedJoin(String family) {
    return '„$family“ beitreten';
  }

  @override
  String get onbInvitedOther =>
      'Stattdessen eine neue Familie gründen oder einer anderen beitreten';

  @override
  String get tasksTitle => 'Aufgaben';

  @override
  String get tasksNote =>
      'Nur Moderatoren legen Listen an. Abhaken kann nur die zugewiesene Person.';

  @override
  String get tasksEmpty => 'Noch keine Aufgabenlisten.';

  @override
  String get tasksSectionMine => 'Mir zugewiesen';

  @override
  String get tasksSectionOthers => 'Weitere Listen';

  @override
  String get tasksNew => 'Neue Aufgabenliste';

  @override
  String get tasksEditTitle => 'Aufgabenliste bearbeiten';

  @override
  String get tasksFieldTitle => 'Titel';

  @override
  String get tasksFieldAssignee => 'Zugewiesen an';

  @override
  String get tasksFieldInterval => 'Wiederholung';

  @override
  String get tasksFieldItems => 'Punkte (einer pro Zeile)';

  @override
  String get tasksIntervalDaily => 'Täglich';

  @override
  String get tasksIntervalWeekly => 'Wöchentlich';

  @override
  String get tasksIntervalMonthly => 'Monatlich';

  @override
  String get tasksResetDaily => 'Startet jeden Tag um Mitternacht neu';

  @override
  String tasksAssignedTo(String name) {
    return 'Zugewiesen an $name';
  }

  @override
  String get tasksAssignedToYou => 'Zugewiesen an dich';

  @override
  String tasksProgress(int done, int total) {
    return '$done von $total erledigt';
  }

  @override
  String get tasksDelete => 'Liste löschen';

  @override
  String tasksDeleteConfirm(String title) {
    return 'Liste „$title“ löschen?';
  }

  @override
  String tasksMarkDone(String item) {
    return '$item als erledigt markieren';
  }

  @override
  String tasksMarkUndone(String item) {
    return 'Erledigung von $item zurücknehmen';
  }

  @override
  String get tasksCommentTitle => 'Erledigt';

  @override
  String get tasksCommentHint => 'Kommentar (optional)';

  @override
  String get tasksConfirmDone => 'Erledigt';

  @override
  String tasksDoneOn(String date, String time) {
    return 'Erledigt am $date um $time';
  }

  @override
  String get tasksHistory => 'Verlauf';

  @override
  String get tasksHistoryEmpty => 'Noch keine Einträge.';

  @override
  String tasksHistoryDone(String item) {
    return '$item erledigt';
  }

  @override
  String tasksHistoryUndone(String item) {
    return '$item zurückgenommen';
  }

  @override
  String tasksHistoryLine(String name, String date, String time) {
    return '$name · $date, $time';
  }

  @override
  String get tasksInvalid =>
      'Bitte Titel, Person und mindestens einen Punkt angeben.';

  @override
  String get tasksLimit =>
      'Grenze erreicht: zu viele Aufgabenlisten, Punkte oder Einträge.';

  @override
  String todayTasksOpen(int count) {
    return 'Aufgaben für dich: $count offen';
  }

  @override
  String get privacy12Title => 'Aufgabenlisten';

  @override
  String get privacy12Body =>
      'Aufgabenlisten und ihr Verlauf (wer wann welchen Punkt erledigt hat, inkl. optionalem Kommentar) werden wie geteilte Termine Ende-zu-Ende-verschlüsselt im Familienraum übertragen und liegen verschlüsselt auf deinem Gerät. Alle Familienmitglieder können sie lesen. Ebenso werden Geburts- und Gedenktage (Name der Person und Datum, auch von Dritten und Verstorbenen) sowie Kalender-Themen (Name und Farbe) Ende-zu-Ende-verschlüsselt im Familienraum übertragen. Ferien und Urlaub (Name und Zeitraum; beim Urlaub das Mitglied) werden ebenfalls Ende-zu-Ende-verschlüsselt im Familienraum übertragen und sind für alle Familienmitglieder sichtbar. Moderatoren können den Urlaub anderer ausblenden: Er wird dann im Kalender nicht mehr angezeigt, Name und Zeitraum bleiben aber auf den Geräten und im Raumverlauf gespeichert. Geräte, die den Verlauf erst lesen, nachdem der ausblendende Moderator die Familie verlassen oder seine Rolle verloren hat, können ihn wieder zeigen. Der Server sieht nur die Metadaten, die er immer sieht (siehe „Was sieht der Server?“), dazu die Wahl deines Avatars (Raumzustand, nicht Ende-zu-Ende-verschlüsselt). Ein Avatar-Foto sieht er nicht, nur Größe und Zeitpunkt der verschlüsselten Ereignisse. Kassenbücher: Einträge (Datum, Geschäft, Betrag, Währung, Notiz) und Fotos von Bons liegen Ende-zu-Ende-verschlüsselt in einem eigenen Raum je Buch und verschlüsselt auf deinem Gerät. Nur Moderatoren der Familie nutzen sie; alle Mitglieder eines Buchs sehen alle Einträge und Bons. Wer später eingeladen wird, sieht auch den bisherigen Verlauf, auch frühere Fassungen von Einträgen. Bons werden vor dem Senden verkleinert, Kameradaten und Ortsangaben (EXIF) entfernt; sie können trotzdem Karten- oder Personendaten zeigen. Löschen oder Ändern eines Eintrags erzeugt ein neues Ereignis: Frühere Fassungen bleiben verschlüsselt im Verlauf, bei den Mitgliedern und beim Server; nur die eigene Bon-Datei wird nach bestem Bemühen geschwärzt, wer sie schon erhalten hat, behält sie. Wer entfernt wird oder ein Buch verlässt, behält, was er schon erhalten hat. Der Ersteller kann ein Buch nicht von Hand verlassen; wechselt er die Familie, verlässt sein Gerät das Buch automatisch, danach kann niemand mehr einladen oder entfernen. Tritt jemand aus der Familie aus, kann er im Buch bleiben und neue Einträge sehen, bis der Abgleich auf dem Gerät des Erstellers (online, selbst in der Familie) ihn entfernt; das gilt auch, wenn er nicht mehr Moderator ist.';

  @override
  String get webUnlockTitleCreate => 'Browser-Tresor einrichten';

  @override
  String get webUnlockBodyCreate =>
      'Dieser Browser speichert deine Daten verschlüsselt. Wähle dafür ein Passwort. Es wird nirgends gespeichert und kann nicht wiederhergestellt werden; wer es vergisst, kann nur alle lokalen Daten löschen und sich neu anmelden.';

  @override
  String get webUnlockTitle => 'FamilyNexus entsperren';

  @override
  String get webUnlockBody => 'Gib das Passwort für diesen Browser ein.';

  @override
  String get webPassword => 'Passwort';

  @override
  String get webPasswordRepeat => 'Passwort wiederholen';

  @override
  String get webPasswordTooShort => 'Mindestens 10 Zeichen.';

  @override
  String get webPasswordMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get webPasswordWrong => 'Falsches Passwort.';

  @override
  String get webVaultFailed =>
      'Der Tresor konnte nicht geöffnet werden. Mögliche Gründe: Die Seite wird nicht über eine sichere Verbindung (https) geladen, oder der Speicher des Browsers ist voll oder gesperrt.';

  @override
  String get webWipeFailed =>
      'Die Daten konnten nicht gelöscht werden. Prüfe, ob der Speicher des Browsers gesperrt ist, und versuche es erneut.';

  @override
  String get webUnlockAction => 'Entsperren';

  @override
  String get webCreateAction => 'Tresor anlegen';

  @override
  String get webUnlockBusy => 'Wird entsperrt …';

  @override
  String get webWipeBusy => 'Wird gelöscht …';

  @override
  String get webForgotPassword =>
      'Passwort vergessen? Alle lokalen Daten löschen';

  @override
  String get webTabBusyTitle => 'FamilyNexus ist schon geöffnet';

  @override
  String get webTabBusyBody =>
      'Die App läuft bereits in einem anderen Tab oder Fenster dieses Browsers. Zwei Tabs gleichzeitig würden die lokalen Daten beschädigen. Schließe den anderen Tab und versuche es erneut.';

  @override
  String get webEmbeddedTitle => 'In fremder Seite geöffnet';

  @override
  String get webEmbeddedBody =>
      'FamilyNexus lässt sich aus Sicherheitsgründen nicht eingebettet in einer anderen Website verwenden. Öffne die App direkt in einem eigenen Tab.';

  @override
  String get privacy13Title => 'Browser-Version';

  @override
  String get privacy13Body =>
      'In der Web-Version liegen deine Daten verschlüsselt im Speicher dieses Browsers (IndexedDB, SQLite3MultipleCiphers). Der Schlüssel dafür ist mit deinem Browser-Passwort geschützt, das nirgends gespeichert wird. Es gibt keinen Bildschirmschutz, keine Erinnerungen und keine Benachrichtigungen, auch nicht bei geöffneter Seite. Auf einem fremden oder gemeinsam genutzten Rechner solltest du die Web-Version nicht verwenden. Die Seite lädt nichts von Drittanbietern nach.';

  @override
  String get startCreateTitle => 'Neue Familie gründen';

  @override
  String get startCreateBody =>
      'Du richtest alles ein und lädst deine Familie danach ein.';

  @override
  String get startInvitedTitle => 'Ich wurde eingeladen';

  @override
  String get startInvitedBody => 'Du hast einen Link oder QR-Code bekommen.';

  @override
  String get startLoginTitle => 'Ich habe schon ein Konto';

  @override
  String get startLoginBody =>
      'Du nutzt FamilyNexus schon, z. B. auf einem anderen Gerät.';

  @override
  String get startHaveAccount => 'Ich habe schon ein Konto';

  @override
  String get regTitle => 'Konto erstellen';

  @override
  String get regNameLabel => 'Wie heißt du?';

  @override
  String get regNameHint => 'z. B. Anna Müller';

  @override
  String get regUsernameLabel => 'Dein Benutzername';

  @override
  String get regUsernameHint =>
      'Damit meldest du dich an. 3 bis 32 Zeichen: Kleinbuchstaben, Ziffern, Punkt, Unterstrich oder Bindestrich.';

  @override
  String get regUsernameFree => 'Der Benutzername ist frei.';

  @override
  String get regUsernameTaken => 'Dieser Benutzername ist schon vergeben.';

  @override
  String regUsernameTakenSuggest(String suggestion) {
    return 'Schon vergeben – wie wäre es mit „$suggestion“?';
  }

  @override
  String regUseSuggestion(String suggestion) {
    return '„$suggestion“ verwenden';
  }

  @override
  String get regUsernameInvalid =>
      'Bitte 3 bis 32 Zeichen: Kleinbuchstaben, Ziffern, Punkt, Unterstrich oder Bindestrich.';

  @override
  String get regPasswordHint =>
      'Mindestens 8 Zeichen. Mit Benutzername und Passwort meldest du dich später auch auf einem neuen Gerät an.';

  @override
  String get passwordShow => 'Passwort anzeigen';

  @override
  String get passwordHide => 'Passwort verbergen';

  @override
  String get accountPasswordRepeat => 'Passwort wiederholen';

  @override
  String get regPasswordMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get regPasswordTooShort =>
      'Das Passwort braucht mindestens 8 Zeichen.';

  @override
  String get regNameMissing => 'Bitte gib deinen Namen ein.';

  @override
  String get regProviderNotReady =>
      'Der Anbieter ist noch nicht bereit. Warte einen Moment oder prüfe die Adresse.';

  @override
  String get passwordChangeTitle => 'Passwort ändern';

  @override
  String get passwordChangeCurrent => 'Aktuelles Passwort';

  @override
  String get passwordChangeNew => 'Neues Passwort';

  @override
  String get passwordChangeHint =>
      'Das neue Passwort gilt für neue Anmeldungen, dein Notfall-Schlüssel bleibt gleich. In der Web-Version bleibt das Passwort für diesen Browser unverändert.';

  @override
  String get passwordChanging => 'Ändere Passwort …';

  @override
  String get passwordChangeLogoutOthers => 'Andere Geräte abmelden';

  @override
  String get passwordChangeLogoutOthersHint =>
      'Melde alle anderen Geräte ab, wenn jemand dein Passwort kennen könnte. Diese Geräte musst du neu anmelden und mit diesem Gerät oder dem Notfall-Schlüssel freischalten; dort noch nicht gesendete Änderungen gehen verloren.';

  @override
  String get passwordChangeConfirm => 'Passwort ändern';

  @override
  String get passwordChangeCurrentMissing =>
      'Bitte gib dein aktuelles Passwort ein.';

  @override
  String get passwordChangeTooLong =>
      'Das neue Passwort darf höchstens 512 Zeichen haben.';

  @override
  String get passwordChangeSame =>
      'Das neue Passwort muss sich vom aktuellen unterscheiden.';

  @override
  String get passwordChangeWrongCurrent =>
      'Das aktuelle Passwort stimmt nicht.';

  @override
  String get passwordChangeUncertain =>
      'Keine Antwort vom Server. Wiederhole den Versuch. Meldet die App dann, das aktuelle Passwort stimme nicht, gilt dein neues Passwort bereits.';

  @override
  String get passwordChangeUnavailable =>
      'Dein Anbieter erlaubt keine Änderung des Passworts in der App.';

  @override
  String get passwordChangeBrowserBody =>
      'Dein Passwort liegt bei deinem Anbieter. Du änderst es auf seiner Kontoseite.';

  @override
  String get passwordChangeBrowserOpen => 'Kontoseite öffnen';

  @override
  String get passwordChanged => 'Passwort geändert.';

  @override
  String get regCreate => 'Konto erstellen';

  @override
  String get regCreating => 'Erstelle Konto …';

  @override
  String get regExtraTitle => 'Noch ein kurzer Schritt';

  @override
  String get regTermsBody =>
      'Der Anbieter möchte, dass du seinen Bedingungen zustimmst.';

  @override
  String get regTermsAgree => 'Ich habe die Bedingungen gelesen und stimme zu.';

  @override
  String get regEmailBody =>
      'Gib deine E-Mail-Adresse ein. Der Anbieter schickt dir einen Bestätigungslink. Die Adresse geht nur an den Anbieter, nicht an uns.';

  @override
  String get regEmailLabel => 'E-Mail-Adresse';

  @override
  String get regEmailInvalid => 'Bitte eine gültige E-Mail-Adresse eingeben.';

  @override
  String get regEmailSend => 'Bestätigung senden';

  @override
  String regEmailSent(String email) {
    return 'Der Anbieter hat eine E-Mail an $email geschickt. Öffne sie und tippe auf den Link. Komm danach hierher zurück.';
  }

  @override
  String get regEmailConfirmed => 'Ich habe bestätigt';

  @override
  String get regEmailResend => 'E-Mail erneut senden';

  @override
  String get regEmailNotYet =>
      'Noch nicht bestätigt. Bitte öffne den Link in der E-Mail (auch im Spam-Ordner nachsehen).';

  @override
  String get regTokenBody =>
      'Dieser Anbieter gibt Konten nur mit einem Zugangscode frei. Du bekommst ihn vom Anbieter (nicht der Einladungslink der Familie).';

  @override
  String get regTokenLabel => 'Zugangscode des Anbieters';

  @override
  String get regTokenWrong => 'Der Code passt nicht. Bitte prüfe ihn.';

  @override
  String get regCaptchaBody =>
      'Bitte bestätige auf der Seite des Anbieters kurz, dass du kein Roboter bist. Schließe die Seite danach (in der App über „Fertig“, im Browser einfach das Fenster); es geht hier automatisch weiter.';

  @override
  String get regCaptchaOpen => 'Seite öffnen';

  @override
  String get regCaptchaDone => 'Ich bin fertig';

  @override
  String get regCaptchaNotYet =>
      'Noch nicht abgeschlossen. Bitte beende die Bestätigung auf der Seite des Anbieters.';

  @override
  String get regCaptchaNoPage =>
      'Die Seite konnte nicht geöffnet werden. Bitte versuche es noch einmal.';

  @override
  String regOAuthIntro(String host) {
    return 'Bei $host legst du dein Konto auf der Seite des Anbieters an. Danach kommst du automatisch hierher zurück.';
  }

  @override
  String regOAuthCreate(String host) {
    return 'Konto bei $host erstellen';
  }

  @override
  String regExternalBody(String host) {
    return 'Bei $host kann die App kein Konto anlegen. Erstelle es auf der Webseite des Anbieters und melde dich danach hier an.';
  }

  @override
  String get regExternalOpen => 'Webseite öffnen';

  @override
  String get regExternalLogin => 'Ich habe ein Konto – anmelden';

  @override
  String get regElementOpen => 'Element starten';

  @override
  String regElementMissing(String host) {
    return 'Element ist nicht installiert. Du kannst es hier laden und dort ein Konto beim Server $host anlegen. Danach hier „Ich habe ein Konto – anmelden“ wählen.';
  }

  @override
  String get regElementDownload => 'Element laden';

  @override
  String familyRequestCheckCode(String id) {
    return 'Anfrage über den Familien-Code (ohne Link) – nur bestätigen, wenn du $id kennst und erwartest';
  }

  @override
  String get familyCodeTitle => 'Familien-Code';

  @override
  String get familyCodeHint =>
      'Wer deiner Familie ohne Link beitreten will, gibt diesen Code ein. Du musst die Anfrage danach ausdrücklich bestätigen.';

  @override
  String get familyCodeCopy => 'Code kopieren';

  @override
  String get familyCodeCopied => 'Code kopiert';

  @override
  String get joinCodeTitle => 'Ohne Link beitreten (Familien-Code)';

  @override
  String get joinCodeHint =>
      'Frag einen Moderator nach dem Familien-Code. Er muss deine Anfrage bestätigen.';

  @override
  String get joinCodeLabel => 'Familien-Code';

  @override
  String get joinCodeInvalid =>
      'Das ist kein gültiger Familien-Code. Er beginnt mit „!“ und enthält einen Server, z. B. !abc:matrix.org.';

  @override
  String get joinRejected =>
      'Deine Anfrage wurde abgelehnt. Frag bei der Familie nach, ob sie dich einladen möchte, und versuche es dann mit einem neuen Link.';

  @override
  String get joinRejectedOk => 'Verstanden';

  @override
  String get joinDiagnosticDetails => 'Details';

  @override
  String get joinDiagnosticTitle => 'Technische Angaben';

  @override
  String get joinDiagnosticCopy => 'Kopieren';

  @override
  String get joinDiagnosticCopied => 'Kopiert';

  @override
  String tabFamilyRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Familie – $count offene Anfragen',
      one: 'Familie – 1 offene Anfrage',
    );
    return '$_temp0';
  }

  @override
  String tabTasksOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aufgaben – $count offene',
      one: 'Aufgaben – 1 offene',
    );
    return '$_temp0';
  }

  @override
  String get familyInviteServerLabel => 'Konto-Server für Neue';

  @override
  String get familyInviteServerHint =>
      'Auf diesem Server legen Neulinge ihr Konto an und melden sich an. Leer lassen = dein Server. Der Familienraum bleibt, wo er ist.';

  @override
  String get familyInviteServerApply => 'Neuen Link erzeugen';

  @override
  String get familyInviteServerInvalid =>
      'Das ist keine gültige Server-Adresse.';

  @override
  String oauthWaiting(String host) {
    return 'Bitte auf der Seite von $host fortfahren … Danach geht es hier automatisch weiter.';
  }

  @override
  String loginOAuthIntro(String host) {
    return 'Bei $host meldest du dich auf der Seite des Anbieters an. Danach kommst du automatisch hierher zurück.';
  }

  @override
  String loginOAuth(String host) {
    return 'Bei $host anmelden';
  }

  @override
  String get loginSessionEndedNotice =>
      'Deine Sitzung wurde beendet, zum Beispiel weil das Konto oder die Anmeldung beim Anbieter nicht mehr gültig ist. Melde dich neu an.';

  @override
  String get loginNoAccount => 'Noch kein Konto? Jetzt erstellen';

  @override
  String get advTitle => 'Erweitert';

  @override
  String advServerInfo(String host) {
    return 'Dein Konto liegt bei $host.';
  }

  @override
  String advChecking(String host) {
    return 'Verbinde mit $host …';
  }

  @override
  String get advEnterProvider => 'Bitte gib die Adresse des Anbieters ein.';

  @override
  String advUnreachable(String host) {
    return '$host ist gerade nicht erreichbar. Prüfe deine Internetverbindung.';
  }

  @override
  String get advExplain =>
      'FamilyNexus nutzt das offene Matrix-Netz. Dein Konto liegt bei einem Anbieter deiner Wahl – oder auf einem eigenen Server.';

  @override
  String advStandardProvider(String host) {
    return '$host (empfohlen)';
  }

  @override
  String get advOtherProvider => 'Anderen Anbieter verwenden';

  @override
  String get advProviderLabel => 'Adresse des Anbieters';

  @override
  String get advProviderHint => 'z. B. matrix.beispiel.de';

  @override
  String get keyTitle => 'Dein Notfall-Schlüssel';

  @override
  String get keyIntro =>
      'Deine Nachrichten und Termine sind verschlüsselt. Damit du sie auch auf einem neuen Handy wieder öffnen kannst, bekommst du jetzt einen Notfall-Schlüssel – wie einen Ersatzschlüssel für die Haustür.';

  @override
  String get keyCreate => 'Notfall-Schlüssel erstellen';

  @override
  String get keyCreating => 'Erstelle …';

  @override
  String get keyShownIntro =>
      'Wenn du dein Handy verlierst, brauchst du diesen Schlüssel, um deine Nachrichten wiederzubekommen. Niemand sonst – auch wir nicht – kann ihn wiederherstellen. Er wird nur jetzt angezeigt.';

  @override
  String get keyCopy => 'Kopieren';

  @override
  String get keyCopied =>
      'Kopiert. Füge ihn z. B. in deinen Passwort-Manager ein. Die App versucht, die Zwischenablage nach einer Minute zu leeren. Lösche sie im Zweifel selbst.';

  @override
  String get keySave => 'Als Datei speichern';

  @override
  String get keySavedFile =>
      'Gespeichert. Bewahre die Datei sicher auf – am besten ausgedruckt.';

  @override
  String get keyPrintHint =>
      'Tipp: Speichere die Datei und drucke sie aus – oder schreibe den Schlüssel auf Papier ab.';

  @override
  String get keySavedCheck =>
      'Ich habe den Notfall-Schlüssel sicher aufbewahrt.';

  @override
  String get keyFileName => 'FamilyNexus-Notfall-Schluessel.txt';

  @override
  String keyFileBody(String user, String provider, String key, String date) {
    return 'FamilyNexus – Notfall-Schlüssel\n\nKonto: $user\nAnbieter: $provider\nErstellt am: $date\n\nNotfall-Schlüssel:\n$key\n\nSo nutzt du ihn: Installiere FamilyNexus auf dem neuen Gerät, wähle „Ich habe schon ein Konto“, melde dich an und gib bei „Dieses Gerät freischalten“ den Notfall-Schlüssel ein.\n\nBewahre dieses Blatt sicher auf und gib es niemandem.';
  }

  @override
  String get keyRestoreTitle => 'Dieses Gerät freischalten';

  @override
  String get keyRestoreIntro =>
      'Dein Konto ist schon abgesichert. Schalte dieses Gerät frei – mit einem anderen Gerät, auf dem du angemeldet bist, oder mit deinem Notfall-Schlüssel.';

  @override
  String keyVerifyWithDevice(String device) {
    return 'Mit „$device“ bestätigen';
  }

  @override
  String get keyNoOtherDevice =>
      'Kein anderes Gerät gefunden. Nutze deinen Notfall-Schlüssel.';

  @override
  String get keyRestoreLabel => 'Notfall-Schlüssel';

  @override
  String get keyRestoreButton => 'Freischalten';

  @override
  String get keyRestoring => 'Schalte frei …';

  @override
  String get keyRestoreFailed =>
      'Der Notfall-Schlüssel passt nicht. Bitte prüfe ihn noch einmal.';

  @override
  String get keyRenewTitle => 'Neuer Notfall-Schlüssel';

  @override
  String get keyRenewIntro =>
      'Du hast deinen Notfall-Schlüssel verloren oder willst ihn ersetzen? Dann erstelle hier einen neuen. Danach gilt in der App nur noch der neue – bewahre nur ihn auf. Ist der alte in fremde Hände geraten, schützt dich das nicht vollständig. Deine Nachrichten, Termine und Geräte bleiben, wie sie sind.';

  @override
  String get keyRenew => 'Neuen Notfall-Schlüssel erstellen';

  @override
  String get securityKeyRenewHint =>
      'Falls du ihn verloren hast. In der App gilt danach nur der neue.';

  @override
  String get inviteStepTitle => 'Einladung';

  @override
  String get inviteStepBody =>
      'Füge den Einladungslink ein, den du bekommen hast. Hast du einen QR-Code? Scanne ihn mit der Kamera-App – FamilyNexus öffnet sich dann von selbst.';

  @override
  String get inviteStepNoLink =>
      'Kein Link? Bitte die Person, die dich einlädt, dir einen zu schicken.';

  @override
  String joinCardBody(String family, String inviter, String server) {
    return 'Du trittst der Familie „$family“ bei. Eingeladen hat dich $inviter (Konto bei $server).';
  }

  @override
  String joinCardBodyNoName(String inviter, String server) {
    return 'Du trittst einer Familie bei. Eingeladen hat dich $inviter (Konto bei $server).';
  }

  @override
  String joinCardNote(String inviter) {
    return 'Angaben laut Einladung. Ein Moderator muss deine Anfrage bestätigen, bevor du aufgenommen wirst.';
  }

  @override
  String get joinCardDetails => 'Details';

  @override
  String get joinCardDetailsInviter => 'Benutzer-ID der einladenden Person';

  @override
  String get joinCardDetailsServer => 'Server der Familie';

  @override
  String get joinDiscard => 'Verwerfen';

  @override
  String get joinSending => 'Sende …';

  @override
  String joinWaiting(String inviter) {
    return 'Fast geschafft! $inviter muss dich noch bestätigen. Sag kurz Bescheid – du kannst die App so lange schließen.';
  }

  @override
  String get joinAlreadyInFamily => 'Du bist bereits in einer Familie.';

  @override
  String get familyNameHint => 'z. B. Familie Müller';

  @override
  String familyCreatedTitle(String name) {
    return 'Fertig! „$name“ ist eingerichtet.';
  }

  @override
  String get familyCreatedBody =>
      'Lade jetzt deine Familie ein – per QR-Code, E-Mail oder Link. Du kannst das auch später unter „Familie“ tun.';

  @override
  String get familyInviteNow => 'Jetzt einladen';

  @override
  String get later => 'Später';

  @override
  String get familySwitchToJoin => 'Ich wurde doch eingeladen';

  @override
  String get familySwitchToCreate => 'Stattdessen eine neue Familie gründen';

  @override
  String get familyInviteIntro =>
      'Lade Familienmitglieder ein. Sie bekommen einen Link oder QR-Code und schicken dir eine Anfrage, die du bestätigst.';

  @override
  String get familyInviteSomeone => 'Jemanden einladen';

  @override
  String get familyInviteScanHint =>
      'Lass die Person diesen Code mit der Kamera ihres Handys scannen – oder schick ihr den Link.';

  @override
  String familyRequestFrom(String name) {
    return '$name möchte beitreten';
  }

  @override
  String get errUsernameTaken => 'Dieser Benutzername ist schon vergeben.';

  @override
  String get errUsernameInvalid =>
      'Dieser Benutzername ist nicht erlaubt. Bitte wähle einen anderen.';

  @override
  String get errWeakPassword =>
      'Das Passwort ist zu schwach. Bitte nimm ein sichereres Passwort.';

  @override
  String get errRegistrationDisabled =>
      'Bei diesem Anbieter kann die App kein Konto anlegen. Erstelle es auf seiner Webseite.';

  @override
  String get errEmailInUse =>
      'Diese E-Mail-Adresse wird schon für ein anderes Konto verwendet.';

  @override
  String get errOAuthCancelled =>
      'Die Anmeldung beim Anbieter wurde nicht abgeschlossen. Bitte versuche es noch einmal.';

  @override
  String get errOAuthAborted =>
      'Die Anmeldung beim Anbieter wurde nicht abgeschlossen. Du kannst es jederzeit noch einmal versuchen.';

  @override
  String joinCardServerMismatch(String family, String inviter) {
    return 'Achtung: Die Familie liegt bei $family, die einladende Person aber bei $inviter. Tritt nur bei, wenn du diese Einladung wirklich erwartet hast.';
  }

  @override
  String get weekdayLongMon => 'Montag';

  @override
  String get weekdayLongTue => 'Dienstag';

  @override
  String get weekdayLongWed => 'Mittwoch';

  @override
  String get weekdayLongThu => 'Donnerstag';

  @override
  String get weekdayLongFri => 'Freitag';

  @override
  String get weekdayLongSat => 'Samstag';

  @override
  String get weekdayLongSun => 'Sonntag';

  @override
  String get tasksBadgeWeekdays => 'Mo–Fr';

  @override
  String get tasksFieldDescription => 'Erklärung (optional)';

  @override
  String get tasksDescriptionHint => 'z. B. was genau zu tun ist';

  @override
  String get tasksRepeatMonthlyWeekday => 'Monatlich nach Wochentag';

  @override
  String get tasksRepeatMonthlyDate => 'Monatlich nach Datum';

  @override
  String get tasksDailyAllDays => 'Alle Wochentage (auch Samstag und Sonntag)';

  @override
  String get tasksDailyWeekdays => 'Montag bis Freitag (ohne Wochenende)';

  @override
  String get tasksFieldWeekday => 'Wochentag';

  @override
  String get tasksFieldOrdinal => 'Welcher';

  @override
  String get tasksFieldDay => 'Tag des Monats';

  @override
  String get tasksOrdinal1 => 'Erster';

  @override
  String get tasksOrdinal2 => 'Zweiter';

  @override
  String get tasksOrdinal3 => 'Dritter';

  @override
  String get tasksOrdinal4 => 'Vierter';

  @override
  String get tasksOrdinalLast => 'Letzter';

  @override
  String get tasksOrdinalInText1 => 'ersten';

  @override
  String get tasksOrdinalInText2 => 'zweiten';

  @override
  String get tasksOrdinalInText3 => 'dritten';

  @override
  String get tasksOrdinalInText4 => 'vierten';

  @override
  String get tasksOrdinalInTextLast => 'letzten';

  @override
  String get tasksRuleWeekdays => 'Montag bis Freitag';

  @override
  String tasksRuleWeekly(String weekday) {
    return 'Wöchentlich am $weekday';
  }

  @override
  String tasksRuleMonthlyWeekday(String ordinal, String weekday) {
    return 'Monatlich am $ordinal $weekday';
  }

  @override
  String tasksRuleMonthlyDate(int day) {
    return 'Monatlich am $day.';
  }

  @override
  String get tasksResetWeekdays =>
      'Startet montags bis freitags neu, nicht am Wochenende';

  @override
  String tasksResetWeeklyOn(String weekday) {
    return 'Startet jeden $weekday neu';
  }

  @override
  String tasksResetMonthlyWeekday(String ordinal, String weekday) {
    return 'Startet jeden Monat am $ordinal $weekday neu';
  }

  @override
  String tasksResetMonthlyDate(int day) {
    return 'Startet jeden Monat am $day. neu';
  }

  @override
  String tasksResetMonthlyDateShort(int day) {
    return 'Startet jeden Monat am $day. neu – in Monaten ohne diesen Tag am letzten Tag des Monats';
  }

  @override
  String tasksNextReset(String date) {
    return 'Nächster Neustart: $date';
  }

  @override
  String get tasksDescriptionTooLong =>
      'Die Erklärung ist zu lang. Bitte kürze sie etwas.';

  @override
  String get joinLinkNotALink =>
      'Das ist kein Einladungslink. Ein Einladungslink beginnt mit „https://carpeasrael.github.io/FamilyNexus/join/“ oder „familynexus://join“.';

  @override
  String get joinLinkDamaged =>
      'Der Link ist unvollständig oder beschädigt – oft passiert das beim Weiterleiten. Bitte kopiere ihn noch einmal vollständig oder scanne den QR-Code.';

  @override
  String get joinLinkExpired =>
      'Dieser Einladungslink ist abgelaufen. Bitte die Person, die dich einlädt, um einen neuen Link.';

  @override
  String get joinLinkNewerVersion =>
      'Dieser Link stammt aus einer neueren Version von FamilyNexus. Bitte aktualisiere die App und versuche es noch einmal.';

  @override
  String joinCardLocalServer(String server) {
    return 'Achtung: Diese Familie liegt auf einem Server im Heimnetz ($server). Er ist nur erreichbar, wenn dein Gerät im selben Netz ist (z. B. im WLAN der Familie). Fahre nur fort, wenn du diese Einladung erwartet hast.';
  }

  @override
  String inviteValidityDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get familyInviteValidityLabel => 'Gültig für';

  @override
  String inviteValidityInSentence(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: 'einen Tag',
    );
    return '$_temp0';
  }

  @override
  String joinCardLocalOtherAccount(String family, String own) {
    return 'Diese Familie liegt auf einem Server im Heimnetz ($family). Mit deinem Konto bei $own kannst du ihr nicht beitreten. Lege stattdessen ein Konto bei $family an (dazu abmelden und „Ich wurde eingeladen“ wählen).';
  }

  @override
  String advLocalConsent(String host) {
    return 'Die Einladung verweist auf einen Server im Heimnetz ($host). Verbinde dich nur, wenn du die Einladung erwartet hast und im selben Netz bist (z. B. im WLAN der Familie).';
  }

  @override
  String advLocalConnect(String host) {
    return 'Mit $host verbinden';
  }

  @override
  String get settingsStorageTitle => 'Speicherorte';

  @override
  String get settingsStorageDbDir => 'Datenbank-Ordner';

  @override
  String get settingsStorageBrowser =>
      'Browser-Speicher (IndexedDB) dieser Webadresse';

  @override
  String get settingsStorageAppDb =>
      'App-Daten: Termine, Listen, Einstellungen (verschlüsselt)';

  @override
  String get settingsStorageMatrixDb =>
      'Chat- und Abgleichsdaten: Matrix (verschlüsselt)';

  @override
  String get settingsStorageKeys => 'Datenbankschlüssel';

  @override
  String get settingsStorageOnline => 'Online beim Matrix-Anbieter';

  @override
  String get keyStoreAndroid => 'Android Keystore (an dieses Gerät gebunden)';

  @override
  String get keyStoreApple => 'Schlüsselbund des Geräts (nicht in iCloud)';

  @override
  String get keyStoreLinux => 'Schlüsselbund des Systems (Secret Service)';

  @override
  String get keyStoreLinuxFlatpak =>
      'Geschützte Ablage der Flatpak-Sandbox (Secret-Portal)';

  @override
  String get keyStoreWindows => 'Windows-Anmeldeinformationsverwaltung';

  @override
  String get keyStoreBrowser =>
      'Passwortgeschützter Tresor im Browser-Speicher (localStorage)';

  @override
  String get settingsReportLocal =>
      'Datenübersicht: alle lokal gespeicherten Daten zeigen';

  @override
  String get settingsReportOnline =>
      'Datenübersicht: alle online gespeicherten Daten zeigen';

  @override
  String get settingsReportOpen => 'Datenübersicht: gespeicherte Datei öffnen';

  @override
  String get reportLocalTitle => 'Lokal gespeicherte Daten';

  @override
  String get reportOnlineTitle => 'Online gespeicherte Daten';

  @override
  String get reportWarning =>
      'Die Übersicht zeigt deine Daten im Klartext. Beim Kopieren verlassen sie den verschlüsselten Speicher der App. Eine gespeicherte Datei verschlüsselt die App mit einem Passwort.';

  @override
  String get reportCopy => 'Kopieren';

  @override
  String get reportCopied =>
      'Übersicht kopiert. Die App versucht, die Zwischenablage nach einer Minute zu leeren. Lösche sie im Zweifel selbst.';

  @override
  String get reportSave => 'Als Datei speichern';

  @override
  String get reportSaved => 'Übersicht gespeichert.';

  @override
  String get exportPwTitle => 'Übersicht verschlüsseln';

  @override
  String get exportPwHint =>
      'Ohne dieses Passwort kann niemand die Datei öffnen, auch du nicht. Die App speichert es nicht.';

  @override
  String get exportPwSuggested => 'Vorgeschlagenes Passwort';

  @override
  String get exportPwSuggestedHint =>
      'Sieben zufällige Wörter. Schreib sie genau so auf, mit den Bindestrichen.';

  @override
  String get exportPwOther => 'Anderes vorschlagen';

  @override
  String get exportPwNoted => 'Ich habe das Passwort notiert';

  @override
  String get exportPwOwn => 'Eigenes Passwort';

  @override
  String get exportPwOwnHint => 'Mindestens 14 Zeichen';

  @override
  String get exportPwRepeat => 'Passwort wiederholen';

  @override
  String get exportPwTooShort =>
      'Das Passwort muss mindestens 14 Zeichen haben.';

  @override
  String get exportPwTooLong =>
      'Das Passwort darf höchstens 512 Zeichen haben.';

  @override
  String get exportPwMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get exportEncrypting =>
      'Wird verschlüsselt … Das kann einige Sekunden dauern.';

  @override
  String get exportDecrypting =>
      'Wird entschlüsselt … Das kann einige Sekunden dauern.';

  @override
  String get exportTooLargeSave =>
      'Die Übersicht ist zu groß zum Speichern (höchstens 8 MiB).';

  @override
  String get exportOpenTitle => 'Gespeicherte Übersicht';

  @override
  String get exportOpenPwTitle => 'Passwort der Datei';

  @override
  String get exportOpenPwHint =>
      'Gib das Passwort ein, das beim Speichern festgelegt wurde.';

  @override
  String get exportOpenChoose => 'Datei wählen';

  @override
  String get exportOpenedNote =>
      'Aus einer Datei geöffnet, nicht der aktuelle Stand.';

  @override
  String get exportErrWrongPassword => 'Passwort falsch oder Datei beschädigt.';

  @override
  String get exportErrNotExport =>
      'Das ist keine gespeicherte Datenübersicht von FamilyNexus.';

  @override
  String get exportErrVersion =>
      'Die Datei stammt aus einer neueren Version der App.';

  @override
  String get exportErrDamaged => 'Die Datei ist beschädigt.';

  @override
  String get exportErrTooLarge => 'Die Datei ist zu groß.';

  @override
  String get exportOpenAction => 'Öffnen';

  @override
  String reportGenerated(String time, String version) {
    return 'Erstellt: $time · App-Version $version';
  }

  @override
  String get reportSectionKeys => 'Schlüsselspeicher';

  @override
  String get reportKeyPresent => 'vorhanden (Wert wird nicht angezeigt)';

  @override
  String get reportKeyMissing => 'nicht vorhanden';

  @override
  String get reportSectionAppDb => 'App-Datenbank';

  @override
  String reportFileSize(String size) {
    return 'Dateigröße: $size';
  }

  @override
  String reportRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
      zero: 'keine Einträge',
    );
    return '$_temp0';
  }

  @override
  String get reportSectionMatrixDb => 'Matrix-Datenbank (Zwischenspeicher)';

  @override
  String get reportMatrixSecrets =>
      'Außerdem gespeichert, aber aus Sicherheitsgründen nicht angezeigt: Zugangstoken der Sitzung, Geräteschlüssel und Schlüssel der verschlüsselten Gespräche.';

  @override
  String get reportMatrixUnavailable =>
      'Nicht verfügbar (nicht angemeldet oder Fehler beim Lesen).';

  @override
  String get reportMemoryOnly =>
      'Nicht auf dem Gerät gespeichert, nur im Arbeitsspeicher: Online-Status der Familienmitglieder.';

  @override
  String get reportOsReminders =>
      'Geplante Erinnerungen liegen zusätzlich beim Betriebssystem.';

  @override
  String get reportSectionAccount => 'Konto';

  @override
  String get reportHomeserver => 'Homeserver (über .well-known ermittelt)';

  @override
  String get reportDisplayName => 'Anzeigename';

  @override
  String get reportAvatar => 'Profilbild';

  @override
  String get reportYes => 'ja';

  @override
  String get reportNo => 'nein';

  @override
  String get reportNotSet => 'nicht gesetzt';

  @override
  String get reportSectionSecurity => 'Verschlüsselung';

  @override
  String get reportCrossSigning => 'Cross-Signing-Schlüssel';

  @override
  String get reportKeyBackup =>
      'Schlüssel-Backup (mit deinem Notfall-Schlüssel verschlüsselt)';

  @override
  String get reportSetUp => 'eingerichtet';

  @override
  String get reportNotSetUp => 'nicht eingerichtet';

  @override
  String get reportSectionAccountData =>
      'Kontodaten (nur Arten, Inhalte werden nicht angezeigt)';

  @override
  String get reportSectionRooms => 'Räume';

  @override
  String get reportNone => 'keine';

  @override
  String get roomKindFamily => 'Familie';

  @override
  String get roomKindPrivate => 'Privater Raum (Abgleich privater Termine)';

  @override
  String get roomKindDirect => 'Einzelchat';

  @override
  String get roomKindBook => 'Kassenbuch';

  @override
  String get roomKindOther => 'Sonstiger Raum';

  @override
  String get reportRoomEncrypted => 'Ende-zu-Ende-verschlüsselt';

  @override
  String get reportRoomMembership => 'Eigene Mitgliedschaft';

  @override
  String reportRoomMembers(int joined, int invited) {
    return 'Mitglieder: $joined beigetreten, $invited eingeladen';
  }

  @override
  String reportRoomEvents(int count) {
    return 'Ereignisse auf diesem Gerät: $count';
  }

  @override
  String reportRoomAttachments(int count) {
    return 'Anhänge: $count';
  }

  @override
  String get reportFamilyMembers => 'Mitglieder der Familie';

  @override
  String get reportOnlineNote =>
      'Inhalte von Nachrichten, Terminen, Listen und Anhängen liegen beim Anbieter nur Ende-zu-Ende-verschlüsselt vor. Lesbar für den Anbieter sind Metadaten: Konto, Geräte, Raummitglieder (auch in Kassenbüchern; deren Einträge und Bons sind verschlüsselt), Raum- und Profilnamen (Klartext), die Wahl des Avatars (ein Wert aus zwölf, Raumzustand im Klartext), Zeitpunkt und Größe eines Avatar-Fotos (das Foto selbst ist verschlüsselt), Zeitpunkte und Größe der Ereignisse sowie die Arten der Kontodaten. Die Ereigniszahlen beruhen auf dem Abgleich dieses Geräts; beim Anbieter können ältere Ereignisse zusätzlich liegen.';

  @override
  String get eventTypeMessage => 'Nachrichten';

  @override
  String get eventTypeReaction => 'Reaktionen';

  @override
  String get eventTypeSharedEvent => 'Termine (geteilt)';

  @override
  String get eventTypePrivateEvent => 'Termine (privat)';

  @override
  String get eventTypeRsvp => 'Zu- und Absagen';

  @override
  String get eventTypeShopping => 'Einkaufszettel';

  @override
  String get eventTypeTaskList => 'Aufgabenlisten';

  @override
  String get eventTypeTaskDone => 'Erledigte Aufgaben';

  @override
  String get eventTypeEncrypted => 'Nicht entschlüsselbar';

  @override
  String reportFile(String path) {
    return 'Datei: $path';
  }

  @override
  String get reportMembershipJoined => 'beigetreten';

  @override
  String get reportMembershipInvited => 'eingeladen';

  @override
  String get reportMembershipRequested => 'Beitritt angefragt';

  @override
  String get reportMembershipLeft => 'verlassen';

  @override
  String get reportMembershipBanned => 'ausgeschlossen';

  @override
  String get accountDelete => 'Konto löschen';

  @override
  String get accountDeleteHint =>
      'Matrix-Konto beim Anbieter dauerhaft löschen';

  @override
  String get accountDeleteTitle => 'Konto löschen?';

  @override
  String accountDeleteBody(String userId, String server) {
    return 'Dein Konto $userId wird bei $server dauerhaft gelöscht. Die Benutzer-ID kann danach nicht wieder verwendet werden. Nachrichten, die du gesendet hast, bleiben für die anderen Familienmitglieder sichtbar, ebenso die Wahl deines Avatars (ein Wert aus zwölf), die im Familienraum stehen bleibt. Ein Avatar-Foto bleibt verschlüsselt im Raumverlauf, bei den Mitgliedern, die es schon haben; entferne es vorher, wenn du das nicht möchtest. Geburts- und Gedenktage, die du angelegt hast, bleiben für die Familie bestehen (gemeinsame Familiendaten, jedes Mitglied darf sie ändern). Urlaub, den du eingetragen hast, bleibt verschlüsselt im Raumverlauf, wird im Kalender aber nicht mehr angezeigt; Moderatoren sehen ihn unter Einstellungen → Kalender → Ferien und Urlaub, um ihn auszublenden. Löschst du ihn vorher, wird er in der App nirgends mehr angezeigt; frühere Fassungen bleiben dennoch verschlüsselt im Raumverlauf. Einträge und Bons, die du in Kassenbüchern angelegt hast, bleiben verschlüsselt im Buch bei den Mitgliedern, auch frühere Fassungen; lösche sie vorher, wenn du das nicht möchtest (frühere Fassungen bleiben dennoch im Verlauf). Anschließend werden alle Daten auf diesem Gerät gelöscht.';
  }

  @override
  String get accountDeleteSoleModerator =>
      'Du bist der einzige Moderator der Familie. Ernenne vorher ein anderes Mitglied zum Moderator, sonst kann niemand mehr die Familie verwalten.';

  @override
  String get accountDeletePassword => 'Passwort zur Bestätigung';

  @override
  String get accountDeleteConfirm => 'Konto endgültig löschen';

  @override
  String get accountDeleteBrowserIntro =>
      'Die Löschung bestätigst du auf der Kontoseite deines Anbieters.';

  @override
  String get accountDeleteBrowserWait =>
      'Bestätige die Löschung auf der Seite des Anbieters, schließe sie (in der App über „Fertig“, im Browser einfach das Fenster) und kehre dann hierher zurück.';

  @override
  String get accountDeleteOpen => 'Zur Löschseite';

  @override
  String get accountDeleteOpenAgain => 'Seite erneut öffnen';

  @override
  String get accountDeleteCheck => 'Löschung prüfen';

  @override
  String get accountDeleteStillActive =>
      'Das Konto besteht noch. Schließe die Löschung auf der Seite des Anbieters ab.';

  @override
  String get accountDeleteNoBrowser =>
      'Die Seite des Anbieters konnte nicht geöffnet werden.';

  @override
  String get chatOpening => 'Einzelchat wird geöffnet …';

  @override
  String get chatOpenFailed =>
      'Der Einzelchat konnte nicht geöffnet werden. Bitte versuche es erneut.';

  @override
  String get chatBeforeJoin =>
      'Ältere Nachrichten aus der Zeit vor deinem Beitritt sind nicht lesbar.';

  @override
  String get errWrongPassword => 'Das Passwort stimmt nicht.';

  @override
  String get syncSlow =>
      'Das dauert länger als üblich. Prüfe die Internetverbindung oder versuche es erneut.';

  @override
  String get eventTheme => 'Thema';

  @override
  String get eventThemeNone => 'Ohne Thema';

  @override
  String eventThemeSemantics(String name) {
    return 'Thema $name';
  }

  @override
  String get eventThemePrivateHint => 'Privat: immer blau';

  @override
  String get eventTypeEventTheme => 'Kalender-Themen';

  @override
  String get familyThemes => 'Kalender-Themen';

  @override
  String get familyThemesHint =>
      'Themen geben geteilten Terminen eine Farbe, z. B. Lila für Schule.';

  @override
  String get themesEmpty => 'Noch keine Themen. Lege das erste an.';

  @override
  String get themeAdd => 'Thema anlegen';

  @override
  String get themeEdit => 'Thema ändern';

  @override
  String get themeName => 'Name';

  @override
  String get themeColor => 'Farbe';

  @override
  String get themeDelete => 'Thema löschen';

  @override
  String themeDeleteBody(String name) {
    return '„$name“ löschen? Geteilte Termine mit diesem Thema zeigen danach wieder ihre bisherige Farbe.';
  }

  @override
  String get themeSaved => 'Thema gespeichert.';

  @override
  String get themeDeleted => 'Thema gelöscht.';

  @override
  String themeLimit(int count) {
    return 'Es sind höchstens $count aktive Themen möglich.';
  }

  @override
  String themeInvalid(int count) {
    return 'Bitte einen Namen eingeben (höchstens $count Zeichen).';
  }

  @override
  String get themeColorTeal => 'Türkis';

  @override
  String get themeColorPink => 'Rosa';

  @override
  String get themeColorViolet => 'Lila';

  @override
  String get themeColorAmber => 'Gelb';

  @override
  String get themeColorGreen => 'Grün';

  @override
  String get themeColorOrange => 'Orange';

  @override
  String get themeColorRed => 'Rot';

  @override
  String get themeColorSky => 'Himmelblau';

  @override
  String get avatarTitle => 'Avatar';

  @override
  String get avatarChange => 'Avatar ändern';

  @override
  String get avatarInitials => 'Initialen (kein Avatar)';

  @override
  String get avatarNeedsModerator =>
      'Ein Moderator muss die Avatar-Funktion für diese Familie erst freischalten. Das geschieht, sobald ein Moderator die App öffnet.';

  @override
  String get avatarLoading => 'Avatar-Funktion wird geprüft …';

  @override
  String get avatarSelected => 'Ausgewählt';

  @override
  String get avatarPreview => 'Vorschau';

  @override
  String get avatarPending => 'Wird übernommen …';

  @override
  String get avatarSaved => 'Avatar gespeichert';

  @override
  String get avatarVisibility =>
      'Alle Familienmitglieder sehen deinen Avatar, auch im Chat. Der Server sieht, welches der zwölf Symbole du gewählt hast: Diese Wahl ist nicht Ende-zu-Ende-verschlüsselt. Sie bleibt im Familienraum stehen, auch wenn du entfernt oder dein Konto gelöscht wird.';

  @override
  String get avatarPreset01 => 'Pfote';

  @override
  String get avatarPreset02 => 'Hase';

  @override
  String get avatarPreset03 => 'Vogel';

  @override
  String get avatarPreset04 => 'Blume';

  @override
  String get avatarPreset05 => 'Baum';

  @override
  String get avatarPreset06 => 'Segelboot';

  @override
  String get avatarPreset07 => 'Fahrrad';

  @override
  String get avatarPreset08 => 'Pizza';

  @override
  String get avatarPreset09 => 'Eis';

  @override
  String get avatarPreset10 => 'Musik';

  @override
  String get avatarPreset11 => 'Fußball';

  @override
  String get avatarPreset12 => 'Rakete';

  @override
  String get eventTypeAvatar => 'Avatar-Wahl';

  @override
  String get embeddedTitleSignIn => 'Anmeldung beim Anbieter';

  @override
  String get embeddedTitlePage => 'Seite des Anbieters';

  @override
  String get embeddedCancel => 'Abbrechen';

  @override
  String get embeddedDone => 'Fertig';

  @override
  String get embeddedReload => 'Neu laden';

  @override
  String get embeddedContinueExternally => 'Im Browser fortsetzen';

  @override
  String get embeddedDismiss => 'Hinweis schließen';

  @override
  String get embeddedProblem =>
      'Die Seite meldet ein Problem oder lässt sich nicht vollständig laden. Du kannst sie neu laden oder im Browser fortsetzen.';

  @override
  String get embeddedLoopBlocked =>
      'Die Seite hat sich immer wieder selbst aufgerufen; die App hat das angehalten. Du kannst neu laden oder im Browser fortsetzen.';

  @override
  String get embeddedOpenFailed =>
      'Die Seite konnte nicht im Browser geöffnet werden.';

  @override
  String embeddedForeignHost(String host) {
    return 'Diese Seite gehört zu einem anderen Anbieter: $host';
  }

  @override
  String get embeddedBlocked => 'Dieser Link wurde nicht geöffnet.';

  @override
  String get embeddedSecure => 'Verbindung über https';

  @override
  String get embeddedLoading => 'Seite lädt';

  @override
  String get anniversariesTitle => 'Geburtstage';

  @override
  String get anniversariesTodayTitle => 'Geburtstage und Gedenktage';

  @override
  String get anniversariesHint =>
      'Geburts- und Todestage von Personen, auch von Verwandten ohne Konto und von Verstorbenen. Alle Familienmitglieder sehen und ändern die Einträge.';

  @override
  String get anniversariesEmpty => 'Noch keine Einträge. Lege den ersten an.';

  @override
  String get anniversaryAdd => 'Person anlegen';

  @override
  String get anniversaryEdit => 'Eintrag ändern';

  @override
  String get anniversaryDelete => 'Eintrag löschen';

  @override
  String anniversaryDeleteBody(String name) {
    return '„$name“ für alle Familienmitglieder löschen?';
  }

  @override
  String get anniversarySaved => 'Eintrag gespeichert.';

  @override
  String get anniversaryDeleted => 'Eintrag gelöscht.';

  @override
  String get anniversaryName => 'Name der Person';

  @override
  String get anniversaryBirth => 'Geburtsdatum';

  @override
  String get anniversaryDeath => 'Todesdatum';

  @override
  String get anniversaryDay => 'Tag';

  @override
  String get anniversaryMonth => 'Monat';

  @override
  String get anniversaryYear => 'Jahr (optional)';

  @override
  String get anniversaryDatesHint =>
      'Beide Daten sind optional, mindestens eines ist nötig. Ohne Jahr wird kein Alter angezeigt.';

  @override
  String get anniversaryNameEmpty => 'Bitte einen Namen eingeben.';

  @override
  String get anniversaryNeedDate => 'Bitte mindestens ein Datum angeben.';

  @override
  String get anniversaryDateInvalid =>
      'Bitte ein gültiges Datum angeben (Tag, Monat, optional Jahr).';

  @override
  String get anniversaryDateFuture =>
      'Das Datum darf nicht in der Zukunft liegen.';

  @override
  String get anniversaryDeathBeforeBirth =>
      'Das Todesdatum darf nicht vor dem Geburtsdatum liegen.';

  @override
  String anniversaryInvalid(int count) {
    return 'Bitte Name (höchstens $count Zeichen) und gültige Daten angeben.';
  }

  @override
  String anniversaryLimit(int count) {
    return 'Es sind höchstens $count Personen möglich.';
  }

  @override
  String anniversaryBirthdayOf(String name) {
    return 'Geburtstag von $name';
  }

  @override
  String anniversaryDeathdayOf(String name) {
    return 'Todestag von $name';
  }

  @override
  String get anniversaryBirthdayLabel => 'Geburtstag';

  @override
  String get anniversaryDeathdayLabel => 'Todestag';

  @override
  String anniversaryWillBe(int n) {
    return 'wird $n';
  }

  @override
  String anniversaryCurrentAge(int k) {
    String _temp0 = intl.Intl.pluralLogic(
      k,
      locale: localeName,
      other: 'aktuell $k Jahre',
      one: 'aktuell 1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String anniversaryIsAge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Jahre',
      one: '1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String anniversaryWouldBe(int n) {
    return 'wäre $n';
  }

  @override
  String anniversaryNthDeathDay(int n) {
    return '$n. Todestag';
  }

  @override
  String anniversaryYearsAgo(int k) {
    String _temp0 = intl.Intl.pluralLogic(
      k,
      locale: localeName,
      other: 'vor $k Jahren',
      one: 'vor 1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String get anniversaryToday => 'heute';

  @override
  String get anniversaryTomorrow => 'morgen';

  @override
  String anniversaryInDays(int d) {
    String _temp0 = intl.Intl.pluralLogic(
      d,
      locale: localeName,
      other: 'in $d Tagen',
      one: 'in 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String calendarAnniversariesOnDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Geburts- oder Gedenktage',
      one: '1 Geburts- oder Gedenktag',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnniversaryLead => 'Geburtstage anzeigen';

  @override
  String anniversaryLeadOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage vorher',
      one: '1 Tag vorher',
      zero: 'Nur am Tag selbst',
    );
    return '$_temp0';
  }

  @override
  String get eventTypeBookMeta => 'Kassenbuch: Stammdaten';

  @override
  String get eventTypeCashEntry => 'Kassenbuch: Einträge';

  @override
  String get eventTypeAnniversary => 'Geburts- und Gedenktage';

  @override
  String get serverStepTitle => 'Anbieter wählen';

  @override
  String get serverStepIntro =>
      'Dein Konto liegt bei einem Anbieter. Wähle den empfohlenen oder trage die Adresse eines anderen ein, zum Beispiel die eines eigenen Servers.';

  @override
  String get serverStandardBody =>
      'Öffentlicher Dienst, in wenigen Minuten eingerichtet.';

  @override
  String get serverOtherTitle => 'Anderer Anbieter oder eigener Server';

  @override
  String get serverOtherBody =>
      'Du hast ein Konto bei einem anderen Anbieter oder betreibst einen eigenen Server.';

  @override
  String get errServerUnsupportedStep =>
      'Dieser Anbieter wird von FamilyNexus nicht unterstützt. Bitte gib die Adresse eines anderen ein.';

  @override
  String get avatarPhotoSection => 'Eigenes Foto';

  @override
  String get avatarPhotoChoose => 'Foto wählen';

  @override
  String get avatarPhotoChange => 'Foto ändern';

  @override
  String get avatarPhotoRemove => 'Foto entfernen';

  @override
  String get avatarPhotoRemoveConfirm =>
      'Dein Foto verschwindet für alle Familienmitglieder. Danach erscheint wieder dein gewählter Avatar oder dein Anfangsbuchstabe.';

  @override
  String get avatarPhotoNoticeTitle => 'Foto als Avatar';

  @override
  String get avatarPhotoNoticeBody =>
      'Alle Familienmitglieder sehen dieses Foto, auch im Chat. Es ist Ende-zu-Ende-verschlüsselt: Der Server sieht nur Chiffretext sowie Größe und Zeitpunkt, nicht das Bild. Moderatoren können ein Foto aus der Anzeige nehmen. Bei Kindern sollten Sorgeberechtigte einwilligen.';

  @override
  String get avatarPhotoNoticeConfirm => 'Verstanden, weiter';

  @override
  String get avatarPhotoCropTitle => 'Ausschnitt wählen';

  @override
  String get avatarPhotoCropHint =>
      'Verschiebe und zoome das Bild, bis der Ausschnitt passt. Das Foto wird quadratisch und klein gespeichert; Ortsangaben und Kameradaten werden nicht übernommen.';

  @override
  String get avatarPhotoPreparing => 'Bild wird vorbereitet …';

  @override
  String get avatarPhotoSaved => 'Foto gespeichert';

  @override
  String get avatarPhotoRemoved => 'Foto entfernt';

  @override
  String get avatarPhotoPending =>
      'Das Foto wird an die Familie gesendet, sobald eine Verbindung besteht.';

  @override
  String get avatarPhotoErrFormat =>
      'Dieses Format wird nicht unterstützt. Bitte JPEG, PNG oder WebP wählen.';

  @override
  String get avatarPhotoErrTooLarge =>
      'Die Datei ist zu groß (höchstens 15 MiB).';

  @override
  String get avatarPhotoErrPixels =>
      'Das Bild hat zu viele Pixel. Bitte ein kleineres Bild wählen.';

  @override
  String get avatarPhotoErrDecode => 'Das Bild lässt sich nicht lesen.';

  @override
  String get avatarPhotoErrShrink =>
      'Das Bild lässt sich nicht klein genug speichern. Bitte ein anderes wählen.';

  @override
  String get avatarPhotoErrClock =>
      'Die Uhr dieses Geräts geht falsch. Bitte Datum und Uhrzeit prüfen.';

  @override
  String get avatarPhotoWasReset =>
      'Dein Foto wurde von einem Moderator zurückgesetzt. Du kannst ein neues Foto wählen.';

  @override
  String get familyResetPhoto => 'Foto zurücksetzen';

  @override
  String familyResetPhotoTitle(String name) {
    return 'Foto von $name zurücksetzen?';
  }

  @override
  String familyResetPhotoBody(String name) {
    return 'Das Foto wird für alle ausgeblendet. $name kann danach ein neues Foto wählen.';
  }

  @override
  String get familyResetPhotoDone => 'Foto zurückgesetzt';

  @override
  String get accountDeleteRemovePhoto => 'Foto zuerst entfernen';

  @override
  String get eventTypeAvatarPhoto => 'Avatar-Fotos';

  @override
  String get eventTypeContactRecord => 'Kontakte (Datensätze)';

  @override
  String get eventTypeMemberPolicy => 'Sperren der Kontakte durch Moderatoren';

  @override
  String get cashTitle => 'Kassenbuch';

  @override
  String get cashTodayTitle => 'Kassenbuch';

  @override
  String get cashOpen => 'Öffnen';

  @override
  String cashTodayBook(String title, String amount) {
    return '$title: $amount in diesem Monat';
  }

  @override
  String get cashTodayNone => 'Noch kein Kassenbuch.';

  @override
  String get cashSettingsSubtitle =>
      'Gemeinsame Ausgaben mit anderen Moderatoren, Ende-zu-Ende-verschlüsselt';

  @override
  String get cashBooksEmpty =>
      'Noch kein Kassenbuch. Lege eines an oder warte auf eine Einladung.';

  @override
  String get cashNewBook => 'Neues Kassenbuch';

  @override
  String get cashNewBookTitleHint => 'Name des Buchs';

  @override
  String get cashNewBookCurrency => 'Währung';

  @override
  String get cashCreate => 'Anlegen';

  @override
  String get cashBookMine => 'Von dir';

  @override
  String cashBookBy(String name) {
    return 'Von $name';
  }

  @override
  String get cashBookPlaceholder =>
      'Der Name dieses Buchs ist noch nicht bekannt.';

  @override
  String get cashIncomplete => 'Verlauf unvollständig – Summen unter Vorbehalt';

  @override
  String get cashBlocked =>
      'Im Buch ist jemand, der nicht berechtigt ist. Gesendet wird erst, wenn der Ersteller das bereinigt hat. Deine Einträge bleiben gespeichert.';

  @override
  String cashPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge noch nicht gesendet',
      one: '1 Eintrag noch nicht gesendet',
    );
    return '$_temp0';
  }

  @override
  String get cashInvitationsTitle => 'Einladungen';

  @override
  String cashInvitationText(String name) {
    return 'Einladung zum Kassenbuch von $name';
  }

  @override
  String get cashAccept => 'Annehmen';

  @override
  String get cashDecline => 'Ablehnen';

  @override
  String get cashAcceptConfirmTitle => 'Einladung annehmen?';

  @override
  String get cashAcceptConfirmBody =>
      'Alle Mitglieder des Buchs sehen alle Einträge und Bons. Möchtest du beitreten?';

  @override
  String cashMonthTotal(String amount) {
    return 'Summe: $amount';
  }

  @override
  String get cashMonthPrev => 'Vorheriger Monat';

  @override
  String get cashMonthNext => 'Nächster Monat';

  @override
  String get cashNoEntries => 'Keine Einträge in diesem Monat.';

  @override
  String get cashAddEntry => 'Eintrag hinzufügen';

  @override
  String get cashEditEntry => 'Eintrag bearbeiten';

  @override
  String get cashEntryDate => 'Datum';

  @override
  String get cashEntryStore => 'Geschäft';

  @override
  String get cashEntryAmount => 'Betrag';

  @override
  String get cashEntryNote => 'Notiz (optional)';

  @override
  String get cashEntryAmountInvalid =>
      'Bitte einen Betrag größer als 0 und höchstens 999.999,99 eingeben.';

  @override
  String get cashEntryStoreRequired => 'Bitte ein Geschäft eingeben.';

  @override
  String get cashEntrySave => 'Speichern';

  @override
  String get cashEntryDelete => 'Löschen';

  @override
  String get cashEntryDeleteConfirm =>
      'Der Eintrag wird bei den Mitgliedern entfernt, sobald ihr Gerät ihn empfängt. Die Bon-Datei wird nach Möglichkeit gelöscht.';

  @override
  String get cashDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get cashDiscard => 'Verwerfen';

  @override
  String get cashKeepEditing => 'Weiter bearbeiten';

  @override
  String cashEntryBy(String name) {
    return 'von $name';
  }

  @override
  String get cashEntryByMe => 'von dir';

  @override
  String cashEntrySemantics(String store, String amount, String date) {
    return '$store, $amount, $date';
  }

  @override
  String get cashReceipt => 'Bon';

  @override
  String get cashReceiptAdd => 'Foto hinzufügen';

  @override
  String get cashReceiptReplace => 'Foto ersetzen';

  @override
  String get cashReceiptRemove => 'Foto entfernen';

  @override
  String get cashReceiptPrivacyTitle => 'Foto des Bons';

  @override
  String get cashReceiptPrivacyBody =>
      'Bons können Karten- oder Personendaten zeigen. Das Foto wird verkleinert, ohne Ortsangaben gespeichert und ist für alle Mitglieder des Buchs sichtbar.';

  @override
  String get cashReceiptContinue => 'Foto wählen';

  @override
  String get cashReceiptMissing => 'Bon nicht verfügbar';

  @override
  String get cashReceiptInvalid => 'Bon konnte nicht geprüft werden';

  @override
  String get cashReceiptUnavailable => 'Bon momentan nicht abrufbar';

  @override
  String get cashRetry => 'Erneut versuchen';

  @override
  String get cashReceiptPreparing => 'Foto wird vorbereitet …';

  @override
  String get cashReceiptSemantics => 'Foto des Bons';

  @override
  String get cashReceiptAttached => 'Bon angehängt';

  @override
  String get cashPhotoErrFormat =>
      'Dieses Format wird nicht unterstützt. Bitte JPEG, PNG oder WebP wählen.';

  @override
  String get cashPhotoErrTooLarge =>
      'Die Datei ist zu groß (höchstens 15 MiB).';

  @override
  String get cashPhotoErrPixels =>
      'Das Bild hat zu viele Pixel. Bitte ein kleineres Bild wählen.';

  @override
  String get cashPhotoErrDecode => 'Das Bild lässt sich nicht lesen.';

  @override
  String get cashPhotoErrShrink =>
      'Das Foto lässt sich nicht klein genug speichern (höchstens 1 MiB). Bitte ein anderes wählen.';

  @override
  String get cashErrInvalid => 'Bitte die Eingaben prüfen.';

  @override
  String get cashErrLimit =>
      'Das Limit für Einträge in diesem Buch ist erreicht.';

  @override
  String get cashMembersTitle => 'Mitglieder';

  @override
  String get cashMemberJoined => 'Beigetreten';

  @override
  String get cashMemberInvited => 'Eingeladen';

  @override
  String get cashMemberCreator => 'Ersteller';

  @override
  String get cashInvite => 'Mitglied einladen';

  @override
  String get cashInviteNone => 'Keine weiteren Moderatoren zum Einladen.';

  @override
  String cashInviteConfirmTitle(String name) {
    return '$name einladen?';
  }

  @override
  String get cashInviteConfirmBody =>
      'Alle Mitglieder des Buchs sehen alle Einträge und Bons. Neu Eingeladene sehen auch den bisherigen Verlauf. Wer entfernt wird, behält den bisherigen Stand.';

  @override
  String get cashInviteAction => 'Einladen';

  @override
  String get cashRemove => 'Entfernen';

  @override
  String cashRemoveConfirm(String name) {
    return '$name aus dem Buch entfernen?';
  }

  @override
  String get cashLeave => 'Buch verlassen';

  @override
  String get cashLeaveConfirm =>
      'Möchtest du dieses Buch verlassen? Ungesendete Einträge gehen verloren. Du kannst nur mit einer neuen Einladung wieder beitreten.';

  @override
  String get cashCreatorCannotLeave =>
      'Als Ersteller kannst du das Buch nicht verlassen. Du kannst aber Mitglieder entfernen.';

  @override
  String get cashBookGone => 'Das Kassenbuch ist nicht mehr verfügbar.';

  @override
  String get cashLoading => 'Wird geladen …';

  @override
  String contactsGroupRequestTitle(String name) {
    return 'Gruppe: $name';
  }

  @override
  String contactsGroupRequestFrom(String name) {
    return 'Eingeladen von $name';
  }

  @override
  String get contactsGroupInviterFamily => 'Familie';

  @override
  String get contactsGroupInviterFamilyHint =>
      'Ein Familienmitglied lädt dich in eine Gruppe außerhalb der Familie ein. Die Gruppe ist nicht Teil deiner Familie.';

  @override
  String get contactsGroupInviterKnown => 'Dein Kontakt';

  @override
  String get contactsGroupInviterPending =>
      'Dieser Kontakt ist noch nicht bestätigt.';

  @override
  String get contactsGroupInviterUnknown =>
      'Du hast mit dieser Person noch keinen Kontakt.';

  @override
  String get contactsGroupAcceptTitle => 'Der Gruppe beitreten?';

  @override
  String contactsGroupAcceptBody(String name, String id) {
    return 'Du trittst der Gruppe $name bei, eingeladen von $id. Alle Mitglieder (bis zu 50) sehen deinen Anzeigenamen und deine Benutzer-ID. Nachrichten in der Gruppe sind Ende-zu-Ende-verschlüsselt. Nachrichten aus der Zeit vor deiner Einladung kannst du nicht lesen, spätere schon.';
  }

  @override
  String get contactsGroupsTitle => 'Gruppen';

  @override
  String get contactsGroupsEmpty => 'Du bist in keiner Gruppe.';

  @override
  String get contactsGroupNew => 'Neue Gruppe';

  @override
  String get contactsGroupName => 'Name der Gruppe';

  @override
  String get contactsGroupNameHint => 'Der Name ist für die Server sichtbar.';

  @override
  String contactsGroupNameCounter(int count) {
    return '$count von 60 Zeichen';
  }

  @override
  String get contactsGroupPick => 'Wen möchtest du einladen?';

  @override
  String get contactsGroupPickNone =>
      'Es gibt noch niemanden zum Einladen: nur bestätigte Kontakte und Familienmitglieder sind möglich. Die Gruppe kannst du trotzdem anlegen.';

  @override
  String get contactsGroupPickLimit =>
      'Mehr als 49 Einladungen sind nicht möglich.';

  @override
  String get contactsGroupLimitReached =>
      'Du hast die Höchstzahl von 50 Gruppen erreicht.';

  @override
  String get contactsGroupCreate => 'Gruppe anlegen';

  @override
  String get contactsGroupCreated => 'Gruppe angelegt.';

  @override
  String contactsGroupInvitePartial(int ok, int total) {
    return '$ok von $total eingeladen';
  }

  @override
  String contactsGroupInviteFailedFor(String name, String error) {
    return '$name: $error';
  }

  @override
  String get contactsGroupPrivacy =>
      'Alle Mitglieder sehen gegenseitig Anzeigenamen und Benutzer-ID, auch Familienmitglieder und Personen außerhalb der Familie voneinander.';

  @override
  String contactsGroupInviteWarnFamily(String name) {
    return '$name gehört zu deiner Familie; die anderen Mitglieder sehen ihren Namen und ihre Benutzer-ID.';
  }

  @override
  String contactsGroupUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesen',
      one: '1 ungelesen',
    );
    return '$_temp0';
  }

  @override
  String get contactsGroupInfoTitle => 'Gruppeninfo';

  @override
  String get contactsGroupMembers => 'Mitglieder';

  @override
  String get contactsGroupMembersIncomplete =>
      'Liste möglicherweise unvollständig';

  @override
  String get contactsGroupJoined => 'Beigetreten';

  @override
  String get contactsGroupInvited => 'Eingeladen';

  @override
  String get contactsGroupAdmin => 'Admin';

  @override
  String get contactsGroupMe => 'Ich';

  @override
  String get contactsGroupFamily => 'Familie';

  @override
  String get contactsGroupInvite => 'Person einladen';

  @override
  String get contactsGroupInviteConfirm => 'Einladen';

  @override
  String get contactsGroupRemove => 'Entfernen';

  @override
  String get contactsGroupRemoveTitle => 'Mitglied entfernen?';

  @override
  String contactsGroupRemoveBody(String name) {
    return '$name liest danach keine neuen Nachrichten der Gruppe mehr. Ältere Nachrichten bleiben für die Person lesbar. Die Person wird nicht blockiert.';
  }

  @override
  String get contactsGroupRemoved => 'Mitglied entfernt.';

  @override
  String get contactsGroupMakeAdmin => 'Zum Admin machen';

  @override
  String get contactsGroupRevokeAdmin => 'Admin entziehen';

  @override
  String get contactsGroupAdminTitle => 'Admin-Rolle ändern?';

  @override
  String contactsGroupAdminBody(String name) {
    return 'Admins können Mitglieder einladen und entfernen. Die Rolle von $name ändern?';
  }

  @override
  String get contactsGroupLeave => 'Gruppe verlassen';

  @override
  String get contactsGroupLeaveTitle => 'Gruppe verlassen?';

  @override
  String get contactsGroupLeaveBody =>
      'Du liest danach keine neuen Nachrichten dieser Gruppe mehr. Zurück kommst du nur mit einer neuen Einladung.';

  @override
  String get contactsGroupLeaveLastAdmin =>
      'Du bist der letzte Admin. Danach hat die Gruppe keinen Admin mehr, und niemand kann Mitglieder einladen oder entfernen.';

  @override
  String get contactsGroupMemberUnreachable =>
      'Nicht erreichbar: liest neue Nachrichten nicht mit';

  @override
  String contactsGroupMemberIdentityChanged(String name) {
    return 'Der Sicherheitsschlüssel von $name hat sich geändert.';
  }

  @override
  String get contactsGroupGone => 'Gruppe nicht mehr verfügbar';

  @override
  String get contactsGroupAcceptChangeFamilyNote =>
      'Zeigt ein anderes deiner Geräte diese Änderung auch an, bestätige sie dort ebenfalls.';

  @override
  String get contactsGroupLoadFailed =>
      'Die Mitglieder konnten nicht geladen werden.';

  @override
  String get chatGroupInfo => 'Gruppeninfo';

  @override
  String chatGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitglieder',
      one: '1 Mitglied',
    );
    return '$_temp0';
  }

  @override
  String get chatGroupLockTooBig =>
      'Senden gesperrt: Die Gruppe hat mehr als 50 Mitglieder.';

  @override
  String get chatGroupLockSizeUnknown =>
      'Senden gesperrt: Die Größe der Gruppe ist noch nicht bekannt.';

  @override
  String get chatGroupLockUnencrypted =>
      'Senden gesperrt: Die Gruppe ist nicht verschlüsselt.';

  @override
  String get chatGroupLockRule =>
      'Senden gesperrt: Die Beitrittsregel der Gruppe wurde geändert.';

  @override
  String get chatGroupLockHistory =>
      'Senden gesperrt: Neue Mitglieder sehen ältere Nachrichten der Gruppe.';

  @override
  String get chatGroupLockNoMembers =>
      'Senden gesperrt: In der Gruppe ist noch niemand. Lade zuerst jemanden ein.';

  @override
  String get chatGroupLockBusy =>
      'Senden gesperrt: Die Gruppe wird gerade aktualisiert.';

  @override
  String groupBlockHint(String name) {
    return 'Du bleibst in der Gruppe. Nachrichten von $name werden bei dir ausgeblendet; die Person erfährt nichts davon.';
  }

  @override
  String get groupBlockLocalHint =>
      'Die Blockierung gilt in der ganzen App und wird unter Einstellungen → Blockierte Mitglieder aufgehoben.';

  @override
  String groupBlockFamilyHint(String name) {
    return '$name gehört zu deiner Familie. Die Blockierung gilt in der ganzen App, auch im Familienchat, und wird unter Einstellungen → Blockierte Mitglieder aufgehoben.';
  }

  @override
  String get contactsGroupOpenChat => 'Gespräch öffnen';

  @override
  String chatThreadGroup(String title) {
    return 'Gruppe außerhalb der Familie: $title';
  }

  @override
  String chatGroupBanner(String name) {
    return 'Gruppe außerhalb der Familie: $name. Termine, Listen und Online-Status werden hier nicht geteilt.';
  }

  @override
  String chatGroupUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitglieder lesen neue Nachrichten nicht mit',
      one: '1 Mitglied liest neue Nachrichten nicht mit',
    );
    return '$_temp0';
  }

  @override
  String chatGroupIdentityChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bei $count Mitgliedern hat sich der Sicherheitsschlüssel geändert',
      one: 'Bei 1 Mitglied hat sich der Sicherheitsschlüssel geändert',
    );
    return '$_temp0';
  }
}

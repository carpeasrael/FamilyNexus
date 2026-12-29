// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'FamilyNexus';

  @override
  String get tabToday => 'Today';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabChat => 'Chat';

  @override
  String get tabCalendarAndChat => 'Calendar and chat';

  @override
  String get tabFamily => 'Family';

  @override
  String get tabSettings => 'Settings';

  @override
  String get emptyToday => 'No events yet. Upcoming events will show up here.';

  @override
  String get emptyCalendar => 'The calendar is still empty.';

  @override
  String get emptyChat => 'No messages yet.';

  @override
  String get emptyFamily => 'No family has been set up yet.';

  @override
  String get settingsSectionDisplay => 'Appearance';

  @override
  String get settingsSectionPrivacy => 'Privacy';

  @override
  String get settingsShareApp => 'Share app';

  @override
  String get settingsShareAppHint =>
      'Copies the link to the store listing so you can pass it on. No family data is shared.';

  @override
  String get settingsShareAppText =>
      'I use FamilyNexus, the family planner with calendar, chat and shopping list. Get the app here:';

  @override
  String get settingsShareAppCopied => 'Link copied';

  @override
  String get settingsRateApp => 'Rate app';

  @override
  String get settingsRateAppHint => 'Opens the listing in the Play Store.';

  @override
  String get settingsRateAppFailed => 'The store listing could not be opened.';

  @override
  String tourStepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get tourNext => 'Next';

  @override
  String get tourBack => 'Back';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourDone => 'Let’s go';

  @override
  String get tourCalendarTitle => 'Calendar';

  @override
  String get tourCalendarBody =>
      'Add events, share them with your family or keep them private. “Today” shows what is coming up next.';

  @override
  String get tourChatTitle => 'Chat';

  @override
  String get tourChatBody =>
      'Write to the whole family or to single members. Events can be shared in the chat and answered right there.';

  @override
  String get tourShoppingTitle => 'Shopping';

  @override
  String get tourShoppingBody =>
      'One shared shopping list for everyone, even offline. Check off, add, done: everybody sees the current state.';

  @override
  String get settingsTourRestart => 'Watch the introduction again';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'Device language';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'Follow device';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get settingsReduceEffects => 'Reduce effects';

  @override
  String get settingsReduceEffectsHint =>
      'Less blur and glow, more opaque surfaces.';

  @override
  String get settingsRestoreLastChat => 'Reopen last conversation';

  @override
  String get settingsRestoreLastChatHint =>
      'Opens the conversation you last had open in the Chat tab instead of the list. Remembered only on this device and deleted when you sign out.';

  @override
  String get settingsSecureScreen => 'Screen protection';

  @override
  String get settingsSecureScreenHint =>
      'Blocks screenshots and hides the app in the app switcher.';

  @override
  String get settingsSecureScreenHintIos =>
      'Hides the app in the app switcher and during screen recordings. Individual screenshots cannot be prevented on iOS.';

  @override
  String get settingsSecureScreenHintWindows =>
      'Excludes the app from screenshots, screen recordings and screen sharing.';

  @override
  String get settingsLicense => 'License: AGPL-3.0-or-later';

  @override
  String get settingsNoTelemetry => 'No telemetry, no ads, no analytics.';

  @override
  String get loading => 'Loading …';

  @override
  String get errorGeneric => 'Something went wrong.';

  @override
  String get retry => 'Try again';

  @override
  String get homeOpenFailed =>
      'Your family data could not be opened. Check the free storage space and try again. Your data stays on the device.';

  @override
  String get startupFailedTitle => 'Local data unreadable';

  @override
  String get startupFailedBody =>
      'The encrypted database could not be opened, for example because the device key is no longer available. For safety nothing was changed. You can reset the local data and set up again; data on the server and on other devices is kept.';

  @override
  String get startupSessionLostTitle => 'Sign-in not restored';

  @override
  String get startupSessionLostBody =>
      'Your sign-in on this device could not be loaded. Your family data stays on the device. Tap “Try again” and sign in again if needed.';

  @override
  String get startupRetry => 'Try again';

  @override
  String get startupReset => 'Reset local data';

  @override
  String get startupResetConfirmTitle => 'Really delete local data?';

  @override
  String get startupResetConfirmBody =>
      'All data of this app on this device will be deleted permanently.';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get done => 'Done';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String onbStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onbTitleLanguage => 'Welcome to FamilyNexus';

  @override
  String get onbIntro =>
      'Calendar and chat for your family – private and encrypted. No ads, no data collection.';

  @override
  String get onbPoint1 => 'No telemetry, no ads, no analytics.';

  @override
  String get onbPoint2 => 'Chat and shared events are end-to-end encrypted.';

  @override
  String get onbPoint3 =>
      'Only you see private events; they are synced encrypted between your own devices.';

  @override
  String get serverUrlInvalid => 'Please enter a valid https address.';

  @override
  String serverOperator(String name) {
    return 'Operator: $name';
  }

  @override
  String get serverNoPassword =>
      'This provider does not allow signing in with a password.';

  @override
  String get serverMetadataNote =>
      'The server cannot see content, but it does see metadata such as who writes to whom and when, the choice of your avatar (one of twelve symbols, room state, not end-to-end encrypted), size and time of an avatar photo (the photo itself is encrypted), as well as room and profile names (for example the family name). Your own server decides who sees them – it does not remove them.';

  @override
  String get onbTitleAccount => 'Sign in';

  @override
  String get accountUsername => 'Username';

  @override
  String get accountUserId => 'User ID';

  @override
  String get accountPassword => 'Password';

  @override
  String get accountLogin => 'Sign in';

  @override
  String get accountLoggingIn => 'Signing in …';

  @override
  String get onbTitleFamily => 'Family';

  @override
  String get familyName => 'Family name';

  @override
  String get familyCreate => 'Create family';

  @override
  String get familyCreating => 'Creating …';

  @override
  String get familyCreateHint =>
      'You become a moderator. Later, invite a second moderator so the family can still act if a device is lost.';

  @override
  String get familyMinorsNote =>
      'Children can be members. Please obtain the consent of their legal guardians.';

  @override
  String get familyRoleModerator => 'Moderator';

  @override
  String get familyRoleMember => 'Member';

  @override
  String get familyMembers => 'Members';

  @override
  String get familySecondModerator =>
      'Recommendation: appoint a second moderator.';

  @override
  String get statusInvited => 'Invited';

  @override
  String get statusRequested => 'Request';

  @override
  String get errInvalidCredentials => 'Username or password is wrong.';

  @override
  String get errServerUnreachable =>
      'Server not reachable. Check your connection.';

  @override
  String get errServerUnsupported =>
      'FamilyNexus does not support this provider. Please choose another one under “Advanced”.';

  @override
  String get errPeerNotReachable =>
      'This person needs to set up the security check in their app before you can message each other.';

  @override
  String get errGroupNoOtherMembers =>
      'Nobody else is in this group yet. Invite someone first.';

  @override
  String get errGroupBusy =>
      'The group is being updated. Please wait a moment.';

  @override
  String get errGroupFull =>
      'The group is full: it has at most 50 members, invited people included.';

  @override
  String get contactsTitle => 'Contacts';

  @override
  String get contactsSettingsSubtitle => 'Chats with people outside the family';

  @override
  String get contactsIntroTitle => 'Turn on contacts?';

  @override
  String get contactsIntroBody =>
      'With contacts you can write to people outside your family, on any Matrix server.\n\nWhat changes:\n• Messages are end-to-end encrypted. Your server and the other person’s server can still see who writes to whom.\n• Events, lists, replies and online status are never shared with contacts.\n• The other person sees your display name and your user ID.\n• “Check” asks your server and the server of the person you look up. Both learn whom you are looking for. At most 20 checks per hour are possible.\n• Your contact list and this setting are stored encrypted in your account’s private room and apply on all your devices.\n• Turning it off deletes nothing: the area is hidden and new requests are ignored.\n• The app does not check age.';

  @override
  String get contactsTurnOn => 'Turn on contacts';

  @override
  String get contactsTurnOff => 'Turn off contacts';

  @override
  String get contactsTurnOffTitle => 'Turn off contacts?';

  @override
  String get contactsTurnOffBody =>
      'The area and new requests are hidden. Nothing is deleted.';

  @override
  String get contactsRequestsTitle => 'Requests';

  @override
  String contactsRequestFrom(String name) {
    return '$name would like to write to you';
  }

  @override
  String contactsRequestsMore(int count) {
    return 'More requests: $count';
  }

  @override
  String get contactsAccept => 'Accept';

  @override
  String get contactsDecline => 'Decline';

  @override
  String get contactsBlock => 'Block';

  @override
  String get contactsAcceptTitle => 'Accept request?';

  @override
  String contactsAcceptBody(String name, String id) {
    return '$name will then be able to write to you and will see your display name and your user ID.\n\nRequest from: $id';
  }

  @override
  String get contactsBlockTitle => 'Block?';

  @override
  String contactsBlockBody(String name, String id) {
    return '$name will be hidden and will not be told. User ID: $id';
  }

  @override
  String get contactsListTitle => 'Your contacts';

  @override
  String get contactsListEmpty => 'No contacts yet.';

  @override
  String get contactsAdd => 'Add contact';

  @override
  String get contactsMyId => 'My user ID';

  @override
  String get contactsCopy => 'Copy';

  @override
  String get contactsCopied => 'User ID copied';

  @override
  String get contactsStateWaiting => 'Waiting for acceptance';

  @override
  String get contactsStateConfirmed => 'Confirmed';

  @override
  String get contactsStateNotSent => 'Not sent yet';

  @override
  String get contactsStateSearching => 'Looking for the chat';

  @override
  String get contactsStateBlocked => 'Blocked';

  @override
  String get contactsRetry => 'Send again';

  @override
  String get contactsRetryWait => 'Please wait a moment before sending again.';

  @override
  String get contactsRemove => 'Remove';

  @override
  String get contactsRemoveTitle => 'Remove contact?';

  @override
  String contactsRemoveBody(String name, String id) {
    return 'You will leave the chat with $name. User ID: $id';
  }

  @override
  String get contactsUnblock => 'Unblock';

  @override
  String get contactsUnblockLocal => 'Remove block';

  @override
  String get contactsAddTitle => 'Add contact';

  @override
  String get contactsAddHint => '@name:server or matrix.to link';

  @override
  String get contactsCheck => 'Check';

  @override
  String get contactsCheckAgain => 'Check again';

  @override
  String get contactsCheckPrivacy =>
      'Checking asks your server and the server of the person you look up. Both learn whom you are looking for.';

  @override
  String get contactsFoundTitle => 'Found';

  @override
  String contactsFoundName(String name) {
    return 'Name: $name';
  }

  @override
  String contactsFoundId(String id) {
    return 'User ID: $id';
  }

  @override
  String get contactsAddConfirm => 'Add';

  @override
  String get contactsAdded =>
      'Request sent. The chat starts when the person joins.';

  @override
  String get contactsCheckInvalid =>
      'This is not a valid user ID. It looks like this: @name:server.';

  @override
  String get contactsCheckSelf => 'This is your own user ID.';

  @override
  String get contactsCheckDuplicate => 'This person is already in your list.';

  @override
  String get contactsCheckBlockedRecord =>
      'This person is blocked. Unblock them in the list first.';

  @override
  String get contactsCheckBlockedLocal =>
      'This person is blocked on this device.';

  @override
  String get contactsCheckFamily =>
      'This is a member of your family. Write to them in the family chat.';

  @override
  String get contactsCheckFamilyPending =>
      'This person has been invited to your family or has asked to join, but is not a member yet. You cannot add them as a contact.';

  @override
  String get contactsCheckNotFound =>
      'This account was not found. Check the spelling.';

  @override
  String get contactsCheckNotReachable =>
      'This person needs to set up the security check in their app before you can message each other.';

  @override
  String get contactsCheckIdentity =>
      'This person’s security key has changed. You can still add them; you can only write after you have checked and accepted the change.';

  @override
  String get contactsCheckUnknown =>
      'The person could not be checked right now. Please check again later.';

  @override
  String get contactsCheckRateLimited =>
      'Too many checks (at most 20 per hour). Please try again later.';

  @override
  String get contactsCheckNotReady =>
      'This is not possible right now (the family is still loading or the person is blocked). Please wait a moment and try again.';

  @override
  String get contactsLoading => 'Loading contacts';

  @override
  String get contactErrInvalid => 'The entry is invalid.';

  @override
  String get contactErrNotAllowed => 'This is not allowed.';

  @override
  String get contactErrNotFound => 'The contact was not found.';

  @override
  String get contactErrLimit => 'The limit for contacts has been reached.';

  @override
  String get contactErrDuplicate => 'This person is already in your list.';

  @override
  String get familyContactsBlock => 'Block contacts outside the family';

  @override
  String get familyContactsAllow => 'Allow contacts outside the family';

  @override
  String familyContactsBlockTitle(String name) {
    return 'Block contacts for $name?';
  }

  @override
  String familyContactsBlockBody(String name) {
    return '$name will see the reason: a moderator of the family has blocked contacts outside the family. Chats, groups and requests with other people then disappear in the app of $name. Nothing is deleted, and lifting the block restores everything.\n\nThe block applies only in this app and only while $name is in this family. The account can still be used with another Matrix app.\n\nThe app does not check age; moderators decide for each member.';
  }

  @override
  String familyContactsAllowTitle(String name) {
    return 'Allow contacts for $name?';
  }

  @override
  String familyContactsAllowBody(String name) {
    return '$name can then turn contacts outside the family back on and use them. Existing chats and groups reappear.';
  }

  @override
  String get familyContactsBlockedBadge => 'Contacts blocked';

  @override
  String get contactsLockedTitle => 'Contacts are blocked';

  @override
  String get contactsLockedBody =>
      'A moderator of your family has blocked contacts outside the family for you. Chats and groups with other people are hidden; nothing was deleted. Talk to a moderator.';

  @override
  String get contactErrStale =>
      'Another moderator has changed this setting in the meantime. Please try again.';

  @override
  String get contactErrSenderChanged =>
      'This invitation now comes from someone else. Please check it again.';

  @override
  String contactsNotYourFamily(String id) {
    return 'Not your family: $id';
  }

  @override
  String get contactsConfirmNotFamily => 'I know this is not my family';

  @override
  String get chatScopeFamily => 'Family';

  @override
  String get chatScopeContacts => 'Contacts';

  @override
  String chatScopeLabel(String name, int count) {
    return '$name, $count unread';
  }

  @override
  String chatOutsideBanner(String name) {
    return 'Outside the family: $name. Events, lists and online status are not shared here.';
  }

  @override
  String get chatContactOpening => 'Opening the chat';

  @override
  String get chatContactOpenFailed => 'The chat could not be opened.';

  @override
  String get chatContactRetry => 'Try again';

  @override
  String get chatContactWaiting =>
      'Waiting for acceptance. You can write once the person has joined.';

  @override
  String get contactsAddAnyway => 'Add anyway';

  @override
  String get contactsAddAnywayTitle => 'Add anyway?';

  @override
  String contactsAddAnywayBody(String name, String id) {
    return 'The security key of $name ($id) has changed or was blocked by the app. This can be a new device, but also an attack.\n\nA conversation will be created. You can only write after you have checked the person (e.g. via emoji comparison) and accepted the change.';
  }

  @override
  String get contactsHomeNoFamily =>
      'You are using the app without a family. Here you only have contacts, no events, shopping or family chat.';

  @override
  String get contactsHomeSetupFamily => 'Create or join a family';

  @override
  String get contactsHomeInviteTitle => 'Invitation to a family';

  @override
  String contactsHomeInviteBody(String name, String inviter) {
    return '“$name”, invited by $inviter. It is only accepted in the setup, not here.';
  }

  @override
  String get contactsHomeInviteAction => 'Open setup';

  @override
  String get contactsHomeJoinPending =>
      'Your join request is waiting for confirmation. More in the setup.';

  @override
  String get contactsHomeJoinRejected =>
      'Your join request was declined. More in the setup.';

  @override
  String contactsHomeRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new contact requests',
      one: '1 new contact request',
    );
    return '$_temp0';
  }

  @override
  String get contactsHomeRequestsAction => 'View requests';

  @override
  String get contactsHomeAdd => 'Add contact';

  @override
  String get contactsHomeSettings => 'Open settings';

  @override
  String get onbContactsOnly => 'Continue without a family (contacts only)';

  @override
  String get onbContactsOnlyHint =>
      'You can create or join a family at any time later. Until then you only have contacts outside the family.';

  @override
  String get onbContactsOnlyFailed =>
      'The choice could not be saved. Please try again.';

  @override
  String get chatContactsEmpty => 'No chats with contacts yet.';

  @override
  String get chatContactsManage => 'Manage contacts';

  @override
  String get contactIdentityVerified => 'Checked in person';

  @override
  String get contactIdentityPinned => 'Not checked in person';

  @override
  String get contactIdentityUnknown => 'No keys known yet';

  @override
  String contactIdentityChangedBanner(String name) {
    return 'The security key of $name has changed. Check each other in person before you keep writing.';
  }

  @override
  String get contactIdentityChangedComposer =>
      'This person’s security key has changed. Sending is blocked until you accept the change.';

  @override
  String get contactVerifyAction => 'Check person';

  @override
  String get contactAcceptChangeAction => 'Accept change';

  @override
  String get contactAcceptChangeConfirm =>
      'Only accept after you have checked in person (e.g. via emoji comparison). Continue?';

  @override
  String get contactSendBlockedChanged =>
      'Sending blocked: this person’s security key has changed.';

  @override
  String get contactAcceptChangeFailed => 'The change could not be accepted.';

  @override
  String get errNotAllowed => 'You do not have permission for this.';

  @override
  String get errAttachmentRejected =>
      'This attachment is not allowed (type or size).';

  @override
  String get errInvalidInput => 'Please check your input.';

  @override
  String get errNotFound => 'Not found.';

  @override
  String get errEncryption => 'Encryption unavailable. Nothing will be sent.';

  @override
  String get errUnknown => 'Unknown error.';

  @override
  String get chatHint => 'Write a message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatAttach => 'Attach file';

  @override
  String get chatAttachPhoto => 'Send photo';

  @override
  String get chatPhotoFormat =>
      'This picture cannot be sent. Supported formats: JPEG, PNG, GIF and WebP.';

  @override
  String get chatPhotoTooManyPixels =>
      'This photo is too large (more than 50 megapixels).';

  @override
  String get chatReply => 'Reply';

  @override
  String chatReplyingTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get chatCancelReply => 'Cancel reply';

  @override
  String get chatReact => 'React';

  @override
  String get chatRetry => 'Sending failed – tap to retry';

  @override
  String get chatNotSent => 'Not sent. Please write it again.';

  @override
  String get chatSending => 'Sending …';

  @override
  String get chatStatusSent => 'Sent';

  @override
  String get chatStatusRead => 'Read';

  @override
  String chatStatusReadBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Read by $count',
      one: 'Read by 1',
    );
    return '$_temp0';
  }

  @override
  String get chatReadByTitle => 'Read by';

  @override
  String get chatEncryptedNote => 'End-to-end encrypted';

  @override
  String get chatAttachmentBlocked =>
      'Attachment blocked (type or size not allowed)';

  @override
  String get chatLoadAttachment => 'Load attachment';

  @override
  String get chatSaveAttachment => 'Save';

  @override
  String chatMessageFrom(String name) {
    return 'Message from $name';
  }

  @override
  String get chatMessageFromYou => 'Message from you';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get chatNewMessages => 'New messages';

  @override
  String get chatQuoteMore => 'Show more';

  @override
  String get chatQuoteLess => 'Show less';

  @override
  String get chatReplyUnavailable => 'Reply to a message that isn’t shown here';

  @override
  String get chatYou => 'You';

  @override
  String get chatFormerMember => 'Former member';

  @override
  String get chatFormerMemberQuoted => '“Former member”';

  @override
  String get logout => 'Sign out';

  @override
  String get logoutBody =>
      'Events, the shopping list, tasks, birthdays and memorial days, holidays and leave, avatar photos, cash books and contacts are removed from this device when the session ends. Everything already sent stays encrypted in your family and comes back after you sign in again; changes not yet sent are lost.';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsServer => 'Server';

  @override
  String get serverContactUnknown => 'Contact: not specified';

  @override
  String serverContact(String contact) {
    return 'Contact: $contact';
  }

  @override
  String get errAlreadyExists => 'This account already has a family.';

  @override
  String get errRateLimited => 'Too many requests. Please try again later.';

  @override
  String get chatUndecryptable => 'Message cannot be decrypted';

  @override
  String get syncing => 'Syncing …';

  @override
  String get reminderTitle => 'Reminder';

  @override
  String reminderBody(String duration) {
    return 'Event in $duration';
  }

  @override
  String get reminderBodyNow => 'The event starts now';

  @override
  String get activityChatBody => 'New messages';

  @override
  String get activityShoppingBody => 'New items on the shopping list';

  @override
  String get activityChannelName => 'Messages and shopping';

  @override
  String get activityChannelDescription =>
      'Notifications about new messages and shopping items. They never show any content.';

  @override
  String get settingsActivity => 'Notifications';

  @override
  String get settingsNotifyChat => 'New chat messages';

  @override
  String get settingsNotifyShopping => 'New items on the shopping list';

  @override
  String get settingsActivityHint =>
      'Notifications without content, only while the app is open. On mobile devices they may not arrive while the app is in the background or closed (there is no push service).';

  @override
  String get settingsActivityBadgeApple =>
      'Allow the number on the app icon in device settings under Notifications → FamilyNexus → Badges.';

  @override
  String get reminderChannelName => 'Reminders';

  @override
  String get reminderChannelDescription =>
      'Reminders for events. They never show any content.';

  @override
  String get durationNow => '0 minutes';

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String reminderBefore(String duration) {
    return '$duration before';
  }

  @override
  String get reminderAtStart => 'At start time';

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get remindersPermissionTitle => 'Permission missing';

  @override
  String get remindersHint =>
      'Reminders are local notifications on this device. They never show title or location.';

  @override
  String get remindersPermissionNotifications =>
      'Notifications are blocked. Without them no reminders appear.';

  @override
  String get remindersPermissionExact =>
      'Exact alarms are not allowed. Reminders may be late.';

  @override
  String get remindersAllow => 'Allow';

  @override
  String get remindersPermissionSystem =>
      'Notifications are switched off in the device settings. Allow them there for FamilyNexus, otherwise no reminders appear.';

  @override
  String get remindersOpenSettings => 'Open settings';

  @override
  String get todayAllEvents => 'All events';

  @override
  String get remindersOverview => 'Overview';

  @override
  String remindersDueHeader(int count) {
    return 'Due ($count)';
  }

  @override
  String remindersPlannedHeader(int count) {
    return 'Scheduled ($count)';
  }

  @override
  String remindersDueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders due',
      one: '1 reminder due',
    );
    return '$_temp0';
  }

  @override
  String remindersAcknowledge(String title) {
    return 'Acknowledge reminder for $title';
  }

  @override
  String get remindersAcknowledgeAll => 'Acknowledge all';

  @override
  String get remindersEmpty => 'No reminders due or scheduled.';

  @override
  String remindersFiresAt(String time) {
    return 'Reminder: $time';
  }

  @override
  String remindersPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders scheduled',
      one: '1 reminder scheduled',
      zero: 'No reminders scheduled',
    );
    return '$_temp0';
  }

  @override
  String get remindersDefault => 'Default reminder';

  @override
  String get remindersNone => 'None';

  @override
  String get viewDay => 'Day';

  @override
  String get viewWeek => 'Week';

  @override
  String get viewMonth => 'Month';

  @override
  String get viewAgenda => 'Agenda';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPrevious => 'Previous';

  @override
  String get calendarNext => 'Next';

  @override
  String get calendarAll => 'Everyone';

  @override
  String get calendarFilterPerson => 'Filter by person';

  @override
  String get calendarNoEvents => 'No events';

  @override
  String get calendarAllDay => 'All day';

  @override
  String get calendarNewEvent => 'New event';

  @override
  String calendarEventsOnDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
      zero: 'No events',
    );
    return '$_temp0';
  }

  @override
  String timeOffInvalid(int count, int days) {
    return 'Please check the name (at most $count characters, required for holidays) and the period: end not before start, at most $days days.';
  }

  @override
  String get timeOffLimit => 'No more entries are possible.';

  @override
  String get eventTypeTimeOff => 'Holidays and leave';

  @override
  String get settingsSectionCalendar => 'Calendar';

  @override
  String get timeOffSettingsSubtitle => 'Family holidays and members’ leave';

  @override
  String get timeOffHolidays => 'Holidays';

  @override
  String get timeOffLeave => 'Leave';

  @override
  String timeOffHolidayLine(String name) {
    return 'Holidays: $name';
  }

  @override
  String timeOffLeaveLine(String person) {
    return 'Leave: $person';
  }

  @override
  String timeOffLeaveNamedLine(String person, String name) {
    return 'Leave: $person · $name';
  }

  @override
  String timeOffMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'and $n more',
      one: 'and 1 more',
    );
    return '$_temp0';
  }

  @override
  String get timeOffHolidaysHint => 'Holidays apply to the whole family.';

  @override
  String get timeOffHolidaysModeratorsOnly =>
      'Moderators maintain the holidays.';

  @override
  String get timeOffHolidaysEmpty => 'No holidays entered yet.';

  @override
  String get timeOffLeaveVisible => 'All family members can see your leave.';

  @override
  String get timeOffLeaveEmpty => 'You have not entered any leave yet.';

  @override
  String get timeOffOthers => 'Other members’ leave';

  @override
  String timeOffFormer(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Former members ($n entries)',
      one: 'Former members (1 entry)',
    );
    return '$_temp0';
  }

  @override
  String timeOffPast(int n) {
    return 'Past ($n)';
  }

  @override
  String get timeOffHidden => 'Hidden by a moderator';

  @override
  String timeOffHiddenCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get timeOffHiddenHint =>
      'Hidden in the family. Deleting it also removes it on devices that still show it.';

  @override
  String get timeOffHolidayAdd => 'Add holidays';

  @override
  String get timeOffHolidayEdit => 'Edit holidays';

  @override
  String get timeOffHolidayDelete => 'Delete holidays';

  @override
  String get timeOffLeaveAdd => 'Add leave';

  @override
  String get timeOffLeaveEdit => 'Edit leave';

  @override
  String get timeOffLeaveDelete => 'Delete leave';

  @override
  String get timeOffLeaveRemove => 'Remove leave';

  @override
  String get timeOffRemove => 'Remove';

  @override
  String timeOffDeleteBody(String name, String range) {
    return 'Delete “$name” ($range) for all family members?';
  }

  @override
  String timeOffRemoveBody(String person, String range) {
    return 'Hide $person’s leave ($range) in the family? This cannot be undone.';
  }

  @override
  String get timeOffSaved => 'Entry saved.';

  @override
  String get timeOffDeleted => 'Entry deleted.';

  @override
  String get timeOffRemoved => 'Leave removed.';

  @override
  String get timeOffHolidayName => 'Name of the holidays';

  @override
  String get timeOffLeaveName => 'Name (optional)';

  @override
  String get timeOffFrom => 'From';

  @override
  String get timeOffTo => 'To';

  @override
  String get timeOffNameEmpty => 'Please enter a name.';

  @override
  String get timeOffNameInvalid =>
      'The name contains characters that are not allowed.';

  @override
  String get timeOffOrder => 'The end must not be before the start.';

  @override
  String timeOffTooLong(int days) {
    return 'At most $days days are possible.';
  }

  @override
  String calendarYearText(int day, int total, int left, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left days',
      one: '1 day',
      zero: '0 days',
    );
    return 'Day $day of $total · $_temp0 left · $percent% of the year elapsed';
  }

  @override
  String calendarYearSemantics(int percent) {
    return 'Year progress: $percent percent elapsed';
  }

  @override
  String get todayNext => 'Upcoming events';

  @override
  String get todayUnread => 'Unread messages';

  @override
  String todayUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
      zero: 'No unread messages',
    );
    return '$_temp0';
  }

  @override
  String get todayNoUpcoming => 'No events in the next 30 days.';

  @override
  String get todayOpenChat => 'Open chat';

  @override
  String get visibilityPrivate => 'Private';

  @override
  String get visibilityShared => 'Shared';

  @override
  String get visibilityPrivateHint =>
      'Only for you, encrypted between your own devices. Never sent to the family.';

  @override
  String get visibilitySharedHint =>
      'Sent encrypted to the family. Members see the event and can accept or decline.';

  @override
  String get visibilityChangeNote =>
      'Content already sent to the family stays on their devices, even if you make the event private later.';

  @override
  String get eventNew => 'New event';

  @override
  String get eventEdit => 'Edit event';

  @override
  String get eventTitle => 'Title';

  @override
  String get eventTitleRequired => 'Please enter a title.';

  @override
  String get eventAllDay => 'All day';

  @override
  String get eventStart => 'Start';

  @override
  String get eventEnd => 'End';

  @override
  String get eventEndBeforeStart => 'The end must be after the start.';

  @override
  String get eventLocation => 'Location';

  @override
  String get eventNote => 'Note';

  @override
  String get eventColor => 'Color';

  @override
  String eventColorName(int number) {
    return 'Color $number';
  }

  @override
  String get eventAttendees => 'Attendees';

  @override
  String get eventVisibility => 'Visibility';

  @override
  String eventTimeZone(String zone) {
    return 'Time zone: $zone';
  }

  @override
  String get eventSaveError => 'The event could not be saved.';

  @override
  String get eventRepeat => 'Repeat';

  @override
  String get repeatNone => 'None';

  @override
  String get repeatDaily => 'Daily';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String get repeatYearly => 'Yearly';

  @override
  String get repeatEvery => 'Every';

  @override
  String get repeatUnitDays => 'days';

  @override
  String get repeatUnitWeeks => 'weeks';

  @override
  String get repeatUnitMonths => 'months';

  @override
  String get repeatUnitYears => 'years';

  @override
  String get repeatEnds => 'Ends';

  @override
  String get repeatEndsNever => 'Never';

  @override
  String get repeatEndsOn => 'On date';

  @override
  String get repeatEndsAfter => 'After count';

  @override
  String get repeatCount => 'Count';

  @override
  String get repeatUntil => 'Last day';

  @override
  String repeatSummaryDaily(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Daily',
    );
    return '$_temp0';
  }

  @override
  String repeatSummaryWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks',
      one: 'Weekly',
    );
    return '$_temp0';
  }

  @override
  String repeatSummaryMonthly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months',
      one: 'Monthly',
    );
    return '$_temp0';
  }

  @override
  String repeatSummaryYearly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count years',
      one: 'Yearly',
    );
    return '$_temp0';
  }

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get eventDelete => 'Delete event';

  @override
  String get eventDeleteConfirm => 'Really delete this event?';

  @override
  String get eventDeleteSeriesConfirm =>
      'Delete all occurrences or just this one?';

  @override
  String get eventDeleteThis => 'Only this one';

  @override
  String get eventDeleteAll => 'All';

  @override
  String get eventDeleteError => 'The event could not be deleted.';

  @override
  String get eventShareInChat => 'Share in chat';

  @override
  String get eventShared => 'Shared in chat';

  @override
  String eventOwner(String name) {
    return 'By $name';
  }

  @override
  String get eventOwnerYou => 'By you';

  @override
  String get eventRsvp => 'Response';

  @override
  String get rsvpAccept => 'Accept';

  @override
  String get rsvpDecline => 'Decline';

  @override
  String get rsvpMaybe => 'Maybe';

  @override
  String get rsvpAccepted => 'Accepted';

  @override
  String get rsvpDeclined => 'Declined';

  @override
  String get rsvpMaybeStatus => 'Maybe';

  @override
  String get rsvpNone => 'No response';

  @override
  String get eventHistory => 'Recent changes on this device';

  @override
  String eventVersion(int version) {
    return 'Version $version';
  }

  @override
  String get eventRecurring => 'Repeats';

  @override
  String get eventCancelled => 'Deleted';

  @override
  String get eventReadOnly =>
      'Only the creator and moderators can change this event.';

  @override
  String get eventDeleteOccurrenceConfirm =>
      'Remove this occurrence from the series? The series stays.';

  @override
  String eventEditedLine(String name, String date) {
    return '$name · $date (as reported by the sender)';
  }

  @override
  String eventLastEditedBy(String name, String date) {
    return 'Last changed by $name · $date (as reported by the sender)';
  }

  @override
  String get eventYourReminders => 'Your reminders';

  @override
  String get eventResetReminders => 'Use default';

  @override
  String get chatEventCard => 'Event';

  @override
  String get chatEventMissing => 'Event not available';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get repeatUntilInvalid =>
      'The last repeat date is before the first event.';

  @override
  String get errReauth => 'Please confirm your password.';

  @override
  String get securityTitle => 'Emergency key and devices';

  @override
  String get securityPasswordTitle => 'Confirm password';

  @override
  String get securityPasswordHint =>
      'The server asks for your password. It is not stored.';

  @override
  String get securityStatusReady => 'This device is verified.';

  @override
  String get securityStatusNeeds => 'This device is not verified yet.';

  @override
  String get securityDevices => 'Devices of your account';

  @override
  String get securityDeviceThis => 'This device';

  @override
  String get securityDeviceVerified => 'Verified';

  @override
  String get securityDeviceUnverified => 'Not verified';

  @override
  String get securityVerifyDevice => 'Verify';

  @override
  String get securityVerifyPerson => 'Verify';

  @override
  String get verifyTitle => 'Verification';

  @override
  String verifyIncoming(String peer) {
    return '$peer wants to start a verification.';
  }

  @override
  String get verifyWaiting => 'Waiting for the other side …';

  @override
  String get verifyCompare =>
      'Compare these symbols with the ones on the other device. They must match in the same order.';

  @override
  String get verifyMatch => 'They match';

  @override
  String get verifyNoMatch => 'They do not match';

  @override
  String get verifyWaitingConfirm => 'Waiting for the other side to confirm …';

  @override
  String get verifyDone => 'Verified.';

  @override
  String get verifyCancelled => 'The verification was canceled.';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get familyManage => 'Management';

  @override
  String get familyInvite => 'Invite a member';

  @override
  String get familyInviteLinkTitle => 'Invite someone';

  @override
  String familyInviteLinkHint(String validity) {
    return 'The link is valid for $validity and can be used once. A moderator confirms the request before the person is admitted; the confirmation must also happen within this time. Only give it to the person you want to invite.';
  }

  @override
  String get familyInviteShowQr => 'Show QR code';

  @override
  String get familyInviteCopyLink => 'Copy link';

  @override
  String get familyInviteCopied => 'Link copied.';

  @override
  String get familyInviteById => 'Invite by user ID';

  @override
  String get familyInviteByIdHint => '@name:server';

  @override
  String get familyInviteSend => 'Invite';

  @override
  String get familyInviteInvalidId =>
      'Please enter a valid user ID, e.g. @anna:example.org.';

  @override
  String get familyInviteSent => 'Invitation sent.';

  @override
  String get familyRequests => 'Join requests';

  @override
  String get familyRequestApprove => 'Approve';

  @override
  String get familyRequestReject => 'Reject';

  @override
  String get familyMemberPromote => 'Make moderator';

  @override
  String get familyMemberRemove => 'Remove';

  @override
  String familyMemberRemoveConfirm(String name) {
    return 'Really remove $name from the family? Room keys are renewed; $name can no longer read new content.';
  }

  @override
  String familyMemberPromoteConfirm(String name) {
    return 'Make $name a moderator? Moderators can invite, promote and remove.';
  }

  @override
  String get familyRename => 'Change family name';

  @override
  String get familyRenamed => 'Name changed.';

  @override
  String get familyDone => 'Done.';

  @override
  String get familyOnlyModerators => 'Only moderators manage the family.';

  @override
  String get joinTitle => 'Join a family';

  @override
  String get joinHint =>
      'Paste the invitation link or open the link or QR code with the camera app.';

  @override
  String get joinLinkLabel => 'Invitation link';

  @override
  String get joinSend => 'Request to join';

  @override
  String get joinPending =>
      'Almost done! Your request is on its way. As soon as it is confirmed, you are in.';

  @override
  String get joinCancel => 'Withdraw request';

  @override
  String get invitationsTitle => 'Invitations';

  @override
  String invitationFrom(String inviter) {
    return 'Invitation from $inviter';
  }

  @override
  String get onbCreateOrJoin => 'Start a new family or join an existing one.';

  @override
  String get onbCreateTab => 'Create';

  @override
  String get onbJoinTab => 'Join';

  @override
  String get onbChangeAccount => 'Use a different account';

  @override
  String get lockTitle => 'FamilyNexus is locked';

  @override
  String get lockHint =>
      'Confirm with your device credentials (PIN, pattern, password or biometrics).';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockReason => 'Unlock FamilyNexus';

  @override
  String get settingsLock => 'App lock';

  @override
  String get settingsLockHint =>
      'Locks the app after inactivity. Confirmation uses your device lock; the app stores no PIN of its own. The lock is a privacy screen: it hides the app, while your data is protected by encryption and your device lock.';

  @override
  String get settingsLockUnavailable =>
      'No secure screen lock is set up on this device.';

  @override
  String get settingsLockUnavailableWindows =>
      'Windows Hello is currently unavailable or not set up.';

  @override
  String get settingsLockFailed => 'The confirmation was not successful.';

  @override
  String get settingsLockTimeout => 'Lock after';

  @override
  String get lockImmediately => 'Immediately';

  @override
  String get lock1min => '1 minute';

  @override
  String get lock5min => '5 minutes';

  @override
  String get lock15min => '15 minutes';

  @override
  String get settingsPrivacyPolicy => 'Privacy policy';

  @override
  String get settingsDeleteData => 'Delete all local data';

  @override
  String get settingsDeleteDataHint =>
      'Signs you out and deletes the database, keys and reminders on this device.';

  @override
  String get settingsDeleteDataHintWeb =>
      'Signs you out and deletes the database and keys in this browser.';

  @override
  String get deleteDataTitle => 'Delete all local data?';

  @override
  String get deleteDataBody =>
      'All data of this app on this device will be deleted permanently and you will be signed out. Messages and shared events on other family members’ devices cannot technically be deleted. Your account on the server remains; you can delete it under Settings → Account → “Delete account”.';

  @override
  String get deleteDataConfirm => 'Delete permanently';

  @override
  String get privacyTitle => 'Privacy policy';

  @override
  String get privacy1Title => 'Who processes your data?';

  @override
  String get privacy1Body =>
      'FamilyNexus is free software (AGPL-3.0). The app sends no data to the publisher and contains no telemetry, ads or analytics. The operator of the provider you chose (Matrix server) is responsible for processing on the server; you can see it during setup in the “Choose a provider” step and under “Advanced”. If you create an account in the app, your name, username, password and – if the provider requires it – your email address go only to this provider. With providers that have their own sign-in page (e.g. matrix.org) you enter these details directly on their page. The app shows this page in an embedded view (iOS, macOS, Android) or in the browser (Linux, Windows); the page then runs in the app’s process. Invitation links can open a page on GitHub Pages (carpeasrael.github.io); if you open such a link in a browser, GitHub as the host receives your IP address.';

  @override
  String get privacy2Title => 'What data exists?';

  @override
  String privacy2Body(String keyStore, String cipher) {
    return 'Chat messages, files, shared and private events, responses, the shopping list, task lists with their history, calendar themes (name and color), birthdays and memorial days (name and date, including third parties and deceased people), holidays and leave (name and dates; for leave, the member), cash books (date, store, amount, currency, note and optionally a photo of the receipt, encrypted in a separate room per book), family members including the choice of their avatar (only the ID of one of the twelve built-in avatars) and, if set, their avatar photo (cropped square and small, encrypted in the family room), the members’ read state (up to which message someone has read), the conversation you last had open (only if switched on) and your settings. Events and messages are stored encrypted ($cipher) on your device. The key is held here: $keyStore – not in the database file.';
  }

  @override
  String get privacy3Title => 'What does the server see?';

  @override
  String get privacy3Body =>
      'Messages, files and shared events are end-to-end encrypted (Matrix, Olm/Megolm); the server cannot read their content. Metadata remains visible to the operator: user ID, devices, timestamps, room size, memberships, public read receipts (who has read up to which message, and when; only when “Send read receipts” is on, visible to the server and to the provider of your chat partners), the choice of your avatar (one of twelve symbols; room state, not end-to-end encrypted), size and time of an avatar photo (the photo itself is end-to-end encrypted), members, times and sizes of the events of a cash book (not its content; that a room is a cash book of the family is visible in plain text in the room) and room and profile names (for example the family name). With your own server you decide who sees this information. It does not remove metadata or possible federation, though: with communication across servers, the servers of other accounts involved may also receive encrypted events and the metadata required for delivery via Matrix federation.';

  @override
  String get privacy4Title => 'Private events';

  @override
  String get privacy4Body =>
      'Private events are never sent to the family. Between your own devices they are synchronized through a private, encrypted room that only your account belongs to.';

  @override
  String get privacy5Title => 'Reminders and notifications';

  @override
  String get privacy5Body =>
      'Reminders are local notifications. They never show title, location or note, only “Event in …” or “The event starts now”. For new messages and shopping items the app only shows “New messages” or “New items on the shopping list”, without sender or content and only while it is open (on mobile devices they may not arrive in the background); the number of unread messages may appear on the app icon. There is no third-party push service.';

  @override
  String get privacy6Title => 'Permissions';

  @override
  String get privacy6Net => 'Internet (connection to the server)';

  @override
  String get privacy6NotifAndroid =>
      'notifications (reminders, new messages and shopping items) and exact alarms (reminders), boot notification (re-schedule reminders)';

  @override
  String get privacy6NotifApple =>
      'notifications and badges on the app icon (reminders, new messages and shopping items)';

  @override
  String get privacy6DesktopNote =>
      'Reminders and notifications about new messages and shopping items only appear while the app is running; the app asks for no permission for this.';

  @override
  String get privacy6Lock => 'device credentials (app lock)';

  @override
  String get privacy6Tail =>
      'No contacts, location, camera or microphone are needed.';

  @override
  String get privacy6BodyWeb =>
      'Internet (connection to the server). The web version asks for no permission for notifications, reminders or device credentials. No contacts, location, camera or microphone are needed.';

  @override
  String get privacy7Title => 'Backup and deletion';

  @override
  String get privacy7BackupAndroid => 'Android backups are disabled.';

  @override
  String get privacy7BackupIos => 'The app’s data is excluded from backups.';

  @override
  String get privacy7BackupMacos =>
      'The app’s data is excluded from backups (e.g. Time Machine).';

  @override
  String get privacy7BackupOther =>
      'The app does not create a backup of your data on the device itself.';

  @override
  String get privacy7KeyBackup =>
      'Separately, during setup the app creates an encrypted key backup with your provider, encrypted with your emergency key, which lets you restore your keys on additional or new devices.';

  @override
  String get privacy7Save =>
      'If you deliberately save an attachment via “Save”, the decrypted file is stored outside the app in the folder you chose. The app encrypts saved data overviews with a password you choose when saving. If you copy a data overview, the app tries to clear the clipboard after one minute.';

  @override
  String get privacy7Logout =>
      'When you sign out (Settings → Account), the app removes this account’s family data from the device, such as events, shopping lists, tasks, birthdays and memorial days, avatar photos and cash books, as well as contacts and the list of blocked members; app settings such as language and appearance are kept.';

  @override
  String get privacy7Wipe =>
      '“Delete all local data” removes all data, keys and reminders from this device.';

  @override
  String get privacy7WipeWeb =>
      '“Delete all local data” removes all data and keys from this browser.';

  @override
  String get privacy7Rest =>
      '“Delete account” (Settings → Account) permanently deletes your account at the provider and then all data on this device; with providers that have their own sign-in page (e.g. matrix.org) you confirm the deletion on their page. The app deletes the cookies, cache and local storage of the embedded page before loading and when it closes, on iOS and macOS also the remaining website data store (e.g. IndexedDB) and there on a full reset, as far as WebKit allows. If you quit the app while the page is open, a remainder may stay until the next page (on iOS and macOS also until the reset). Messages on other members’ devices cannot be forcibly deleted. Your emergency key is the only way to recover messages after losing all devices – keep it safe. If you copy it, the app tries to clear the clipboard after one minute; if you do not stay in the app, the key may remain there – clear it yourself then. If you save it as a file, it is stored unencrypted in the location you chose.';

  @override
  String get privacy8Title => 'Children';

  @override
  String get privacy8Body =>
      'FamilyNexus can also be used by children within a family. Legal guardians should accompany the setup, observe the terms of the chosen provider and discuss with the child who can see shared content. Where consent is required for an online service offered directly to children, the requirements of Art. 8 GDPR apply: in Germany, for persons under 16 this generally requires the consent or approval of the legal guardians; other countries may provide for other age limits. Confirmation by a family moderator is not an automatic check of age, guardianship or legally effective consent.';

  @override
  String get privacy9Title => 'Your rights';

  @override
  String get privacy9Body =>
      'Where the statutory requirements are met, you have in particular the following rights against the respective controller: access, rectification, erasure, restriction of processing, data portability, objection, and withdrawal of consent with effect for the future (Art. 15 to 18, 20, 21 and 7 (3) GDPR). You can also lodge a complaint with a data protection supervisory authority, in particular at the place of your habitual residence, your place of work or the place of the alleged infringement (Art. 77 GDPR). For processing by the publisher, use the contact under “Publisher and contact”; for account and server data, contact your provider. The publisher cannot delete or decrypt data on third-party servers himself. You manage local data in this app and delete your account under Settings → Account → “Delete account”. Other server data is managed by your server’s operator.';

  @override
  String get privacyPublisherTitle => 'Publisher and contact';

  @override
  String get privacyPublisherBody =>
      'Publisher of the app and contact for the processing within his area of responsibility: Alexander Ziemer, Nahestrasse 31 - 55593 Rüdesheim, Germany. Email for privacy enquiries: data_protection@chaostribunal.de. Through the app, the publisher receives no automatic usage reports and no copies of your chat messages, events or files. If you contact him yourself, he processes your contact details and the content you send him in order to handle your request. Never send your password, access token or your emergency key with a request.';

  @override
  String get privacyLegalTitle => 'Legal bases and processing locations';

  @override
  String get privacyLegalBody =>
      'Which legal basis applies in an individual case depends on the controller actually responsible and on the usage relationship. Processing necessary for an agreed account and communication service may be based on Art. 6 (1) point (b) GDPR; the server provider names the basis applicable to its service. Where processing is based on your consent, Art. 6 (1) point (a) GDPR applies; it can be withdrawn with effect for the future. For a support request initiated by you, the publisher processes your details under Art. 6 (1) point (b) GDPR where a contract is involved, otherwise under Art. 6 (1) point (f) GDPR (legitimate interest: answering the request and resolving reported problems). For strictly necessary local storage and access for providing app functions you have expressly requested, § 25 (2) No. 2 TDDDG is decisive in Germany, to the extent this provision applies. Local app data is processed on your devices. Where server data is located depends on your provider, its hosting and, where applicable, the servers of other parties involved. The app does not enforce an exclusive storage location within Germany, the EU or the European Economic Area. Processing outside this area may also take place when external websites are accessed or with cloud exports you choose yourself. The respective responsible provider must provide information about specific recipients, countries and relevant safeguards.';

  @override
  String get privacyFullTitle => 'Full privacy policy';

  @override
  String get privacyFullHint =>
      'The text in the app is a summary. The full privacy policy on the website is authoritative; if the German and English versions differ, the German version prevails. The entry opens it in your browser.';

  @override
  String privacyFullOpenFailed(String url) {
    return 'The page could not be opened in the browser. Address: $url';
  }

  @override
  String get familyRequestCheckValid => 'Valid invitation link';

  @override
  String get familyRequestCheckExpired =>
      'Link expired – reject the request and send a new link';

  @override
  String get familyRequestCheckUnknown => 'Unknown or already used link';

  @override
  String familyRequestApproveConfirm(String user) {
    return 'Add $user to the family? The invitation link is used up.';
  }

  @override
  String get identityVerified => 'Verified';

  @override
  String get identityPinned => 'Not checked in person';

  @override
  String get identityUnknown => 'No keys known';

  @override
  String get identityChanged => 'Identity changed';

  @override
  String identityChangedWarning(String name) {
    return '$name’s security key has changed. Their devices are blocked until you have checked each other in person using the emoji comparison.';
  }

  @override
  String get identityAccept => 'Accept change';

  @override
  String get identityAcceptConfirm =>
      'Only accept after you have checked in person (e.g. via emoji comparison). Continue?';

  @override
  String invitationUnexpectedWarning(String inviter) {
    return 'This invitation does not belong to a join request of yours. Only accept it if you know $inviter and expected the invitation.';
  }

  @override
  String memberActionsTooltip(String name) {
    return 'Actions for $name';
  }

  @override
  String familyInviteConfirm(String user) {
    return 'Invite $user? Invitees receive the family’s message keys even before accepting – only invite people you know for certain.';
  }

  @override
  String get attachmentSaveWarning =>
      'The file is decrypted and saved unencrypted in the folder you choose. It stays there after signing out or deleting app data. Continue?';

  @override
  String get tabShopping => 'Shopping';

  @override
  String get settingsShareOnlineStatus => 'Share online status';

  @override
  String get settingsShareReadReceipts => 'Send read receipts';

  @override
  String get settingsShareReadReceiptsHint =>
      'Shows family members up to which of your messages you have read, and shows you who has read yours. The server and the provider of your chat partners see who read what and when. When off, you only send private read markers and you do not see who has read your messages either. Receipts already sent cannot be taken back; nothing is sent afterwards for messages you have already read.';

  @override
  String get settingsShareOnlineStatusHint =>
      'Shows your family when you are using the app. It is sent end-to-end encrypted to family members’ devices only. When off, you appear offline to others.';

  @override
  String get presenceOnline => 'Online';

  @override
  String get presenceOffline => 'Offline';

  @override
  String get presenceUnknown => 'Status unknown';

  @override
  String presenceLastSeen(String ago) {
    return 'Last online $ago';
  }

  @override
  String get presenceSeenJustNow => 'Last online just now';

  @override
  String presenceAgoMinutes(int count) {
    return '$count min ago';
  }

  @override
  String presenceAgoHours(int count) {
    return '$count h ago';
  }

  @override
  String presenceAgoDays(int count) {
    return '$count d ago';
  }

  @override
  String get presenceSelfHidden => 'Your status is not shared';

  @override
  String get presenceSelf => 'You are online';

  @override
  String presenceOf(String name, String status) {
    return '$name: $status';
  }

  @override
  String get chatThreads => 'Conversations';

  @override
  String chatThreadFamily(String name) {
    return 'Family chat $name';
  }

  @override
  String chatThreadContact(String name) {
    return 'Outside the family: $name';
  }

  @override
  String get chatContactNote =>
      'Outside the family. Calendar items, lists and online status are not shared here.';

  @override
  String get roomKindContact => 'Contact chat';

  @override
  String get roomKindGroup => 'Group';

  @override
  String chatThreadDirect(String name) {
    return 'Direct chat with $name';
  }

  @override
  String chatUnreadCount(int count) {
    return '$count unread';
  }

  @override
  String get chatBackToList => 'Back to conversations';

  @override
  String chatPreviewYou(String text) {
    return 'You: $text';
  }

  @override
  String get chatPreviewAttachment => 'Attachment';

  @override
  String get chatPreviewEvent => 'Event';

  @override
  String chatDirectNote(String name) {
    return 'Only between you and $name, end-to-end encrypted';
  }

  @override
  String get chatDirectNotAvailable =>
      'This conversation is no longer available.';

  @override
  String get familyWriteMessage => 'Send message';

  @override
  String get shoppingTitle => 'Shopping list';

  @override
  String get shoppingNote => 'Shared with your family, end-to-end encrypted';

  @override
  String get shoppingHintItem => 'What do you need?';

  @override
  String get shoppingHintQuantity => 'Quantity (optional)';

  @override
  String get shoppingHintGroup => 'Group (optional)';

  @override
  String shoppingGroupHeader(String name, int count) {
    return '$name ($count)';
  }

  @override
  String shoppingNoGroup(int count) {
    return 'No group ($count)';
  }

  @override
  String shoppingUseGroup(String name) {
    return 'Use group $name';
  }

  @override
  String get shoppingAdd => 'Add';

  @override
  String get shoppingEmpty =>
      'The shopping list is empty. Add something above.';

  @override
  String shoppingOpenHeader(int count) {
    return 'To buy ($count)';
  }

  @override
  String shoppingDoneHeader(int count) {
    return 'Done ($count)';
  }

  @override
  String get shoppingClearDone => 'Remove done items';

  @override
  String shoppingClearConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count done items for the whole family?',
      one: 'Remove 1 done item for the whole family?',
    );
    return '$_temp0';
  }

  @override
  String shoppingCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items removed',
      one: '1 item removed',
    );
    return '$_temp0';
  }

  @override
  String get shoppingEditTitle => 'Edit item';

  @override
  String get shoppingEdit => 'Edit';

  @override
  String get shoppingDelete => 'Delete';

  @override
  String shoppingMarkDone(String name) {
    return 'Mark $name as done';
  }

  @override
  String shoppingMarkOpen(String name) {
    return 'Put $name back on the list';
  }

  @override
  String shoppingLastBy(String name) {
    return 'last changed by $name';
  }

  @override
  String get shoppingLastByYou => 'last changed by you';

  @override
  String get shoppingLimit =>
      'The shopping list is full (at most 300 items). Remove done items.';

  @override
  String get shoppingInvalid =>
      'This item is invalid (empty, too long or with forbidden characters).';

  @override
  String get todayOnlineHeader => 'Who is online';

  @override
  String get todayNobodyOnline => 'Nobody else is online right now.';

  @override
  String todayShoppingOpen(int count) {
    return 'Shopping list: $count open';
  }

  @override
  String get privacy10Title =>
      'Online status, read receipts, direct chats, shopping list, avatar';

  @override
  String get privacy10Body =>
      'The online status (“online” or “offline” with a time) is only sent as an end-to-end encrypted device message to devices of joined family members. The app keeps the received status only in working memory and does not build a permanent history from it; for delivery, the server may temporarily hold encrypted device messages. You can switch off sharing in the settings; the provider can still see connection times. The read receipt (“Read” under your messages) is a public read marker, visible to the server and to the provider of your chat partners (who has read up to which message, and when); it is on by default, and you can switch it off in the settings, then you only send private markers and do not see who has read either. Receipts already sent cannot be taken back. Direct chats are encrypted rooms between two family members. The shopping list is transferred encrypted in the family room like shared events and is stored encrypted on your device; all family members can change it. Besides you, moderators can change shared events (only you can delete them); the family then sees who changed them last, as reported by the sender. Your avatar is an exception: the choice of one of the twelve built-in avatars is kept as room state in the family room and is not end-to-end encrypted. Your own photo as an avatar, however, is end-to-end encrypted: all family members see it, the server only sees size and time. Moderators can take it out of the display. When you change or remove it, earlier copies are only redacted at the server on a best-effort basis; anyone who already received the photo keeps it, including members who have left. For children, parents or guardians should consent. The server and all family members see which symbol you chose; the choice stays in the room even if you are removed or your account is deleted. Otherwise the server only sees the metadata it always sees (see “What does the server see?”).';

  @override
  String onbFamilyFound(String name) {
    return 'Found family “$name” – you are already a member. Finishing setup.';
  }

  @override
  String get settingsAccent => 'Accent color';

  @override
  String get settingsAccentHint =>
      'Neon color for buttons, selection and highlights. Applies to the light and the dark theme.';

  @override
  String get accentTeal => 'Teal';

  @override
  String get accentMagenta => 'Magenta';

  @override
  String get accentViolet => 'Violet';

  @override
  String get accentSky => 'Sky blue';

  @override
  String get accentLime => 'Lime';

  @override
  String get accentOrange => 'Orange';

  @override
  String get accentRose => 'Rose';

  @override
  String get accentGreen => 'Green';

  @override
  String get menuOpen => 'Open menu';

  @override
  String menuVersion(String version) {
    return 'Version $version';
  }

  @override
  String get menuTitle => 'Menu';

  @override
  String get chatReport => 'Report message';

  @override
  String chatBlockSender(String name) {
    return 'Block $name';
  }

  @override
  String get reportTitle => 'Report message';

  @override
  String reportIntro(String server) {
    return 'The report goes to the operator of your server ($server). They cannot read the encrypted content. What is sent is the room and message ID, the chosen reason and your optional text; the report can be attributed to your account. The operator can read your text.';
  }

  @override
  String get reportCategorySpam => 'Spam or advertising';

  @override
  String get reportCategoryHarassment => 'Harassment or abuse';

  @override
  String get reportCategoryInappropriate => 'Inappropriate content';

  @override
  String get reportCategoryOther => 'Other reason';

  @override
  String get reportDetailsHint => 'Optional: What happened?';

  @override
  String get reportSend => 'Report';

  @override
  String get reportDone => 'Report sent.';

  @override
  String get reportBlockOffer => 'Block sender';

  @override
  String blockConfirmTitle(String name) {
    return 'Block $name?';
  }

  @override
  String blockConfirmBody(String name) {
    return 'Messages and the direct chat of $name are hidden on this device. $name is not told and stays a member of the family. You can undo the block at any time in the settings.';
  }

  @override
  String get blockConfirmAction => 'Block';

  @override
  String blockDone(String name) {
    return '$name is blocked.';
  }

  @override
  String get unblockAction => 'Unblock';

  @override
  String unblockDone(String name) {
    return '$name is unblocked.';
  }

  @override
  String get memberBlockedBadge => 'Blocked';

  @override
  String get settingsBlockedUsers => 'Blocked members';

  @override
  String get settingsBlockedUsersHint =>
      'Messages from blocked members are hidden.';

  @override
  String get blockedUsersEmpty => 'You have not blocked anyone.';

  @override
  String get privacy11Title => 'Reporting and blocking';

  @override
  String get privacy11Body =>
      'The app remembers blocked members only on this device (encrypted database); the list is not transmitted. If you report a message, the operator of your server receives the room and message ID, the chosen reason and your optional text; the report can be attributed to your account. The app does not transmit a decrypted copy of the message; the operator cannot read the encrypted content.';

  @override
  String get privacyContactsTitle => 'Contacts and groups';

  @override
  String get privacyContactsBody =>
      'Contacts and groups are optional and off by default. If you turn them on, the app stores a contact list: for each contact the user ID, a field for a nickname, the state (requested, confirmed, blocked) and, where known, the room ID of the shared chat, for each group its room ID, whether contacts are turned on, and for each entry the time of the last change. The list is stored encrypted in the private room of your account and in the database on your devices; in the private room, each uploaded change is a new event, and earlier versions and records of removed contacts and of groups you left remain in its history. Display names of your contacts and of the members of your groups come from their profile, are not part of this list and are stored with the chats, encrypted, in the database on your devices, also those of people whose request or invitation has not been accepted yet. The app records which security key your contacts and group members use, to detect changes, encrypted on the respective device and at most until you sign out. For family members, the record may also be kept in your account data at your provider, not end-to-end encrypted; it stays there even after they are no longer family members, also after a change of family. Records from earlier app versions may also be kept there for people who were invited to the family or had a join request at the time; these stay there as well. For everyone else, it stays only on the device. The content of messages is end-to-end encrypted. Your server and the servers of your contacts can still see who talks to whom, when and in which room; group names and display names are visible to them in plain text. In a group, every member sees the display name and user ID of all other members; new members cannot read messages from before their invitation. Events, lists and online status are never sent to contacts and never shared in groups. In chats with contacts and in groups, the app never sends public read receipts to any member, regardless of “Send read receipts”. “Check” asks your server and the server of the person you look up, at most 20 times per hour. The app does not read your phone book and does not check age; moderators can block contacts outside the family for a member, and only this app enforces it.';

  @override
  String get privacy11BodyContacts =>
      'The app remembers blocked accounts on this device (encrypted database). With contacts turned on, a block in the contacts area (contacts, requests, groups) is also recorded, encrypted, in the private room of your account so that it applies on all your devices, but only if the person is not in the family room when you block them. If you block people in the family room (family members, people invited to the family and people with a join request), or if you block someone in the family chat or in family direct chats, the block only applies on the device where you set it. If you report a message, the operator of your server receives the room and message ID, the chosen reason and your optional text; the report can be attributed to your account. The app does not transmit a decrypted copy of the message; the operator cannot read the encrypted content.';

  @override
  String get familyInviteMail => 'Send by email';

  @override
  String get inviteMailSubject => 'Invitation to FamilyNexus';

  @override
  String inviteMailBody(String link, String validity) {
    return 'Hello,\n\nI am inviting you to our family on FamilyNexus – family calendar and chat, private and encrypted.\n\nHow it works (about 2 minutes):\n1. Install the FamilyNexus app.\n2. Tap this link – or open the app, choose “I was invited” and paste the link:\n\n$link\n\n3. Create your account.\n4. A moderator must confirm your request before you are admitted. Please let me know briefly once you have sent it, because moderators are not notified.\n\nThe link is valid for $validity. The confirmation must also happen within this time.';
  }

  @override
  String get familyInviteMailFailed =>
      'No mail app found. The link was copied instead.';

  @override
  String get onbInvitedTitle => 'You have been invited';

  @override
  String onbInvitedJoin(String family) {
    return 'Join “$family”';
  }

  @override
  String get onbInvitedOther => 'Create or join a different family instead';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get tasksNote =>
      'Only moderators create lists. Only the assigned person can check items off.';

  @override
  String get tasksEmpty => 'No task lists yet.';

  @override
  String get tasksSectionMine => 'Assigned to me';

  @override
  String get tasksSectionOthers => 'Other lists';

  @override
  String get tasksNew => 'New task list';

  @override
  String get tasksEditTitle => 'Edit task list';

  @override
  String get tasksFieldTitle => 'Title';

  @override
  String get tasksFieldAssignee => 'Assigned to';

  @override
  String get tasksFieldInterval => 'Repeats';

  @override
  String get tasksFieldItems => 'Items (one per line)';

  @override
  String get tasksIntervalDaily => 'Daily';

  @override
  String get tasksIntervalWeekly => 'Weekly';

  @override
  String get tasksIntervalMonthly => 'Monthly';

  @override
  String get tasksResetDaily => 'Restarts every day at midnight';

  @override
  String tasksAssignedTo(String name) {
    return 'Assigned to $name';
  }

  @override
  String get tasksAssignedToYou => 'Assigned to you';

  @override
  String tasksProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get tasksDelete => 'Delete list';

  @override
  String tasksDeleteConfirm(String title) {
    return 'Delete list “$title”?';
  }

  @override
  String tasksMarkDone(String item) {
    return 'Mark $item as done';
  }

  @override
  String tasksMarkUndone(String item) {
    return 'Undo completion of $item';
  }

  @override
  String get tasksCommentTitle => 'Done';

  @override
  String get tasksCommentHint => 'Comment (optional)';

  @override
  String get tasksConfirmDone => 'Done';

  @override
  String tasksDoneOn(String date, String time) {
    return 'Done on $date at $time';
  }

  @override
  String get tasksHistory => 'History';

  @override
  String get tasksHistoryEmpty => 'No entries yet.';

  @override
  String tasksHistoryDone(String item) {
    return '$item done';
  }

  @override
  String tasksHistoryUndone(String item) {
    return '$item undone';
  }

  @override
  String tasksHistoryLine(String name, String date, String time) {
    return '$name · $date, $time';
  }

  @override
  String get tasksInvalid =>
      'Please enter a title, a person and at least one item.';

  @override
  String get tasksLimit =>
      'Limit reached: too many task lists, items or entries.';

  @override
  String todayTasksOpen(int count) {
    return 'Tasks for you: $count open';
  }

  @override
  String get privacy12Title => 'Task lists';

  @override
  String get privacy12Body =>
      'Task lists and their history (who completed which item and when, including an optional comment) are sent end-to-end encrypted in the family room like shared events and are stored encrypted on your device. All family members can read them. Birthdays and memorial days (name of the person and date, including third parties and deceased people) and calendar themes (name and color) are likewise sent end-to-end encrypted in the family room. Holidays and leave (name and dates; for leave, the member) are also sent end-to-end encrypted in the family room and are visible to all family members. Moderators can hide other members’ leave: it is then no longer shown in the calendar, but its name and dates remain stored on the devices and in the room history. Devices that read the history only after the hiding moderator has left the family or lost the role may show it again. The server only sees the metadata it always sees (see “What does the server see?”), plus the choice of your avatar (room state, not end-to-end encrypted). It does not see an avatar photo, only the size and time of the encrypted events. Cash books: entries (date, store, amount, currency, note) and photos of receipts are end-to-end encrypted in a separate room per book and stored encrypted on your device. Only moderators of the family use them; all members of a book see all entries and receipts. Anyone invited later also sees the earlier history, including earlier versions of entries. Receipts are reduced in size before sending, camera data and location data (EXIF) are removed; they can still show card or personal data. Deleting or changing an entry creates a new event: earlier versions remain encrypted in the history, with the members and on the server; only your own receipt file is redacted on a best-effort basis, and whoever already received it keeps it. Anyone who is removed or leaves a book keeps what they have already received. The creator cannot leave a book by hand; if they switch families, their device leaves the book automatically, after which nobody can invite or remove anyone. If someone leaves the family, they can stay in the book and see new entries until the reconciliation on the creator’s device (online, itself in the family) removes them; this also applies if they are no longer a moderator.';

  @override
  String get webUnlockTitleCreate => 'Set up the browser vault';

  @override
  String get webUnlockBodyCreate =>
      'This browser stores your data encrypted. Choose a password for it. It is not stored anywhere and cannot be recovered; if you forget it, the only way out is to delete all local data and sign in again.';

  @override
  String get webUnlockTitle => 'Unlock FamilyNexus';

  @override
  String get webUnlockBody => 'Enter the password for this browser.';

  @override
  String get webPassword => 'Password';

  @override
  String get webPasswordRepeat => 'Repeat password';

  @override
  String get webPasswordTooShort => 'At least 10 characters.';

  @override
  String get webPasswordMismatch => 'The passwords do not match.';

  @override
  String get webPasswordWrong => 'Wrong password.';

  @override
  String get webVaultFailed =>
      'The vault could not be opened. Possible reasons: the page is not loaded over a secure connection (https), or the browser storage is full or blocked.';

  @override
  String get webWipeFailed =>
      'The data could not be deleted. Check whether the browser storage is blocked and try again.';

  @override
  String get webUnlockAction => 'Unlock';

  @override
  String get webCreateAction => 'Create vault';

  @override
  String get webUnlockBusy => 'Unlocking …';

  @override
  String get webWipeBusy => 'Deleting …';

  @override
  String get webForgotPassword => 'Forgot the password? Delete all local data';

  @override
  String get webTabBusyTitle => 'FamilyNexus is already open';

  @override
  String get webTabBusyBody =>
      'The app is already running in another tab or window of this browser. Two tabs at the same time would corrupt the local data. Close the other tab and try again.';

  @override
  String get webEmbeddedTitle => 'Opened inside another page';

  @override
  String get webEmbeddedBody =>
      'For security reasons, FamilyNexus cannot be used embedded in another website. Open the app directly in its own tab.';

  @override
  String get privacy13Title => 'Browser version';

  @override
  String get privacy13Body =>
      'In the web version your data is stored encrypted in this browser (IndexedDB, SQLite3MultipleCiphers). The key is protected by your browser password, which is stored nowhere. There is no screen protection, no reminders and no notifications, even while the page is open. Do not use the web version on a computer that is not yours or that others share. The page loads nothing from third parties.';

  @override
  String get startCreateTitle => 'Start a new family';

  @override
  String get startCreateBody =>
      'You set everything up and then invite your family.';

  @override
  String get startInvitedTitle => 'I was invited';

  @override
  String get startInvitedBody => 'You received a link or QR code.';

  @override
  String get startLoginTitle => 'I already have an account';

  @override
  String get startLoginBody =>
      'You already use FamilyNexus, e.g. on another device.';

  @override
  String get startHaveAccount => 'I already have an account';

  @override
  String get regTitle => 'Create account';

  @override
  String get regNameLabel => 'What is your name?';

  @override
  String get regNameHint => 'e.g. Anna Miller';

  @override
  String get regUsernameLabel => 'Your username';

  @override
  String get regUsernameHint =>
      'You sign in with it. 3 to 32 characters: lowercase letters, digits, dot, underscore or hyphen.';

  @override
  String get regUsernameFree => 'This username is available.';

  @override
  String get regUsernameTaken => 'This username is already taken.';

  @override
  String regUsernameTakenSuggest(String suggestion) {
    return 'Already taken – how about “$suggestion”?';
  }

  @override
  String regUseSuggestion(String suggestion) {
    return 'Use “$suggestion”';
  }

  @override
  String get regUsernameInvalid =>
      'Please use 3 to 32 characters: lowercase letters, digits, dot, underscore or hyphen.';

  @override
  String get regPasswordHint =>
      'At least 8 characters. You will also use your username and password to sign in on a new device.';

  @override
  String get passwordShow => 'Show password';

  @override
  String get passwordHide => 'Hide password';

  @override
  String get accountPasswordRepeat => 'Repeat password';

  @override
  String get regPasswordMismatch => 'The passwords do not match.';

  @override
  String get regPasswordTooShort => 'The password needs at least 8 characters.';

  @override
  String get regNameMissing => 'Please enter your name.';

  @override
  String get regProviderNotReady =>
      'The provider is not ready yet. Wait a moment or check the address.';

  @override
  String get passwordChangeTitle => 'Change password';

  @override
  String get passwordChangeCurrent => 'Current password';

  @override
  String get passwordChangeNew => 'New password';

  @override
  String get passwordChangeHint =>
      'The new password applies to new sign-ins; your emergency key stays the same. In the web version, the password for this browser does not change.';

  @override
  String get passwordChanging => 'Changing password …';

  @override
  String get passwordChangeLogoutOthers => 'Sign out other devices';

  @override
  String get passwordChangeLogoutOthersHint =>
      'Sign out all other devices if someone might know your password. You must sign in on those devices again and unlock them with this device or the emergency key; changes not yet sent there are lost.';

  @override
  String get passwordChangeConfirm => 'Change password';

  @override
  String get passwordChangeCurrentMissing =>
      'Please enter your current password.';

  @override
  String get passwordChangeTooLong =>
      'The new password can have at most 512 characters.';

  @override
  String get passwordChangeSame =>
      'The new password must differ from the current one.';

  @override
  String get passwordChangeWrongCurrent =>
      'The current password is not correct.';

  @override
  String get passwordChangeUncertain =>
      'No response from the server. Try again. If the app then says the current password is not correct, your new password already applies.';

  @override
  String get passwordChangeUnavailable =>
      'Your provider does not allow changing the password in the app.';

  @override
  String get passwordChangeBrowserBody =>
      'Your password is held by your provider. You change it on their account page.';

  @override
  String get passwordChangeBrowserOpen => 'Open account page';

  @override
  String get passwordChanged => 'Password changed.';

  @override
  String get regCreate => 'Create account';

  @override
  String get regCreating => 'Creating account …';

  @override
  String get regExtraTitle => 'One more quick step';

  @override
  String get regTermsBody => 'The provider asks you to accept its terms.';

  @override
  String get regTermsAgree => 'I have read and accept the terms.';

  @override
  String get regEmailBody =>
      'Enter your email address. The provider will send you a confirmation link. The address goes only to the provider, not to us.';

  @override
  String get regEmailLabel => 'Email address';

  @override
  String get regEmailInvalid => 'Please enter a valid email address.';

  @override
  String get regEmailSend => 'Send confirmation';

  @override
  String regEmailSent(String email) {
    return 'The provider sent an email to $email. Open it and tap the link. Then come back here.';
  }

  @override
  String get regEmailConfirmed => 'I have confirmed';

  @override
  String get regEmailResend => 'Send email again';

  @override
  String get regEmailNotYet =>
      'Not confirmed yet. Please open the link in the email (also check your spam folder).';

  @override
  String get regTokenBody =>
      'This provider only activates accounts with an access code. You get it from the provider (it is not the family’s invitation link).';

  @override
  String get regTokenLabel => 'Provider access code';

  @override
  String get regTokenWrong => 'The code does not match. Please check it.';

  @override
  String get regCaptchaBody =>
      'Please confirm briefly on the provider’s page that you are not a robot. Then close the page (in the app with “Done”, in the browser simply the window); you continue here automatically.';

  @override
  String get regCaptchaOpen => 'Open page';

  @override
  String get regCaptchaDone => 'I am done';

  @override
  String get regCaptchaNotYet =>
      'Not finished yet. Please complete the check on the provider’s page.';

  @override
  String get regCaptchaNoPage =>
      'The page could not be opened. Please try again.';

  @override
  String regOAuthIntro(String host) {
    return 'At $host you create your account on the provider’s page. Afterwards you return here automatically.';
  }

  @override
  String regOAuthCreate(String host) {
    return 'Create account at $host';
  }

  @override
  String regExternalBody(String host) {
    return 'The app cannot create an account at $host. Create it on the provider’s website and then sign in here.';
  }

  @override
  String get regExternalOpen => 'Open website';

  @override
  String get regExternalLogin => 'I have an account – sign in';

  @override
  String get regElementOpen => 'Start Element';

  @override
  String regElementMissing(String host) {
    return 'Element is not installed. You can download it here and create an account on $host there. Afterwards choose “I have an account – sign in” here.';
  }

  @override
  String get regElementDownload => 'Download Element';

  @override
  String familyRequestCheckCode(String id) {
    return 'Request via family code (no link) – only confirm if you know and expect $id';
  }

  @override
  String get familyCodeTitle => 'Family code';

  @override
  String get familyCodeHint =>
      'Anyone who wants to join without a link enters this code. You must then confirm the request explicitly.';

  @override
  String get familyCodeCopy => 'Copy code';

  @override
  String get familyCodeCopied => 'Code copied';

  @override
  String get joinCodeTitle => 'Join without a link (family code)';

  @override
  String get joinCodeHint =>
      'Ask a moderator for the family code. They have to confirm your request.';

  @override
  String get joinCodeLabel => 'Family code';

  @override
  String get joinCodeInvalid =>
      'That is not a valid family code. It starts with “!” and contains a server, e.g. !abc:matrix.org.';

  @override
  String get joinRejected =>
      'Your request was declined. Ask the family whether they want to invite you, then try again with a new link.';

  @override
  String get joinRejectedOk => 'Got it';

  @override
  String get joinDiagnosticDetails => 'Details';

  @override
  String get joinDiagnosticTitle => 'Technical details';

  @override
  String get joinDiagnosticCopy => 'Copy';

  @override
  String get joinDiagnosticCopied => 'Copied';

  @override
  String tabFamilyRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Family – $count open requests',
      one: 'Family – 1 open request',
    );
    return '$_temp0';
  }

  @override
  String tabTasksOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tasks – $count open',
      one: 'Tasks – 1 open',
    );
    return '$_temp0';
  }

  @override
  String get familyInviteServerLabel => 'Account server for newcomers';

  @override
  String get familyInviteServerHint =>
      'Newcomers create their account and sign in on this server. Leave empty to use your own server. The family room stays where it is.';

  @override
  String get familyInviteServerApply => 'Create new link';

  @override
  String get familyInviteServerInvalid => 'That is not a valid server address.';

  @override
  String oauthWaiting(String host) {
    return 'Please continue on the page of $host … Afterwards you continue here automatically.';
  }

  @override
  String loginOAuthIntro(String host) {
    return 'At $host you sign in on the provider’s page. Afterwards you return here automatically.';
  }

  @override
  String loginOAuth(String host) {
    return 'Sign in at $host';
  }

  @override
  String get loginSessionEndedNotice =>
      'Your session was ended, for example because your account or sign-in at the provider is no longer valid. Sign in again.';

  @override
  String get loginNoAccount => 'No account yet? Create one';

  @override
  String get advTitle => 'Advanced';

  @override
  String advServerInfo(String host) {
    return 'Your account is hosted at $host.';
  }

  @override
  String advChecking(String host) {
    return 'Connecting to $host …';
  }

  @override
  String get advEnterProvider => 'Please enter the provider’s address.';

  @override
  String advUnreachable(String host) {
    return '$host cannot be reached right now. Check your internet connection.';
  }

  @override
  String get advExplain =>
      'FamilyNexus uses the open Matrix network. Your account is hosted by a provider of your choice – or on your own server.';

  @override
  String advStandardProvider(String host) {
    return '$host (recommended)';
  }

  @override
  String get advOtherProvider => 'Use another provider';

  @override
  String get advProviderLabel => 'Provider address';

  @override
  String get advProviderHint => 'e.g. matrix.example.org';

  @override
  String get keyTitle => 'Your emergency key';

  @override
  String get keyIntro =>
      'Your messages and events are encrypted. So that you can open them on a new phone too, you now get an emergency key – like a spare key for your front door.';

  @override
  String get keyCreate => 'Create emergency key';

  @override
  String get keyCreating => 'Creating …';

  @override
  String get keyShownIntro =>
      'If you lose your phone, you need this key to get your messages back. Nobody else – not even we – can restore it. It is shown only now.';

  @override
  String get keyCopy => 'Copy';

  @override
  String get keyCopied =>
      'Copied. Paste it e.g. into your password manager. The app tries to clear the clipboard after one minute. If in doubt, clear it yourself.';

  @override
  String get keySave => 'Save as file';

  @override
  String get keySavedFile => 'Saved. Keep the file safe – ideally printed.';

  @override
  String get keyPrintHint =>
      'Tip: save the file and print it – or copy the key onto paper.';

  @override
  String get keySavedCheck => 'I have stored the emergency key safely.';

  @override
  String get keyFileName => 'FamilyNexus-emergency-key.txt';

  @override
  String keyFileBody(String user, String provider, String key, String date) {
    return 'FamilyNexus – emergency key\n\nAccount: $user\nProvider: $provider\nCreated on: $date\n\nEmergency key:\n$key\n\nHow to use it: install FamilyNexus on the new device, choose “I already have an account”, sign in and enter the emergency key under “Unlock this device”.\n\nKeep this sheet safe and do not give it to anyone.';
  }

  @override
  String get keyRestoreTitle => 'Unlock this device';

  @override
  String get keyRestoreIntro =>
      'Your account is already protected. Unlock this device – with another device where you are signed in, or with your emergency key.';

  @override
  String keyVerifyWithDevice(String device) {
    return 'Confirm with “$device”';
  }

  @override
  String get keyNoOtherDevice =>
      'No other device found. Use your emergency key.';

  @override
  String get keyRestoreLabel => 'Emergency key';

  @override
  String get keyRestoreButton => 'Unlock';

  @override
  String get keyRestoring => 'Unlocking …';

  @override
  String get keyRestoreFailed =>
      'The emergency key does not match. Please check it again.';

  @override
  String get keyRenewTitle => 'New emergency key';

  @override
  String get keyRenewIntro =>
      'Lost your emergency key or want to replace it? Create a new one here. From then on, only the new one counts in the app – keep only that one. If the old one has fallen into the wrong hands, this does not fully protect you. Your messages, events and devices stay as they are.';

  @override
  String get keyRenew => 'Create new emergency key';

  @override
  String get securityKeyRenewHint =>
      'In case you lost it. In the app, only the new one counts afterwards.';

  @override
  String get inviteStepTitle => 'Invitation';

  @override
  String get inviteStepBody =>
      'Paste the invitation link you received. Got a QR code? Scan it with the camera app – FamilyNexus then opens by itself.';

  @override
  String get inviteStepNoLink =>
      'No link? Ask the person inviting you to send you one.';

  @override
  String joinCardBody(String family, String inviter, String server) {
    return 'You are joining the family “$family”. You were invited by $inviter (account at $server).';
  }

  @override
  String joinCardBodyNoName(String inviter, String server) {
    return 'You are joining a family. You were invited by $inviter (account at $server).';
  }

  @override
  String joinCardNote(String inviter) {
    return 'Details according to the invitation. A moderator must confirm your request before you are admitted.';
  }

  @override
  String get joinCardDetails => 'Details';

  @override
  String get joinCardDetailsInviter => 'User ID of the inviting person';

  @override
  String get joinCardDetailsServer => 'Family server';

  @override
  String get joinDiscard => 'Discard';

  @override
  String get joinSending => 'Sending …';

  @override
  String joinWaiting(String inviter) {
    return 'Almost done! $inviter still needs to confirm you. Let them know – you can close the app in the meantime.';
  }

  @override
  String get joinAlreadyInFamily => 'You are already in a family.';

  @override
  String get familyNameHint => 'e.g. The Millers';

  @override
  String familyCreatedTitle(String name) {
    return 'Done! “$name” is set up.';
  }

  @override
  String get familyCreatedBody =>
      'Now invite your family – by QR code, email or link. You can also do this later under “Family”.';

  @override
  String get familyInviteNow => 'Invite now';

  @override
  String get later => 'Later';

  @override
  String get familySwitchToJoin => 'I was invited after all';

  @override
  String get familySwitchToCreate => 'Start a new family instead';

  @override
  String get familyInviteIntro =>
      'Invite family members. They get a link or QR code and send you a request that you confirm.';

  @override
  String get familyInviteSomeone => 'Invite someone';

  @override
  String get familyInviteScanHint =>
      'Let the person scan this code with their phone camera – or send them the link.';

  @override
  String familyRequestFrom(String name) {
    return '$name wants to join';
  }

  @override
  String get errUsernameTaken => 'This username is already taken.';

  @override
  String get errUsernameInvalid =>
      'This username is not allowed. Please choose another one.';

  @override
  String get errWeakPassword =>
      'The password is too weak. Please choose a stronger password.';

  @override
  String get errRegistrationDisabled =>
      'The app cannot create an account with this provider. Create it on their website.';

  @override
  String get errEmailInUse =>
      'This email address is already used by another account.';

  @override
  String get errOAuthCancelled =>
      'The sign-in at the provider was not completed. Please try again.';

  @override
  String get errOAuthAborted =>
      'The sign-in at the provider was not completed. You can try again at any time.';

  @override
  String joinCardServerMismatch(String family, String inviter) {
    return 'Caution: the family is hosted at $family, but the inviting person at $inviter. Only join if you really expected this invitation.';
  }

  @override
  String get weekdayLongMon => 'Monday';

  @override
  String get weekdayLongTue => 'Tuesday';

  @override
  String get weekdayLongWed => 'Wednesday';

  @override
  String get weekdayLongThu => 'Thursday';

  @override
  String get weekdayLongFri => 'Friday';

  @override
  String get weekdayLongSat => 'Saturday';

  @override
  String get weekdayLongSun => 'Sunday';

  @override
  String get tasksBadgeWeekdays => 'Mon–Fri';

  @override
  String get tasksFieldDescription => 'Description (optional)';

  @override
  String get tasksDescriptionHint => 'e.g. what exactly needs to be done';

  @override
  String get tasksRepeatMonthlyWeekday => 'Monthly by weekday';

  @override
  String get tasksRepeatMonthlyDate => 'Monthly by date';

  @override
  String get tasksDailyAllDays => 'Every day (including Saturday and Sunday)';

  @override
  String get tasksDailyWeekdays => 'Monday to Friday (no weekend)';

  @override
  String get tasksFieldWeekday => 'Weekday';

  @override
  String get tasksFieldOrdinal => 'Which';

  @override
  String get tasksFieldDay => 'Day of the month';

  @override
  String get tasksOrdinal1 => 'First';

  @override
  String get tasksOrdinal2 => 'Second';

  @override
  String get tasksOrdinal3 => 'Third';

  @override
  String get tasksOrdinal4 => 'Fourth';

  @override
  String get tasksOrdinalLast => 'Last';

  @override
  String get tasksOrdinalInText1 => 'first';

  @override
  String get tasksOrdinalInText2 => 'second';

  @override
  String get tasksOrdinalInText3 => 'third';

  @override
  String get tasksOrdinalInText4 => 'fourth';

  @override
  String get tasksOrdinalInTextLast => 'last';

  @override
  String get tasksRuleWeekdays => 'Monday to Friday';

  @override
  String tasksRuleWeekly(String weekday) {
    return 'Weekly on $weekday';
  }

  @override
  String tasksRuleMonthlyWeekday(String ordinal, String weekday) {
    return 'Monthly on the $ordinal $weekday';
  }

  @override
  String tasksRuleMonthlyDate(int day) {
    return 'Monthly on day $day';
  }

  @override
  String get tasksResetWeekdays => 'Restarts Monday to Friday, not on weekends';

  @override
  String tasksResetWeeklyOn(String weekday) {
    return 'Restarts every $weekday';
  }

  @override
  String tasksResetMonthlyWeekday(String ordinal, String weekday) {
    return 'Restarts every month on the $ordinal $weekday';
  }

  @override
  String tasksResetMonthlyDate(int day) {
    return 'Restarts every month on day $day';
  }

  @override
  String tasksResetMonthlyDateShort(int day) {
    return 'Restarts every month on day $day – in months without that day on the last day of the month';
  }

  @override
  String tasksNextReset(String date) {
    return 'Next restart: $date';
  }

  @override
  String get tasksDescriptionTooLong =>
      'The description is too long. Please shorten it a little.';

  @override
  String get joinLinkNotALink =>
      'This is not an invitation link. An invitation link starts with “https://carpeasrael.github.io/FamilyNexus/join/” or “familynexus://join”.';

  @override
  String get joinLinkDamaged =>
      'The link is incomplete or damaged – this often happens when forwarding it. Please copy it again completely or scan the QR code.';

  @override
  String get joinLinkExpired =>
      'This invitation link has expired. Please ask the person inviting you for a new link.';

  @override
  String get joinLinkNewerVersion =>
      'This link comes from a newer version of FamilyNexus. Please update the app and try again.';

  @override
  String joinCardLocalServer(String server) {
    return 'Caution: this family is hosted on a server in a home network ($server). It can only be reached when your device is on the same network (e.g. the family’s Wi-Fi). Only continue if you expected this invitation.';
  }

  @override
  String inviteValidityDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get familyInviteValidityLabel => 'Valid for';

  @override
  String inviteValidityInSentence(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'one day',
    );
    return '$_temp0';
  }

  @override
  String joinCardLocalOtherAccount(String family, String own) {
    return 'This family is hosted on a server in a home network ($family). With your account at $own you cannot join it. Create an account at $family instead (sign out and choose “I was invited”).';
  }

  @override
  String advLocalConsent(String host) {
    return 'The invitation points to a server in a home network ($host). Only connect if you expected the invitation and are on the same network (e.g. the family’s Wi-Fi).';
  }

  @override
  String advLocalConnect(String host) {
    return 'Connect to $host';
  }

  @override
  String get settingsStorageTitle => 'Storage locations';

  @override
  String get settingsStorageDbDir => 'Database folder';

  @override
  String get settingsStorageBrowser =>
      'Browser storage (IndexedDB) of this web address';

  @override
  String get settingsStorageAppDb =>
      'App data: events, lists, settings (encrypted)';

  @override
  String get settingsStorageMatrixDb =>
      'Chat and sync data: Matrix (encrypted)';

  @override
  String get settingsStorageKeys => 'Database keys';

  @override
  String get settingsStorageOnline => 'Online at the Matrix provider';

  @override
  String get keyStoreAndroid => 'Android Keystore (bound to this device)';

  @override
  String get keyStoreApple => 'Device keychain (not in iCloud)';

  @override
  String get keyStoreLinux => 'System keyring (Secret Service)';

  @override
  String get keyStoreLinuxFlatpak =>
      'Protected storage of the Flatpak sandbox (Secret portal)';

  @override
  String get keyStoreWindows => 'Windows Credential Manager';

  @override
  String get keyStoreBrowser =>
      'Password-protected vault in browser storage (localStorage)';

  @override
  String get settingsReportLocal =>
      'Data overview: show all locally stored data';

  @override
  String get settingsReportOnline =>
      'Data overview: show all data stored online';

  @override
  String get settingsReportOpen => 'Data overview: open a saved file';

  @override
  String get reportLocalTitle => 'Locally stored data';

  @override
  String get reportOnlineTitle => 'Data stored online';

  @override
  String get reportWarning =>
      'The overview shows your data in plain text. When you copy it, the data leaves the app’s encrypted storage. The app encrypts a saved file with a password.';

  @override
  String get reportCopy => 'Copy';

  @override
  String get reportCopied =>
      'Overview copied. The app tries to clear the clipboard after one minute. If in doubt, clear it yourself.';

  @override
  String get reportSave => 'Save as file';

  @override
  String get reportSaved => 'Overview saved.';

  @override
  String get exportPwTitle => 'Encrypt overview';

  @override
  String get exportPwHint =>
      'Without this password nobody can open the file, not even you. The app does not store it.';

  @override
  String get exportPwSuggested => 'Suggested password';

  @override
  String get exportPwSuggestedHint =>
      'Seven random words. Write them down exactly as shown, including the hyphens.';

  @override
  String get exportPwOther => 'Suggest another';

  @override
  String get exportPwNoted => 'I have written down the password';

  @override
  String get exportPwOwn => 'Your own password';

  @override
  String get exportPwOwnHint => 'At least 14 characters';

  @override
  String get exportPwRepeat => 'Repeat password';

  @override
  String get exportPwTooShort =>
      'The password must have at least 14 characters.';

  @override
  String get exportPwTooLong => 'The password may have at most 512 characters.';

  @override
  String get exportPwMismatch => 'The passwords do not match.';

  @override
  String get exportEncrypting => 'Encrypting … This can take a few seconds.';

  @override
  String get exportDecrypting => 'Decrypting … This can take a few seconds.';

  @override
  String get exportTooLargeSave =>
      'The overview is too large to save (8 MiB at most).';

  @override
  String get exportOpenTitle => 'Saved overview';

  @override
  String get exportOpenPwTitle => 'File password';

  @override
  String get exportOpenPwHint =>
      'Enter the password that was set when the file was saved.';

  @override
  String get exportOpenChoose => 'Choose file';

  @override
  String get exportOpenedNote => 'Opened from a file, not the current state.';

  @override
  String get exportErrWrongPassword => 'Wrong password or damaged file.';

  @override
  String get exportErrNotExport =>
      'This is not a data overview saved by FamilyNexus.';

  @override
  String get exportErrVersion =>
      'The file was created by a newer version of the app.';

  @override
  String get exportErrDamaged => 'The file is damaged.';

  @override
  String get exportErrTooLarge => 'The file is too large.';

  @override
  String get exportOpenAction => 'Open';

  @override
  String reportGenerated(String time, String version) {
    return 'Created: $time · app version $version';
  }

  @override
  String get reportSectionKeys => 'Key store';

  @override
  String get reportKeyPresent => 'present (value not shown)';

  @override
  String get reportKeyMissing => 'not present';

  @override
  String get reportSectionAppDb => 'App database';

  @override
  String reportFileSize(String size) {
    return 'File size: $size';
  }

  @override
  String reportRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'no entries',
    );
    return '$_temp0';
  }

  @override
  String get reportSectionMatrixDb => 'Matrix database (cache)';

  @override
  String get reportMatrixSecrets =>
      'Also stored, but not shown for security reasons: the session’s access token, device keys and the keys of encrypted conversations.';

  @override
  String get reportMatrixUnavailable =>
      'Not available (not signed in or read error).';

  @override
  String get reportMemoryOnly =>
      'Not stored on the device, only kept in memory: family members’ online status.';

  @override
  String get reportOsReminders =>
      'Scheduled reminders are additionally held by the operating system.';

  @override
  String get reportSectionAccount => 'Account';

  @override
  String get reportHomeserver => 'Homeserver (resolved via .well-known)';

  @override
  String get reportDisplayName => 'Display name';

  @override
  String get reportAvatar => 'Profile picture';

  @override
  String get reportYes => 'yes';

  @override
  String get reportNo => 'no';

  @override
  String get reportNotSet => 'not set';

  @override
  String get reportSectionSecurity => 'Encryption';

  @override
  String get reportCrossSigning => 'Cross-signing keys';

  @override
  String get reportKeyBackup =>
      'Key backup (encrypted with your emergency key)';

  @override
  String get reportSetUp => 'set up';

  @override
  String get reportNotSetUp => 'not set up';

  @override
  String get reportSectionAccountData =>
      'Account data (types only, contents not shown)';

  @override
  String get reportSectionRooms => 'Rooms';

  @override
  String get reportNone => 'none';

  @override
  String get roomKindFamily => 'Family';

  @override
  String get roomKindPrivate => 'Private room (sync of private events)';

  @override
  String get roomKindDirect => 'Direct chat';

  @override
  String get roomKindBook => 'Cash book';

  @override
  String get roomKindOther => 'Other room';

  @override
  String get reportRoomEncrypted => 'End-to-end encrypted';

  @override
  String get reportRoomMembership => 'Own membership';

  @override
  String reportRoomMembers(int joined, int invited) {
    return 'Members: $joined joined, $invited invited';
  }

  @override
  String reportRoomEvents(int count) {
    return 'Events on this device: $count';
  }

  @override
  String reportRoomAttachments(int count) {
    return 'Attachments: $count';
  }

  @override
  String get reportFamilyMembers => 'Family members';

  @override
  String get reportOnlineNote =>
      'Contents of messages, events, lists and attachments are stored at the provider only end-to-end encrypted. The provider can read metadata: account, devices, room members (also in cash books; their entries and receipts are encrypted), room and profile names (plain text), the choice of avatar (one value out of twelve, room state in plain text), time and size of an avatar photo (the photo itself is encrypted), time and size of events and the types of account data. Event counts are based on this device’s sync; the provider may hold older events as well.';

  @override
  String get eventTypeMessage => 'Messages';

  @override
  String get eventTypeReaction => 'Reactions';

  @override
  String get eventTypeSharedEvent => 'Events (shared)';

  @override
  String get eventTypePrivateEvent => 'Events (private)';

  @override
  String get eventTypeRsvp => 'RSVPs';

  @override
  String get eventTypeShopping => 'Shopping list';

  @override
  String get eventTypeTaskList => 'Task lists';

  @override
  String get eventTypeTaskDone => 'Completed tasks';

  @override
  String get eventTypeEncrypted => 'Not decryptable';

  @override
  String reportFile(String path) {
    return 'File: $path';
  }

  @override
  String get reportMembershipJoined => 'joined';

  @override
  String get reportMembershipInvited => 'invited';

  @override
  String get reportMembershipRequested => 'join requested';

  @override
  String get reportMembershipLeft => 'left';

  @override
  String get reportMembershipBanned => 'banned';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteHint =>
      'Permanently delete your Matrix account at the provider';

  @override
  String get accountDeleteTitle => 'Delete account?';

  @override
  String accountDeleteBody(String userId, String server) {
    return 'Your account $userId will be permanently deleted at $server. The user ID cannot be used again. Messages you sent remain visible to the other family members, and so does the choice of your avatar (one value out of twelve), which stays in the family room. An avatar photo stays encrypted in the room history, with the members who already have it; remove it beforehand if you do not want that. Birthdays and memorial days you created remain for the family (shared family data, every member may change them). Leave you entered remains encrypted in the room history but is no longer shown in the calendar; moderators see it under Settings → Calendar → Holidays and leave so they can hide it. If you delete it beforehand, it is no longer shown anywhere in the app; earlier versions still remain encrypted in the room history. Entries and receipts you created in cash books remain encrypted in the book with the members, including earlier versions; delete them beforehand if you do not want that (earlier versions still remain in the history). Afterwards all data on this device is deleted.';
  }

  @override
  String get accountDeleteSoleModerator =>
      'You are the family’s only moderator. Make another member a moderator first, otherwise nobody can manage the family any more.';

  @override
  String get accountDeletePassword => 'Password to confirm';

  @override
  String get accountDeleteConfirm => 'Delete account permanently';

  @override
  String get accountDeleteBrowserIntro =>
      'You confirm the deletion on your provider’s account page.';

  @override
  String get accountDeleteBrowserWait =>
      'Confirm the deletion on the provider’s page, close it (in the app with “Done”, in the browser simply the window) and then come back here.';

  @override
  String get accountDeleteOpen => 'Open deletion page';

  @override
  String get accountDeleteOpenAgain => 'Open page again';

  @override
  String get accountDeleteCheck => 'Check deletion';

  @override
  String get accountDeleteStillActive =>
      'The account still exists. Finish the deletion on the provider’s page.';

  @override
  String get accountDeleteNoBrowser =>
      'The provider’s page could not be opened.';

  @override
  String get chatOpening => 'Opening direct chat …';

  @override
  String get chatOpenFailed =>
      'The direct chat could not be opened. Please try again.';

  @override
  String get chatBeforeJoin =>
      'Older messages from before you joined cannot be read.';

  @override
  String get errWrongPassword => 'The password is not correct.';

  @override
  String get syncSlow =>
      'This is taking longer than usual. Check your internet connection or try again.';

  @override
  String get eventTheme => 'Theme';

  @override
  String get eventThemeNone => 'No theme';

  @override
  String eventThemeSemantics(String name) {
    return 'Theme $name';
  }

  @override
  String get eventThemePrivateHint => 'Private: always blue';

  @override
  String get eventTypeEventTheme => 'Calendar themes';

  @override
  String get familyThemes => 'Calendar themes';

  @override
  String get familyThemesHint =>
      'Themes give shared events a color, e.g. purple for school.';

  @override
  String get themesEmpty => 'No themes yet. Create the first one.';

  @override
  String get themeAdd => 'Add theme';

  @override
  String get themeEdit => 'Edit theme';

  @override
  String get themeName => 'Name';

  @override
  String get themeColor => 'Color';

  @override
  String get themeDelete => 'Delete theme';

  @override
  String themeDeleteBody(String name) {
    return 'Delete “$name”? Shared events with this theme will show their previous color again.';
  }

  @override
  String get themeSaved => 'Theme saved.';

  @override
  String get themeDeleted => 'Theme deleted.';

  @override
  String themeLimit(int count) {
    return 'At most $count active themes are possible.';
  }

  @override
  String themeInvalid(int count) {
    return 'Please enter a name (at most $count characters).';
  }

  @override
  String get themeColorTeal => 'Teal';

  @override
  String get themeColorPink => 'Pink';

  @override
  String get themeColorViolet => 'Purple';

  @override
  String get themeColorAmber => 'Yellow';

  @override
  String get themeColorGreen => 'Green';

  @override
  String get themeColorOrange => 'Orange';

  @override
  String get themeColorRed => 'Red';

  @override
  String get themeColorSky => 'Sky blue';

  @override
  String get avatarTitle => 'Avatar';

  @override
  String get avatarChange => 'Change avatar';

  @override
  String get avatarInitials => 'Initials (no avatar)';

  @override
  String get avatarNeedsModerator =>
      'A moderator has to enable the avatar feature for this family first. This happens as soon as a moderator opens the app.';

  @override
  String get avatarLoading => 'Checking the avatar feature …';

  @override
  String get avatarSelected => 'Selected';

  @override
  String get avatarPreview => 'Preview';

  @override
  String get avatarPending => 'Being applied …';

  @override
  String get avatarSaved => 'Avatar saved';

  @override
  String get avatarVisibility =>
      'All family members see your avatar, including in the chat. The server sees which of the twelve symbols you chose: this choice is not end-to-end encrypted. It stays in the family room even if you are removed or your account is deleted.';

  @override
  String get avatarPreset01 => 'Paw';

  @override
  String get avatarPreset02 => 'Bunny';

  @override
  String get avatarPreset03 => 'Bird';

  @override
  String get avatarPreset04 => 'Flower';

  @override
  String get avatarPreset05 => 'Tree';

  @override
  String get avatarPreset06 => 'Sailboat';

  @override
  String get avatarPreset07 => 'Bicycle';

  @override
  String get avatarPreset08 => 'Pizza';

  @override
  String get avatarPreset09 => 'Ice cream';

  @override
  String get avatarPreset10 => 'Music';

  @override
  String get avatarPreset11 => 'Soccer ball';

  @override
  String get avatarPreset12 => 'Rocket';

  @override
  String get eventTypeAvatar => 'Avatar choice';

  @override
  String get embeddedTitleSignIn => 'Sign in with the provider';

  @override
  String get embeddedTitlePage => 'Provider’s page';

  @override
  String get embeddedCancel => 'Cancel';

  @override
  String get embeddedDone => 'Done';

  @override
  String get embeddedReload => 'Reload';

  @override
  String get embeddedContinueExternally => 'Continue in the browser';

  @override
  String get embeddedDismiss => 'Dismiss notice';

  @override
  String get embeddedProblem =>
      'The page reports a problem or cannot be loaded completely. You can reload it or continue in the browser.';

  @override
  String get embeddedLoopBlocked =>
      'The page kept loading itself again and again; the app stopped that. You can reload or continue in the browser.';

  @override
  String get embeddedOpenFailed =>
      'The page could not be opened in the browser.';

  @override
  String embeddedForeignHost(String host) {
    return 'This page belongs to a different provider: $host';
  }

  @override
  String get embeddedBlocked => 'This link was not opened.';

  @override
  String get embeddedSecure => 'Connection over https';

  @override
  String get embeddedLoading => 'Page is loading';

  @override
  String get anniversariesTitle => 'Birthdays';

  @override
  String get anniversariesTodayTitle => 'Birthdays and memorial days';

  @override
  String get anniversariesHint =>
      'Birthdays and anniversaries of death of people, including relatives without an account and people who have passed away. All family members can see and change the entries.';

  @override
  String get anniversariesEmpty => 'No entries yet. Add the first one.';

  @override
  String get anniversaryAdd => 'Add person';

  @override
  String get anniversaryEdit => 'Edit entry';

  @override
  String get anniversaryDelete => 'Delete entry';

  @override
  String anniversaryDeleteBody(String name) {
    return 'Delete “$name” for all family members?';
  }

  @override
  String get anniversarySaved => 'Entry saved.';

  @override
  String get anniversaryDeleted => 'Entry deleted.';

  @override
  String get anniversaryName => 'Name of the person';

  @override
  String get anniversaryBirth => 'Date of birth';

  @override
  String get anniversaryDeath => 'Date of death';

  @override
  String get anniversaryDay => 'Day';

  @override
  String get anniversaryMonth => 'Month';

  @override
  String get anniversaryYear => 'Year (optional)';

  @override
  String get anniversaryDatesHint =>
      'Both dates are optional, at least one is required. Without a year no age is shown.';

  @override
  String get anniversaryNameEmpty => 'Please enter a name.';

  @override
  String get anniversaryNeedDate => 'Please enter at least one date.';

  @override
  String get anniversaryDateInvalid =>
      'Please enter a valid date (day, month, optional year).';

  @override
  String get anniversaryDateFuture => 'The date must not be in the future.';

  @override
  String get anniversaryDeathBeforeBirth =>
      'The date of death must not be before the date of birth.';

  @override
  String anniversaryInvalid(int count) {
    return 'Please enter a name (at most $count characters) and valid dates.';
  }

  @override
  String anniversaryLimit(int count) {
    return 'At most $count people are possible.';
  }

  @override
  String anniversaryBirthdayOf(String name) {
    return 'Birthday of $name';
  }

  @override
  String anniversaryDeathdayOf(String name) {
    return 'Anniversary of death of $name';
  }

  @override
  String get anniversaryBirthdayLabel => 'Birthday';

  @override
  String get anniversaryDeathdayLabel => 'Anniversary of death';

  @override
  String anniversaryWillBe(int n) {
    return 'turns $n';
  }

  @override
  String anniversaryCurrentAge(int k) {
    String _temp0 = intl.Intl.pluralLogic(
      k,
      locale: localeName,
      other: 'currently $k years old',
      one: 'currently 1 year old',
    );
    return '$_temp0';
  }

  @override
  String anniversaryIsAge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String anniversaryWouldBe(int n) {
    return 'would be $n';
  }

  @override
  String anniversaryNthDeathDay(int n) {
    return 'Death anniversary no. $n';
  }

  @override
  String anniversaryYearsAgo(int k) {
    String _temp0 = intl.Intl.pluralLogic(
      k,
      locale: localeName,
      other: '$k years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get anniversaryToday => 'today';

  @override
  String get anniversaryTomorrow => 'tomorrow';

  @override
  String anniversaryInDays(int d) {
    String _temp0 = intl.Intl.pluralLogic(
      d,
      locale: localeName,
      other: 'in $d days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String calendarAnniversariesOnDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count birthdays or memorial days',
      one: '1 birthday or memorial day',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnniversaryLead => 'Show birthdays';

  @override
  String anniversaryLeadOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ahead',
      one: '1 day ahead',
      zero: 'Only on the day itself',
    );
    return '$_temp0';
  }

  @override
  String get eventTypeBookMeta => 'Cash book: master data';

  @override
  String get eventTypeCashEntry => 'Cash book: entries';

  @override
  String get eventTypeAnniversary => 'Birthdays and memorial days';

  @override
  String get serverStepTitle => 'Choose a provider';

  @override
  String get serverStepIntro =>
      'Your account is kept by a provider. Choose the recommended one or enter the address of another, for example your own server.';

  @override
  String get serverStandardBody => 'Public service, set up in a few minutes.';

  @override
  String get serverOtherTitle => 'Another provider or your own server';

  @override
  String get serverOtherBody =>
      'You have an account with another provider or run your own server.';

  @override
  String get errServerUnsupportedStep =>
      'FamilyNexus does not support this provider. Please enter the address of another one.';

  @override
  String get avatarPhotoSection => 'Your photo';

  @override
  String get avatarPhotoChoose => 'Choose photo';

  @override
  String get avatarPhotoChange => 'Change photo';

  @override
  String get avatarPhotoRemove => 'Remove photo';

  @override
  String get avatarPhotoRemoveConfirm =>
      'Your photo disappears for all family members. Your chosen avatar or your initial appears again.';

  @override
  String get avatarPhotoNoticeTitle => 'Photo as avatar';

  @override
  String get avatarPhotoNoticeBody =>
      'All family members see this photo, also in the chat. It is end-to-end encrypted: the server only sees ciphertext plus size and time, not the picture. Moderators can take a photo out of the display. For children, parents or guardians should consent.';

  @override
  String get avatarPhotoNoticeConfirm => 'Understood, continue';

  @override
  String get avatarPhotoCropTitle => 'Choose the crop';

  @override
  String get avatarPhotoCropHint =>
      'Move and zoom the picture until the crop fits. The photo is saved square and small; location data and camera data are not kept.';

  @override
  String get avatarPhotoPreparing => 'Preparing the picture …';

  @override
  String get avatarPhotoSaved => 'Photo saved';

  @override
  String get avatarPhotoRemoved => 'Photo removed';

  @override
  String get avatarPhotoPending =>
      'The photo is sent to the family as soon as there is a connection.';

  @override
  String get avatarPhotoErrFormat =>
      'This format is not supported. Please choose JPEG, PNG or WebP.';

  @override
  String get avatarPhotoErrTooLarge =>
      'The file is too large (at most 15 MiB).';

  @override
  String get avatarPhotoErrPixels =>
      'The picture has too many pixels. Please choose a smaller picture.';

  @override
  String get avatarPhotoErrDecode => 'The picture cannot be read.';

  @override
  String get avatarPhotoErrShrink =>
      'The picture cannot be saved small enough. Please choose another one.';

  @override
  String get avatarPhotoErrClock =>
      'This device’s clock is wrong. Please check date and time.';

  @override
  String get avatarPhotoWasReset =>
      'A moderator reset your photo. You can choose a new photo.';

  @override
  String get familyResetPhoto => 'Reset photo';

  @override
  String familyResetPhotoTitle(String name) {
    return 'Reset the photo of $name?';
  }

  @override
  String familyResetPhotoBody(String name) {
    return 'The photo is hidden for everyone. $name can then choose a new photo.';
  }

  @override
  String get familyResetPhotoDone => 'Photo reset';

  @override
  String get accountDeleteRemovePhoto => 'Remove photo first';

  @override
  String get eventTypeAvatarPhoto => 'Avatar photos';

  @override
  String get eventTypeContactRecord => 'Contacts (records)';

  @override
  String get eventTypeMemberPolicy => 'Contact blocks by moderators';

  @override
  String get cashTitle => 'Cash book';

  @override
  String get cashTodayTitle => 'Cash book';

  @override
  String get cashOpen => 'Open';

  @override
  String cashTodayBook(String title, String amount) {
    return '$title: $amount this month';
  }

  @override
  String get cashTodayNone => 'No cash book yet.';

  @override
  String get cashSettingsSubtitle =>
      'Shared expenses with other moderators, end-to-end encrypted';

  @override
  String get cashBooksEmpty =>
      'No cash book yet. Create one or wait for an invitation.';

  @override
  String get cashNewBook => 'New cash book';

  @override
  String get cashNewBookTitleHint => 'Name of the book';

  @override
  String get cashNewBookCurrency => 'Currency';

  @override
  String get cashCreate => 'Create';

  @override
  String get cashBookMine => 'By you';

  @override
  String cashBookBy(String name) {
    return 'By $name';
  }

  @override
  String get cashBookPlaceholder => 'The name of this book is not known yet.';

  @override
  String get cashIncomplete => 'History incomplete – totals are provisional';

  @override
  String get cashBlocked =>
      'Someone in this book is not authorized. Nothing is sent until the creator has cleaned this up. Your entries stay saved.';

  @override
  String cashPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries not sent yet',
      one: '1 entry not sent yet',
    );
    return '$_temp0';
  }

  @override
  String get cashInvitationsTitle => 'Invitations';

  @override
  String cashInvitationText(String name) {
    return 'Invitation to a cash book from $name';
  }

  @override
  String get cashAccept => 'Accept';

  @override
  String get cashDecline => 'Decline';

  @override
  String get cashAcceptConfirmTitle => 'Accept the invitation?';

  @override
  String get cashAcceptConfirmBody =>
      'All members of the book see all entries and receipts. Do you want to join?';

  @override
  String cashMonthTotal(String amount) {
    return 'Total: $amount';
  }

  @override
  String get cashMonthPrev => 'Previous month';

  @override
  String get cashMonthNext => 'Next month';

  @override
  String get cashNoEntries => 'No entries this month.';

  @override
  String get cashAddEntry => 'Add entry';

  @override
  String get cashEditEntry => 'Edit entry';

  @override
  String get cashEntryDate => 'Date';

  @override
  String get cashEntryStore => 'Store';

  @override
  String get cashEntryAmount => 'Amount';

  @override
  String get cashEntryNote => 'Note (optional)';

  @override
  String get cashEntryAmountInvalid =>
      'Please enter an amount greater than 0 and at most 999,999.99.';

  @override
  String get cashEntryStoreRequired => 'Please enter a store.';

  @override
  String get cashEntrySave => 'Save';

  @override
  String get cashEntryDelete => 'Delete';

  @override
  String get cashEntryDeleteConfirm =>
      'The entry is removed for the members as soon as their device receives it. The receipt file is deleted where possible.';

  @override
  String get cashDiscardTitle => 'Discard changes?';

  @override
  String get cashDiscard => 'Discard';

  @override
  String get cashKeepEditing => 'Keep editing';

  @override
  String cashEntryBy(String name) {
    return 'by $name';
  }

  @override
  String get cashEntryByMe => 'by you';

  @override
  String cashEntrySemantics(String store, String amount, String date) {
    return '$store, $amount, $date';
  }

  @override
  String get cashReceipt => 'Receipt';

  @override
  String get cashReceiptAdd => 'Add photo';

  @override
  String get cashReceiptReplace => 'Replace photo';

  @override
  String get cashReceiptRemove => 'Remove photo';

  @override
  String get cashReceiptPrivacyTitle => 'Photo of the receipt';

  @override
  String get cashReceiptPrivacyBody =>
      'Receipts can show card or personal data. The photo is reduced in size, saved without location data, and visible to all members of the book.';

  @override
  String get cashReceiptContinue => 'Choose photo';

  @override
  String get cashReceiptMissing => 'Receipt not available';

  @override
  String get cashReceiptInvalid => 'Receipt could not be verified';

  @override
  String get cashReceiptUnavailable => 'Receipt cannot be retrieved right now';

  @override
  String get cashRetry => 'Try again';

  @override
  String get cashReceiptPreparing => 'Preparing photo …';

  @override
  String get cashReceiptSemantics => 'Photo of the receipt';

  @override
  String get cashReceiptAttached => 'Receipt attached';

  @override
  String get cashPhotoErrFormat =>
      'This format is not supported. Please choose JPEG, PNG or WebP.';

  @override
  String get cashPhotoErrTooLarge => 'The file is too large (15 MiB at most).';

  @override
  String get cashPhotoErrPixels =>
      'The image has too many pixels. Please choose a smaller image.';

  @override
  String get cashPhotoErrDecode => 'The image cannot be read.';

  @override
  String get cashPhotoErrShrink =>
      'The photo cannot be saved small enough (1 MiB at most). Please choose another one.';

  @override
  String get cashErrInvalid => 'Please check your input.';

  @override
  String get cashErrLimit =>
      'The limit for entries in this book has been reached.';

  @override
  String get cashMembersTitle => 'Members';

  @override
  String get cashMemberJoined => 'Joined';

  @override
  String get cashMemberInvited => 'Invited';

  @override
  String get cashMemberCreator => 'Creator';

  @override
  String get cashInvite => 'Invite member';

  @override
  String get cashInviteNone => 'No other moderators to invite.';

  @override
  String cashInviteConfirmTitle(String name) {
    return 'Invite $name?';
  }

  @override
  String get cashInviteConfirmBody =>
      'All members of the book see all entries and receipts. Newly invited members also see the earlier history. Anyone who is removed keeps what they have already received.';

  @override
  String get cashInviteAction => 'Invite';

  @override
  String get cashRemove => 'Remove';

  @override
  String cashRemoveConfirm(String name) {
    return 'Remove $name from the book?';
  }

  @override
  String get cashLeave => 'Leave book';

  @override
  String get cashLeaveConfirm =>
      'Do you want to leave this book? Entries that were not sent are lost. You can only rejoin with a new invitation.';

  @override
  String get cashCreatorCannotLeave =>
      'As the creator you cannot leave the book. You can remove members, though.';

  @override
  String get cashBookGone => 'The cash book is no longer available.';

  @override
  String get cashLoading => 'Loading …';

  @override
  String contactsGroupRequestTitle(String name) {
    return 'Group: $name';
  }

  @override
  String contactsGroupRequestFrom(String name) {
    return 'Invited by $name';
  }

  @override
  String get contactsGroupInviterFamily => 'Family';

  @override
  String get contactsGroupInviterFamilyHint =>
      'A family member is inviting you to a group outside the family. The group is not part of your family.';

  @override
  String get contactsGroupInviterKnown => 'Your contact';

  @override
  String get contactsGroupInviterPending =>
      'This contact is not confirmed yet.';

  @override
  String get contactsGroupInviterUnknown =>
      'You have no contact with this person yet.';

  @override
  String get contactsGroupAcceptTitle => 'Join the group?';

  @override
  String contactsGroupAcceptBody(String name, String id) {
    return 'You are joining the group $name, invited by $id. All members (up to 50) can see your display name and your user ID. Messages in the group are end-to-end encrypted. You cannot read messages from before you were invited, but you can read later ones.';
  }

  @override
  String get contactsGroupsTitle => 'Groups';

  @override
  String get contactsGroupsEmpty => 'You are not in any group.';

  @override
  String get contactsGroupNew => 'New group';

  @override
  String get contactsGroupName => 'Group name';

  @override
  String get contactsGroupNameHint => 'The name is visible to the servers.';

  @override
  String contactsGroupNameCounter(int count) {
    return '$count of 60 characters';
  }

  @override
  String get contactsGroupPick => 'Whom do you want to invite?';

  @override
  String get contactsGroupPickNone =>
      'There is nobody to invite yet: only confirmed contacts and family members are possible. You can still create the group.';

  @override
  String get contactsGroupPickLimit => 'You cannot invite more than 49 people.';

  @override
  String get contactsGroupLimitReached =>
      'You have reached the limit of 50 groups.';

  @override
  String get contactsGroupCreate => 'Create group';

  @override
  String get contactsGroupCreated => 'Group created.';

  @override
  String contactsGroupInvitePartial(int ok, int total) {
    return '$ok of $total invited';
  }

  @override
  String contactsGroupInviteFailedFor(String name, String error) {
    return '$name: $error';
  }

  @override
  String get contactsGroupPrivacy =>
      'Every member can see the display name and user ID of all other members, including family members and people outside the family.';

  @override
  String contactsGroupInviteWarnFamily(String name) {
    return '$name is part of your family; the other members will see their name and user ID.';
  }

  @override
  String contactsGroupUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread',
      one: '1 unread',
    );
    return '$_temp0';
  }

  @override
  String get contactsGroupInfoTitle => 'Group info';

  @override
  String get contactsGroupMembers => 'Members';

  @override
  String get contactsGroupMembersIncomplete => 'List may be incomplete';

  @override
  String get contactsGroupJoined => 'Joined';

  @override
  String get contactsGroupInvited => 'Invited';

  @override
  String get contactsGroupAdmin => 'Admin';

  @override
  String get contactsGroupMe => 'Me';

  @override
  String get contactsGroupFamily => 'Family';

  @override
  String get contactsGroupInvite => 'Invite person';

  @override
  String get contactsGroupInviteConfirm => 'Invite';

  @override
  String get contactsGroupRemove => 'Remove';

  @override
  String get contactsGroupRemoveTitle => 'Remove member?';

  @override
  String contactsGroupRemoveBody(String name) {
    return '$name will no longer be able to read new messages of the group. Older messages stay readable for them. The person is not blocked.';
  }

  @override
  String get contactsGroupRemoved => 'Member removed.';

  @override
  String get contactsGroupMakeAdmin => 'Make admin';

  @override
  String get contactsGroupRevokeAdmin => 'Remove admin role';

  @override
  String get contactsGroupAdminTitle => 'Change admin role?';

  @override
  String contactsGroupAdminBody(String name) {
    return 'Admins can invite and remove members. Change the role of $name?';
  }

  @override
  String get contactsGroupLeave => 'Leave group';

  @override
  String get contactsGroupLeaveTitle => 'Leave the group?';

  @override
  String get contactsGroupLeaveBody =>
      'You will no longer read new messages of this group. You can only return with a new invitation.';

  @override
  String get contactsGroupLeaveLastAdmin =>
      'You are the last admin. Afterwards the group has no admin, and nobody can invite or remove members.';

  @override
  String get contactsGroupMemberUnreachable =>
      'Unreachable: cannot read new messages';

  @override
  String contactsGroupMemberIdentityChanged(String name) {
    return 'The security key of $name has changed.';
  }

  @override
  String get contactsGroupGone => 'Group no longer available';

  @override
  String get contactsGroupAcceptChangeFamilyNote =>
      'If another of your devices also shows this change, confirm it there as well.';

  @override
  String get contactsGroupLoadFailed => 'The members could not be loaded.';

  @override
  String get chatGroupInfo => 'Group info';

  @override
  String chatGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get chatGroupLockTooBig =>
      'Sending is blocked: the group has more than 50 members.';

  @override
  String get chatGroupLockSizeUnknown =>
      'Sending is blocked: the size of the group is not known yet.';

  @override
  String get chatGroupLockUnencrypted =>
      'Sending is blocked: the group is not encrypted.';

  @override
  String get chatGroupLockRule =>
      'Sending is blocked: the join rule of the group was changed.';

  @override
  String get chatGroupLockHistory =>
      'Sending is blocked: new members can see older messages of the group.';

  @override
  String get chatGroupLockNoMembers =>
      'Sending is blocked: nobody is in the group yet. Invite someone first.';

  @override
  String get chatGroupLockBusy =>
      'Sending is blocked: the group is being updated.';

  @override
  String groupBlockHint(String name) {
    return 'You stay in the group. Messages from $name are hidden for you; the person is not told.';
  }

  @override
  String get groupBlockLocalHint =>
      'The block applies across the whole app and is lifted under Settings → Blocked members.';

  @override
  String groupBlockFamilyHint(String name) {
    return '$name is part of your family. The block applies across the whole app, including the family chat, and is lifted under Settings → Blocked members.';
  }

  @override
  String get contactsGroupOpenChat => 'Open chat';

  @override
  String chatThreadGroup(String title) {
    return 'Group outside the family: $title';
  }

  @override
  String chatGroupBanner(String name) {
    return 'Group outside the family: $name. Events, lists and online status are not shared here.';
  }

  @override
  String chatGroupUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members cannot read new messages',
      one: '1 member cannot read new messages',
    );
    return '$_temp0';
  }

  @override
  String chatGroupIdentityChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The security keys of $count members have changed',
      one: 'The security key of 1 member has changed',
    );
    return '$_temp0';
  }
}

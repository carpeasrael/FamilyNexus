import 'package:flutter/widgets.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' show Database;

import '../core/app_log.dart';
import '../data/crypto/export_cipher.dart';
import '../data/db/app_database.dart';
import '../data/db/key_value_store.dart';
import '../data/db/sql_anniversary_store.dart';
import '../data/db/sql_avatar_photo_store.dart';
import '../data/db/sql_cash_book_store.dart';
import '../data/db/sql_contact_store.dart';
import '../data/db/sql_event_store.dart';
import '../data/db/sql_event_theme_store.dart';
import '../data/db/sql_member_policy_store.dart';
import '../data/db/sql_shopping_store.dart';
import '../data/db/sql_task_store.dart';
import '../data/db/sql_time_off_store.dart';
import '../data/matrix/matrix_gateway.dart';
import '../data/platform/browser_launcher.dart';
import '../data/platform/element_launcher.dart';
import '../data/platform/file_access.dart';
import '../data/platform/key_store.dart';
import '../data/platform/link_source.dart';
import '../data/platform/mail_launcher.dart';
import '../data/platform/oauth_redirect.dart';
import '../data/platform/reminder_scheduler.dart';
import '../data/platform/screen_protection.dart';
import '../data/platform/store_launcher.dart';
import '../data/sync/activity_notifier.dart';
import '../data/sync/presence_sync.dart';
import '../domain/app_settings.dart';
import '../domain/data_inventory.dart';
import '../domain/invite_link.dart';
import '../domain/server.dart';
import '../features/calendar/calendar_controller.dart';
import '../features/lock/app_lock_controller.dart';
import '../features/reminders/reminder_coordinator.dart';
import '../features/settings/settings_controller.dart';
import '../features/shopping/shopping_controller.dart';
import '../features/tasks/tasks_controller.dart';

import 'contact_factory.dart';

export 'app_scope.dart';

/// Erzeugt den Kalender für den angemeldeten Nutzer (inkl. lokaler Ablage) und dessen Familie [familyRoom].
typedef CalendarBuilder = Future<CalendarController> Function(String userId, String? familyRoom);

/// Erzeugt den Einkaufszettel für den angemeldeten Nutzer (inkl. lokaler Ablage) und dessen Familie [familyRoom].
typedef ShoppingBuilder = Future<ShoppingController> Function(String userId, String? familyRoom);

/// Erzeugt die Aufgabenlisten für den angemeldeten Nutzer (inkl. lokaler Ablage) und dessen Familie [familyRoom].
typedef TasksBuilder = Future<TasksController> Function(String userId, String? familyRoom);

/// Erzeugt die Kontakt-Dienste für den angemeldeten Nutzer (#119, K3c-2); `null`, wenn keine entstehen (gesperrte Freigabe).
typedef ContactsBuilder = ContactServices? Function(String userId);

/// Gemeinsame Dienste der App; wird über [AppScope] bereitgestellt.
class AppServices {
  AppServices({
    required this.settings,
    required this.screenProtection,
    required this.gateway,
    required this.files,
    required this.links,
    required this.lock,
    this.database,
    this.keepAccountData = false,
    this.keyStore,
    this.dataInventory,
    this.calendarBuilder,
    this.shoppingBuilder,
    this.tasksBuilder,
    this.contactsBuilder,
    this.familyDataClaim,
    this.scheduler,
    this.activityPlatform,
    this.badge,
    this.mail = const SystemMailLauncher(),
    this.store = const SystemStoreLauncher(),
    this.browser = const SystemBrowserLauncher(),
    this.element = const SystemElementLauncher(),
    this.exportCipher = const ExportCipher(),
    this.oauthRedirect,
    this.defaultProvider,
    GlobalKey<NavigatorState>? navigatorKey,
  }) : navigatorKey = navigatorKey ?? GlobalKey<NavigatorState>();

  final SettingsController settings;
  final ScreenProtection screenProtection;
  final MatrixGateway gateway;
  final FileAccess files;
  final LinkSource links;
  final AppLockController lock;

  /// Öffnet das Mailprogramm für Einladungslinks (E-49).
  final MailLauncher mail;

  /// Verschlüsselt und öffnet gespeicherte Datenübersichten (#563, E-120); nur Tests setzen einen geringeren Aufwand.
  final ExportCipher exportCipher;

  /// Öffnet den Store-Eintrag zum Bewerten (#350).
  final StoreLauncher store;

  /// Öffnet Seiten des Anbieters (Anmeldung, Bedingungen, Captcha, Kontoseiten; E-55, E-91).
  final BrowserLauncher browser;

  /// Startet Element, wenn der Server die Kontoanlage in der App nicht zulässt.
  final ElementLauncher element;

  /// Standard-Anbieter der Einrichtung; `null` = `matrix.org` (nur Tests setzen ihn).
  final ServerUrl? defaultProvider;

  /// Rücksprung der Anmeldung auf der Anbieterseite (OAuth, E-91); `null` = auf dieser Plattform nicht
  /// verfügbar (Browser-App).
  final OAuthRedirect? oauthRedirect;

  /// Schlüssel des App-Navigators (`MaterialApp.navigatorKey`), je Instanz und nie statisch: Die eingebettete
  /// Anbieterseite (#441, E-102) wird darauf geschoben. Neue Dienste (nach „Konto löschen“) bringen einen neuen
  /// Schlüssel mit einem neuen Navigator mit; der alte hat dann keinen `currentState` mehr.
  final GlobalKey<NavigatorState> navigatorKey;

  /// Wird vom Start-Widget gesetzt: löscht alle lokalen Daten und startet neu.
  Future<void> Function()? onFullReset;

  /// Läuft eine Kontolöschung (#12)? Endet die Sitzung währenddessen, löscht die App alle lokalen Daten.
  bool accountDeletionPending = false;

  /// Vollständige lokale Löschung läuft (#272): keine Einrichtung zeigen, keinen Anbieter prüfen.
  final ValueNotifier<bool> resetting = ValueNotifier<bool>(false);

  /// Gesprächskennung, die der Chat öffnen soll (z. B. „Nachricht schreiben“ in der Familie).
  /// Die Oberfläche wechselt zum Chat und setzt den Wert wieder auf `null`.
  final ValueNotifier<String?> chatRequest = ValueNotifier<String?>(null);

  /// Zuletzt geöffneter (geprüfter) Einladungslink, noch nicht bestätigt.
  final ValueNotifier<InviteLink?> pendingInvite = ValueNotifier<InviteLink?>(null);

  /// `null` in Widget-Tests ohne Datenbank.
  final AppDatabase? database;
  final KeyStore? keyStore;

  /// Speicherorte und lokaler Datenbestand für das Datenprotokoll; `null` in Widget-Tests ohne Datenbank.
  final LocalDataInventory? dataInventory;
  final CalendarBuilder? calendarBuilder;
  final ShoppingBuilder? shoppingBuilder;
  final TasksBuilder? tasksBuilder;

  /// Baut die Kontakt-Dienste (#119, K3c-2); `null` in Widget-Tests ohne Kontakte.
  final ContactsBuilder? contactsBuilder;

  /// Beansprucht die lokalen Familiendaten für `<Nutzer>|<Raum>`, vor dem Aufbau der Dienste (#140);
  /// siehe [claimFamilyData]. `null` in Widget-Tests ohne Datenbank.
  final Future<void> Function(String owner)? familyDataClaim;
  final ReminderScheduler? scheduler;

  /// Meldungen zu Chat und Einkauf (#254, E-88); `null` im Browser und in Widget-Tests.
  final ActivityPlatform? activityPlatform;

  /// Zahl am App-Symbol (#254); `null` im Browser und in Widget-Tests.
  final AppBadge? badge;

  /// Gesprächskennung, die der Chat gerade zeigt (Chat-Tab aktiv), sonst `null`. Setzt nur der Chat.
  String? visibleChatThread;

  /// Ist das Gespräch für die Person sichtbar? Dieselbe Bedingung, unter der der Chat es gelesen markiert:
  /// Vordergrund (`resumed` oder `inactive`), nicht gesperrt, Chat-Tab mit diesem Gespräch (#254).
  bool chatThreadVisible(String threadId) {
    final state = WidgetsBinding.instance.lifecycleState;
    final foreground = state == null || state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
    return foreground && !lock.locked && visibleChatThread == threadId;
  }

  CalendarController? calendar;

  /// Kontakt-Dienste des Kontos (#119, K3c-2): offen von [openContacts] bis [closeContacts], also über Familienwechsel
  /// hinweg (nicht an den Kalender gebunden). `null` ohne Freigabe (`ContactFlags.enabled`) oder ohne Sitzung.
  ContactServices? contacts;
  String? _contactsUser;

  /// Zählt jedes Öffnen und Schließen der Kontakt-Dienste, damit `AppRoot` neu aufbaut (#119, K3c-3).
  final ValueNotifier<int> contactsRevision = ValueNotifier<int>(0);

  /// Meldet die Änderung erst nach dem aktuellen Aufbau (die Dienste öffnen und schließen auch aus `initState` heraus).
  void _bumpContacts() => Future<void>.microtask(() => contactsRevision.value++);

  /// Wartet auf die Warteschlange der geschlossenen Kontakt-Dienste, bevor etwas die Ablage der Kontakte löscht.
  Future<void> _contactsClosing = Future<void>.value();
  ShoppingController? shopping;
  TasksController? tasks;
  PresenceSync? presence;

  /// Letzter Stand von `shareReadReceipts`, damit nur dessen Änderung die Lesestände neu abbildet (#526, E-106).
  bool? _shareReadReceiptsSeen;

  void _onSettingsChangedForReceipts() {
    final now = settings.settings.shareReadReceipts;
    if (_shareReadReceiptsSeen == now) return;
    _shareReadReceiptsSeen = now;
    gateway.refreshReadStates();
  }

  ReminderCoordinator? reminders;
  ActivityNotifier? activity;
  String? _calendarUser;

  /// Familie, für die die Dienste offen sind oder gerade öffnen.
  String? _calendarRoom;

  /// Weicht dieser Raum von der aktuellen Familie ab, baut `AppRoot` die Dienste neu auf (#140).
  String? get openFamilyRoom => _calendarRoom;

  /// Wartet auf die Warteschlangen der geschlossenen Dienste: Danach schreibt keiner von ihnen mehr in die Ablage.
  Future<void> _closing = Future<void>.value();

  /// Kette der Ansprüche ([familyDataClaim]) und der Löschläufe ([wipeAccountData], #671): Der nächste wartet auf den
  /// vorigen, ein Fehler bleibt beim Aufrufer. Ein Löschlauf ist so vollständig fertig, bevor der nächste Anspruch liest,
  /// und läuft nie neben einem Anspruch.
  Future<void> _claimRun = Future<void>.value();

  /// Öffnet die Familiendienste des angemeldeten Nutzers (idempotent je Nutzer und Familie): Kalender samt
  /// Erinnerungen, Einkaufszettel und Online-Status.
  ///
  /// Der Raum wird vor dem ersten `await` gemerkt, Bindung und Ablage passen so zusammen, auch wenn die Familie
  /// währenddessen wechselt (#140): Die Sync-Klassen sperren dann, `AppRoot` baut neu auf. Nur Anspruch und Abschluss
  /// sind serialisiert: Ein hängender `build` hält keinen neuen Lauf auf (#153), denn Builder schreiben nicht in die
  /// Ablage, und ein veralteter Lauf gibt nach jedem `await` auf.
  Future<void> openCalendar() async {
    final uid = gateway.userId;
    final build = calendarBuilder;
    if (uid == null || build == null) return;
    final room = gateway.family?.roomId;
    if (calendar != null && _calendarUser == uid && _calendarRoom == room) return;
    closeCalendar();
    if (_contactsUser != uid) closeContacts(); // anderes Konto: nie mit fremden Kontakt-Diensten weiterlaufen
    final attempt = _openAttempt;
    _calendarRoom = room;
    try {
      await Future.wait<void>(<Future<void>>[_closing, _contactsClosing]);
      if (attempt != _openAttempt) return;
      final claim = familyDataClaim;
      if (claim != null) {
        await _claim(claim, '$uid|${room ?? ''}');
        if (attempt != _openAttempt) return;
      }
      final c = await build(uid, room);
      if (attempt != _openAttempt) {
        c.dispose();
        return;
      }
      calendar = c;
      _calendarUser = uid;
      c.start(familyRoom: room);
      openContacts(uid);
      final ap = activityPlatform;
      final a = ap == null
          ? null
          : (activity = ActivityNotifier(
              gateway: gateway,
              platform: ap,
              badge: badge,
              settings: () => settings.settings,
              isThreadVisible: chatThreadVisible,
            )..start());
      final sb = shoppingBuilder;
      if (sb != null) {
        final s = await sb(uid, room);
        if (attempt != _openAttempt) {
          s.dispose();
          return;
        }
        if (a != null) {
          s.sync
            ..onIncomingNew = a.shoppingArrived
            ..blocked = () => settings.settings.blockedUsers.toSet();
        }
        (shopping = s).start(familyRoom: room);
      }
      final tb = tasksBuilder;
      if (tb != null) {
        final t = await tb(uid, room);
        if (attempt != _openAttempt) {
          t.dispose();
          return;
        }
        (tasks = t).start(familyRoom: room);
      }
      final p = PresenceSync(gateway: gateway, enabled: () => settings.settings.shareOnlineStatus);
      presence = p;
      settings.addListener(p.update);
      _shareReadReceiptsSeen = settings.settings.shareReadReceipts;
      settings.addListener(_onSettingsChangedForReceipts);
      p.start(foreground: WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused);
      final s = scheduler;
      final appDb = database?.db;
      if (s != null) {
        reminders = ReminderCoordinator(
          calendar: c,
          scheduler: s,
          settings: settings,
          store: appDb == null ? null : SqlKeyValueStore(appDb),
          clock: () => c.now,
        )..start();
      }
    } catch (e) {
      AppLog.e('app', 'Familiendienste konnten nicht geöffnet werden', e);
      // Kein Teilzustand: Fehler heißt „nicht geöffnet“, ein Neuversuch baut alles neu auf (#153). Ein
      // veralteter Aufruf baut einen neueren, erfolgreichen nicht ab.
      if (attempt == _openAttempt) closeCalendar();
      rethrow;
    }
  }

  /// Reiht den Anspruch [claim] auf die lokalen Daten für [owner] in die Kette ein ([_claimRun]).
  ///
  /// [unless] wird erst in der Kette geprüft, unmittelbar vor dem Schreiben des Besitzers: Wartet der Anspruch hinter einem
  /// anderen (etwa dem der Familiendienste), kann sich die Lage bis dahin geändert haben. `true` ⇒ kein Anspruch; das
  /// Ergebnis ist `true`, wenn der Anspruch ausgeführt wurde.
  Future<bool> _claim(Future<void> Function(String owner) claim, String owner, {bool Function()? unless}) {
    final run = _claimRun.then((_) async {
      if (unless != null && unless()) return false;
      await claim(owner);
      return true;
    });
    _claimRun = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  /// Kennung der laufenden Eröffnung der Kontakt-Dienste ohne Familie (#119, K3c-3); `null` = keine.
  Future<void>? _contactsAccountOpening;

  /// Öffnet die Kontakt-Dienste des angemeldeten Kontos **ohne Familie** (#119, K3c-3): Ohne Freigabe baut die Fabrik nichts,
  /// dann bleibt alles unberührt (kein Anspruch, keine Ablage). Sonst zuerst der Anspruch auf die lokalen Daten für das
  /// Konto ohne Familie (Besitzerschlüssel `'$uid|'`, K3c-2), dann der Start. Idempotent; mit Familie öffnet
  /// [openCalendar] die Dienste.
  Future<void> openContactsAccount() {
    final uid = gateway.userId;
    final build = contactsBuilder;
    if (uid == null || build == null) return Future<void>.value();
    if (contacts != null && _contactsUser == uid) return Future<void>.value();
    return _contactsAccountOpening ??= _openContactsAccount(uid, build).whenComplete(() => _contactsAccountOpening = null);
  }

  Future<void> _openContactsAccount(String uid, ContactsBuilder build) async {
    final built = build(uid);
    if (built == null) return; // keine Freigabe: nichts anfassen
    await Future.wait<void>(<Future<void>>[_closing, _contactsClosing]);
    final claim = familyDataClaim;
    // Die Familie gewinnt: Der Anspruch für ein Konto ohne Familie (`'$uid|'`) liefe sonst über die Familiendaten einer
    // inzwischen laufenden HomeShell (Rennen mit `openCalendar`), darum erst in der Kette geprüft.
    if (gateway.family != null) return;
    if (claim != null && !await _claim(claim, '$uid|', unless: () => gateway.family != null || gateway.userId != uid)) return;
    if (gateway.family != null) return;
    // Währenddessen anderes Konto, Abmelden oder die Familiendienste haben die Dienste geöffnet: nicht doppelt öffnen. Die
    // ungestartet verworfenen Dienste halten nichts (kein `dispose`: es setzte die Richtlinie der offenen Dienste zurück).
    if (gateway.userId != uid || gateway.session != SessionState.ready || (contacts != null && _contactsUser == uid)) return;
    closeContacts();
    contacts = built;
    _contactsUser = uid;
    built.start();
    _bumpContacts();
  }

  /// Der ausdrückliche Weg „Ohne Familie fortfahren (nur Kontakte)“ (#119, K3c-3, Entscheidung des Nutzers): braucht
  /// geöffnete Kontakt-Dienste (Freigabe), beansprucht die lokalen Daten für das Konto ohne Familie (Daten einer früheren
  /// Familie werden entfernt) und merkt die Wahl lokal. `false`, wenn nichts gemerkt wurde.
  Future<bool> enterContactsOnly() async {
    final uid = gateway.userId;
    if (uid == null || contacts == null || _contactsUser != uid || gateway.family != null) return false;
    final claim = familyDataClaim;
    if (claim != null && !await _claim(claim, '$uid|', unless: () => gateway.family != null || gateway.userId != uid)) return false;
    if (gateway.family != null || gateway.userId != uid) return false; // die Familie gewinnt, auch während des Anspruchs
    return settings.update((c) => c.copyWith(onboardingDone: true, contactsOnly: true));
  }

  /// Nimmt die Wahl „nur Kontakte“ zurück (Karte „Familie gründen oder beitreten“): `AppRoot` zeigt dann die Einrichtung.
  Future<bool> leaveContactsOnly() => settings.update((c) => c.copyWith(contactsOnly: false));

  /// Öffnet die Kontakt-Dienste des Kontos [uid] (idempotent je Konto). Sie hängen nicht an der Familie: Ein Familienwechsel
  /// ([closeCalendar], [openCalendar]) baut sie nicht neu auf. Ohne Freigabe entsteht nichts.
  void openContacts(String uid) {
    final build = contactsBuilder;
    if (build == null) return;
    if (contacts != null && _contactsUser == uid) return;
    closeContacts();
    final s = build(uid);
    if (s == null) return;
    contacts = s;
    _contactsUser = uid;
    s.start();
    _bumpContacts();
  }

  /// Beendet die Kontakt-Dienste des Kontos: Abmelden, Konto wechseln, lokale Löschung. Zuerst der Controller, dann die
  /// Synchronisation; deren Warteschlange läuft aus ([wipeAccountData] und [openCalendar] warten darauf).
  void closeContacts() {
    final s = contacts;
    _contactsUser = null;
    if (s == null) return;
    contacts = null;
    _bumpContacts();
    _contactsClosing = Future.wait<void>(<Future<void>>[_contactsClosing, s.close()]).then<void>((_) {}, onError: (Object _) {});
  }

  /// Zählt jedes Schließen: Ein Öffnungslauf, der das bemerkt, ist veraltet.
  int _openAttempt = 0;

  /// Meldet den Status als „offline“ und meldet dann ab.
  Future<void> logout() async {
    await presence?.goOffline();
    await gateway.logout();
  }

  /// Entfernt die Familiendaten des abgemeldeten Kontos (Termine samt privater, Einkaufszettel, Aufgaben) von
  /// diesem Gerät; App-Einstellungen bleiben. Ohne vorherige Anmeldung (`calendarOwner` fehlt) geschieht nichts.
  /// Abmelden hieß bisher nur „Sitzung beenden“; die Daten blieben bis zur Anmeldung eines anderen Kontos liegen
  /// (Pen-Test F-02).
  ///
  /// Der Lauf ist ein Glied der Kette [_claimRun] (#671) und wird beim Aufruf synchron eingereiht. Er wartet zuerst auf
  /// die Warteschlangen der geschlossenen Familien- und Kontakt-Dienste ([_closing], [_contactsClosing]): Was dort noch
  /// eingereiht ist, schreibt vor dem Löschen, nicht danach. Das Warten ist unbegrenzt, wie in [openCalendar]; hängt eine
  /// Warteschlange, bleibt der Besitzer stehen und der nächste Start ohne Sitzung löscht. Ein Fehler erreicht den
  /// Aufrufer und hält die folgenden Glieder nicht auf.
  Future<void> wipeAccountData() async {
    // Alles bis zum Einreihen läuft synchron beim Aufruf, vor dem ersten `await` (#671).
    // Kontakte gehören zum Konto: erst die Dienste schließen und auslaufen lassen, dann löschen (#119, K3c-2).
    closeContacts();
    // Zuerst lesen: Der Vermerk (#134) darf nicht hinter die Rundreise des Aufräumens rücken.
    final keep = keepAccountData;
    final wipe = debugWipeAccountData;
    final db = database?.db;
    final run = _claimRun.then((_) async {
      // Erst hier lesen (#671): Maßgeblich ist, was bis zur Ausführung des Glieds geschlossen wurde.
      await Future.wait<void>(<Future<void>>[_closing, _contactsClosing]);
      await files.clearTemporary(); // auch bei `keep`: Temp-Dateien sind keine Familiendaten (#141)
      if (keep) return;
      if (wipe != null) {
        await wipe();
      } else if (db != null) {
        await wipeAccountDataIn(db);
      }
      // Blockierliste (#450) und gemerktes Gespräch (E-107) gehören zu den lokalen Familiendaten. Gezielt und ohne Neulesen: `AppRoot` ruft diese
      // Methode bei jedem Aufbau ohne Sitzung auf, auch in der Einrichtung; ein Neulesen überschriebe dort einen eben
      // gesetzten Einladungslink. Bei leerer Liste ändert sich nichts und niemand wird benachrichtigt.
      await settings.update((c) => c.copyWith(blockedUsers: const <String>[], lastChatThread: null, contactsOnly: false));
    });
    _claimRun = run.then<void>((_) {}, onError: (Object _) {});
    await run;
  }

  /// Verwirft den vorgemerkten Einladungslink (Ablage und Speicher). Nur beim Ende einer Sitzung (#450): Der Link
  /// eines Neulings vor der Anmeldung (E-56) bleibt, er hatte nie eine Sitzung.
  Future<void> forgetPendingInvite() async {
    pendingInvite.value = null;
    await settings.update((c) => c.copyWith(pendingInvite: null));
  }

  /// `true`: Das SDK kann die Sitzung beim Start wegen eines eigenen Fehlers gelöscht haben. Das ist kein gewolltes
  /// Sitzungsende, Familiendaten und Erinnerungen bleiben bis zur nächsten Anmeldung (#134, E-82).
  bool keepAccountData;

  /// Ersetzt im Test das Löschen; `buildTestApp` hat keine Datenbank.
  @visibleForTesting
  Future<void> Function()? debugWipeAccountData;

  bool _confirmingSession = false;

  /// Eine Sitzung steht: Der Vermerk [keepAccountData] entfällt, ein späteres Abmelden löscht wieder.
  Future<void> sessionConfirmed() async {
    if (!keepAccountData || _confirmingSession) return;
    _confirmingSession = true;
    try {
      final db = database?.db;
      if (db != null) await SqlKeyValueStore(db).delete(keepAccountDataKey);
      keepAccountData = false;
    } catch (e) {
      // Die Datenbank kann bereits geschlossen sein (`_fullReset`); sonst folgt der nächste Versuch beim nächsten Aufbau.
      AppLog.e('app', 'Vermerk zu den Familiendaten nicht entfernt', e);
    } finally {
      _confirmingSession = false;
    }
  }

  /// [wipeAccountData] für die App-Datenbank [db].
  static Future<void> wipeAccountDataIn(Database db) async {
    final kv = SqlKeyValueStore(db);
    // Kontakte gehören zum Konto (#119, E-114): Sie werden **immer** entfernt, auch ohne gesetzten Besitzer (der frühe
    // Rückgabepunkt unten gilt nur den Familiendaten).
    await SqlContactStore(db).wipe();
    // Die Sperre durch Moderatoren gehört zur Familie und endet mit der Sitzung, ebenfalls ohne Besitzer (K5).
    await SqlMemberPolicyStore(db).wipe();
    // Die Wahl „nur Kontakte“ (K3c-3) gehört zum Konto auf diesem Gerät und endet mit der Sitzung, auch ohne Besitzer.
    await kv.apply(deletes: <String>[AppSettings.contactsOnlyKey]);
    if ((await kv.readAll())[calendarOwnerKey] == null) return;
    await SqlEventStore(db).wipe();
    await SqlShoppingStore(db).wipe();
    await SqlTaskStore(db).wipe();
    await SqlEventThemeStore(db).wipe();
    await SqlAnniversaryStore(db).wipe();
    await SqlTimeOffStore(db).wipe();
    await SqlAvatarPhotoStore(db).wipe();
    await SqlCashBookStore(db).wipe();
    // Bestätigte Erinnerungen gehören zu den Familiendaten (E-87); der Besitzer fällt zuletzt bzw. zugleich.
    await kv.apply(deletes: <String>[ReminderCoordinator.acknowledgedKey, AppSettings.blockedUsersKey, AppSettings.lastChatThreadKey, calendarOwnerKey]);
  }

  /// Beansprucht die lokalen Familiendaten für [owner]: Gehörten sie jemand anderem (Nutzer oder Familie), werden sie
  /// vollständig entfernt, damit sich Daten verschiedener Familien nie vermischen (S7). [onWiped] entfernt das, was
  /// zu den gelöschten Daten geplant war. Der Besitzer wird zuletzt geschrieben: Nach einem Fehler löscht der nächste
  /// Aufruf erneut.
  ///
  /// Liefert `true`, wenn Daten einer anderen Familie entfernt wurden; die Blockierliste gehört dazu (#450) und ist
  /// dann ebenfalls aus der Ablage entfernt (der Aufrufer bereinigt den Speicher der Einstellungen).
  ///
  /// Ohne gespeicherten Besitzer gilt der Bestand als fremd (fail-closed, #671): Er ist der Rest eines anderen Kontos,
  /// denn die Dienste, die diese Tabellen füllen, entstehen erst nach dem Anspruch. Familientabellen, bestätigte
  /// Erinnerungen, Blockierliste und gemerktes Gespräch werden entfernt; Kontakte und Sperren bleiben (sie gehören zum
  /// Konto, das Sitzungsende löscht sie auch ohne Besitzer). `true` und [onWiped] nur, wenn tatsächlich etwas da war: Die
  /// Erstanmeldung auf leerer Ablage liefert `false`.
  static Future<bool> claimFamilyData(Database db, String owner, {Future<void> Function()? onWiped}) async {
    final kv = SqlKeyValueStore(db);
    final stored = await kv.readAll();
    final previous = stored[calendarOwnerKey];
    var wiped = false;
    if (previous == null) {
      final found = _ownerlessKeys.any(stored.containsKey) || await _hasFamilyRows(db);
      // Vor dem Leeren: Scheitert [onWiped], steht der Bestand noch, und der nächste Anspruch findet und meldet ihn erneut
      // (ein Besitzer, an dem sich die Wiederholung sonst festmacht, fehlt hier).
      if (found) await onWiped?.call();
      await SqlEventStore(db).wipe();
      await SqlShoppingStore(db).wipe();
      await SqlTaskStore(db).wipe();
      await SqlEventThemeStore(db).wipe();
      await SqlAnniversaryStore(db).wipe();
      await SqlTimeOffStore(db).wipe();
      await SqlAvatarPhotoStore(db).wipe();
      await SqlCashBookStore(db).wipe();
      await kv.apply(deletes: _ownerlessKeys);
      wiped = found;
    } else if (previous != owner) {
      await SqlEventStore(db).wipe();
      await SqlShoppingStore(db).wipe();
      await SqlTaskStore(db).wipe();
      await SqlEventThemeStore(db).wipe();
      await SqlAnniversaryStore(db).wipe();
      await SqlTimeOffStore(db).wipe();
      await SqlAvatarPhotoStore(db).wipe();
      await SqlCashBookStore(db).wipe();
      // Kontakte gehören zum Konto, nicht zur Familie (#119, E-114): Ein Familienwechsel desselben Kontos lässt sie
      // stehen, ein Kontowechsel (auch ein unlesbarer alter Besitzer, fail-closed) entfernt sie.
      final sameAccount = previous.contains('|') && accountOf(previous) == accountOf(owner);
      if (!sameAccount) await SqlContactStore(db).wipe();
      // Die Sperre gehört zur Familie (K5, D4): Zeilen der neuen Familie können schon vor dem Anspruch gespeichert sein
      // (ContactSync ist an das Konto gebunden), nur fremde Räume entfallen; bei anderem Konto alles.
      await SqlMemberPolicyStore(db).wipeExcept(sameAccount ? ownerRoom(owner) : null);
      await kv.apply(deletes: <String>[ReminderCoordinator.acknowledgedKey, AppSettings.blockedUsersKey, AppSettings.lastChatThreadKey]);
      await onWiped?.call();
      wiped = true;
    }
    await kv.write(calendarOwnerKey, owner);
    return wiped;
  }

  /// Schlüssel, die [claimFamilyData] auch ohne gespeicherten Besitzer entfernt (#671): bestätigte Erinnerungen (E-87),
  /// Blockierliste (#450), gemerktes Gespräch (E-107).
  static const List<String> _ownerlessKeys = <String>[ReminderCoordinator.acknowledgedKey, AppSettings.blockedUsersKey, AppSettings.lastChatThreadKey];

  /// Haupt- und Nebentabellen der acht Familien-Ablagen, also alles, was deren `wipe()` leert (#671).
  static const List<String> _familyTables = <String>[
    'events',
    'event_history',
    'rsvps',
    'event_reminders',
    'person_colors',
    'shopping_items',
    'task_lists',
    'task_log',
    'event_themes',
    'anniversaries',
    'time_off',
    'avatar_photos',
    'avatar_resets',
    'cash_books',
    'cash_entries',
  ];

  /// `true`, wenn in einer der Familientabellen ([_familyTables]) eine Zeile steht.
  static Future<bool> _hasFamilyRows(Database db) async {
    for (final table in _familyTables) {
      if ((await db.rawQuery('SELECT 1 FROM $table LIMIT 1')).isNotEmpty) return true;
    }
    return false;
  }

  /// Raum im Besitzerschlüssel `'$uid|$room'` (Teil nach dem ersten `|`); leer, wenn keiner.
  static String ownerRoom(String owner) {
    final i = owner.indexOf('|');
    return i < 0 ? '' : owner.substring(i + 1);
  }

  /// Konto im Besitzerschlüssel `'$uid|$room'` (Teil vor dem **ersten** `|`; ohne `|` der ganze Text, damit ein unlesbarer
  /// Altstand als Kontowechsel gilt). Matrix-Nutzer- und Raum-IDs enthalten nie `|`; der Raumteil darf leer sein.
  static String accountOf(String owner) {
    final i = owner.indexOf('|');
    return i < 0 ? owner : owner.substring(0, i);
  }

  /// Einstellungsschlüssel: Konto und Familie, denen die lokalen Familiendaten gehören.
  static const String calendarOwnerKey = 'calendarOwner';

  /// Einstellungsschlüssel zu [keepAccountData].
  static const String keepAccountDataKey = 'keepAccountData';

  /// Beendet Synchronisation und Planung. [cancelReminders]: nur bei Abmeldung/Löschung –
  /// beim bloßen Schließen der Oberfläche müssen geplante Erinnerungen bestehen bleiben.
  ///
  /// Ein laufender Öffnungslauf ist danach veraltet. Die Warteschlangen der Dienste laufen noch aus; [openCalendar]
  /// wartet darauf. Weitere Aufrufe ohne offene Dienste ändern daran nichts: Ein Wechsel schließt bis zu dreimal.
  void closeCalendar({bool cancelReminders = false}) {
    _openAttempt++;
    // `cancelAll` entfernt auch die Meldungen zu Chat und Einkauf (gewollt, E-88).
    if (cancelReminders) {
      scheduler?.cancelAll().ignore();
      badge?.update(0);
    }
    activity?.dispose();
    activity = null;
    reminders?.dispose();
    reminders = null;
    settings.removeListener(_onSettingsChangedForReceipts);
    final p = presence;
    if (p != null) {
      settings.removeListener(p.update);
      p.dispose();
      presence = null;
    }
    final idle = <Future<void>>[
      if (shopping case final s?) s.sync.idle(),
      if (tasks case final t?) t.sync.idle(),
      if (calendar case final c?) c.idle(),
    ];
    if (idle.isNotEmpty) {
      _closing = Future.wait<void>(<Future<void>>[_closing, ...idle]).then<void>((_) {}, onError: (Object _) {});
    }
    shopping?.dispose();
    shopping = null;
    tasks?.dispose();
    tasks = null;
    calendar?.dispose();
    calendar = null;
    _calendarUser = null;
    _calendarRoom = null;
  }
}

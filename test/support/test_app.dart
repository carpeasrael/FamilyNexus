import 'dart:async';
import 'dart:typed_data';

import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/app/calendar_factory.dart';
import 'package:family_nexus/app/contact_factory.dart';
import 'package:family_nexus/data/crypto/export_cipher.dart';
import 'package:family_nexus/data/platform/browser_launcher.dart';
import 'package:family_nexus/data/platform/file_access.dart';
import 'package:family_nexus/data/platform/oauth_redirect.dart';
import 'package:family_nexus/data/platform/reminder_scheduler.dart';
import 'package:family_nexus/data/platform/screen_protection.dart';
import 'package:family_nexus/data/sync/activity_notifier.dart';
import 'package:family_nexus/data/sync/shopping_sync.dart';
import 'package:family_nexus/data/sync/task_sync.dart';
import 'package:family_nexus/domain/attachment_policy.dart';
import 'package:family_nexus/domain/data_inventory.dart';
import 'package:family_nexus/domain/encrypted_export.dart';
import 'package:family_nexus/domain/permissions.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/domain/shopping.dart';
import 'package:family_nexus/domain/tasks.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/features/calendar/calendar_controller.dart';
import 'package:family_nexus/features/lock/app_lock_controller.dart';
import 'package:family_nexus/features/settings/settings_controller.dart';
import 'package:family_nexus/features/shopping/shopping_controller.dart';
import 'package:family_nexus/features/tasks/tasks_controller.dart';
import 'package:flutter/widgets.dart' show GlobalKey, NavigatorState, SizedBox;
import 'package:flutter_test/flutter_test.dart' show WidgetTester, addTearDown, testWidgets;

import 'contact_peer.dart' show MemoryBlockedList;
import 'fake_browser.dart';
import 'fake_device_auth.dart';
import 'fake_links.dart';
import 'fake_mail.dart';
import 'fake_matrix.dart';
import 'fake_scheduler.dart';
import 'fake_store.dart';
import 'memory_anniversary_store.dart';
import 'memory_avatar_photo_store.dart';
import 'memory_cash_book_store.dart';
import 'memory_contact_store.dart';
import 'memory_event_store.dart';
import 'memory_event_theme_store.dart';
import 'memory_member_policy_store.dart';
import 'memory_shopping_store.dart';
import 'memory_stores.dart';
import 'memory_task_store.dart';
import 'memory_time_off_store.dart';

class TestApp {
  TestApp({
    required this.services,
    required this.protection,
    required this.server,
    required this.gateway,
    required this.store,
    required this.events,
    required this.shoppingStore,
    required this.taskStore,
    required this.themeStore,
    required this.anniversaryStore,
    required this.timeOffStore,
    this.avatarPhotoStore,
    this.contactStore,
    this.contactBlockedList,
    this.memberPolicyStore,
    required this.scheduler,
    required this.links,
    required this.auth,
    required this.mail,
    required this.storeLauncher,
    required this.browser,
    required this.element,
    required this.oauth,
    required this.oauthRedirect,
    required this.calendarRooms,
    required this.shoppingRooms,
    required this.taskRooms,
    required this.builtCalendars,
    required this.builtShopping,
    required this.builtTasks,
  });

  final AppServices services;
  final NoopScreenProtection protection;
  final FakeMatrixServer server;
  final FakeMatrixGateway gateway;
  final MemoryKeyValueStore store;
  final MemoryEventStore events;
  final MemoryShoppingStore shoppingStore;
  final MemoryTaskStore taskStore;
  final MemoryEventThemeStore themeStore;
  final MemoryAnniversaryStore anniversaryStore;
  final MemoryTimeOffStore timeOffStore;
  final MemoryAvatarPhotoStore? avatarPhotoStore;

  /// Kontakte (#119): nur mit `contactsEnabled: true` gesetzt (Ablage und lokale Blockierliste des Tests).
  final MemoryContactStore? contactStore;
  final MemoryBlockedList? contactBlockedList;
  final MemoryMemberPolicyStore? memberPolicyStore;
  final FakeReminderScheduler scheduler;
  final FakeLinkSource links;
  final FakeDeviceAuth auth;
  final FakeMailLauncher mail;
  final FakeStoreLauncher storeLauncher;
  final FakeBrowser browser;
  final FakeElement element;
  final FakeOAuthRedirect oauth;

  /// Tatsächlich an `AppServices` übergebener Rücksprung (Standard: [oauth]).
  final OAuthRedirect oauthRedirect;

  /// Räume, die `AppServices` den Buildern übergeben hat, je Aufruf (#140).
  final List<String?> calendarRooms;
  final List<String?> shoppingRooms;
  final List<String?> taskRooms;

  /// Gebaute Controller, auch die eines verworfenen Öffnungslaufs.
  final List<CalendarController> builtCalendars;
  final List<ShoppingController> builtShopping;
  final List<TasksController> builtTasks;
}

/// Baut die App-Dienste mit Fake-Matrix. `loggedIn: true` legt zusätzlich
/// Anmeldung und Familie an und markiert die Einrichtung als abgeschlossen.
Future<TestApp> buildTestApp({
  String? lang = 'de',
  bool loggedIn = true,
  FakeMatrixServer? server,
  DateTime Function()? clock,
  ScreenProtection? screenProtection,
  bool secureScreen = true,
  bool lockEnabled = false,
  String? defaultProvider,
  bool matrixOrgDefault = false,
  // false: wie im Browser (E-53) – AppServices ohne Scheduler, `services.reminders` ist null. `TestApp.scheduler` bleibt befüllt.
  bool withReminders = true,
  // Test (#802): eigener Scheduler für `AppServices` statt des Fakes. `TestApp.scheduler` bleibt der Fake.
  ReminderScheduler? reminderScheduler,
  // Test: Familiendienste schlagen beim Öffnen fehl (#153).
  Future<void> Function(String uid)? beforeCalendarBuild,
  Future<void> Function(String uid)? beforeShoppingBuild,
  Future<void> Function(String uid)? beforeTasksBuild,
  // Test: Besitzer der lokalen Daten (#140). Ohne Angabe wie ohne Datenbank: kein Anspruch.
  Future<void> Function(String owner)? familyDataClaim,
  // Test: Ablagen mit Haken (#140).
  MemoryEventStore? eventStore,
  MemoryShoppingStore? shoppingItems,
  MemoryTaskStore? taskItems,
  MemoryEventThemeStore? themeItems,
  MemoryAnniversaryStore? anniversaryItems,
  // Test (#604): Ablage und Freischaltung von Ferien und Urlaub (Standard wie in der Produktion).
  MemoryTimeOffStore? timeOffItems,
  bool timeOffEnabled = TimeOffFlags.enabled,
  // Test (#434): Ablage der Avatar-Fotos. Ohne Angabe gibt es keine Foto-Funktion im Kalender-Controller.
  MemoryAvatarPhotoStore? avatarPhotoItems,
  bool avatarPhotosEnabled = true,
  // Test (#311): Ablage des Kassenbuchs und Freischaltung. Ohne Angabe gibt es keinen Kassenbuch-Controller.
  MemoryCashBookStore? cashBookItems,
  bool cashBooksEnabled = false,
  // Test (#119, K3b-1): schaltet die Kontakte frei (Standard aus, wie in der Produktion): Ablage, Blockierliste, Controller.
  bool contactsEnabled = false,
  MemoryContactStore? contactItems,
  MemoryBlockedList? contactBlocked,
  // Test (#119, K3c-2): ersetzt die gebauten Kontakt-Dienste (z. B. mit verzögertem `idle`).
  ContactServices Function(ContactServices built)? contactsDecorate,
  bool roleFromFamily = false,
  // Test: Meldungen zu Chat und Einkauf und Zahl am App-Symbol (#254). Ohne Angabe wie im Browser: keine.
  ActivityPlatform? activity,
  AppBadge? badge,
  // Test (#563): eigene Ableitung, z. B. mit Zähler oder Fehler. Ohne Angabe [testExportCipher].
  ExportCipher? exportCipher,
  // Test (#563): eigener lokaler Bestand für die Datenübersicht.
  LocalDataInventory? dataInventory,
  // Test: eigener Rücksprung statt des Fakes (z. B. `SessionOAuthRedirect`, #268). `TestApp.oauth` bleibt der Fake.
  OAuthRedirect? oauthRedirect,
  // Test: eigener Öffner für Anbieterseiten statt des Fakes (z. B. `EmbeddedBrowserLauncher`, #441) und der
  // zugehörige Navigator-Schlüssel der Dienste. `TestApp.browser` bleibt der Fake.
  BrowserLauncher? browserLauncher,
  GlobalKey<NavigatorState>? navigatorKey,
  // Test: „App bewerten“ (#350). Standard: Android-Gerät mit Play Store.
  FakeStoreLauncher? storeLauncher,
  // Test: Einführungstour (#347). Standard: schon gesehen, damit sie Abläufe nach der Einrichtung nicht überdeckt.
  bool tourSeen = true,
}) async {
  final store = MemoryKeyValueStore();
  if (lang != null) store.data['language'] = lang;
  store.data['tourSeen'] = '$tourSeen';
  final fake = server ?? FakeMatrixServer();
  final contactStoreInUse = contactItems ?? MemoryContactStore();
  final contactBlockedInUse = contactBlocked ?? MemoryBlockedList();
  final memberPolicyInUse = MemoryMemberPolicyStore();
  if (server == null) {
    fake.addAccount('anna', 'geheim123', displayName: 'Anna');
    fake.addAccount('ben', 'geheim456', displayName: 'Ben');
  }
  final gateway = fake.newDevice();
  if (loggedIn) {
    await gateway.login(server: ServerUrl.tryParse(fake.host)!, username: 'anna', password: 'geheim123');
    await gateway.setUpSecurity();
    await gateway.createFamily('Familie Test');
    store.data['onboardingDone'] = 'true';
  }
  final protection = NoopScreenProtection();
  if (!secureScreen) store.data['secureScreen'] = 'false';
  if (lockEnabled) store.data['lockEnabled'] = 'true';
  final events = eventStore ?? MemoryEventStore();
  final shoppingStore = shoppingItems ?? MemoryShoppingStore();
  final taskStore = taskItems ?? MemoryTaskStore();
  final themeStore = themeItems ?? MemoryEventThemeStore();
  final anniversaryStore = anniversaryItems ?? MemoryAnniversaryStore();
  final timeOffStore = timeOffItems ?? MemoryTimeOffStore();
  final scheduler = FakeReminderScheduler();
  final links = FakeLinkSource();
  final auth = FakeDeviceAuth();
  final mail = FakeMailLauncher();
  final storeFake = storeLauncher ?? FakeStoreLauncher();
  final browser = FakeBrowser();
  final element = FakeElement();
  final oauth = FakeOAuthRedirect(browser);
  final settingsController = await SettingsController.load(store);
  final calendarRooms = <String?>[];
  final shoppingRooms = <String?>[];
  final taskRooms = <String?>[];
  final builtCalendars = <CalendarController>[];
  final builtShopping = <ShoppingController>[];
  final builtTasks = <TasksController>[];
  final services = AppServices(
    settings: settingsController,
    screenProtection: screenProtection ?? protection,
    gateway: gateway,
    files: FakeFileAccess(),
    exportCipher: exportCipher ?? testExportCipher,
    dataInventory: dataInventory ?? FakeLocalDataInventory(),
    links: links,
    lock: AppLockController(settings: settingsController, auth: auth),
    scheduler: withReminders ? reminderScheduler ?? scheduler : null,
    activityPlatform: activity,
    badge: badge,
    mail: mail,
    store: storeFake,
    browser: browserLauncher ?? browser,
    navigatorKey: navigatorKey,
    element: element,
    oauthRedirect: oauthRedirect ?? oauth,
    // Standard-Anbieter ist im Test der Fake-Server (statt matrix.org), außer ein Test will den echten Standard.
    defaultProvider: matrixOrgDefault ? null : ServerUrl.tryParse(defaultProvider ?? fake.host),
    familyDataClaim: familyDataClaim,
    shoppingBuilder: (uid, room) async {
      shoppingRooms.add(room);
      await beforeShoppingBuild?.call(uid);
      final service = ShoppingService(store: shoppingStore, myUserId: uid, clock: clock);
      final controller = ShoppingController(
        service: service,
        store: shoppingStore,
        sync: ShoppingSync(gateway: gateway, service: service, store: shoppingStore, retryInterval: const Duration(hours: 1)),
      );
      builtShopping.add(controller);
      return controller;
    },
    tasksBuilder: (uid, room) async {
      taskRooms.add(room);
      await beforeTasksBuild?.call(uid);
      final service = TaskService(
        store: taskStore,
        myUserId: uid,
        isModerator: (id) => Permissions.isModeratorId(gateway.family, id),
        clock: clock,
      );
      final controller = TasksController(
        service: service,
        store: taskStore,
        sync: TaskSync(gateway: gateway, service: service, store: taskStore, retryInterval: const Duration(hours: 1)),
        gateway: gateway,
        zoneName: 'Europe/Berlin',
        periodCheck: const Duration(hours: 1),
      );
      builtTasks.add(controller);
      return controller;
    },
    contactsBuilder: (uid) {
      final built = buildContactServices(
        gateway: gateway,
        userId: uid,
        contactStore: contactsEnabled ? contactStoreInUse : null,
        contactsEnabled: contactsEnabled,
        blockedList: contactsEnabled ? contactBlockedInUse : null,
        memberPolicyStore: contactsEnabled ? memberPolicyInUse : null,
        clock: clock,
        retryInterval: const Duration(hours: 1),
      );
      return built == null || contactsDecorate == null ? built : contactsDecorate(built);
    },
    calendarBuilder: (uid, room) async {
      calendarRooms.add(room);
      await beforeCalendarBuild?.call(uid);
      final controller = buildCalendarController(
        store: events,
        gateway: gateway,
        userId: uid,
        zoneName: 'Europe/Berlin',
        clock: clock,
        retryInterval: const Duration(hours: 1),
        themeStore: themeStore,
        anniversaryStore: anniversaryStore,
        timeOffStore: timeOffStore,
        timeOffEnabled: timeOffEnabled,
        avatarPhotoStore: avatarPhotoItems,
        familyRoom: room,
        avatarPhotosEnabled: avatarPhotosEnabled,
        cashBookStore: cashBookItems,
        cashBooksEnabled: cashBooksEnabled,
        isModerator: (id) => Permissions.isModeratorId(gateway.family, id),
        // #431: nur auf Wunsch kennt der Kalender die Rollen (sonst Standard: niemand, bestehende Tests unverändert).
        roleOf: roleFromFamily ? (id) => Permissions.roleOf(gateway.family, id) : null,
      );
      builtCalendars.add(controller);
      return controller;
    },
  );
  // K3c-2: Kontakt-Dienste gehören zum Konto und enden nicht mit der Hauptansicht; der Test räumt sie selbst ab.
  // Für Widget-Tests kommt das auf Flutter vor 3.50 zu spät (Timer-Prüfung vor dem Abbau): siehe [testWidgetsApp].
  if (contactsEnabled) addTearDown(services.closeContacts);
  final app = TestApp(
    services: services,
    protection: protection,
    server: fake,
    gateway: gateway,
    store: store,
    events: events,
    shoppingStore: shoppingStore,
    taskStore: taskStore,
    themeStore: themeStore,
    anniversaryStore: anniversaryStore,
    timeOffStore: timeOffStore,
    avatarPhotoStore: avatarPhotoItems,
    contactStore: contactsEnabled ? contactStoreInUse : null,
    contactBlockedList: contactsEnabled ? contactBlockedInUse : null,
    memberPolicyStore: contactsEnabled ? memberPolicyInUse : null,
    scheduler: scheduler,
    links: links,
    auth: auth,
    mail: mail,
    storeLauncher: storeFake,
    browser: browser,
    element: element,
    oauth: oauth,
    oauthRedirect: oauthRedirect ?? oauth,
    calendarRooms: calendarRooms,
    shoppingRooms: shoppingRooms,
    taskRooms: taskRooms,
    builtCalendars: builtCalendars,
    builtShopping: builtShopping,
    builtTasks: builtTasks,
  );
  _openTestApps?.add(app);
  return app;
}

/// Test-Apps, die der laufende [testWidgetsApp]-Test gebaut hat; außerhalb der Hülle `null` (es wird nichts gesammelt).
List<TestApp>? _openTestApps;

/// Wie `testWidgets`, schließt aber Kalender- und Kontakt-Dienste jeder mit [buildTestApp] gebauten App **im** Test.
///
/// Die Kontakt-Synchronisation hält Timer (Wiederholung, erneutes Senden, Entprellung). Flutter vor 3.50 prüft offene
/// Timer am Ende des Testkörpers, also vor den `addTearDown`-Rückrufen (wie die CI, #622); ein Schließen dort kommt zu
/// spät. Ein Fehler beim Abbau überdeckt nie den Fehler des Testkörpers.
void testWidgetsApp(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    final apps = _openTestApps = <TestApp>[];
    void close() {
      for (final a in apps) {
        a.services.closeCalendar();
        a.services.closeContacts();
      }
    }

    var bodyFailed = false;
    try {
      await body(tester);
    } catch (_) {
      bodyFailed = true;
      rethrow;
    } finally {
      _openTestApps = null;
      try {
        await tester.pumpWidget(const SizedBox());
        close();
        await tester.pump(const Duration(seconds: 1));
        close(); // ein Öffnen, das erst in dieser Sekunde fertig wurde
      } catch (_) {
        if (!bodyFailed) rethrow;
      }
    }
  });
}

/// Echte Verschlüsselung mit dem kleinsten erlaubten Aufwand und ohne eigenes Isolate, damit Widget-Tests ohne `runAsync`
/// auskommen. Den Produktweg über `compute` prüft `test/data/crypto/export_cipher_test.dart`.
final ExportCipher testExportCipher =
    ExportCipher(cost: ExportKdfCost.minimum, derive: (input) async => ExportCipher.deriveKey(input));

/// Wartet die Pausen vor dem Ver- und Entschlüsseln ab (`afterHintIsVisible`); `pumpAndSettle` allein übergeht sie.
Future<void> pumpExport(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

/// Fake für die Dateiauswahl.
class FakeFileAccess implements FileAccess {
  PickedFile? next;
  final List<String> saved = <String>[];
  final Map<String, Uint8List> contents = <String, Uint8List>{};

  /// `true`: Der Systemdialog wird abgebrochen, nichts wird gespeichert.
  bool cancelSave = false;

  /// Test (#563): Hält den Systemdialog zum Speichern offen, bis das Gate abgeschlossen wird.
  Completer<void>? saveGate;

  /// MIME-Typen der gespeicherten Dateien.
  final List<String> mimeTypes = <String>[];

  /// Größengrenzen der Aufrufe von [pickFile].
  final List<int> limits = <int>[];

  /// Aufrufe von [clearTemporary].
  int cleared = 0;

  /// Läuft während [clearTemporary], vor dessen Ende.
  Future<void> Function()? onClear;

  @override
  Future<void> clearTemporary() async {
    cleared++;
    await onClear?.call();
  }

  /// Zahl der Aufrufe von [pickFile].
  int picks = 0;

  /// Test (#423): Hält die Dateiauswahl offen, bis das Gate abgeschlossen wird.
  Completer<void>? pickGate;

  @override
  Future<PickedFile?> pickFile({int maxBytes = AttachmentPolicy.maxBytes}) async {
    picks++;
    limits.add(maxBytes);
    await pickGate?.future;
    // Wie das echte `SystemFileAccess`: die Grenze gilt vor der Rückgabe.
    if ((next?.bytes.length ?? 0) > maxBytes) throw const FileTooLargeException();
    return next;
  }

  /// Test (#434): Ergebnis von [pickImage]; `null` = abgebrochen.
  PickedFile? nextImage;

  /// Test (#434): [pickImage] meldet eine zu große Datei.
  bool imageTooLarge = false;

  /// Test (#434): Zahl der Aufrufe von [pickImage].
  int imagePicks = 0;

  @override
  Future<PickedFile?> pickImage() async {
    imagePicks++;
    await pickGate?.future;
    if (imageTooLarge) throw const FileTooLargeException();
    return nextImage;
  }

  /// Test (#626): Ergebnis von [pickPhoto]; `null` = abgebrochen.
  PickedFile? nextPhoto;

  /// Test (#626): Zahl der Aufrufe von [pickPhoto].
  int photoPicks = 0;

  @override
  Future<PickedFile?> pickPhoto() async {
    photoPicks++;
    await pickGate?.future;
    if ((nextPhoto?.bytes.length ?? 0) > AttachmentPolicy.maxBytes) throw const FileTooLargeException();
    return nextPhoto;
  }

  @override
  Future<bool> saveFile({required String name, required Uint8List bytes, required String mimeType}) async {
    await saveGate?.future;
    if (cancelSave) return false;
    saved.add(name);
    mimeTypes.add(mimeType);
    contents[name] = bytes;
    return true;
  }
}

/// Fake der lokalen Bestandsaufnahme (Linux-Pfade, eine Einstellung, Schlüssel nur als vorhanden).
class FakeLocalDataInventory implements LocalDataInventory {
  static const StorageLocations fixed = StorageLocations(
    databaseDirectory: '/home/test/.local/share/de.inneso.familynexus/databases',
    appDatabase: '/home/test/.local/share/de.inneso.familynexus/databases/familynexus_app.db',
    matrixDatabase: '/home/test/.local/share/de.inneso.familynexus/databases/familynexus_matrix.db',
    keyStore: KeyStoreKind.linuxSecretService,
  );

  @override
  Future<StorageLocations> locations() async => fixed;

  @override
  Future<LocalInventory> read() async => const LocalInventory(
        locations: fixed,
        keys: <LocalKey>[LocalKey('db.app', present: true), LocalKey('db.matrix', present: true)],
        tables: <LocalTable>[
          LocalTable('settings', <Map<String, Object?>>[
            <String, Object?>{'key': 'language', 'value': 'de'},
          ]),
          LocalTable('events', <Map<String, Object?>>[]),
        ],
        appDatabaseBytes: 4096,
      );
}

import 'dart:async';

import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/app/calendar_factory.dart';
import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/data/db/key_value_store.dart';
import 'package:family_nexus/data/db/sql_anniversary_store.dart';
import 'package:family_nexus/data/db/sql_event_store.dart';
import 'package:family_nexus/data/db/sql_event_theme_store.dart';
import 'package:family_nexus/data/db/sql_shopping_store.dart';
import 'package:family_nexus/data/db/sql_task_store.dart';
import 'package:family_nexus/data/db/sql_time_off_store.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/sync/shopping_sync.dart';
import 'package:family_nexus/data/sync/task_sync.dart';
import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/calendar_service.dart';
import 'package:family_nexus/domain/calendar_signal.dart';
import 'package:family_nexus/domain/permissions.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/domain/shopping.dart';
import 'package:family_nexus/domain/tasks.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:family_nexus/features/lock/app_lock_controller.dart';
import 'package:family_nexus/features/settings/settings_controller.dart';
import 'package:family_nexus/features/shopping/shopping_controller.dart';
import 'package:family_nexus/features/tasks/tasks_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_device_auth.dart';
import '../support/fake_links.dart';
import '../support/fake_matrix.dart';
import '../support/memory_stores.dart' show NoopScreenProtection;
import '../support/peer.dart';
import '../support/shopping_peer.dart';
import '../support/task_peer.dart';
import '../support/test_app.dart' show FakeFileAccess;
import '../support/time_off_fixtures.dart' show holiday, timeOffId;

/// #671: Endet die Sitzung, während die Familiendienste noch eingegangene Signale abarbeiten, löschte
/// `AppServices.wipeAccountData` die Ablage, ohne auf die Warteschlangen der eben geschlossenen Dienste zu warten.
/// Die schrieben danach weiter; der Besitzer (`calendarOwner`) war dann schon entfernt, und der Anspruch des nächsten
/// Kontos (`claimFamilyData`) löschte wegen `previous != null` nichts mehr. Die Daten des Vorgängers fielen so dem
/// nächsten Konto zu. Der Test bildet den Ablauf als Ganzes ab; die Teile der Lösung belegen
/// `wipe_account_chain_test.dart` (Warten und Reihenfolge), `family_owner_test.dart` (Anspruch ohne Besitzer) und
/// `test/data/sync_dispose_send_test.dart` (Sendeweg geschlossener Dienste).
///
/// Echte SQL-Ablagen (sqflite_common_ffi) und die echten statischen Methoden `claimFamilyData` und `wipeAccountDataIn`,
/// verdrahtet wie in `bootstrap`; Matrix ist der Fake. Die Schritte nach dem Sitzungsende sind die aus
/// `AppRoot` (lib/features/shell/app_root.dart:185-189).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    TimeZones.ensureInitialized();
  });

  late Database db;
  late FakeMatrixServer server;
  late FakeMatrixGateway mac;
  late AppServices services;
  late String anna;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations) {
      await m(db);
    }
    server = FakeMatrixServer()
      ..addAccount('anna', 'geheim123', displayName: 'Anna')
      ..addAccount('ben', 'geheim456', displayName: 'Ben');
    mac = server.newDevice();
    await mac.login(server: ServerUrl.tryParse(server.host)!, username: 'anna', password: 'geheim123');
    await mac.setUpSecurity();
    await mac.createFamily('Familie Anna');
    anna = mac.userId!;
    final settings = await SettingsController.load(SqlKeyValueStore(db));
    services = AppServices(
      settings: settings,
      screenProtection: NoopScreenProtection(),
      gateway: mac,
      files: FakeFileAccess(),
      links: FakeLinkSource(),
      lock: AppLockController(settings: settings, auth: FakeDeviceAuth()),
      // Wie in `bootstrap` (lib/app/bootstrap.dart:223-227).
      familyDataClaim: (owner) async {
        await AppServices.claimFamilyData(db, owner);
      },
      calendarBuilder: (uid, room) async => buildCalendarController(
        store: SqlEventStore(db),
        gateway: mac,
        userId: uid,
        zoneName: 'Europe/Berlin',
        retryInterval: const Duration(hours: 1),
        themeStore: SqlEventThemeStore(db),
        anniversaryStore: SqlAnniversaryStore(db),
        timeOffStore: SqlTimeOffStore(db),
        timeOffEnabled: true,
        roleOf: (id) => Permissions.roleOf(mac.family, id),
        familyRoom: room,
        isModerator: (id) => Permissions.isModeratorId(mac.family, id),
      ),
      shoppingBuilder: (uid, room) async {
        final store = SqlShoppingStore(db);
        final service = ShoppingService(store: store, myUserId: uid);
        return ShoppingController(
          service: service,
          store: store,
          sync: ShoppingSync(gateway: mac, service: service, store: store, retryInterval: const Duration(hours: 1)),
        );
      },
      tasksBuilder: (uid, room) async {
        final store = SqlTaskStore(db);
        final service = TaskService(store: store, myUserId: uid, isModerator: (id) => Permissions.isModeratorId(mac.family, id));
        return TasksController(
          service: service,
          store: store,
          sync: TaskSync(gateway: mac, service: service, store: store, retryInterval: const Duration(hours: 1)),
          gateway: mac,
          zoneName: 'Europe/Berlin',
          periodCheck: const Duration(hours: 1),
        );
      },
    )
      // `AppServices.wipeAccountData` nimmt sonst `database.db`; `AppDatabase` lässt sich im Test nicht um eine
      // ffi-Datenbank bauen. Der Haken ruft dieselbe statische Methode auf.
      ..debugWipeAccountData = () => AppServices.wipeAccountDataIn(db);
  });

  tearDown(() async {
    services.closeCalendar();
    services.closeContacts();
    await db.close();
  });

  Future<String?> owner() async => (await SqlKeyValueStore(db).readAll())[AppServices.calendarOwnerKey];

  Future<List<String>> eventsOf(String userId) async => <String>[
        for (final e in await SqlEventStore(db).all())
          if (e.ownerId == userId) e.title,
      ]..sort();

  Future<List<String>> itemsOf(String userId) async => <String>[
        for (final i in await SqlShoppingStore(db).all())
          if (i.by == userId) i.title,
      ]..sort();

  Future<List<String>> listsOf(String userId) async => <String>[
        for (final l in await SqlTaskStore(db).lists())
          if (l.by == userId) l.title,
      ]..sort();

  Future<int> taskLogCount() async => (await SqlTaskStore(db).log()).length;

  /// Annas zweites Gerät sendet [count] private Termine, Einkaufseinträge und Aufgabenlisten (je mit einer erledigten
  /// Aufgabe) an den Mac.
  Future<void> sendFromPhone(Peer phone, ShoppingPeer phoneShopping, TaskPeer phoneTasks, String prefix, int count) async {
    for (var i = 0; i < count; i++) {
      await phone.createEvent(title: '$prefix Termin $i', visibility: EventVisibility.private, start: DateTime.utc(2026, 12, 2 + i, 9));
      await phoneShopping.service.add('$prefix Eintrag $i', group: 'Aldi');
      final list = await phoneTasks.service.createList(
        title: '$prefix Liste $i',
        assignee: phoneTasks.userId,
        interval: TaskInterval.daily,
        timeZone: 'Europe/Berlin',
        items: <String>['Eins'],
      );
      await phoneTasks.service.complete(list.id, list.items.first.id);
    }
    await phone.sync.publishPending();
    await phoneShopping.sync.publishPending();
    await phoneTasks.sync.publishPending();
  }

  /// Wartet, bis die offenen Dienste des Macs alle eingegangenen Signale verarbeitet haben.
  Future<void> settleMac() async {
    await services.calendar!.idle();
    await services.shopping!.sync.idle();
    await services.tasks!.sync.idle();
  }

  /// Was `AppRoot` nach dem Aufbau ohne Sitzung tut (app_root.dart:185-189).
  Future<void> appRootWithoutSession() async {
    services.closeCalendar(cancelReminders: true);
    services.closeContacts();
    await services.wipeAccountData();
  }

  Future<void> loginBen() async {
    await mac.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
    await mac.setUpSecurity();
    await mac.createFamily('Familie Ben');
    await services.openCalendar(); // HomeShell: Anspruch `'$uid|$room'`, dann die Dienste
  }

  test('#671 Start mit vom Server beendeter Sitzung: Nach Anmeldung eines anderen Kontos sind keine Daten des Vorgängers mehr da', () async {
    final room = mac.family!.roomId;
    // Was der echte Gateway als Historie hält und jedem neuen Zuhörer zuerst vorspielt
    // (lib/data/matrix/sdk_matrix_gateway.dart:963-975); der Fake hat keine Historie.
    final history = <CalendarSignal>[];
    final recording = mac.calendarSignals.listen(history.add);
    addTearDown(recording.cancel);

    // Früherer Lauf: Anna ist angemeldet, ihr Bestand ist abgeglichen und liegt in der Ablage.
    await services.openCalendar();
    expect(await owner(), '$anna|$room');
    final phone = await Peer.create(server, 'anna', 'geheim123', familyRoomId: room);
    final phoneShopping = await ShoppingPeer.create(server, 'anna', 'geheim123', familyRoomId: room);
    final phoneTasks = await TaskPeer.create(server, 'anna', 'geheim123', familyRoomId: room, moderators: <String>{anna});
    addTearDown(phone.dispose);
    addTearDown(phoneShopping.dispose);
    addTearDown(phoneTasks.dispose);
    await sendFromPhone(phone, phoneShopping, phoneTasks, 'Anna', 25);
    await settleMac();
    expect(await eventsOf(anna), hasLength(25));
    expect(await itemsOf(anna), hasLength(25));
    expect(await listsOf(anna), hasLength(25));
    expect(await taskLogCount(), 25);
    expect(history, hasLength(100));

    // App beendet ohne Abmelden, Neustart: Die Sitzung steht lokal noch, die Hauptansicht öffnet die Dienste, der
    // Gateway spielt ihnen die Historie vor (Zeitleiste aus der lokalen Matrix-Datenbank).
    services.closeCalendar();
    await services.openCalendar();
    expect(await owner(), '$anna|$room');
    history.toList().forEach(mac.injectSignal);

    // Die erste Antwort des Servers: Sitzung ungültig. `AppRoot` baut ohne Sitzung auf.
    mac.endSessionByServer();
    await appRootWithoutSession();
    final ownerAfterWipe = await owner();

    // Ein ANDERES Konto meldet sich an und öffnet seine Familie.
    await loginBen();
    final ben = mac.userId!;
    expect(ben, isNot(anna));
    expect(await owner(), '$ben|${mac.family!.roomId}');

    final leftEvents = await eventsOf(anna);
    final leftItems = await itemsOf(anna);
    final leftLists = await listsOf(anna);
    final leftLog = await taskLogCount();
    final reason = 'Besitzer nach dem Löschen: $ownerAfterWipe; ${leftEvents.length} Termine von Anna: $leftEvents; '
        '${leftItems.length} Einkaufseinträge von Anna: $leftItems; ${leftLists.length} Aufgabenlisten von Anna: $leftLists; '
        '$leftLog Protokolleinträge';
    expect(ownerAfterWipe, isNull, reason: 'das Löschen lief (mit Besitzer) durch');
    expect(leftEvents, isEmpty, reason: reason);
    expect(leftItems, isEmpty, reason: reason);
    expect(leftLists, isEmpty, reason: reason);
    expect(leftLog, 0, reason: reason);
  });

  test('#604 Ferien und Urlaub: gespeicherte und noch wartende Einträge sind nach dem Kontowechsel weg', () async {
    await services.openCalendar();
    final store = SqlTimeOffStore(db);
    await services.calendar!.timeOff!.createLeave(from: DateTime.utc(2026, 12, 3), to: DateTime.utc(2026, 12, 4));
    for (var i = 0; i < 25; i++) {
      final t = holiday(id: timeOffId(100 + i), by: anna);
      mac.injectSignal(TimeOffSignal(anna, DateTime.utc(2026, 12, 1), TimeOffCodec.encode(t)));
    }
    expect(await store.all(), isNotEmpty, reason: 'Kontrolle');
    mac.endSessionByServer();
    await appRootWithoutSession();
    await loginBen();
    await services.calendar!.idle();
    expect(await store.all(), isEmpty);
  });

  test('#671 Gegenprobe: Sind die Warteschlangen beim Sitzungsende leer, bleibt nichts liegen', () async {
    final room = mac.family!.roomId;
    final history = <CalendarSignal>[];
    final recording = mac.calendarSignals.listen(history.add);
    addTearDown(recording.cancel);
    await services.openCalendar();
    final phone = await Peer.create(server, 'anna', 'geheim123', familyRoomId: room);
    final phoneShopping = await ShoppingPeer.create(server, 'anna', 'geheim123', familyRoomId: room);
    final phoneTasks = await TaskPeer.create(server, 'anna', 'geheim123', familyRoomId: room, moderators: <String>{anna});
    addTearDown(phone.dispose);
    addTearDown(phoneShopping.dispose);
    addTearDown(phoneTasks.dispose);
    await sendFromPhone(phone, phoneShopping, phoneTasks, 'Anna', 25);
    await settleMac();

    services.closeCalendar();
    await services.openCalendar();
    history.toList().forEach(mac.injectSignal);
    // Einziger Unterschied: Die Dienste haben die Historie verarbeitet, bevor die Sitzung endet.
    await settleMac();
    expect(await eventsOf(anna), hasLength(25));
    expect(await listsOf(anna), hasLength(25));

    mac.endSessionByServer();
    await appRootWithoutSession();
    expect(await owner(), isNull);
    expect(await eventsOf(anna), isEmpty, reason: 'das Löschen selbst arbeitet');
    await loginBen();

    expect(await eventsOf(anna), isEmpty);
    expect(await itemsOf(anna), isEmpty);
    expect(await listsOf(anna), isEmpty);
    expect(await taskLogCount(), 0);
  });

  // Hinweis 6 der Prüfung: Der Sendedurchlauf läuft über den Entprell-Timer, nicht über die Warteschlange; das Löschen
  // wartet nicht auf ihn. Ohne den Vermerk `_disposed` (Teil 1) sendete der alte Durchlauf weiter, sobald wieder eine
  // Sitzung steht: Annas zweiter privater Termin ginge mit Bens Sitzung in Bens privaten Raum.
  test('#671 Sitzung endet während eines Sendedurchlaufs: Ist das nächste Konto bereit, sendet der alte Durchlauf nichts mehr', () async {
    await services.openCalendar();
    final own = CalendarService(store: SqlEventStore(db), myUserId: anna);
    for (final title in <String>['Anna privat 1', 'Anna privat 2']) {
      await own.create(
        title: title,
        start: DateTime.utc(2026, 12, 3, 9),
        end: DateTime.utc(2026, 12, 3, 10),
        timeZone: 'Europe/Berlin',
        visibility: EventVisibility.private,
      );
    }
    final gate = mac.publishGate = Completer<void>();
    addTearDown(() {
      mac.publishGate = null;
      if (!gate.isCompleted) gate.complete();
    });
    final held = mac.heldPublishes;
    final attempts = mac.publishAttempts;
    final run = services.calendar!.sync.publishPending();
    for (var i = 0; i < 2000 && mac.heldPublishes == held; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(mac.heldPublishes, held + 1, reason: 'der erste Termin ist unterwegs');

    // Die Sitzung endet, `AppRoot` schließt und löscht; Ben meldet sich an (noch ohne Familie).
    mac.endSessionByServer();
    await appRootWithoutSession();
    expect(await owner(), isNull);
    await mac.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
    await mac.setUpSecurity();
    expect(mac.session, SessionState.ready);

    mac.publishGate = null;
    gate.complete();
    await run;
    expect(mac.publishAttempts, attempts + 1, reason: 'nach dem Schließen geht kein weiterer Termin hinaus');
    expect(await eventsOf(anna), isEmpty, reason: 'und nichts kehrt in die geleerte Ablage zurück');
  });
}

import 'dart:async';

import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/sync/anniversary_sync.dart';
import 'package:family_nexus/data/sync/avatar_photo_sync.dart';
import 'package:family_nexus/data/sync/calendar_sync.dart';
import 'package:family_nexus/data/sync/cash_book_sync.dart';
import 'package:family_nexus/data/sync/event_theme_sync.dart';
import 'package:family_nexus/data/sync/shopping_sync.dart';
import 'package:family_nexus/data/sync/task_sync.dart';
import 'package:family_nexus/data/sync/time_off_sync.dart';
import 'package:family_nexus/domain/anniversaries.dart';
import 'package:family_nexus/domain/anniversary_codec.dart';
import 'package:family_nexus/domain/anniversary_service.dart';
import 'package:family_nexus/domain/avatar_photo.dart';
import 'package:family_nexus/domain/avatar_photo_service.dart';
import 'package:family_nexus/domain/avatar_photo_store.dart';
import 'package:family_nexus/domain/book_policy.dart';
import 'package:family_nexus/domain/book_signal.dart';
import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/calendar_service.dart';
import 'package:family_nexus/domain/cash_book.dart';
import 'package:family_nexus/domain/cash_book_service.dart';
import 'package:family_nexus/domain/event_codec.dart';
import 'package:family_nexus/domain/event_theme_codec.dart';
import 'package:family_nexus/domain/event_theme_service.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/domain/shopping.dart';
import 'package:family_nexus/domain/tasks.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:family_nexus/domain/time_off_service.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/avatar_photo_fixtures.dart';
import '../support/cash_books.dart';
import '../support/fake_matrix.dart';
import '../support/memory_anniversary_store.dart';
import '../support/memory_avatar_photo_store.dart';
import '../support/memory_cash_book_store.dart';
import '../support/memory_event_store.dart';
import '../support/memory_event_theme_store.dart';
import '../support/memory_shopping_store.dart';
import '../support/memory_task_store.dart';
import '../support/memory_time_off_store.dart';

const String _me = '@anna:fake.test';
const String _ben = '@ben:fake.test';
const String _gone = '@weg:fake.test';
const String _room2 = '!zwei:fake.test';

int _ids = 0;
String _id() => '00000000-0000-4000-8000-${(++_ids).toString().padLeft(12, '0')}';

/// Avatar-Ablage, deren `photos()` der Test anhalten kann (Lesen in `_pruneMembers`).
class _HoldingPhotos extends MemoryAvatarPhotoStore {
  Completer<void>? gate;
  int held = 0;

  @override
  Future<List<StoredAvatarPhoto>> photos(String roomId) async {
    if (gate case final g?) {
      held++;
      await g.future;
    }
    return super.photos(roomId);
  }
}

/// #671, Teil 1: Ein geschlossener Dienst (`dispose()`) sendet und schreibt im Sendeweg nichts mehr. Der Sendedurchlauf
/// läuft über den Entprell-Timer, nicht über die Warteschlange; `AppServices.wipeAccountData` kann deshalb nicht auf ihn
/// warten. Je Klasse: Der Netzaufruf des ersten Eintrags wird gehalten, der Dienst geschlossen, der Aufruf kehrt zurück.
/// Der erste Eintrag ist dann gesendet und als gesendet markiert (bewusst: reines `UPDATE`), der zweite wird weder
/// gesendet noch markiert. Ohne Teil 1 geht der zweite hinaus.
void main() {
  setUpAll(TimeZones.ensureInitialized);

  late FakeMatrixServer server;
  late FakeMatrixGateway gateway;
  late FakeRoom room;

  setUp(() async {
    server = FakeMatrixServer()
      ..addAccount('anna', 'pw1', displayName: 'Anna')
      ..addAccount('ben', 'pw2', displayName: 'Ben');
    gateway = server.newDevice();
    await gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'anna', password: 'pw1');
    await gateway.createFamily('Familie');
    room = gateway.familyRoom!;
  });

  int sent(String type) => server.log.where((e) => e.type == type).length;

  /// Wartet, bis [reached] gilt (der Durchlauf steht am gehaltenen Aufruf).
  Future<void> until(bool Function() reached) async {
    for (var i = 0; i < 500 && !reached(); i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(reached(), isTrue, reason: 'der Sendedurchlauf hat den gehaltenen Aufruf nicht erreicht');
  }

  /// Startet [publish], hält den ersten Sendeaufruf, schließt mit [dispose] und lässt den Aufruf zurückkehren.
  Future<void> disposeDuringFirstSend(Future<void> Function() publish, void Function() dispose) async {
    final gate = gateway.publishGate = Completer<void>();
    final before = gateway.heldPublishes;
    final run = publish();
    await until(() => gateway.heldPublishes == before + 1);
    dispose();
    gateway.publishGate = null; // spätere Aufrufe hält nichts mehr auf
    gate.complete();
    await run;
    expect(gateway.heldPublishes, before + 1, reason: 'nur der erste Aufruf lief');
  }

  /// Nach `dispose()`: `kick()` legt keinen Timer an, `publishPending()` sendet nichts. [calls] zählt die Sendeaufrufe.
  Future<void> expectClosed({required void Function() kick, required Future<void> Function() publish, required int Function() calls}) async {
    final before = calls();
    kick();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(calls(), before, reason: 'kick() nach dispose legt keinen Timer an');
    await publish();
    expect(calls(), before, reason: 'publishPending() nach dispose sendet nichts');
  }

  group('Einkaufszettel', () {
    test('dispose während des Sendens: der zweite Eintrag wird nicht gesendet und nicht markiert; start() hebt den Vermerk auf', () async {
      final store = MemoryShoppingStore();
      final service = ShoppingService(store: store, myUserId: _me, idGenerator: _id);
      final sync = ShoppingSync(gateway: gateway, service: service, store: store, retryInterval: const Duration(hours: 1));
      addTearDown(sync.dispose);
      await service.add('Milch');
      await service.add('Brot');
      sync.start(familyRoom: room.id);

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(ShoppingCodec.type), 1, reason: 'der laufende Aufruf ist gesendet');
      expect(gateway.publishAttempts, 1, reason: 'der zweite Eintrag geht nicht hinaus');
      expect(await store.pendingPublish(), hasLength(1), reason: 'der erste ist markiert, der zweite nicht');

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.publishAttempts);

      sync.start(familyRoom: room.id);
      await sync.publishPending();
      expect(sent(ShoppingCodec.type), 2, reason: 'nach start() sendet der Dienst wieder');
      expect(await store.pendingPublish(), isEmpty);
    });
  });

  group('Aufgaben', () {
    late MemoryTaskStore store;
    late TaskService service;
    late TaskSync sync;

    setUp(() {
      store = MemoryTaskStore();
      service = TaskService(store: store, myUserId: _me, isModerator: (id) => id == _me, clock: () => server.now(), idGenerator: _id);
      sync = TaskSync(gateway: gateway, service: service, store: store, retryInterval: const Duration(hours: 1));
      addTearDown(sync.dispose);
    });

    Future<TaskList> list(String title) => service.createList(
          title: title,
          assignee: _me,
          interval: TaskInterval.daily,
          timeZone: 'Europe/Berlin',
          items: <String>['Eins', 'Zwei'],
        );

    test('dispose während des Sendens: die zweite Liste wird nicht gesendet und nicht markiert', () async {
      await list('Haushalt');
      await list('Garten');
      sync.start(familyRoom: room.id);

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(TaskCodec.listType), 1);
      expect(gateway.publishAttempts, 1);
      expect(await store.pendingLists(), hasLength(1));

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.publishAttempts);
    });

    test('dispose während des Sendens eines Protokolleintrags: der zweite wird nicht gesendet und nicht markiert', () async {
      final l = await list('Haushalt');
      sync.start(familyRoom: room.id);
      await sync.publishPending();
      expect(await store.pendingLists(), isEmpty);
      await service.complete(l.id, l.items[0].id);
      await service.complete(l.id, l.items[1].id);
      expect(await store.pendingLog(), hasLength(2));

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(TaskCodec.logType), 1);
      expect(await store.pendingLog(), hasLength(1));
    });
  });

  group('Kalender-Themen', () {
    test('dispose während des Sendens: das zweite Thema wird nicht gesendet und nicht markiert', () async {
      final store = MemoryEventThemeStore();
      final service = EventThemeService(store: store, myUserId: _me, isModerator: (id) => id == _me, clock: () => server.now(), idGenerator: _id);
      final sync = EventThemeSync(gateway: gateway, service: service, store: store, retryInterval: const Duration(hours: 1));
      addTearDown(sync.dispose);
      await service.create(name: 'Schule', colorIndex: 2);
      await service.create(name: 'Sport', colorIndex: 4);
      sync.start(familyRoom: room.id);

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(EventThemeCodec.type), 1);
      expect(gateway.publishAttempts, 1);
      expect(await store.pending(), hasLength(1));

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.publishAttempts);

      sync.start(familyRoom: room.id);
      await sync.publishPending();
      expect(sent(EventThemeCodec.type), 2);
    });
  });

  group('Geburts- und Gedenktage', () {
    test('dispose während des Sendens: der zweite Eintrag wird nicht gesendet und nicht markiert', () async {
      final store = MemoryAnniversaryStore();
      final service = AnniversaryService(
        store: store,
        myUserId: _me,
        today: () {
          final n = server.now().toUtc();
          return DateTime.utc(n.year, n.month, n.day);
        },
        clock: () => server.now(),
        idGenerator: _id,
      );
      final sync = AnniversarySync(gateway: gateway, service: service, store: store, retryInterval: const Duration(hours: 1));
      addTearDown(sync.dispose);
      await service.create(name: 'Oma', birth: const AnniversaryDate(month: 3, day: 15, year: 1940));
      await service.create(name: 'Opa', birth: const AnniversaryDate(month: 7, day: 2, year: 1938));
      sync.start(familyRoom: room.id);

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(AnniversaryCodec.type), 1);
      expect(gateway.publishAttempts, 1);
      expect(await store.pending(), hasLength(1));

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.publishAttempts);

      sync.start(familyRoom: room.id);
      await sync.publishPending();
      expect(sent(AnniversaryCodec.type), 2);
    });
  });

  group('Ferien und Urlaub', () {
    test('dispose während des Sendens: der zweite Eintrag wird nicht gesendet und nicht markiert', () async {
      final store = MemoryTimeOffStore();
      final service = TimeOffService(
        store: store,
        myUserId: _me,
        roleOf: (_) => Role.moderator,
        today: () => DateTime.utc(2026, 7),
        clock: () => server.now(),
        idGenerator: _id,
      );
      final sync = TimeOffSync(gateway: gateway, service: service, store: store, retryInterval: const Duration(hours: 1));
      addTearDown(sync.dispose);
      await service.createLeave(from: DateTime.utc(2026, 7, 10), to: DateTime.utc(2026, 7, 12));
      await service.createHoliday(name: 'Sommer', from: DateTime.utc(2026, 7, 10), to: DateTime.utc(2026, 7, 12));
      sync.start(familyRoom: room.id);

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(TimeOffCodec.type), 1);
      expect(gateway.publishAttempts, 1);
      expect(await store.pending(), hasLength(1));

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.publishAttempts);

      sync.start(familyRoom: room.id);
      await sync.publishPending();
      expect(sent(TimeOffCodec.type), 2);
    });
  });

  group('Kalender', () {
    late MemoryEventStore store;
    late CalendarService service;
    late CalendarSync sync;
    late DateTime clock;

    setUp(() {
      clock = server.now();
      store = MemoryEventStore();
      service = CalendarService(store: store, myUserId: _me, clock: () => clock, idGenerator: _id, roleOf: (id) => id == _me ? Role.moderator : Role.member);
      sync = CalendarSync(gateway: gateway, service: service, store: store, clock: () => server.now(), retryInterval: const Duration(hours: 1));
      addTearDown(sync.dispose);
    });

    Future<CalendarEvent> event(String title, {EventVisibility visibility = EventVisibility.private, CalendarService? by}) => (by ?? service).create(
          title: title,
          start: DateTime.utc(2026, 11, 2, 9),
          end: DateTime.utc(2026, 11, 2, 10),
          timeZone: 'Europe/Berlin',
          visibility: visibility,
        );

    test('dispose während des Sendens: der zweite Termin wird nicht gesendet und nicht markiert', () async {
      await event('Arzt');
      await event('Friseur');
      sync.start(familyRoom: room.id);

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(EventCodec.privateType), 1);
      expect(gateway.publishAttempts, 1);
      expect(await store.pendingPublish(), hasLength(1));

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.publishAttempts);

      sync.start(familyRoom: room.id);
      await sync.publishPending();
      expect(sent(EventCodec.privateType), 2);
    });

    test('dispose während des Sendens: eine liegen gebliebene Moderatorfassung wird nicht neu gestempelt (kein store.put) und nicht gesendet', () async {
      final now = server.now();
      // Eigener Termin, älter als die Moderatorfassung: Er geht zuerst hinaus (Reihenfolge nach `updatedAt`).
      clock = now.subtract(const Duration(days: 3));
      await event('Arzt');
      // Bens geteilter Termin, bekannt und gesendet; Anna ändert ihn als Moderatorin, die Fassung bleibt zwei Tage liegen.
      final bens = await event('Elternabend', visibility: EventVisibility.shared, by: CalendarService(store: store, myUserId: _ben, clock: () => clock, idGenerator: _id));
      await store.markPublished(bens.id, bens.version);
      clock = now.subtract(const Duration(days: 2));
      final edited = await service.update(bens.copyWith(title: 'Elternabend 19 Uhr'));
      expect(edited.editorId, _me);
      expect((await store.pendingPublish()).map((e) => e.title), unorderedEquals(<String>['Arzt', 'Elternabend 19 Uhr']));
      sync.start(familyRoom: room.id);

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(EventCodec.privateType), 1, reason: 'der eigene Termin war unterwegs');
      expect(sent(EventCodec.sharedType), 0, reason: 'die Moderatorfassung geht nicht hinaus');
      expect((await store.get(bens.id))!.updatedAt, edited.updatedAt, reason: 'kein store.put nach dispose');
      expect((await store.pendingPublish()).single.id, bens.id);
    });

    test('dispose während des Sendens einer Zusage: die zweite wird nicht gesendet und nicht markiert', () async {
      final a = await event('Elternabend', visibility: EventVisibility.shared);
      final b = await event('Sommerfest', visibility: EventVisibility.shared);
      sync.start(familyRoom: room.id);
      await sync.publishPending();
      expect(await store.pendingPublish(), isEmpty);
      await sync.respond(a.id, RsvpStatus.accepted);
      await sync.respond(b.id, RsvpStatus.declined);
      expect(await store.pendingRsvps(_me), hasLength(2));

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(EventCodec.rsvpType), 1);
      expect(await store.pendingRsvps(_me), hasLength(1));
    });
  });

  group('Avatar-Fotos', () {
    late _HoldingPhotos store;
    late AvatarPhotoService service;
    late AvatarPhotoSync sync;

    setUp(() {
      server.addMember(room, _ben);
      store = _HoldingPhotos();
      service = AvatarPhotoService(
        store: store,
        roomId: room.id,
        myUserId: _me,
        isModerator: (id) => id == _me,
        isMember: (id) => gateway.family?.member(id)?.status == MemberStatus.joined,
        clock: () => server.now(),
        idGenerator: _id,
      );
      sync = AvatarPhotoSync(gateway: gateway, service: service, store: store, enabled: true, retryInterval: const Duration(hours: 1));
      addTearDown(sync.dispose);
    });

    AvatarPhoto photoOf(String owner) => AvatarPhoto(
          owner: owner,
          id: _id(),
          createdAt: server.now().millisecondsSinceEpoch,
          cleared: false,
          width: 64,
          height: 48,
          bytes: jpegBytes(),
        );

    test('dispose während des Sendens des Fotos: das Zurücksetzen wird nicht gesendet und nicht markiert', () async {
      await store.putPhoto(room.id, StoredAvatarPhoto(photo: photoOf(_ben), eventId: r'$ben1', published: true));
      await service.setOwn(jpegBytes());
      await service.reset(_ben);
      expect(await store.pendingPhotos(room.id), hasLength(1));
      expect(await store.pendingResets(room.id), hasLength(1));
      sync.start();

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(sent(AvatarPhotoCodec.type), 1, reason: 'das Foto war unterwegs');
      expect(await store.pendingPhotos(room.id), isEmpty, reason: 'und ist als gesendet markiert');
      expect(sent(AvatarResetCodec.type), 0);
      expect(await store.pendingResets(room.id), hasLength(1));

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.publishAttempts);

      sync.start();
      await sync.publishPending();
      expect(sent(AvatarResetCodec.type), 1, reason: 'nach start() sendet der Dienst wieder');
    });

    test('dispose während des Schwärzens: die zweite frühere Kopie wird nicht geschwärzt', () async {
      await store.putPhoto(
        room.id,
        StoredAvatarPhoto(photo: photoOf(_me), eventId: r'$a3', published: true, redactIds: const <String>[r'$a1', r'$a2']),
      );
      sync.start();

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(gateway.redactedEvents, <String>[r'$a1']);
      expect((await store.redactQueue(room.id)).single.redactIds, <String>[r'$a2']);
    });

    test('dispose während des Lesens in _pruneMembers: die Zeile eines früheren Mitglieds wird nicht mehr entfernt', () async {
      await store.putPhoto(room.id, StoredAvatarPhoto(photo: photoOf(_gone), eventId: r'$weg1', published: true));
      sync.start();
      final gate = store.gate = Completer<void>();
      final run = sync.publishPending();
      await until(() => store.held == 1);
      sync.dispose();
      store.gate = null;
      gate.complete();
      await run;
      expect(await store.photo(room.id, _gone), isNotNull, reason: 'nach dispose räumt der Sendeweg nichts mehr ab');

      sync.start();
      await sync.publishPending();
      expect(await store.photo(room.id, _gone), isNull, reason: 'Gegenprobe: ein offener Dienst räumt die Zeile ab');
    });
  });

  group('Kassenbuch', () {
    late MemoryCashBookStore store;
    late CashBookService service;
    late CashBookSync sync;
    late DateTime now;

    BookRoomInfo book([String roomId = kBookRoom]) => BookRoomInfo(roomId: roomId, creatorId: kBookOwner);

    setUp(() {
      now = DateTime.utc(2026, 11, 22, 12);
      store = MemoryCashBookStore();
      service = CashBookService(store: store, myUserId: kBookOwner, clock: () => now);
      sync = CashBookSync(
        gateway: gateway,
        service: service,
        store: store,
        familyRoom: room.id,
        enabled: true,
        retryInterval: const Duration(hours: 1),
        clock: () => now,
      );
      addTearDown(sync.dispose);
      gateway.fakeBooks = <BookRoomInfo>[book(), book(_room2)];
      gateway.knownMembers[kBookRoom] = <String>{kBookOwner, kBookMember};
    });

    BookSignal entrySignal(CashEntry e) => BookSignal(
          roomId: kBookRoom,
          creatorId: kBookOwner,
          kind: BookSignalKind.entry,
          sender: e.author,
          timestamp: now,
          content: CashBookCodec.encodeEntry(e),
        );

    test('dispose während des Sendens: die Metadaten des zweiten Buchs werden nicht gesendet und nicht markiert', () async {
      await store.putBook(bookMeta(), published: false);
      await store.putBook(bookMeta(room: _room2, title: 'Urlaub'), published: false);
      sync.start();

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(gateway.bookPublished, hasLength(1));
      expect(await store.pendingBooks(kBookOwner), hasLength(1));

      await expectClosed(kick: sync.kick, publish: sync.publishPending, calls: () => gateway.bookPublished.length);

      sync.start();
      await sync.publishPending();
      expect(gateway.bookPublished, hasLength(2), reason: 'nach start() sendet der Dienst wieder');
    });

    test('dispose während des Sendens der Metadaten: der Eintrag wird nicht neu gestempelt (restamp) und nicht gesendet', () async {
      await store.putBook(bookMeta(), published: false);
      final old = cashEntry(updatedAt: now.subtract(const Duration(days: 6)));
      await store.putEntry(kBookRoom, old, publishedVersion: 0);
      sync.start();

      await disposeDuringFirstSend(sync.publishPending, sync.dispose);
      expect(gateway.bookPublished.single.events.single.type, CashBookCodec.metaType, reason: 'nur die Metadaten waren unterwegs');
      expect(await store.pendingBooks(kBookOwner), isEmpty);
      expect((await store.getEntry(kBookRoom, kBookOwner, kEntryId1))!.updatedAt, old.updatedAt, reason: 'restamp schreibt nach dispose nicht');
      expect(await store.pending(kBookOwner), hasLength(1));
    });

    test('dispose während bookKnownMembers im Sendeweg: wartende Einträge gelangen nicht mehr in die Ablage', () async {
      await store.putBook(bookMeta());
      gateway.knownMembersError = const GatewayException(GatewayError.serverUnreachable);
      sync.start();
      await Future<void>.delayed(Duration.zero); // `Stream.multi` hängt den Zuhörer erst im nächsten Mikrotask an
      gateway
        ..injectBookSignal(entrySignal(cashEntry(author: kBookMember)))
        ..injectBookSignal(entrySignal(cashEntry(id: kEntryId2, author: kBookMember)));
      await Future<void>.delayed(Duration.zero);
      await sync.idle();
      expect(sync.heldCount, 2);
      gateway.knownMembersError = null;
      now = now.add(const Duration(seconds: 31));

      final gate = gateway.knownMembersGate = Completer<void>();
      final calls = gateway.knownMembersCalls;
      final run = sync.publishPending();
      await until(() => gateway.knownMembersCalls == calls + 1);
      sync.dispose();
      gateway.knownMembersGate = null;
      gate.complete();
      await run;
      expect(await store.entries(kBookRoom), isEmpty, reason: 'kein applyEntry nach dispose');
      expect(sync.heldCount, 2, reason: 'die Einträge warten weiter');
      expect(gateway.knownMembersCalls, calls + 1, reason: 'der zweite Wartende wird nicht mehr angefasst');
      expect(gateway.bookPublished, isEmpty);

      sync.start();
      await sync.publishPending();
      expect(await store.entries(kBookRoom), hasLength(2), reason: 'Gegenprobe: ein offener Dienst nimmt die Wartenden an');
    });
  });
}

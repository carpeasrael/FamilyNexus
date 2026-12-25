import 'dart:typed_data';

import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/sync/cash_book_receipts.dart';
import 'package:family_nexus/data/sync/cash_book_sync.dart';
import 'package:family_nexus/domain/book_policy.dart';
import 'package:family_nexus/domain/cash_book.dart';
import 'package:family_nexus/domain/cash_book_service.dart';
import 'package:family_nexus/domain/cash_receipt_check.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cash_books.dart';
import '../support/fake_matrix.dart';
import '../support/memory_cash_book_store.dart';

/// Ablage, die die Lesezugriffe des Aufräumens zählt (#681).
class _ReadStore extends MemoryCashBookStore {
  int entries_ = 0, pending_ = 0, keys = 0, gets = 0;

  /// Läuft während des nächsten passenden `getEntry` (Änderung, während das Aufräumen wartet).
  void Function(String id)? onGet;

  int get reads => entries_ + pending_ + keys + gets;

  void reset() => entries_ = pending_ = keys = gets = 0;

  @override
  Future<List<CashEntry>> entries(String roomId) {
    entries_++;
    return super.entries(roomId);
  }

  @override
  Future<List<({String roomId, CashEntry entry})>> pending(String author) {
    pending_++;
    return super.pending(author);
  }

  @override
  Future<Set<(String, String)>> pendingKeys(String author) {
    keys++;
    return super.pendingKeys(author);
  }

  @override
  Future<CashEntry?> getEntry(String roomId, String author, String id) {
    gets++;
    onGet?.call(id);
    return super.getEntry(roomId, author, id);
  }
}

/// #311, E-113 (Teil 3b): `CashBookReceipts` gegen den Gateway-Fake: Datei vor Eintrag, Aufräumen nach der
/// Veröffentlichung, Gegenlesen, Terminierung, Laden, Sperre.
void main() {
  late FakeMatrixServer server;
  late FakeMatrixGateway gw;
  late _ReadStore store;
  late CashBookService service;
  late CashBookReceipts receipts;
  var now = DateTime.utc(2026, 11, 22, 12);
  final jpeg = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 6]);

  Future<void> build({bool enabled = true}) async {
    server = FakeMatrixServer();
    server.addAccount('anna', 'pw1', displayName: 'Anna');
    gw = server.newDevice();
    await gw.login(server: ServerUrl.tryParse(server.host)!, username: 'anna', password: 'pw1');
    await gw.createFamily('Familie');
    store = _ReadStore();
    service = CashBookService(store: store, myUserId: kBookOwner, clock: () => now);
    receipts = CashBookReceipts(gateway: gw, service: service, store: store, enabled: enabled, clock: () => now);
    await store.putBook(bookMeta());
  }

  setUp(() async {
    now = DateTime.utc(2026, 11, 22, 12);
    await build();
  });

  tearDown(() => receipts.dispose());

  CashReceipt rcpt(String id) => CashReceipt(eventId: id, sha256: kHash, size: 1000);

  /// Eintrag als veröffentlicht markieren (wie der Sync nach dem Senden).
  Future<void> publishAll() async {
    for (final p in await store.pending(kBookOwner)) {
      await store.markPublished(p.roomId, p.entry.author, p.entry.id, p.entry.version);
    }
  }

  List<String> redacted() => <String>[for (final r in gw.redactedReceipts) r.eventId];

  group('Datei zuerst, dann Eintrag', () {
    test('createWithReceipt: Datei gesendet, Eintrag trägt Ereignis, Hash und Größe der Bytes', () async {
      final e = await receipts.createWithReceipt(kBookRoom, date: now, store: 'Edeka', amountCents: 1250, jpeg: jpeg);
      expect(gw.sentReceipts.single.bytes, jpeg);
      expect(e.receipt, CashReceipt(eventId: r'$receipt1', sha256: ReceiptCheck.sha256Hex(jpeg), size: jpeg.length));
      expect((await store.getEntry(kBookRoom, kBookOwner, e.id))!.receipt, e.receipt);
    });

    test('scheitert das Senden der Datei, entsteht kein Eintrag', () async {
      gw.sendReceiptError = const GatewayException(GatewayError.notAllowed);
      await expectLater(receipts.createWithReceipt(kBookRoom, date: now, store: 'Edeka', amountCents: 5, jpeg: jpeg), throwsA(isA<GatewayException>()));
      expect(await store.entries(kBookRoom), isEmpty);
      expect(receipts.jobCount, 0);
    });

    test('scheitert der Eintrag, wird die verwaiste Datei sofort fällig und geschwärzt; die Ausnahme geht weiter', () async {
      await expectLater(receipts.createWithReceipt(kBookRoom, date: now, store: 'Edeka', amountCents: -1, jpeg: jpeg), throwsA(isA<CashBookException>()));
      expect(gw.sentReceipts, hasLength(1));
      expect(receipts.jobCount, 1);
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$receipt1']);
      expect(receipts.jobCount, 0);
    });

    test('updateWithReceipt: neue Datei, neue Fassung; scheitert die Änderung, wird die neue Datei aufgeräumt', () async {
      final e = await receipts.createWithReceipt(kBookRoom, date: now, store: 'Edeka', amountCents: 1, jpeg: jpeg);
      final r2 = await receipts.updateWithReceipt(kBookRoom, e.copyWith(amountCents: 2), jpeg);
      expect(r2.version, 2);
      expect(r2.receipt!.eventId, r'$receipt2');
      await expectLater(receipts.updateWithReceipt(kBookRoom, r2.copyWith(amountCents: -5), jpeg), throwsA(isA<CashBookException>()));
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$receipt3'], reason: 'nur die verwaiste neue Datei sofort; die frühere wartet auf die Veröffentlichung');
    });
  });

  group('Aufräumen erst nach der Veröffentlichung', () {
    test('Ersetzen: die alte Datei bleibt, solange die neue Fassung wartet, und wird danach geschwärzt', () async {
      final e = await receipts.createWithReceipt(kBookRoom, date: now, store: 'Edeka', amountCents: 1, jpeg: jpeg);
      await publishAll();
      await receipts.updateWithReceipt(kBookRoom, e, jpeg);
      await receipts.flushCleanup();
      expect(redacted(), isEmpty, reason: 'neue Fassung nicht veröffentlicht: nicht schwärzen');
      expect(receipts.jobCount, 1);
      await publishAll();
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$receipt1']);
    });

    test('Löschen und Entfernen des Bons: ebenso erst nach der Veröffentlichung', () async {
      final a = await receipts.createWithReceipt(kBookRoom, date: now, store: 'A', amountCents: 1, jpeg: jpeg);
      final b = await receipts.createWithReceipt(kBookRoom, date: now, store: 'B', amountCents: 1, jpeg: jpeg);
      await publishAll();
      await service.delete(kBookRoom, a.id);
      await service.update(kBookRoom, b.copyWith(clearReceipt: true));
      await receipts.flushCleanup();
      expect(redacted(), isEmpty);
      await publishAll();
      await receipts.flushCleanup();
      expect(redacted(), unorderedEquals(<String>[r'$receipt1', r'$receipt2']));
    });

    test('das Warten zählt nicht als Fehlversuch: ein vorläufiger Fehler danach lässt den Auftrag bestehen', () async {
      final e = await receipts.createWithReceipt(kBookRoom, date: now, store: 'A', amountCents: 1, jpeg: jpeg);
      await service.delete(kBookRoom, e.id);
      for (var i = 0; i < CashBookReceipts.maxAttempts + 2; i++) {
        now = now.add(const Duration(hours: 1));
        await receipts.flushCleanup();
      }
      await publishAll();
      gw.redactReceiptHandler = (_, _) => const GatewayException(GatewayError.serverUnreachable);
      await receipts.flushCleanup();
      expect(receipts.jobCount, 1, reason: 'erst ein Fehlversuch, nicht neun');
    });

    test('Warten auf die Veröffentlichung zählt nicht als Fehlversuch und verwirft nie', () async {
      final e = await receipts.createWithReceipt(kBookRoom, date: now, store: 'A', amountCents: 1, jpeg: jpeg);
      await service.delete(kBookRoom, e.id);
      for (var i = 0; i < 20; i++) {
        now = now.add(const Duration(hours: 1));
        await receipts.flushCleanup();
      }
      expect(receipts.jobCount, 1);
      expect(redacted(), isEmpty);
      await publishAll();
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$receipt1']);
    });

    test('Gegenlesen: verweist noch ein Eintrag auf die Datei (A → B → A), wird sie nicht geschwärzt', () async {
      final e = await service.create(kBookRoom, date: now, store: 'A', amountCents: 1, receipt: rcpt(r'$A'));
      await publishAll();
      final b = await service.update(kBookRoom, e.copyWith(receipt: rcpt(r'$B')));
      await service.update(kBookRoom, b.copyWith(receipt: rcpt(r'$A')));
      await publishAll();
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$B'], reason: 'A wird wieder verwendet, nur B ist frei');
      expect(receipts.jobCount, 0, reason: 'der Auftrag für A ist nach dem Gegenlesen erledigt, nicht hängen geblieben');
    });

    test('der Eintrag ist lokal weg (Buch entfernt): der Auftrag entfällt ohne Schwärzen', () async {
      final e = await receipts.createWithReceipt(kBookRoom, date: now, store: 'A', amountCents: 1, jpeg: jpeg);
      await service.delete(kBookRoom, e.id);
      await store.deleteBook(kBookRoom);
      await receipts.flushCleanup();
      expect(receipts.jobCount, 0);
      expect(redacted(), isEmpty);
    });

    test('fremde Einträge, Empfang und restamp erzeugen nie einen Auftrag', () async {
      final foreign = cashEntry(author: kBookMember, receipt: rcpt(r'$f'));
      await service.applyEntry(kBookRoom, foreign);
      await service.applyEntry(kBookRoom, foreign.copyWith(version: 2, clearReceipt: true));
      expect(receipts.jobCount, 0);
    });

    test('derselbe Verweis wird nur einmal eingereiht', () async {
      final e = await service.create(kBookRoom, date: now, store: 'A', amountCents: 1, receipt: rcpt(r'$A'));
      final cleared = await service.update(kBookRoom, e.copyWith(clearReceipt: true));
      expect(receipts.jobCount, 1);
      final restored = await service.update(kBookRoom, cleared.copyWith(receipt: rcpt(r'$A')));
      await service.update(kBookRoom, restored.copyWith(clearReceipt: true));
      expect(receipts.jobCount, 1);
    });
  });

  group('Fehler und Terminierung', () {
    Future<void> orphan() async {
      await expectLater(receipts.createWithReceipt(kBookRoom, date: now, store: 'x', amountCents: -1, jpeg: jpeg), throwsA(isA<CashBookException>()));
    }

    test('dauerhafte Fehler (notAllowed, notFound, invalidInput) entfernen den Auftrag sofort', () async {
      for (final err in <GatewayError>[GatewayError.notAllowed, GatewayError.notFound, GatewayError.invalidInput]) {
        await orphan();
        gw.redactReceiptHandler = (_, _) => GatewayException(err);
        await receipts.flushCleanup();
        expect(receipts.jobCount, 0, reason: err.name);
      }
    });

    test('vorläufige Fehler: Backoff, erst nach Ablauf wieder, nach 8 Versuchen aufgegeben', () async {
      await orphan();
      var calls = 0;
      gw.redactReceiptHandler = (_, _) {
        calls++;
        return const GatewayException(GatewayError.serverUnreachable);
      };
      await receipts.flushCleanup();
      expect(calls, 1);
      expect(receipts.jobCount, 1);
      await receipts.flushCleanup();
      expect(calls, 1, reason: 'Backoff: noch nicht wieder dran');
      for (var i = 0; i < 20 && receipts.jobCount > 0; i++) {
        now = now.add(const Duration(hours: 1));
        await receipts.flushCleanup();
      }
      expect(calls, CashBookReceipts.maxAttempts);
      expect(receipts.jobCount, 0, reason: 'nach 8 vorläufigen Fehlversuchen aufgegeben');
    });

    test('ein späterer Erfolg nach vorläufigen Fehlern beendet den Auftrag', () async {
      await orphan();
      var n = 0;
      gw.redactReceiptHandler = (_, _) => ++n < 3 ? const GatewayException(GatewayError.serverUnreachable) : null;
      for (var i = 0; i < 6; i++) {
        now = now.add(const Duration(hours: 1));
        await receipts.flushCleanup();
      }
      expect(receipts.jobCount, 0);
      expect(redacted(), <String>[r'$receipt1']);
    });

    test('Gegenlesen: ein anderer Eintrag desselben Raums mit dem Verweis hält die Datei', () async {
      final a = await service.create(kBookRoom, date: now, store: 'A', amountCents: 1, receipt: rcpt(r'$X'));
      await service.create(kBookRoom, date: now, store: 'B', amountCents: 1, receipt: rcpt(r'$X'));
      await publishAll();
      await service.update(kBookRoom, a.copyWith(clearReceipt: true));
      await publishAll();
      await receipts.flushCleanup();
      expect(redacted(), isEmpty);
      expect(receipts.jobCount, 0);
    });

    test('derselbe Verweis in zwei Büchern ist zwei Aufträge (Schlüssel Raum und Ereignis)', () async {
      await store.putBook(bookMeta(room: '!zwei:fake.test'));
      final a = await service.create(kBookRoom, date: now, store: 'A', amountCents: 1, receipt: rcpt(r'$X'));
      final b = await service.create('!zwei:fake.test', date: now, store: 'B', amountCents: 1, receipt: rcpt(r'$X'));
      await service.delete(kBookRoom, a.id);
      await service.delete('!zwei:fake.test', b.id);
      expect(receipts.jobCount, 2);
    });

    test('der Rückruf kommt erst nach dem Speichern der neuen Fassung', () async {
      final e = await service.create(kBookRoom, date: now, store: 'A', amountCents: 1, receipt: rcpt(r'$X'));
      int? versionSeen;
      service.onReceiptReleased = (room, id, ev) async {
        versionSeen = (await store.getEntry(room, kBookOwner, id))!.version;
      };
      await service.update(kBookRoom, e.copyWith(clearReceipt: true));
      await pumpEventQueue();
      expect(versionSeen, 2);
    });

    test('Backoff wächst: 30 s, dann 60 s, dann 120 s', () async {
      await orphan();
      var calls = 0;
      gw.redactReceiptHandler = (_, _) {
        calls++;
        return const GatewayException(GatewayError.serverUnreachable);
      };
      await receipts.flushCleanup();
      expect(calls, 1);
      for (final (wait, expected) in <(int, int)>[(29, 1), (1, 2), (59, 2), (1, 3), (119, 3), (1, 4)]) {
        now = now.add(Duration(seconds: wait));
        await receipts.flushCleanup();
        expect(calls, expected, reason: '+${wait}s');
      }
    });

    test('zwei gleichzeitige Läufe schwärzen eine Datei nur einmal', () async {
      await orphan();
      await Future.wait<void>(<Future<void>>[receipts.flushCleanup(), receipts.flushCleanup()]);
      expect(redacted(), <String>[r'$receipt1']);
    });

    test('höchstens 100 Aufträge: der älteste fällt weg', () async {
      for (var i = 0; i < CashBookReceipts.maxJobs + 5; i++) {
        final e = await service.create(kBookRoom, date: now, store: 'A$i', amountCents: 1, receipt: rcpt('\$f$i'));
        await service.delete(kBookRoom, e.id);
      }
      expect(receipts.jobCount, CashBookReceipts.maxJobs);
      expect(CashBookReceipts.maxJobs, 100);
      expect(CashBookReceipts.maxAttempts, 8);
      await publishAll();
      await receipts.flushCleanup();
      expect(redacted(), isNot(contains(r'$f0')), reason: 'der älteste wurde verdrängt (FIFO)');
      expect(redacted(), isNot(contains(r'$f4')));
      expect(redacted(), contains(r'$f5'));
      expect(redacted(), contains('\$f${CashBookReceipts.maxJobs + 4}'));
    });

    test('ohne Sitzung, ersten Sync oder Familie wird nichts geschwärzt', () async {
      await orphan();
      gw.syncDone = false;
      await receipts.flushCleanup();
      expect(redacted(), isEmpty);
      gw.syncDone = true;
      await gw.logout();
      await receipts.flushCleanup();
      expect(redacted(), isEmpty);
      expect(receipts.jobCount, 1);
    });
  });

  group('load', () {
    test('Zustände des Gateways werden durchgereicht; Autor und Verweis des Eintrags gehen mit', () async {
      final e = cashEntry(author: kBookMember, receipt: rcpt(r'$bon'));
      late CashReceipt seen;
      late String seenAuthor;
      gw.loadReceiptHandler = (room, ev, r, a) {
        seen = r;
        seenAuthor = a;
        return BookReceiptLoad(BookReceiptStatus.ok, jpeg);
      };
      final l = await receipts.load(kBookRoom, e);
      expect(l.status, BookReceiptStatus.ok);
      expect(l.bytes, jpeg);
      expect(seen, e.receipt);
      expect(seenAuthor, kBookMember);
      for (final s in <BookReceiptStatus>[BookReceiptStatus.invalid, BookReceiptStatus.missing, BookReceiptStatus.unavailable]) {
        gw.loadReceiptHandler = (_, _, _, _) => BookReceiptLoad(s);
        expect((await receipts.load(kBookRoom, e)).status, s);
      }
    });

    test('ohne Bon oder bei Löschmarke: missing ohne Gateway-Zugriff; Ausnahme des Gateways: unavailable', () async {
      gw.bookCalls = 0;
      expect((await receipts.load(kBookRoom, cashEntry())).status, BookReceiptStatus.missing);
      expect((await receipts.load(kBookRoom, cashEntry(deleted: true, receipt: rcpt(r'$x')))).status, BookReceiptStatus.missing);
      expect(gw.bookCalls, 0);
      gw.loadReceiptHandler = (_, _, _, _) => throw const GatewayException(GatewayError.notAllowed);
      expect((await receipts.load(kBookRoom, cashEntry(receipt: rcpt(r'$x')))).status, BookReceiptStatus.unavailable);
    });
  });

  group('Sperre und Sync', () {
    test('gesperrt: kein Rückruf, kein Gateway-Zugriff, Methoden wirken nicht', () async {
      receipts.dispose();
      await build(enabled: false);
      expect(service.onReceiptReleased, isNull);
      gw.bookCalls = 0;
      await expectLater(receipts.createWithReceipt(kBookRoom, date: now, store: 'x', amountCents: 1, jpeg: jpeg), throwsA(isA<CashBookException>()));
      await expectLater(receipts.attach(kBookRoom, jpeg), throwsA(isA<CashBookException>()));
      expect((await receipts.load(kBookRoom, cashEntry(receipt: rcpt(r'$x')))).status, BookReceiptStatus.missing);
      await receipts.flushCleanup();
      expect(gw.bookCalls, 0);
      expect(gw.sentReceipts, isEmpty);
      expect(CashBookFlags.enabled, isTrue);
      expect(CashBookReceipts(gateway: gw, service: service, store: store).enabled, isTrue);
    });

    test('dispose löst den Rückruf', () {
      expect(service.onReceiptReleased, isNotNull);
      receipts.dispose();
      expect(service.onReceiptReleased, isNull);
    });

    test('Aufräumen auch im Sendedurchlauf allein und im Zeitgeber auch bei fehlgeschlagenem Senden', () async {
      gw.fakeBooks = <BookRoomInfo>[const BookRoomInfo(roomId: kBookRoom, creatorId: kBookOwner)];
      final sync = CashBookSync(
        gateway: gw,
        service: service,
        store: store,
        familyRoom: gw.familyRoom!.id,
        enabled: true,
        receipts: receipts,
        retryInterval: const Duration(hours: 1),
        clock: () => now,
      );
      await expectLater(receipts.createWithReceipt(kBookRoom, date: now, store: 'x', amountCents: -1, jpeg: jpeg), throwsA(isA<CashBookException>()));
      await sync.publishPending();
      expect(redacted(), <String>[r'$receipt1'], reason: 'Sendedurchlauf allein räumt auf');
      await expectLater(receipts.createWithReceipt(kBookRoom, date: now, store: 'x', amountCents: -1, jpeg: jpeg), throwsA(isA<CashBookException>()));
      await store.putEntry(kBookRoom, cashEntry(), publishedVersion: 0);
      gw.publishError = const GatewayException(GatewayError.serverUnreachable);
      await sync.tick();
      expect(redacted(), <String>[r'$receipt1', r'$receipt2'], reason: 'der Zeitgeber räumt auch auf, wenn das Senden scheitert');
      sync.dispose();
    });

    test('der Zeitgeber des Syncs arbeitet fällige Aufräumaufträge ab', () async {
      gw.fakeBooks = <BookRoomInfo>[const BookRoomInfo(roomId: kBookRoom, creatorId: kBookOwner)];
      final sync = CashBookSync(
        gateway: gw,
        service: service,
        store: store,
        familyRoom: gw.familyRoom!.id,
        enabled: true,
        receipts: receipts,
        retryInterval: const Duration(hours: 1),
        clock: () => now,
      );
      await expectLater(receipts.createWithReceipt(kBookRoom, date: now, store: 'x', amountCents: -1, jpeg: jpeg), throwsA(isA<CashBookException>()));
      await sync.tick();
      expect(redacted(), <String>[r'$receipt1']);
      sync.dispose();
    });
  });
  group('#681: Aufräumen liest nur bei fälligem Auftrag', () {
    Future<CashEntry> add(String name, String event) => service.create(kBookRoom, date: now, store: name, amountCents: 1, receipt: rcpt(event));

    test('kein fälliger Auftrag: kein Zugriff auf die Ablage', () async {
      final a = await add('A', r'$A');
      await publishAll();
      await service.update(kBookRoom, a.copyWith(clearReceipt: true));
      await publishAll();
      gw.redactReceiptHandler = (_, _) => const GatewayException(GatewayError.serverUnreachable);
      await receipts.flushCleanup();
      expect(receipts.jobCount, 1, reason: 'der Auftrag wartet auf seinen nächsten Versuch');
      store.reset();
      await receipts.flushCleanup();
      expect(store.reads, 0);
    });

    test('zwei Aufträge im selben Buch mit noch verwendeten Dateien: einmal gelesen, nie dekodiert gewartet', () async {
      final a = await add('A', r'$X');
      final b = await add('B', r'$Y');
      await add('C', r'$X');
      await add('D', r'$Y');
      await publishAll();
      await service.update(kBookRoom, a.copyWith(clearReceipt: true));
      await service.update(kBookRoom, b.copyWith(clearReceipt: true));
      await publishAll();
      store.reset();
      await receipts.flushCleanup();
      expect((store.entries_, store.pending_, store.keys), (1, 0, 1));
      expect(redacted(), isEmpty);
      expect(receipts.jobCount, 0);
    });

    test('während des Schwärzens fällt der letzte Verweis auf die zweite Datei: sie wird geschwärzt', () async {
      final a = await add('A', r'$X');
      final b = await add('B', r'$Y');
      final keeper = await add('Halter', r'$Y');
      await publishAll();
      await service.update(kBookRoom, a.copyWith(clearReceipt: true));
      await service.update(kBookRoom, b.copyWith(clearReceipt: true));
      await publishAll();
      gw.redactReceiptHandler = (_, event) {
        if (event == r'$X') {
          store.putEntry(kBookRoom, keeper.copyWith(clearReceipt: true, version: 2), publishedVersion: 2).ignore();
        }
        return null;
      };
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$X', r'$Y']);
    });

    test('während ein anderer Auftrag wartet, fällt ein Verweis: der alte Stand entscheidet nicht', () async {
      final a = await add('A', r'$X');
      final b = await add('B', r'$Z');
      final c = await add('C', r'$Y');
      await add('Halter X', r'$X');
      final keeperY = await add('Halter Y', r'$Y');
      await publishAll();
      await service.update(kBookRoom, a.copyWith(clearReceipt: true));
      await publishAll();
      await service.update(kBookRoom, b.copyWith(clearReceipt: true)); // bleibt unveröffentlicht und wartet
      final changed = await service.update(kBookRoom, c.copyWith(clearReceipt: true));
      await store.markPublished(kBookRoom, kBookOwner, changed.id, changed.version);
      // Reihenfolge der Aufträge: X (liest, bleibt), Z (wartet), Y.
      store.onGet = (id) {
        if (id == b.id) {
          store.putEntry(kBookRoom, keeperY.copyWith(clearReceipt: true, version: 2), publishedVersion: 2).ignore();
        }
      };
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$Y']);
      expect(receipts.jobCount, 1);
    });

    test('während des Schwärzens wird die zweite Datei wieder verwendet: sie bleibt', () async {
      final a = await add('A', r'$X');
      final b = await add('B', r'$Y');
      await publishAll();
      await service.update(kBookRoom, a.copyWith(clearReceipt: true));
      await service.update(kBookRoom, b.copyWith(clearReceipt: true));
      await publishAll();
      gw.redactReceiptHandler = (_, event) {
        if (event == r'$X') store.putEntry(kBookRoom, cashEntry(id: kEntryId2, receipt: rcpt(r'$Y')), publishedVersion: 1).ignore();
        return null;
      };
      await receipts.flushCleanup();
      expect(redacted(), <String>[r'$X']);
      expect(receipts.jobCount, 0);
    });
  });

}

import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/data/db/sql_cash_book_store.dart';
import 'package:family_nexus/data/db/sql_data_inventory.dart';
import 'package:family_nexus/domain/cash_book.dart';
import 'package:family_nexus/domain/cash_book_store.dart';
import 'package:family_nexus/domain/cash_month.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/cash_books.dart';
import '../support/memory_cash_book_store.dart';

/// #311, E-113: SQL-Ablage des Kassenbuchs und Migration 8.
void main() {
  late Database db;
  late SqlCashBookStore store;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations) {
      await m(db);
    }
    store = SqlCashBookStore(db);
  });

  tearDown(() => db.close());

  test('Migration 8: Tabellen und Schlüssel; der Bestand eines Standes mit Version 7 bleibt unverändert', () async {
    expect(AppDatabase.schemaVersion, 11);
    Future<List<String>> pk(String t) async => <String>[
          for (final c in (await db.rawQuery('PRAGMA table_info($t)')).where((c) => (c['pk']! as int) > 0).toList()
            ..sort((a, b) => (a['pk']! as int).compareTo(b['pk']! as int)))
            c['name']! as String,
        ];
    expect(await pk('cash_books'), <String>['room_id']);
    expect(await pk('cash_entries'), <String>['room_id', 'author', 'id']);

    // Leere und gefüllte Datenbank mit Stand 7: Zeilen anderer Tabellen überstehen die Migration 8.
    final old = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations.take(7)) {
      await m(old);
    }
    await old.insert('avatar_resets', <String, Object?>{'room_id': '!f:x', 'target': '@a:x', 'photo_id': 'p', 'photo_created_at': 1});
    await AppDatabase.migrations[7](old);
    expect(await old.query('avatar_resets'), hasLength(1));
    expect(await old.query('cash_books'), isEmpty);
    expect(await old.query('cash_entries'), isEmpty);
    await old.close();
  });

  test('Buch: speichern, lesen, überschreiben, vollständig-Marke, löschen mit Einträgen', () async {
    expect(await store.getBook(kBookRoom), isNull);
    await store.putBook(bookMeta());
    expect(await store.getBook(kBookRoom), bookMeta());
    await store.putBook(bookMeta(title: 'Neu', version: 2));
    expect((await store.books()).single.title, 'Neu');
    expect(await store.isComplete(kBookRoom), isFalse);
    await store.setComplete(kBookRoom, true);
    expect(await store.isComplete(kBookRoom), isTrue);
    await store.putEntry(kBookRoom, cashEntry());
    await store.deleteBook(kBookRoom);
    expect(await store.books(), isEmpty);
    expect(await store.entries(kBookRoom), isEmpty);
  });

  test('Eintrag: Schlüssel (Raum, Autor, ID), Rundlauf mit Bon, Zählung je Autor', () async {
    const receipt = CashReceipt(eventId: r'$abc:fake.test', sha256: kHash, size: 1234);
    await store.putEntry(kBookRoom, cashEntry(author: kBookOwner, store: 'Meiner', receipt: receipt));
    await store.putEntry(kBookRoom, cashEntry(author: kBookMember, store: 'Fremder'));
    await store.putEntry('!zwei:fake.test', cashEntry(author: kBookOwner, store: 'Anderes Buch'));
    expect((await store.getEntry(kBookRoom, kBookOwner, kEntryId1))!.receipt, receipt);
    expect((await store.getEntry(kBookRoom, kBookMember, kEntryId1))!.store, 'Fremder');
    expect(await store.entries(kBookRoom), hasLength(2));
    expect(await store.countByAuthor(kBookRoom, kBookOwner), 1);
    await store.putEntry(kBookRoom, cashEntry(author: kBookOwner, store: 'Meiner neu', version: 2));
    expect(await store.countByAuthor(kBookRoom, kBookOwner), 1, reason: 'überschreibt, legt nicht neu an');
    expect((await store.getEntry(kBookRoom, kBookOwner, kEntryId1))!.store, 'Meiner neu');
  });

  test('ausstehend, veröffentlicht, erneut vormerken (nur eigene, nicht gelöschte)', () async {
    await store.putEntry(kBookRoom, cashEntry(), publishedVersion: 0);
    await store.putEntry(kBookRoom, cashEntry(author: kBookMember), publishedVersion: 1);
    expect((await store.pending(kBookOwner)).single.entry.id, kEntryId1);
    expect(await store.pending(kBookMember), isEmpty);
    await store.markPublished(kBookRoom, kBookOwner, kEntryId1, 1);
    expect(await store.pending(kBookOwner), isEmpty);
    await store.markPublished(kBookRoom, kBookOwner, kEntryId1, 0); // nie rückwärts
    expect(await store.pending(kBookOwner), isEmpty);
  });

  test('requeueOwn setzt published auf 0: Version 1 gilt wieder als ausstehend', () async {
    await store.putEntry(kBookRoom, cashEntry(), publishedVersion: 1);
    expect(await store.pending(kBookOwner), isEmpty);
    await store.requeueOwn(kBookRoom, kBookOwner);
    expect((await store.pending(kBookOwner)).single.entry.version, 1);
    await store.putEntry(kBookRoom, cashEntry(version: 2).tombstone(DateTime.utc(2026, 11, 21)), publishedVersion: 3);
    await store.requeueOwn(kBookRoom, kBookOwner);
    expect(await store.pending(kBookOwner), isEmpty, reason: 'gelöschte Einträge werden nicht erneut gesendet');
  });

  test('requeueOwn berührt keine fremden Einträge desselben Buchs', () async {
    await store.putEntry(kBookRoom, cashEntry(author: kBookOwner), publishedVersion: 1);
    await store.putEntry(kBookRoom, cashEntry(author: kBookMember), publishedVersion: 1);
    await store.requeueOwn(kBookRoom, kBookOwner);
    expect((await store.pending(kBookOwner)).single.entry.author, kBookOwner);
    expect(await store.pending(kBookMember), isEmpty);
  });

  test('neuer Eintrag ohne publishedVersion gilt als ausstehend (published 0)', () async {
    await store.putEntry(kBookRoom, cashEntry());
    expect((await store.pending(kBookOwner)).single.entry.version, 1);
    await store.markPublished(kBookRoom, kBookOwner, kEntryId1, 1);
    expect(await store.pending(kBookOwner), isEmpty);
  });

  test('ohne publishedVersion bleibt der bisherige Wert (lokale Änderung wartet auf Senden)', () async {
    await store.putEntry(kBookRoom, cashEntry(), publishedVersion: 1);
    await store.putEntry(kBookRoom, cashEntry(version: 2, store: 'Rewe'));
    expect((await store.pending(kBookOwner)).single.entry.version, 2);
  });

  test('Datenübersicht kennt beide Tabellen', () {
    expect(SqlDataInventory.tables, containsAll(<String>['cash_books', 'cash_entries']));
  });

  test('wipe leert beide Tabellen', () async {
    await store.putBook(bookMeta());
    await store.putEntry(kBookRoom, cashEntry());
    await store.wipe();
    expect(await db.query('cash_books'), isEmpty);
    expect(await db.query('cash_entries'), isEmpty);
  });
  group('#681: Summen in SQL, Warteschlange, Migration 11', () {
    String id(int i) => '20000000-0000-4000-8000-${i.toString().padLeft(12, '0')}';

    /// Grenzfälle: Monats- und Jahreswechsel, Schalttag, Löschmarke, Betrag 0 und Höchstbetrag, fremdes Buch.
    List<CashEntry> corpus() => <CashEntry>[
          cashEntry(id: id(1), date: DateTime.utc(2028, 2, 1), cents: 1),
          cashEntry(id: id(2), date: DateTime.utc(2028, 2, 29), cents: 20),
          cashEntry(id: id(3), date: DateTime.utc(2028, 3, 1), cents: 300),
          cashEntry(id: id(4), date: DateTime.utc(2028, 12, 31), cents: 4000),
          cashEntry(id: id(5), date: DateTime.utc(2029, 1, 1), cents: 50000),
          cashEntry(id: id(6), date: DateTime.utc(2028, 2, 10), cents: 600000, deleted: true),
          cashEntry(id: id(7), date: DateTime.utc(2028, 2, 11), cents: 0),
          cashEntry(id: id(8), author: kBookMember, date: DateTime.utc(2028, 2, 12), cents: CashBookLimits.maxAmountCents),
        ];

    Future<void> fill(CashBookStore target) async {
      for (final e in corpus()) {
        await target.putEntry(kBookRoom, e, publishedVersion: e.version);
      }
      await target.putEntry('!zwei:fake.test', cashEntry(date: DateTime.utc(2028, 2, 5), cents: 7), publishedVersion: 1);
    }

    Future<void> insertRaw(String entryId, String data, {int published = 0}) => db.insert('cash_entries', <String, Object?>{
          'room_id': kBookRoom,
          'author': kBookOwner,
          'id': entryId,
          'version': 1,
          'deleted': 0,
          'published': published,
          'data': data,
        });

    test('Monats- und Jahressummen gleich CashTotals, auch gegen den Speicher-Store', () async {
      final memory = MemoryCashBookStore();
      await fill(store);
      await fill(memory);
      final all = await store.entries(kBookRoom);
      for (final (year, month) in <(int, int)>[(2028, 1), (2028, 2), (2028, 3), (2028, 12), (2029, 1), (2028, 0), (2028, 13)]) {
        final expected = CashTotals.month(all, year, month);
        expect(await store.monthTotal(kBookRoom, year, month), expected, reason: '$year-$month');
        expect(await memory.monthTotal(kBookRoom, year, month), expected, reason: '$year-$month (Speicher)');
      }
      for (final year in <int>[2027, 2028, 2029]) {
        expect(await store.yearTotal(kBookRoom, year), CashTotals.year(all, year), reason: '$year');
        expect(await memory.yearTotal(kBookRoom, year), CashTotals.year(all, year), reason: '$year (Speicher)');
      }
      expect(await store.monthTotal('!leer:fake.test', 2028, 2), 0);
    });

    test('entriesInMonth gleich CashMonth.entriesOf', () async {
      await fill(store);
      for (final m in <CashMonth>[const CashMonth(2028, 2), const CashMonth(2028, 12), const CashMonth(2029, 1)]) {
        expect(
          m.entriesOf(await store.entriesInMonth(kBookRoom, m.year, m.month)),
          m.entriesOf(await store.entries(kBookRoom)),
          reason: '$m',
        );
      }
      expect(await store.entriesInMonth(kBookRoom, 2028, 13), isEmpty);
    });

    test('entriesInMonth liefert genau die nicht gelöschten Zeilen des Monats', () async {
      await fill(store);
      Future<Set<String>> ids(int year, int month) async => <String>{for (final e in await store.entriesInMonth(kBookRoom, year, month)) e.id};
      // Februar: ohne die Löschmarke (6) und ohne den 1. März (3).
      expect(await ids(2028, 2), <String>{id(1), id(2), id(7), id(8)});
      expect(await ids(2028, 12), <String>{id(4)});
    });

    test('putEntry hält die Spalten bei Neuanlage und Änderung aktuell', () async {
      await store.putEntry(kBookRoom, cashEntry(date: DateTime.utc(2026, 11, 20), cents: 100));
      await store.putEntry(kBookRoom, cashEntry(date: DateTime.utc(2026, 12, 3), cents: 250, version: 2));
      final row = (await db.query('cash_entries')).single;
      expect((row['day'], row['amount_cents']), ('2026-12-03', 250));
      expect(await store.monthTotal(kBookRoom, 2026, 11), 0);
      expect(await store.monthTotal(kBookRoom, 2026, 12), 250);
    });

    test('pendingCounts und pendingKeys folgen pending(), auch mit einer nicht lesbaren wartenden Zeile', () async {
      await store.putEntry(kBookRoom, cashEntry(id: id(1)), publishedVersion: 0);
      await store.putEntry(kBookRoom, cashEntry(id: id(2), deleted: true), publishedVersion: 0);
      await store.putEntry(kBookRoom, cashEntry(id: id(3)), publishedVersion: 1);
      await store.putEntry('!zwei:fake.test', cashEntry(id: id(4)), publishedVersion: 0);
      await store.putEntry(kBookRoom, cashEntry(id: id(5), author: kBookMember), publishedVersion: 0);
      await insertRaw(id(9), 'kein json');
      final pending = await store.pending(kBookOwner);
      expect(await store.pendingKeys(kBookOwner), <(String, String)>{for (final p in pending) (p.roomId, p.entry.id)});
      expect(await store.pendingCounts(kBookOwner), <String, int>{kBookRoom: 2, '!zwei:fake.test': 1});
    });

    test('requeueOwn liefert die Zahl der neu wartenden Einträge', () async {
      await store.putEntry(kBookRoom, cashEntry(id: id(1)), publishedVersion: 1);
      await store.putEntry(kBookRoom, cashEntry(id: id(2)), publishedVersion: 0);
      await store.putEntry(kBookRoom, cashEntry(id: id(3), deleted: true), publishedVersion: 1);
      await store.putEntry(kBookRoom, cashEntry(id: id(4), author: kBookMember), publishedVersion: 1);
      expect(await store.requeueOwn(kBookRoom, kBookOwner), 1);
      expect(await store.requeueOwn(kBookRoom, kBookOwner), 0);
      expect(await store.pending(kBookOwner), hasLength(2));
    });

    test('requeueOwn zählt eine nicht lesbare Zeile nicht', () async {
      await insertRaw(id(9), 'kein json', published: 1);
      expect(await store.requeueOwn(kBookRoom, kBookOwner), 0);
    });

    test('Migration 11 auf leerer Tabelle', () async {
      final empty = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
      addTearDown(empty.close);
      for (final m in AppDatabase.migrations) {
        await m(empty);
      }
      expect(await empty.query('cash_entries'), isEmpty);
    });

    test('gleiche ID zweier Autoren: die Reihenfolge des Monats hängt nicht von der Eingabe ab', () {
      final mine = cashEntry(id: id(1));
      final other = cashEntry(id: id(1), author: kBookMember);
      const month = CashMonth(2026, 11);
      expect(month.entriesOf(<CashEntry>[mine, other]), month.entriesOf(<CashEntry>[other, mine]));
    });

    test('Abfragepläne: Summe aus dem Index allein, Warteschlange über den Teilindex', () async {
      Future<String> plan(String sql, List<Object?> args) async =>
          (await db.rawQuery('EXPLAIN QUERY PLAN $sql', args)).map((r) => r['detail']).join(' | ');
      final sum = await plan(
        'SELECT COALESCE(SUM(amount_cents), 0) FROM cash_entries WHERE room_id = ? AND deleted = 0 AND day >= ? AND day < ?',
        <Object?>[kBookRoom, '2026-11-01', '2026-12-01'],
      );
      expect(sum, allOf(contains('COVERING INDEX'), contains('cash_entries_day')));
      for (final sql in <String>[
        'SELECT * FROM cash_entries WHERE ${SqlCashBookStore.pendingWhere}',
        'SELECT room_id, COUNT(*) FROM cash_entries WHERE ${SqlCashBookStore.waitingWhere} GROUP BY room_id',
        'SELECT room_id, id FROM cash_entries WHERE ${SqlCashBookStore.waitingWhere}',
      ]) {
        expect(await plan(sql, <Object?>[kBookOwner]), contains('cash_entries_pending'), reason: sql);
      }
    });

    test('Migration 11 über onUpgrade: Spalten gefüllt, kaputte Zeilen leer, mehr als eine Seite, Summen gleich', () async {
      final dir = await Directory.systemTemp.createTemp('fn681');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/m.db';
      // Wie in `AppDatabase.openWithKey`; dessen Öffnen braucht SQLCipher und läuft hier nicht.
      Future<Database> open(int version) => databaseFactoryFfi.openDatabase(
            path,
            options: OpenDatabaseOptions(
              version: version,
              onCreate: (d, v) async {
                for (var i = 0; i < v; i++) {
                  await AppDatabase.migrations[i](d);
                }
              },
              onUpgrade: (d, from, to) async {
                for (var i = from; i < to; i++) {
                  await AppDatabase.migrations[i](d);
                }
              },
            ),
          );

      final old = await open(10);
      Future<void> put(String entryId, String data, {int deleted = 0}) => old.insert('cash_entries', <String, Object?>{
            'room_id': kBookRoom,
            'author': kBookOwner,
            'id': entryId,
            'version': 1,
            'deleted': deleted,
            'published': 1,
            'data': data,
          });
      for (var i = 0; i < 1201; i++) {
        await put(id(i), json.encode(CashBookCodec.encodeStored(cashEntry(id: id(i), cents: i))));
      }
      // Wartende Löschmarke in einem zweiten Buch: auch sie bekommt `day` und zählt weiter als wartend.
      await old.insert('cash_entries', <String, Object?>{
        'room_id': '!zwei:fake.test',
        'author': kBookOwner,
        'id': id(6000),
        'version': 2,
        'deleted': 1,
        'published': 1,
        'data': json.encode(CashBookCodec.encodeStored(cashEntry(id: id(6000), version: 2, deleted: true))),
      });
      await put(id(5000), 'kein json');
      await put(id(5001), '{"v":1}');
      await put(id(5002), '[1]');
      final before = await old.query('cash_entries', columns: <String>['room_id', 'author', 'id', 'version', 'deleted', 'published', 'data'], orderBy: 'id');
      await old.close();

      final upgraded = await open(11);
      addTearDown(upgraded.close);
      expect(
        await upgraded.query('cash_entries', columns: <String>['room_id', 'author', 'id', 'version', 'deleted', 'published', 'data'], orderBy: 'id'),
        before,
      );
      final broken = await upgraded.query('cash_entries', where: "day = ''", orderBy: 'id');
      expect(broken.map((r) => r['id']), <String>[id(5000), id(5001), id(5002)]);
      expect(broken.map((r) => r['amount_cents']), everyElement(0));
      final migrated = SqlCashBookStore(upgraded);
      expect(await migrated.monthTotal(kBookRoom, 2026, 11), 1200 * 1201 ~/ 2);
      expect(await migrated.pendingCounts(kBookOwner), <String, int>{'!zwei:fake.test': 1});
      expect(await migrated.monthTotal('!zwei:fake.test', 2026, 11), 0);
      expect(await migrated.monthTotal(kBookRoom, 2026, 11), CashTotals.month(await migrated.entries(kBookRoom), 2026, 11));
    });
  });

}

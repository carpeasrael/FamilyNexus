import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../core/app_log.dart';
import '../../domain/cash_book.dart';
import '../../domain/cash_book_store.dart';

/// [CashBookStore] auf der verschlüsselten SQLCipher-Datenbank (#311, E-113).
class SqlCashBookStore implements CashBookStore {
  SqlCashBookStore(this._db);
  final Database _db;

  CashBookMeta _meta(Map<String, Object?> r) => CashBookMeta(
        roomId: r['room_id']! as String,
        title: r['title']! as String,
        currency: r['currency']! as String,
        owner: r['owner']! as String,
        version: r['version']! as int,
      );

  CashEntry? _entry(Map<String, Object?> row) {
    try {
      final data = json.decode(row['data']! as String);
      if (data is! Map<String, Object?>) return null;
      final e = CashBookCodec.decodeEntry(data, sender: row['author']! as String);
      if (e == null) AppLog.w('store', 'Gespeicherter Kassenbuch-Eintrag ungültig');
      return e;
    } catch (e) {
      AppLog.e('store', 'Gespeicherter Kassenbuch-Eintrag nicht lesbar', e);
      return null;
    }
  }

  @override
  Future<CashBookMeta?> getBook(String roomId) async {
    final rows = await _db.query('cash_books', where: 'room_id = ?', whereArgs: <Object?>[roomId], limit: 1);
    return rows.isEmpty ? null : _meta(rows.first);
  }

  @override
  Future<List<CashBookMeta>> books() async => <CashBookMeta>[for (final r in await _db.query('cash_books')) _meta(r)];

  @override
  Future<void> putBook(CashBookMeta meta, {bool published = true}) => _db.insert(
        'cash_books',
        <String, Object?>{
          'room_id': meta.roomId,
          'title': meta.title,
          'currency': meta.currency,
          'owner': meta.owner,
          'version': meta.version,
          'published': published ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      ).then((_) {});

  @override
  Future<List<CashBookMeta>> pendingBooks(String owner) async => <CashBookMeta>[
        for (final r in await _db.query('cash_books', where: 'owner = ? AND published = 0 AND version >= 1', whereArgs: <Object?>[owner]))
          _meta(r),
      ];

  @override
  Future<void> markBookPublished(CashBookMeta sent) => _db.update(
        'cash_books',
        <String, Object?>{'published': 1},
        where: 'room_id = ? AND title = ? AND currency = ? AND version = ?',
        whereArgs: <Object?>[sent.roomId, sent.title, sent.currency, sent.version],
      ).then((_) {});

  @override
  Future<void> requeueBook(String roomId) => _db
      .update('cash_books', <String, Object?>{'published': 0}, where: 'room_id = ? AND version >= 1', whereArgs: <Object?>[roomId])
      .then((_) {});

  @override
  Future<void> deleteBook(String roomId) => _db.transaction((txn) async {
        await txn.delete('cash_entries', where: 'room_id = ?', whereArgs: <Object?>[roomId]);
        await txn.delete('cash_books', where: 'room_id = ?', whereArgs: <Object?>[roomId]);
      });

  @override
  Future<bool> isComplete(String roomId) async {
    final rows = await _db.query('cash_books', columns: <String>['complete'], where: 'room_id = ?', whereArgs: <Object?>[roomId], limit: 1);
    return rows.isNotEmpty && rows.first['complete'] == 1;
  }

  @override
  Future<void> setComplete(String roomId, bool complete) => _db
      .update('cash_books', <String, Object?>{'complete': complete ? 1 : 0}, where: 'room_id = ?', whereArgs: <Object?>[roomId])
      .then((_) {});

  @override
  Future<CashEntry?> getEntry(String roomId, String author, String id) async {
    final rows = await _db.query(
      'cash_entries',
      where: 'room_id = ? AND author = ? AND id = ?',
      whereArgs: <Object?>[roomId, author, id],
      limit: 1,
    );
    return rows.isEmpty ? null : _entry(rows.first);
  }

  @override
  Future<List<CashEntry>> entries(String roomId) async {
    final rows = await _db.query('cash_entries', where: 'room_id = ?', whereArgs: <Object?>[roomId]);
    return <CashEntry>[for (final r in rows) ?_entry(r)];
  }

  static String _firstDay(int year, int month) => '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-01';

  /// Grenzen `[von, bis)` eines Monats im Format der Spalte `day`; `null` bei ungültigem Monat.
  static (String, String)? _monthRange(int year, int month) => month < 1 || month > 12
      ? null
      : (_firstDay(year, month), month == 12 ? _firstDay(year + 1, 1) : _firstDay(year, month + 1));

  @override
  Future<List<CashEntry>> entriesInMonth(String roomId, int year, int month) async {
    final range = _monthRange(year, month);
    if (range == null) return const <CashEntry>[];
    final rows = await _db.query(
      'cash_entries',
      where: 'room_id = ? AND deleted = 0 AND day >= ? AND day < ?',
      whereArgs: <Object?>[roomId, range.$1, range.$2],
    );
    return <CashEntry>[for (final r in rows) ?_entry(r)];
  }

  Future<int> _sum(String roomId, (String, String) range) async =>
      Sqflite.firstIntValue(await _db.rawQuery(
        'SELECT COALESCE(SUM(amount_cents), 0) FROM cash_entries WHERE room_id = ? AND deleted = 0 AND day >= ? AND day < ?',
        <Object?>[roomId, range.$1, range.$2],
      )) ??
      0;

  @override
  Future<int> monthTotal(String roomId, int year, int month) async {
    final range = _monthRange(year, month);
    return range == null ? 0 : _sum(roomId, range);
  }

  @override
  Future<int> yearTotal(String roomId, int year) => _sum(roomId, (_firstDay(year, 1), _firstDay(year + 1, 1)));

  @override
  Future<int> countByAuthor(String roomId, String author) async =>
      Sqflite.firstIntValue(await _db.rawQuery(
        'SELECT COUNT(*) FROM cash_entries WHERE room_id = ? AND author = ?',
        <Object?>[roomId, author],
      )) ??
      0;

  @override
  Future<void> putEntry(String roomId, CashEntry entry, {int? publishedVersion}) => _db.transaction((txn) async {
        final stored = CashBookCodec.encodeStored(entry);
        final row = <String, Object?>{
          'room_id': roomId,
          'author': entry.author,
          'id': entry.id,
          'version': entry.version,
          'deleted': entry.deleted ? 1 : 0,
          'data': json.encode(stored),
          'day': stored['date'],
          'amount_cents': stored['amount_cents'],
        };
        final exists = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT COUNT(*) FROM cash_entries WHERE room_id = ? AND author = ? AND id = ?',
              <Object?>[roomId, entry.author, entry.id],
            )) ??
            0;
        if (exists == 0) {
          await txn.insert('cash_entries', <String, Object?>{...row, 'published': publishedVersion ?? 0});
        } else {
          await txn.update(
            'cash_entries',
            <String, Object?>{...row, 'published': ?publishedVersion},
            where: 'room_id = ? AND author = ? AND id = ?',
            whereArgs: <Object?>[roomId, entry.author, entry.id],
          );
        }
      });

  @override
  Future<List<({String roomId, CashEntry entry})>> pending(String author) async {
    final rows = await _db.query('cash_entries', where: pendingWhere, whereArgs: <Object?>[author]);
    return <({String roomId, CashEntry entry})>[
      for (final r in rows)
        if (_entry(r) case final e?) (roomId: r['room_id']! as String, entry: e),
    ];
  }

  @override
  Future<void> markPublished(String roomId, String author, String id, int version) => _db.rawUpdate(
        'UPDATE cash_entries SET published = ? WHERE room_id = ? AND author = ? AND id = ? AND published < ?',
        <Object?>[version, roomId, author, id, version],
      ).then((_) {});

  /// Bedingung der Warteschlange; `version > published` steht wörtlich so im Teilindex `cash_entries_pending`.
  @visibleForTesting
  static const String pendingWhere = 'author = ? AND version > published';

  /// Wie [pendingWhere]; `day <> ''` lässt wie [pending] die nicht auswertbaren Zeilen aus.
  @visibleForTesting
  static const String waitingWhere = "$pendingWhere AND day <> ''";

  @override
  Future<Map<String, int>> pendingCounts(String author) async => <String, int>{
        for (final r in await _db.rawQuery(
          'SELECT room_id, COUNT(*) AS n FROM cash_entries WHERE $waitingWhere GROUP BY room_id',
          <Object?>[author],
        ))
          r['room_id']! as String: r['n']! as int,
      };

  @override
  Future<Set<(String, String)>> pendingKeys(String author) async => <(String, String)>{
        for (final r in await _db.rawQuery('SELECT room_id, id FROM cash_entries WHERE $waitingWhere', <Object?>[author]))
          (r['room_id']! as String, r['id']! as String),
      };

  @override
  Future<int> requeueOwn(String roomId, String author) => _db.transaction((txn) async {
        final added = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT COUNT(*) FROM cash_entries '
              "WHERE room_id = ? AND author = ? AND deleted = 0 AND published >= version AND day <> ''",
              <Object?>[roomId, author],
            )) ??
            0;
        await txn.rawUpdate(
          'UPDATE cash_entries SET published = 0 WHERE room_id = ? AND author = ? AND deleted = 0',
          <Object?>[roomId, author],
        );
        return added;
      });

  @override
  Future<void> wipe() => _db.transaction((txn) async {
        await txn.delete('cash_entries');
        await txn.delete('cash_books');
      });
}

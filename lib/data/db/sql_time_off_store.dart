import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../core/app_log.dart';
import '../../domain/time_off.dart';
import '../../domain/time_off_codec.dart';
import '../../domain/time_off_store.dart';

/// [TimeOffStore] auf der verschlüsselten SQLCipher-Datenbank (#604, E-121).
class SqlTimeOffStore implements TimeOffStore {
  SqlTimeOffStore(this._db);
  final Database _db;

  static const String _key = 'kind = ? AND owner = ? AND id = ?';

  TimeOff? _decode(Map<String, Object?> row) {
    try {
      final data = json.decode(row['data']! as String);
      if (data is! Map<String, Object?>) return null;
      final t = TimeOffCodec.decode(data, sender: row['author']! as String);
      if (t == null) AppLog.w('store', 'Gespeicherter Ferien- oder Urlaubseintrag ungültig');
      return t;
    } catch (e) {
      AppLog.e('store', 'Gespeicherter Ferien- oder Urlaubseintrag nicht lesbar', e);
      return null;
    }
  }

  @override
  Future<TimeOff?> get(TimeOffKind kind, String owner, String id) async {
    final rows = await _db.query('time_off', where: _key, whereArgs: <Object?>[kind.name, owner, id], limit: 1);
    return rows.isEmpty ? null : _decode(rows.first);
  }

  @override
  Future<List<TimeOff>> all() async {
    final rows = await _db.query('time_off');
    return <TimeOff>[for (final r in rows) ?_decode(r)];
  }

  @override
  Future<({int inSpace, int ofKind})> counts(TimeOffKind kind, String owner) async {
    final row = (await _db.rawQuery(
      'SELECT COUNT(*) AS of_kind, COUNT(CASE WHEN owner = ? THEN 1 END) AS in_space FROM time_off WHERE kind = ?',
      <Object?>[owner, kind.name],
    ))
        .single;
    return (inSpace: row['in_space']! as int, ofKind: row['of_kind']! as int);
  }

  @override
  Future<void> put(TimeOff entry, {int? publishedVersion}) => _db.transaction((txn) async {
        final key = <Object?>[entry.kind.name, entry.owner, entry.id];
        final row = <String, Object?>{
          'version': entry.version,
          'deleted': entry.deleted ? 1 : 0,
          'author': entry.by,
          'data': json.encode(TimeOffCodec.encode(entry)),
        };
        final updated = await txn.update('time_off', <String, Object?>{...row, 'published': ?publishedVersion}, where: _key, whereArgs: key);
        if (updated > 0) return;
        await txn.insert('time_off', <String, Object?>{
          'kind': entry.kind.name,
          'owner': entry.owner,
          'id': entry.id,
          ...row,
          'published': publishedVersion ?? 0,
        });
      });

  @override
  Future<List<TimeOff>> pending() async {
    final rows = await _db.query('time_off', where: 'version > published');
    return <TimeOff>[for (final r in rows) ?_decode(r)];
  }

  @override
  Future<void> markPublished(TimeOff sent) => _db.rawUpdate(
        'UPDATE time_off SET published = ? WHERE $_key AND published < ? AND deleted = ?',
        <Object?>[sent.version, sent.kind.name, sent.owner, sent.id, sent.version, sent.deleted ? 1 : 0],
      );

  @override
  Future<void> requeueLastEditedBy(String userId) =>
      _db.rawUpdate('UPDATE time_off SET published = 0 WHERE author = ?', <Object?>[userId]);

  @override
  Future<void> wipe() async {
    await _db.delete('time_off');
  }
}

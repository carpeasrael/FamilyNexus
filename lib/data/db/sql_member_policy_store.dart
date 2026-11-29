import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../core/app_log.dart';
import '../../domain/member_policy.dart';
import '../../domain/member_policy_store.dart';

/// [MemberPolicyStore] auf der verschlüsselten SQLCipher-Datenbank (#119, K5, E-114).
class SqlMemberPolicyStore implements MemberPolicyStore {
  SqlMemberPolicyStore(this._db);
  final Database _db;

  MemberPolicy? _decode(Map<String, Object?> row) {
    final p = MemberPolicyCodec.fromStored(
      userId: row['target']! as String,
      contacts: row['contacts']! as String,
      version: row['version']! as int,
      updatedMs: row['updated_ms']! as int,
      sender: row['sender']! as String,
    );
    if (p == null) AppLog.w('store', 'Gespeicherte Sperre ungültig');
    return p;
  }

  @override
  Future<MemberPolicy?> get(String roomId, String target) async {
    final rows = await _db.query(
      'member_policies',
      where: 'room_id = ? AND target = ?',
      whereArgs: <Object?>[roomId, target],
      limit: 1,
    );
    return rows.isEmpty ? null : _decode(rows.first);
  }

  @override
  Future<List<MemberPolicy>> all(String roomId) async {
    final rows = await _db.query('member_policies', where: 'room_id = ?', whereArgs: <Object?>[roomId]);
    return <MemberPolicy>[for (final r in rows) ?_decode(r)];
  }

  @override
  Future<List<MemberPolicy>> forTarget(String target) async {
    final rows = await _db.query('member_policies', where: 'target = ?', whereArgs: <Object?>[target]);
    return <MemberPolicy>[for (final r in rows) ?_decode(r)];
  }

  @override
  Future<void> put(String roomId, MemberPolicy policy) => _db.insert('member_policies', <String, Object?>{
    'room_id': roomId,
    'target': policy.userId,
    'contacts': policy.blocked ? 'blocked' : 'allowed',
    'version': policy.version,
    'updated_ms': policy.tsMs,
    'sender': policy.sender,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> wipe() async {
    await _db.delete('member_policies');
  }

  @override
  Future<void> wipeExcept(String? roomId) async {
    if (roomId == null || roomId.isEmpty) {
      await _db.delete('member_policies');
      return;
    }
    await _db.delete('member_policies', where: 'room_id != ?', whereArgs: <Object?>[roomId]);
  }
}

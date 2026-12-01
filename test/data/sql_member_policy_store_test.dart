import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/data/db/sql_member_policy_store.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #119, K5 (E-114): SQLCipher-Ablage der Sperren durch Moderatoren, Migration 10.
void main() {
  late Database db;
  late SqlMemberPolicyStore store;
  const mod = '@mod:example.org';

  MemberPolicy p(String target, {bool blocked = true, int ver = 1, int ts = 1000}) =>
      MemberPolicy(userId: target, blocked: blocked, version: ver, updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true), sender: mod);

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations) {
      await m(db);
    }
    store = SqlMemberPolicyStore(db);
  });

  tearDown(() => db.close());

  test('Migration 10: Tabelle, Schlüssel (room_id, target); Bestand der Version 9 bleibt', () async {
    expect(AppDatabase.schemaVersion, 10);
    final info = await db.rawQuery('PRAGMA table_info(member_policies)');
    final pk = <String>[
      for (final col in info.where((x) => (x['pk']! as int) > 0).toList()..sort((a, b) => (a['pk']! as int).compareTo(b['pk']! as int))) col['name']! as String,
    ];
    expect(pk, <String>['room_id', 'target']);
    expect(info.map((r) => r['name']).toSet(), containsAll(<String>['room_id', 'target', 'contacts', 'version', 'updated_ms', 'sender']));

    final old = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations.take(9)) {
      await m(old);
    }
    await old.insert('contact_records', <String, Object?>{'rec': 'contact', 'id': '@c:x.org', 'version': 1, 'updated_ms': 1, 'deleted': 0, 'data': '{}'});
    await AppDatabase.migrations[9](old);
    expect(await old.query('contact_records'), hasLength(1));
    expect(await old.query('member_policies'), isEmpty);
    await old.close();
  });

  test('speichern, lesen, überschreiben; Schlüssel enthält den Raum', () async {
    expect(await store.get('!a:x.org', '@k:x.org'), isNull);
    await store.put('!a:x.org', p('@k:x.org'));
    await store.put('!b:x.org', p('@k:x.org', blocked: false, ver: 3));
    expect((await store.get('!a:x.org', '@k:x.org'))!.blocked, isTrue);
    expect((await store.get('!b:x.org', '@k:x.org'))!.version, 3);
    await store.put('!a:x.org', p('@k:x.org', ver: 2, ts: 5));
    final a = (await store.get('!a:x.org', '@k:x.org'))!;
    expect((a.version, a.tsMs, a.sender), (2, 5, mod));
    expect(await store.all('!a:x.org'), hasLength(1));
    expect(await store.forTarget('@k:x.org'), hasLength(2));
    expect(await store.forTarget('@anderer:x.org'), isEmpty);
  });

  test('ungültige Zeile wird übersprungen (nie geraten)', () async {
    await db.insert('member_policies', <String, Object?>{'room_id': '!a:x.org', 'target': '@k:x.org', 'contacts': 'kaputt', 'version': 1, 'updated_ms': 1, 'sender': mod});
    expect(await store.get('!a:x.org', '@k:x.org'), isNull);
    expect(await store.all('!a:x.org'), isEmpty);
  });

  test('wipe und wipeExcept', () async {
    await store.put('!a:x.org', p('@k:x.org'));
    await store.put('!b:x.org', p('@k:x.org'));
    await store.wipeExcept('!b:x.org');
    expect((await db.query('member_policies')).map((r) => r['room_id']), <Object?>['!b:x.org']);
    await store.wipeExcept('');
    expect(await db.query('member_policies'), isEmpty);
    await store.put('!a:x.org', p('@k:x.org'));
    await store.wipeExcept(null);
    expect(await db.query('member_policies'), isEmpty);
    await store.put('!a:x.org', p('@k:x.org'));
    await store.wipe();
    expect(await db.query('member_policies'), isEmpty);
  });

  test('die Ordnung überlebt einen Neustart der Datenbank (gleiche Datei neu geöffnet)', () async {
    await store.put('!a:x.org', p('@k:x.org', ver: 4, ts: 77));
    final again = SqlMemberPolicyStore(db);
    final s = (await again.get('!a:x.org', '@k:x.org'))!;
    expect((s.version, s.tsMs), (4, 77));
  });
}

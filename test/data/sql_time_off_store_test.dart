import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/data/db/sql_data_inventory.dart';
import 'package:family_nexus/data/db/sql_time_off_store.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_service.dart';
import 'package:family_nexus/domain/time_off_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/memory_time_off_store.dart';
import '../support/time_off_fixtures.dart';

/// #604, E-121: Ablage und Migration 12. Die Verträge des Ports gelten für die SQL- und die Speicher-Ablage der Tests gleich.
void main() {
  setUpAll(sqfliteFfiInit);

  Future<Database> openEmpty() => databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));

  Future<Database> openCurrent() async {
    final db = await openEmpty();
    for (final m in AppDatabase.migrations) {
      await m(db);
    }
    return db;
  }

  group('Migration 12', () {
    test('Stand 11 mit Bestand: Tabelle und Primärschlüssel kommen dazu, der Bestand bleibt', () async {
      expect(AppDatabase.schemaVersion, 12);
      final db = await openEmpty();
      addTearDown(db.close);
      for (final m in AppDatabase.migrations.take(11)) {
        await m(db);
      }
      const person = <String, Object?>{'id': 'an1', 'version': 1, 'published': 1, 'deleted': 0, 'author': timeOffAnna, 'data': '{}'};
      const entry = <String, Object?>{
        'room_id': '!b:fake.test',
        'author': timeOffAnna,
        'id': 'c1',
        'version': 1,
        'published': 0,
        'deleted': 0,
        'data': '{}',
        'day': '2026-07-01',
        'amount_cents': 1250,
      };
      await db.insert('anniversaries', person);
      await db.insert('cash_entries', entry);
      // Wie `onUpgrade`: von 11 auf den heutigen Stand.
      for (var i = 11; i < AppDatabase.schemaVersion; i++) {
        await AppDatabase.migrations[i](db);
      }
      expect((await db.query('anniversaries')).single, person);
      expect((await db.query('cash_entries')).single, entry);
      final cols = await db.rawQuery('PRAGMA table_info(time_off)');
      expect(cols.map((c) => c['name']).toSet(), <String>{'kind', 'owner', 'id', 'version', 'published', 'deleted', 'author', 'data'});
      final key = cols.where((c) => c['pk'] != 0).toList()..sort((a, b) => (a['pk']! as int).compareTo(b['pk']! as int));
      expect(key.map((c) => c['name']), <String>['kind', 'owner', 'id']);
    });

    test('leere Datenbank mit Stand 11 migriert ohne Fehler', () async {
      final db = await openEmpty();
      addTearDown(db.close);
      for (final m in AppDatabase.migrations.take(11)) {
        await m(db);
      }
      await AppDatabase.migrations[11](db);
      expect(await SqlTimeOffStore(db).all(), isEmpty);
    });
  });

  for (final sql in <bool>[true, false]) {
    group(sql ? 'SqlTimeOffStore' : 'MemoryTimeOffStore', () {
      late TimeOffStore store;

      setUp(() async {
        if (!sql) {
          store = MemoryTimeOffStore();
          return;
        }
        final db = await openCurrent();
        addTearDown(db.close);
        store = SqlTimeOffStore(db);
      });

      test('gleiche id in allen Schlüsselräumen nebeneinander; lesen, überschreiben, zählen', () async {
        final all = <TimeOff>[holiday(), leave(), leave(owner: timeOffCara), removal(), removal(owner: timeOffCara)];
        for (final t in all) {
          await store.put(t, publishedVersion: 0);
        }
        expect((await store.all()).toSet(), all.toSet());
        for (final t in all) {
          expect(await store.get(t.kind, t.owner, t.id), t);
        }
        await store.put(leave(version: 2, name: 'Ostsee'));
        expect((await store.get(TimeOffKind.leave, timeOffBen, timeOffId(1)))!.name, 'Ostsee');
        expect(await store.get(TimeOffKind.leave, timeOffCara, timeOffId(1)), leave(owner: timeOffCara));
        expect(await store.get(TimeOffKind.leave, timeOffAnna, timeOffId(1)), isNull);
        await store.put(tombstoneOf(leave(id: timeOffId(2))));
        expect(await store.counts(TimeOffKind.leave, timeOffBen), (inSpace: 2, ofKind: 3), reason: 'Löschmarken zählen mit');
        expect(await store.counts(TimeOffKind.removal, timeOffAnna), (inSpace: 0, ofKind: 2));
        expect(await store.counts(TimeOffKind.holiday, ''), (inSpace: 1, ofKind: 1));
      });

      test('Warteschlange: neu wartet, gesendet nicht, geändert wieder, Empfangenes nie', () async {
        await store.put(leave(), publishedVersion: 0);
        await store.put(holiday(version: 4), publishedVersion: 4);
        expect(await store.pending(), <TimeOff>[leave()]);
        await store.markPublished(leave());
        expect(await store.pending(), isEmpty);
        await store.put(leave(version: 2));
        expect(await store.pending(), <TimeOff>[leave(version: 2)]);
      });

      test('markPublished trifft nur die gesendete Fassung im selben Schlüsselraum', () async {
        await store.put(leave(version: 3), publishedVersion: 0);
        await store.put(leave(owner: timeOffCara, version: 3), publishedVersion: 0);
        await store.markPublished(leave(version: 2));
        expect(await store.pending(), hasLength(2), reason: 'ältere Fassung gesendet, neuere wartet');
        await store.markPublished(leave(version: 3));
        expect(await store.pending(), <TimeOff>[leave(owner: timeOffCara, version: 3)]);
        // Ein niedrigerer Vermerk nimmt einen höheren nicht zurück.
        await store.markPublished(leave(version: 1));
        expect(await store.pending(), hasLength(1));
      });

      test('Höchstversion: die lokale Löschmarke wartet, auch wenn die lebende Fassung gerade hinausging; die empfangene nicht', () async {
        final live = leave(version: TimeOff.maxVersion);
        final dead = live.tombstone(by: timeOffBen, updatedAt: timeOffAt);
        await store.put(live, publishedVersion: 0);
        await store.put(dead, publishedVersion: TimeOff.maxVersion - 1);
        expect(await store.pending(), <TimeOff>[dead]);
        await store.markPublished(live);
        expect(await store.pending(), <TimeOff>[dead], reason: 'gesendet war die lebende Fassung');
        await store.markPublished(dead);
        expect(await store.pending(), isEmpty);
        await store.put(dead, publishedVersion: dead.version);
        expect(await store.pending(), isEmpty);
      });

      test('der Dienst löscht bei der Höchstversion eine gesendete Zeile: die Löschmarke wartet', () async {
        final live = leave(version: TimeOff.maxVersion);
        await store.put(live, publishedVersion: live.version);
        final service = TimeOffService(
          store: store,
          myUserId: timeOffBen,
          roleOf: (_) => Role.member,
          today: () => DateTime.utc(2026, 7),
          clock: () => timeOffAt,
        );
        await service.deleteLeave(live.id);
        expect((await store.pending()).single.deleted, isTrue);
      });

      test('requeueLastEditedBy: alles, was ich zuletzt bearbeitet habe, mit Löschmarken und Entfernungen, nichts Fremdes', () async {
        final mine = <TimeOff>[holiday(), tombstoneOf(holiday(id: timeOffId(2))), removal(), leave(owner: timeOffAnna)];
        final others = <TimeOff>[leave(), holiday(id: timeOffId(3), by: timeOffCara)];
        for (final t in <TimeOff>[...mine, ...others]) {
          await store.put(t, publishedVersion: t.version);
        }
        await store.requeueLastEditedBy(timeOffAnna);
        expect((await store.pending()).toSet(), mine.toSet());
      });

      test('wipe leert alles', () async {
        await store.put(leave(), publishedVersion: 0);
        await store.wipe();
        expect(await store.all(), isEmpty);
        expect(await store.pending(), isEmpty);
        await store.put(leave(), publishedVersion: 1);
        expect(await store.pending(), isEmpty);
      });
    });
  }

  test('unlesbare oder ungültige Zeilen werden übergangen, nicht geworfen, und zählen als Platz', () async {
    final db = await openCurrent();
    addTearDown(db.close);
    final store = SqlTimeOffStore(db);
    for (final (id, data) in <(String, String)>[('x1', 'kein json'), ('x2', '{"v":1}'), ('x3', '[]')]) {
      await db.insert('time_off', <String, Object?>{'kind': 'leave', 'owner': timeOffBen, 'id': id, 'version': 1, 'deleted': 0, 'author': timeOffBen, 'data': data});
    }
    await store.put(leave(), publishedVersion: 0);
    expect(await store.all(), <TimeOff>[leave()]);
    expect(await store.pending(), <TimeOff>[leave()]);
    expect(await store.get(TimeOffKind.leave, timeOffBen, 'x1'), isNull);
    expect((await store.counts(TimeOffKind.leave, timeOffBen)).inSpace, 4);
  });

  test('Datenübersicht, Abmelden/Konto löschen und Familienwechsel leeren time_off', () async {
    final db = await openCurrent();
    addTearDown(db.close);
    final store = SqlTimeOffStore(db);
    Future<void> own(String owner) => db.insert(
          'settings',
          <String, Object?>{'key': AppServices.calendarOwnerKey, 'value': owner},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
    expect(SqlDataInventory.tables, contains('time_off'));
    await own('$timeOffAnna|!f:fake.test');
    await store.put(leave());
    await AppServices.wipeAccountDataIn(db);
    expect(await store.all(), isEmpty);
    await store.put(leave());
    await own('$timeOffAnna|!a:fake.test');
    await AppServices.claimFamilyData(db, '$timeOffAnna|!b:fake.test');
    expect(await store.all(), isEmpty);
    await store.put(leave());
    await db.delete('settings');
    expect(await AppServices.claimFamilyData(db, '$timeOffAnna|!b:fake.test'), isTrue, reason: 'Rest ohne Besitzer');
    expect(await store.all(), isEmpty);
  });
}

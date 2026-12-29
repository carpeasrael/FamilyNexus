import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/domain/app_settings.dart';
import 'package:family_nexus/features/reminders/reminder_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #140: Die lokalen Familiendaten gehören genau einem Konto und einer Familie (S7). Der Anspruch läuft gegen die
/// echten Tabellen, damit keine Tabelle vergessen wird.
void main() {
  late Database db;
  const annaA = '@anna:example.org|!a:example.org';
  const annaB = '@anna:example.org|!b:example.org';
  const tables = <String>['events', 'event_history', 'rsvps', 'event_reminders', 'person_colors', 'shopping_items', 'task_lists', 'task_log', 'event_themes', 'anniversaries', 'time_off', 'avatar_photos', 'avatar_resets', 'cash_books', 'cash_entries', 'member_policies'];

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations) {
      await m(db);
    }
  });

  tearDown(() => db.close());

  Map<String, Object?> policy(String room) => <String, Object?>{'room_id': room, 'target': '@anna:example.org', 'contacts': 'blocked', 'version': 1, 'updated_ms': 1, 'sender': '@mod:example.org'};

  Future<void> fill() async {
    await db.insert('settings', <String, Object?>{'key': 'languageCode', 'value': 'de'});
    await db.insert('events', <String, Object?>{'id': 'e1', 'owner': '@anna:example.org', 'visibility': 'private', 'version': 1, 'deleted': 0, 'data': '{"title":"Arzt"}'});
    await db.insert('event_history', <String, Object?>{'id': 'e1', 'version': 1, 'updated_ms': 1, 'owner': '@anna:example.org', 'visibility': 'private', 'data': '{}'});
    await db.insert('rsvps', <String, Object?>{'event_id': 'e1', 'user_id': '@anna:example.org', 'status': 'yes', 'ts': 1});
    await db.insert('event_reminders', <String, Object?>{'event_id': 'e1', 'minutes': '15'});
    await db.insert('person_colors', <String, Object?>{'user_id': '@anna:example.org', 'color': 1});
    await db.insert('shopping_items', <String, Object?>{'id': 's1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'});
    await db.insert('task_lists', <String, Object?>{'id': 't1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'});
    await db.insert('task_log', <String, Object?>{'id': 'l1', 'list_id': 't1', 'at_ms': 1, 'author': '@anna:example.org', 'data': '{}'});
    await db.insert('event_themes', <String, Object?>{'id': 'th1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'});
    await db.insert('anniversaries', <String, Object?>{'id': 'an1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'});
    await db.insert('time_off', <String, Object?>{'kind': 'leave', 'owner': '@anna:example.org', 'id': 'to1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'});
    await db.insert('avatar_photos', <String, Object?>{'room_id': '!f:example.org', 'owner': '@anna:example.org', 'photo_id': '00000000-0000-4000-8000-000000000001', 'created_at': 1, 'cleared': 1});
    await db.insert('avatar_resets', <String, Object?>{'room_id': '!f:example.org', 'target': '@anna:example.org', 'photo_id': '00000000-0000-4000-8000-000000000002', 'photo_created_at': 1});
    await db.insert('cash_books', <String, Object?>{'room_id': '!b:example.org', 'title': 'Haushalt', 'currency': 'EUR', 'owner': '@anna:example.org', 'version': 1});
    await db.insert('cash_entries', <String, Object?>{'room_id': '!b:example.org', 'author': '@anna:example.org', 'id': '11111111-1111-4111-8111-111111111111', 'version': 1, 'deleted': 0, 'data': '{}'});
    await db.insert('member_policies', policy('!a:example.org'));
  }

  Future<void> own(String owner) => db.insert('settings', <String, Object?>{'key': AppServices.calendarOwnerKey, 'value': owner}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<int> rows(String table) async => (await db.query(table)).length;

  Future<String?> owner() async {
    final r = await db.query('settings', where: 'key = ?', whereArgs: <Object>[AppServices.calendarOwnerKey]);
    return r.isEmpty ? null : r.single['value'] as String?;
  }

  Future<void> expectFilled() async {
    for (final t in tables) {
      expect(await rows(t), 1, reason: t);
    }
  }

  Future<void> expectEmpty() async {
    for (final t in tables) {
      expect(await rows(t), 0, reason: t);
    }
    expect((await db.query('settings', where: 'key = ?', whereArgs: <Object>['languageCode'])).single['value'], 'de', reason: 'Einstellungen bleiben');
  }

  test('gleicher Besitzer: nichts gelöscht, kein onWiped', () async {
    await fill();
    await own(annaA);
    var wiped = 0;
    await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++);
    await expectFilled();
    expect(wiped, 0);
    expect(await owner(), annaA);
  });

  test('anderer Raum: Termine, Einkauf und Aufgaben gelöscht, onWiped einmal, Besitzer neu', () async {
    await fill();
    await own(annaA);
    var wiped = 0;
    await AppServices.claimFamilyData(db, annaB, onWiped: () async => wiped++);
    await expectEmpty();
    expect(wiped, 1);
    expect(await owner(), annaB);
  });

  test('anderer Nutzer: gelöscht', () async {
    await fill();
    await own(annaA);
    await AppServices.claimFamilyData(db, '@ben:example.org|!a:example.org');
    await expectEmpty();
  });

  // #671: Bestand ohne Besitzer ist der Rest eines anderen Kontos. Bisher blieb er stehen und fiel dem neuen Konto zu.
  test('kein Vorbesitzer, aber Bestand (#671): Familiendaten gelöscht, Kontakte und Sperren bleiben, onWiped einmal, Besitzer gesetzt', () async {
    await fill();
    await db.insert('contact_records', <String, Object?>{'rec': 'contact', 'id': '@carla:example.org', 'version': 1, 'updated_ms': 1, 'deleted': 0, 'data': '{}'});
    var wiped = 0;
    expect(await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++), isTrue);
    for (final t in tables.where((t) => t != 'member_policies')) {
      expect(await rows(t), 0, reason: t);
    }
    expect(await rows('member_policies'), 1, reason: 'Sperren gehören zum Konto, das Sitzungsende löscht sie');
    expect(await rows('contact_records'), 1, reason: 'Kontakte gehören zum Konto, das Sitzungsende löscht sie');
    expect((await db.query('settings', where: 'key = ?', whereArgs: <Object>['languageCode'])).single['value'], 'de', reason: 'Einstellungen bleiben');
    expect(wiped, 1);
    expect(await owner(), annaA);
  });

  group('#671 Anspruch ohne gespeicherten Besitzer (fail-closed)', () {
    /// Je Tabelle der Familien-Ablagen eine Zeile, wie in `fill`.
    final single = <String, Map<String, Object?>>{
      'events': <String, Object?>{'id': 'e1', 'owner': '@anna:example.org', 'visibility': 'private', 'version': 1, 'deleted': 0, 'data': '{"title":"Arzt"}'},
      'event_history': <String, Object?>{'id': 'e1', 'version': 1, 'updated_ms': 1, 'owner': '@anna:example.org', 'visibility': 'private', 'data': '{}'},
      'rsvps': <String, Object?>{'event_id': 'e1', 'user_id': '@anna:example.org', 'status': 'yes', 'ts': 1},
      'event_reminders': <String, Object?>{'event_id': 'e1', 'minutes': '15'},
      'person_colors': <String, Object?>{'user_id': '@anna:example.org', 'color': 1},
      'shopping_items': <String, Object?>{'id': 's1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'},
      'task_lists': <String, Object?>{'id': 't1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'},
      'task_log': <String, Object?>{'id': 'l1', 'list_id': 't1', 'at_ms': 1, 'author': '@anna:example.org', 'data': '{}'},
      'event_themes': <String, Object?>{'id': 'th1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'},
      'anniversaries': <String, Object?>{'id': 'an1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'},
      'time_off': <String, Object?>{'kind': 'leave', 'owner': '@anna:example.org', 'id': 'to1', 'version': 1, 'deleted': 0, 'author': '@anna:example.org', 'data': '{}'},
      'avatar_photos': <String, Object?>{'room_id': '!f:example.org', 'owner': '@anna:example.org', 'photo_id': '00000000-0000-4000-8000-000000000001', 'created_at': 1, 'cleared': 1},
      'avatar_resets': <String, Object?>{'room_id': '!f:example.org', 'target': '@anna:example.org', 'photo_id': '00000000-0000-4000-8000-000000000002', 'photo_created_at': 1},
      'cash_books': <String, Object?>{'room_id': '!b:example.org', 'title': 'Haushalt', 'currency': 'EUR', 'owner': '@anna:example.org', 'version': 1},
      'cash_entries': <String, Object?>{'room_id': '!b:example.org', 'author': '@anna:example.org', 'id': '11111111-1111-4111-8111-111111111111', 'version': 1, 'deleted': 0, 'data': '{}'},
    };

    Future<bool> has(String key) async => (await db.query('settings', where: 'key = ?', whereArgs: <Object>[key])).isNotEmpty;

    test('die Liste deckt alle Familientabellen des Tests ab', () {
      expect(single.keys.toSet(), tables.toSet()..remove('member_policies'));
    });

    test('Erstanmeldung auf leerer Ablage: Rückgabe false, kein onWiped, Besitzer gesetzt', () async {
      await db.insert('settings', <String, Object?>{'key': 'languageCode', 'value': 'de'});
      var wiped = 0;
      expect(await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++), isFalse);
      expect(wiped, 0);
      expect(await owner(), annaA);
      expect(await has('languageCode'), isTrue);
    });

    test('eine einzige Zeile in einer Haupt- oder Nebentabelle genügt: gelöscht, Rückgabe true, onWiped einmal', () async {
      for (final table in single.keys) {
        await db.delete('settings', where: 'key = ?', whereArgs: <Object>[AppServices.calendarOwnerKey]);
        await db.insert(table, single[table]!);
        var wiped = 0;
        expect(await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++), isTrue, reason: table);
        expect(await rows(table), 0, reason: table);
        expect(wiped, 1, reason: table);
        expect(await owner(), annaA, reason: table);
      }
    });

    test('nur das gemerkte Gespräch vorhanden: entfernt, Rückgabe true', () async {
      await db.insert('settings', <String, Object?>{'key': AppSettings.lastChatThreadKey, 'value': '!dm:example.org'});
      var wiped = 0;
      expect(await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++), isTrue);
      expect(await has(AppSettings.lastChatThreadKey), isFalse);
      expect(wiped, 1);
    });

    test('nur bestätigte Erinnerungen vorhanden: entfernt, Rückgabe true', () async {
      await db.insert('settings', <String, Object?>{'key': ReminderCoordinator.acknowledgedKey, 'value': '{"1":9999999999999}'});
      expect(await AppServices.claimFamilyData(db, annaA), isTrue);
      expect(await has(ReminderCoordinator.acknowledgedKey), isFalse);
    });

    test('nur Kontakte und Sperren vorhanden: bleiben, Rückgabe false, kein onWiped', () async {
      await db.insert('contact_records', <String, Object?>{'rec': 'contact', 'id': '@carla:example.org', 'version': 1, 'updated_ms': 1, 'deleted': 0, 'data': '{}'});
      await db.insert('member_policies', policy('!a:example.org'));
      var wiped = 0;
      expect(await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++), isFalse);
      expect(await rows('contact_records'), 1);
      expect(await rows('member_policies'), 1);
      expect(wiped, 0);
    });

    test('Fehler in onWiped: kein Besitzer, der nächste Anspruch löscht und meldet erneut', () async {
      await fill();
      await expectLater(
        AppServices.claimFamilyData(db, annaA, onWiped: () async => throw StateError('Planung nicht erreichbar')),
        throwsStateError,
      );
      expect(await owner(), isNull, reason: 'sonst gälte der Rest als Bestand von Anna');
      var wiped = 0;
      expect(await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++), isTrue);
      expect(await rows('events'), 0);
      expect(await rows('cash_entries'), 0);
      expect(wiped, 1);
      expect(await owner(), annaA);
    });

    test('Fehler in einer Tabelle: kein Besitzer geschrieben', () async {
      await fill();
      await db.execute('DROP TABLE task_log');
      await expectLater(AppServices.claimFamilyData(db, annaA), throwsA(anything));
      expect(await owner(), isNull);
    });

    test('der zweite Anspruch desselben Besitzers löscht nicht mehr', () async {
      await AppServices.claimFamilyData(db, annaA);
      await fill();
      var wiped = 0;
      expect(await AppServices.claimFamilyData(db, annaA, onWiped: () async => wiped++), isFalse);
      await expectFilled();
      expect(wiped, 0);
    });
  });

  test('Fehler im Löschen: Besitzer unverändert, der nächste Aufruf löscht', () async {
    await fill();
    await own(annaA);
    await expectLater(
      AppServices.claimFamilyData(db, annaB, onWiped: () async => throw StateError('Planung nicht erreichbar')),
      throwsStateError,
    );
    expect(await owner(), annaA, reason: 'sonst gälte der halbe Bestand als Bestand von B');

    await db.insert('events', <String, Object?>{'id': 'e2', 'owner': '@anna:example.org', 'visibility': 'private', 'version': 1, 'deleted': 0, 'data': '{}'});
    var wiped = 0;
    await AppServices.claimFamilyData(db, annaB, onWiped: () async => wiped++);
    expect(await rows('events'), 0);
    expect(wiped, 1);
    expect(await owner(), annaB);
  });

  test('Fehler in einer Tabelle: Besitzer unverändert', () async {
    await fill();
    await own(annaA);
    await db.execute('DROP TABLE task_log');
    await expectLater(AppServices.claimFamilyData(db, annaB), throwsA(anything));
    expect(await owner(), annaA);
  });

  test('Wiederbeitritt: Anspruch für dieselbe Familie löscht nicht, und A → B → A löscht je Wechsel', () async {
    await fill();
    await own(annaA);
    await AppServices.claimFamilyData(db, annaA);
    await AppServices.claimFamilyData(db, annaA);
    await expectFilled();

    await AppServices.claimFamilyData(db, annaB);
    await expectEmpty();
    await db.insert('events', <String, Object?>{'id': 'e3', 'owner': '@anna:example.org', 'visibility': 'private', 'version': 1, 'deleted': 0, 'data': '{}'});
    await AppServices.claimFamilyData(db, annaA);
    expect(await rows('events'), 0, reason: 'Daten von B gehören nicht zu A');
    expect(await owner(), annaA);
  });

  test('#218 bestätigte Erinnerungen: bei anderem Besitzer gelöscht, bei gleichem behalten', () async {
    Future<bool> has() async => (await db.query('settings', where: 'key = ?', whereArgs: <Object>[ReminderCoordinator.acknowledgedKey])).isNotEmpty;
    await own(annaA);
    await db.insert('settings', <String, Object?>{'key': ReminderCoordinator.acknowledgedKey, 'value': '{"1":9999999999999}'});
    await AppServices.claimFamilyData(db, annaA);
    expect(await has(), isTrue);
    await AppServices.claimFamilyData(db, annaB);
    expect(await has(), isFalse);
  });

  group('#450 Blockierliste gehört zu den lokalen Familiendaten', () {
    const annaX = '@anna:example.org|!a:example.org';
    const benX = '@ben:example.org|!a:example.org';

    Future<void> block() => db.insert('settings', <String, Object?>{'key': AppSettings.blockedUsersKey, 'value': '["@carla:example.org"]'}, conflictAlgorithm: ConflictAlgorithm.replace);

    Future<bool> blocked() async => (await db.query('settings', where: 'key = ?', whereArgs: <Object>[AppSettings.blockedUsersKey])).isNotEmpty;

    test('anderes Konto: Blockierliste weg, Rückgabe true', () async {
      await own(annaX);
      await block();
      expect(await AppServices.claimFamilyData(db, benX), isTrue);
      expect(await blocked(), isFalse);
    });

    test('anderer Besitzer (gleiches Konto, andere Familie): Blockierliste weg, Rückgabe true', () async {
      await own(annaA);
      await block();
      expect(await AppServices.claimFamilyData(db, annaB), isTrue);
      expect(await blocked(), isFalse);
    });

    test('gleicher Besitzer: Blockierliste bleibt, Rückgabe false', () async {
      await own(annaA);
      await block();
      expect(await AppServices.claimFamilyData(db, annaA), isFalse);
      expect(await blocked(), isTrue);
    });

    // #671: Ohne Besitzer ist die Liste der Rest eines anderen Kontos; bliebe sie, stünde sie dem neuen Konto offen.
    test('erster Anspruch ohne früheren Besitzer (#671): Blockierliste entfernt, Rückgabe true', () async {
      await block();
      expect(await AppServices.claimFamilyData(db, annaA), isTrue);
      expect(await blocked(), isFalse);
    });

    Future<void> lastChat() => db.insert('settings', <String, Object?>{'key': AppSettings.lastChatThreadKey, 'value': '!dm:example.org'}, conflictAlgorithm: ConflictAlgorithm.replace);

    Future<bool> hasLastChat() async => (await db.query('settings', where: 'key = ?', whereArgs: <Object>[AppSettings.lastChatThreadKey])).isNotEmpty;

    test('#516 anderer Besitzer: gemerktes Gespräch weg; gleicher Besitzer: bleibt', () async {
      await own(annaA);
      await lastChat();
      expect(await AppServices.claimFamilyData(db, annaA), isFalse);
      expect(await hasLastChat(), isTrue);
      expect(await AppServices.claimFamilyData(db, annaB), isTrue);
      expect(await hasLastChat(), isFalse);
    });

    test('Wiederholung nach einem Fehler in onWiped löscht erneut, auch die Blockierliste', () async {
      await own(annaA);
      await block();
      await expectLater(AppServices.claimFamilyData(db, annaB, onWiped: () async => throw StateError('Planung')), throwsA(anything));
      expect(await owner(), annaA, reason: 'Besitzer erst nach erfolgreichem Löschen');
      await block();
      expect(await AppServices.claimFamilyData(db, annaB), isTrue);
      expect(await blocked(), isFalse);
    });
  });

  // --- #119, K2b (E-114): Kontakte gehören zum Konto, nicht zur Familie ---

  Future<void> fillContacts() => db.insert('contact_records', <String, Object?>{'rec': 'contact', 'id': '@carla:example.org', 'version': 1, 'updated_ms': 1, 'deleted': 0, 'data': '{}'});

  group('Kontakte (#119)', () {
    test('Konto aus dem Besitzerschlüssel: Teil vor dem ersten |, ohne | der ganze Text, leerer Raumteil', () {
      expect(AppServices.accountOf('@anna:example.org|!a:example.org'), '@anna:example.org');
      expect(AppServices.accountOf('@anna:example.org|'), '@anna:example.org');
      expect(AppServices.accountOf('@anna:example.org'), '@anna:example.org');
      expect(AppServices.accountOf(''), '');
      expect(AppServices.accountOf('@anna:example.org|!a:example.org|rest'), '@anna:example.org', reason: 'Teil vor dem ersten |');
    });

    test('Familienwechsel desselben Kontos: Kontakte bleiben, die Familiendaten werden gewischt', () async {
      await fill();
      await fillContacts();
      await own(annaA);
      final wiped = await AppServices.claimFamilyData(db, annaB);
      expect(wiped, isTrue, reason: 'der Rückgabewert gilt den Familiendaten');
      for (final t in tables) {
        expect(await rows(t), 0, reason: t);
      }
      expect(await rows('contact_records'), 1);
    });

    test('Kontowechsel (mit gleichem und mit anderem Raum): Kontakte werden gewischt', () async {
      for (final next in <String>['@ben:example.org|!a:example.org', '@ben:example.org|!b:example.org']) {
        await fill();
        await fillContacts();
        await own(annaA);
        await AppServices.claimFamilyData(db, next);
        expect(await rows('contact_records'), 0, reason: next);
        await AppServices.wipeAccountDataIn(db);
        await db.delete('settings', where: 'key = ?', whereArgs: <Object>['languageCode']);
      }
    });

    test('gleicher Besitzer: Kontakte bleiben; ohne früheren Besitzer (erste Anmeldung) wird nichts gewischt', () async {
      await fillContacts();
      await AppServices.claimFamilyData(db, annaA);
      expect(await rows('contact_records'), 1, reason: 'previous == null');
      await AppServices.claimFamilyData(db, annaA);
      expect(await rows('contact_records'), 1, reason: 'gleicher Besitzer');
    });

    test('unlesbarer alter Besitzer ohne | gilt als Kontowechsel (fail-closed)', () async {
      await fillContacts();
      await own('@anna:example.org');
      await AppServices.claimFamilyData(db, annaA);
      expect(await rows('contact_records'), 0);
    });

    test('Fehler beim Wischen der Kontakte: der Besitzer bleibt alt, der nächste Anspruch wischt erneut', () async {
      await fillContacts();
      await own(annaA);
      await db.execute('DROP TABLE contact_records');
      await expectLater(AppServices.claimFamilyData(db, '@ben:example.org|!a:example.org'), throwsA(anything));
      expect(await owner(), annaA);
    });
  });

  test('#119 K5: Familienwechsel desselben Kontos löscht Sperren fremder Räume, Zeilen der neuen Familie und Kontakte bleiben', () async {
    await own(annaA);
    await db.insert('member_policies', policy('!a:example.org'));
    await db.insert('member_policies', policy('!b:example.org')); // ContactSync (kontogebunden) speicherte sie vor dem Anspruch
    await db.insert('contact_records', <String, Object?>{'rec': 'contact', 'id': '@carla:example.org', 'version': 1, 'updated_ms': 1, 'deleted': 0, 'data': '{}'});
    await AppServices.claimFamilyData(db, annaB);
    final left = await db.query('member_policies');
    expect(left.map((r) => r['room_id']), <Object?>['!b:example.org']);
    expect(await rows('contact_records'), 1);
  });

  test('#119 K5: anderes Konto löscht Sperren aller Räume und die Kontakte', () async {
    await own(annaA);
    await db.insert('member_policies', policy('!a:example.org'));
    await db.insert('member_policies', policy('!b:example.org'));
    await db.insert('contact_records', <String, Object?>{'rec': 'contact', 'id': '@carla:example.org', 'version': 1, 'updated_ms': 1, 'deleted': 0, 'data': '{}'});
    await AppServices.claimFamilyData(db, '@ben:example.org|!b:example.org');
    expect(await rows('member_policies'), 0);
    expect(await rows('contact_records'), 0);
  });

  test('#119 K5: gleicher Besitzer löscht keine Sperre', () async {
    await own(annaA);
    await db.insert('member_policies', policy('!a:example.org'));
    await AppServices.claimFamilyData(db, annaA);
    expect(await rows('member_policies'), 1);
  });
}

import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/domain/app_settings.dart';
import 'package:family_nexus/features/reminders/reminder_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Pen-Test F-02: Nach dem Ende der Sitzung dürfen keine Familiendaten des Kontos auf dem Gerät bleiben.
void main() {
  late Database db;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations) {
      await m(db);
    }
  });

  tearDown(() => db.close());

  Future<void> fill() async {
    await db.insert('settings', <String, Object?>{'key': AppServices.calendarOwnerKey, 'value': '@anna:example.org|!f:example.org'});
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
    await db.insert('contact_records', <String, Object?>{'rec': 'contact', 'id': '@carla:example.org', 'version': 1, 'updated_ms': 1, 'deleted': 0, 'data': '{}'});
    await db.insert('member_policies', <String, Object?>{'room_id': '!f:example.org', 'target': '@anna:example.org', 'contacts': 'blocked', 'version': 1, 'updated_ms': 1, 'sender': '@mod:example.org'});
  }

  Future<int> rows(String table) async => (await db.query(table)).length;

  test('entfernt Termine, Einkaufszettel, Aufgaben und den Besitzer; Einstellungen bleiben', () async {
    await fill();
    await AppServices.wipeAccountDataIn(db);
    for (final t in <String>['events', 'event_history', 'rsvps', 'event_reminders', 'person_colors', 'shopping_items', 'task_lists', 'task_log', 'event_themes', 'anniversaries', 'time_off', 'avatar_photos', 'avatar_resets', 'cash_books', 'cash_entries', 'contact_records', 'member_policies']) {
      expect(await rows(t), 0, reason: t);
    }
    final settings = {for (final r in await db.query('settings')) r['key']: r['value']};
    expect(settings.containsKey(AppServices.calendarOwnerKey), isFalse);
    expect(settings['languageCode'], 'de');
  });

  test('K3c-3: die Wahl „nur Kontakte“ wird gelöscht, auch ohne Besitzer; andere Einstellungen bleiben', () async {
    await fill();
    await db.insert('settings', <String, Object?>{'key': AppSettings.contactsOnlyKey, 'value': 'true'});
    await db.delete('settings', where: 'key = ?', whereArgs: <Object>[AppServices.calendarOwnerKey]);
    await AppServices.wipeAccountDataIn(db);
    final settings = {for (final r in await db.query('settings')) r['key']: r['value']};
    expect(settings.containsKey(AppSettings.contactsOnlyKey), isFalse);
    expect(settings['languageCode'], 'de');
    expect(await rows('events'), 1, reason: 'ohne Besitzer bleiben die Familiendaten (wie bisher)');
  });

  test('ohne frühere Anmeldung (kein Besitzer) bleibt alles unangetastet', () async {
    await fill();
    await db.delete('settings', where: 'key = ?', whereArgs: <Object>[AppServices.calendarOwnerKey]);
    await AppServices.wipeAccountDataIn(db);
    expect(await rows('events'), 1, reason: 'Familiendaten ohne Besitzer bleiben (wie bisher)');
  });

  test('#119 Kontakte gehören zum Konto: sie werden beim Abmelden auch ohne gesetzten Besitzer entfernt', () async {
    await fill();
    await db.delete('settings', where: 'key = ?', whereArgs: <Object>[AppServices.calendarOwnerKey]);
    await AppServices.wipeAccountDataIn(db);
    expect(await rows('contact_records'), 0);
    expect(await rows('events'), 1);
  });

  test('#119 K5: die Sperre durch Moderatoren wird beim Abmelden auch ohne gesetzten Besitzer entfernt', () async {
    await fill();
    await db.delete('settings', where: 'key = ?', whereArgs: <Object>[AppServices.calendarOwnerKey]);
    await AppServices.wipeAccountDataIn(db);
    expect(await rows('member_policies'), 0);
    expect(await rows('events'), 1);
  });

  test('#218 entfernt auch die bestätigten Erinnerungen', () async {
    await fill();
    await db.insert('settings', <String, Object?>{'key': ReminderCoordinator.acknowledgedKey, 'value': '{"1":9999999999999}'});
    await AppServices.wipeAccountDataIn(db);
    final keys = {for (final r in await db.query('settings')) r['key']};
    expect(keys, isNot(contains(ReminderCoordinator.acknowledgedKey)));
    expect(keys, contains('languageCode'));
  });

  test('#450 entfernt die Blockierliste, Sprache bleibt', () async {
    await fill();
    await db.insert('settings', <String, Object?>{'key': AppSettings.blockedUsersKey, 'value': '["@ben:example.org"]'});
    await AppServices.wipeAccountDataIn(db);
    final settings = {for (final r in await db.query('settings')) r['key']: r['value']};
    expect(settings, isNot(contains(AppSettings.blockedUsersKey)));
    expect(settings['languageCode'], 'de');
  });

  test('#516 entfernt das gemerkte Gespräch, der Schalter bleibt', () async {
    await fill();
    await db.insert('settings', <String, Object?>{'key': AppSettings.lastChatThreadKey, 'value': '!dm:example.org'});
    await db.insert('settings', <String, Object?>{'key': 'restoreLastChat', 'value': 'true'});
    await AppServices.wipeAccountDataIn(db);
    final settings = {for (final r in await db.query('settings')) r['key']: r['value']};
    expect(settings, isNot(contains(AppSettings.lastChatThreadKey)));
    expect(settings['restoreLastChat'], 'true');
  });

  test('#450 ohne Besitzer bleibt auch die Blockierliste unangetastet', () async {
    await fill();
    await db.delete('settings', where: 'key = ?', whereArgs: <Object>[AppServices.calendarOwnerKey]);
    await db.insert('settings', <String, Object?>{'key': AppSettings.blockedUsersKey, 'value': '["@ben:example.org"]'});
    await AppServices.wipeAccountDataIn(db);
    final keys = {for (final r in await db.query('settings')) r['key']};
    expect(keys, contains(AppSettings.blockedUsersKey));
  });
}

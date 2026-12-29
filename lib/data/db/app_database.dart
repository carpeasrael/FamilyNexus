import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../domain/cash_book.dart';
import '../platform/key_store.dart';
import 'encrypted_db.dart';

/// Der Datenbankschlüssel fehlt oder ist nicht mehr lesbar, obwohl die
/// Datenbankdatei existiert. Es wird bewusst **kein** neuer Schlüssel erzeugt,
/// weil sonst die vorhandenen Daten unlesbar überschrieben würden.
class KeyLostException implements Exception {
  const KeyLostException();
  @override
  String toString() => 'KeyLostException';
}

/// Verschlüsselte App-Datenbank (SQLCipher, AES-256).
///
/// Das Passwort stammt aus dem [KeyStore] (Android Keystore, Schlüsselbund bzw.
/// Secret Service unter Linux). Ohne dieses
/// Passwort ist die Datei nicht lesbar.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const String keyName = 'db.app';
  static const String fileName = 'familynexus_app.db';

  /// Migrationen: Index i bringt die Datenbank von Version i auf i+1.
  /// Nie nachträglich ändern, nur anhängen.
  static final List<Future<void> Function(Database)> migrations =
      <Future<void> Function(Database)>[
    (db) async {
      await db.execute('''
        CREATE TABLE settings (
          key TEXT PRIMARY KEY NOT NULL,
          value TEXT NOT NULL
        )''');
    },
    // v2: Kalender (Phase 3)
    (db) async {
      await db.execute('''
        CREATE TABLE events (
          id TEXT PRIMARY KEY NOT NULL,
          owner TEXT NOT NULL,
          visibility TEXT NOT NULL,
          version INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL,
          data TEXT NOT NULL
        )''');
      await db.execute('''
        CREATE TABLE event_history (
          id TEXT NOT NULL,
          version INTEGER NOT NULL,
          updated_ms INTEGER NOT NULL,
          owner TEXT NOT NULL,
          visibility TEXT NOT NULL,
          data TEXT NOT NULL,
          PRIMARY KEY (id, version, updated_ms)
        )''');
      await db.execute('''
        CREATE TABLE rsvps (
          event_id TEXT NOT NULL,
          user_id TEXT NOT NULL,
          status TEXT NOT NULL,
          ts INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 1,
          PRIMARY KEY (event_id, user_id)
        )''');
      await db.execute('''
        CREATE TABLE event_reminders (
          event_id TEXT PRIMARY KEY NOT NULL,
          minutes TEXT NOT NULL
        )''');
      await db.execute('''
        CREATE TABLE person_colors (
          user_id TEXT PRIMARY KEY NOT NULL,
          color INTEGER NOT NULL
        )''');
    },
    // v3: Einkaufszettel (Phase 6, E-40)
    (db) async {
      await db.execute('''
        CREATE TABLE shopping_items (
          id TEXT PRIMARY KEY NOT NULL,
          version INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL,
          author TEXT NOT NULL,
          data TEXT NOT NULL
        )''');
    },
    // v4: Aufgabenlisten und Protokoll (E-51)
    (db) async {
      await db.execute('''
        CREATE TABLE task_lists (
          id TEXT PRIMARY KEY NOT NULL,
          version INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL,
          author TEXT NOT NULL,
          data TEXT NOT NULL
        )''');
      await db.execute('''
        CREATE TABLE task_log (
          id TEXT PRIMARY KEY NOT NULL,
          list_id TEXT NOT NULL,
          at_ms INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          author TEXT NOT NULL,
          data TEXT NOT NULL
        )''');
      await db.execute('CREATE INDEX task_log_list ON task_log (list_id, at_ms)');
    },
    // v5: Kalender-Themen, ein Datensatz je Thema (E-99)
    (db) async {
      await db.execute('''
        CREATE TABLE event_themes (
          id TEXT PRIMARY KEY NOT NULL,
          version INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL,
          author TEXT NOT NULL,
          data TEXT NOT NULL
        )''');
    },
    // v6: Geburts- und Gedenktage, ein Datensatz je Person (E-104)
    (db) async {
      await db.execute('''
        CREATE TABLE anniversaries (
          id TEXT PRIMARY KEY NOT NULL,
          version INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL,
          author TEXT NOT NULL,
          data TEXT NOT NULL
        )''');
    },
    // v7: Avatar-Fotos, je Familienraum und Eigentümer das neueste Ereignis, dazu die Menge der Zurücksetzungen
    // (#434, E-111). `data` ist Base64 des geprüften JPEG, `redact_ids` eine JSON-Liste eigener Ereignis-IDs.
    (db) async {
      await db.execute('''
        CREATE TABLE avatar_photos (
          room_id TEXT NOT NULL,
          owner TEXT NOT NULL,
          photo_id TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          cleared INTEGER NOT NULL,
          w INTEGER NOT NULL DEFAULT 0,
          h INTEGER NOT NULL DEFAULT 0,
          data TEXT NOT NULL DEFAULT '',
          event_id TEXT NOT NULL DEFAULT '',
          published INTEGER NOT NULL DEFAULT 0,
          redact_ids TEXT NOT NULL DEFAULT '[]',
          PRIMARY KEY (room_id, owner)
        )''');
      await db.execute('''
        CREATE TABLE avatar_resets (
          room_id TEXT NOT NULL,
          target TEXT NOT NULL,
          photo_id TEXT NOT NULL,
          photo_created_at INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 1,
          PRIMARY KEY (room_id, target, photo_id)
        )''');
    },
    // v8: Kassenbücher (#311, E-113): je Buch-Raum Titel und Währung, je Eintrag die aktuelle Fassung. `data` ist das
    // JSON des Eintrags im Speicherformat, `complete` merkt, ob der Verlauf des Buchs vollständig geladen ist.
    (db) async {
      await db.execute('''
        CREATE TABLE cash_books (
          room_id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          currency TEXT NOT NULL,
          owner TEXT NOT NULL,
          version INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 1,
          complete INTEGER NOT NULL DEFAULT 0
        )''');
      await db.execute('''
        CREATE TABLE cash_entries (
          room_id TEXT NOT NULL,
          author TEXT NOT NULL,
          id TEXT NOT NULL,
          version INTEGER NOT NULL,
          deleted INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          data TEXT NOT NULL,
          PRIMARY KEY (room_id, author, id)
        )''');
    },
    // v9: Kontakte und Gruppen außerhalb der Familie (#119, E-114): je Datensatz die aktuelle Fassung. `data` ist das JSON
    // im Ereignisformat, `published_version` die dem Server bekannte Version (Warteschlange: `version > published_version`).
    (db) async {
      await db.execute('''
        CREATE TABLE contact_records (
          rec TEXT NOT NULL,
          id TEXT NOT NULL,
          state TEXT NOT NULL DEFAULT '',
          nick TEXT NOT NULL DEFAULT '',
          room TEXT,
          version INTEGER NOT NULL,
          updated_ms INTEGER NOT NULL,
          deleted INTEGER NOT NULL,
          published_version INTEGER NOT NULL DEFAULT 0,
          data TEXT NOT NULL,
          PRIMARY KEY (rec, id)
        )''');
    },
    // v10: Sperre der Kontakte außerhalb der Familie durch Moderatoren (#119, K5, E-114): je (Familienraum, Ziel) die
    // aktuelle Fassung. Eigene Tabelle, weil die Sperre zur Familie gehört (Familienwechsel löscht), nicht zum Konto.
    (db) async {
      await db.execute('''
        CREATE TABLE member_policies (
          room_id TEXT NOT NULL,
          target TEXT NOT NULL,
          contacts TEXT NOT NULL,
          version INTEGER NOT NULL,
          updated_ms INTEGER NOT NULL,
          sender TEXT NOT NULL,
          PRIMARY KEY (room_id, target)
        )''');
    },
    // v11: Kassenbuch (#681, E-113): Datum und Betrag je Eintrag als Spalten, damit Summen ohne Dekodierung entstehen,
    // dazu Indizes für Summen und Warteschlange. `day` ist `YYYY-MM-DD`; `''` heißt „nicht auswertbar“.
    (db) async {
      await db.execute("ALTER TABLE cash_entries ADD COLUMN day TEXT NOT NULL DEFAULT ''");
      await db.execute('ALTER TABLE cash_entries ADD COLUMN amount_cents INTEGER NOT NULL DEFAULT 0');
      await _fillCashColumns(db);
      await db.execute('CREATE INDEX cash_entries_day ON cash_entries (room_id, deleted, day, amount_cents)');
      await db.execute('CREATE INDEX cash_entries_pending ON cash_entries (author, room_id) WHERE version > published');
    },
    // v12: Ferien und Urlaub (#604, E-121): ein Datensatz je (Art, Besitzer, id), damit niemand den Eintrag eines anderen trifft.
    (db) async {
      await db.execute('''
        CREATE TABLE time_off (
          kind TEXT NOT NULL,
          owner TEXT NOT NULL,
          id TEXT NOT NULL,
          version INTEGER NOT NULL,
          published INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL,
          author TEXT NOT NULL,
          data TEXT NOT NULL,
          PRIMARY KEY (kind, owner, id)
        )''');
    },
  ];

  /// Rückfüllung zu v11, seitenweise. Eine nicht auswertbare Zeile behält `''`/`0` und darf die Migration nie
  /// abbrechen: Ein Wurf rollte das Update zurück, und die Datenbank ließe sich bei keinem Start mehr öffnen.
  static Future<void> _fillCashColumns(Database db) async {
    const page = 500;
    var after = 0;
    while (true) {
      final rows = await db.rawQuery(
        'SELECT rowid AS r, author, data FROM cash_entries WHERE rowid > ? ORDER BY rowid LIMIT $page',
        <Object?>[after],
      );
      if (rows.isEmpty) return;
      final batch = db.batch();
      for (final row in rows) {
        after = row['r']! as int;
        try {
          final data = json.decode(row['data']! as String);
          if (data is! Map<String, Object?>) continue;
          final entry = CashBookCodec.decodeEntry(data, sender: row['author']! as String);
          if (entry == null) continue;
          final stored = CashBookCodec.encodeStored(entry);
          batch.rawUpdate(
            'UPDATE cash_entries SET day = ?, amount_cents = ? WHERE rowid = ?',
            <Object?>[stored['date'], stored['amount_cents'], after],
          );
        } catch (_) {
          // Nicht auswertbar: wie beim Lesen zählt die Zeile nirgends.
        }
      }
      await batch.commit(noResult: true);
    }
  }

  static int get schemaVersion => migrations.length;

  static Future<AppDatabase> open({
    required KeyStore keyStore,
    String? directory,
    String name = fileName,
  }) async {
    final dir = directory ?? await EncryptedDb.databasesPath();
    final path = p.join(dir, name);
    final key = await resolveKey(keyStore: keyStore, keyName: keyName, path: path);
    return openWithKey(path: path, key: key);
  }

  /// Liefert den Schlüssel für [path]. Existiert die Datei bereits, wird der
  /// Schlüssel nur gelesen; fehlt er, wird nie ein neuer erzeugt ([KeyLostException]).
  static Future<String> resolveKey({
    required KeyStore keyStore,
    required String keyName,
    required String path,
  }) async {
    if (await EncryptedDb.exists(path)) {
      final existing = await keyStore.readKey(keyName);
      if (existing == null) throw const KeyLostException();
      return existing;
    }
    return keyStore.getOrCreateKey(keyName);
  }

  static Future<AppDatabase> openWithKey({
    required String path,
    required String key,
  }) async {
    final db = await EncryptedDb.open(
      path,
      password: key,
      version: schemaVersion,
      onCreate: (db, version) async {
        for (var i = 0; i < version; i++) {
          await migrations[i](db);
        }
      },
      onUpgrade: (db, from, to) async {
        for (var i = from; i < to; i++) {
          await migrations[i](db);
        }
      },
      onDowngrade: (db, from, to) =>
          throw StateError('Datenbank-Downgrade nicht unterstützt ($from→$to)'),
    );
    return AppDatabase._(db);
  }

  Future<void> close() => db.close();

  /// Löscht die Datei vollständig (Konto-/Datenlöschung).
  static Future<void> destroy({String? directory, String name = fileName}) async {
    final dir = directory ?? await EncryptedDb.databasesPath();
    await EncryptedDb.delete(p.join(dir, name));
  }
}

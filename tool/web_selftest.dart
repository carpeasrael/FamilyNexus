// Selbsttest der Web-Version (E-53): Läuft im Browser und prüft, was sich ohne Browser nicht prüfen lässt.
//   tool/web_selftest.sh   baut diese Datei als Web-App, startet sie in Chrome (headless) und wertet das Ergebnis aus.
// Das Ergebnis steht als `SELFTEST PASS`/`SELFTEST FAIL …` im Seitentext und in der Konsole.
import 'dart:convert';

import 'package:family_nexus/app/bootstrap.dart' show bootstrap, ensureCryptoInitialized;
import 'package:family_nexus/data/crypto/export_cipher.dart';
import 'package:family_nexus/data/db/encrypted_db.dart';
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/platform/vault_key_store.dart';
import 'package:family_nexus/domain/encrypted_export.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:vodozemac/vodozemac.dart' as vodozemac;
import 'package:web/web.dart' as web;

final List<String> _log = <String>[];

Future<void> _step(String name, Future<void> Function() body) async {
  try {
    await body();
    _log.add('ok   $name');
  } catch (e, st) {
    _log.add('FAIL $name: $e\n$st');
    rethrow;
  }
}

/// Zweiter Seitenaufruf mit demselben Browserprofil: Daten aus IndexedDB und Tresor aus localStorage müssen den
/// Neustart überstehen (`?phase=write`, danach `?phase=read`).
Future<void> _persistence(String phase) async {
  const path = 'persist.db';
  const key = 'persistenter-schluessel-0123456789';
  const password = 'tresor-passwort-0123456789';
  if (phase == 'write') {
    await _step('Persistenz schreiben: Datenbank und Tresor', () async {
      await EncryptedDb.delete(path);
      final db = await EncryptedDb.open(path, password: key, version: 1, onCreate: (d, v) async {
        await d.execute('CREATE TABLE t (v TEXT NOT NULL)');
      });
      await db.insert('t', <String, Object?>{'v': 'UEBERLEBT-NEUSTART'});
      await db.close();
      final backend = createWebVaultBackend()!;
      await backend.destroy();
      await backend.create(password);
      await (await VaultKeyStore.open(backend)).getOrCreateKey('persist');
    });
  } else {
    await _step('Persistenz lesen: Datenbank und Tresor nach Neustart', () async {
      final db = await EncryptedDb.open(path, password: key, version: 1);
      final rows = await db.query('t');
      await db.close();
      if (rows.length != 1 || rows.first['v'] != 'UEBERLEBT-NEUSTART') throw StateError('Daten fehlen: $rows');
      final backend = createWebVaultBackend()!;
      if (!backend.exists) throw StateError('Tresor fehlt');
      await backend.unlock(password);
      if (await (await VaultKeyStore.open(backend)).readKey('persist') == null) throw StateError('Tresorschlüssel fehlt');
    });
  }
}

/// Erster Seitenaufruf auf frischem Profil (`?phase=boot`): Tresor anlegen und `bootstrap` wie in `main.dart` (#266).
/// Bewusst ohne vorherigen Datenbankzugriff: Der Speicherfehler in `sqlite3` 3.5.2 trat nur auf, wenn App- und
/// Matrix-Datenbank die ersten Zugriffe im WebAssembly-Modul waren; anderer Verkehr davor verdeckte ihn.
Future<void> _boot() async {
  await _step('Start wie die App: Tresor, App- und Matrix-Datenbank (#266)', () async {
    final backend = createWebVaultBackend()!;
    await backend.destroy();
    await backend.create('boot-passwort-0123456789');
    final keys = await VaultKeyStore.open(backend);
    // Hängt der Start (etwa ohne SDK-Patch), soll der Schritt mit Meldung scheitern statt stumm zu warten.
    await bootstrap(keyStore: keys).timeout(const Duration(seconds: 60),
        onTimeout: () => throw StateError('Start hängt nach 60 s (SDK-Patch fehlt?)'));
    // Dieselbe, noch offene Verbindung des SDK (sqflite `singleInstance`): Der Matrix-Speicher liegt in der
    // verschlüsselten Datei. Ohne SDK-Patch (tool/web_matrix_patch.sh) nähme das SDK IndexedDB, die Tabelle fehlte.
    final matrix = await EncryptedDb.open(SdkMatrixGateway.matrixDbFileName,
        password: (await keys.readKey(SdkMatrixGateway.matrixDbKeyName))!, version: 1);
    final rows = await matrix.rawQuery("SELECT name FROM sqlite_master WHERE name = 'box_client'");
    if (rows.isEmpty) throw StateError('Matrix-Speicher nicht in der verschlüsselten Datenbank (SDK-Patch fehlt?)');
  });
}

/// Verschlüsselte Exportdatei (#563, E-120), auch einzeln über `?phase=export`: Argon2id als JavaScript und AES-GCM über
/// WebCrypto. Der Vektor (19 MiB, C-Referenz, `test/data/crypto/export_vectors.dart`) gehört hierher, weil `hashlib` bis
/// 2.4.3 nur im Browser und erst ab 256 KiB falsch rechnete.
Future<void> _exportFile() async {
  Uint8List hex(String s) =>
      Uint8List.fromList(<int>[for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);
  await _step('Export: Argon2id mit Produktwerten gegen die C-Referenz', () async {
    final key = await ExportCipher.deriveInBackground((
      password: hex('a1fa85eca3fd1f9141b3721f291f'),
      salt: hex('a2124ccf532d603b5aa94aeab11dcd7b'),
      memoryKiB: ExportKdfCost.standard.memoryKiB,
      iterations: ExportKdfCost.standard.iterations,
    ));
    if (!listEquals(key, hex('2570b3c831deaaa7fad7bc85ceceba46ad2742e2a96d41ed0bebbe72f7c7381a'))) {
      throw StateError('Schlüssel falsch');
    }
  });

  await _step('Export: Rundlauf, falsches Passwort, veränderte Datei', () async {
    const cipher = ExportCipher();
    const password = 'ein-langes-Passwort';
    const text = 'Übersicht für Zoë 👍';
    final watch = Stopwatch()..start();
    final file = await cipher.seal(text, password: password, kind: ExportKind.onlineReport);
    _log.add('     Versiegeln: ${watch.elapsedMilliseconds} ms');
    final opened = await cipher.open(file, password: password);
    if (opened.text != text || opened.kind != ExportKind.onlineReport) throw StateError('Inhalt anders');
    Future<void> rejected(Uint8List f, String pw) async {
      try {
        await cipher.open(f, password: pw);
      } on ExportException catch (e) {
        if (e.error == ExportError.wrongPasswordOrDamaged) return;
        rethrow;
      }
      throw StateError('Datei trotzdem geöffnet');
    }

    await rejected(file, 'falsches-Passwort');
    await rejected(Uint8List.fromList(file)..[ExportFormat.headerLength] ^= 1, password);
  });

  await _step('Export: mit Python erzeugte Datei öffnen', () async {
    // Dieselbe Datei wie test/fixtures/export/v1_local.fnexport.
    final file = hex(
      '464e4558504f525401010100004c000201000102030405060708090a0b0c0d0e0f6465666768696a6b6c6d6e6fec9d09cca8'
      '282e0a3ac22245b99221bc9aed1de61ef137a38e9279e5a7248bff523af86a3679d834419b70e4a6488a725523a6a46ed2a6'
      '7e4c44c1f7658dab',
    );
    final opened = await const ExportCipher().open(file, password: 'Geprüft-mit-Python-👍');
    if (!opened.text.startsWith('Übersicht für Zoë')) throw StateError('Inhalt anders');
  });
}

Future<void> _run() async {
  final phase = Uri.base.queryParameters['phase'];
  if (phase == 'boot') return _boot();
  if (phase == 'export') return _exportFile();
  if (phase == 'write' || phase == 'read') return _persistence(phase!);
  const path = 'selftest.db';
  const key = 'correct-horse-battery-staple-0123456789';
  await EncryptedDb.delete(path);

  await _step('sqlite3mc: verschlüsselte Datenbank anlegen und lesen', () async {
    final db = await EncryptedDb.open(path, password: key, version: 1, onCreate: (d, v) async {
      await d.execute('CREATE TABLE t (id INTEGER PRIMARY KEY, v TEXT NOT NULL)');
    });
    await db.insert('t', <String, Object?>{'v': 'GEHEIMER-WERT'});
    await db.close();
    final again = await EncryptedDb.open(path, password: key, version: 1);
    final rows = await again.query('t');
    await again.close();
    if (rows.length != 1 || rows.first['v'] != 'GEHEIMER-WERT') throw StateError('Zeile nicht lesbar: $rows');
  });

  await _step('sqlite3mc: falscher Schlüssel wird abgelehnt', () async {
    var rejected = false;
    try {
      final db = await EncryptedDb.open(path, password: 'falscher-schluessel', version: 1);
      await db.close();
    } catch (_) {
      rejected = true;
    }
    if (!rejected) throw StateError('Datenbank mit falschem Schlüssel geöffnet');
  });

  await _step('Datenbank löschen und exists()', () async {
    if (!await EncryptedDb.exists(path)) throw StateError('exists() meldet fehlend');
    await EncryptedDb.delete(path);
    if (await EncryptedDb.exists(path)) throw StateError('Datenbank nach delete noch vorhanden');
  });

  await _step('Tresor: anlegen, Schlüssel erzeugen, neu entsperren, falsches Passwort', () async {
    final backend = createWebVaultBackend()!;
    await backend.destroy();
    if (backend.exists) throw StateError('Tresor nach destroy vorhanden');
    await backend.create('ein-langes-passwort');
    final keys = await VaultKeyStore.open(backend);
    final a = await keys.getOrCreateKey('db.app');
    final b = await keys.getOrCreateKey('db.app');
    if (a != b || a.length < 40) throw StateError('Schlüssel unbeständig');
    final stored = (await keys.readKey('db.app'))!;
    final raw = jsonEncode(await Future<Object?>.value(web.window.localStorage.getItem('fn.vault.v1')));
    if (raw.contains(stored)) throw StateError('Schlüssel im Klartext im Speicher');
    final fresh = createWebVaultBackend()!;
    var wrong = false;
    try {
      await fresh.unlock('falsches-passwort');
    } on WrongVaultPasswordException {
      wrong = true;
    }
    if (!wrong) throw StateError('Falsches Passwort akzeptiert');
    await fresh.unlock('ein-langes-passwort');
    final reopened = await VaultKeyStore.open(fresh);
    if (await reopened.readKey('db.app') != a) throw StateError('Schlüssel nach Entsperren anders');
    await reopened.deleteAll();
    if (fresh.exists) throw StateError('Tresor nach deleteAll vorhanden');
  });

  await _exportFile();

  await _step('vodozemac (WebAssembly): initialisieren und Konto erzeugen', () async {
    await ensureCryptoInitialized();
    final account = vodozemac.Account();
    final id = account.identityKeys;
    if (id.curve25519.toBase64().isEmpty) throw StateError('Leerer Identitätsschlüssel');
  });

  await _step('bootstrap: ensureCryptoInitialized ist wiederholbar', () async {
    await ensureCryptoInitialized();
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String result;
  try {
    await _run();
    result = 'SELFTEST PASS';
  } catch (e) {
    result = 'SELFTEST FAIL $e';
  }
  final text = '$result\n${_log.join('\n')}';
  // ignore: avoid_print
  print(text);
  final pre = web.document.createElement('pre')..textContent = text;
  web.document.body!.append(pre);
  web.document.title = result;
}

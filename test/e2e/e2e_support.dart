// Ende-zu-Ende-Tests gegen einen echten, lokalen Synapse (tool/synapse/up.sh)
// mit der echten vodozemac-Bibliothek (tool/e2e.sh baut sie für den Host).
// Ohne FN_E2E=1 werden sie übersprungen, damit `flutter test` ohne Docker läuft.
import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/matrix/server_probe.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vodozemac/vodozemac.dart' as vod;

import '../support/memory_stores.dart';

/// Datenbankverzeichnis und Schlüsselspeicher eines Geräts.
typedef E2eDevice = ({String dir, MemoryKeyStore keys});

class E2e {
  static final bool enabled = Platform.environment['FN_E2E'] == '1';
  static const String skipReason = 'Setze FN_E2E=1 und starte tool/synapse/up.sh (siehe tool/e2e.sh)';
  static final String vodLib = Platform.environment['FN_VOD_LIB'] ?? '/tmp/vod-target/release/';
  static final ServerUrl server = ServerUrl.tryParse('https://localhost:18448')!;

  static bool _ready = false;
  static int _n = 0;
  static final String _run = DateTime.now().millisecondsSinceEpoch.toRadixString(36);

  /// Selbstsigniertes Testzertifikat nur hier akzeptieren; die App selbst tut das nie.
  static http.Client lenientClient() {
    final c = HttpClient()..badCertificateCallback = (cert, host, port) => host == 'localhost';
    return IOClient(c);
  }

  static Future<void> init() async {
    if (_ready) return;
    sqfliteFfiInit();
    await vod.init(libraryPath: vodLib);
    _ready = true;
  }

  /// Legt ein Konto an (offene Registrierung des Testservers) und liefert Benutzername/Passwort.
  static Future<({String user, String password})> registerUser(String prefix) async {
    final user = '$prefix-$_run-${_n++}';
    final password = 'pw-$user-12345';
    final c = lenientClient();
    final res = await c.post(
      Uri.parse('${server.uri}/_matrix/client/v3/register'),
      headers: <String, String>{'content-type': 'application/json'},
      body: json.encode(<String, Object?>{
        'username': user,
        'password': password,
        'auth': <String, String>{'type': 'm.login.dummy'},
        'inhibit_login': true,
      }),
    );
    if (res.statusCode != 200) throw StateError('Registrierung fehlgeschlagen: ${res.statusCode} ${res.body}');
    c.close();
    return (user: user, password: password);
  }

  /// [httpClient] statt des Testclients für [server], z. B. für einen anderen Testserver.
  /// Mit [device] nutzt ein zweites Gateway Datenbank und Schlüssel des ersten: wie ein Neustart der App.
  static Future<SdkMatrixGateway> newGateway({
    http.Client? httpClient,
    E2eDevice? device,
    Duration joinPollInterval = SdkMatrixGateway.rejectionPollInterval,
    Duration participantsRetryBase = SdkMatrixGateway.participantsRetryDelay,
    // #422: `false` startet das Gateway ohne die automatische Freischaltung des Avatar-Zustands für Mitglieder.
    bool ensureAvatarPermission = true,
    // #526: Einstellung „Lesebestätigung senden“ dieses Geräts; ohne Angabe an (wie die App).
    bool Function()? shareReadReceipts,
    // #311: Kassenbuch freischalten (Standard: gesperrt wie in der App).
    bool cashBooksEnabled = false,
  }) async {
    final d = device ?? await newDevice();
    return SdkMatrixGateway(
      keyStore: d.keys,
      dbDirectory: d.dir,
      probe: ServerProbe(client: lenientClient()),
      databaseOpener: (path, key) => databaseFactoryFfi.openDatabase(path),
      httpClient: httpClient ?? lenientClient(),
      joinPollInterval: joinPollInterval,
      participantsRetryBase: participantsRetryBase,
      ensureAvatarPermission: ensureAvatarPermission,
      shareReadReceipts: shareReadReceipts ?? () => true,
      cashBooksEnabled: cashBooksEnabled,
    );
  }

  static Future<E2eDevice> newDevice() async =>
      (dir: (await Directory.systemTemp.createTemp('fn_e2e')).path, keys: MemoryKeyStore());

  /// Registriert ein Konto und meldet ein neues Gerät an.
  static Future<({SdkMatrixGateway gateway, String user, String password})> loggedIn(
    String prefix, {
    E2eDevice? device,
    Duration joinPollInterval = SdkMatrixGateway.rejectionPollInterval,
    Duration participantsRetryBase = SdkMatrixGateway.participantsRetryDelay,
    bool ensureAvatarPermission = true,
    bool Function()? shareReadReceipts,
    bool cashBooksEnabled = false,
  }) async {
    await init();
    final acc = await registerUser(prefix);
    final g = await newGateway(
      device: device,
      joinPollInterval: joinPollInterval,
      participantsRetryBase: participantsRetryBase,
      ensureAvatarPermission: ensureAvatarPermission,
      shareReadReceipts: shareReadReceipts,
      cashBooksEnabled: cashBooksEnabled,
    );
    await g.restore();
    await g.login(server: server, username: acc.user, password: acc.password);
    return (gateway: g, user: acc.user, password: acc.password);
  }

  /// Meldet ein weiteres Gerät eines bestehenden Kontos an.
  static Future<SdkMatrixGateway> loginAs(String user, String password) async {
    await init();
    final g = await newGateway();
    await g.restore();
    await g.login(server: server, username: user, password: password);
    await until(() => g.initialSyncDone, what: 'Sync neues Gerät');
    return g;
  }

  /// Standard-Frist von [until] und [untilAsync]: höchstens 30 s je Aufruf, also je Wartebedingung und nicht je Test. Ein einzelner
  /// Aufruf setzt mit `timeout:` eine andere Frist (60 s etwa bei langsamen Abläufen).
  ///
  /// Zwei Fehlerfälle beenden einen Aufruf:
  /// - Die Bedingung wird in der Frist nicht wahr: `StateError('Zeitüberschreitung: <what>')`, ohne `what` `StateError('Zeitüberschreitung')`.
  /// - Die Bedingung wirft selbst: `StateError('Wartebedingung wirft (<what>): <Fehler>')`, ohne `what`
  ///   `StateError('Wartebedingung wirft: <Fehler>')`.
  ///
  /// Die Testuhr des Test-Runners läuft davon unabhängig und kann vor dieser Frist greifen (siehe E-36 in `docs/ENTSCHEIDUNGEN.md`).
  static const Duration waitTimeout = Duration(seconds: 30);

  /// Wartet, bis [cond] wahr ist (Sync läuft im Hintergrund). Fragt sofort und dann alle 150 ms.
  ///
  /// [cond] ist die Bedingung; `true` beendet das Warten. [timeout] ist die Frist dieses Aufrufs, Standard ist [waitTimeout] (30 s je
  /// Aufruf, nicht je Test). [what] benennt die Wartebedingung und steht in beiden Fehlermeldungen; ohne `what` entfällt der Name.
  ///
  /// Wird [cond] wahr, endet der Aufruf ohne Fehler und ohne weitere Abfrage; er liefert keinen Wert (`Future<void>`).
  ///
  /// Fehlerfälle:
  /// - Nach der Frist `StateError('Zeitüberschreitung: <what>')`, ohne `what` `StateError('Zeitüberschreitung')`. Die Frist wird
  ///   zwischen den Abfragen geprüft; eine Bedingung, die selbst hängt, wird nicht abgebrochen.
  /// - Wirft [cond], gleich welchen Fehler, endet der Aufruf sofort mit `StateError('Wartebedingung wirft (<what>): <Fehler>')`, ohne
  ///   `what` mit `StateError('Wartebedingung wirft: <Fehler>')`, und mit dem ursprünglichen Stack. Es wird weder weitergewartet noch
  ///   der Fehler verschluckt.
  ///
  /// Eine Bedingung, die auf noch nicht synchronisierten Zustand wartet, schreibt man null-sicher (`x?.y == z` statt `x!.y == z`), damit
  /// sie wartet, statt zu werfen.
  static Future<void> until(bool Function() cond, {Duration timeout = waitTimeout, String? what}) async {
    final end = DateTime.now().add(timeout);
    while (!_checked(cond, what)) {
      if (DateTime.now().isAfter(end)) throw StateError('Zeitüberschreitung${what == null ? '' : ': $what'}');
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// [until] für eine Bedingung, die erst den Server oder die Ablage fragen muss. Fragt sofort und dann alle 150 ms.
  ///
  /// [cond] liefert ein `Future<bool>`; `true` beendet das Warten. [timeout] ist die Frist dieses Aufrufs, Standard ist [waitTimeout]
  /// (30 s je Aufruf, nicht je Test). [what] benennt die Wartebedingung und steht in beiden Fehlermeldungen; ohne `what` entfällt der Name.
  ///
  /// Wird [cond] wahr, endet der Aufruf ohne Fehler und ohne weitere Abfrage; er liefert keinen Wert (`Future<void>`).
  ///
  /// Fehlerfälle:
  /// - Nach der Frist `StateError('Zeitüberschreitung: <what>')`, ohne `what` `StateError('Zeitüberschreitung')`. Die Frist wird
  ///   zwischen den Abfragen geprüft; eine Bedingung, die selbst hängt, wird nicht abgebrochen.
  /// - Wirft [cond], gleich welchen Fehler, im `Future` oder (bei einer Bedingung ohne `async`) schon beim Aufruf, endet der Aufruf sofort
  ///   mit `StateError('Wartebedingung wirft (<what>): <Fehler>')`, ohne `what` mit `StateError('Wartebedingung wirft: <Fehler>')`, und
  ///   mit dem ursprünglichen Stack. Es wird weder weitergewartet noch der Fehler verschluckt.
  ///
  /// Eine Bedingung, die auf noch nicht synchronisierten Zustand wartet, schreibt man null-sicher (`x?.y == z` statt `x!.y == z`), damit
  /// sie wartet, statt zu werfen.
  static Future<void> untilAsync(Future<bool> Function() cond, {Duration timeout = waitTimeout, String? what}) async {
    final end = DateTime.now().add(timeout);
    while (!await _checkedAsync(cond, what)) {
      if (DateTime.now().isAfter(end)) throw StateError('Zeitüberschreitung${what == null ? '' : ': $what'}');
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// Ruft [cond] auf und benennt jeden Fehler mit [what]. Der ursprüngliche Stack bleibt erhalten: Er führt zur Zeile der Bedingung im Test.
  static bool _checked(bool Function() cond, String? what) {
    try {
      return cond();
    } catch (e, st) {
      Error.throwWithStackTrace(_conditionError(e, what), st);
    }
  }

  /// Wie [_checked] für eine asynchrone Bedingung. Aufruf und `await` stehen beide im `try`: Eine Bedingung ohne `async` wirft schon beim
  /// Aufruf, ein Fehler im `Future` erst beim `await`; beide sollen hier benannt werden.
  static Future<bool> _checkedAsync(Future<bool> Function() cond, String? what) async {
    try {
      return await cond();
    } catch (e, st) {
      Error.throwWithStackTrace(_conditionError(e, what), st);
    }
  }

  /// Der Fehler einer werfenden Wartebedingung: `Wartebedingung wirft (<what>): <Fehler>`, ohne [what] `Wartebedingung wirft: <Fehler>`.
  static StateError _conditionError(Object error, String? what) =>
      StateError('Wartebedingung wirft${what == null ? '' : ' ($what)'}: $error');
}

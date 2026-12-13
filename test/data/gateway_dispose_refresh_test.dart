import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/matrix/server_probe.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/memory_stores.dart';

// #744: Ein abgebautes `SdkMatrixGateway` (nach `dispose()`) legt keinen Abgleichs-Timer mehr an, beginnt keinen
// Abgleich und meldet nichts mehr über `notifyListeners()`. Ohne Docker.
//
// „Kein unbehandelter Fehler“ prüft die Testzone von `test()` selbst: Sie meldet jeden unbehandelten asynchronen Fehler,
// und der Test schlägt fehl (A-02). Unter `flutter test` sind Assertions an (A-01); jede Meldung nach dem Abbau löst die
// Assertion von `ChangeNotifier` aus („A SdkMatrixGateway was used after being disposed“).

/// Echte Wartezeit nach dem Abbau (Ausnahme von STD-TEST-04 nach Entscheidung Q-02): Der Abgleich ist über einen echten
/// `Timer` von 150 ms entprellt, und der Produktivcode hat dafür keine Uhr-Naht. T4 braucht echte Ein-/Ausgabe (SQLite über
/// FFI, Mock-Server). `fake_async` steht nicht in `pubspec.yaml` und kommt nicht dazu. 400 ms liegen deutlich über 150 ms,
/// damit ein trotzdem angelegter Timer sicher feuert und ein Durchlauf danach bis zum Testende gemeldet hätte. Mit Fix
/// geschieht in der Wartezeit nichts; die Wartezeit kann daher nur die Rot-Probe auf einem sehr langsamen Rechner schwächen,
/// nie den grünen Lauf.
const Duration _settle = Duration(milliseconds: 400);

/// Obergrenze für das Warten auf den Haken `debugBeforeRefresh` bzw. auf `debugQuiet`: klarer Fehler statt
/// Test-Zeitüberschreitung.
const Duration _reachTimeout = Duration(seconds: 5);

const String _me = '@n1:hs.example';

/// Gateway ohne Anmeldung, ohne Datenbank, ohne Netz: Es wird kein Client angelegt, `_refreshOnce` nimmt den Zweig
/// `client == null` und meldet dort über `notifyListeners()` (A-04).
SdkMatrixGateway _bare() => SdkMatrixGateway(keyStore: MemoryKeyStore());

http.StreamedResponse _json(Object body, [int status = 200]) => http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(json.encode(body))),
      status,
      headers: <String, String>{'content-type': 'application/json'},
    );

/// Mock-Homeserver nach dem Muster von `local_display_name_test.dart`, reduziert: Anmeldung mit Passwort, der erste Sync
/// antwortet leer (ohne Räume, ohne Kontodaten), jeder weitere Sync wartet bis [release].
class _Hs {
  final Completer<void> _hold = Completer<void>();
  int _syncs = 0;

  void release() {
    if (!_hold.isCompleted) _hold.complete();
  }

  http.Client get client => MockClient.streaming((req, body) async {
        final path = req.url.path;
        if (path == '/_matrix/client/versions') return _json(<String, Object?>{'versions': <String>['v1.1', 'v1.11']});
        if (path == '/_matrix/client/v3/login') {
          if (req.method == 'POST') return _json(<String, Object?>{'user_id': _me, 'access_token': 'tok', 'device_id': 'DEV1'});
          return _json(<String, Object?>{
            'flows': <Object?>[<String, Object?>{'type': 'm.login.password'}],
          });
        }
        if (path.endsWith('/filter')) return _json(<String, Object?>{'filter_id': '1'});
        if (path == '/_matrix/client/v3/sync') {
          final n = _syncs++;
          if (n == 0) return _json(<String, Object?>{'next_batch': 's1'});
          await _hold.future;
          return _json(<String, Object?>{'next_batch': 's${n + 1}'});
        }
        if (req.method == 'PUT' || req.method == 'POST') return _json(<String, Object?>{});
        return _json(<String, Object?>{'errcode': 'M_UNRECOGNIZED', 'error': 'nicht vorhanden'}, 404);
      });
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('#744 AC-001 (T1a): nach dispose legt refreshReadStates() keinen Abgleichs-Timer an', () async {
    final g = _bare();
    var calls = 0;
    g.debugBeforeRefresh = () async => calls++;
    g.dispose();

    // Zählt jeden Timer, den der Aufruf in seiner Zone anlegt. Nur `dart:async`.
    var timers = 0;
    runZoned(
      g.refreshReadStates,
      zoneSpecification: ZoneSpecification(
        createTimer: (self, parent, zone, duration, f) {
          timers++;
          return parent.createTimer(zone, duration, f);
        },
        createPeriodicTimer: (self, parent, zone, period, f) {
          timers++;
          return parent.createPeriodicTimer(zone, period, f);
        },
      ),
    );
    await Future<void>.delayed(_settle);

    expect(timers, 0, reason: 'ein abgebautes Gateway plant keinen Abgleich mehr');
    expect(calls, 0, reason: 'nach dispose läuft kein Abgleich mehr');
  });

  test('#744 AC-002 (T1): nach dispose stößt refreshReadStates() keinen Abgleich an', () async {
    final g = _bare();
    var calls = 0;
    g.debugBeforeRefresh = () async => calls++;
    g.dispose();

    g.refreshReadStates();
    await Future<void>.delayed(_settle);

    expect(calls, 0, reason: 'nach dispose läuft kein Abgleich mehr');
  });

  test('#744 AC-003 (T3): ein unmittelbar vor dispose geplanter Abgleich läuft nicht', () async {
    // Schon ohne Fix grün (Charakterisierung, kein Rot-Beleg): `dispose()` bricht den entprellenden Timer `_debounce`
    // bereits ab. Der Test hält das fest, damit der Fix und spätere Änderungen es nicht verlieren.
    final g = _bare();
    var calls = 0;
    g.debugBeforeRefresh = () async => calls++;

    g.refreshReadStates();
    g.dispose();
    await Future<void>.delayed(_settle);

    expect(calls, 0, reason: 'der vor dispose geplante Abgleich ist abgebrochen');
  });

  test('#744 AC-004 (T2): ein beim dispose laufender Abgleich endet ohne Meldung und ohne unbehandelten Fehler', () async {
    final g = _bare();
    final reached = Completer<void>();
    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    var calls = 0;
    g.debugBeforeRefresh = () async {
      calls++;
      if (!reached.isCompleted) {
        reached.complete();
        await gate.future;
      }
    };

    g.refreshReadStates();
    await reached.future.timeout(_reachTimeout);
    // Der Durchlauf hält im Haken. Ohne Sperre meldete er nach dem Fortsetzen über `notifyListeners()` (Assertion), und der
    // `catch` von `_refresh()` meldete ein zweites Mal: unbehandelter Fehler.
    g.dispose();
    gate.complete();
    await Future<void>.delayed(_settle);

    expect(calls, 1, reason: 'nach dem Fortsetzen beginnt kein zweiter Durchlauf');
  });

  // Als `test()`, nicht als `testWidgets()`: `testWidgets` läuft in Scheinzeit (FakeAsync). Echte Ein-/Ausgabe (SQLite über
  // FFI, Mock-HTTP) schreitet darin nicht voran, der erste Abgleich endete nicht, und der 45-s-Timer aus
  // `.timeout(firstRefreshTimeout)` bliebe offen, was `testWidgets` als offenen Timer meldete. In `test()` endet der Abgleich
  // mit dem Fix, und `.timeout` bricht seinen Timer selbst ab.
  test('#744 AC-005 (T4): dispose während des ersten Abgleichs nach der Anmeldung: keine Meldung, kein weiterer Durchlauf',
      () async {
    final dir = await Directory.systemTemp.createTemp('fn_dispose_refresh');
    final hs = _Hs();
    final gate = Completer<void>();
    var disposed = false;
    SdkMatrixGateway? created;
    // Ein Teardown mit fester Reihenfolge, statt sich auf die umgekehrte Reihenfolge mehrerer Teardowns zu verlassen:
    // (a) Haken freigeben, (b) nur falls der Test vor `dispose()` abbrach: abbauen (sonst liefe der Sync-Loop nach
    // `release()` ungebremst weiter), (c) wartenden Sync freigeben, (d) Verzeichnis löschen.
    // Kein `close()` nach `dispose()`: `dispose()` in sdk_matrix_gateway.dart ruft `_client?.dispose().ignore()` und
    // `_http.close()`, setzt `_client` aber nicht auf `null`; `close()` nimmt `_client`, setzt ihn auf `null` und baut
    // denselben Client mit `await c?.dispose()` ein zweites Mal ab. Ob das SDK das verträgt, ist nicht belegt und hier nicht
    // nötig.
    // Das Vorbild `local_display_name_test.dart` ruft `close()` nur, weil es `dispose()` nicht aufruft.
    addTearDown(() async {
      if (!gate.isCompleted) gate.complete();
      if (!disposed) created?.dispose();
      hs.release();
      await dir.delete(recursive: true);
    });

    final g = created = SdkMatrixGateway(
      keyStore: MemoryKeyStore(),
      dbDirectory: dir.path,
      probe: ServerProbe(client: hs.client),
      databaseOpener: (path, key) => databaseFactoryFfi.openDatabase(path),
      httpClient: hs.client,
    );

    // `restore()` gleicht selbst ab (endet in sdk_matrix_gateway.dart mit `await _refresh()`), und ein Anmeldestatus-Ereignis
    // aus `client.init` kann über `_loginSub` (sdk_matrix_gateway.dart:1125–1126) einen entprellten Abgleich planen. Erst
    // wenn das Gateway ruhig ist, wird der Haken gesetzt; sonst träfe womöglich dieser Nachzügler den Haken statt des ersten
    // Abgleichs nach dem Sync.
    await g.restore();
    final quietBy = DateTime.now().add(_reachTimeout);
    while (!g.debugQuiet) {
      if (DateTime.now().isAfter(quietBy)) fail('Gateway nach restore() nicht innerhalb von $_reachTimeout ruhig');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    final reached = Completer<void>();
    var calls = 0;
    g.debugBeforeRefresh = () async {
      calls++;
      if (!reached.isCompleted) {
        reached.complete();
        await gate.future;
      }
    };

    // Nicht abwarten: `login` wartet auf den ersten Abgleich, der im Haken hält. Scheitert es nach dispose im SDK, ist das
    // nicht Gegenstand des Tests und darf nicht als unbehandelter Fehler zählen. Das Future kann im abgebauten SDK hängen
    // und wird deshalb auch am Ende nicht abgewartet.
    g.login(server: ServerUrl.tryParse('hs.example')!, username: 'n1', password: 'geheim123').ignore();
    // Der erste Sync startet `_firstRefresh`, dessen Durchlauf jetzt im Haken hält.
    await reached.future.timeout(_reachTimeout);

    // Reihenfolge (AC-005, DoD-01): Warum `await _refresh()` aus `login()` (connection.dart:75) erst nach dem Ende des ersten
    // Durchlaufs kommt und ohne Eingangssperre einen zweiten Durchlauf startet, statt sich über `_refreshAgain` anzuhängen.
    // - Gateway-Seite (am Code belegt): Den ersten Durchlauf startet der Sync-Listener (sdk_matrix_gateway.dart:1102,
    //   `_firstRefresh()` :1111), während `client.login` noch läuft; der Haken hält ihn an. Nach `gate.complete()` endet er
    //   ohne Ein-/Ausgabe: Ohne Familie (leere erste Antwort) nimmt `_refreshOnce` den Zweig `room == null`, dessen einziges
    //   `await` (`_syncContactsOnly`) nur bei eingeschaltetem Kontaktbereich läuft, und der ist aus (`ContactPolicy.off`,
    //   direct_chats.dart:102); ist der Client nach dispose nicht mehr angemeldet, nimmt er den Zweig `client == null ||
    //   !client.isLogged()`, ebenfalls ohne `await`. Der Durchlauf endet also innerhalb derselben Microtask-Folge, und
    //   `finally` setzt `_refreshRun = null`.
    // - `login()` steht zu diesem Zeitpunkt noch in `await client.login(…)` (connection.dart:65). Dass das SDK `onSync` schon
    //   während der Verarbeitung des ersten Syncs aufruft und aus `login` erst danach (nach Datenbank-Ein-/Ausgabe über FFI,
    //   also mindestens einem weiteren Durchgang der Ereignisschleife) zurückkehrt, ist aus dem beobachteten Verhalten
    //   geschlossen, nicht am SDK-Quelltext (`matrix`, `Client.login` → `init`) belegt.
    // - Beobachtet: Probe P3 der geprüften Lösung, ohne Eingangssperre in `_refresh()` deterministisch
    //   `Expected: <1> Actual: <2>` in 6 bis 12 Läufen, der zweite Aufruf des Hakens mit Stack über `connection.dart 75:13`
    //   (`_ConnectionModule.login`).
    // Mit Fix ist der Test in beiden denkbaren Reihenfolgen grün: Hängt sich `login()` an den laufenden Durchlauf an, wirft
    // dieser unter Assertions am ersten `notifyListeners()`; die Sperre im `catch` beendet ihn, ohne dass die
    // Schleifenbedingung ausgewertet wird. In Release verhinderte die Schleifenbedingung den zweiten Durchlauf (AC-007, ohne
    // Test). „Kein unbehandelter Fehler“ hängt an den Sperren im `catch` von `_refresh()` und im `whenComplete` von
    // `_firstRefresh()`.
    g.dispose();
    disposed = true;
    gate.complete();
    await Future<void>.delayed(_settle);

    expect(calls, 1, reason: 'nach dispose beginnt kein weiterer Abgleich, auch nicht aus login()');
  });
}

// Ausnahme von STD-TEST-01 nach Entscheidung Q-01, nur für AC-007 und AC-008; beide haben keinen eigenen Test. Vorgabe der
// Auftragsliste `docs/qg-auftraege-release-1.3.md` (Auftrag 0, #744, 12.12.2026): „Schleifenbedingung und `live_baseline`
// als ‚ohne Test‘ nennen“.
// - AC-007, Schleifenbedingung `while (_refreshAgain && !_disposed)` in `_refresh()`: Unter `flutter test` (Assertions an)
//   wirft der Durchlauf nach dispose am ersten `notifyListeners()`, und die Sperre im `catch` beendet ihn; die Bedingung
//   wirkt erst ohne Assertions (Release) und ist hier nicht beobachtbar.
// - AC-008, Sperre `if (_disposed || generation != _liveGeneration) return;` im Rückruf von `_trackLive`
//   (`live_baseline.dart`): ohne eigenen Test nach der Entscheidung Q-01 (Vorgabe der Auftragsliste, siehe oben).
// Nachweis für beide per Code-Review des Diffs; der PR nennt die Ausnahme.

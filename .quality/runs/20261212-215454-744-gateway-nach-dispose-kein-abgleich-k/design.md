# Lösungsentwurf: #744 Gateway nach dispose: kein Abgleich, kein Timer, keine Meldung

## Bezug
Anforderungen v1 (`requirements.md`, gesperrt mit `qg req lock`, Hash 047080c3…), AC-001, AC-002, AC-003, AC-004, AC-005,
AC-007, AC-008; Nachweise DoD-01 bis DoD-06; Entscheidungen Q-01 bis Q-04. Grundlage ist die geprüfte Lösung (Fassung 3) aus
Issue #744 und die Vorgabe in `docs/qg-auftraege-release-1.3.md`, Zeile 72 (Auftrag 0). Code-Stand: `main` d5e48435
(= Branch `fix/744-gateway-nach-dispose`). Zeilenangaben gelten für diesen Stand und dienen den Prüfern als Belegstellen;
verankert wird in Code- und Testkommentaren nach Inhalt (Signatur bzw. zitierte Anweisung), nicht nach Zeilennummer (siehe
„Aufbau der Datei“ und „Dokumentationsplan“).

## Lösungsansatz
`dispose()` setzt `_disposed = true` (sdk_matrix_gateway.dart:2012), hält aber vier asynchrone Wege nicht an, über die ein
abgebautes Gateway weiterarbeitet und `notifyListeners()` ruft (Debug/Test: Assertion „A SdkMatrixGateway was used after
being disposed“). Die Lösung setzt **sechs Sperren auf das vorhandene Feld `_disposed`**, jede an dem Punkt, an dem ein Weg
neue Arbeit beginnt oder meldet:

| Nr. | Ort | Sperre | Weg |
|---|---|---|---|
| S1 | `_scheduleRefresh()` Eingang | `if (_disposed) return;` | 1 |
| S2 | `_refresh()` Eingang | `if (_disposed) return Future<void>.value();` | 1, direkte Aufrufer (`login`, `restore`) |
| S3 | `_refresh()` erste Anweisung im `catch` | `if (_disposed) { done.complete(); return; }` | 2 |
| S4 | `_refresh()` Schleifenbedingung | `while (_refreshAgain && !_disposed)` | 2 |
| S5 | `_firstRefresh()` Eingang des `whenComplete` | `if (_disposed) return;` | 3 |
| S6 | `live_baseline.dart` Rückruf in `_trackLive` | `if (_disposed \|\| generation != _liveGeneration) return;` + `bool get _disposed;` | 4 |

Das ist das bestehende Muster des Projekts: Rückrufe nach einem `await` prüfen `_disposed` (z. B. sdk_matrix_gateway.dart
:1837, :1844, :1850; `setContactPolicy` in direct_chats.dart:106), Mixins deklarieren `bool get _disposed;` (avatars.dart:11,
contact_group_admin.dart:11, direct_chats.dart:20). Die Sperren sind fail-closed: nach dem Abbau wird nichts mehr geplant,
begonnen oder gemeldet.

Verworfene Alternativen (mit Grund):
- **Sperre nur in `notifyListeners()` überschreiben** (`if (_disposed) return; super.notifyListeners();`): verdeckt jede
  Nutzung nach dispose auch an Stellen außerhalb des Auftrags, lässt aber Timer und Durchläufe weiterlaufen (STD-PERF-07
  verfehlt) und nimmt Debug-Läufen die Assertion als Warnsignal. Nicht Teil der geprüften Lösung.
- **Laufenden Abgleich abbrechen** (Abbruch-Token durch `_refreshOnce` reichen, SDK-Anfragen abbrechen): großer Eingriff in
  den zentralen Abgleich, berührt jeden `await`; laut Anforderung Out of Scope.
- **Sperren bei allen Aufrufern von `_scheduleRefresh()`**: viele Stellen (Zeitleisten-Rückrufe, `_backfill`
  calendar_data.dart:89, Listener), leicht unvollständig; eine Sperre am Eingang deckt alle ab. Bestehende Sperren bei
  Aufrufern bleiben unverändert (DoD-04).
- **Siebte Sperre in `_watchJoinRequest()`/`_pollRejection()`** (Nachlauf eines laufenden Durchlaufs, siehe „Algorithmen …“
  und „Risiken“): nicht Teil der freigegebenen Anforderungen (sechs Sperren; „Abbruch eines laufenden Abgleichs“ Out of
  Scope); wäre eine Änderung der Anforderungen. Vorschlag für ein Folge-Issue an den Herausgeber (siehe „Risiken“).
- **`fake_async` für die Tests**: neue Abhängigkeit, ausgeschlossen (Q-02, pubspec.yaml bleibt unverändert).
- **`testWidgets` für T4**: Scheinzeit (FakeAsync) hält echte Ein-/Ausgabe (SQLite über FFI, Mock-HTTP) an; siehe T4.

## Betroffene Komponenten und Schnittstellen
Keine öffentliche Schnittstelle ändert sich, kein Breaking Change. Alle geänderten Member sind privat (Bibliotheksteil von
`sdk_matrix_gateway.dart`). Neu ist nur die abstrakte Deklaration `bool get _disposed;` im privaten Mixin
`_LiveBaselineModule`; die Klasse erfüllt sie bereits mit `@override bool _disposed = false;` (sdk_matrix_gateway.dart:303–304),
dort ist keine Änderung nötig.

Verhaltensänderung nur für ein abgebautes Gateway: `_refresh()` liefert nach dispose ein erfülltes `Future<void>`
(`Future<void>.value()`), auch für direkte Aufrufer (`login()` connection.dart:75, `restore()` sdk_matrix_gateway.dart:1211).
Ein lebendes oder nur geschlossenes Gateway (`close()` setzt `_disposed` nicht, :1255–1285) verhält sich unverändert.

### Soll-Code je Datei (DoD-04: jede Sperre mit Kommentar, Verweis auf #744 und Grund)
Die Kommentare im Produktivcode nennen keine Zeilennummern, sondern Methoden und Anweisungen (STD-DOC-05); der Fix fügt
selbst Zeilen ein, Zeilenangaben veralteten sofort.

**`lib/data/matrix/sdk_matrix_gateway.dart`**

S1, `_scheduleRefresh()` (heute :1688–1694):
```dart
  @override
  void _scheduleRefresh() {
    // #744: Ein abgebautes Gateway plant keinen Abgleich mehr. Das SDK ruft `onUpdate` einer Zeitleiste direkt aus
    // `Timeline._requestEvents` auf, auch aus `_backfill` nach dispose; `cancelSubscriptions()` hält diesen Aufruf nicht auf.
    if (_disposed) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), () {
      _refresh().ignore();
    });
  }
```

S2, S3, S4, `_refresh()` (heute :1746–1778); die Dokumentation der Methode erhält einen Satz zum Abbau, damit sie nicht
veraltet (STD-DOC-05):
```dart
  /// Zustandsabgleich, nie parallel: Ein Aufruf während eines laufenden Abgleichs löst genau
  /// einen weiteren Durchlauf aus und wartet auf dessen Ende. Nach [dispose] beginnt kein Durchlauf mehr (#744).
  @override
  Future<void> _refresh() {
    // #744: Nach dispose beginnt kein Durchlauf mehr, auch nicht für direkte Aufrufer wie `login()` und `restore()`, die
    // erst nach einem `await` hier ankommen. Sie erhalten ein erfülltes Future und enden ohne Fehler.
    if (_disposed) return Future<void>.value();
    final running = _refreshRun;
    if (running != null) {
      _refreshAgain = true;
      return running;
    }
    final done = Completer<void>();
    _refreshRun = done.future;
    () async {
      try {
        do {
          _refreshAgain = false;
          await _refreshOnce();
          // #744: Ein während des Durchlaufs angemeldeter weiterer Durchlauf entfällt, wenn das Gateway inzwischen
          // abgebaut ist (in Release wirft `notifyListeners()` nach dispose nicht, die Schleife liefe sonst weiter).
        } while (_refreshAgain && !_disposed);
        done.complete();
      } catch (e) {
        // #744: Nach dispose still enden. Der Fehler (auch die Assertion von `notifyListeners()` nach dispose) betrifft ein
        // Gateway, das niemand mehr nutzt: keine Meldung, kein Protokoll, `done` erfüllt statt mit Fehler.
        if (_disposed) { done.complete(); return; }
        // Der Abgleich hat Zeitleisten und Nachrichtenlisten womöglich schon aktualisiert, bevor ein
        // späterer Schritt scheiterte. Ohne Meldung blieben neue Nachrichten unsichtbar, bis ein
        // anderer Anlass die Oberfläche neu aufbaut (#77).
        AppLog.e('gateway', 'Abgleich fehlgeschlagen', e);
        notifyListeners();
        done.completeError(e);
      } finally {
        _refreshRun = null;
      }
    }();
    // Ohne Zuhörer (z. B. entprellter Abgleich) darf ein Fehler nicht unbehandelt bleiben.
    done.future.ignore();
    return done.future;
  }
```
Hinweis zur Schreibweise von S3 (bewusst, für den PR-Text vorgesehen): Die Anforderung (AC-004) verlangt den Wortlaut
`if (_disposed) { done.complete(); return; }` wörtlich; er steht deshalb einzeilig im Code, damit er per Textsuche prüfbar ist.
Das Projekt hat keine Formatprüfung (`dart format` weder in `analysis_options.yaml` noch in den Workflows); `flutter analyze`
meldet die Form nicht. Der Kommentar steht vor der Anweisung; die Sperre ist damit die erste **Anweisung** im `catch`.
`return` im `catch` lässt das `finally` laufen (`_refreshRun = null`).

S5, `_firstRefresh()` (heute :1144–1155):
```dart
  void _firstRefresh() {
    if (_firstRefreshRunning) return;
    _firstRefreshRunning = true;
    _refresh().timeout(firstRefreshTimeout).catchError((Object e) {
      AppLog.e('gateway', 'Erster Abgleich fehlgeschlagen', e);
    }).whenComplete(() {
      // #744: Nach dispose weder melden noch neu planen. `_firstRefreshRunning` bleibt dann `true`; harmlos, denn dispose
      // beendet das Sync-Abo (`_syncSub`), über das allein `_firstRefresh()` aufgerufen wird.
      if (_disposed) return;
      _firstRefreshRunning = false;
      _syncedOnce = true;
      notifyListeners();
      _scheduleRefresh();
    });
  }
```

**`lib/data/matrix/gateway/live_baseline.dart`**

S6, Deklaration im Mixin (nach `set _pendingSeed(…)`, heute :18) und Rückruf in `_trackLive` (heute :48–53):
```dart
  Future<DateTime?>? get _pendingSeed;
  set _pendingSeed(Future<DateTime?>? value);
  bool get _disposed;
```
```dart
    seed.catchError((Object _) => null).then((value) {
      // #744: Ein abgebautes Gateway übernimmt keinen Startwert mehr und meldet nicht (`notifyListeners()` nach dispose).
      if (_disposed || generation != _liveGeneration) return;
      _liveFirstPending = false;
      _liveSince = SdkMatrixGateway._capLive(SdkMatrixGateway._later(value, _maxServerTs) ?? DateTime.now().toUtc());
      notifyListeners();
    });
```

`dispose()`, `close()`, `login()` (connection.dart), `invitations.dart` und alle Aufrufer von `_scheduleRefresh()` bleiben
unverändert.

## Datenfluss und Vertrauensgrenzen

### Die vier Wege vor und nach dem Fix
| Weg | Heute (ohne Fix) | Mit Fix |
|---|---|---|
| 1: SDK ruft `Timeline.onUpdate` (Familien-Zeitleiste :1858, privat calendar_data.dart:73) bzw. `_backfill` ruft `_scheduleRefresh()` (calendar_data.dart:89); ebenso jeder öffentliche Auslöser wie `refreshReadStates()` (:1028) | neuer `Timer(150 ms)` → `_refresh()` → `_refreshOnce()` → `notifyListeners()` (:1785/:1828/:1896) → Assertion → `catch` → `AppLog.e` + `notifyListeners()` (:1769) wirft erneut → unbehandelter Fehler, `done` bleibt offen | S1: kein Timer. Käme ein Aufruf doch bis `_refresh()` (direkter Aufrufer), S2: erfülltes Future, kein Durchlauf |
| 2: Durchlauf läuft beim dispose (wartet in einem `await` von `_refreshOnce`) | setzt fort, meldet → Assertion → `catch` meldet erneut → unbehandelter Fehler; ist `_refreshAgain` gesetzt, folgt ein weiterer Durchlauf | Durchlauf läuft bis zu seinem nächsten Wurf bzw. Ende weiter (kein Abbruch, Out of Scope; Nachlauf siehe „Algorithmen …“). Wirft er (in Debug spätestens am ersten `notifyListeners()`), S3: `done.complete()`, still; die Schleifenbedingung wird dann nicht ausgewertet. Endet er ohne Wurf (Release), S4: kein weiterer Durchlauf |
| 3: `_firstRefresh()` → `.timeout(45 s).catchError(…).whenComplete(…)` | `whenComplete` ruft nach dispose `notifyListeners()` und `_scheduleRefresh()`, auch nach Ablauf der 45 s | S5: `whenComplete` kehrt sofort zurück. Weil S3 `done` erfüllt, endet `.timeout` sofort und bricht seinen 45-s-Timer ab |
| 4: `_trackLive` → `seed…then(…)` | prüft nur die Generation, meldet nach dispose | S6: kehrt ohne Zustandsänderung zurück |

Direkte Aufrufer: `login()` erreicht nach `await client.login(…)` und `await _adoptProvider(…)` die Zeile
`await _refresh();` (connection.dart:75) und `restore()` die Zeile :1211. Nach dispose liefert S2 ihnen ein erfülltes Future;
`login()` endet dann normal (Rückgabe ohne Wirkung, das Gateway ist abgebaut).

### Vertrauensgrenzen und STRIDE (kurz)
Keine neue Eingabe, keine neue Grenze, keine Datenklasse betroffen. Grenze Homeserver → SDK → Gateway unverändert; es wird
nichts validiert oder kodiert, weil keine Daten neu verarbeitet werden. Keine Geheimnisse im Code; im Test nur das
Mock-Passwort `geheim123` und das Mock-Token wie im Vorbild `local_display_name_test.dart` (STD-SEC-04).
- S (Spoofing), T (Tampering), R (Repudiation), I (Information Disclosure), E (Elevation of Privilege): unverändert.
- D (Denial of Service): leicht verbessert; ein abgebautes Gateway plant keine Abgleichs-Timer und beginnt keine Durchläufe
  mehr. Der Nachlauf eines beim dispose laufenden Durchlaufs (siehe unten) bleibt wie heute.
- Fail-closed (STD-SEC-10): nach dispose wird nichts mehr gemeldet. Der stille `catch` schreibt kein `AppLog.e`; damit wird
  auch nichts protokolliert, was personenbezogen sein könnte.

## Algorithmen, Datenmengen und Ressourcen
- Hot Path `_scheduleRefresh()` (viele Aufrufe je Sync, je Zeitleisten-Ereignis): zusätzlich ein Lesezugriff auf ein `bool`,
  O(1), keine Allokation. `_refresh()`: ein `bool`-Lesezugriff am Eingang, einer je Schleifenrunde, einer im `catch`; nach
  dispose eine Allokation (`Future<void>.value()`), nur auf einem toten Gateway. `_trackLive`: ein zusätzlicher
  Lesezugriff je erstem Sync. Keine messbare Zusatzlast; kein Budget, kein Lasttest (STD-TEST-07 entfällt).
- Ressourcen (STD-PERF-07), genau abgegrenzt:
  - **Nach dispose 0 neue Abgleichs-Timer (`_debounce`) und 0 neue Durchläufe** von `_refresh()`; der 45-s-Timer aus
    `.timeout` endet mit dem erfüllten `done`. Das ist die Wirkung, die AC-001 bis AC-005 verlangen und T1a, T1, T2, T4
    prüfen.
  - **Nicht abgedeckt: Nachlauf eines beim dispose bereits laufenden Durchlaufs.** Er arbeitet bis zu seinem nächsten Wurf
    (Debug: erstes `notifyListeners()`) bzw. bis zu seinem Ende (Release, dort wirft `notifyListeners()` nicht) weiter und
    kann in dieser Zeit noch Ressourcen anlegen, die `dispose()` nicht mehr freigibt, weil es schon gelaufen ist:
    - Ablehnungs-Abfrage: Im Zweig ohne Familie prüft `_refreshOnce` vor seinem `notifyListeners()` (:1828) die Bedingung
      `_joinRequest() != null && !_joinRejected && _rejectionTimer == null` (:1824) und ruft `_watchJoinRequest()` (:1825)
      sowie `_pollRejection('start')` (:1826). `dispose()` hat `_rejectionTimer` über `_stopWatchingJoinRequest()` (:2017,
      invitations.dart:104–107) schon auf `null` gesetzt; die Bedingung ist also erfüllt, und `_watchJoinRequest()` legt einen
      neuen `Timer.periodic(_joinPollInterval, …)` an (invitations.dart:101), den kein Abbau mehr abbricht. `_pollRejection`
      (invitations.dart:132–164) prüft `_disposed` nicht. Ob sich der Timer über den Zweig
      `c == null || !c.isLogged()` → `_stopWatchingJoinRequest()` (invitations.dart:135–137) selbst beendet, hängt davon ab,
      ob der abgebaute SDK-Client noch als angemeldet gilt; das ist am SDK nicht nachgelesen und wird nicht als Abhilfe
      gezählt. Voraussetzung: offene Beitrittsanfrage ohne Familie und ein Durchlauf, der beim dispose in einem `await` vor
      :1824 steht (z. B. `debugBeforeRefresh` :1781 oder `_syncContactsOnly` :1812).
    - Zeitleisten-Abos: Steht der Durchlauf vor `room.getTimeline(…)` (:1857, ebenso calendar_data.dart:72 und die
      `getTimeline`-Aufrufe in book_sync.dart:220, contact_chats.dart:514, contact_groups.dart:444, direct_chats.dart:169),
      legt er nach dispose noch eine Zeitleiste mit Abos an und startet `_backfill` (:1865); `cancelSubscriptions()` in
      `dispose()` hat diese Zeitleiste nicht mehr erreicht. Vor allem in Release, wo der Durchlauf bis zum Ende läuft; in
      Debug, wenn zwischen Fortsetzung und `getTimeline` kein `notifyListeners()` liegt. Deren Rückrufe planen mit S1 keinen
      Abgleich mehr.
  - Diese Fälle fallen unter Out of Scope „Abbruch laufender SDK-Anfragen oder eines laufenden Abgleichs“ der freigegebenen
    Anforderungen. Eine siebte Sperre (z. B. `if (_disposed) return;` in `_watchJoinRequest()` und am Eingang von
    `_pollRejection`) wäre eine Änderung der Anforderungen und ist nicht Teil dieses Runs; siehe „Risiken“ (Folge-Issue).
  - Paginierung, Streaming, Batching: nicht berührt.
- Nebenläufigkeit: Dart-Isolate, ein Thread. `dispose()` setzt `_disposed` synchron als erste Anweisung; jede Sperre liest
  das Feld an einem Fortsetzungspunkt nach einem `await` oder am Eingang. Es gibt kein Zwischenfenster, in dem ein
  Fortsetzungspunkt einen halb gesetzten Zustand sähe. Verbleibendes Fenster (Out of Scope, oben beschrieben): ein laufender
  `_refreshOnce` arbeitet bis zu seinem nächsten Wurf bzw. Ende weiter.
- Speicher: unverändert (der beschriebene Nachlauf besteht schon heute und wird durch den Fix nicht größer).

## Fehlerbehandlung
- Fehlerklassen nach dispose: (a) Assertion von `ChangeNotifier` (`FlutterError`, nur Debug/Test), (b) beliebige Fehler des
  letzten Durchlaufs (z. B. abgebauter SDK-Client). Beide fängt S3 still: `done.complete()`, kein `AppLog.e`, kein
  `notifyListeners()`. Kein leerer `catch` (STD-CODE-06): der Zweig erfüllt `done` und ist begründet kommentiert.
- `_refresh()` nach dispose liefert ein **erfülltes** Future (`Future<void>.value()` bei S2, `done.complete()` bei S3), nie
  `completeError`: Wartende (`login`, `restore`, `.timeout` in `_firstRefresh`) enden ohne Fehler.
- `_firstRefreshRunning` bleibt nach dispose `true` (S5 kehrt vor dem Zurücksetzen zurück). Harmlos: `_firstRefresh()` wird
  nur aus dem Sync-Listener aufgerufen (:1111), den dispose beendet (:2020).
- Läuft der erste Durchlauf nach dispose länger als 45 s, schreibt `catchError` in `_firstRefresh` weiterhin „Erster Abgleich
  fehlgeschlagen“ (nur Kategorie und Fehlertyp über `AppLog.e`, unverändert); danach kehrt S5 zurück. Kein neues Logging.
- Verhalten nach außen: keine Meldung, keine Interna. Lebendes Gateway: Fehlerbehandlung unverändert (`AppLog.e`,
  `notifyListeners()`, `completeError`, #77).

## Abhängigkeiten
Keine. Keine neuen Pakete; `pubspec.yaml` bleibt unverändert (insbesondere kein `fake_async`). Die Tests nutzen nur
`dart:async`, `dart:convert`, `dart:io`, `flutter_test`, `http`/`http/testing`, `sqflite_common_ffi` (alle bereits im Einsatz,
siehe `local_display_name_test.dart`), `test/support/memory_stores.dart` und, nur falls der Mock es braucht,
`test/support/sync_requests.dart` (`isRejectionPoll`, siehe Testentwurf).

## Abbildung AC → Umsetzung
| AC | Komponente/Funktion | Testart |
|---|---|---|
| AC-001 | S1 `_scheduleRefresh()` | Unit, T1a (Timer-Zählung per `ZoneSpecification`) |
| AC-002 | S1, S2 | Unit, T1 |
| AC-003 | bestehendes `_debounce?.cancel()` in `dispose()` (:2016) | Unit, T3 (Charakterisierung, schon ohne Fix grün) |
| AC-004 | S3 (`catch`) | Unit, T2 |
| AC-005 | S2 (Eingang), S3, S5 (`whenComplete`) | Integration ohne Docker, T4 (Mock-HTTP, SQLite über FFI, `test()`) |
| AC-007 | S4 Schleifenbedingung | ohne Test, Code-Review (Ausnahme STD-TEST-01, Q-01); durch keinen Test belegt, auch nicht durch T4 |
| AC-008 | S6 `live_baseline.dart` | ohne Test, Code-Review (Ausnahme STD-TEST-01, Q-01) |

## Testentwurf (`test/data/gateway_dispose_refresh_test.dart`, neu)
Test-first (STD-TEST-02): Die Datei entsteht vor den Sperren; T1, T1a, T2, T4 sind am Stand d5e48435 rot, T3 grün. Die Tests
werden vor dem Design-Gate vom Test-Autor an diesen Entwurf angeglichen und sind danach eingefroren. Der Implementierer
ändert keine Tests; Abweichungen meldet er nur über ein TEST-ISSUE.

### Aufbau der Datei
- Kopfkommentar: Zweck (#744), Bedeutung von „kein unbehandelter Fehler“ (die Testzone von `test()` meldet jeden
  unbehandelten asynchronen Fehler, Assertions sind unter `flutter test` an, A-01/A-02).
- **Verankerung von Code-Stellen in Kommentaren nach Inhalt (STD-DOC-05):** Kommentare der Testdatei, die Stellen in
  `lib/data/matrix/sdk_matrix_gateway.dart` ab Zeile 1144 (Stand d5e48435, also ab `_firstRefresh()`) nennen, verankern sie
  nach Inhalt, also über Methodenname oder zitierte Anweisung (z. B. „Zweig `room == null` in `_refreshOnce`“, „erstes
  `notifyListeners()` in `_refreshOnce`“, „`_debounce?.cancel()` in `dispose()`“, „`_client?.dispose().ignore()` in
  `dispose()`“), nicht nach Zeilennummer. Dasselbe gilt für `lib/data/matrix/gateway/live_baseline.dart`. Grund: Der Fix
  fügt in `_firstRefresh()`, `_scheduleRefresh()`, `_refresh()` und `live_baseline.dart` Zeilen ein, während die Tests vor
  der Implementierung eingefroren werden; Zeilennummern im Testkommentar wären nach dem Fix falsch und könnten vom
  Implementierer nicht mehr berichtigt werden. Vor Zeile 1144 verschiebt der Fix nichts; auch dort ist die Verankerung nach
  Inhalt vorzuziehen. Zeilen in Dateien, die der Fix nicht ändert (z. B. `connection.dart`), und Stack-Angaben aus einem
  beobachteten Lauf (`connection.dart 75:13 _ConnectionModule.login`) dürfen bleiben. Die Zeilenangaben in diesem Entwurf
  sind Belegstellen für die Prüfer am Stand d5e48435, keine Vorlage für den Wortlaut der Kommentare. Für die Kommentare im
  Produktivcode gilt dieselbe Regel (Soll-Code oben, ohne Zeilennummern).
- Konstante `_settle = Duration(milliseconds: 400)` mit **Begründungskommentar zur echten Wartezeit (Q-02, DoD-04)**, Inhalt:
  Ausnahme von STD-TEST-04 nach Entscheidung Q-02; der Abgleich ist über einen echten `Timer` von 150 ms entprellt, ohne
  Uhr-Naht im Produktivcode; T4 braucht echte Ein-/Ausgabe (SQLite, Mock-Server); `fake_async` steht nicht in `pubspec.yaml`;
  400 ms liegen deutlich über 150 ms, damit ein trotzdem angelegter Timer sicher feuert und ein Durchlauf danach bis zum
  Testende gemeldet hätte. Mit Fix geschieht in der Wartezeit nichts; die Wartezeit kann daher nur die Rot-Probe auf einem
  sehr langsamen Rechner schwächen, nie den grünen Lauf.
- Konstante `_reachTimeout = Duration(seconds: 5)`: Obergrenze für das Warten auf den Haken (klarer Fehler statt
  Test-Zeitüberschreitung).
- Hilfe `_bare()` = `SdkMatrixGateway(keyStore: MemoryKeyStore())`: ohne Anmeldung, ohne Datenbank, ohne Netz (es wird kein
  Client angelegt; `_refreshOnce` nimmt den Zweig `client == null` :1783–1786, A-04).
- Mock-Homeserver `_Hs` nach `local_display_name_test.dart` (:57–94), reduziert: `/versions`, `/login` (GET Flows, POST
  `user_id`/`access_token`/`device_id`), `…/filter`, `/sync` (erste Antwort `{'next_batch': 's1'}` ohne Räume und ohne
  Kontodaten, jede weitere wartet auf `_hold` bis `release()`), PUT/POST → `{}`, sonst 404. Kein `/profile/`-Zähler, keine
  Familie. Die Weiche `isRejectionPoll` (test/support/sync_requests.dart) nur, falls sie für einen stabilen Mock nötig ist,
  nach Vorbild `local_display_name_test.dart` (:85); ohne Beitrittsanfrage gibt es keine Ablehnungsabfrage, sie ist daher
  entbehrlich, wenn T4 ohne sie stabil läuft. Beides ist zulässig; die Entscheidung trifft der Test-Autor.
- Die neue Datei nennt keinen der in `test/tool/removed_paths_test.dart` geprüften Ordner (DoD-04).
- `setUpAll(sqfliteFfiInit)`.

### T1a – AC-001
- Name: `'#744 AC-001 (T1a): nach dispose legt refreshReadStates() keinen Abgleichs-Timer an'`
- Ablauf: `g = _bare()`, Zähler `calls`, `g.debugBeforeRefresh = () async => calls++`, `g.dispose()`. Dann
  `runZoned(g.refreshReadStates, zoneSpecification: ZoneSpecification(createTimer: …, createPeriodicTimer: …))`; beide
  Rückrufe erhöhen `timers` und reichen an `parent` weiter. Danach (außerhalb der Zone) `await Future<void>.delayed(_settle)`.
- Erwartung: `timers == 0`, `calls == 0`, kein unbehandelter Fehler. Nur `dart:async`.
- Rot ohne S1: `Timer(150 ms)` wird in der Zone angelegt (`timers == 1`).

### T1 – AC-002
- Name: `'#744 AC-002 (T1): nach dispose stößt refreshReadStates() keinen Abgleich an'`
- Ablauf: wie T1a ohne Zone: `dispose()`, `refreshReadStates()`, 400 ms warten.
- Erwartung: `calls == 0`, kein unbehandelter Fehler.
- Rot ohne Fix: Timer feuert → Durchlauf → `calls == 1`, Assertion aus `notifyListeners()` (:1785) und aus dem `catch`
  (:1769) → unbehandelter Fehler. Grün schon mit S1 allein oder S2 allein (siehe Gegenproben).

### T3 – AC-003
- Name: `'#744 AC-003 (T3): ein unmittelbar vor dispose geplanter Abgleich läuft nicht'`
- Ablauf: `refreshReadStates()`, direkt danach `dispose()` (kein `await` dazwischen), 400 ms warten.
- Erwartung: `calls == 0`, kein unbehandelter Fehler.
- Kommentar im Test: schon ohne Fix grün (Charakterisierung, kein Rot-Beleg); `dispose()` bricht `_debounce` bereits ab
  (`_debounce?.cancel()` in `dispose()`, am Stand :2016; im Kommentar nach Inhalt verankert); der Test hält das fest.

### T2 – AC-004
- Name: `'#744 AC-004 (T2): ein beim dispose laufender Abgleich endet ohne Meldung und ohne unbehandelten Fehler'`
- Ablauf: `reached`/`gate` als `Completer<void>`; `addTearDown` erfüllt `gate`, falls offen. Haken: `calls++`; beim ersten
  Aufruf `reached.complete()` und `await gate.future`. `refreshReadStates()`, `await reached.future.timeout(_reachTimeout)`,
  `g.dispose()`, `gate.complete()`, 400 ms warten.
- Erwartung: `calls == 1`, kein unbehandelter Fehler.
- Rot ohne S3: Fortsetzung → `notifyListeners()` wirft (Assertion) → `catch` → `notifyListeners()` wirft erneut → unbehandelter
  Fehler.

### T4 – AC-005
- Name: `'#744 AC-005 (T4): dispose während des ersten Abgleichs nach der Anmeldung: keine Meldung, kein weiterer Durchlauf'`
- Form: `test()`, nicht `testWidgets()`. **Kommentar im Test (F-4, präzisiert):** `testWidgets` läuft in Scheinzeit
  (FakeAsync); echte Ein-/Ausgabe (SQLite über FFI, Mock-HTTP) schreitet darin nicht voran, der erste Abgleich endete nicht,
  und der 45-s-Timer aus `.timeout(firstRefreshTimeout)` bliebe offen, was `testWidgets` als offenen Timer meldete. In
  `test()` endet der Abgleich mit dem Fix, und `.timeout` bricht seinen Timer selbst ab.
  Zum Wortlaut von AC-005 („der 45-s-Timer … bleibt offen“): Er beschreibt den Stand ohne Fix bzw. unter Scheinzeit; die
  Präzisierung oben weicht vom Ziel der AC nicht ab (Form `test()`, Kommentar zum Grund), sie nennt nur genauer, wann der
  Timer offen bliebe.
- Alle Kommentare in T4 verankern Stellen in `sdk_matrix_gateway.dart` ab Zeile 1144 nach Inhalt (siehe „Aufbau der
  Datei“); die Zeilenangaben unten sind Belegstellen am Stand d5e48435.
- Aufbau:
  1. `dir = await Directory.systemTemp.createTemp('fn_dispose_refresh')`, `hs = _Hs()`, `gate = Completer<void>()`,
     `var disposed = false`.
  2. **Ein** `addTearDown` mit fester Reihenfolge (statt sich auf die umgekehrte Reihenfolge mehrerer Teardowns zu
     verlassen): (a) `gate` erfüllen, falls offen; (b) nur falls der Test vor `dispose()` abbrach: `g.dispose()` (sonst lief
     der Sync-Loop nach `release()` ungebremst weiter); (c) `hs.release()` (wartenden Sync freigeben); (d)
     `await dir.delete(recursive: true)`. **Kein `close()` nach `dispose()`**, Kommentar mit Begründung aus dem Code:
     `dispose()` baut den SDK-Client bereits ab (`_client?.dispose().ignore()`, am Stand :2036) und schließt den HTTP-Client
     (:2037), setzt `_client` aber nicht auf `null`; `close()` baute denselben Client ein zweites Mal ab (:1277–1284). Das
     Vorbild ruft `close()` nur, weil es `dispose()` nicht aufruft (local_display_name_test.dart:104–107).
  3. Gateway wie im Vorbild (:97–103): `MemoryKeyStore()`, `dbDirectory: dir.path`, `ServerProbe(client: hs.client)`,
     `databaseOpener: databaseFactoryFfi.openDatabase`, `httpClient: hs.client`.
  4. `await g.restore()`. Danach warten, bis `g.debugQuiet` gilt (Abfrage alle 10 ms, höchstens `_reachTimeout`, sonst
     `fail`). Grund: `restore()` gleicht selbst ab (:1211), und ein Anmeldestatus-Ereignis aus `client.init` kann über
     `_loginSub` (:1125–1126) einen entprellten Abgleich planen; ohne das Warten könnte dieser Nachzügler statt des ersten
     Abgleichs nach dem Sync den Haken treffen. Erst danach wird der Haken gesetzt (AC-005: „`restore()` ist abgeschlossen,
     erst danach wird `debugBeforeRefresh` gesetzt“). `debugQuiet` ist eine bestehende Test-Naht (:671–680), wie sie
     `book_gateway_sync_test.dart` (`_settled`) nutzt.
  5. Haken wie T2 (erster Aufruf meldet `reached` und wartet auf `gate`).
  6. `g.login(server: ServerUrl.tryParse('hs.example')!, username: 'n1', password: 'geheim123')` ohne `await` starten,
     Ergebnis und Fehler abfangen mit `.ignore()` (Kommentar: `login` wartet auf den ersten Abgleich, der im Haken hält;
     scheitert es nach dispose im SDK, ist das nicht Gegenstand des Tests und darf nicht als unbehandelter Fehler zählen).
     Das Future wird am Ende nicht abgewartet (es kann im abgebauten SDK hängen).
  7. `await reached.future.timeout(_reachTimeout)`; dann ohne `await` dazwischen `g.dispose(); disposed = true;
     gate.complete();`, danach 400 ms warten.
- Erwartung: `calls == 1`, kein unbehandelter Fehler.
- Rot ohne Fix bzw. ohne einzelne Sperre: ohne S2 `calls == 2` (zweiter Durchlauf aus `login()` connection.dart:75); ohne S3
  wirft der `catch` des ersten Durchlaufs; ohne S5 wirft `notifyListeners()` im `whenComplete` (das von `whenComplete`
  gelieferte Future hat keinen Zuhörer → unbehandelter Fehler).
- **Kommentar im Test zur Reihenfolge (AC-005, DoD-01, F-3):** Warum `await _refresh()` aus `login()` (connection.dart:75)
  erst nach dem Ende des ersten Durchlaufs kommt und ohne S2 einen zweiten Durchlauf startet, statt sich über
  `_refreshAgain` anzuhängen:
  - Gateway-Seite (am Code belegt): Den ersten Durchlauf startet der Sync-Listener (:1102, `_firstRefresh()` :1111) während
    `client.login` des SDK noch läuft; der Haken hält ihn an. Nach `gate.complete()` endet er ohne jede Ein-/Ausgabe: Ohne
    Familie (leere erste Antwort) nimmt `_refreshOnce` den Zweig `room == null` (:1797–1829), dessen einziges `await`
    (`_syncContactsOnly`, :1812) nur bei eingeschaltetem Kontaktbereich läuft, und der ist aus (`ContactPolicy.off`,
    direct_chats.dart:102); ist der Client nach dispose nicht mehr angemeldet, nimmt er den Zweig :1783–1786, ebenfalls ohne
    `await`. Der Durchlauf endet also innerhalb derselben Microtask-Folge (`notifyListeners()` wirft, S3 erfüllt `done`,
    `finally` setzt `_refreshRun = null`). Im Testkommentar stehen diese Stellen nach Inhalt (Zweig `room == null` bzw.
    `client == null` in `_refreshOnce`, `_syncContactsOnly`), nicht mit den Zeilen ab 1144.
  - `login()` dagegen steht zu diesem Zeitpunkt noch in `await client.login(…)` (connection.dart:65); es kehrt erst danach
    zurück, mindestens einen weiteren Durchgang der Ereignisschleife später. Microtasks laufen vor dem nächsten Ereignis;
    deshalb ist `_refreshRun` bereits `null`, wenn `login()` Zeile 75 erreicht. Ohne S2 beginnt dort ein neuer Durchlauf, der
    Haken läuft ein zweites Mal.
  - Beleg: der Gateway-Code oben und der beobachtete Stack im Rot-Lauf: Probe P3 der geprüften Lösung, ohne Eingangssperre
    deterministisch `Expected: <1> Actual: <2>` in 6 bis 12 Läufen, mehrfach reproduziert, der zweite Aufruf mit Stack über
    `connection.dart 75:13 _ConnectionModule.login`.
  - Der SDK-Quelltext (`matrix` 14.2.0 im Pub-Cache, Ablauf von `Client.login` bis zur Rückkehr) ist **nicht nachgelesen**;
    er war in dieser Sitzung für keinen Agenten lesbar. Der Kommentar sagt das ausdrücklich, ebenso der PR. Eine Pflicht, ihn
    vor der Implementierung nachzulesen, besteht nicht.
- Mit Fix ist T4 in beiden denkbaren Reihenfolgen grün. Hängt sich `login()` doch über `_refreshAgain` an den laufenden
  Durchlauf an (Rückgabe von `running`), wirft dieser unter `flutter test` (Assertions an) nach `gate.complete()` am ersten
  `notifyListeners()` in `_refreshOnce`; S3 beendet ihn im `catch` mit `done.complete()`, ohne dass die Schleifenbedingung
  (S4) ausgewertet wird. `login()` erhält damit ein erfülltes Future, ein zweiter Durchlauf beginnt nicht, `calls` bleibt 1.
  Ruft `login()` (oder ein anderer direkter Aufrufer) danach `_refresh()` erneut auf, greift S2. T4 bleibt in diesem Fall
  also dank S3 (und S2 für den späteren direkten Aufruf) grün. S4 wirkt nur ohne Assertions (Release, AC-007, ohne Test)
  und wird durch T4 nicht belegt. Die Reihenfolge betrifft nur die Gegenprobe zu S2.

### Abschlusskommentar der Datei (DoD-04, Q-01)
Am Ende der Datei, nur für AC-007 und AC-008:
- Ausnahme von STD-TEST-01 nach Entscheidung Q-01, Vorgabe in `docs/qg-auftraege-release-1.3.md` (Auftrag 0, #744,
  12.12.2026): „Schleifenbedingung und `live_baseline` als ‚ohne Test‘ nennen“.
- AC-007, `while (_refreshAgain && !_disposed)`: unter `flutter test` (Assertions an) wirft der Durchlauf nach dispose am
  ersten `notifyListeners()`, und S3 beendet ihn; die Bedingung wirkt erst ohne Assertions (Release) und ist hier nicht
  beobachtbar.
- AC-008, Rückruf in `_trackLive`: ohne eigenen Test nach Entscheidung Q-01 (Vorgabe der Auftragsliste). Keine Behauptung,
  er sei nicht auslösbar.
- Nachweis für beide per Code-Review des Diffs; der PR nennt die Ausnahme.

Hinweis für ein mögliches Folge-Issue (nicht Teil dieses Runs, nicht im Testcode): AC-008 ließe sich vermutlich gezielt
prüfen, etwa mit einem Haken, der synchron `dispose()` ruft, bevor der Startwert aus `restore()` eintrifft; AC-007 nur mit
einem Weg, Assertions für `notifyListeners()` zu umgehen. Beides bräuchte Prüfung und ggf. eine Test-Naht.

## Gegenproben-Plan (DoD-01)
Durchführung durch den Implementierer vor dem Code-Gate, Befehl und Ausgabe in den PR. Je Probe genau eine Sperre lokal
entfernen, die anderen bleiben. Vor der ersten Probe den Fix sichern (`git diff -- lib/ > /tmp/744-fix.patch`); nach jeder
Probe die Sperre wiederherstellen und mit `git diff --stat` prüfen, dass nur der vorgesehene Diff bleibt. Kein
`git checkout`/`git stash` auf die Dateien ohne diese Sicherung. Die Testdatei bleibt bei allen Proben unverändert.

| Probe | entfernt | Befehl | erwartet |
|---|---|---|---|
| G0 | alle Sperren (lib/ auf d5e48435, Test bleibt) | `flutter test test/data/gateway_dispose_refresh_test.dart` | T1, T1a, T2, T4 rot; T3 grün |
| G1 | S1 | dto. | nur T1a rot (`timers` 1 statt 0); T1 grün, weil S2 den Durchlauf verhindert |
| G2 | S2 | dto., zusätzlich T4 5-mal einzeln: `flutter test test/data/gateway_dispose_refresh_test.dart --plain-name 'AC-005'` | T4 rot mit `Expected: <1> Actual: <2>` in jedem Lauf; übrige grün |
| G3 | S3 | dto., T4 5-mal einzeln | T2 und T4 rot (unbehandelter Fehler „used after being disposed“) |
| G5 | S5 | dto., T4 5-mal einzeln | T4 rot (unbehandelter Fehler aus `whenComplete`) |
| G-ok | keine (alle sechs Sperren) | ganze Datei; T4 zusätzlich 10-mal einzeln | alle fünf grün, T4 in allen Läufen grün |

S4 und S6 haben keine Pflicht-Gegenprobe (AC-007, AC-008 ohne Test); kein Test belegt S4, auch T4 nicht (unter
`flutter test` beendet S3 einen laufenden Durchlauf, bevor die Schleifenbedingung ausgewertet wird). Ohne S6 kann T4 je nach
Zeitpunkt, zu dem der Startwert aus `restore()` eintrifft, rot werden oder grün bleiben; das ist kein Beleg und wird im PR
nicht als solcher gezählt. G2 zählt nach DoD-01 zusammen mit der Begründung zur Reihenfolge (Gateway-Code und beobachteter
Stack `connection.dart 75:13 _ConnectionModule.login`, siehe T4); der SDK-Quelltext gilt dabei als nicht nachgelesen, und der
PR nennt das.

## Nachweise DoD-02 bis DoD-06
- DoD-02: `flutter test` (ganze Suite) auf dem Basis-Commit des Branches (heute d5e48435; nach einem Rebase die neue
  `git merge-base HEAD main`) und auf dem Stand mit Fix; 0 fehlgeschlagen, Zahl mit Fix = Basis + 5. Kein bestehender Test
  geändert.
- DoD-03: `flutter analyze` (keine Befunde), `flutter test`, `tool/e2e.sh` ohne Last (Docker, lokaler Synapse); Einzelfall
  mit Zeitüberschreitung einzeln wiederholen und beides vermerken (P-4); scheitert auch die Wiederholung: `Refs #744`. Lauf
  unter Last: offener Schritt beim Herausgeber nach dem Commit (Q-04).
- DoD-04: Review des Diffs (sechs Kommentare mit #744 und Grund, ohne Zeilennummern; Sperren bei :1837, :1844, :1850
  unverändert); `test/tool/removed_paths_test.dart` grün in der Suite.
- DoD-05, DoD-06: siehe Dokumentationsplan und Diff-Grenze.

## Dokumentationsplan
- Kommentare an den sechs Sperren (Soll-Code oben; Warum, #744; STD-DOC-05) und ein Satz in der Dokumentation von
  `_refresh()`. Keine neuen exportierten Symbole, daher keine neue Dartdoc-Pflicht (STD-DOC-01).
- **Verankerung nach Inhalt (STD-DOC-05):** Kommentare in Produktivcode und Testdatei nennen Stellen in
  `sdk_matrix_gateway.dart` ab Zeile 1144 (Stand d5e48435) und in `live_baseline.dart` über Methode bzw. zitierte Anweisung,
  nicht über Zeilennummern. Grund: Der Fix fügt dort Zeilen ein, und die Tests sind vor der Implementierung eingefroren;
  Zeilennummern wären danach falsch und vom Implementierer nicht korrigierbar. Einzelheiten unter „Aufbau der Datei“.
- Testdatei: Kopfkommentar, Kommentar zu `_settle` (Q-02), Kommentar in T3 (Charakterisierung), in T4 (warum `test()`, kein
  `close()`, Reihenfolge `login()` samt Hinweis, dass der SDK-Quelltext nicht nachgelesen ist), Abschlusskommentar zur
  Ausnahme von STD-TEST-01 (nur AC-007, AC-008).
- `User E2E Test/Codetestplan_Offene_Issues.md` (DoD-05), am Stand geprüft:
  - Zeile 3 („Stand“): `2026-12-12 (Eintrag #709)` wird zu `2026-12-12 (Einträge #709, #744)`; der Rest der Zeile bleibt.
  - Neue Zeile in Gruppe A direkt nach der Zeile #709 (heute Zeile 75, letzte Zeile der Tabelle vor „## Gruppe B“), vier
    Spalten wie die Tabelle:
    - Issue: `#744 Gateway nach dispose: kein Abgleich, kein Timer, keine Meldung (Nachlauf „A SdkMatrixGateway was used after being disposed“ im E2E unter Last, #701)`
    - Code-Test: `test/data/gateway_dispose_refresh_test.dart` (5 Tests, ohne Docker): T1a (AC-001, Timer-Zählung über eine
      Zone aus `dart:async`), T1 (AC-002), T2 (AC-004), T4 (AC-005, Anmeldung gegen Mock-Server, als `test()`) rot ohne und
      grün mit Fix; T3 (AC-003) Charakterisierung, schon ohne Fix grün. Gegenproben je Sperre im PR zu #744.
    - Lücke / zusätzlich: ohne Test (Ausnahme von STD-TEST-01, Auftrag 0 in `docs/qg-auftraege-release-1.3.md`, Nachweis
      per Code-Review): die Schleifenbedingung `while (_refreshAgain && !_disposed)` und die Sperre in
      `live_baseline.dart`; echte Wartezeit 400 ms je Test; Pflichtteil `flutter analyze`, `flutter test`, `tool/e2e.sh`
      (Matrix-Ablauf); offen beim Herausgeber: Lauf von `tool/e2e.sh` unter Last wie in #701, bestanden, wenn „A
      SdkMatrixGateway was used after being disposed“ fehlt (Scheitern an der 30-s-Grenze vor #710 blockiert #744 nicht).
    - Plattform-Pflichtschritt: `keiner`.
  - Keine andere Zeile ändert sich.
- Kein Eintrag in `docs/ENTSCHEIDUNGEN.md`, kein Testplan in `User E2E Test/` außer dem Codetestplan, kein README, kein
  CHANGELOG (das Projekt führt keinen), kein ADR (keine Architekturentscheidung; Muster besteht). Commit nach Conventional
  Commits: `fix(gateway): #744 nach dispose kein Abgleich, kein Timer, keine Meldung`.
- PR-Text (kein Repo-Inhalt), Pflichtpunkte:
  - Gegenproben G0 bis G-ok mit Befehl und Ausgabe.
  - AC-007 und AC-008 ohne Test samt Ausnahme von STD-TEST-01 (Q-01, Nachweis per Code-Review); S4 ist auch durch T4 nicht
    belegt.
  - Reihenfolge in `login()` für G2: gestützt auf Gateway-Code und den beobachteten Stack
    (`connection.dart 75:13 _ConnectionModule.login`, `Expected: <1> Actual: <2>`); SDK-Quelltext `matrix` 14.2.0 nicht
    nachgelesen.
  - Schreibweise von S3 bewusst einzeilig (Wortlaut AC-004, per Textsuche prüfbar; keine Formatprüfung im Projekt).
  - Risiken (unten), ausdrücklich auch der Nachlauf eines laufenden Durchlaufs (Ablehnungs-Timer, Zeitleisten-Abos) als
    Out of Scope mit dem Vorschlag eines Folge-Issues.
  - Lauf unter Last offen beim Herausgeber (Q-04).
  - Abschluss `Closes #744` mit belegtem Code-Test und `tool/e2e.sh`, sonst `Refs #744`.
  - Hinweis, dass der PR `sdk_matrix_gateway.dart` wie #710 berührt (wer zuletzt kommt, rebased).

## Risiken
- **Laufender Abgleich wird nicht abgebrochen:** SDK-Anfragen und Arbeit des letzten Durchlaufs laufen nach dispose zu
  Ende. Gewollt (Out of Scope); er meldet nichts mehr.
- **Nachlauf eines beim dispose laufenden Durchlaufs legt noch Ressourcen an** (STD-PERF-07, Design-Gate Iteration 1):
  (a) Bei offener Beitrittsanfrage ohne Familie ruft der Durchlauf vor seinem `notifyListeners()` `_watchJoinRequest()`
  (sdk_matrix_gateway.dart:1824–1826); weil `dispose()` `_rejectionTimer` schon auf `null` gesetzt hat, entsteht ein neuer
  `Timer.periodic` (invitations.dart:101), den kein Abbau mehr abbricht; `_pollRejection` (invitations.dart:132) prüft
  `_disposed` nicht. (b) Vor allem in Release kann der Durchlauf über `getTimeline` (:1857 u. a.) neue Zeitleisten-Abos
  anlegen und `_backfill` starten. Bewertung: besteht schon heute, wird durch den Fix nicht schlimmer; mit S1 planen die
  Rückrufe keinen Abgleich mehr. Fällt unter Out of Scope „Abbruch eines laufenden Abgleichs“; eine siebte Sperre wäre eine
  Änderung der Anforderungen und ist nicht Teil dieses Runs. Gegenmaßnahme: im PR nennen und dem Herausgeber ein
  Folge-Issue vorschlagen:
  > **Vorschlag Folge-Issue:** „Gateway nach dispose: Nachlauf eines laufenden Abgleichs legt Ablehnungs-Timer und
  > Zeitleisten-Abos an“. Befund: `_refreshOnce` kann nach `dispose()` über `_watchJoinRequest()` einen neuen
  > `Timer.periodic` anlegen (Bedingung `_rejectionTimer == null` ist nach `_stopWatchingJoinRequest()` erfüllt) und über
  > `getTimeline` Abos anlegen, die `dispose()` nicht mehr erreicht. Mögliche Lösung: `if (_disposed) return;` in
  > `_watchJoinRequest()` und am Eingang von `_pollRejection`; für Zeitleisten nach `await room.getTimeline(…)` bei
  > `_disposed` sofort `cancelSubscriptions()`. Test: Haken `debugBeforeRefresh` hält einen Durchlauf mit offener
  > Beitrittsanfrage an, `dispose()`, freigeben, danach `rejectionTimerActive == false`.
- **Stiller `catch` verschluckt echte Fehler des letzten Durchlaufs** (F-5): Nach dispose endet jeder Fehler still, im
  Debug-Modus auch die Assertion von `notifyListeners()` an :1785, :1828, :1896, die nicht einzeln gesperrt werden. Weg 2
  stützt sich in Debug damit auf eine geschluckte Assertion. Hingenommen: Das Gateway ist abgebaut, niemand hört zu.
  Gegenmaßnahme: Die Sperre greift nur bei `_disposed`; ein lebendes Gateway protokolliert und meldet wie bisher (#77).
- **`_refresh()` liefert nach dispose ein erfülltes Future:** `login()`/`restore()` nach dispose enden „erfolgreich“, ohne
  dass abgeglichen wurde. Hingenommen; der Aufrufer (Oberfläche) ist mit dem Gateway abgebaut.
- **Protokollrauschen durch `_backfill` nach dispose** (`requestHistory` scheitert am abgebauten Client →
  „Nachladen des Verlaufs fehlgeschlagen“): nicht Teil des Auftrags.
- **Reihenfolge in T4** (G2 hängt davon ab): Die Rückkehr von `client.login` im SDK ist nicht am Quelltext nachgelesen.
  Gegenmaßnahmen: Begründung aus dem Gateway-Code und dem beobachteten Stack im Testkommentar, G2 und G-ok wiederholt (5-
  bzw. 10-mal), Warten auf `debugQuiet` nach `restore()`; der PR nennt den fehlenden SDK-Beleg. Restrisiko: Antwortet der
  erste Sync auf einem sehr langsamen Rechner erst nach 150 ms, kann der entprellte Abgleich aus dem Anmeldestatus
  (`_loginSub`) den Haken zuerst treffen; dann bleibt T4 mit Fix grün, prüft aber S5 schwächer. Ändert ein späteres
  SDK-Update die Reihenfolge so, dass sich `login()` an den laufenden Durchlauf anhängt, bleibt T4 mit Fix grün dank S3:
  Unter `flutter test` (Assertions an) wirft der laufende Durchlauf am ersten `notifyListeners()`, S3 beendet ihn im
  `catch` mit `done.complete()`, ohne dass die Schleifenbedingung (S4) ausgewertet wird; einen späteren direkten Aufruf von
  `_refresh()` fängt S2 ab. Nur G2 trüge dann nicht mehr. S4 wird durch T4 nicht belegt; es wirkt nur in Release (AC-007,
  ohne Test). Die Gegenproben auf dem Mac belegen die gemeinte Reihenfolge.
- **Veraltete Zeilenangaben in eingefrorenen Kommentaren** (Design-Gate Iteration 2): Der Fix verschiebt Zeilen in
  `sdk_matrix_gateway.dart` ab `_firstRefresh()` (Zeile 1144 am Stand d5e48435) und in `live_baseline.dart`; Zeilennummern in
  der eingefrorenen Testdatei wären danach falsch. Gegenmaßnahme: Verankerung nach Inhalt in Test- und Produktivkommentaren
  (STD-DOC-05, „Aufbau der Datei“); der Test-Autor stellt die Kommentare vor dem Einfrieren entsprechend um. Findet der
  Implementierer dennoch eine Zeilenangabe ab 1144 in der Testdatei, meldet er sie über ein TEST-ISSUE statt sie zu ändern.
- **Echte Wartezeit (Q-02):** Mit Fix kann die Wartezeit keinen falschen Rotbefund erzeugen (es geschieht nichts); auf einem
  sehr langsamen Rechner könnte die Rot-Probe ohne Fix grün ausfallen. Gegenmaßnahme: 400 ms (fast das Dreifache der
  Entprellung); Gegenproben auf dem Mac.
- **Teardown von T4:** `dir.delete` nach dispose, während das SDK seine Datenbank asynchron schließt; die 400 ms Wartezeit
  davor und die Reihenfolge (Freigabe vor Löschen) wie in der geprüften Lösung. Tritt ein Fehler beim Löschen auf, ist das
  im Code-Gate zu melden (TEST-ISSUE), nicht durch Abschwächen zu lösen.
- **Konflikt mit #710** (gleiche Datei): wer zuletzt kommt, rebased; Anker nach Inhalt, nicht nach Zeile.

## Aufgenommene Hinweise der Anforderungs-Gegenprüfung (req, Runde 3, `req-req-a-047080c33c61-a4e4bd9952bd93bbf.json`, PASS)
- **F-1** (Testzahl gegen d5e48435 vs. möglicher Rebase): Aufgenommen in „Nachweise DoD-02“: Vergleich gegen den
  Basis-Commit des Branches (heute d5e48435, nach Rebase `git merge-base HEAD main`). Kein Widerspruch zur Anforderung, solange
  kein Rebase nötig ist, ist es derselbe Commit.
- **F-2** (Rückgabe von `_refresh()` nach dispose): Festgelegt: S2 liefert `Future<void>.value()`, S3 `done.complete()`; nie
  `completeError` (Abschnitte „Betroffene Komponenten“, „Fehlerbehandlung“).
- **F-3** (Reihenfolge in T4 belegen): Aufgenommen in den Testkommentar zu T4 mit der Herleitung aus dem Gateway-Code (erster
  Durchlauf endet ohne Ein-/Ausgabe innerhalb von Microtasks; `login()` steht noch in `await client.login`) und dem
  beobachteten Stack aus P3. Der SDK-Quelltext gilt als nicht nachgelesen (siehe Design-Gate, Punkt 2). Zusätzlich: Warten
  auf `debugQuiet` nach `restore()`, Wiederholungen bei G2 und G-ok.
- **F-4** (Begründung zum 45-s-Timer präzisieren): Kommentar in T4 lautet jetzt sinngemäß: `testWidgets`/FakeAsync hält
  echte Ein-/Ausgabe an, der Abgleich endete nicht, der Timeout-Timer bliebe offen; in `test()` endet der Abgleich mit dem
  Fix, und `.timeout` bricht seinen Timer selbst ab.
- **F-5** (Weg 2 stützt sich in Debug auf eine geschluckte Assertion): Unter „Risiken“ aufgenommen und für den PR-Text
  vorgesehen.

## Aufgenommene Hinweise des Design-Gates (Iteration 1)
1. **Vorfassung der Testdatei:** Der Hinweis auf eine im Arbeitsbaum liegende Vorfassung, die der Implementierer abgleicht
   und ersetzt, ist entfernt (Testentwurf und Risiken). Neu: Die Tests werden vor dem Design-Gate an den Testentwurf
   angeglichen und sind danach eingefroren; der Implementierer ändert keine Tests, Abweichungen nur über TEST-ISSUE
   (Testentwurf, Gegenproben-Plan, Risiko „Teardown von T4“).
2. **SDK-Beleg:** Die Pflicht, den Quelltext von `matrix` 14.2.0 vor der Implementierung nachzulesen, ist gestrichen. Die
   Reihenfolge in `login()` stützt sich auf den Gateway-Code und den mehrfach reproduzierten Stack im Rot-Lauf
   (`connection.dart 75:13 _ConnectionModule.login`, `Expected: <1> Actual: <2>`). Testkommentar und PR nennen den
   SDK-Quelltext als nicht nachgelesen; G2 zählt nach DoD-01 mit dieser Begründung (T4, Gegenproben-Plan, PR-Text, Risiko
   „Reihenfolge in T4“, F-3).
3. **Ressourcenaussage (STD-PERF-07):** Berichtigt in „Algorithmen, Datenmengen und Ressourcen“: „0 neue Timer“ gilt für
   Abgleichs-Timer und neue Durchläufe. Der Nachlauf eines beim dispose laufenden Durchlaufs ist am Stand belegt
   (sdk_matrix_gateway.dart:1824–1826, :1857, :2017; invitations.dart:101, :104–107, :132–164) und als nicht abgedeckt
   beschrieben, einschließlich der offenen Frage, ob `_pollRejection` den Timer über `!c.isLogged()` selbst beendet (nicht
   als Abhilfe gezählt). Aufgenommen unter „Risiken“ (mit Vorschlag für ein Folge-Issue an den Herausgeber), „Ausgeschlossenes“,
   verworfene Alternativen und PR-Text; keine siebte Sperre in diesem Run.
4. **`isRejectionPoll`:** Formuliert als zulässige Wahl des Test-Autors: nur falls für einen stabilen Mock nötig, nach
   Vorbild `local_display_name_test.dart` (:85); sonst entfällt es (Aufbau der Datei, Abhängigkeiten).
5. **AC-008-Begründung:** Die Behauptung „ohne Codeeingriff nicht auslösbar“ ist gestrichen. Begründung ist Entscheidung Q-01
   (Vorgabe der Auftragsliste), Nachweis per Code-Review/PR; die mögliche Testidee (Haken, der synchron `dispose()` ruft)
   steht als Hinweis für ein Folge-Issue nach dem Abschlusskommentar, nicht im Testcode.
6. **Wortlaut AC-005 zum 45-s-Timer:** In T4 festgehalten, dass der Wortlaut den Stand ohne Fix bzw. unter Scheinzeit
   beschreibt und die Präzisierung (F-4) keine Abweichung vom Ziel der AC ist.
7. **S3-Einzeile:** Als bewusste Schreibweise begründet (Wortlaut AC-004, Textsuche, keine Formatprüfung im Projekt) und
   als Pflichtpunkt im PR-Text vorgesehen.

## Aufgenommene Hinweise des Design-Gates (Iteration 2)
1. **Begründung zu T4 bei angehängtem `login()`:** An beiden Stellen berichtigt. Im Testentwurf T4 (letzter Punkt) und im
   Risiko „Reihenfolge in T4“ steht jetzt: Hängt sich `login()` an den laufenden Durchlauf an, wirft dieser unter
   `flutter test` (Assertions an) am ersten `notifyListeners()`; S3 beendet ihn im `catch` mit `done.complete()`, ohne dass
   die Schleifenbedingung ausgewertet wird. T4 bleibt dann dank S3 (und S2 für einen späteren direkten Aufruf) grün. S4
   wirkt nur in Release (AC-007, ohne Test) und ist durch T4 nicht belegt. Folgerichtig ergänzt: Spalte „Mit Fix“ zu Weg 2
   (Schleifenbedingung wird nach dem Wurf nicht ausgewertet), Zeile AC-007 der AC-Tabelle, Absatz nach dem
   Gegenproben-Plan und PR-Pflichtpunkt zu AC-007.
2. **Verankerung nach Inhalt:** Neu im Testentwurf („Aufbau der Datei“, Hinweise in T3 und T4) und im Dokumentationsplan:
   Kommentare der Testdatei verankern Stellen in `sdk_matrix_gateway.dart` ab Zeile 1144 (und in `live_baseline.dart`)
   nach Inhalt, nicht nach Zeilennummer (STD-DOC-05), weil der Fix dort Zeilen einfügt und die Tests eingefroren sind;
   dasselbe gilt für die Kommentare im Produktivcode (Hinweis vor dem Soll-Code, DoD-04). Zusätzlich als Risiko
   „Veraltete Zeilenangaben in eingefrorenen Kommentaren“ mit Gegenmaßnahme (TEST-ISSUE statt Änderung durch den
   Implementierer); im Abschnitt „Bezug“ klargestellt, dass die Zeilenangaben des Entwurfs Belegstellen für die Prüfer sind.
3. **Dieser Abschnitt** ergänzt.

Testnamen sowie die Schritte von T1a, T1, T3, T2 und T4 sind gegenüber den vorigen Fassungen unverändert; in Iteration 1
änderten sich in T4 nur Kommentarinhalte (Punkte 2 und 6), in Iteration 2 nur die Begründung zum Fall „`login()` hängt sich
an“ und die Vorgabe zur Verankerung der Kommentare nach Inhalt.

## Ausgeschlossenes
- Abbruch laufender SDK-Anfragen oder des laufenden Abgleichs, einschließlich des Nachlaufs, den ein beim dispose laufender
  Durchlauf noch anlegt (Ablehnungs-Timer über `_watchJoinRequest()`, Abfragen über `_pollRejection`, Zeitleisten-Abos und
  `_backfill` über `getTimeline`); Vorschlag für ein Folge-Issue unter „Risiken“.
- Sperren in `invitations.dart` (`_watchJoinRequest`, `_pollRejection`): siebte Sperre, nicht Teil der freigegebenen
  Anforderungen.
- Öffentliche Methoden, die nach einem `await` selbst `notifyListeners()` rufen (z. B. `login()` connection.dart:84 im
  Fehlerzweig), außer über `_refresh()`.
- `KeyVerification.onUpdate` und andere Rückrufe außerhalb der vier Wege.
- Protokollrauschen durch `_backfill` nach dispose.
- Nachweis per `AppLog.capture`/`AppLog.captured` in T2 (Q-03).
- Tests für AC-007 und AC-008 (Q-01).
- Lauf von `tool/e2e.sh` unter Last innerhalb dieses Runs (Q-04, beim Herausgeber).
- Änderungen an `test/e2e/`, an den Tests aus #701 und #710, an `.quality/`, `.claude/`, `.githooks/`, `tool/`, Workflows,
  `pubspec.yaml`, `analysis_options.yaml`, `docs/ENTSCHEIDUNGEN.md`.

## Diff-Grenze (DoD-06)
Der Diff gegen `main` ändert genau diese vier Dateien und keine weitere:
1. `lib/data/matrix/sdk_matrix_gateway.dart` (S1 bis S5, Kommentare, ein Satz in der Dokumentation von `_refresh()`; etwa
   15 bis 25 Zeilen)
2. `lib/data/matrix/gateway/live_baseline.dart` (S6 samt `bool get _disposed;`; etwa 3 bis 5 Zeilen)
3. `test/data/gateway_dispose_refresh_test.dart` (neu; etwa 180 bis 260 Zeilen; vom Test-Autor, für den Implementierer
   eingefroren)
4. `User E2E Test/Codetestplan_Offene_Issues.md` (Zeile „Stand“ und eine neue Zeile in Gruppe A)

Nur diese Pfade werden gestaged (`git add <pfad>`, nie `git add -A`); der Arbeitsbaum enthält fremde, ungetrackte Dateien
unter `.quality/runs/`.

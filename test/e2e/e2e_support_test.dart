// #701: E2e.until und E2e.untilAsync melden eine Wartebedingung, die selbst wirft, sofort mit ihrem Namen (`what`).
//
// Läuft ohne Docker und ohne Umgebungsvariablen (kein Synapse, kein vodozemac, keine Initialisierung des E2E-Helfers), also in
// `flutter test` und in der CI. Der Import von e2e_support.dart startet nichts: Die Felder des Helfers werden erst beim Zugriff belegt.
//
// Die Tests nutzen echte Zeit mit großzügigen Schranken statt einer gesteuerten Uhr: Die Wartefunktion ist selbst zeitgebunden
// (Abfrageintervall 150 ms, Frist je Aufruf) und misst die Frist mit DateTime.now(); fake_async ersetzt diese Uhr nicht, und es steht
// nicht in pubspec.yaml, sondern nur transitiv in pubspec.lock. Eine gesteuerte Zeit bräuchte eine Änderung des zentralen Helfers.
import 'package:flutter_test/flutter_test.dart';

import 'e2e_support.dart';

/// Frist, die jeder Aufruf hier ausdrücklich bekommt. Ohne sie fiele ein Weiterwarten statt Abbruch (genau die Regression, die diese
/// Tests finden sollen) erst an der 30-s-Testuhr des Test-Runners auf, ohne Hinweis auf die Ursache. So endet der Aufruf nach
/// spätestens 5 s mit einer Zeitüberschreitung, und die Prüfung der Meldung benennt den Fehler.
const Duration _guard = Duration(seconds: 5);

/// Liefert immer `null`, wie `Family.member` für ein noch nicht synchronisiertes Mitglied. Der Wert kommt aus einer Funktion, damit
/// der Analyzer ein `!` darauf nicht als „immer fehlschlagend“ meldet.
int? _missing() => null;

/// Wirft „Null check operator used on a null value“. Eine benannte Funktion auf oberster Ebene und kein Funktionsliteral im Testrumpf:
/// Nur dann steht ihr Name im Stack, und die Tests können damit den ursprünglichen Stack der Bedingung von einem neu erzeugten
/// unterscheiden (ein neu geworfener Fehler kennt den Rahmen dieser Funktion nicht mehr).
bool _syncConditionThrows() => _missing()!.isEven;

/// Asynchrone Fassung von [_syncConditionThrows]: Der Fehler steckt im `Future`, nicht im Aufruf.
Future<bool> _asyncConditionThrows() async => _missing()!.isEven;

/// Keine `async`-Funktion: Sie wirft schon beim Aufruf, noch bevor sie ein `Future` liefert. Ein Helfer, der die Bedingung außerhalb
/// seines `try` aufriefe, ließe diesen Fehler roh durch; ein `async`-Wurf fiele ihm dagegen nicht auf, weil er dort erst im `Future` steckt.
Future<bool> _throwsBeforeFuture() => Future<bool>.value(_syncConditionThrows());

/// Wirft einen `StateError` statt eines `TypeError` (so wie `firstWhere` ohne Treffer). Der Fall trennt einen Helfer, der jeden Fehler
/// benennt, von einem, der nur `TypeError` fängt: Der rohe `StateError` hätte kein Präfix `Wartebedingung wirft`.
bool _syncStateErrorCondition() => throw StateError('Keine Daten');

/// Asynchrone Fassung von [_syncStateErrorCondition]: Der `StateError` steckt im `Future`.
Future<bool> _asyncStateErrorCondition() async => throw StateError('Keine Daten');

/// Wirft eine `Exception` (kein `Error`), wie ein fehlgeschlagenes Parsen. Der Fall trennt einen Helfer ohne `on`-Klausel von einem, der
/// nur `Error` fängt (`on Error catch`): Die rohe `FormatException` hätte kein Präfix `Wartebedingung wirft`.
bool _syncExceptionCondition() => throw const FormatException('Keine Daten');

/// Asynchrone Fassung von [_syncExceptionCondition]: Die `FormatException` steckt im `Future`.
Future<bool> _asyncExceptionCondition() async => throw const FormatException('Keine Daten');

/// Text des `StateError` aus den Bedingungen oben, wie ihn `toString()` liefert und der Helfer hinter das Präfix setzt. Aus dem Fehler selbst
/// gebildet, damit der Test das Textformat der Dart-Klasse nicht noch einmal von Hand schreibt.
final String _stateErrorText = StateError('Keine Daten').toString();

/// Text der `FormatException` aus den Bedingungen oben, wie [_stateErrorText] gebildet.
final String _exceptionText = const FormatException('Keine Daten').toString();

/// Ausgang eines Aufrufs: Fehler samt Stack (beide `null`, wenn er normal zurückkehrte) und die echt verstrichene Zeit.
typedef _Outcome = ({Object? error, StackTrace? stack, Duration elapsed});

/// Führt [call] aus und hält Fehler, Stack und Dauer fest, damit die Tests alle drei prüfen können (ein `throwsA` sähe den Stack nicht).
Future<_Outcome> _measure(Future<void> Function() call) async {
  final clock = Stopwatch()..start();
  try {
    await call();
    return (error: null, stack: null, elapsed: clock.elapsed);
  } on Object catch (e, st) {
    return (error: e, stack: st, elapsed: clock.elapsed);
  }
}

/// Prüft, dass die werfende Bedingung als `StateError` mit [prefix] gemeldet wurde, dem Text des ursprünglichen Fehlers ([original], der
/// Anfang seines `toString()`) unmittelbar dahinter, dem ursprünglichen Stack (er enthält den Rahmen [conditionFrame] der Bedingung) und
/// ohne Weiterwarten.
///
/// Das Präfix trennt den gemeldeten `StateError` vom ursprünglichen: Wirft die Bedingung selbst einen `StateError`, erfüllt auch der
/// rohe, unbenannte Fehler „ist ein StateError mit dem Originaltext“. Erst das Präfix am Anfang der Meldung belegt, dass er benannt wurde.
void _expectReportedWithName(
  _Outcome out, {
  required String prefix,
  required String conditionFrame,
  String original = 'Null check operator',
}) {
  expect(
    out.error,
    isA<StateError>().having(
      (e) => e.message,
      'message',
      // Das zweite Leerzeichen hinter dem Präfix wäre ein Formatfehler; ohne `what` darf auch keine leere Klammer dort stehen.
      allOf(startsWith(prefix), isNot(startsWith('$prefix ')), startsWith('$prefix$original')),
    ),
    reason: 'eine werfende Bedingung wird sofort als StateError mit ihrem Namen gemeldet: nicht roh durchgereicht, nicht verschluckt',
  );
  expect(
    out.stack.toString(),
    contains(conditionFrame),
    reason: 'der ursprüngliche Stack der Bedingung bleibt erhalten, nicht nur der Stack der Wartefunktion',
  );
  expect(
    out.elapsed,
    lessThan(const Duration(seconds: 2)),
    reason: 'sofortiger Abbruch: kein Weiterwarten bis zur Frist, kein Verschlucken',
  );
}

/// Prüft die unveränderte Zeitüberschreitung: `StateError` mit genau [message], nach mindestens [atLeast], aber deutlich vor 5 s.
void _expectTimedOut(_Outcome out, {required String message, required Duration atLeast}) {
  expect(
    out.error,
    isA<StateError>().having((e) => e.message, 'message', message),
    reason: 'eine nie wahre Bedingung endet mit der Zeitüberschreitung, nicht mit einem Fehler der Bedingung',
  );
  expect(out.elapsed, greaterThanOrEqualTo(atLeast), reason: 'es wurde bis zur Frist gewartet');
  expect(out.elapsed, lessThan(const Duration(seconds: 5)), reason: 'die Frist wird eingehalten (großzügig wegen CI-Last)');
}

void main() {
  test('#701 AC-001: E2e.until meldet eine werfende Bedingung sofort mit Namen', () async {
    final named = await _measure(() => E2e.until(_syncConditionThrows, timeout: _guard, what: 'W1'));
    _expectReportedWithName(named, prefix: 'Wartebedingung wirft (W1): ', conditionFrame: '_syncConditionThrows');

    // Ohne `what`: keine leere Klammer und kein doppeltes Leerzeichen.
    final unnamed = await _measure(() => E2e.until(_syncConditionThrows, timeout: _guard));
    _expectReportedWithName(unnamed, prefix: 'Wartebedingung wirft: ', conditionFrame: '_syncConditionThrows');

    // Falsch beim ersten und zweiten Aufruf, erst der dritte wirft: Auch eine Bedingung, die schon verneint wurde, bricht beim Werfen
    // sofort ab. Genau drei Aufrufe belegen, dass weder früher abgebrochen noch nach dem Fehler weitergefragt wurde.
    var calls = 0;
    final afterFalse = await _measure(
      () => E2e.until(
        () {
          calls++;
          if (calls < 3) return false;
          return _syncConditionThrows();
        },
        timeout: _guard,
        what: 'W1b',
      ),
    );
    _expectReportedWithName(afterFalse, prefix: 'Wartebedingung wirft (W1b): ', conditionFrame: '_syncConditionThrows');
    expect(calls, 3, reason: 'zweimal falsch, beim dritten Aufruf geworfen und sofort abgebrochen: kein Weiterfragen nach dem Fehler');

    // Kein TypeError, sondern ein StateError: Ein Helfer, der nur `on TypeError catch` fängt, ließe ihn roh durch (ohne Präfix).
    final otherError = await _measure(() => E2e.until(_syncStateErrorCondition, timeout: _guard, what: 'W1c'));
    _expectReportedWithName(
      otherError,
      prefix: 'Wartebedingung wirft (W1c): ',
      conditionFrame: '_syncStateErrorCondition',
      original: _stateErrorText,
    );

    // Keine `Error`-Unterklasse, sondern eine `Exception`: Ein Helfer, der nur `on Error catch` fängt, ließe sie roh durch (ohne Präfix).
    // Zusammen mit dem StateError oben belegt das, dass er jeden Fehler fängt (keine `on`-Klausel), wie AC-001 es verlangt.
    final exception = await _measure(() => E2e.until(_syncExceptionCondition, timeout: _guard, what: 'W1d'));
    _expectReportedWithName(
      exception,
      prefix: 'Wartebedingung wirft (W1d): ',
      conditionFrame: '_syncExceptionCondition',
      original: _exceptionText,
    );
  });

  test('#701 AC-002: E2e.untilAsync meldet eine werfende Bedingung sofort mit Namen', () async {
    final named = await _measure(() => E2e.untilAsync(_asyncConditionThrows, timeout: _guard, what: 'W2'));
    _expectReportedWithName(named, prefix: 'Wartebedingung wirft (W2): ', conditionFrame: '_asyncConditionThrows');

    // Ohne `what`: keine leere Klammer und kein doppeltes Leerzeichen.
    final unnamed = await _measure(() => E2e.untilAsync(_asyncConditionThrows, timeout: _guard));
    _expectReportedWithName(unnamed, prefix: 'Wartebedingung wirft: ', conditionFrame: '_asyncConditionThrows');

    // Wie bei AC-001: zweimal falsch, der dritte Aufruf wirft; genau drei Aufrufe.
    var calls = 0;
    final afterFalse = await _measure(
      () => E2e.untilAsync(
        () async {
          calls++;
          if (calls < 3) return false;
          return _asyncConditionThrows();
        },
        timeout: _guard,
        what: 'W2b',
      ),
    );
    _expectReportedWithName(afterFalse, prefix: 'Wartebedingung wirft (W2b): ', conditionFrame: '_asyncConditionThrows');
    expect(calls, 3, reason: 'zweimal falsch, beim dritten Aufruf geworfen und sofort abgebrochen: kein Weiterfragen nach dem Fehler');

    // Vorbedingung des nächsten Falls: Die Funktion wirft wirklich synchron und liefert kein `Future`, das den Fehler trüge.
    expect(_throwsBeforeFuture, throwsA(isA<TypeError>()), reason: 'der Fall braucht einen Wurf vor dem ersten Future');
    final syncThrow = await _measure(() => E2e.untilAsync(_throwsBeforeFuture, timeout: _guard, what: 'W2c'));
    _expectReportedWithName(syncThrow, prefix: 'Wartebedingung wirft (W2c): ', conditionFrame: '_syncConditionThrows');

    // Wie bei AC-001: ein StateError statt eines TypeError, hier im Future einer `async`-Bedingung.
    final otherError = await _measure(() => E2e.untilAsync(_asyncStateErrorCondition, timeout: _guard, what: 'W2d'));
    _expectReportedWithName(
      otherError,
      prefix: 'Wartebedingung wirft (W2d): ',
      conditionFrame: '_asyncStateErrorCondition',
      original: _stateErrorText,
    );

    // Wie bei AC-001: eine `Exception` statt eines `Error`, hier im Future einer `async`-Bedingung (trennt `on Error catch`).
    final exception = await _measure(() => E2e.untilAsync(_asyncExceptionCondition, timeout: _guard, what: 'W2e'));
    _expectReportedWithName(
      exception,
      prefix: 'Wartebedingung wirft (W2e): ',
      conditionFrame: '_asyncExceptionCondition',
      original: _exceptionText,
    );
  });

  test('#701 AC-003: eine nie wahre Bedingung endet unverändert mit der Zeitüberschreitung', () async {
    // 300 ms: kurz genug für die Testlaufzeit, lang genug für mehrere Abfragen im Abstand von 150 ms. Die Untergrenze 250 ms belegt,
    // dass wirklich gewartet wurde; die Obergrenze 5 s lässt CI-Last zu.
    const wait = Duration(milliseconds: 300);
    final viaUntil = await _measure(() => E2e.until(() => false, timeout: wait, what: 'W3'));
    _expectTimedOut(viaUntil, message: 'Zeitüberschreitung: W3', atLeast: const Duration(milliseconds: 250));
    final viaUntilAsync = await _measure(() => E2e.untilAsync(() => Future<bool>.value(false), timeout: wait, what: 'W3'));
    _expectTimedOut(viaUntilAsync, message: 'Zeitüberschreitung: W3', atLeast: const Duration(milliseconds: 250));

    // Ohne `what` steht nur „Zeitüberschreitung“ da. Kürzere Frist (100 ms), damit der Test insgesamt unter 2 s bleibt.
    const short = Duration(milliseconds: 100);
    final unnamedUntil = await _measure(() => E2e.until(() => false, timeout: short));
    _expectTimedOut(unnamedUntil, message: 'Zeitüberschreitung', atLeast: const Duration(milliseconds: 90));
    final unnamedUntilAsync = await _measure(() => E2e.untilAsync(() => Future<bool>.value(false), timeout: short));
    _expectTimedOut(unnamedUntilAsync, message: 'Zeitüberschreitung', atLeast: const Duration(milliseconds: 90));
  });

  test('#701 AC-004: wird die Bedingung wahr, kehrt der Aufruf ohne Fehler zurück', () async {
    // Falsch bei den ersten zwei Abfragen, wahr ab der dritten: Der Aufruf muss mehrfach abfragen und dann zurückkehren.
    var syncCalls = 0;
    final viaUntil = await _measure(() => E2e.until(() => ++syncCalls >= 3, timeout: _guard, what: 'W4'));
    expect(viaUntil.error, isNull, reason: 'E2e.until kehrt ohne Fehler zurück, sobald die Bedingung wahr ist');
    expect(syncCalls, greaterThanOrEqualTo(3), reason: 'die Bedingung wurde bis zur dritten Abfrage immer wieder geprüft');
    expect(viaUntil.elapsed, lessThan(const Duration(seconds: 5)), reason: 'kein Warten bis zur Frist');

    var asyncCalls = 0;
    final viaUntilAsync = await _measure(
      () => E2e.untilAsync(() => Future<bool>.value(++asyncCalls >= 3), timeout: _guard, what: 'W4'),
    );
    expect(viaUntilAsync.error, isNull, reason: 'E2e.untilAsync kehrt ohne Fehler zurück, sobald die Bedingung wahr ist');
    expect(asyncCalls, greaterThanOrEqualTo(3), reason: 'die Bedingung wurde bis zur dritten Abfrage immer wieder geprüft');
    expect(viaUntilAsync.elapsed, lessThan(const Duration(seconds: 5)), reason: 'kein Warten bis zur Frist');
  });
}

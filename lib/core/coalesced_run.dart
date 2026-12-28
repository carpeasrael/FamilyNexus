import 'dart:async';

/// Ein Lauf zur Zeit: Anstöße während eines Durchlaufs fassen zu genau einem weiteren zusammen (#800).
///
/// Der weitere Durchlauf läuft auch, wenn der laufende scheitert; nach zwei Fehlern in Folge ist Schluss, auch wenn noch einer
/// vorgemerkt ist. Ein gelungener Durchlauf setzt den Zähler zurück. Einen neuen Versuch ohne Anstoß gibt es nicht.
class CoalescedRun {
  /// [stopped]: Der Besitzer ist abgebaut. Dann beginnt kein Durchlauf mehr, und ein Fehler des laufenden bleibt still.
  /// [reportsError]: [trigger] endet mit dem Fehler des letzten Durchlaufs; sonst immer ohne Fehler.
  CoalescedRun(this._once, {required this.onError, required this.stopped, this.reportsError = false});

  final Future<void> Function() _once;

  /// Nach jedem gescheiterten Durchlauf, vor dem weiteren.
  final void Function(Object error) onError;
  final bool Function() stopped;
  final bool reportsError;

  Future<void>? _running;
  bool _again = false;

  bool get running => _running != null;

  /// Das Ende des laufenden Durchlaufs samt vorgemerktem, sonst sofort.
  Future<void> get idle => _running ?? Future<void>.value();

  /// Beginnt einen Durchlauf oder merkt einen weiteren vor. Das Future endet mit dem letzten Durchlauf.
  Future<void> trigger() {
    if (stopped()) return idle;
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    final done = Completer<void>();
    // Vor dem ersten Durchlauf gesetzt: Auch ein Anstoß aus dessen synchronem Anfang merkt nur vor.
    _running = done.future;
    // Wartet niemand auf das Ende, darf ein Fehler nicht unbehandelt bleiben.
    done.future.ignore();
    _loop(done);
    return done.future;
  }

  Future<void> _loop(Completer<void> done) async {
    (Object, StackTrace)? failure;
    try {
      var failedBefore = false;
      do {
        _again = false;
        failure = null;
        try {
          await _once();
          failedBefore = false;
        } catch (e, st) {
          if (stopped()) break;
          failure = (e, st);
          onError(e);
          if (failedBefore) break;
          failedBefore = true;
        }
      } while (_again && !stopped());
    } finally {
      // Zwischen der letzten Prüfung der Vormerkung und hier liegt kein `await`: Ein Anstoß danach beginnt einen neuen Durchlauf.
      _running = null;
      if (failure != null && reportsError) {
        done.completeError(failure.$1, failure.$2);
      } else {
        done.complete();
      }
    }
  }
}

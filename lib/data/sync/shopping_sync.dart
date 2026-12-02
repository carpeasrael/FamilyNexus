import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/app_log.dart';
import '../../domain/calendar_signal.dart';
import '../../domain/shopping.dart';
import '../../domain/shopping_store.dart';
import '../matrix/matrix_gateway.dart';
import 'send_backoff.dart';

/// Verbindet die lokale Einkaufsliste mit Matrix (E-40):
///
/// * eingehend: Signale streng prüfen ([ShoppingCodec]), per [ShoppingService] zusammenführen;
/// * ausgehend: noch nicht gesendete Änderungen in den Familienraum (Warteschlange mit Wiederholung);
/// * Resync: beim Beitritt neuer Mitglieder alle Einträge erneut senden, die man zuletzt selbst bearbeitet hat.
class ShoppingSync {
  ShoppingSync({
    required this.gateway,
    required this.service,
    required this.store,
    this.retryInterval = const Duration(seconds: 60),
    DateTime Function()? clock,
    Duration backoffBase = const Duration(seconds: 5),
    Duration backoffMax = const Duration(seconds: 60),
  }) : _backoff = SendBackoff(clock: clock, base: backoffBase, max: backoffMax);

  final MatrixGateway gateway;
  final ShoppingService service;
  final ShoppingStore store;
  final Duration retryInterval;
  final SendBackoff _backoff;

  /// Wird nach jeder Änderung des lokalen Bestands aufgerufen.
  void Function()? onChanged;

  /// Ein anderes Mitglied hat einen neuen Eintrag angelegt, nach der Grundlinie [MatrixGateway.liveSince] (#254).
  /// Verlauf, Wiedergabe der Historie und Neuanmeldung lösen nichts aus, auch wenn sie erst später verarbeitet werden:
  /// Entscheidend ist der Server-Zeitstempel des Ereignisses, nicht der Zeitpunkt der Verarbeitung.
  void Function()? onIncomingNew;

  /// Blockierte Mitglieder (Einstellungen); deren Einträge lösen keine Meldung aus.
  Set<String> Function() blocked = _none;
  static Set<String> _none() => const <String>{};

  /// Verworfene (ungültige oder unberechtigte) Ereignisse.
  int rejected = 0;

  StreamSubscription<CalendarSignal>? _sub;
  Timer? _timer;
  Timer? _debounce;
  bool _publishing = false;
  bool _again = false;

  /// Geschlossen (#671): Der Sendeweg ([kick], [publishPending]) sendet und schreibt nichts mehr. Die Warteschlange der
  /// eingegangenen Signale prüft den Vermerk bewusst nicht, sie läuft aus (`AppServices.wipeAccountData` wartet darauf).
  bool _disposed = false;

  String get _me => service.myUserId;

  /// Fehlerstand der Warteschlange (Tests).
  @visibleForTesting
  SendBackoff get backoff => _backoff;

  /// Familie, zu der der lokale Bestand gehört (#140). Ohne Angabe beim Start: die erste bekannte.
  String? _room;

  /// `false`: Der Bestand gehört zu einer anderen Familie als der aktuellen. „Keine Familie“ ist kein Wechsel.
  bool get _sameFamily {
    final current = gateway.family?.roomId;
    final room = _room ??= current;
    return room == null || current == null || room == current;
  }

  // Eingehende Signale werden strikt nacheinander verarbeitet.
  Future<void> _queue = Future<void>.value();

  void _enqueue(CalendarSignal s) {
    _queue = _queue.then((_) => _onSignal(s)).catchError((Object e) {
      AppLog.e('shopping', 'Signal konnte nicht verarbeitet werden', e);
    });
  }

  /// Wartet, bis alle bisher eingegangenen Signale verarbeitet sind (Tests).
  Future<void> idle() => _queue;

  /// [familyRoom]: Familie, für die `AppServices.openCalendar` den lokalen Bestand beansprucht hat.
  void start({String? familyRoom}) {
    _disposed = false;
    _room ??= familyRoom;
    _sub ??= gateway.calendarSignals.listen(_enqueue);
    _timer ??= Timer.periodic(retryInterval, (_) => kick());
    _backoff.changed(_gatewayState()); // Ausgangszustand merken, erst spätere Wechsel heben das Fenster auf
    gateway.addListener(_onGatewayChanged);
    kick();
  }

  Object _gatewayState() => (gateway.session, gateway.userId, gateway.server, gateway.family?.roomId, gateway.initialSyncDone);

  /// Im Wartefenster nach einem Sendefehler löst eine Meldung des Gateways keinen neuen Versuch aus (#132).
  void _onGatewayChanged() {
    final changed = _backoff.changed(_gatewayState());
    if (!changed && _backoff.blocked) return;
    kick();
  }

  void dispose() {
    _disposed = true;
    _sub?.cancel().ignore();
    _timer?.cancel();
    _debounce?.cancel();
    gateway.removeListener(_onGatewayChanged);
  }

  /// Plant einen Sendeversuch (entprellt).
  void kick() {
    if (_disposed) return; // nach dispose entsteht kein neuer Timer mehr (#671)
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () => publishPending().ignore());
  }

  Future<void> _onSignal(CalendarSignal s) async {
    // Bleibt in der Historie des Gateways für die neuen Dienste (#140).
    if (!_sameFamily) return;
    try {
      switch (s) {
        case ShoppingSignal():
          final item = ShoppingCodec.decode(s.content, sender: s.sender);
          if (item == null) {
            rejected++;
            AppLog.w('shopping', 'Ungültigen Einkaufseintrag verworfen');
            return;
          }
          final result = await service.applyIncomingResult(item);
          if (result == ApplyResult.none) return;
          onChanged?.call();
          if (result == ApplyResult.created && _isNewFromOther(s)) onIncomingNew?.call();
        case MemberJoinedSignal():
          // Zuverlässig: erneut zum Senden vormerken; die Warteschlange erledigt den Rest.
          await store.requeueLastEditedBy(_me);
          kick();
        default:
          break;
      }
    } catch (e) {
      AppLog.e('shopping', 'Einkaufseintrag konnte nicht verarbeitet werden', e);
    }
  }

  bool _isNewFromOther(CalendarSignal s) {
    final since = gateway.liveSince;
    return since != null && s.timestamp.isAfter(since) && s.sender != _me && !blocked().contains(s.sender);
  }

  bool get _canPublish => gateway.session == SessionState.ready && gateway.initialSyncDone && gateway.family != null && _sameFamily;

  /// Sendet alle noch nicht gesendeten eigenen Änderungen. Läuft nie parallel; bei Fehlern bleibt
  /// alles für den nächsten Versuch erhalten. Unerwartete Fehler werden protokolliert und zählen als Fehlversuch (#459).
  Future<void> publishPending() async {
    if (_disposed) return; // kein neuer Durchlauf nach dispose (#671)
    if (_publishing) {
      _again = true;
      return;
    }
    _publishing = true;
    try {
      do {
        _again = false;
        if (_disposed || !_canPublish) break;
        final pending = (await store.pendingPublish()).where((i) => i.by == _me).toList()
          ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
        for (final i in pending) {
          // Abbruch (#140, nach dispose #671): zählt weder als Erfolg noch als Fehler; kein weiterer Eintrag geht hinaus.
          if (_disposed || !_canPublish) return;
          try {
            await gateway.publishShoppingItem(i);
            await store.markPublished(i.id, i.version);
          } on GatewayException catch (err) {
            if (err.error == GatewayError.invalidInput) {
              // Lokal als nicht sendbar erkannt: nicht endlos wiederholen.
              AppLog.w('shopping', 'Eintrag nicht sendbar, Warteschlange bereinigt');
              await store.markPublished(i.id, i.version);
              continue;
            }
            AppLog.w('shopping', 'Senden verschoben (${err.error.name})');
            _backoff.failure();
            return;
          }
        }
        _backoff.success();
      } while (_again);
    } catch (e) {
      // Unerwarteter Fehler (z. B. lokale Datenbank, #459): protokollieren und als Fehlversuch zählen;
      // die Warteschlange bleibt erhalten, der nächste Anstoß oder der Timer versucht es erneut.
      AppLog.e('shopping', 'Sendedurchlauf gescheitert', e);
      _backoff.failure();
    } finally {
      _publishing = false;
    }
  }
}

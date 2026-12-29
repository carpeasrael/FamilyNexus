import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/app_log.dart';
import '../../domain/calendar_signal.dart';
import '../../domain/family.dart';
import '../../domain/time_off.dart';
import '../../domain/time_off_codec.dart';
import '../../domain/time_off_service.dart';
import '../../domain/time_off_store.dart';
import '../matrix/matrix_gateway.dart';
import 'send_backoff.dart';

/// Verbindet Ferien und Urlaub mit Matrix (#604, E-121), nach dem Muster von `AnniversarySync`:
///
/// * eingehend: Signale streng prüfen ([TimeOffCodec]), per [TimeOffService] zusammenführen;
/// * ausgehend: noch nicht gesendete eigene Einträge (Warteschlange mit Wiederholung);
/// * Resync: beim Beitritt neuer Mitglieder alles erneut senden, was dieses Konto zuletzt bearbeitet hat, auch Löschmarken.
///   Fremde Einträge sendet niemand neu.
class TimeOffSync {
  TimeOffSync({
    required this.gateway,
    required this.service,
    required this.store,
    this.retryInterval = const Duration(seconds: 60),
    this.kickDelay = const Duration(milliseconds: 200),
    DateTime Function()? clock,
    Duration backoffBase = const Duration(seconds: 5),
    Duration backoffMax = const Duration(seconds: 60),
  }) : _backoff = SendBackoff(clock: clock, base: backoffBase, max: backoffMax);

  final MatrixGateway gateway;
  final TimeOffService service;
  final TimeOffStore store;
  final Duration retryInterval;

  /// Entprellzeit zwischen einem Anstoß ([kick]) und dem Sendedurchlauf. Tests setzen sie hoch, damit nur der Test sendet.
  final Duration kickDelay;
  final SendBackoff _backoff;

  /// Wird nach jeder Änderung des lokalen Bestands aufgerufen.
  void Function()? onChanged;

  /// Verworfene (ungültige) Ereignisse.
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

  Future<void> _queue = Future<void>.value();

  void _enqueue(CalendarSignal s) {
    _queue = _queue.then((_) => _onSignal(s)).catchError((Object e) {
      AppLog.e('timeoff', 'Signal konnte nicht verarbeitet werden', e);
    });
  }

  /// Wartet, bis alle bisher eingegangenen Signale verarbeitet sind (Schließen der Familie, Tests).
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

  void kick() {
    if (_disposed) return; // nach dispose entsteht kein neuer Timer mehr (#671)
    _debounce?.cancel();
    _debounce = Timer(kickDelay, () => publishPending().ignore());
  }

  Future<void> _onSignal(CalendarSignal s) async {
    // Bleibt in der Historie des Gateways für die neuen Dienste (#140). Ohne Familienstand wird nicht gebucht: Die Rolle des
    // Absenders wäre unbekannt.
    if (!_sameFamily || gateway.family == null) return;
    try {
      switch (s) {
        case TimeOffSignal():
          final entry = TimeOffCodec.decode(s.content, sender: s.sender);
          if (entry == null) {
            rejected++;
            AppLog.w('timeoff', 'Ungültiger Ferien- oder Urlaubseintrag verworfen');
            return;
          }
          if (await service.applyIncoming(entry)) onChanged?.call();
        case MemberJoinedSignal():
          await store.requeueLastEditedBy(_me);
          kick();
        default:
          break;
      }
    } catch (e) {
      AppLog.e('timeoff', 'Ferien- oder Urlaubs-Ereignis konnte nicht verarbeitet werden', e);
    }
  }

  bool get _canPublish => gateway.session == SessionState.ready && gateway.initialSyncDone && gateway.family != null && _sameFamily;

  /// Eigener Urlaub zuerst: Er hängt an keiner Rolle.
  static int _sendOrder(TimeOff a, TimeOff b) {
    final leaveFirst = (a.kind == TimeOffKind.leave ? 0 : 1).compareTo(b.kind == TimeOffKind.leave ? 0 : 1);
    return leaveFirst != 0 ? leaveFirst : a.updatedAt.compareTo(b.updatedAt);
  }

  /// Entscheidet unmittelbar vor dem Senden, was mit einem wartenden Eintrag geschieht.
  Future<_Outgoing> _decide(TimeOff t) async {
    if (t.kind == TimeOffKind.leave) {
      // Ein entfernter Urlaub geht nicht mehr hinaus, seine Löschmarke immer: Sie trägt weder Namen noch Zeitraum und löscht
      // ihn auch dort, wo das Entfernen verworfen wurde.
      return !t.deleted && await service.isRemoved(t.owner, t.id) ? _Outgoing.settle : _Outgoing.send;
    }
    return switch (service.roleOf(_me)) {
      Role.moderator => _Outgoing.send,
      Role.member => _Outgoing.settle, // herabgestuft: Kein Empfänger nähme ihn an. Die Zeile bleibt gespeichert.
      null => _Outgoing.wait,
    };
  }

  /// Sendet alle noch nicht gesendeten eigenen Einträge. Läuft nie parallel. Unerwartete Fehler werden protokolliert und
  /// zählen als Fehlversuch (#459).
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
        final entries = (await store.pending()).where((t) => t.by == _me).toList()..sort(_sendOrder);
        for (final t in entries) {
          if (_disposed || !_canPublish) return;
          final decision = await _decide(t);
          // Abbruch (#140, nach dispose #671): zählt weder als Erfolg noch als Fehler; kein weiterer Eintrag geht hinaus.
          if (_disposed || !_canPublish) return;
          if (decision == _Outgoing.wait) continue;
          if (decision == _Outgoing.settle) {
            await store.markPublished(t);
            continue;
          }
          try {
            await gateway.publishTimeOff(t);
            await store.markPublished(t);
          } on GatewayException catch (err) {
            if (err.error == GatewayError.invalidInput) {
              AppLog.w('timeoff', 'Eintrag nicht sendbar, Warteschlange bereinigt');
              await store.markPublished(t);
              continue;
            }
            AppLog.w('timeoff', 'Senden verschoben (${err.error.name})');
            _backoff.failure();
            return;
          }
        }
        _backoff.success();
      } while (_again);
    } catch (e) {
      // Unerwarteter Fehler (z. B. lokale Datenbank, #459): protokollieren und als Fehlversuch zählen;
      // die Warteschlange bleibt erhalten, der nächste Anstoß oder der Timer versucht es erneut.
      AppLog.e('timeoff', 'Sendedurchlauf gescheitert', e);
      _backoff.failure();
    } finally {
      _publishing = false;
    }
  }
}

/// Senden; ohne Senden als erledigt vermerken; in der Warteschlange lassen (Rolle unbekannt).
enum _Outgoing { send, settle, wait }

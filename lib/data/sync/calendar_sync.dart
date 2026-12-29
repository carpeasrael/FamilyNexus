import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/app_log.dart';
import '../../domain/calendar_event.dart';
import '../../domain/calendar_service.dart';
import '../../domain/calendar_signal.dart';
import '../../domain/conflict.dart';
import '../../domain/event_codec.dart';
import '../../domain/event_store.dart';
import '../../domain/family.dart';
import '../matrix/matrix_gateway.dart';
import 'send_backoff.dart';

/// Verbindet lokale Termine mit Matrix (E-09, E-13):
///
/// * eingehend: Signale prüfen (Codec, Absender), per [CalendarService] anwenden;
/// * ausgehend: nicht veröffentlichte Termine senden – **geteilte nur in den
///   Familienraum, private nur in den privaten Raum** (Warteschlange mit Wiederholung);
/// * Resync: beim Beitritt neuer Mitglieder die eigenen geteilten Termine erneut senden.
class CalendarSync {
  CalendarSync({
    required this.gateway,
    required this.service,
    required this.store,
    DateTime Function()? clock,
    this.retryInterval = const Duration(seconds: 60),
    this.reconcileInterval = defaultReconcileInterval,
    Duration backoffBase = const Duration(seconds: 5),
    Duration backoffMax = const Duration(seconds: 60),
  })  : _clock = clock ?? DateTime.now,
        _backoff = SendBackoff(clock: clock, base: backoffBase, max: backoffMax);

  final MatrixGateway gateway;
  final CalendarService service;
  final EventStore store;
  final Duration retryInterval;

  /// Regelmäßiger Abgleich mit dem Homeserver (#358), zusätzlich zum Abgleich nach jeder Änderung.
  static const Duration defaultReconcileInterval = Duration(minutes: 15);
  final Duration reconcileInterval;
  final DateTime Function() _clock;
  final SendBackoff _backoff;

  /// Wird nach jeder Änderung des lokalen Bestands aufgerufen.
  void Function()? onChanged;

  StreamSubscription<CalendarSignal>? _sub;
  Timer? _timer;
  Timer? _reconcileTimer;
  Timer? _debounce;
  bool _publishing = false;
  bool _again = false;

  /// Geschlossen (#671): Der Sendeweg ([kick], [publishPending]) sendet und schreibt nichts mehr. Die Warteschlange der
  /// eingegangenen Signale prüft den Vermerk bewusst nicht, sie läuft aus (`AppServices.wipeAccountData` wartet darauf).
  bool _disposed = false;
  int rejected = 0;
  DateTime? _lastRsvpTs;

  String get _me => service.myUserId;

  /// Fehlerstand der Warteschlange (Tests).
  @visibleForTesting
  SendBackoff get backoff => _backoff;

  /// Familie, zu der der lokale Bestand gehört (#140). Ohne Angabe beim Start: die erste bekannte.
  String? _room;

  /// `false`: Der Bestand gehört zu einer anderen Familie als der aktuellen. Dann geht nichts mehr hinaus und nichts
  /// mehr hinein, bis `AppRoot` die Dienste neu aufgebaut hat. „Keine Familie“ ist kein Wechsel.
  bool get sameFamily {
    final current = gateway.family?.roomId;
    final room = _room ??= current;
    return room == null || current == null || room == current;
  }

  // Eingehende Signale werden strikt nacheinander verarbeitet (keine Überholvorgänge).
  Future<void> _queue = Future<void>.value();

  void _enqueue(CalendarSignal s) {
    _queue = _queue.then((_) => _onSignal(s)).catchError((Object e) {
      AppLog.e('sync', 'Signal konnte nicht verarbeitet werden', e);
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
    _reconcileTimer ??= Timer.periodic(reconcileInterval, (_) => reconcile().ignore());
    _backoff.changed(_gatewayState()); // Ausgangszustand merken, erst spätere Wechsel heben das Fenster auf
    gateway.addListener(_onGatewayChanged);
    kick();
  }

  Object _gatewayState() => (gateway.session, gateway.userId, gateway.server, gateway.family?.roomId, gateway.initialSyncDone);

  /// Der Gateway meldet sich auch nach jedem Fehlerereignis eines Sendeversuchs; im Wartefenster nach einem
  /// Fehler löst das keinen neuen Versuch aus (#132). Anmeldung, Wiederverbindung und Konto-/Familienwechsel
  /// heben das Fenster auf.
  void _onGatewayChanged() {
    _maybeRetryDeferred();
    final changed = _backoff.changed(_gatewayState());
    if (!changed && _backoff.blocked) return;
    kick();
  }

  /// Rollenabbild der gepufferten Fremdfassungen beim letzten Wiederholungslauf; nur eine Änderung löst einen neuen aus.
  String? _deferredState;

  /// Gateway-Änderungen sind häufig: Ein Wiederholungslauf entsteht nur, wenn gepuffert ist und sich das Rollenabbild
  /// der gepufferten Absender geändert hat (kein Lesen des Bestands sonst, E-112).
  void _maybeRetryDeferred() {
    if (!service.hasDeferred) {
      _deferredState = null;
      return;
    }
    final state = service.deferredRoleState;
    if (state == _deferredState) return;
    _deferredState = state;
    _queue = _queue.then((_) => _retryDeferred()).catchError((Object e) {
      AppLog.e('sync', 'Gepufferte Fassungen konnten nicht geprüft werden', e);
    });
  }

  Future<void> _retryDeferred() async {
    if (!sameFamily) return;
    if (await service.retryDeferred()) onChanged?.call();
    _deferredState = service.hasDeferred ? service.deferredRoleState : null;
  }

  void dispose() {
    _disposed = true;
    _sub?.cancel().ignore();
    _timer?.cancel();
    _reconcileTimer?.cancel();
    _debounce?.cancel();
    gateway.removeListener(_onGatewayChanged);
  }

  /// Gleicht mit dem Homeserver ab und stößt danach die Warteschlange an (#358). Nur mit bereiter Sitzung und
  /// unveränderter Familie; neue Termine treffen als Signale ein und laufen durch [_enqueue].
  Future<void> reconcile() async {
    if (!_canPublish) return;
    await gateway.syncNow();
    kick();
  }

  /// Plant einen Sendeversuch (entprellt).
  void kick() {
    if (_disposed) return; // nach dispose entsteht kein neuer Timer mehr (#671)
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () => publishPending().ignore());
  }

  // ------------------------------------------------------------- eingehend

  Future<void> _onSignal(CalendarSignal s) async {
    // Bleibt in der Historie des Gateways für die neuen Dienste.
    if (!sameFamily) return;
    try {
      switch (s) {
        case SharedEventSignal():
          await _apply(EventCodec.decode(s.content, sender: s.sender, visibility: EventVisibility.shared), s.timestamp);
        case PrivateEventSignal():
          // Private Termine stammen ausschließlich vom eigenen Konto.
          if (s.sender != _me) {
            rejected++;
            AppLog.w('sync', 'Fremder Absender im privaten Raum verworfen');
            return;
          }
          await _apply(EventCodec.decode(s.content, sender: s.sender, visibility: EventVisibility.private), s.timestamp);
        case RsvpSignal():
          final r = EventCodec.decodeRsvp(s.content);
          if (r == null) {
            rejected++;
            return;
          }
          // Nur Antworten auf bekannte, geteilte Termine werden gespeichert (Speicherschutz).
          final known = await store.get(r.eventId);
          if (known == null || !known.isShared) {
            rejected++;
            return;
          }
          // Nur eine wirksame Änderung lädt den Kalender neu; Duplikate und ältere Zusagen nicht (#131).
          if (await store.putRsvp(r.eventId, s.sender, r.status, r.timestamp)) onChanged?.call();
        case ShoppingSignal():
        case TaskListSignal():
        case TaskLogSignal():
          break; // gehört dem Einkaufszettel (ShoppingSync)
        case EventThemeSignal():
          break; // gehört EventThemeSync (E-99)
        case AnniversarySignal():
          break; // gehört AnniversarySync (E-104)
        case TimeOffSignal():
          break; // gehört TimeOffSync (#604, E-121)
        case ContactSignal():
          break; // gehört ContactSync (#119, E-114)
        case MemberPolicySignal():
          break; // gehört ContactSync (#119, K5, E-114)
        case AvatarPhotoSignal():
        case AvatarResetSignal():
          break; // gehört AvatarPhotoSync (#434, E-111)
        case MemberJoinedSignal():
          // Zuverlässig: erneut zum Senden vormerken; die Warteschlange (mit Wiederholung)
          // erledigt den Rest, auch nach Neustart.
          await store.requeueOwnShared(_me);
          kick();
          await _retryDeferred(); // ein neues Mitglied ändert das Familienbild (E-112)
      }
    } catch (e) {
      AppLog.e('sync', 'Kalender-Ereignis konnte nicht verarbeitet werden', e);
    }
  }

  Future<void> _apply(DecodeResult r, DateTime serverTime) async {
    final e = r.event;
    final sender = r.sender;
    if (e == null || sender == null) {
      rejected++;
      AppLog.w('sync', 'Ungültiges Kalender-Ereignis verworfen (${r.error})');
      return;
    }
    final resolution = await service.applyFrom(e, sender: sender, serverTime: serverTime);
    // Nur neue und geänderte Termine laden den Kalender neu. Duplikate, ältere Fassungen (nur Verlauf) und
    // abgelehnte Absender ändern den Bestand nicht (#131).
    if (resolution == Resolution.insert || resolution == Resolution.replace) onChanged?.call();
  }

  // -------------------------------------------------------------- ausgehend

  bool get _canPublish => gateway.session == SessionState.ready && gateway.initialSyncDone && sameFamily;

  /// Sendet alle noch nicht veröffentlichten eigenen Termine und Zusagen.
  /// Läuft nie parallel; bei Fehlern bleibt alles für den nächsten Versuch erhalten.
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
        // Beide Teile laufen bei Sendefehlern immer; der Durchlauf zählt höchstens einen Fehler (#132). Eine
        // unerwartete Ausnahme beendet ihn sofort und wird unten gezählt (#444).
        final eventsOk = await _publishEvents();
        final rsvpsOk = await _publishRsvps();
        // Abgebrochen (#140, nach dispose #671): zählt weder als Erfolg noch als Fehler.
        if (_disposed || !_canPublish) break;
        if (eventsOk && rsvpsOk) {
          _backoff.success();
        } else {
          _backoff.failure();
          break;
        }
      } while (_again);
    } catch (e) {
      // Unerwarteter Fehler (z. B. lokale Datenbank, #444): protokollieren und als Fehlversuch zählen; die
      // Warteschlange bleibt erhalten, der nächste Anstoß oder der Timer versucht es erneut.
      AppLog.e('sync', 'Sendedurchlauf gescheitert', e);
      _backoff.failure();
    } finally {
      _publishing = false;
    }
  }

  /// `false`, wenn ein Sendefehler oder ein Abbruch ([_canPublish]) den Durchlauf beendet hat.
  Future<bool> _publishEvents() async {
    // Eigene Termine und eigene Moderatorfassungen fremder Termine (E-112).
    final pending = (await store.pendingPublish()).where((e) => e.ownerId == _me || e.editorId == _me).toList()
      ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    for (var e in pending) {
      // Nach dispose (#671) geht kein weiterer Termin hinaus, und das Neustempeln unten (`store.put`, das Einzige im
      // Sendeweg, das eine Zeile anlegen kann) entfällt: Zwischen dieser Abfrage und `store.put` liegt kein `await`.
      if (_disposed || !_canPublish) return false;
      if (e.ownerId != _me) {
        // Moderatorfassung: Ist die Rolle sicher `member` (herabgestuft), wird sie nicht gesendet und gilt als
        // erledigt; bei unbekannter Familie oder Rolle bleibt sie in der Warteschlange.
        final role = service.roleOf(_me);
        if (role == Role.member) {
          AppLog.w('sync', 'Moderatorfassung nicht gesendet (nicht mehr Moderator)');
          await store.markPublished(e.id, e.version);
          continue;
        }
        if (role == null) continue;
        // Der Empfänger prüft `updatedAt` gegen die Serverzeit (±2 Tage): Eine lange liegen gebliebene Fassung wird
        // vor dem Senden neu gestempelt (gleiche Version; sie wurde nie gesendet).
        final now = _clock().toUtc();
        if (now.difference(e.updatedAt) > const Duration(days: 1)) {
          e = e.copyWith(updatedAt: now);
          await store.put(e);
        }
      }
      try {
        if (e.isShared) {
          if (gateway.family == null) continue;
          await gateway.publishSharedEvent(e);
        } else {
          await gateway.publishPrivateEvent(e);
        }
        await store.markPublished(e.id, e.version);
      } on GatewayException catch (err) {
        if (err.error == GatewayError.invalidInput) {
          // Lokal als nicht sendbar erkannt (Codec): nicht endlos wiederholen. Serverfehler
          // werden vom Gateway nie als `invalidInput` gemeldet und bleiben in der Warteschlange.
          AppLog.w('sync', 'Termin nicht sendbar, Warteschlange bereinigt');
          await store.markPublished(e.id, e.version);
          continue;
        }
        AppLog.w('sync', 'Senden verschoben (${err.error.name})');
        return false;
      }
    }
    return true;
  }

  Future<bool> _publishRsvps() async {
    if (gateway.family == null) return true;
    for (final r in await store.pendingRsvps(_me)) {
      if (_disposed) return false; // nach dispose keine weitere Zusage (#671)
      final target = await store.get(r.eventId);
      if (target == null || !target.isShared || target.deleted) {
        await store.markRsvpPublished(r.eventId, _me, r.timestamp);
        continue;
      }
      if (!_canPublish) return false;
      try {
        await gateway.publishRsvp(r.eventId, r.status, r.timestamp);
        await store.markRsvpPublished(r.eventId, _me, r.timestamp);
      } on GatewayException catch (err) {
        AppLog.w('sync', 'Zusage verschoben (${err.error.name})');
        return false;
      }
    }
    return true;
  }

  /// Beim Beitritt neuer Mitglieder: eigene aktuelle geteilte Termine erneut senden
  /// (gleiche Version; Empfänger behandeln das als Duplikat). Neue Mitglieder
  /// können ältere Megolm-Sitzungen nicht lesen (E-13).
  Future<void> resyncOwnShared() async {
    if (!_canPublish || gateway.family == null) return;
    for (final e in await store.all()) {
      if (e.ownerId != _me || !e.isShared || e.deleted) continue;
      if (!_canPublish) return;
      try {
        await gateway.publishSharedEvent(e);
      } on GatewayException catch (err) {
        AppLog.w('sync', 'Resync abgebrochen (${err.error.name})');
        _backoff.failure();
        return;
      }
    }
  }

  // ----------------------------------------------------------------- Zusagen

  /// Speichert die eigene Zusage sofort lokal und sendet sie (mit Warteschlange).
  Future<void> respond(String eventId, RsvpStatus status) async {
    // Streng aufsteigende Zeitstempel: eine spätere Antwort ersetzt immer die frühere.
    var ts = _clock().toUtc();
    final last = _lastRsvpTs;
    if (last != null && !ts.isAfter(last)) ts = last.add(const Duration(milliseconds: 1));
    _lastRsvpTs = ts;
    // Zusagen nur für bekannte, geteilte Termine (privat gewordene Termine verlassen das Gerät nie).
    final target = await store.get(eventId);
    if (target == null || !target.isShared || target.deleted) return;
    await store.putRsvp(eventId, _me, status, ts, published: false);
    onChanged?.call();
    kick();
  }
}

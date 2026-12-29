import 'package:uuid/uuid.dart';

import 'family.dart';
import 'time_off.dart';
import 'time_off_store.dart';

enum TimeOffError { invalid, notAllowed, notFound, limit }

class TimeOffException implements Exception {
  const TimeOffException(this.error);
  final TimeOffError error;

  @override
  String toString() => 'TimeOffException(${error.name})';
}

/// Fachlogik von Ferien und Urlaub (#604, E-121); kennt nur den [TimeOffStore]-Port.
///
/// Ferien pflegen Moderatoren, Urlaub trägt jedes Mitglied für sich ein; fremden Urlaub kann ein Moderator nur entfernen.
/// Beim Empfang entscheidet allein das Ereignis und die Rolle des Absenders in diesem Moment, nie der gespeicherte Bestand;
/// sonst hinge das Ergebnis von der Reihenfolge des Eintreffens ab.
class TimeOffService {
  TimeOffService({
    required this.store,
    required this.myUserId,
    required this.roleOf,
    required this.today,
    DateTime Function()? clock,
    String Function()? idGenerator,
  })  : _clock = clock ?? DateTime.now,
        _newId = idGenerator ?? (() => const Uuid().v4());

  final TimeOffStore store;
  final String myUserId;

  /// Rolle in der Familie; `null` heißt unbekannt (z. B. Mitgliederliste noch nicht geladen) und erlaubt nichts.
  final Role? Function(String userId) roleOf;

  /// Heutiger Kalendertag (UTC-Datum) des Betrachters, dieselbe Quelle wie `CalendarController.today`.
  final DateTime Function() today;
  final DateTime Function() _clock;
  final String Function() _newId;

  Future<void> _tail = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() op) {
    final next = _tail.then((_) => op());
    _tail = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  DateTime get _now => DateTime.fromMillisecondsSinceEpoch(_clock().toUtc().millisecondsSinceEpoch, isUtc: true);

  static String _norm(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

  static Never _fail(TimeOffError e) => throw TimeOffException(e);

  bool _isModerator(String userId) => roleOf(userId) == Role.moderator;

  void _requireModerator() {
    if (!_isModerator(myUserId)) _fail(TimeOffError.notAllowed);
  }

  static void _check(TimeOff t) {
    if (t.validate().isNotEmpty) _fail(TimeOffError.invalid);
  }

  /// Ein Moderator hat den Urlaub entfernt: abgeleitet aus dem gespeicherten Entfernen, am Urlaub selbst steht nichts.
  Future<bool> isRemoved(String owner, String id) async => await store.get(TimeOffKind.removal, owner, id) != null;

  Future<TimeOff> createHoliday({required String name, required DateTime from, required DateTime to}) =>
      _serial(() async {
        _requireModerator();
        return _create(TimeOffKind.holiday, '', name, from, to);
      });

  Future<TimeOff> createLeave({required DateTime from, required DateTime to, String name = ''}) =>
      _serial(() => _create(TimeOffKind.leave, myUserId, name, from, to));

  Future<TimeOff> _create(TimeOffKind kind, String owner, String name, DateTime from, DateTime to) async {
    final entry = TimeOff(kind: kind, owner: owner, id: _newId(), name: _norm(name), from: from, to: to, by: myUserId, updatedAt: _now);
    _check(entry);
    if (!await _hasRoom(entry)) _fail(TimeOffError.limit);
    await _checkActive(entry);
    await store.put(entry, publishedVersion: 0);
    return entry;
  }

  Future<TimeOff> updateHoliday(String id, {required String name, required DateTime from, required DateTime to}) => _serial(() async {
        _requireModerator();
        return _update(await _live(TimeOffKind.holiday, '', id), name, from, to);
      });

  /// Ein von einem Moderator entfernter Urlaub lässt sich nicht mehr ändern (`notFound`).
  Future<TimeOff> updateLeave(String id, {required DateTime from, required DateTime to, String name = ''}) => _serial(() async {
        final current = await _live(TimeOffKind.leave, myUserId, id);
        if (await isRemoved(myUserId, id)) _fail(TimeOffError.notFound);
        return _update(current, name, from, to);
      });

  Future<TimeOff> _update(TimeOff current, String name, DateTime from, DateTime to) async {
    if (current.version >= TimeOff.maxVersion) _fail(TimeOffError.limit);
    final next = current.edited(name: _norm(name), from: from, to: to, by: myUserId, updatedAt: _now);
    _check(next);
    // Nur wer die Zahl der laufenden und künftigen Einträge erhöht, stößt an die Grenze.
    if (!current.activeOn(today())) await _checkActive(next);
    await store.put(next);
    return next;
  }

  Future<void> deleteHoliday(String id) => _serial(() async {
        _requireModerator();
        await _delete(await _live(TimeOffKind.holiday, '', id));
      });

  /// Gelingt auch auf einem entfernten Urlaub: Die Löschmarke gilt auch auf Geräten, die das Entfernen verworfen haben, weil
  /// der Moderator inzwischen ausgetreten oder herabgestuft ist.
  Future<void> deleteLeave(String id) => _serial(() async => _delete(await _live(TimeOffKind.leave, myUserId, id)));

  Future<void> _delete(TimeOff current) async {
    final next = current.tombstone(by: myUserId, updatedAt: _now);
    _check(next);
    // Bei der Höchstversion steigt die Version nicht; ohne den Vermerk stünde die Löschmarke nie in der Warteschlange.
    await store.put(next, publishedVersion: next.version == current.version ? next.version - 1 : null);
  }

  /// Blendet den Urlaub eines anderen Mitglieds aus (auch eines ausgetretenen). Den eigenen löscht man.
  Future<void> removeLeave(String owner, String id) => _serial(() async {
        _requireModerator();
        if (owner == myUserId) _fail(TimeOffError.invalid);
        await _live(TimeOffKind.leave, owner, id);
        if (await isRemoved(owner, id)) _fail(TimeOffError.notFound);
        final entry = TimeOff.removal(owner: owner, id: id, by: myUserId, updatedAt: _now);
        _check(entry);
        if (!await _hasRoom(entry)) _fail(TimeOffError.limit);
        await store.put(entry, publishedVersion: 0);
      });

  Future<TimeOff> _live(TimeOffKind kind, String owner, String id) async {
    final current = await store.get(kind, owner, id);
    if (current == null || current.deleted) _fail(TimeOffError.notFound);
    return current;
  }

  /// Ist im Schlüsselraum Platz für einen **neuen** Schlüssel?
  Future<bool> _hasRoom(TimeOff entry) async {
    final c = await store.counts(entry.kind, entry.owner);
    return switch (entry.kind) {
      TimeOffKind.holiday => c.inSpace < TimeOff.maxHolidays,
      TimeOffKind.leave => c.inSpace < TimeOff.maxLeavesPerOwner,
      TimeOffKind.removal => c.inSpace < TimeOff.maxRemovalsPerOwner && c.ofKind < TimeOff.maxRemovals,
    };
  }

  /// Schreibgrenze der laufenden und künftigen Einträge; [entry] ist noch nicht mitgezählt. Beim Empfang gilt sie nicht: Ein
  /// neuer Urlaub kann vor der Löschmarke eines alten eintreffen.
  Future<void> _checkActive(TimeOff entry) async {
    final day = today();
    if (!entry.activeOn(day)) return;
    final all = await store.all();
    final removed = <String>{for (final t in all) if (t.kind == TimeOffKind.removal && t.owner == entry.owner) t.id};
    final active = all
        .where((t) => t.kind == entry.kind && t.owner == entry.owner && t.id != entry.id && t.activeOn(day) && !removed.contains(t.id))
        .length;
    final limit = entry.kind == TimeOffKind.holiday ? TimeOff.maxActiveHolidays : TimeOff.maxActiveLeaves;
    if (active >= limit) _fail(TimeOffError.limit);
  }

  /// Nimmt einen empfangenen (dekodierten) Eintrag an; `true`, wenn sich der Bestand geändert hat. Der Codec hat
  /// `by == Absender`, Format und Grenzen geprüft.
  Future<bool> applyIncoming(TimeOff incoming) => _serial(() async {
        final allowed = switch (incoming.kind) {
          TimeOffKind.leave => incoming.owner == incoming.by,
          TimeOffKind.holiday || TimeOffKind.removal => _isModerator(incoming.by),
        };
        if (!allowed) return false;
        final current = await store.get(incoming.kind, incoming.owner, incoming.id);
        if (current == null && !await _hasRoom(incoming)) return false;
        if (!TimeOffMerge.incomingWins(current, incoming)) return false;
        await store.put(incoming, publishedVersion: incoming.version);
        return true;
      });
}

import 'calendar_event.dart';
import 'server.dart';
import 'task_models.dart' show hasBadTitleText, isBlankTitleText;

/// Schalter von Ferien und Urlaub (#604, E-121). Mit `false` baut die Factory weder Dienst noch Sync: kein Einstieg, kein
/// Zugriff auf Ablage oder Gateway. Wird erst mit dem Freigabe-PR eingeschaltet.
class TimeOffFlags {
  const TimeOffFlags._();
  static const bool enabled = false;
}

/// Ferien der Familie, Urlaub eines Mitglieds, Entfernen eines Urlaubs durch einen Moderator.
enum TimeOffKind { holiday, leave, removal }

/// Ein Zeitraum ohne Termin-Charakter (#604, E-121). Schlüssel ist `(kind, owner, id)`: Jede Art und jedes Mitglied hat einen
/// eigenen Schlüsselraum, niemand trifft mit seiner `id` den Eintrag eines anderen.
class TimeOff {
  TimeOff({
    required this.kind,
    required this.id,
    required this.from,
    required this.to,
    required this.by,
    required this.updatedAt,
    this.owner = '',
    this.name = '',
    this.version = 1,
    this.deleted = false,
  });

  /// Entfernen des Urlaubs `(owner, id)` durch den Moderator [by].
  factory TimeOff.removal({required String owner, required String id, required String by, required DateTime updatedAt}) => TimeOff(
        kind: TimeOffKind.removal,
        owner: owner,
        id: id,
        from: CalendarEvent.minDate,
        to: CalendarEvent.minDate,
        by: by,
        updatedAt: updatedAt,
      );

  static const int maxName = 60;
  static const int maxVersion = 1000000;

  /// Höchstdauer in Tagen, Anfang und Ende eingeschlossen.
  static const int maxDays = CalendarEvent.maxDurationDays;

  /// Schreibgrenzen: laufende und künftige Einträge (Ende nicht vor heute).
  static const int maxActiveHolidays = 100;
  static const int maxActiveLeaves = 50;

  /// Alle Datensätze eines Schlüsselraums, auch gelöschte. Ein Platz wird nie wieder frei.
  static const int maxHolidays = 500;
  static const int maxLeavesPerOwner = 300;
  static const int maxRemovalsPerOwner = 300;
  static const int maxRemovals = 3000;

  final TimeOffKind kind;

  /// Urlaub: das Mitglied; Entfernen: das Mitglied des entfernten Urlaubs; Ferien: leer.
  final String owner;

  /// UUID; beim Entfernen die des entfernten Urlaubs.
  final String id;

  /// Ferien: Pflicht; Urlaub: optional; Entfernen und Löschmarke: leer.
  final String name;

  /// Erster und letzter Tag (inklusiv, E-20) als UTC-Mitternacht.
  final DateTime from;
  final DateTime to;
  final int version;
  final bool deleted;

  /// Letzter Bearbeiter (Matrix-ID); beim Empfang muss er dem authentischen Absender entsprechen.
  final String by;
  final DateTime updatedAt;

  /// Laufend oder künftig: nicht gelöscht und Ende nicht vor [today].
  bool activeOn(DateTime today) => !deleted && !to.isBefore(today);

  static bool _isDay(DateTime d) =>
      d.isUtc && d == DateTime.utc(d.year, d.month, d.day) && !d.isBefore(CalendarEvent.minDate) && !d.isAfter(CalendarEvent.maxDate);

  List<String> validate() {
    final p = <String>[];
    if (!CalendarEvent.isValidId(id)) p.add('id');
    if (!MatrixIds.isUserId(by)) p.add('by');
    if (kind == TimeOffKind.holiday ? owner.isNotEmpty : !MatrixIds.isUserId(owner)) p.add('owner');
    if (version < 1 || version > maxVersion) p.add('version');
    if (!updatedAt.isUtc || updatedAt.isBefore(CalendarEvent.minDate) || updatedAt.isAfter(CalendarEvent.maxDate)) p.add('time');
    if (name.runes.length > maxName || hasBadTitleText(name)) p.add('name');
    if (kind == TimeOffKind.removal && (version != 1 || deleted)) p.add('removal');
    if (deleted || kind == TimeOffKind.removal) {
      if (name.isNotEmpty || from != CalendarEvent.minDate || to != CalendarEvent.minDate) p.add('empty');
      return p;
    }
    if (kind == TimeOffKind.holiday && isBlankTitleText(name)) p.add('name');
    if (!_isDay(from) || !_isDay(to)) {
      p.add('range');
    } else if (to.isBefore(from)) {
      p.add('order');
    } else if (to.difference(from).inDays + 1 > maxDays) {
      p.add('duration');
    }
    return p;
  }

  /// Nächste Fassung desselben Schlüssels.
  TimeOff edited({required String name, required DateTime from, required DateTime to, required String by, required DateTime updatedAt}) => TimeOff(
        kind: kind,
        owner: owner,
        id: id,
        name: name,
        from: from,
        to: to,
        version: version + 1,
        by: by,
        updatedAt: updatedAt,
      );

  /// Löschmarke dieses Schlüssels ohne Name und Zeitraum. Bei der Höchstversion bleibt die Version gleich; sie gewinnt trotzdem
  /// ([TimeOffMerge]), ein Eintrag ist also nie unlöschbar.
  TimeOff tombstone({required String by, required DateTime updatedAt}) => TimeOff(
        kind: kind,
        owner: owner,
        id: id,
        from: CalendarEvent.minDate,
        to: CalendarEvent.minDate,
        version: version < maxVersion ? version + 1 : version,
        deleted: true,
        by: by,
        updatedAt: updatedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is TimeOff &&
      other.kind == kind &&
      other.owner == owner &&
      other.id == id &&
      other.name == name &&
      other.from == from &&
      other.to == to &&
      other.version == version &&
      other.deleted == deleted &&
      other.by == by &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(kind, owner, id, name, from, to, version, deleted, by, updatedAt);

  @override
  String toString() => 'TimeOff(${kind.name}, $owner, $id, v$version${deleted ? ', gelöscht' : ''})';
}

/// Eine einzige Ordnung für alle Fassungen eines Schlüssels, unabhängig von der Reihenfolge des Eintreffens: Eine Löschmarke
/// schlägt jede lebende Fassung ohne Blick auf die Version (Löschen ist endgültig, wie E-113); sonst höhere Version, dann Zeit,
/// dann Absender-ID, dann Inhalt.
class TimeOffMerge {
  const TimeOffMerge._();

  static bool incomingWins(TimeOff? current, TimeOff incoming) {
    if (current == null) return true;
    if (incoming.deleted != current.deleted) return incoming.deleted;
    if (incoming.version != current.version) return incoming.version > current.version;
    final byTime = incoming.updatedAt.compareTo(current.updatedAt);
    if (byTime != 0) return byTime > 0;
    final byAuthor = incoming.by.compareTo(current.by);
    if (byAuthor != 0) return byAuthor > 0;
    return _tie(incoming).compareTo(_tie(current)) > 0;
  }

  static String _tie(TimeOff t) => '${t.from.toIso8601String()}|${t.to.toIso8601String()}|${t.name}';
}

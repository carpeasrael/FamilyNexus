import 'time_off.dart';

/// Ein Kalendertag, der in einem Eintrag liegt.
class TimeOffHit {
  const TimeOffHit(this.day, this.entry);

  /// UTC-Mitternacht des Tages.
  final DateTime day;
  final TimeOff entry;
}

/// Reine Rechnung für Ferien und Urlaub (#604, E-121), zeitzonenfrei.
class TimeOffCalc {
  const TimeOffCalc._();

  /// Tage in [from, to] (beide einschließlich) mit ihren Treffern. Je Tag zuerst Ferien, dann Urlaub, jeweils nach Beginn,
  /// `id` und Besitzer. Urlaub nur von Personen, für die [showsLeaveOf] gilt, und nur, wenn kein Entfernen vorliegt.
  static Map<DateTime, List<TimeOffHit>> between(
    Iterable<TimeOff> entries,
    DateTime from,
    DateTime to, {
    required bool Function(String owner) showsLeaveOf,
  }) {
    final removed = removedLeaves(entries);
    final visible = <TimeOff>[
      for (final t in entries)
        if (!t.deleted && !t.to.isBefore(from) && !t.from.isAfter(to))
          if (switch (t.kind) {
            TimeOffKind.holiday => true,
            TimeOffKind.leave => !removed.contains((t.owner, t.id)) && showsLeaveOf(t.owner),
            TimeOffKind.removal => false,
          })
            t,
    ]..sort(compare);
    final out = <DateTime, List<TimeOffHit>>{};
    for (final t in visible) {
      final last = t.to.isBefore(to) ? t.to : to;
      var day = t.from.isAfter(from) ? t.from : from;
      while (!day.isAfter(last)) {
        out.putIfAbsent(day, () => <TimeOffHit>[]).add(TimeOffHit(day, t));
        day = DateTime.utc(day.year, day.month, day.day + 1);
      }
    }
    return out;
  }

  /// `(owner, id)` aller Urlaube, zu denen ein Entfernen gespeichert ist.
  static Set<(String, String)> removedLeaves(Iterable<TimeOff> entries) =>
      <(String, String)>{for (final t in entries) if (t.kind == TimeOffKind.removal) (t.owner, t.id)};

  /// Lebende Ferien und alle nicht entfernten Urlaube, auch vergangene und die Ausgetretener, sortiert wie [compare] (Pflege).
  static List<TimeOff> managed(Iterable<TimeOff> entries) {
    final removed = removedLeaves(entries);
    return <TimeOff>[
      for (final t in entries)
        if (!t.deleted && t.kind != TimeOffKind.removal && !(t.kind == TimeOffKind.leave && removed.contains((t.owner, t.id)))) t,
    ]..sort(compare);
  }

  static int compare(TimeOff a, TimeOff b) {
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    final byStart = a.from.compareTo(b.from);
    if (byStart != 0) return byStart;
    final byId = a.id.compareTo(b.id);
    return byId != 0 ? byId : a.owner.compareTo(b.owner);
  }
}

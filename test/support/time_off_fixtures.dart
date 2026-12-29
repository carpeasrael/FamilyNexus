import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/time_off.dart';

/// Bausteine für die Tests von Ferien und Urlaub (#604, E-121).
const String timeOffAnna = '@anna:fake.test';
const String timeOffBen = '@ben:fake.test';
const String timeOffCara = '@cara:fake.test';

/// UUID mit laufender Nummer [n].
String timeOffId(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

final DateTime timeOffAt = DateTime.utc(2026, 7, 1, 12);

TimeOff holiday({
  String? id,
  String name = 'Sommerferien',
  DateTime? from,
  DateTime? to,
  int version = 1,
  String by = timeOffAnna,
  DateTime? at,
}) =>
    TimeOff(
      kind: TimeOffKind.holiday,
      id: id ?? timeOffId(1),
      name: name,
      from: from ?? DateTime.utc(2026, 7, 6),
      to: to ?? DateTime.utc(2026, 8, 14),
      version: version,
      by: by,
      updatedAt: at ?? timeOffAt,
    );

TimeOff leave({
  String owner = timeOffBen,
  String? id,
  String name = '',
  DateTime? from,
  DateTime? to,
  int version = 1,
  String? by,
  DateTime? at,
}) =>
    TimeOff(
      kind: TimeOffKind.leave,
      owner: owner,
      id: id ?? timeOffId(1),
      name: name,
      from: from ?? DateTime.utc(2026, 7, 10),
      to: to ?? DateTime.utc(2026, 7, 20),
      version: version,
      by: by ?? owner,
      updatedAt: at ?? timeOffAt,
    );

TimeOff removal({String owner = timeOffBen, String? id, String by = timeOffAnna, DateTime? at}) =>
    TimeOff.removal(owner: owner, id: id ?? timeOffId(1), by: by, updatedAt: at ?? timeOffAt);

/// Löschmarke zu [t] mit frei wählbarer [version].
TimeOff tombstoneOf(TimeOff t, {int? version, String? by, DateTime? at}) => TimeOff(
      kind: t.kind,
      owner: t.owner,
      id: t.id,
      from: CalendarEvent.minDate,
      to: CalendarEvent.minDate,
      version: version ?? t.version + 1,
      deleted: true,
      by: by ?? t.by,
      updatedAt: at ?? t.updatedAt,
    );

/// Alle Reihenfolgen von [items].
Iterable<List<T>> permutations<T>(List<T> items) sync* {
  if (items.length < 2) {
    yield items;
    return;
  }
  for (var i = 0; i < items.length; i++) {
    final rest = <T>[...items]..removeAt(i);
    for (final p in permutations(rest)) {
      yield <T>[items[i], ...p];
    }
  }
}

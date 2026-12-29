import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/time_off_fixtures.dart';

/// #604, E-121: Datenmodell und Ordnung der Fassungen.
void main() {
  group('validate', () {
    test('gültig: Ferien, Urlaub mit und ohne Namen, Entfernen, Löschmarke', () {
      for (final t in <TimeOff>[holiday(), leave(), leave(name: 'Ostsee'), removal(), tombstoneOf(holiday()), tombstoneOf(leave())]) {
        expect(t.validate(), isEmpty, reason: '$t');
      }
    });

    test('Zeitraum: ein Tag gültig, Ende vor Anfang nicht, 366 Tage gültig, 367 nicht', () {
      final start = DateTime.utc(2026, 1, 1);
      expect(holiday(from: start, to: start).validate(), isEmpty);
      expect(holiday(from: DateTime.utc(2026, 1, 2), to: start).validate(), contains('order'));
      expect(holiday(from: start, to: DateTime.utc(2026, 1, 366)).validate(), isEmpty);
      expect(holiday(from: start, to: DateTime.utc(2026, 1, 367)).validate(), contains('duration'));
    });

    test('Grenzen 2000 und 2100, nur UTC-Mitternacht', () {
      expect(leave(from: CalendarEvent.minDate, to: CalendarEvent.minDate).validate(), isEmpty);
      expect(leave(from: CalendarEvent.maxDate, to: CalendarEvent.maxDate).validate(), isEmpty);
      expect(leave(from: DateTime.utc(1999, 12, 31), to: DateTime.utc(2000, 1, 2)).validate(), contains('range'));
      expect(leave(from: CalendarEvent.maxDate, to: DateTime.utc(2100, 1, 2)).validate(), contains('range'));
      expect(leave(from: DateTime.utc(2026, 7, 10, 1), to: DateTime.utc(2026, 7, 20)).validate(), contains('range'));
      expect(leave(from: DateTime(2026, 7, 10), to: DateTime.utc(2026, 7, 20)).validate(), contains('range'));
    });

    test('Name: bei Ferien Pflicht, höchstens 60 Codepunkte, keine Steuerzeichen', () {
      expect(holiday(name: '').validate(), contains('name'));
      expect(holiday(name: '\u200d').validate(), contains('name'));
      expect(holiday(name: '🏖' * 60).validate(), isEmpty);
      expect(holiday(name: '🏖' * 61).validate(), contains('name'));
      expect(leave(name: 'x' * 61).validate(), contains('name'));
      expect(leave(name: 'a\u0007b').validate(), contains('name'));
    });

    test('Besitzer: Ferien ohne, Urlaub und Entfernen mit Benutzer-ID', () {
      TimeOff of(TimeOffKind kind, String owner) => kind == TimeOffKind.removal
          ? removal(owner: owner)
          : TimeOff(
              kind: kind,
              owner: owner,
              id: timeOffId(1),
              name: 'x',
              from: DateTime.utc(2026),
              to: DateTime.utc(2026),
              by: timeOffAnna,
              updatedAt: timeOffAt,
            );
      expect(of(TimeOffKind.holiday, timeOffAnna).validate(), contains('owner'));
      expect(of(TimeOffKind.leave, '').validate(), contains('owner'));
      expect(of(TimeOffKind.removal, '').validate(), contains('owner'));
      expect(of(TimeOffKind.leave, 'anna').validate(), contains('owner'));
    });

    test('Version 1 bis 1 000 000, id ist eine UUID, Bearbeiter eine Benutzer-ID', () {
      expect(holiday(version: 0).validate(), contains('version'));
      expect(holiday(version: TimeOff.maxVersion).validate(), isEmpty);
      expect(holiday(version: TimeOff.maxVersion + 1).validate(), contains('version'));
      expect(holiday(id: 'x').validate(), contains('id'));
      expect(holiday(by: 'anna').validate(), contains('by'));
    });

    test('Entfernen: nur Version 1, nicht gelöscht, ohne Namen und Zeitraum', () {
      TimeOff bad({int version = 1, bool deleted = false, String name = '', DateTime? to}) => TimeOff(
            kind: TimeOffKind.removal,
            owner: timeOffBen,
            id: timeOffId(1),
            name: name,
            from: CalendarEvent.minDate,
            to: to ?? CalendarEvent.minDate,
            version: version,
            deleted: deleted,
            by: timeOffAnna,
            updatedAt: timeOffAt,
          );
      expect(bad().validate(), isEmpty);
      for (final t in <TimeOff>[bad(version: 2), bad(deleted: true), bad(name: 'x'), bad(to: DateTime.utc(2026))]) {
        expect(t.validate(), isNotEmpty, reason: '$t ${t.name} ${t.to}');
      }
    });

    test('eine Löschmarke trägt weder Namen noch Zeitraum', () {
      final t = holiday().tombstone(by: timeOffAnna, updatedAt: timeOffAt);
      expect((t.name, t.from, t.to, t.deleted, t.version), ('', CalendarEvent.minDate, CalendarEvent.minDate, true, 2));
      final withName = TimeOff(
        kind: TimeOffKind.leave,
        owner: timeOffBen,
        id: timeOffId(1),
        name: 'Ostsee',
        from: CalendarEvent.minDate,
        to: CalendarEvent.minDate,
        deleted: true,
        by: timeOffBen,
        updatedAt: timeOffAt,
      );
      expect(withName.validate(), contains('empty'));
    });

    test('bei der Höchstversion bleibt die Version der Löschmarke gleich, sie ist gültig und gewinnt', () {
      final last = leave(version: TimeOff.maxVersion);
      final t = last.tombstone(by: timeOffBen, updatedAt: timeOffAt);
      expect(t.version, TimeOff.maxVersion);
      expect(t.validate(), isEmpty);
      expect(TimeOffMerge.incomingWins(last, t), isTrue);
    });
  });

  test('laufend oder künftig: Ende nicht vor heute, nicht gelöscht', () {
    final t = leave(from: DateTime.utc(2026, 7, 10), to: DateTime.utc(2026, 7, 20));
    expect(t.activeOn(DateTime.utc(2026, 7, 1)), isTrue);
    expect(t.activeOn(DateTime.utc(2026, 7, 20)), isTrue);
    expect(t.activeOn(DateTime.utc(2026, 7, 21)), isFalse);
    expect(tombstoneOf(t).activeOn(DateTime.utc(1999)), isFalse);
  });

  group('Ordnung', () {
    TimeOff merged(List<TimeOff> order) {
      TimeOff? current;
      for (final t in order) {
        if (TimeOffMerge.incomingWins(current, t)) current = t;
      }
      return current!;
    }

    test('eine Löschmarke schlägt jede lebende Fassung, gleich welcher Version und Reihenfolge', () {
      for (final (live, dead) in <(int, int)>[(1, 2), (5, 2), (1, 1500), (TimeOff.maxVersion, 1)]) {
        final a = leave(version: live);
        final b = tombstoneOf(a, version: dead);
        expect(merged(<TimeOff>[a, b]), b, reason: '$live/$dead');
        expect(merged(<TimeOff>[b, a]), b, reason: '$dead/$live');
      }
    });

    test('sonst Version, dann Zeit, dann Absender, dann Inhalt', () {
      final base = holiday();
      expect(TimeOffMerge.incomingWins(base, holiday(version: 2, at: DateTime.utc(2020))), isTrue);
      expect(TimeOffMerge.incomingWins(holiday(version: 2), holiday(at: DateTime.utc(2027))), isFalse);
      expect(TimeOffMerge.incomingWins(base, holiday(at: DateTime.utc(2026, 7, 2))), isTrue);
      expect(TimeOffMerge.incomingWins(base, holiday(by: timeOffBen)), isTrue);
      expect(TimeOffMerge.incomingWins(holiday(by: timeOffBen), base), isFalse);
      expect(TimeOffMerge.incomingWins(base, holiday(name: 'Winterferien')), isTrue);
      expect(TimeOffMerge.incomingWins(holiday(name: 'Winterferien'), base), isFalse);
      expect(TimeOffMerge.incomingWins(base, holiday(to: DateTime.utc(2026, 8, 15))), isTrue);
      expect(TimeOffMerge.incomingWins(base, base), isFalse, reason: 'dieselbe Fassung ändert nichts');
    });

    test('vier Fassungen: jede Reihenfolge endet gleich, mit und ohne Löschmarke', () {
      final live = <TimeOff>[holiday(), holiday(version: 2), holiday(version: 2, by: timeOffBen), holiday(version: 2, by: timeOffBen, name: 'Z')];
      for (final set in <List<TimeOff>>[live, <TimeOff>[...live.take(3), tombstoneOf(holiday(), version: 1)]]) {
        final ends = <TimeOff>{for (final p in permutations(set)) merged(p)};
        expect(ends, hasLength(1));
        expect(permutations(set), hasLength(24));
      }
    });

    test('Entfernen durch zwei Moderatoren: in beiden Reihenfolgen dieselbe Zeile', () {
      final a = removal();
      final b = removal(by: timeOffCara);
      expect(merged(<TimeOff>[a, b]), merged(<TimeOff>[b, a]));
      final later = removal(at: DateTime.utc(2026, 7, 2));
      expect(merged(<TimeOff>[later, b]), later);
      expect(merged(<TimeOff>[b, later]), later);
    });
  });
}

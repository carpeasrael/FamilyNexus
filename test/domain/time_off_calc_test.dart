import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_calc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/time_off_fixtures.dart';

/// #604, E-121: reine Rechnung, welcher Tag in welchem Eintrag liegt.
void main() {
  Map<DateTime, List<TimeOff>> hits(List<TimeOff> entries, DateTime from, DateTime to, {bool Function(String)? shows}) => <DateTime, List<TimeOff>>{
        for (final e in TimeOffCalc.between(entries, from, to, showsLeaveOf: shows ?? (_) => true).entries)
          e.key: <TimeOff>[for (final h in e.value) h.entry],
      };

  test('erster und letzter Tag zählen, der Tag davor und danach nicht', () {
    final t = leave(from: DateTime.utc(2026, 7, 10), to: DateTime.utc(2026, 7, 12));
    expect(hits(<TimeOff>[t], DateTime.utc(2026, 7, 1), DateTime.utc(2026, 7, 31)).keys, <DateTime>[
      DateTime.utc(2026, 7, 10),
      DateTime.utc(2026, 7, 11),
      DateTime.utc(2026, 7, 12),
    ]);
  });

  test('das Fenster begrenzt beide Seiten, Rand eingeschlossen', () {
    final t = holiday(from: DateTime.utc(2026, 7, 6), to: DateTime.utc(2026, 8, 14));
    expect(hits(<TimeOff>[t], DateTime.utc(2026, 7, 20), DateTime.utc(2026, 7, 26)), hasLength(7));
    expect(hits(<TimeOff>[t], DateTime.utc(2026, 8, 14), DateTime.utc(2026, 8, 20)).keys, <DateTime>[DateTime.utc(2026, 8, 14)]);
    expect(hits(<TimeOff>[t], DateTime.utc(2026, 8, 15), DateTime.utc(2026, 8, 20)), isEmpty);
    expect(hits(<TimeOff>[t], DateTime.utc(2026, 7, 1), DateTime.utc(2026, 7, 5)), isEmpty);
  });

  test('Jahreswechsel, 29. Februar, Zeitumstellung: jeder Tag genau einmal', () {
    expect(hits(<TimeOff>[holiday(from: DateTime.utc(2026, 12, 30), to: DateTime.utc(2027, 1, 2))], DateTime.utc(2026), DateTime.utc(2028)), hasLength(4));
    final leap = hits(<TimeOff>[leave(from: DateTime.utc(2028, 2, 28), to: DateTime.utc(2028, 3, 1))], DateTime.utc(2028), DateTime.utc(2029));
    expect(leap.keys, contains(DateTime.utc(2028, 2, 29)));
    expect(leap, hasLength(3));
    final dst = hits(<TimeOff>[leave(from: DateTime.utc(2026, 3, 28), to: DateTime.utc(2026, 3, 30))], DateTime.utc(2026), DateTime.utc(2027));
    expect(dst.keys.every((d) => d.isUtc && d.hour == 0), isTrue);
    expect(dst, hasLength(3));
  });

  test('eintägig; Ferien stehen vor Urlaub, darin nach Beginn und id', () {
    final day = DateTime.utc(2026, 7, 10);
    final h2 = holiday(id: timeOffId(2), from: day, to: day);
    final h1 = holiday(id: timeOffId(9), from: DateTime.utc(2026, 7, 6), to: day);
    final a = leave(id: timeOffId(3), from: day, to: day);
    final b = leave(owner: timeOffCara, id: timeOffId(2), from: day, to: day);
    expect(hits(<TimeOff>[a, h2, b, h1], day, day)[day], <TimeOff>[h1, h2, b, a]);
  });

  test('gleiche id und gleicher Beginn bei zwei Personen: feste Reihenfolge nach Besitzer', () {
    final day = DateTime.utc(2026, 7, 10);
    final a = leave(from: day, to: day);
    final b = leave(owner: timeOffCara, from: day, to: day);
    expect(hits(<TimeOff>[b, a], day, day)[day], <TimeOff>[a, b]);
    expect(hits(<TimeOff>[a, b], day, day)[day], <TimeOff>[a, b]);
  });

  test('Urlaub nur von angezeigten Personen, Ferien immer', () {
    final day = DateTime.utc(2026, 7, 10);
    final all = <TimeOff>[holiday(), leave(), leave(owner: timeOffCara)];
    expect(hits(all, day, day, shows: (o) => o == timeOffCara)[day], <TimeOff>[all[0], all[2]]);
    expect(hits(all, day, day, shows: (_) => false)[day], <TimeOff>[all[0]]);
  });

  test('entfernter Urlaub, Löschmarke und das Entfernen selbst erscheinen nie', () {
    final day = DateTime.utc(2026, 7, 10);
    expect(hits(<TimeOff>[leave(), removal()], day, day), isEmpty);
    expect(hits(<TimeOff>[tombstoneOf(leave())], DateTime.utc(2000), DateTime.utc(2000)), isEmpty);
    expect(hits(<TimeOff>[removal()], DateTime.utc(2000), DateTime.utc(2000)), isEmpty);
    // Derselbe Schlüsselteil `id` bei einer anderen Person oder bei Ferien ist nicht gemeint.
    final others = <TimeOff>[holiday(), leave(owner: timeOffCara)];
    expect(hits(<TimeOff>[...others, removal()], day, day)[day], others);
  });

  test('managed: lebende Ferien und nicht entfernte Urlaube nach Art und Beginn, auch vergangene', () {
    final early = holiday(id: timeOffId(2), from: DateTime.utc(2025, 1, 1), to: DateTime.utc(2025, 1, 2));
    final cara = leave(owner: timeOffCara);
    final entries = <TimeOff>[cara, holiday(), leave(), removal(), early, tombstoneOf(holiday(id: timeOffId(3)))];
    expect(TimeOffCalc.managed(entries), <TimeOff>[early, holiday(), cara], reason: 'Bens Urlaub ist entfernt, Caras gleiche id nicht');
  });
}

import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/time_off_fixtures.dart';

/// #604, E-121: Ereignisformat v1. Es bleibt im Raumverlauf, der Wortlaut ist deshalb festgehalten.
void main() {
  test('Hin und zurück für alle Arten und Löschmarken', () {
    for (final t in <TimeOff>[holiday(), leave(), leave(name: 'Ostsee', version: 7), removal(), tombstoneOf(holiday()), tombstoneOf(leave())]) {
      expect(TimeOffCodec.decode(TimeOffCodec.encode(t), sender: t.by), t);
    }
  });

  test('Typ und Felder des Formats v1', () {
    expect(TimeOffCodec.type, 'de.inneso.familynexus.timeoff');
    expect(TimeOffCodec.encode(leave(name: 'Ostsee')), <String, Object?>{
      'v': 1,
      'kind': 'leave',
      'id': timeOffId(1),
      'by': timeOffBen,
      'owner': timeOffBen,
      'version': 1,
      'deleted': false,
      'name': 'Ostsee',
      'from': '2026-07-10',
      'to': '2026-07-20',
      'ts': timeOffAt.millisecondsSinceEpoch,
    });
    expect(TimeOffCodec.encode(holiday()).containsKey('owner'), isFalse);
    expect(TimeOffCodec.encode(holiday())['kind'], 'holiday');
    expect(TimeOffCodec.encode(removal())['kind'], 'removal');
  });

  test('ungültige Einträge lassen sich nicht senden', () {
    expect(() => TimeOffCodec.encode(holiday(name: '')), throwsStateError);
  });

  TimeOff? decode(TimeOff base, Map<String, Object?> change, {Set<String> without = const <String>{}, String? sender}) {
    final c = <String, Object?>{...TimeOffCodec.encode(base), ...change}..removeWhere((k, _) => without.contains(k));
    return TimeOffCodec.decode(c, sender: sender ?? base.by);
  }

  test('je Feld: falscher Typ oder fehlender Schlüssel wird verworfen', () {
    const wrong = <String, Object?>{
      'v': '1',
      'kind': 1,
      'id': 5,
      'by': 5,
      'owner': 5,
      'version': '1',
      'deleted': 0,
      'name': null,
      'from': 20260710,
      'to': null,
      'ts': '1',
    };
    expect(decode(leave(), const <String, Object?>{}), isNotNull, reason: 'Kontrolle');
    for (final e in wrong.entries) {
      expect(decode(leave(), <String, Object?>{e.key: e.value}), isNull, reason: 'Typ ${e.key}');
      expect(decode(leave(), const <String, Object?>{}, without: <String>{e.key}), isNull, reason: 'fehlt ${e.key}');
    }
    expect(decode(leave(), const <String, Object?>{'version': 1.5}), isNull);
  });

  test('Absender: by muss dem Absender entsprechen', () {
    expect(decode(leave(), const <String, Object?>{}, sender: timeOffAnna), isNull);
    expect(decode(leave(), const <String, Object?>{'by': timeOffAnna}), isNull);
    expect(decode(leave(), const <String, Object?>{}, sender: 'ben'), isNull);
  });

  test('unbekanntes Format, unbekannte Art', () {
    expect(decode(leave(), const <String, Object?>{'v': 2}), isNull);
    expect(decode(leave(), const <String, Object?>{'kind': 'sick'}), isNull);
    expect(decode(leave(), const <String, Object?>{'kind': 'Leave'}), isNull);
  });

  test('Ferien dürfen keinen Besitzer nennen, auch keinen leeren', () {
    expect(decode(holiday(), const <String, Object?>{'owner': timeOffAnna}), isNull);
    expect(decode(holiday(), const <String, Object?>{'owner': ''}), isNull);
    expect(decode(holiday(), const <String, Object?>{'owner': null}), isNull);
  });

  test('fremder Besitzer ist Sache des Dienstes, nicht des Formats', () {
    expect(decode(leave(), const <String, Object?>{'owner': timeOffAnna})!.owner, timeOffAnna);
  });

  test('Entfernen: Version 2, gelöscht, mit Namen oder Zeitraum wird verworfen', () {
    for (final change in const <Map<String, Object?>>[
      <String, Object?>{'version': 2},
      <String, Object?>{'deleted': true},
      <String, Object?>{'name': 'x'},
      <String, Object?>{'to': '2026-07-20'},
    ]) {
      expect(decode(removal(), change), isNull, reason: '$change');
    }
  });

  test('Datum streng YYYY-MM-DD mit Kalenderprüfung', () {
    for (final day in <String>['2026-02-31', '2026-13-01', '2026-00-10', '2026-7-10', '20260710', '2026-07-10T00:00', ' 2026-07-1', '2026-07-10\n', '+026-07-10', '٢٠٢٦-٠٧-١٠']) {
      expect(decode(leave(), <String, Object?>{'from': day}), isNull, reason: day);
    }
    expect(decode(leave(), const <String, Object?>{'from': '2028-02-29', 'to': '2028-02-29'}), isNotNull);
    expect(decode(leave(), const <String, Object?>{'from': '2026-02-29', 'to': '2026-03-01'}), isNull);
  });

  test('Zeitstempel außerhalb 2000 bis 2100 wird verworfen (kein ewiger Sieger im Gleichstand)', () {
    expect(decode(leave(), <String, Object?>{'ts': DateTime.utc(2101).millisecondsSinceEpoch}), isNull);
    expect(decode(leave(), <String, Object?>{'ts': DateTime.utc(1999).millisecondsSinceEpoch}), isNull);
    expect(decode(leave(), const <String, Object?>{'ts': 9007199254740991}), isNull);
  });

  test('Grenzen gelten auch beim Empfang: 367 Tage, 61 Zeichen', () {
    expect(decode(leave(), const <String, Object?>{'from': '2026-01-01', 'to': '2027-01-01'}), isNotNull, reason: '366 Tage');
    expect(decode(leave(), const <String, Object?>{'from': '2026-01-01', 'to': '2027-01-02'}), isNull);
    expect(decode(leave(), <String, Object?>{'name': 'x' * 61}), isNull);
  });
}

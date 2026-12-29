import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #604, E-121: `bootstrap` lässt sich ohne Plugins nicht ausführen. Fehlt dort die Ablage, gibt es die Funktion trotz
/// Schalter nicht, und kein anderer Test merkt es: Die übrigen bauen den Kalender über `buildTestApp`.
void main() {
  test('bootstrap reicht Ablage und Rollen an buildCalendarController durch und sperrt die Funktion nicht', () {
    final source = File('lib/app/bootstrap.dart').readAsStringSync();
    final start = source.indexOf('return buildCalendarController(');
    expect(start, greaterThan(0));
    final call = source.substring(start, source.indexOf('contactsBuilder:', start));
    expect(call, contains('timeOffStore: SqlTimeOffStore(database.db),'));
    expect(call, contains('roleOf: (id) => Permissions.roleOf(gateway.family, id),'));
    expect(call, isNot(contains('timeOffEnabled')));
  });
}

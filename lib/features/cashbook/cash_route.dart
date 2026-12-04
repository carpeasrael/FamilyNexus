import 'package:material_ui/material_ui.dart';

/// Schließt nur die **eigene** Route eines Kassenbuch-Bildschirms (#646, wie #531 und #574).
///
/// Speichern, Löschen und Verlassen laufen über ein `await`. Ist der Bildschirm danach schon zu oder im Schließen
/// (Zurück währenddessen), träfe `Navigator.pop` die Route darunter. Liegt etwas über dem Bildschirm (ein Dialog),
/// träfe es diesen. [route] wird deshalb **vor** dem `await` erfasst (`ModalRoute.of(context)`):
///  - Route schon zu oder im Schließen: nichts.
///  - Route liegt oben: `pop` mit [result].
///  - etwas liegt darüber: nur die eigene Route wird entfernt (ohne Animation, ohne `PopScope`).
void closeOwnCashRoute(NavigatorState nav, Route<dynamic>? route, [Object? result]) {
  if (route == null || !route.isActive || !nav.mounted) return;
  if (route.isCurrent) {
    nav.pop(result);
  } else {
    nav.removeRoute(route);
  }
}

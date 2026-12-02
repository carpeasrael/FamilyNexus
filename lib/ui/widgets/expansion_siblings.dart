import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Hält die Vorlesestruktur einer Gruppe, die ein [ExpansionTile] enthält (#663).
///
/// `material_ui` gibt dem Ansage-Knoten des ExpansionTile unter Android einen eigenen Container
/// (`expansion_tile.dart`, `container: true`). Bis dahin war er ein zusammenführbarer Beitrag und erzwang zusammen
/// mit einem zweiten (Statuszeile, einfacher Text) eigene Knoten für beide. Ohne ihn wandert der verbliebene Beitrag in
/// den Elternknoten, und der Screenreader liest ihn vor allem anderen. Eigene Knoten für alle Kinder stellen die
/// bisherige Struktur wieder her. Nur unter Android: Auf den anderen Plattformen ändert `material_ui` nichts, und
/// derselbe Eingriff würde dort die Struktur verändern.
class ExpansionSiblings extends StatelessWidget {
  const ExpansionSiblings({super.key, this.active = true, required this.child});

  /// Ob das ExpansionTile gerade Teil von [child] ist. Ohne es bleibt die Zusammenführung wie bisher.
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(explicitChildNodes: active && defaultTargetPlatform == TargetPlatform.android, child: child);
}

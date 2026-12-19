/// Anzeigeregeln des Manifests und die eine Tiefendefinition für Operationen und Anzeige (#715 S1, E-74;
/// Lösung #715, 4.5; `docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitt 5.6.5).
///
/// Anzeigeregeln sind keine Dekodierfehler: Ein strukturell gültiges Manifest wird immer gelesen, einzelne Einträge
/// gelten höchstens als „nicht nutzbar“.
library;

import 'storage_area.dart';
import 'storage_format_v1.dart';
import 'storage_item.dart';
import 'storage_names.dart';

/// Grund, aus dem ein lebender Eintrag „nicht nutzbar“ ist.
enum StorageItemIssue {
  /// Der Name ist kein Fixpunkt von `StorageNames.normalizeV1`.
  name,

  /// Lebende Datei, deren `mime` nicht zur Endung passt oder nicht in `StorageTypesV1` steht.
  type,

  /// Privater Bereich: `owner` ist nicht die Person des Bereichs (oder diese ist unbekannt).
  owner,
}

/// Zustand eines Eintrags während eines Laufs von [StorageTree.allDepths].
enum _Visit { onPath, done }

/// Tiefe der Einträge eines Manifests, eine Definition für Operationen und Anzeige.
///
/// Definition: Ein Eintrag an der Wurzel (`parent` = `''`) hat Tiefe 1; sonst ist die Tiefe 1 + die Zahl der
/// lebenden Ordner-Vorfahren bis zur Wurzel, ohne Obergrenze. Gültig ist ein Elternteil nur, wenn es vorhanden,
/// lebend und ein Ordner ist. Fehlt ein Vorfahr, ist er gelöscht oder eine Datei, oder führt die Kette in einen
/// Zyklus, hat der Eintrag „keine Tiefe“ (`null`), gleich wie lang die Kette und wie groß der Zyklus ist. Einen
/// dritten Wert (etwa „zu tief“) gibt es nicht; die Grenze 16 für neue Einträge und die Anzeige wenden die
/// Aufrufer an. Löschmarken haben eine Tiefe nach derselben Definition.
///
/// Zwei Berechnungen, beide über dieselbe Schrittfunktion zum Elternteil und darum mit gleichem Ergebnis je Eintrag:
/// - [depthOf] einzeln (für `create`): ein Weg nach oben mit Zykluserkennung über die in diesem Aufruf besuchten
///   `id`; O(Tiefe), höchstens n Nachschläge;
/// - [allDepths] je Manifest (für `ManifestView`): jeder Eintrag höchstens einmal, mit Zwischenergebnissen und
///   Zykluserkennung; O(n).
///
/// Beide arbeiten iterativ, ohne Rekursion, und enden darum auch bei 10 000 Ordnern ohne Stapelüberlauf (VM, Chrome,
/// Wasm). Die Map wird nicht kopiert, jeder Aufruf liest ihren aktuellen Stand; nichts wird über Aufrufe hinweg
/// zwischengespeichert.
final class StorageTree {
  /// Baum über [byId]; Schlüssel ist die `id` des Eintrags. Liest die Map ohne Kopie.
  StorageTree(Map<String, StorageItem> byId) : _byId = byId;

  /// Baum über [entries]; baut die Map einmal, O(n). Bei doppelter `id` gilt der letzte Eintrag.
  factory StorageTree.of(Iterable<StorageItem> entries) =>
      StorageTree(<String, StorageItem>{for (final entry in entries) entry.id: entry});

  final Map<String, StorageItem> _byId;

  /// Tiefe des Eintrags [id] nach der Definition von [StorageTree]: 1 an der Wurzel, sonst 1 + Zahl der lebenden
  /// Ordner-Vorfahren, ohne Obergrenze. `null` („keine Tiefe“), wenn ein Vorfahr fehlt, gelöscht oder eine Datei
  /// ist, bei einem Zyklus und bei einer unbekannten [id].
  ///
  /// Zykluserkennung: Der Weg nach oben wird einmal ungekürzt gegangen, die besuchten `id` dieses Aufrufs werden
  /// gemerkt; ein zweiter Besuch ist ein Zyklus (oder eine Kette in einen Zyklus) und ergibt `null`, gleich wie groß
  /// der Zyklus ist. Aufwand O(Tiefe), höchstens n Nachschläge über die Map; gleiches Ergebnis wie [allDepths].
  int? depthOf(String id) {
    final start = _byId[id];
    if (start == null) return null;
    final visited = <String>{id};
    var current = start;
    var depth = 1;
    while (current.parent.isNotEmpty) {
      final parent = _validParent(current);
      if (parent == null || !visited.add(current.parent)) return null;
      current = parent;
      depth++;
    }
    return depth;
  }

  /// Tiefe jedes Eintrags nach der Definition oben, auch der Löschmarken, in einer neuen Map, die dem Aufrufer gehört.
  ///
  /// Je Eintrag ohne Ergebnis ein Lauf nach oben, der die besuchten Einträge auf einen Stapel legt, bis die Wurzel,
  /// ein Vorfahr mit Ergebnis, ein ungültiges Elternteil oder ein Vorfahr auf dem eigenen Weg (Zyklus) erreicht ist;
  /// danach erhalten alle Einträge des Stapels ihre Tiefe bzw. `null`. Jeder Eintrag kommt höchstens einmal auf einen
  /// Stapel: Aufwand O(n).
  Map<String, int?> allDepths() {
    final depths = <String, int?>{};
    final state = <String, _Visit>{};
    final stack = <StorageItem>[];
    for (final entry in _byId.values) {
      if (state.containsKey(entry.id)) continue;
      final base = _climb(entry, stack, state, depths);
      _settle(stack, base, state, depths);
    }
    return depths;
  }

  /// Schrittfunktion der Definition: das Elternteil von [item], wenn es vorhanden, lebend und ein Ordner ist.
  StorageItem? _validParent(StorageItem item) {
    final parent = _byId[item.parent];
    return parent != null && parent.isLive && parent.isDir ? parent : null;
  }

  /// Lauf nach oben ab [start]; legt die Einträge auf [stack] und liefert die Tiefe über dem obersten Eintrag:
  /// 0 an der Wurzel, d bei einem fertigen Vorfahren mit Tiefe d, `null` bei „keine Tiefe“.
  int? _climb(StorageItem start, List<StorageItem> stack, Map<String, _Visit> state, Map<String, int?> depths) {
    var current = start;
    while (true) {
      stack.add(current);
      state[current.id] = _Visit.onPath;
      if (current.parent.isEmpty) return 0;
      final parent = _validParent(current);
      if (parent == null) return null;
      switch (state[current.parent]) {
        case _Visit.done:
          return depths[current.parent];
        case _Visit.onPath:
          return null;
        case null:
          current = parent;
      }
    }
  }

  /// Vergibt rückwärts `base + 1`, `base + 2`, … bzw. `null` an die Einträge von [stack] und leert ihn.
  void _settle(List<StorageItem> stack, int? base, Map<String, _Visit> state, Map<String, int?> depths) {
    var depth = base;
    for (var i = stack.length - 1; i >= 0; i--) {
      final id = stack[i].id;
      depth = depth == null ? null : depth + 1;
      depths[id] = depth;
      state[id] = _Visit.done;
    }
    stack.clear();
  }
}

/// Anzeige eines Manifests: Baum der lebenden Einträge und „nicht nutzbar“ je Eintrag (Lösung #715, 4.5).
///
/// Regeln:
/// - Nur lebende Einträge erscheinen; Löschmarken stehen weder im Baum noch an der Wurzel und haben keine
///   Nutzbarkeitsprüfung. Als Elternteil zählt eine Löschmarke als gelöscht.
/// - Ein lebender Eintrag an der Wurzel, ohne Tiefe oder mit Tiefe über `StorageFormatV1.maxDepth` ([StorageTree])
///   steht an der Wurzel, sonst unter seinem Elternordner.
/// - Nutzbarkeit nach [issuesFor] mit den eingefrorenen Regeln v1 (nicht `WriteRules`).
///
/// Vorbedingungen: Die `id` des Manifests sind eindeutig (wie aus `ManifestCodec.decode`). Bei doppelter `id` gilt
/// für die Tiefe der letzte Eintrag dieser `id` ([StorageTree.of]); Wurzel und Kinder ordnen trotzdem jeden lebenden
/// Eintrag einzeln zu. Bei `PrivateArea(p)` ist [areaOwner] die Matrix-ID der Person p aus dem bestätigten
/// Mitgliedszustand, nie standardmäßig die eigene ID; die Domäne kann die Zuordnung nicht prüfen.
///
/// Aufwand: Konstruktor O(n) (Tiefen je Manifest über [StorageTree.of], Kinder über eine Map); [rootItems],
/// [childrenOf] und [depthOf] O(1).
final class ManifestView {
  /// Anzeige von [manifest]; [areaOwner] ist die Person des privaten Bereichs (siehe Vorbedingungen).
  ManifestView(StorageManifest manifest, {String? areaOwner})
      : this._(manifest, areaOwner, StorageTree.of(manifest.entries).allDepths());

  ManifestView._(this.manifest, this.areaOwner, Map<String, int?> depths)
      : _depths = depths,
        _layout = _Layout.of(manifest.entries, depths);

  /// Ausgewertetes Manifest.
  final StorageManifest manifest;

  /// Matrix-ID der Person des privaten Bereichs; im gemeinsamen Bereich ohne Bedeutung.
  final String? areaOwner;

  /// Tiefen je `id`, einmal im Konstruktor berechnet, nie herausgegeben.
  final Map<String, int?> _depths;

  final _Layout _layout;

  /// Die acht möglichen Ergebnisse von [issuesFor], unveränderlich; Index: Name 1, Typ 2, Besitz 4.
  static const List<Set<StorageItemIssue>> _issueSets = <Set<StorageItemIssue>>[
    <StorageItemIssue>{},
    <StorageItemIssue>{StorageItemIssue.name},
    <StorageItemIssue>{StorageItemIssue.type},
    <StorageItemIssue>{StorageItemIssue.name, StorageItemIssue.type},
    <StorageItemIssue>{StorageItemIssue.owner},
    <StorageItemIssue>{StorageItemIssue.name, StorageItemIssue.owner},
    <StorageItemIssue>{StorageItemIssue.type, StorageItemIssue.owner},
    <StorageItemIssue>{StorageItemIssue.name, StorageItemIssue.type, StorageItemIssue.owner},
  ];

  /// Lebende Einträge an der Wurzel in Manifest-Reihenfolge (bei doppelter `id` siehe Vorbedingungen);
  /// unveränderlich, bei jedem Aufruf dieselbe Liste.
  List<StorageItem> get rootItems => _layout.root;

  /// Lebende Kinder des Ordners [id] in Manifest-Reihenfolge (bei doppelter `id` siehe Vorbedingungen);
  /// unveränderlich, ohne Kinder eine leere Liste.
  List<StorageItem> childrenOf(String id) => _layout.children[id] ?? const <StorageItem>[];

  /// Tiefe des Eintrags [id] ([StorageTree]); `null` für „keine Tiefe“ oder eine unbekannte [id]. O(1).
  int? depthOf(String id) => _depths[id];

  /// Gründe, aus denen [item] in diesem Manifest „nicht nutzbar“ ist ([issuesFor] mit Bereich und [areaOwner]).
  Set<StorageItemIssue> issuesOf(StorageItem item) => issuesFor(item, area: manifest.area, areaOwner: areaOwner);

  /// `true`, wenn [issuesOf] leer ist.
  bool isUsable(StorageItem item) => issuesOf(item).isEmpty;

  /// Gründe, aus denen [item] im Bereich [area] „nicht nutzbar“ ist; eine von acht unveränderlichen Mengen.
  ///
  /// - [StorageItemIssue.name]: Der Name ist kein Fixpunkt von `StorageNames.normalizeV1`.
  /// - [StorageItemIssue.type]: nur lebende Dateien; `StorageTypesV1.mimeForName(name)` ist nicht `mime`. Ordner
  ///   haben keine Typprüfung.
  /// - [StorageItemIssue.owner]: nur `PrivateArea`; [areaOwner] fehlt oder ist nicht `owner` (deny by default).
  ///
  /// Eine Löschmarke liefert die leere Menge. Vorbedingung zu [areaOwner] wie bei [ManifestView]. Aufwand
  /// O(Länge des Namens).
  static Set<StorageItemIssue> issuesFor(StorageItem item, {required ManifestArea area, String? areaOwner}) {
    if (!item.isLive) return _issueSets[0];
    final name = item.name;
    final hasNameIssue = name == null || StorageNames.normalizeV1(name) != name;
    final hasTypeIssue = item.isFile && (name == null || StorageTypesV1.mimeForName(name) != item.mime);
    final hasOwnerIssue = switch (area) {
      SharedArea() => false,
      PrivateArea() => areaOwner == null || item.owner != areaOwner,
    };
    return _issueSets[(hasNameIssue ? 1 : 0) + (hasTypeIssue ? 2 : 0) + (hasOwnerIssue ? 4 : 0)];
  }
}

/// Platz der lebenden Einträge einer Anzeige: Wurzel und Kinder je Elternordner, unveränderlich.
final class _Layout {
  _Layout._(this.root, this.children);

  /// Ordnet die lebenden Einträge von [entries] nach ihren Tiefen [depths] zu, O(n).
  factory _Layout.of(Iterable<StorageItem> entries, Map<String, int?> depths) {
    final root = <StorageItem>[];
    final children = <String, List<StorageItem>>{};
    for (final entry in entries) {
      if (!entry.isLive) continue;
      final depth = depths[entry.id];
      if (entry.parent.isEmpty || depth == null || depth > StorageFormatV1.maxDepth) {
        root.add(entry);
      } else {
        (children[entry.parent] ??= <StorageItem>[]).add(entry);
      }
    }
    return _Layout._(
      List<StorageItem>.unmodifiable(root),
      <String, List<StorageItem>>{
        for (final MapEntry(:key, :value) in children.entries) key: List<StorageItem>.unmodifiable(value),
      },
    );
  }

  final List<StorageItem> root;
  final Map<String, List<StorageItem>> children;
}

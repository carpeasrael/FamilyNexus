/// Operationen auf dem Manifest mit Rechten und Prüfreihenfolge (#715 S1, E-74; Lösung #715, 4.6;
/// `docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitt 5.6.6).
///
/// Rein und synchron: keine Uhr (der Zeitpunkt kommt über [WriteContext.now]), kein Zufall (IDs und Schlüssel kommen
/// über die Operationen), kein Protokoll. Den Schreibvorgang mit ETag und Wiederholung baut der Datenteil darauf.
library;

import '../permissions.dart';
import 'fnx_format.dart';
import 'manifest_view.dart';
import 'storage_area.dart';
import 'storage_format_v1.dart';
import 'storage_item.dart';
import 'storage_names.dart';

/// Eine Operation auf dem Manifest; versiegelt, damit [ManifestOps.apply] erschöpfend unterscheidet.
sealed class ManifestOp {
  /// Basiskonstruktor der Operationen.
  const ManifestOp();
}

/// Neuen Ordner [name] mit der ID [id] unter [parent] (`''` = Wurzel) anlegen.
final class CreateFolder extends ManifestOp {
  /// Operation mit [id], [parent] und [name]; ein Ordner hat keine Dateifelder.
  const CreateFolder({required this.id, required this.parent, required this.name});

  /// ID des neuen Ordners.
  final String id;

  /// ID des Elternordners oder `''`.
  final String parent;

  /// Name, unverändert gespeichert (keine stille Normalisierung).
  final String name;
}

/// Neue Datei [name] mit der ID [id] unter [parent] anlegen; der Inhalt [blob] ist schon hochgeladen.
final class CreateFile extends ManifestOp {
  /// Operation mit allen Feldern der lebenden Datei; alle sechs Dateifelder sind Pflicht.
  const CreateFile({
    required this.id,
    required this.parent,
    required this.name,
    required this.mime,
    required this.size,
    required this.enc,
    required this.blob,
    required this.key,
    required this.sha256,
  });

  /// ID der neuen Datei.
  final String id;

  /// ID des Elternordners oder `''`.
  final String parent;

  /// Name, unverändert gespeichert (keine stille Normalisierung).
  final String name;

  /// MIME-Typ; muss `writeRules.type(name)` gleichen.
  final String mime;

  /// Klartextlänge in Byte, 0 bis 2^40.
  final int size;

  /// Länge der versiegelten `.fnx`; muss `FnxFormat.sealedLength` von [size] gleichen.
  final int enc;

  /// ID des hochgeladenen Inhalts.
  final String blob;

  /// Inhaltsschlüssel (DEK), base64url; Geheimnis.
  final String key;

  /// SHA-256 der versiegelten Datei.
  final String sha256;

  /// Nur die Größe, ohne ID, Name, Schlüssel und Hash.
  @override
  String toString() => 'CreateFile(size $size)';
}

/// Eintrag [id] in [name] umbenennen.
final class Rename extends ManifestOp {
  /// Operation mit [id] und dem neuen [name].
  const Rename({required this.id, required this.name});

  /// ID des Eintrags.
  final String id;

  /// Neuer Name, unverändert gespeichert.
  final String name;
}

/// Inhalt der Datei [id] ersetzen, wenn ihr aktueller Inhalt noch [expectedBlob] ist.
final class Replace extends ManifestOp {
  /// Operation mit dem erwarteten und dem neuen Inhalt.
  const Replace({
    required this.id,
    required this.expectedBlob,
    required this.blob,
    required this.key,
    required this.sha256,
    required this.size,
    required this.enc,
    required this.mime,
  });

  /// ID der Datei.
  final String id;

  /// `blob`, den der Aufrufer zuletzt gesehen hat; weicht der aktuelle ab, endet die Operation mit `conflict`.
  final String expectedBlob;

  /// ID des neuen, schon hochgeladenen Inhalts.
  final String blob;

  /// Neuer Inhaltsschlüssel (DEK); Geheimnis.
  final String key;

  /// SHA-256 der neuen versiegelten Datei.
  final String sha256;

  /// Neue Klartextlänge in Byte.
  final int size;

  /// Neue Länge der versiegelten `.fnx`.
  final int enc;

  /// Neuer MIME-Typ; muss `writeRules.type(name)` des Eintrags gleichen.
  final String mime;

  /// Nur die Größe, ohne IDs, Schlüssel und Hash.
  @override
  String toString() => 'Replace(size $size)';
}

/// Eintrag [id] löschen (Löschmarke).
final class Delete extends ManifestOp {
  /// Operation mit [id].
  const Delete({required this.id});

  /// ID des Eintrags.
  final String id;
}

/// Kontext einer Liste von Operationen: Bereich, Handelnder, Zeitpunkt und Schreibregeln.
///
/// Vorbedingung an der Vertrauensgrenze: Bei `PrivateArea(p)` ist [areaOwner] die Matrix-ID der Person p aus dem
/// bestätigten Mitgliedszustand, nie standardmäßig die eigene ID; [actor] (eigene Matrix-ID), [actorIsJoined] und
/// [actorIsModerator] stammen ebenso aus dem bestätigten Zustand beigetretener Mitglieder. Die Domäne kann die
/// Zuordnung der Person zur Matrix-ID nicht prüfen.
final class WriteContext {
  /// Kontext mit allen Angaben; [writeRules] ist standardmäßig die eingefrorene Fassung v1.
  const WriteContext({
    required this.area,
    this.areaOwner,
    required this.actor,
    required this.actorIsJoined,
    required this.actorIsModerator,
    required this.now,
    this.writeRules = const WriteRules(),
  });

  /// Bereich des Manifests.
  final ManifestArea area;

  /// Matrix-ID der Person des privaten Bereichs, sonst `null`.
  final String? areaOwner;

  /// Matrix-ID des Handelnden; wird `owner` neuer und `by` geänderter Einträge.
  final String actor;

  /// `true`, wenn der Handelnde beigetretenes Mitglied der Familie ist.
  final bool actorIsJoined;

  /// `true`, wenn der Handelnde beigetretener Moderator ist.
  final bool actorIsModerator;

  /// Zeitpunkt der Änderung in ms UTC; `apply` prüft ihn nicht.
  final int now;

  /// Namens- und Typregel für neue Namen und Inhalte.
  final WriteRules writeRules;
}

/// Ergebnis einer Operation.
enum StorageOpResult {
  /// `ok`: ausgeführt.
  ok,

  /// `alreadyDone`: Wirkung liegt schon vor (Wiederholung).
  alreadyDone,

  /// `exists`: Die ID ist mit anderem Inhalt, fremdem Besitzer oder als Löschmarke vergeben.
  exists,

  /// `notFound`: Eintrag bzw. Elternordner fehlt, ist gelöscht oder hat die falsche Art.
  notFound,

  /// `denied`: kein Recht.
  denied,

  /// `conflict`: Der aktuelle Inhalt ist nicht der erwartete.
  conflict,

  /// `notEmpty`: Ordner mit mindestens einem lebenden Kind.
  notEmpty,

  /// `invalid:depth`: Der neue Eintrag läge tiefer als `StorageFormatV1.maxDepth`.
  invalidDepth,

  /// `invalid:name`: Name leer, `..` oder kein Fixpunkt der Namensregel.
  invalidName,

  /// `invalid:type`: MIME-Typ passt nicht zur Typregel.
  invalidType,

  /// `invalid:enc`: `size` außerhalb 0 bis 2^40 oder `enc` passt nicht zu `size`.
  invalidEnc,

  /// `limit:entries`: Das Manifest hat schon `StorageFormatV1.maxEntries` Einträge (Löschmarken zählen).
  limitEntries,

  /// `limit:version`: Der Eintrag hat schon die Version `StorageFormatV1.maxEntryVersion` und lässt sich nur noch
  /// löschen (#778).
  limitVersion,
}

/// Ergebnis von [ManifestOps.apply].
final class ManifestApplyResult {
  const ManifestApplyResult._({required this.manifest, required this.results, required this.hasChanges});

  /// Neues Manifest mit unveränderten `epoch` und `rev` (die setzt der Writer); ohne Änderung die Basis selbst.
  final StorageManifest manifest;

  /// Ein Ergebnis je Operation in Listenreihenfolge, unveränderlich.
  final List<StorageOpResult> results;

  /// `true`, wenn mindestens eine Operation `ok` ergab; sonst ist nichts geändert.
  final bool hasChanges;
}

/// Anwendung von Operationen auf ein Manifest (Lösung #715, 4.6).
abstract final class ManifestOps {
  /// Wendet [ops] nacheinander auf [base] im Kontext [ctx] an; jede Operation sieht die Wirkung der vorigen, eine
  /// abgelehnte bricht die übrigen nicht ab.
  ///
  /// Prüfreihenfolge je Operation, das erste zutreffende Ergebnis gilt; zuerst immer `canWriteArea` (`denied`):
  /// - `create` (Ordner und Datei): vorhandene `id` → `alreadyDone`, wenn lebend, eigener `owner` und gleiche
  ///   `kind, parent, name, blob, key, sha256`, sonst `exists`; Elternteil fehlt, ist gelöscht, eine Datei oder ohne
  ///   Tiefe (`StorageTree.depthOf`) → `notFound`; Tiefe des Elternteils ≥ `StorageFormatV1.maxDepth` →
  ///   `invalidDepth`; Name leer, `..` oder kein Fixpunkt von `writeRules.name` → `invalidName`; Datei: `mime` ≠
  ///   `writeRules.type(name)` → `invalidType`; `size` außerhalb 0 bis 2^40 oder `enc` ≠ `sealedLength` →
  ///   `invalidEnc`; schon `maxEntries` Einträge → `limitEntries`;
  /// - `rename`: fehlt oder Löschmarke → `notFound`; gleicher Name → `alreadyDone`; `canRenameStorageItem` →
  ///   `denied`; Name → `invalidName`; Datei mit neuem Typ ≠ `mime` → `invalidType`; `v` schon `maxEntryVersion` →
  ///   `limitVersion`;
  /// - `replace`: fehlt, Löschmarke oder Ordner → `notFound`; gleiches `blob` → `alreadyDone`;
  ///   `canReplaceStorageItem` → `denied`; aktuelles `blob` ≠ `expectedBlob` → `conflict`; Typ → `invalidType`;
  ///   `size`/`enc` → `invalidEnc`; `v` schon `maxEntryVersion` → `limitVersion`;
  /// - `delete`: fehlt → `notFound`; Löschmarke → `alreadyDone`; `canDeleteStorageItem` → `denied`; Ordner mit
  ///   lebendem Kind → `notEmpty`.
  ///
  /// Wirkung von `ok`: `create` mit `owner = by = actor`, `v = 1`, `created = ts = now`; `rename`, `replace` und
  /// `delete` mit `v + 1`, `by = actor`, `ts = now`; die Löschmarke behält bei Dateien `blob`. Hat der Eintrag schon
  /// `maxEntryVersion`, bleibt `v` der Löschmarke dort stehen: Löschen scheitert nie an der Version (#778).
  ///
  /// Grenze: `apply` wirft bei keinem Formverstoß der Operationen. `size` außerhalb ergibt `invalidEnc` ohne
  /// `sealedLength`; eine `id` oder ein `parent`, die nicht 32 hex sind, ergeben `notFound`, ein ungültiges
  /// `expectedBlob` `conflict`. Ungeprüft bleiben die `id` bei `create`, `blob`, `key`, `sha256`, die Form von `mime`
  /// unter erweiterten `WriteRules`, `actor` und `now`; sie ergeben das Ergebnis nach der Tabelle und fallen erst in
  /// der Selbstprüfung des `ManifestWriter` auf (Lösung #715, 4.6 Schritt 4). Ausnahmen aus übergebenen
  /// `WriteRules`-Funktionen gehen unverändert nach oben.
  ///
  /// Vorbedingungen: `base.area` ist derselbe Bereich wie `ctx.area` (die Rechte werden für `ctx.area` geprüft), und
  /// die `id` von [base] sind eindeutig (wie aus `ManifestCodec.decode`; sonst gilt der letzte Eintrag einer `id`).
  /// [base] bleibt unverändert. Aufwand O(n + k + Summe der Tiefen der `create`), schlimmstenfalls O(n + k · n).
  static ManifestApplyResult apply(StorageManifest base, List<ManifestOp> ops, WriteContext ctx) {
    final run = _ApplyRun(base, ctx);
    final results = <StorageOpResult>[for (final op in ops) run.apply(op)];
    final hasChanges = results.contains(StorageOpResult.ok);
    final manifest = hasChanges
        ? StorageManifest(
            family: base.family,
            area: base.area,
            epoch: base.epoch,
            rev: base.rev,
            entries: run.working.values,
          )
        : base;
    return ManifestApplyResult._(
      manifest: manifest,
      results: List<StorageOpResult>.unmodifiable(results),
      hasChanges: hasChanges,
    );
  }
}

/// Zustand eines Laufs von [ManifestOps.apply]: Arbeits-Map, Zähler lebender Kinder und Tiefen über die Arbeits-Map.
final class _ApplyRun {
  factory _ApplyRun(StorageManifest base, WriteContext ctx) {
    final working = <String, StorageItem>{for (final entry in base.entries) entry.id: entry};
    final liveChildren = <String, int>{};
    for (final entry in working.values) {
      if (entry.isLive && entry.parent.isNotEmpty) {
        liveChildren[entry.parent] = (liveChildren[entry.parent] ?? 0) + 1;
      }
    }
    final canWrite = Permissions.canWriteArea(
      area: ctx.area,
      actor: ctx.actor,
      actorIsJoined: ctx.actorIsJoined,
      areaOwner: ctx.areaOwner,
    );
    return _ApplyRun._(ctx, working, liveChildren, canWrite: canWrite);
  }

  _ApplyRun._(this.ctx, this.working, this._liveChildren, {required this.canWrite}) : _tree = StorageTree(working);

  final WriteContext ctx;

  /// Einträge nach `id` in Manifest-Reihenfolge; neue Einträge hinten, ersetzte behalten ihren Platz.
  final Map<String, StorageItem> working;

  /// Zahl lebender Kinder je Elternordner; ändert sich nur bei `ok` von `create` und `delete`.
  final Map<String, int> _liveChildren;

  /// Tiefen über [working] ohne Kopie; sieht jede vorige Operation.
  final StorageTree _tree;

  /// `canWriteArea` einmal je Lauf: Der Kontext ist für alle Operationen gleich.
  final bool canWrite;

  /// Erster Schritt jeder Operation ist das Schreibrecht im Bereich, auch bei sonst ungültigen Eingaben.
  StorageOpResult apply(ManifestOp op) {
    if (!canWrite) return StorageOpResult.denied;
    return switch (op) {
      CreateFolder() => _applyCreate(_newFolder(op), name: op.name),
      CreateFile() => _applyCreate(_newFile(op), name: op.name, file: op),
      Rename() => _applyRename(op),
      Replace() => _applyReplace(op),
      Delete() => _applyDelete(op),
    };
  }

  /// `create` mit dem fertigen Kandidaten [item] (Name [name]; bei einer Datei die Operation [file]).
  StorageOpResult _applyCreate(StorageItem item, {required String name, CreateFile? file}) {
    final existing = working[item.id];
    if (existing != null) {
      return _isIdenticalCreate(existing, item) ? StorageOpResult.alreadyDone : StorageOpResult.exists;
    }
    final parentResult = _checkParent(item.parent);
    if (parentResult != null) return parentResult;
    if (!_isAcceptableName(name)) return StorageOpResult.invalidName;
    if (file != null) {
      if (ctx.writeRules.type(name) != file.mime) return StorageOpResult.invalidType;
      if (!_isValidEnc(file.size, file.enc)) return StorageOpResult.invalidEnc;
    }
    if (working.length >= StorageFormatV1.maxEntries) return StorageOpResult.limitEntries;
    working[item.id] = item;
    _countLiveChild(item.parent, 1);
    return StorageOpResult.ok;
  }

  StorageOpResult _applyRename(Rename op) {
    final item = working[op.id];
    if (item == null || !item.isLive) return StorageOpResult.notFound;
    if (item.name == op.name) return StorageOpResult.alreadyDone;
    final allowed = Permissions.canRenameStorageItem(
      area: ctx.area,
      ownerId: item.owner,
      actor: ctx.actor,
      actorIsModerator: ctx.actorIsModerator,
      areaOwner: ctx.areaOwner,
    );
    if (!allowed) return StorageOpResult.denied;
    if (!_isAcceptableName(op.name)) return StorageOpResult.invalidName;
    if (item.isFile && ctx.writeRules.type(op.name) != item.mime) return StorageOpResult.invalidType;
    if (_isAtMaxVersion(item)) return StorageOpResult.limitVersion;
    working[op.id] = _renamed(item, op.name);
    return StorageOpResult.ok;
  }

  /// `conflict` entsteht erst nach `canWriteArea` und `canReplaceStorageItem`; das Löschen eines hochgeladenen
  /// Inhalts nach `conflict` im Datenteil stützt sich darauf.
  StorageOpResult _applyReplace(Replace op) {
    final item = working[op.id];
    if (item == null || !item.isLive || !item.isFile) return StorageOpResult.notFound;
    if (item.blob == op.blob) return StorageOpResult.alreadyDone;
    final allowed = Permissions.canReplaceStorageItem(
      area: ctx.area,
      ownerId: item.owner,
      actor: ctx.actor,
      areaOwner: ctx.areaOwner,
    );
    if (!allowed) return StorageOpResult.denied;
    if (item.blob != op.expectedBlob) return StorageOpResult.conflict;
    final name = item.name;
    if (name == null || ctx.writeRules.type(name) != op.mime) return StorageOpResult.invalidType;
    if (!_isValidEnc(op.size, op.enc)) return StorageOpResult.invalidEnc;
    if (_isAtMaxVersion(item)) return StorageOpResult.limitVersion;
    working[op.id] = _replaced(item, op);
    return StorageOpResult.ok;
  }

  StorageOpResult _applyDelete(Delete op) {
    final item = working[op.id];
    if (item == null) return StorageOpResult.notFound;
    if (!item.isLive) return StorageOpResult.alreadyDone;
    final allowed = Permissions.canDeleteStorageItem(
      area: ctx.area,
      ownerId: item.owner,
      actor: ctx.actor,
      actorIsModerator: ctx.actorIsModerator,
      areaOwner: ctx.areaOwner,
    );
    if (!allowed) return StorageOpResult.denied;
    if (item.isDir && (_liveChildren[op.id] ?? 0) > 0) return StorageOpResult.notEmpty;
    working[op.id] = _deleted(item);
    _countLiveChild(item.parent, -1);
    return StorageOpResult.ok;
  }

  /// Gleiche Wirkung wie ein früheres `create`: lebend, eigener `owner`, gleiche Art, Ort, Name und Inhalt.
  bool _isIdenticalCreate(StorageItem existing, StorageItem candidate) =>
      existing.isLive &&
      existing.owner == ctx.actor &&
      existing.kind == candidate.kind &&
      existing.parent == candidate.parent &&
      existing.name == candidate.name &&
      existing.blob == candidate.blob &&
      existing.key == candidate.key &&
      existing.sha256 == candidate.sha256;

  /// `notFound` oder `invalidDepth` für den Elternordner [parent], sonst `null`; genau eine Tiefenberechnung.
  StorageOpResult? _checkParent(String parent) {
    if (parent.isEmpty) return null;
    final folder = working[parent];
    if (folder == null || !folder.isLive || !folder.isDir) return StorageOpResult.notFound;
    final parentDepth = _tree.depthOf(parent);
    if (parentDepth == null) return StorageOpResult.notFound;
    if (parentDepth >= StorageFormatV1.maxDepth) return StorageOpResult.invalidDepth;
    return null;
  }

  /// Name nicht leer, nicht `..` und ein Fixpunkt der Namensregel (keine stille Normalisierung).
  bool _isAcceptableName(String name) => name.isNotEmpty && name != '..' && ctx.writeRules.name(name) == name;

  /// `size` von 0 bis 2^40 und `enc` passend; `sealedLength` nur bei gültigem `size` (kein `ArgumentError`).
  static bool _isValidEnc(int size, int enc) =>
      size >= 0 && size <= StorageFormatV1.maxContentLength && enc == FnxFormat.sealedLength(FnxKind.content, size);

  /// `true`, wenn [item] keine höhere Version mehr bekommen kann; `>=` für Einträge, die nicht aus dem Codec kommen.
  static bool _isAtMaxVersion(StorageItem item) => item.v >= StorageFormatV1.maxEntryVersion;

  void _countLiveChild(String parent, int delta) {
    if (parent.isEmpty) return;
    _liveChildren[parent] = (_liveChildren[parent] ?? 0) + delta;
  }

  StorageItem _newFolder(CreateFolder op) => StorageItem(
        id: op.id,
        kind: StorageKind.dir,
        v: StorageFormatV1.minEntryVersion,
        del: false,
        owner: ctx.actor,
        by: ctx.actor,
        created: ctx.now,
        ts: ctx.now,
        parent: op.parent,
        name: op.name,
      );

  StorageItem _newFile(CreateFile op) => StorageItem(
        id: op.id,
        kind: StorageKind.file,
        v: StorageFormatV1.minEntryVersion,
        del: false,
        owner: ctx.actor,
        by: ctx.actor,
        created: ctx.now,
        ts: ctx.now,
        parent: op.parent,
        name: op.name,
        mime: op.mime,
        size: op.size,
        enc: op.enc,
        blob: op.blob,
        key: op.key,
        sha256: op.sha256,
      );

  StorageItem _renamed(StorageItem item, String name) => StorageItem(
        id: item.id,
        kind: item.kind,
        v: item.v + 1,
        del: false,
        owner: item.owner,
        by: ctx.actor,
        created: item.created,
        ts: ctx.now,
        parent: item.parent,
        name: name,
        mime: item.mime,
        size: item.size,
        enc: item.enc,
        blob: item.blob,
        key: item.key,
        sha256: item.sha256,
      );

  StorageItem _replaced(StorageItem item, Replace op) => StorageItem(
        id: item.id,
        kind: item.kind,
        v: item.v + 1,
        del: false,
        owner: item.owner,
        by: ctx.actor,
        created: item.created,
        ts: ctx.now,
        parent: item.parent,
        name: item.name,
        mime: op.mime,
        size: op.size,
        enc: op.enc,
        blob: op.blob,
        key: op.key,
        sha256: op.sha256,
      );

  /// Löschmarke im Feldsatz: bei Dateien bleibt `blob`; `name`, `mime`, `size`, `enc`, `key`, `sha256` entfallen.
  /// Am Höchstwert bleibt `v` stehen; eine Löschmarke geht dem lebenden Eintrag mit gleichem `v` vor (#778).
  StorageItem _deleted(StorageItem item) => StorageItem(
        id: item.id,
        kind: item.kind,
        v: _isAtMaxVersion(item) ? StorageFormatV1.maxEntryVersion : item.v + 1,
        del: true,
        owner: item.owner,
        by: ctx.actor,
        created: item.created,
        ts: ctx.now,
        parent: item.parent,
        blob: item.isFile ? item.blob : null,
      );
}

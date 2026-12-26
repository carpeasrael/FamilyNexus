/// Einträge und Manifeste des Familienspeichers im Format v1 (#715 S1, E-74; Lösung #715, 4.5 und 5.1;
/// `docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitt 5.6.5).
///
/// Reine Werte ohne Kryptografie, Uhr und Zufall. Die Strukturregeln je Eintrag stehen genau einmal in
/// [StorageItem.hasValidStructure]; der Codec (`ManifestCodec`) prüft JSON-Typen und Schlüsselmengen und ruft sie auf.
library;

import 'fnx_format.dart';
import 'storage_area.dart';
import 'storage_format_v1.dart';

/// Größte ganze Zahl, die VM, dart2js und Wasm exakt darstellen: 2^53 − 1.
///
/// Lesegrenze des Codecs für das oberste `v` und die Zahlfelder der Einträge (größere Werte gelten als ungültig,
/// bevor die Bereichsgrenzen greifen) und Wertebereich des Kontingents (`StorageQuota`). Als Literal, nie als
/// Ausdruck (dart2js, siehe `StorageFormatV1`).
const int storageMaxExactInt = 9007199254740991;

/// Art eines Eintrags; der JSON-Wert von `kind` ist der Name (`"file"` bzw. `"dir"`).
enum StorageKind {
  /// Datei mit Inhalt (`blob`).
  file,

  /// Ordner ohne Inhalt.
  dir,
}

/// Ein Eintrag eines Manifests: lebende Datei, lebender Ordner oder Löschmarke einer Datei bzw. eines Ordners.
///
/// Unveränderlicher Datensatz mit einem Konstruktor für alle vier Feldsätze. Der Konstruktor prüft nichts: Auch
/// Einträge aus ungeprüften Eingaben lassen sich bauen (Operationen nach Lösung #715, 4.6); ob ein Eintrag gültig
/// ist, sagt [hasValidStructure]. Kein `==`: Vergleiche laufen über die Felder.
final class StorageItem {
  /// Eintrag mit den Kopffeldern und den Feldern seines Feldsatzes ([fieldSetFor]); Felder außerhalb des Feldsatzes
  /// sind `null`.
  const StorageItem({
    required this.id,
    required this.kind,
    required this.v,
    required this.del,
    required this.owner,
    required this.by,
    required this.created,
    required this.ts,
    required this.parent,
    this.name,
    this.mime,
    this.size,
    this.enc,
    this.blob,
    this.key,
    this.sha256,
  });

  /// ID des Eintrags, 32 Zeichen `[0-9a-f]`.
  final String id;

  /// Datei oder Ordner.
  final StorageKind kind;

  /// Versionsnummer des Eintrags, steigt mit jeder Änderung um 1. Ausnahme: Beim Löschen am Höchstwert
  /// `StorageFormatV1.maxEntryVersion` bleibt sie stehen (#778).
  final int v;

  /// `true` bei einer Löschmarke (Name vom Format vorgegeben).
  final bool del;

  /// Matrix-ID der Person, die den Eintrag angelegt hat.
  final String owner;

  /// Matrix-ID der Person, die den Eintrag zuletzt geändert hat (selbst behauptet).
  final String by;

  /// Zeitpunkt des Anlegens in ms UTC.
  final int created;

  /// Zeitpunkt der letzten Änderung in ms UTC (selbst behauptet).
  final int ts;

  /// ID des Elternordners oder `''` für die Wurzel.
  final String parent;

  /// Name in UTF-16-Einheiten; nur bei lebenden Einträgen.
  final String? name;

  /// MIME-Typ; nur bei lebenden Dateien.
  final String? mime;

  /// Klartextlänge in Byte; nur bei lebenden Dateien.
  final int? size;

  /// Länge der versiegelten `.fnx` in Byte; nur bei lebenden Dateien.
  final int? enc;

  /// ID des Inhalts (`blobId`); bei Dateien, auch in der Löschmarke.
  final String? blob;

  /// Inhaltsschlüssel (DEK), 43 Zeichen base64url; nur bei lebenden Dateien. Geheimnis: steht nie in [toString].
  final String? key;

  /// SHA-256 der versiegelten Datei, 64 Zeichen `[0-9a-f]`; nur bei lebenden Dateien.
  final String? sha256;

  /// Länge von [key] in Zeichen: 32 Byte in base64url ohne Auffüllung.
  static const int _keyBase64Length = 43;

  /// Löschmarke eines Ordners; Grundlage der übrigen Feldsätze.
  static const List<String> _dirMarkFields = <String>['id', 'kind', 'v', 'del', 'owner', 'by', 'created', 'ts', 'parent'];

  /// Löschmarke einer Datei.
  static const List<String> _fileMarkFields = <String>[..._dirMarkFields, 'blob'];

  /// Lebender Ordner.
  static const List<String> _dirFields = <String>[..._dirMarkFields, 'name'];

  /// Lebende Datei.
  static const List<String> _fileFields = <String>[
    ..._dirMarkFields,
    'name',
    'mime',
    'size',
    'enc',
    'blob',
    'key',
    'sha256',
  ];

  /// `true` bei einer Datei (lebend oder Löschmarke).
  bool get isFile => kind == StorageKind.file;

  /// `true` bei einem Ordner (lebend oder Löschmarke).
  bool get isDir => kind == StorageKind.dir;

  /// `true`, wenn der Eintrag keine Löschmarke ist (`!del`).
  bool get isLive => !del;

  /// Feldsatz der Art [kind] mit oder ohne Löschmarke ([del]) in Kodierreihenfolge (Lösung #715, 4.5):
  /// - Löschmarke eines Ordners: `id, kind, v, del, owner, by, created, ts, parent`;
  /// - Löschmarke einer Datei: dieselben und `blob`;
  /// - lebender Ordner: dieselben wie die Löschmarke eines Ordners und `name`;
  /// - lebende Datei: dazu `name, mime, size, enc, blob, key, sha256`.
  ///
  /// Liefert eine von vier unveränderlichen Listen, O(1).
  static List<String> fieldSetFor(StorageKind kind, {required bool del}) => switch ((kind, del)) {
        (StorageKind.dir, true) => _dirMarkFields,
        (StorageKind.file, true) => _fileMarkFields,
        (StorageKind.dir, false) => _dirFields,
        (StorageKind.file, false) => _fileFields,
      };

  /// `true`, wenn der Eintrag alle Strukturregeln v1 erfüllt (Lösung #715, 4.5; FS 5.6.5). Der Konstruktor prüft
  /// nicht; nur diese Prüfung entscheidet. Grenzen kommen aus `StorageFormatV1` und `FnxFormat`:
  /// - Feldsatz: genau die Felder aus [fieldSetFor] sind gesetzt, alle übrigen sind `null`;
  /// - Kopf: [id] nach `StorageFormatV1.isId`; [v] von `minEntryVersion` bis `maxEntryVersion`; [owner] und [by]
  ///   nach `isMatrixId`; [created] und [ts] von `minTimestamp` bis `maxTimestamp`; [parent] ist `''` oder eine
  ///   andere ID als [id];
  /// - lebend: [name] mit `minNameLength` bis `maxNameLength` UTF-16-Einheiten;
  /// - Datei: [blob] nach `isId`; lebend zusätzlich [mime] nach `isMime`, [size] von 0 bis `maxContentLength`,
  ///   [enc] gleich `FnxFormat.sealedLength` von [size] (nur bei gültigem [size] berechnet, darum ohne
  ///   [ArgumentError]), [key] mit 43 Zeichen `[A-Za-z0-9_-]` und [sha256] nach `isSha256Hex`.
  ///
  /// Wirft nie. Aufwand O(1), weil alle geprüften Längen begrenzt sind.
  bool get hasValidStructure => _hasExactFieldSet && _hasValidHead && _hasValidLiveName && _hasValidFileFields;

  bool get _hasExactFieldSet {
    final liveFile = isLive && isFile;
    return (name != null) == isLive &&
        (blob != null) == isFile &&
        (mime != null) == liveFile &&
        (size != null) == liveFile &&
        (enc != null) == liveFile &&
        (key != null) == liveFile &&
        (sha256 != null) == liveFile;
  }

  bool get _hasValidHead =>
      StorageFormatV1.isId(id) &&
      v >= StorageFormatV1.minEntryVersion &&
      v <= StorageFormatV1.maxEntryVersion &&
      StorageFormatV1.isMatrixId(owner) &&
      StorageFormatV1.isMatrixId(by) &&
      _isTimestamp(created) &&
      _isTimestamp(ts) &&
      (parent.isEmpty || (StorageFormatV1.isId(parent) && parent != id));

  bool get _hasValidLiveName {
    if (del) return true;
    final liveName = name;
    return liveName != null &&
        liveName.length >= StorageFormatV1.minNameLength &&
        liveName.length <= StorageFormatV1.maxNameLength;
  }

  bool get _hasValidFileFields {
    if (isDir) return true;
    final blobId = blob;
    if (blobId == null || !StorageFormatV1.isId(blobId)) return false;
    if (del) return true;
    final (mimeType, plainLength, sealed, dek, hash) = (mime, size, enc, key, sha256);
    if (mimeType == null || plainLength == null || sealed == null || dek == null || hash == null) return false;
    return StorageFormatV1.isMime(mimeType) &&
        _isContentLength(plainLength) &&
        sealed == FnxFormat.sealedLength(FnxKind.content, plainLength) &&
        _isKey(dek) &&
        StorageFormatV1.isSha256Hex(hash);
  }

  static bool _isTimestamp(int value) =>
      value >= StorageFormatV1.minTimestamp && value <= StorageFormatV1.maxTimestamp;

  static bool _isContentLength(int value) => value >= 0 && value <= StorageFormatV1.maxContentLength;

  /// 43 Zeichen aus `[A-Za-z0-9_-]`, je Code-Unit geprüft (kein `RegExp` mit `$` vor einem Zeilenumbruch).
  static bool _isKey(String value) {
    if (value.length != _keyBase64Length) return false;
    for (var i = 0; i < value.length; i++) {
      if (!_isBase64UrlUnit(value.codeUnitAt(i))) return false;
    }
    return true;
  }

  /// `A`–`Z`, `a`–`z`, `0`–`9`, `-`, `_`.
  static bool _isBase64UrlUnit(int c) =>
      (c >= 0x41 && c <= 0x5a) || (c >= 0x61 && c <= 0x7a) || (c >= 0x30 && c <= 0x39) || c == 0x2d || c == 0x5f;

  /// Art, Zustand und Version, nie IDs, Namen, Personen, Schlüssel oder Hashes, z. B. `StorageItem(file, live, v 3)`.
  @override
  String toString() => 'StorageItem(${kind.name}, ${isLive ? 'live' : 'deleted'}, v $v)';
}

/// Ein Manifest v1: Familie, Bereich, Epoche, Revision und Einträge (Lösung #715, 4.5).
///
/// Kein `==`; [area] ist das vom Aufrufer übergebene Objekt (der Codec vergleicht nur die Bereichskennung).
final class StorageManifest {
  /// Manifest mit einer unveränderlichen Kopie von [entries] (genau eine Kopie, O(n)). Prüft nichts; geprüfte
  /// Manifeste liefert `ManifestCodec.decode`.
  StorageManifest({
    required this.family,
    required this.area,
    required this.epoch,
    required this.rev,
    required Iterable<StorageItem> entries,
  }) : entries = List<StorageItem>.unmodifiable(entries);

  /// Familien-ID, 32 Zeichen `[0-9a-f]`.
  final String family;

  /// Bereich des Manifests (gemeinsam oder privat).
  final ManifestArea area;

  /// Epoche des Bereichsschlüssels, mit dem das Manifest versiegelt ist.
  final int epoch;

  /// Revision; steigt mit jeder geschriebenen Fassung.
  final int rev;

  /// Einträge in Manifest-Reihenfolge, unveränderlich.
  final List<StorageItem> entries;

  /// Epoche, Revision und Zahl der Einträge, ohne Familie, Bereichskennung und Inhalte.
  @override
  String toString() => 'StorageManifest(epoch $epoch, rev $rev, ${entries.length} entries)';
}

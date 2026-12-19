/// #715 PR 2a: Bausteine für Einträge und Manifeste der Speicher-Domäne (Codec, Anzeige, Operationen, Kontingent,
/// Messung). Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`. Alle IDs, Schlüssel und Hashes sind
/// synthetische Testwerte geringer Entropie, keine Geheimnisse (STD-SEC-04).
///
/// Zwei Formen je Eintrag: als JSON-Objekt (für Codec-Fälle mit gezielten Verstößen) und als `StorageItem` (für
/// Anzeige und Operationen). Beide beschreiben dieselben Felder (Lösung 4.5).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:family_nexus/domain/storage/fnx_format.dart';
import 'package:family_nexus/domain/storage/manifest_codec.dart';
import 'package:family_nexus/domain/storage/manifest_ops.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:family_nexus/domain/storage/storage_item.dart';
import 'package:family_nexus/domain/storage/storage_names.dart';

import 'storage_vectors.dart';

/// Fester Zeitpunkt der Operationen (gemeinsamer Rahmen der Operationen, Anforderung PR 2a).
const int tNow = 1765000000000;

/// Ein älterer, gültiger Zeitpunkt für vorhandene Einträge.
const int tOld = 1700000000000;

/// Matrix-IDs der Beispiele (Begriffe und Werte der Anforderung).
const String mod = '@mod:x';
const String mem = '@mem:x';
const String kid = '@kid:x';

/// Kontext der Operationen. Standard: `@mem:x` im gemeinsamen Bereich, beigetreten, kein Moderator,
/// `now` = [tNow], Standard-`WriteRules`.
WriteContext writeCtx({
  ManifestArea area = const SharedArea(),
  String actor = mem,
  bool joined = true,
  bool moderator = false,
  String? areaOwner,
  int now = tNow,
  WriteRules rules = const WriteRules(),
}) =>
    WriteContext(
      area: area,
      areaOwner: areaOwner,
      actor: actor,
      actorIsJoined: joined,
      actorIsModerator: moderator,
      now: now,
      writeRules: rules,
    );

/// 32 Hex-Zeichen aus der Zahl [n] (synthetische ID).
String hexId(int n) => n.toRadixString(16).padLeft(32, '0');

/// 43 Zeichen base64url ohne Auffüllung (32 Byte) aus der Zahl [n].
String keyB64(int n) {
  final bytes = Uint8List(32);
  var x = n;
  for (var i = 31; i >= 0 && x > 0; i--) {
    bytes[i] = x % 256;
    x = x ~/ 256;
  }
  return base64Url.encode(bytes).replaceAll('=', '');
}

/// 64 Hex-Zeichen aus der Zahl [n].
String shaHex(int n) => n.toRadixString(16).padLeft(64, '0');

/// Standard-`blob` einer Datei mit der ID [id]: erstes Zeichen `b`, sonst gleich (32 hex, je ID verschieden,
/// plattformunabhängig ohne `hashCode`).
String blobFor(String id) => 'b${id.substring(1)}';

/// `enc` zu [size] nach `FnxFormat.sealedLength(content, size)`.
int encFor(int size) => FnxFormat.sealedLength(FnxKind.content, size);

/// Lebende Datei als `StorageItem` (alle sechs Dateifelder gesetzt).
StorageItem fileItem({
  required String id,
  String parent = '',
  String name = 'a.pdf',
  String mime = 'application/pdf',
  int size = 100,
  int? enc,
  String? blob,
  String? key,
  String? sha256,
  String owner = mem,
  String? by,
  int v = 1,
  int created = tOld,
  int ts = tOld,
}) =>
    StorageItem(
      id: id,
      kind: StorageKind.file,
      v: v,
      del: false,
      owner: owner,
      by: by ?? owner,
      created: created,
      ts: ts,
      parent: parent,
      name: name,
      mime: mime,
      size: size,
      enc: enc ?? encFor(size),
      blob: blob ?? blobFor(id),
      key: key ?? keyB64(1),
      sha256: sha256 ?? shaHex(1),
    );

/// Längster zulässiger MIME-Typ (127 Zeichen) aus allen erlaubten Zeichenklassen `[a-z0-9.+/-]` (größter ehrlicher
/// Eintrag des Codecs).
final String hostileMime = '${'a.b+c/d-0' * 14}z';

/// Lebender Ordner als `StorageItem`.
StorageItem dirItem({
  required String id,
  String parent = '',
  String name = 'Ordner',
  String owner = mem,
  String? by,
  int v = 1,
  int created = tOld,
  int ts = tOld,
}) =>
    StorageItem(
      id: id,
      kind: StorageKind.dir,
      v: v,
      del: false,
      owner: owner,
      by: by ?? owner,
      created: created,
      ts: ts,
      parent: parent,
      name: name,
    );

/// Löschmarke einer Datei (mit `blob`).
StorageItem fileMark({
  required String id,
  required String blob,
  String parent = '',
  String owner = mem,
  String? by,
  int v = 2,
}) =>
    StorageItem(
      id: id,
      kind: StorageKind.file,
      v: v,
      del: true,
      owner: owner,
      by: by ?? owner,
      created: tOld,
      ts: tOld,
      parent: parent,
      blob: blob,
    );

/// Löschmarke eines Ordners.
StorageItem dirMark({required String id, String parent = '', String owner = mem, int v = 2}) => StorageItem(
      id: id,
      kind: StorageKind.dir,
      v: v,
      del: true,
      owner: owner,
      by: owner,
      created: tOld,
      ts: tOld,
      parent: parent,
    );

/// Manifest im Bereich [area] der Familie F aus V.
StorageManifest manifestOf(
  List<StorageItem> entries, {
  ManifestArea area = const SharedArea(),
  int epoch = 1,
  int rev = 5,
  String family = vFamily,
}) =>
    StorageManifest(family: family, area: area, epoch: epoch, rev: rev, entries: entries);

/// Kette lebender Ordner D1 (an der Wurzel) bis D[n]; D_k hat die ID [chainId] k.
List<StorageItem> folderChain(int n, {String firstParent = ''}) => <StorageItem>[
      for (var k = 1; k <= n; k++) dirItem(id: chainId(k), parent: k == 1 ? firstParent : chainId(k - 1), name: 'D$k'),
    ];

/// ID von D_k einer Kette.
String chainId(int k) => hexId(0xd0000000 + k);

/// Zyklus aus [n] lebenden Ordnern Z1 → Z2 → … → Zn → Z1 (Elternteil von Z_k ist Z_(k−1), von Z1 ist Zn).
List<StorageItem> folderCycle(int n, {int base = 0xc0000000}) => <StorageItem>[
      for (var k = 1; k <= n; k++)
        dirItem(id: hexId(base + k), parent: hexId(base + (k == 1 ? n : k - 1)), name: 'Z$k'),
    ];

// --- JSON-Form (Codec) ---

/// Lebende Datei als JSON-Objekt mit allen Feldern des Feldsatzes.
Map<String, Object?> fileJson({
  String id = '11111111111111111111111111111111',
  String parent = '',
  String name = 'a.pdf',
  String mime = 'application/pdf',
  int size = 100,
  int? enc,
  String blob = '22222222222222222222222222222222',
  String? key,
  String? sha256,
  String owner = mem,
  String by = mem,
  int v = 1,
  int created = tOld,
  int ts = tOld,
}) =>
    <String, Object?>{
      'id': id,
      'kind': 'file',
      'v': v,
      'del': false,
      'owner': owner,
      'by': by,
      'created': created,
      'ts': ts,
      'parent': parent,
      'name': name,
      'mime': mime,
      'size': size,
      'enc': enc ?? encFor(size),
      'blob': blob,
      'key': key ?? keyB64(1),
      'sha256': sha256 ?? shaHex(1),
    };

/// Lebender Ordner als JSON-Objekt.
Map<String, Object?> dirJson({
  String id = '33333333333333333333333333333333',
  String parent = '',
  String name = 'Ordner',
  String owner = mem,
}) =>
    <String, Object?>{
      'id': id,
      'kind': 'dir',
      'v': 1,
      'del': false,
      'owner': owner,
      'by': owner,
      'created': tOld,
      'ts': tOld,
      'parent': parent,
      'name': name,
    };

/// Löschmarke einer Datei als JSON-Objekt (mit `blob`).
Map<String, Object?> fileMarkJson({
  String id = '44444444444444444444444444444444',
  String blob = '55555555555555555555555555555555',
}) =>
    <String, Object?>{
      'id': id,
      'kind': 'file',
      'v': 2,
      'del': true,
      'owner': mem,
      'by': mod,
      'created': tOld,
      'ts': tOld + 1,
      'parent': '',
      'blob': blob,
    };

/// Löschmarke eines Ordners als JSON-Objekt.
Map<String, Object?> dirMarkJson({String id = '66666666666666666666666666666666'}) => <String, Object?>{
      'id': id,
      'kind': 'dir',
      'v': 2,
      'del': true,
      'owner': mem,
      'by': mem,
      'created': tOld,
      'ts': tOld + 1,
      'parent': '',
    };

/// Manifest als JSON-Objekt (Reihenfolge der Felder wie in Lösung 4.5).
Map<String, Object?> manifestJson(
  List<Object?> entries, {
  Object? v = 1,
  Object? family = vFamily,
  Object? area = 'shared',
  Object? epoch = 3,
  Object? rev = 17,
}) =>
    <String, Object?>{'v': v, 'family': family, 'area': area, 'epoch': epoch, 'rev': rev, 'entries': entries};

/// UTF-8 von `jsonEncode(value)`.
Uint8List jsonBytes(Object? value) => Uint8List.fromList(utf8.encode(jsonEncode(value)));

/// UTF-8 eines wörtlichen JSON-Texts (für Zahl-Token wie `1.0` oder `1e3`, die `jsonEncode` nicht schreibt).
Uint8List rawJson(String text) => Uint8List.fromList(utf8.encode(text));

/// Felder eines Eintrags als Map (Vergleich ohne `==` auf `StorageItem`).
Map<String, Object?> fieldsOf(StorageItem e) => <String, Object?>{
      'id': e.id,
      'kind': e.kind,
      'v': e.v,
      'del': e.del,
      'owner': e.owner,
      'by': e.by,
      'created': e.created,
      'ts': e.ts,
      'parent': e.parent,
      'name': e.name,
      'mime': e.mime,
      'size': e.size,
      'enc': e.enc,
      'blob': e.blob,
      'key': e.key,
      'sha256': e.sha256,
    };

/// Dekodiert [bytes] im Kontext F, [area], Kopf-Epoche [headerEpoch].
StorageManifest decodeIn(Uint8List bytes, {ManifestArea area = const SharedArea(), int headerEpoch = 3}) =>
    ManifestCodec.decode(bytes, familyId: vFamily, area: area, headerEpoch: headerEpoch);

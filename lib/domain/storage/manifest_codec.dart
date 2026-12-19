/// Codec v1 des Manifests mit Strukturregeln und Zahlregel, dazu die Abwehr von Rückspielung und Gabelung
/// (#715 S1, E-74; Lösung #715, 4.5; `docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitt 5.6.5).
///
/// Reines Dart: läuft gleich auf der VM, unter dart2js und unter Wasm. Fehler tragen nur ihre Art, nie Klartext,
/// Werte oder eine Ursache.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'fnx_format.dart';
import 'storage_area.dart';
import 'storage_format_v1.dart';
import 'storage_item.dart';

/// Fehlerarten beim Dekodieren eines Manifests.
enum ManifestError {
  /// Kein gültiges Manifest v1: kein UTF-8, kein JSON, falsche Struktur, falscher Typ, Wert außerhalb der Grenzen,
  /// doppelte `id` oder ein Eintrag verletzt eine Strukturregel.
  invalid,

  /// `v` ist eine Ganzzahl ungleich 1.
  unsupportedVersion,

  /// `family`, `area` oder `epoch` haben den richtigen Typ, weichen aber vom erwarteten Kontext ab.
  contextMismatch,

  /// Mehr als `StorageFormatV1.maxEntries` Einträge.
  tooLarge,
}

/// Ausnahme von [ManifestCodec.decode] mit genau einer [ManifestError].
///
/// Trägt bewusst keine Ursache und keine Bytes; die Textdarstellung ist genau `ManifestException(<Fehlerart>)`.
final class ManifestException implements Exception {
  /// Ausnahme mit der Fehlerart [error].
  const ManifestException(this.error);

  /// Die erste verletzte Prüfung in der Reihenfolge von [ManifestCodec.decode].
  final ManifestError error;

  @override
  String toString() => 'ManifestException(${error.name})';
}

/// Gesehener Stand eines Manifests: Epoche, Revision und SHA-256 der versiegelten Datei.
///
/// Werttyp ohne `==`; [ManifestGuard.accept] vergleicht die Felder.
final class ManifestSeen {
  /// Stand mit [epoch], [rev] und [sha256] (64 Zeichen `[0-9a-f]`; nicht geprüft).
  const ManifestSeen({required this.epoch, required this.rev, required this.sha256});

  /// Epoche aus dem Kopf.
  final int epoch;

  /// Revision aus dem Manifest.
  final int rev;

  /// SHA-256 der versiegelten Datei.
  final String sha256;

  /// Epoche und Revision, ohne [sha256].
  @override
  String toString() => 'ManifestSeen(epoch $epoch, rev $rev)';
}

/// Abwehr von Rückspielung und Gabelung (FS 5.6.5, „Rücksprung“).
abstract final class ManifestGuard {
  /// `true`, wenn [candidate] nach dem gesehenen Stand [seen] angenommen werden darf; `false` steht für
  /// „rollback“ (Rückspielung oder Gabelung).
  ///
  /// Abgelehnt wird eine kleinere Epoche, eine kleinere Revision (Rückspielung, auch innerhalb derselben Epoche) und
  /// eine gleiche Revision mit anderem Hash (Gabelung, auch bei größerer Epoche). Gleiche Revision mit gleichem Hash
  /// und jede größere Revision bei nicht kleinerer Epoche werden angenommen.
  ///
  /// Grenze: Ohne [seen] (`null`, z. B. ein neues Gerät) wird jeder Stand angenommen; eine zurückgespielte Fassung
  /// fällt dann nicht auf, bis `lastSeen` dauerhaft gespeichert wird. Aufwand O(1).
  static bool accept(ManifestSeen? seen, ManifestSeen candidate) {
    if (seen == null) return true;
    if (candidate.epoch < seen.epoch || candidate.rev < seen.rev) return false;
    return candidate.rev != seen.rev || candidate.sha256 == seen.sha256;
  }
}

/// Kodieren und Dekodieren des Manifests v1 (Klartext der `.fnx`, UTF-8-JSON).
abstract final class ManifestCodec {
  /// Formatversion `v` des Manifests.
  static const int _version = 1;

  /// Puffergröße des UTF-8-Encoders in Byte.
  static const int _encodeBufferSize = 65536;

  /// Schlüssel der obersten Ebene in Kodierreihenfolge.
  static const List<String> _topFields = <String>['v', 'family', 'area', 'epoch', 'rev', 'entries'];

  /// Kodiert [manifest] als kompaktes UTF-8-JSON: oberste Ebene `v, family, area, epoch, rev, entries`, jeder
  /// Eintrag genau mit seinem Feldsatz (`StorageItem.fieldSetFor`) in dieser Reihenfolge.
  ///
  /// Zahlen erscheinen nur als Ganzzahl-Token (ohne `.`, `e`, `E`); einzelne Surrogate werden als `\uXXXX`
  /// geschrieben. Zwei Kodierungen derselben Werte sind byte-gleich. Kodieren prüft nichts: Das Ergebnis ist nur
  /// dann ein gültiges Manifest, wenn jeder Eintrag [StorageItem.hasValidStructure] erfüllt. Aufwand O(n), ohne
  /// Zwischen-String.
  static Uint8List encode(StorageManifest manifest) {
    final top = <String, Object?>{
      'v': _version,
      'family': manifest.family,
      'area': manifest.area.areaLabel,
      'epoch': manifest.epoch,
      'rev': manifest.rev,
      'entries': manifest.entries,
    };
    final out = JsonUtf8Encoder(null, _toEncodable, _encodeBufferSize).convert(top);
    return out is Uint8List ? out : Uint8List.fromList(out);
  }

  /// Dekodiert [bytes] im Kontext [familyId], [area] und [headerEpoch] (Epoche aus dem geprüften Kopf).
  ///
  /// Prüfreihenfolge; die erste Abweichung bestimmt die Fehlerart der [ManifestException]:
  /// 1. strenges UTF-8 und JSON mit einem Objekt auf oberster Ebene, sonst `invalid`;
  /// 2. `v` zuerst, weil eine andere Version eine andere Struktur haben darf: fehlt, keine Zahl, kein ganzzahliger
  ///    Wert oder außerhalb ±(2^53 − 1) → `invalid`; Ganzzahl ungleich 1 → `unsupportedVersion`;
  /// 3. Schlüssel genau `v, family, area, epoch, rev, entries`, sonst `invalid`;
  /// 4. `family` und `area` Zeichenketten, `epoch` Ganzzahl von 1 bis 2 147 483 647, `rev` Ganzzahl von 1 bis 2^52,
  ///    `entries` ein Array, sonst `invalid`;
  /// 5. `family`, Bereichskennung oder `epoch` weichen vom Kontext ab → `contextMismatch`;
  /// 6. mehr als `StorageFormatV1.maxEntries` Einträge → `tooLarge`;
  /// 7. je Eintrag: Objekt, `kind` `"file"` oder `"dir"`, `del` boolesch, Schlüssel genau der Feldsatz,
  ///    Zeichenkettenfelder Zeichenketten, Zahlfelder nach der Zahlregel, dann [StorageItem.hasValidStructure] und
  ///    eindeutige `id`; jeder Verstoß ergibt `invalid` für das ganze Manifest.
  ///
  /// Zahlregel (`StorageFormatV1.readInt`): Eine Zahl gilt, wenn sie endlich und ganzzahlig ist; Gleitkommaformen
  /// wie `1.0`, `1e3` oder bei `ts` und `created` `946684800000.0` und `9.466848e11` werden als Ganzzahl gelesen,
  /// `1.5` oder `946684800000.5` nicht. Bei doppelten Schlüsseln in einem JSON-Objekt gilt der letzte Wert; den
  /// Codec erreichen ab dem Datenteil nur authentisch versiegelte Manifeste.
  ///
  /// Liefert ein Manifest mit dem übergebenen [area]-Objekt. Gefangen wird nur die `FormatException` des Parsers;
  /// andere Fehler (etwa Speicher- oder Stapelfehler) gehen unverändert nach oben. Aufwand O(n).
  static StorageManifest decode(
    Uint8List bytes, {
    required String familyId,
    required ManifestArea area,
    required int headerEpoch,
  }) {
    final top = _parse(bytes);
    _checkVersion(top['v']);
    if (!_hasExactKeys(top, _topFields)) throw const ManifestException(ManifestError.invalid);
    final family = top['family'];
    final label = top['area'];
    final epoch = StorageFormatV1.readInt(top['epoch'], FnxFormat.minManifestEpoch, FnxFormat.maxManifestEpoch);
    final rev = StorageFormatV1.readInt(top['rev'], StorageFormatV1.minRev, StorageFormatV1.maxRev);
    final entries = top['entries'];
    if (family is! String || label is! String || epoch == null || rev == null || entries is! List<Object?>) {
      throw const ManifestException(ManifestError.invalid);
    }
    if (family != familyId || label != area.areaLabel || epoch != headerEpoch) {
      throw const ManifestException(ManifestError.contextMismatch);
    }
    if (entries.length > StorageFormatV1.maxEntries) throw const ManifestException(ManifestError.tooLarge);
    return StorageManifest(family: family, area: area, epoch: epoch, rev: rev, entries: _decodeEntries(entries));
  }

  static Map<String, Object?> _parse(Uint8List bytes) {
    final Object? decoded;
    try {
      decoded = const Utf8Decoder().fuse(const JsonDecoder()).convert(bytes);
    } on FormatException {
      throw const ManifestException(ManifestError.invalid);
    }
    if (decoded is! Map<String, Object?>) throw const ManifestException(ManifestError.invalid);
    return decoded;
  }

  static void _checkVersion(Object? raw) {
    final version = StorageFormatV1.readInt(raw, -storageMaxExactInt, storageMaxExactInt);
    if (version == null) throw const ManifestException(ManifestError.invalid);
    if (version != _version) throw const ManifestException(ManifestError.unsupportedVersion);
  }

  static bool _hasExactKeys(Map<String, Object?> json, List<String> keys) =>
      json.length == keys.length && keys.every(json.containsKey);

  static List<StorageItem> _decodeEntries(List<Object?> raw) {
    final ids = <String>{};
    final out = <StorageItem>[];
    for (final element in raw) {
      final item = _decodeEntry(element);
      if (item == null || !item.hasValidStructure || !ids.add(item.id)) {
        throw const ManifestException(ManifestError.invalid);
      }
      out.add(item);
    }
    return out;
  }

  /// Eintrag aus [raw] oder `null` bei einem Formfehler (kein Objekt, `kind`, `del`, Schlüsselmenge, JSON-Typ).
  /// Bereichsgrenzen prüft danach [StorageItem.hasValidStructure].
  static StorageItem? _decodeEntry(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final kind = _kindOf(raw['kind']);
    final del = raw['del'];
    if (kind == null || del is! bool) return null;
    if (!_hasExactKeys(raw, StorageItem.fieldSetFor(kind, del: del))) return null;
    return _buildEntry(raw, kind, del: del);
  }

  /// Art aus dem JSON-Wert [raw] von `kind`: `"file"` oder `"dir"`, sonst `null`.
  ///
  /// Erst die Typprüfung, dann der Vergleich als Zeichenkette: Mit einem `switch` aus String-Konstanten direkt über
  /// dem Wert vom Typ `Object?` endete das Dekodieren von `"kind": 1` unter Wasm (Chrome) nicht.
  static StorageKind? _kindOf(Object? raw) {
    if (raw is! String) return null;
    return switch (raw) {
      'file' => StorageKind.file,
      'dir' => StorageKind.dir,
      _ => null,
    };
  }

  /// Baut den Eintrag aus [raw] mit geprüfter Schlüsselmenge. Ein Feld des Feldsatzes mit falschem JSON-Typ wird
  /// `null` und fällt damit in [StorageItem.hasValidStructure] (Feldsatz) bzw. hier (Kopffelder) auf.
  static StorageItem? _buildEntry(Map<String, Object?> raw, StorageKind kind, {required bool del}) {
    final id = _entryString(raw, 'id');
    final owner = _entryString(raw, 'owner');
    final by = _entryString(raw, 'by');
    final parent = _entryString(raw, 'parent');
    final v = _entryInt(raw, 'v');
    final created = _entryInt(raw, 'created');
    final ts = _entryInt(raw, 'ts');
    if (id == null || owner == null || by == null || parent == null || v == null || created == null || ts == null) {
      return null;
    }
    return StorageItem(
      id: id,
      kind: kind,
      v: v,
      del: del,
      owner: owner,
      by: by,
      created: created,
      ts: ts,
      parent: parent,
      name: _entryString(raw, 'name'),
      mime: _entryString(raw, 'mime'),
      size: _entryInt(raw, 'size'),
      enc: _entryInt(raw, 'enc'),
      blob: _entryString(raw, 'blob'),
      key: _entryString(raw, 'key'),
      sha256: _entryString(raw, 'sha256'),
    );
  }

  static String? _entryString(Map<String, Object?> raw, String field) {
    final value = raw[field];
    return value is String ? value : null;
  }

  /// Zahlfeld nach der Zahlregel mit der Lesegrenze ±(2^53 − 1); die Bereichsgrenzen prüft
  /// [StorageItem.hasValidStructure].
  static int? _entryInt(Map<String, Object?> raw, String field) =>
      StorageFormatV1.readInt(raw[field], -storageMaxExactInt, storageMaxExactInt);

  static Object? _toEncodable(Object? value) {
    if (value is StorageItem) return _entryJson(value);
    throw JsonUnsupportedObjectError(value);
  }

  /// Eintrag als JSON-Objekt genau mit seinem Feldsatz, in dessen Reihenfolge.
  static Map<String, Object?> _entryJson(StorageItem item) {
    final values = <String, Object?>{
      'id': item.id,
      'kind': item.kind.name,
      'v': item.v,
      'del': item.del,
      'owner': item.owner,
      'by': item.by,
      'created': item.created,
      'ts': item.ts,
      'parent': item.parent,
      'name': item.name,
      'mime': item.mime,
      'size': item.size,
      'enc': item.enc,
      'blob': item.blob,
      'key': item.key,
      'sha256': item.sha256,
    };
    return <String, Object?>{
      for (final field in StorageItem.fieldSetFor(item.kind, del: item.del)) field: values[field],
    };
  }
}

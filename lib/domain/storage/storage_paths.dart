/// Pfade des Familienspeichers in Nextcloud (#715 S1, E-74; Lösung #715, 5.6).
///
/// Pfade entstehen nur aus geprüften Teilen: `root` nach [StoragePaths.isValidRoot], IDs nach
/// `StorageFormatV1.isId`. Ein Pfadsprung (`..`, führender `/`, `\`) ist damit nicht darstellbar.
library;

import 'storage_area.dart';
import 'storage_format_v1.dart';

/// Pfadbauer für eine Familie unter einem Wurzelordner.
///
/// Zulässige Formen: `root` aus 1 bis 4 Segmenten, getrennt durch `/`; jedes Segment hat 1 bis 64 Zeichen, das erste
/// aus `[A-Za-z0-9]`, die übrigen aus `[A-Za-z0-9._-]`. Jede ID (Familie, Person, Blob) hat genau 32 Zeichen
/// `[0-9a-f]`. Jeder Verstoß wirft [ArgumentError] mit fester Meldung ohne den Wert; dann entsteht weder ein
/// [StoragePaths] noch ein Pfad. Aufwand je Pfad O(1) (Längen begrenzt).
final class StoragePaths {
  /// Pfadbauer unter [root] (Standard [defaultRoot]) für die Familie [familyId].
  ///
  /// Wirft [ArgumentError], wenn [root] nicht [isValidRoot] erfüllt oder [familyId] keine ID ist.
  StoragePaths({String root = defaultRoot, required String familyId})
      : root = _checkedRoot(root),
        familyId = _checkedId(familyId, 'familyId');

  /// Standard-Wurzelordner.
  static const String defaultRoot = 'FamilyNexus';

  /// Höchstzahl der Segmente von `root`.
  static const int _maxRootSegments = 4;

  /// Größte Länge eines Segments von `root`.
  static const int _maxSegmentLength = 64;

  /// Geprüfter Wurzelordner.
  final String root;

  /// Geprüfte Familien-ID.
  final String familyId;

  /// `true`, wenn [root] eine zulässige Form hat (siehe [StoragePaths]); sonst `false`, ohne Ausnahme. O(Länge).
  static bool isValidRoot(String root) {
    if (root.isEmpty) return false;
    final segments = root.split('/');
    return segments.length <= _maxRootSegments && segments.every(_isValidSegment);
  }

  /// Ordner der Familie: `<root>/<familyId>`.
  String get familyDir => '$root/$familyId';

  /// Ordner des gemeinsamen Bereichs.
  String get sharedDir => '$familyDir/shared';

  /// Blob-Ordner des gemeinsamen Bereichs.
  String get sharedBlobsDir => '$sharedDir/blobs';

  /// Manifest des gemeinsamen Bereichs.
  String get sharedManifest => '$sharedDir/manifest.fnx';

  /// Ordner aller privaten Bereiche.
  String get privateRootDir => '$familyDir/private';

  /// Ordner aller Anhänge.
  String get attachmentsRootDir => '$familyDir/attachments';

  /// Inhalt [blobId] im gemeinsamen Bereich. Wirft [ArgumentError] bei ungültiger ID.
  String sharedBlob(String blobId) => '$sharedBlobsDir/${_checkedId(blobId, 'blobId')}.fnx';

  /// Privater Bereich der Person [personId]. Wirft [ArgumentError] bei ungültiger ID.
  String privateDir(String personId) => '$privateRootDir/${_checkedId(personId, 'personId')}';

  /// Blob-Ordner des privaten Bereichs der Person [personId]. Wirft [ArgumentError] bei ungültiger ID.
  String privateBlobsDir(String personId) => '${privateDir(personId)}/blobs';

  /// Manifest des privaten Bereichs der Person [personId]. Wirft [ArgumentError] bei ungültiger ID.
  String privateManifest(String personId) => '${privateDir(personId)}/manifest.fnx';

  /// Inhalt [blobId] im privaten Bereich der Person [personId]. Wirft [ArgumentError] bei ungültiger ID.
  String privateBlob(String personId, String blobId) =>
      '${privateBlobsDir(personId)}/${_checkedId(blobId, 'blobId')}.fnx';

  /// Anhangsordner der Person [personId]. Wirft [ArgumentError] bei ungültiger ID.
  String attachmentsDir(String personId) => '$attachmentsRootDir/${_checkedId(personId, 'personId')}';

  /// Anhang [blobId] der Person [personId]. Wirft [ArgumentError] bei ungültiger ID.
  String attachment(String personId, String blobId) =>
      '${attachmentsDir(personId)}/${_checkedId(blobId, 'blobId')}.fnx';

  /// Manifest des Bereichs [area]; einziger Weg für den Datenteil, Manifestpfade zu bauen.
  String manifestFor(ManifestArea area) => switch (area) {
        SharedArea() => sharedManifest,
        PrivateArea(:final personId) => privateManifest(personId),
      };

  /// Inhalt [blobId] im Bereich [area]; einziger Weg für den Datenteil, Inhaltspfade zu bauen. Wirft
  /// [ArgumentError] bei ungültiger ID.
  String blobFor(StorageArea area, String blobId) => switch (area) {
        SharedArea() => sharedBlob(blobId),
        PrivateArea(:final personId) => privateBlob(personId, blobId),
        AttachmentArea(:final personId) => attachment(personId, blobId),
      };

  static String _checkedRoot(String root) {
    if (!isValidRoot(root)) {
      throw ArgumentError('1 bis 4 Segmente zu 1 bis 64 Zeichen [A-Za-z0-9._-] erwartet', 'root');
    }
    return root;
  }

  static String _checkedId(String id, String name) {
    if (!StorageFormatV1.isId(id)) throw ArgumentError('genau 32 Zeichen [0-9a-f] erwartet', name);
    return id;
  }

  /// Segment mit 1 bis [_maxSegmentLength] Zeichen, erstes aus `[A-Za-z0-9]`, übrige aus `[A-Za-z0-9._-]`.
  static bool _isValidSegment(String segment) {
    if (segment.isEmpty || segment.length > _maxSegmentLength) return false;
    for (var i = 0; i < segment.length; i++) {
      if (!_isSegmentUnit(segment.codeUnitAt(i), first: i == 0)) return false;
    }
    return true;
  }

  /// Eine Code-Unit eines Segments; `.`, `_` und `-` nur nach dem ersten Zeichen.
  static bool _isSegmentUnit(int unit, {required bool first}) {
    final isAlphanumeric =
        (unit >= 0x30 && unit <= 0x39) || (unit >= 0x41 && unit <= 0x5a) || (unit >= 0x61 && unit <= 0x7a);
    if (isAlphanumeric) return true;
    return !first && (unit == 0x2e || unit == 0x5f || unit == 0x2d);
  }
}

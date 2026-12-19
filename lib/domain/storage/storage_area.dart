/// Bereiche des Familienspeichers in schlanker Form (#715 S1, D-4, Q-01): Bereichsart-Byte im Kopf der `.fnx`
/// und Bereichskennung im Kontext C der AAD (`docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitte 5.6.1 und 5.6.2).
///
/// Die übrigen Teile der Bereichsdomäne stehen in den übrigen Dateien von `lib/domain/storage/`; ein Schlüsselring je Bereich ist `StorageKeyRing` (#715 S1).
library;

import 'storage_format_v1.dart';

/// Ein Bereich des Familienspeichers: gemeinsam, privat je Person oder Anhänge je Person.
///
/// Versiegelt mit genau drei Unterarten, damit ein `switch` darüber erschöpfend ist. Kein `==` und kein eigenes
/// `toString()`: Kein Aufrufer im Speicherformat v1 braucht sie.
sealed class StorageArea {
  const StorageArea._();

  /// Bereichsart im Kopf der `.fnx` (Offset 6): `0x01` gemeinsam, `0x02` privat, `0x03` Anhänge.
  int get kindByte;

  /// Bereichskennung im Kontext C: `shared`, `private:<personId>` bzw. `attachments:<personId>` (5.6.1).
  String get areaLabel;
}

/// Ein Bereich mit Manifest: nur gemeinsam oder privat. Anhänge haben kein Manifest (5.6.6), darum nehmen
/// `openManifest` und `sealManifest` nur diesen Typ an.
sealed class ManifestArea implements StorageArea {}

/// Der gemeinsame Bereich der Familie.
final class SharedArea extends StorageArea implements ManifestArea {
  /// Der gemeinsame Bereich hat keine weiteren Angaben.
  const SharedArea() : super._();

  @override
  int get kindByte => 0x01;

  @override
  String get areaLabel => 'shared';
}

/// Der private Bereich einer Person.
final class PrivateArea extends StorageArea implements ManifestArea {
  /// Privater Bereich der Person [personId].
  ///
  /// Wirft [ArgumentError], wenn [personId] nicht genau 32 Zeichen aus `[0-9a-f]` hat (5.6.1); es entsteht dann
  /// kein Bereich. Die Meldung nennt den Wert nicht.
  PrivateArea(String personId)
      : personId = _checkedPersonId(personId),
        super._();

  /// ID der Person, genau 32 Zeichen aus `[0-9a-f]`.
  final String personId;

  @override
  int get kindByte => 0x02;

  @override
  String get areaLabel => 'private:$personId';
}

/// Der Anhangsbereich einer Person (ohne Manifest).
final class AttachmentArea extends StorageArea {
  /// Anhangsbereich der Person [personId].
  ///
  /// Wirft [ArgumentError] wie [PrivateArea.new].
  AttachmentArea(String personId)
      : personId = _checkedPersonId(personId),
        super._();

  /// ID der Person, genau 32 Zeichen aus `[0-9a-f]`.
  final String personId;

  @override
  int get kindByte => 0x03;

  @override
  String get areaLabel => 'attachments:$personId';
}

String _checkedPersonId(String personId) {
  if (!StorageFormatV1.isId(personId)) {
    throw ArgumentError('genau 32 Zeichen [0-9a-f] erwartet', 'personId');
  }
  return personId;
}

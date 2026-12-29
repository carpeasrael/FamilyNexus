import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../core/app_log.dart';
import '../../domain/attachment_policy.dart';
import '../../domain/avatar_photo_processing.dart';

class PickedFile {
  const PickedFile({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;
}

/// Dateiauswahl und -speicherung über die Systemdialoge (Storage Access
/// Framework; keine Speicherberechtigung nötig). Plattform-Plugin nur hier.
abstract class FileAccess {
  /// `null` = abgebrochen. Wirft [FileTooLargeException] vor dem Einlesen, wenn
  /// die Datei größer als [maxBytes] ist.
  Future<PickedFile?> pickFile({int maxBytes = AttachmentPolicy.maxBytes});

  /// Wählt ein Bild für das Avatar-Foto (#434) oder das Bon-Foto (#311): Fotobibliothek bzw. Bilddialog des Systems, auf dem
  /// iPhone in gängiger Fassung angefordert (JPEG statt HEIC, #704). `null` = abgebrochen. Wirft
  /// [FileTooLargeException] vor dem Einlesen, wenn die Datei größer als [AvatarPhotoProcessing.maxInputBytes] ist. Das Format
  /// prüft erst die Bildaufbereitung.
  Future<PickedFile?> pickImage();

  /// Wählt ein Foto für den Chat (#626): Foto-Auswahl des Systems, die App bekommt nur das gewählte Bild und braucht keine
  /// Berechtigung für die Fotobibliothek. `null` = abgebrochen. Wirft [FileTooLargeException] vor dem Einlesen, wenn die
  /// Datei größer als [AttachmentPolicy.maxBytes] ist. Metadaten sind noch enthalten (siehe `PhotoMetadata`).
  Future<PickedFile?> pickPhoto();

  /// `true` = gespeichert, `false` = im Dialog abgebrochen.
  Future<bool> saveFile({required String name, required Uint8List bytes, required String mimeType});

  /// Entfernt Klartext-Kopien, die die Systemdialoge im temporären Ordner hinterlassen (#141). Wirft nie.
  Future<void> clearTemporary();
}

class FileTooLargeException implements Exception {
  const FileTooLargeException();
}

class SystemFileAccess implements FileAccess {
  /// Laufende Dialogvorgänge. Statisch, weil Start und Löschen eigene Instanzen bauen. iOS leert mit `clear` den
  /// ganzen temporären Ordner und prüft dabei nicht auf offene Anfragen (`IOSFilePickerHandler.swift`): Solange ein
  /// Vorgang läuft, würde das seine Quelldatei löschen, etwa beim Doppeltipp auf „Als Datei speichern“.
  static int _active = 0;

  /// Führt einen Dialogvorgang aus; der letzte beendete Vorgang räumt auf, auch bei Abbruch und Fehlern.
  Future<T> _guarded<T>(Future<T> Function() op) async {
    _active++;
    try {
      return await op();
    } finally {
      _active--;
      await clearTemporary();
    }
  }

  Future<PickedFile?> _pick(Future<PlatformFile?> Function() dialog, int maxBytes) => _guarded(() async {
        final file = await dialog();
        if (file == null) return null;
        // Browser: kein Dateipfad, `lengthSync` steht dort nicht zur Verfügung.
        final size = kIsWeb ? await file.length() : (file.lengthSync() ?? await file.length());
        if (size == null || size > maxBytes) throw const FileTooLargeException();
        return PickedFile(name: file.name, bytes: await file.readAsBytes());
      });

  @override
  Future<PickedFile?> pickFile({int maxBytes = AttachmentPolicy.maxBytes}) => _pick(FilePicker.pickFile, maxBytes);

  @override
  Future<PickedFile?> pickImage() => _pick(_pickCompatibleImage, AvatarPhotoProcessing.maxInputBytes);

  @override
  Future<PickedFile?> pickPhoto() => _pick(_pickCompatibleImage, AttachmentPolicy.maxBytes);

  /// iPhone-Fotos sind meist HEIC, das weder Chat noch Bildaufbereitung annehmen: `compatible` fordert eine gängige Fassung
  /// an (JPEG). Wirkt nur auf iOS und nur ohne `compressionQuality`.
  static Future<PlatformFile?> _pickCompatibleImage() => FilePicker.pickFile(
        type: FileType.image,
        darwinOptions: const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible),
      );

  @override
  Future<bool> saveFile({required String name, required Uint8List bytes, required String mimeType}) => _guarded(() async {
        final saved = await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: mimeType);
        // Browser: Der Download liefert immer `null`, ein Abbruch ist dort nicht erkennbar.
        return kIsWeb || saved != null;
      });

  @override
  Future<void> clearTemporary() async {
    if (_active > 0) return; // Der letzte Vorgang räumt auf.
    try {
      await FilePicker.clearTemporaryFiles();
    } catch (e) {
      // Aufräumen ist Bestpreis: Es ändert kein Ergebnis und hält weder Start noch Löschen auf.
      AppLog.d('files', 'Temporäre Dateien nicht aufgeräumt (${e.runtimeType})');
    }
  }
}

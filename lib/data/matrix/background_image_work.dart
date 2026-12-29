import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:matrix/matrix.dart';

/// Verkleinert ein Bild im Hintergrund-Isolate (#129); im Web im selben Thread, dort gibt es kein `compute` im Isolate.
/// Das Vorschaubild trägt keine Orts- und Kameradaten des Originals (#705, siehe [resizeImageWithoutMetadata]).
///
/// Bewusst nur die Bildarbeit: Sie ist reines Dart. `NativeImplementationsIsolate` verlegte auch Schlüsselwege in
/// Isolates und bräuchte dort vodozemac.
Future<MatrixImageFileResizedResponse?> resizeImageInBackground(MatrixImageFileResizeArguments args) =>
    compute(resizeImageWithoutMetadata, args);

/// Vorschaubild wie das SDK, aber ohne EXIF (Ort, Kamera, eingebettetes Vorschaubild) und ohne PNG-Textblöcke (#705, E-19).
/// Das Farbprofil bleibt, sonst stimmten die Farben nicht. Ohne solche Angaben ist es Byte für Byte das des SDK.
///
/// Wirft, wenn sich ein Bild nicht lesen lässt oder sein Kopf nicht stimmt; das SDK sendet dann ohne Vorschaubild.
MatrixImageFileResizedResponse? resizeImageWithoutMetadata(MatrixImageFileResizeArguments args) {
  final sdk = MatrixImageFile.resizeImplementation(args);
  if (sdk == null) return null;
  // Über 64 KiB schreibt `package:image` im JPEG eine falsche EXIF-Länge und läse danach womöglich ein eingebettetes Bild.
  if (!_jpegHeadIntact(sdk.bytes)) throw StateError('Vorschaubild widersprüchlich');
  final thumbnail = img.decodeImage(sdk.bytes);
  if (thumbnail == null) throw StateError('Vorschaubild nicht lesbar');
  if (!thumbnail.frames.any(_carriesMetadata) && !_mentionsExif(sdk.bytes)) return sdk;
  for (final frame in thumbnail.frames) {
    frame
      ..exif = img.ExifData()
      ..textData = null;
  }
  final clean = img.encodeNamedImage(args.fileName, thumbnail);
  if (clean == null) return null;
  return MatrixImageFileResizedResponse(
    bytes: clean,
    width: sdk.width,
    height: sdk.height,
    originalWidth: sdk.originalWidth,
    originalHeight: sdk.originalHeight,
    mimeType: sdk.mimeType,
    blurhash: sdk.blurhash,
  );
}

bool _carriesMetadata(img.Image frame) => (frame.hasExif && !frame.exif.isEmpty) || (frame.textData?.isNotEmpty ?? false);

/// Kennung eines EXIF-Blocks in JPEG (`Exif`, zwei Nullbytes) oder WebP (`EXIF`), auch wenn ihn `package:image` als leer
/// liest. Ein Zufallstreffer in Bilddaten kostet nur ein Neukodieren.
bool _mentionsExif(Uint8List b) {
  for (var i = 0; i + 4 <= b.length; i++) {
    if (b[i] != 0x45) continue;
    if (b[i + 1] == 0x58 && b[i + 2] == 0x49 && b[i + 3] == 0x46) return true;
    if (i + 6 <= b.length && b[i + 1] == 0x78 && b[i + 2] == 0x69 && b[i + 3] == 0x66 && b[i + 4] == 0 && b[i + 5] == 0) return true;
  }
  return false;
}

/// `package:image` schreibt SOI, `APP0` (bis Byte 20), EXIF (`APP1`), höchstens ein Farbprofil (`APP2`), dann `DQT`. Das
/// echte `DQT` ist das letzte im Bild, in den Bilddaten kommt `FF DB` nicht vor: Führt die EXIF-Länge nicht genau dorthin,
/// ist sie falsch. Ohne EXIF und für andere Formate `true`.
bool _jpegHeadIntact(Uint8List b) {
  bool marker(int at, int second) => at + 4 <= b.length && b[at] == 0xFF && b[at + 1] == second;
  int next(int at) => at + 2 + (b[at + 2] << 8 | b[at + 3]);
  if (!marker(0, 0xD8) || !marker(20, 0xE1)) return true;
  var dqt = b.length - 4;
  while (dqt > 0 && !(marker(dqt, 0xDB) && b[dqt + 2] == 0 && b[dqt + 3] == 0x84)) {
    dqt--;
  }
  var at = next(20);
  if (marker(at, 0xE2)) at = next(at);
  return at == dqt;
}

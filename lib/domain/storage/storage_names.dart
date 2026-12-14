/// Eingefrorene Namens- und Typregeln des Speicherformats v1 (#715, E-74; `docs/NEXTCLOUD_FAMILIENSPEICHER.md`,
/// Abschnitt 5.6.5, Namensregel, und Abweichung 5.6.7 Punkt 9).
///
/// Die Regeln sind Kopien des Stands von `AttachmentPolicy` am 11.12.2026 als Literale, ohne Import: Die lebende
/// Regel darf sich ändern, ohne dass gespeicherte Namen ungültig werden. Spätere Verschärfungen übernimmt nur die
/// Schreibseite, und nur ausdrücklich über [WriteRules].
library;

/// Namensregel v1.
abstract final class StorageNames {
  /// Eingefrorene Zeichenliste aus Schritt 2 (Steuerzeichen, `<>:"|?*`, unsichtbare und richtungsändernde Zeichen).
  /// Nur eine Zeichenklasse ohne Quantoren, also kein ReDoS.
  static final RegExp _frozen = RegExp(
    '[\\x00-\\x1F\\x7F-\\x9F<>:"|?*\\u061C\\u200B-\\u200F\\u202A-\\u202E\\u2060-\\u2064\\u2066-\\u2069\\uFEFF]',
  );

  static const int _dot = 0x2e;
  static const int _underscore = 0x5f;
  static const int _maxExtensionLength = 10;

  /// Größte Namenslänge in UTF-16-Einheiten, gleich `StorageFormatV1.maxNameLength`; als eigenes Literal, weil die
  /// Namensregel für sich eingefroren ist.
  static const int _maxLength = 100;

  /// Normalisiert einen Dateinamen [raw] nach der Regel v1 (5.6.5, Namensregel; hier in Schritte 1 bis 5 gegliedert):
  /// 1. letztes Segment nach `/` oder `\`;
  /// 2. Zeichen der eingefrorenen Liste und einzelne Surrogate werden `_`;
  /// 3. führende Punkte und Leerraum sowie abschließender Leerraum entfallen (Leerraum wie bei `String.trim`);
  /// 4. über 100 UTF-16-Einheiten wird gekürzt, eine Endung bis 10 Zeichen bleibt, ein Surrogatpaar wird nie
  ///    getrennt; danach Schritt 3 erneut;
  /// 5. das Ergebnis darf leer sein (beim Schreiben ungültig).
  ///
  /// Das Ergebnis ist ein Fixpunkt, hat höchstens 100 Einheiten und übersteht JSON und UTF-8 unverändert. Die
  /// Laufzeit ist linear in der Länge von [raw]: Schritt 3 ist ein Durchlauf mit Indizes statt der wörtlichen
  /// Schleife „trimmen, bis sich nichts ändert“ (gleiches Ergebnis), und kein Schritt verkettet zeichenweise.
  static String normalizeV1(String raw) {
    final name = _withoutLoneSurrogates(_lastSegment(raw).replaceAll(_frozen, '_'));
    final trimmed = _trimEdges(name);
    if (trimmed.length <= _maxLength) return trimmed;
    return _trimEdges(_shorten(trimmed));
  }

  static String _lastSegment(String raw) {
    final slash = raw.lastIndexOf('/');
    final backslash = raw.lastIndexOf(r'\');
    final cut = slash > backslash ? slash : backslash;
    return cut < 0 ? raw : raw.substring(cut + 1);
  }

  /// Ein hohes Surrogat direkt vor einem niedrigen bleibt stehen, jedes andere Surrogat wird `_`.
  static String _withoutLoneSurrogates(String s) {
    StringBuffer? out;
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (_isHighSurrogate(c) && i + 1 < s.length && _isLowSurrogate(s.codeUnitAt(i + 1))) {
        out?.writeCharCode(c);
        out?.writeCharCode(s.codeUnitAt(i + 1));
        i++;
        continue;
      }
      final lone = _isHighSurrogate(c) || _isLowSurrogate(c);
      if (lone && out == null) out = StringBuffer(s.substring(0, i));
      out?.writeCharCode(lone ? _underscore : c);
    }
    return out?.toString() ?? s;
  }

  /// Schritt 3 in einem Durchlauf: vorn Punkte und Leerraum, hinten Leerraum.
  static String _trimEdges(String s) {
    var start = 0;
    while (start < s.length && (s.codeUnitAt(start) == _dot || _isSpace(s.codeUnitAt(start)))) {
      start++;
    }
    var end = s.length;
    while (end > start && _isSpace(s.codeUnitAt(end - 1))) {
      end--;
    }
    return start == 0 && end == s.length ? s : s.substring(start, end);
  }

  /// Schritt 4: auf 100 Einheiten kürzen, Endung (Punkt nicht am Anfang, höchstens 10 Zeichen) erhalten.
  static String _shorten(String s) {
    final dot = s.lastIndexOf('.');
    final extension = dot > 0 && s.length - dot <= _maxExtensionLength ? s.substring(dot) : '';
    var cut = _maxLength - extension.length;
    if (_isHighSurrogate(s.codeUnitAt(cut - 1))) cut--;
    return s.substring(0, cut) + extension;
  }

  /// Leerraum genau wie bei `String.trim` der Plattform; schnelle Antwort für ASCII.
  static bool _isSpace(int c) {
    if (c == 0x20 || (c >= 0x09 && c <= 0x0d)) return true;
    if (c < 0x80) return false;
    return String.fromCharCode(c).trim().isEmpty;
  }

  static bool _isHighSurrogate(int c) => c >= 0xd800 && c <= 0xdbff;

  static bool _isLowSurrogate(int c) => c >= 0xdc00 && c <= 0xdfff;
}

/// Eingefrorene Zuordnung Dateiendung → MIME-Typ v1.
abstract final class StorageTypesV1 {
  /// Genau 15 Paare, Stand `attachment_policy.dart` am 11.12.2026.
  static const Map<String, String> byExtension = <String, String>{
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'pdf': 'application/pdf',
    'txt': 'text/plain',
    'csv': 'text/csv',
    'ics': 'text/calendar',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  };

  /// MIME-Typ zur Endung von [fileName] (A-04): Endung nach dem letzten Punkt, ohne Unterscheidung von Groß- und
  /// Kleinschreibung. Gibt `null` zurück ohne Punkt, mit Punkt am Ende oder bei einer Endung außerhalb der Liste.
  static String? mimeForName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return null;
    return byExtension[fileName.substring(dot + 1).toLowerCase()];
  }
}

/// Namensregel beim Schreiben: Rohname → gespeicherter Name.
typedef StorageNameRule = String Function(String raw);

/// Typregel beim Schreiben: Dateiname → MIME-Typ oder `null` (nicht erlaubt).
typedef StorageTypeRule = String? Function(String fileName);

/// Regeln, mit denen die Schreibseite neue Einträge prüft. Standard ist die eingefrorene Fassung v1; eine spätere,
/// verschärfte Fassung wird ausdrücklich übergeben und gilt nur für neue Einträge.
final class WriteRules {
  /// Regeln mit [name] und [type], standardmäßig [StorageNames.normalizeV1] und [StorageTypesV1.mimeForName].
  const WriteRules({this.name = StorageNames.normalizeV1, this.type = StorageTypesV1.mimeForName});

  /// Namensregel.
  final StorageNameRule name;

  /// Typregel.
  final StorageTypeRule type;
}

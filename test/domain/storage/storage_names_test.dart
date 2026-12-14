import 'dart:convert';
import 'dart:math';

import 'package:family_nexus/domain/storage/storage_names.dart';
import 'package:flutter_test/flutter_test.dart';

// #715 S1-AC8 (Teil Namen): `StorageNames.normalizeV1` (Fassung 4, 5.6), `StorageTypesV1` und `WriteRules`, eingefroren.
// Browserfähig (ohne `dart:io`); Chrome-Läufe empfohlen, nicht Pflicht.

/// Zeichen der eingefrorenen Liste aus Schritt 2 von 5.6 (Stand `attachment_policy.dart:48` am 11.12.2026).
final RegExp _frozen = RegExp(
  '[\\x00-\\x1F\\x7F-\\x9F<>:"|?*\\u061C\\u200B-\\u200F\\u202A-\\u202E\\u2060-\\u2064\\u2066-\\u2069\\uFEFF]',
);

/// Zeichen aus dem Codepunkt; unsichtbare und richtungsändernde Zeichen stehen so nicht wörtlich im Quelltext.
String _c(int codeUnit) => String.fromCharCode(codeUnit);

/// Einzelne Surrogate (ohne Partner) in [s].
bool _hasLoneSurrogate(String s) {
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 0xD800 && c <= 0xDBFF) {
      if (i + 1 < s.length && s.codeUnitAt(i + 1) >= 0xDC00 && s.codeUnitAt(i + 1) <= 0xDFFF) {
        i++;
        continue;
      }
      return true;
    }
    if (c >= 0xDC00 && c <= 0xDFFF) return true;
  }
  return false;
}

/// Verstöße eines Ergebnisses [r] gegen die Eigenschaften aus 5.6 (AC-018, AC-019).
List<String> _violations(String r) => <String>[
      if (StorageNames.normalizeV1(r) != r) 'kein Fixpunkt',
      if (r.length > 100) 'länger als 100 UTF-16-Einheiten (${r.length})',
      if (jsonDecode(jsonEncode(r)) != r) 'JSON-Rundlauf ändert den Wert',
      if (utf8.decode(utf8.encode(r)) != r) 'UTF-8-Rundlauf ändert den Wert',
      if (_frozen.hasMatch(r)) 'Zeichen der eingefrorenen Liste',
      if (_hasLoneSurrogate(r)) 'einzelnes Surrogat',
      if (r.trim() != r) 'Leerraum am Rand',
      if (r.startsWith('.')) 'beginnt mit Punkt',
      if (r.contains('/') || r.contains(r'\')) 'Pfadtrenner',
    ];

void main() {
  group('AC-018 S1-AC8: normalizeV1, Grenzfälle (5.6)', () {
    final cases = <(String, String, String, int)>[
      // (Beschreibung, Eingabe, Ergebnis, UTF-16-Einheiten)
      ("'a'*99 + ' b'", '${'a' * 99} b', 'a' * 99, 99),
      ("'a'*99 + ' '", '${'a' * 99} ', 'a' * 99, 99),
      ("'. .x'", '. .x', 'x', 1),
      ("'..'", '..', '', 0),
      ("'a'*98 + '😀b'", '${'a' * 98}😀b', '${'a' * 98}😀', 100),
      ("'a'*99 + '😀' (Paar nicht getrennt)", '${'a' * 99}😀', 'a' * 99, 99),
      (r"'\uD800'", '\uD800', '_', 1),
      (r"'\uDC00'", '\uDC00', '_', 1),
      ("'x'*95 + ' '*10 + '.pdf'", '${'x' * 95}${' ' * 10}.pdf', '${'x' * 95} .pdf', 100),
      (r"'dir/sub\\file.txt'", r'dir/sub\file.txt', 'file.txt', 8),
      ("'a\\u202Eb.pdf'", 'a${_c(0x202E)}b.pdf', 'a_b.pdf', 7),
    ];
    for (final (label, input, expected, units) in cases) {
      test('AC-018 S1-AC8: $label ergibt $units Einheiten, Fixpunkt, JSON und UTF-8 unverändert', () {
        final r = StorageNames.normalizeV1(input);
        expect(r, expected);
        expect(r.length, units);
        expect(_violations(r), isEmpty);
      });
    }

    // Regressionsschutz der Linearität (Entwurf, `normalizeV1` O(m), STD-PERF-02): Eingaben mit >= 10^6 UTF-16-Einheiten.
    // Die wörtliche Schleife aus 5.6 Schritt 3 wäre bei `'. . . .'` quadratisch, ebenso ein Zusammenbau mit `+=` je
    // Zeichen in Schritt 2. Eine quadratische Umsetzung (≈ m²/2 = 5·10^11 kopierte Einheiten) scheitert am
    // Standard-Timeout des Tests, die lineare braucht Millisekunden, auch unter Chrome (reine String-Operationen,
    // ein `replaceAll` ohne Quantoren). Bewusst keine eigene Zeitschranke und kein verlängertes Timeout (STD-TEST-04).
    // Erwartung Schritt 2 (Lösung Fassung 4, 5.6 Schritt 2; Entwurf „normalizeV1 linear“ 2 und 4): jedes `<` bzw. jedes
    // einzelne Surrogat wird `_`; Schritt 3 entfernt nichts; Schritt 4 kürzt ohne Punkt (keine Endung) auf 100 Einheiten.
    test('AC-018 S1-AC8: lange Eingaben (>= 10^6 Einheiten) in Standardzeit, Schritte 2 bis 4 linear', () {
      final dots = '${'. ' * 500000}x';
      expect(dots.length, 1000001);
      expect(StorageNames.normalizeV1(dots), 'x', reason: "'. ' * 500000 + 'x' (Schritt 3, Präfix)");
      expect(StorageNames.normalizeV1('x${' ' * 1000000}'), 'x', reason: "'x' + ' ' * 1000000 (Schritt 3, Suffix)");
      expect(StorageNames.normalizeV1('a' * 1000000), 'a' * 100, reason: "'a' * 1000000 (Schritt 4)");
      expect(StorageNames.normalizeV1('<' * 1000000), '_' * 100, reason: "'<' * 1000000 (Schritt 2, Liste)");
      expect(
        StorageNames.normalizeV1('\uD800' * 1000000),
        '_' * 100,
        reason: r"'\uD800' * 1000000 (Schritt 2, einzelne Surrogate)",
      );
    });
  });

  group('AC-019 S1-AC8: normalizeV1, Eigenschaften über 10 000 Zufallsfälle mit fester Saat', () {
    test('AC-019 S1-AC8: Fixpunkt, ≤ 100 Einheiten, JSON/UTF-8, keine verbotenen Zeichen, Rand sauber; 0 Verstöße', () {
      final alphabet = <String>[
        for (var c = 0x61; c <= 0x7A; c++) String.fromCharCode(c),
        'ä',
        '€',
        ' ',
        '.',
        '/',
        r'\',
        ...'<>:"|?*'.split(''),
        '\u0000',
        '\u001F',
        '\u007F',
        '\u009F',
        ...<int>[0x061C, 0x200B, 0x202E, 0x2066, 0xFEFF].map(_c),
        '\uD800',
        '\uDBFF',
        '\uDC00',
        '\uDFFF',
        '😀',
        // Zusätzlicher Leerraum, den `trim` entfernt, und weitere Zeichen der Liste.
        '\t',
        '\n',
        ...<int>[0x00A0, 0x3000, 0x200F, 0x202A, 0x2060, 0x2064, 0x2069].map(_c),
      ];
      final random = Random(715);
      var violations = 0;
      final examples = <String>[];
      for (var n = 0; n < 10000; n++) {
        final target = random.nextInt(131); // 0 bis 130 UTF-16-Einheiten
        final b = StringBuffer();
        while (b.length < target) {
          final t = alphabet[random.nextInt(alphabet.length)];
          if (b.length + t.length > target) continue;
          b.write(t);
        }
        final input = b.toString();
        final r = StorageNames.normalizeV1(input);
        final v = _violations(r);
        if (v.isEmpty) continue;
        violations++;
        if (examples.length < 5) examples.add('${jsonEncode(input)} → ${jsonEncode(r)}: $v');
      }
      expect(violations, 0, reason: examples.join('\n'));
    });
  });

  group('AC-020 S1-AC8: StorageTypesV1 und WriteRules, eingefroren', () {
    const frozen = <String, String>{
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

    test('AC-020 S1-AC8: genau diese 15 Paare', () {
      expect(StorageTypesV1.byExtension, frozen);
      expect(StorageTypesV1.byExtension, hasLength(15));
    });

    test('AC-020 S1-AC8: Nachschlagen nach A-04 (letzter Punkt, ohne Groß-/Kleinschreibung, sonst null)', () {
      const cases = <String, String?>{
        'Bericht.pdf': 'application/pdf',
        'FOTO.JPG': 'image/jpeg',
        'archiv.tar.Docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        '.pdf': 'application/pdf',
        'termine.ics': 'text/calendar',
        'pdf': null,
        'datei.': null,
        '': null,
        'programm.exe': null,
        'bild.svg': null,
        'notiz.pdf.exe': null,
      };
      cases.forEach((name, mime) {
        expect(StorageTypesV1.mimeForName(name), mime, reason: jsonEncode(name));
      });
    });

    test('AC-020 S1-AC8: jede eingefrorene Endung ergibt über mimeForName ihren Typ', () {
      frozen.forEach((ext, mime) {
        expect(StorageTypesV1.mimeForName('a.$ext'), mime, reason: ext);
        expect(StorageTypesV1.mimeForName('a.${ext.toUpperCase()}'), mime, reason: ext.toUpperCase());
      });
    });

    test('AC-020 S1-AC8: die Standard-WriteRules verwenden normalizeV1 und StorageTypesV1', () {
      const rules = WriteRules();
      expect(rules.name, StorageNames.normalizeV1);
      expect(rules.type, StorageTypesV1.mimeForName);
      for (final raw in <String>['a/b.pdf', '. .x', '${'x' * 95}${' ' * 10}.pdf', 'a${_c(0x202E)}b.pdf', '']) {
        expect(rules.name(raw), StorageNames.normalizeV1(raw), reason: jsonEncode(raw));
      }
      for (final name in <String>['a.pdf', 'b.DOCX', 'c.exe', 'd', 'e.']) {
        expect(rules.type(name), StorageTypesV1.mimeForName(name), reason: name);
      }
    });
  });
}

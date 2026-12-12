import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #349 (A11): Prüft die Überschriften des Play-Bilderpakets aus `play_captions.json` und, dass die
/// Aufnahmen aus erfundenen Daten stammen. Die Bilddateien liegen seit #709 nur lokal beim Herausgeber; ihre Prüfung
/// (Dateien und Format) ist mit ihnen entfallen (E-116). Nur dart:io und dart:convert.
const _expected = <String>[
  '01-kalender.png',
  '02-chat.png',
  '03-einkauf.png',
  '04-datenschutz.png',
  '05-heute.png',
  '06-einzelchat.png',
  '07-familie.png',
];

List<Map<String, dynamic>> _shots() {
  final json = jsonDecode(File('tool/preview/play_captions.json').readAsStringSync()) as Map<String, dynamic>;
  return (json['shots'] as List<dynamic>).cast<Map<String, dynamic>>();
}

void main() {
  test('#349 die Reihenfolge beginnt mit den vier Funktionen des Issues (AC-010)', () {
    expect(_expected.take(4).map((n) => n.substring(3, n.length - 4)), <String>['kalender', 'chat', 'einkauf', 'datenschutz']);
  });

  group('#349 Überschriften (tool/preview/play_captions.json)', () {
    final shots = _shots();
    test('Motive, Reihenfolge und Dateinamen passen zu den Dateien', () {
      expect(<String>[for (var i = 0; i < shots.length; i++) '${(i + 1).toString().padLeft(2, '0')}-${shots[i]['name']}.png'], _expected);
      expect(shots.map((s) => s['raw']), <String>['2-kalender', '3-chat', '5-einkauf', '7-datenschutz', '1-heute', '4-einzelchat', '6-familie']);
    });

    final price = RegExp(r'[€$£]|\b(free|gratis|kostenlos|price|preis|euro|usd)\b', caseSensitive: false);
    final url = RegExp(r'http|www|\.com|\.de|\.org|://', caseSensitive: false);
    final award = RegExp(r'\bbest(e|en|er|es)?\b|#\s?1|award|auszeichnung|preisgekr|nummer 1|number one|\btop\b|führend|leading|world|weltweit|einzigartig|unique|schnell(er|e|ste|sten)?\b|fast(er|est)?\b|am sichersten|most secure|100\s?%|sekunden|seconds', caseSensitive: false);
    // Britische Formen aus dem früheren Store-Wortlisten-Test (store_wording_test.dart). Gegenüber wording_test.dart
    // fehlt „at the weekend“, dafür kommen „defence“ und „ticks“/„ticked“ hinzu.
    final british = RegExp(r'colour|synchronis|cancell|licence|authoris|organis|behaviour|centre|whilst|amongst|defence|\btick(s|ed)?\b', caseSensitive: false);
    for (final lang in <String>['de', 'en']) {
      for (final s in shots) {
        final text = s[lang] as String;
        test('„$text“ ($lang): kurz, ohne Preise, URLs, Auszeichnungen, Superlative', () {
          expect(text.trim(), isNotEmpty);
          expect(text.length, lessThanOrEqualTo(40));
          expect(price.hasMatch(text), isFalse, reason: 'Preis');
          expect(url.hasMatch(text), isFalse, reason: 'URL');
          expect(award.hasMatch(text), isFalse, reason: 'Auszeichnung/Superlativ');
          if (lang == 'en') expect(british.hasMatch(text), isFalse, reason: 'britische Schreibweise');
        });
      }
    }
    test('Datenschutz-Überschrift nur belegbar (Play-Beschreibung, docs/STORE.md)', () {
      final p = shots.firstWhere((s) => s['name'] == 'datenschutz');
      expect(p['de'], 'Kein Tracking, keine Werbung');
      expect(p['en'], 'No tracking, no ads');
    });
  });

  group('#349 Aufnahmedaten sind erfunden (tool/preview/preview_data.dart)', () {
    final src = File('tool/preview/preview_data.dart').readAsStringSync();
    test('Fake-Server mit Host fake.test, Demo-Namen', () {
      expect(src, contains('FakeMatrixServer()'), reason: 'Standard-Host des Fake-Servers');
      expect(src, isNot(contains('FakeMatrixServer(host')), reason: 'kein eigener Host');
      expect(File('test/support/fake_matrix.dart').readAsStringSync(), contains("this.host = 'fake.test'"));
      for (final n in <String>['Anna', 'Ben', 'Clara', 'Familie Berger', 'Berger Family']) {
        expect(src, contains(n));
      }
    });
    test('keine Kennungen des Projekts oder eines echten Servers', () {
      for (final bad in <String>['inneso', 'carpeasrael', 'matrix.org']) {
        expect(src.toLowerCase(), isNot(contains(bad)), reason: bad);
      }
    });
  });
}

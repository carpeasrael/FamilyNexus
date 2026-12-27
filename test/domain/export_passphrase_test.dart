import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:family_nexus/domain/encrypted_export.dart';
import 'package:family_nexus/domain/export_passphrase.dart';
import 'package:flutter_test/flutter_test.dart';

/// Liefert die Werte aus [values] der Reihe nach und hält die angefragte Obergrenze fest.
class _FixedRandom implements Random {
  _FixedRandom(this.values);
  final List<int> values;
  final List<int> limits = <int>[];

  @override
  int nextInt(int max) {
    limits.add(max);
    return values[(limits.length - 1) % values.length];
  }

  @override
  bool nextBool() => throw UnimplementedError();
  @override
  double nextDouble() => throw UnimplementedError();
}

void main() {
  const sources = <String, String>{
    'de': '7965dc8c6b413ccb635d3021043365e18df0367bf5413a50a069a98addfe4e1d',
    'en': '2f5eed53a4727b4bf8880d8f3f199efc90e58503646d9ff8eff3a2ed3b24dbda',
  };

  sources.forEach((lang, sha) {
    group('Wortliste $lang', () {
      final words = ExportPassphrase.words(lang);

      test('entspricht der Originaldatei', () {
        expect(sha256.convert(utf8.encode('${words.join('\n')}\n')).toString(), sha);
      });

      test('2 048 verschiedene Wörter, nur a–z, nach vier Buchstaben eindeutig', () {
        expect(words, hasLength(2048));
        expect(words.toSet(), hasLength(2048));
        expect(words.where((w) => !RegExp(r'^[a-z]{3,8}$').hasMatch(w)), isEmpty);
        expect(words.map((w) => w.substring(0, min(4, w.length))).toSet(), hasLength(2048));
      });

      test('jedes Wort ist gleich wahrscheinlich: Obergrenze ist die ganze Liste, erstes und letztes Wort kommen vor', () {
        final random = _FixedRandom(<int>[0, 2047]);
        final parts = ExportPassphrase.suggest(lang, random: random).split('-');
        expect(random.limits, List<int>.filled(7, 2048));
        expect(parts, <String>[for (var i = 0; i < 7; i++) i.isEven ? words.first : words.last]);
      });

      test('1 000 Vorschläge: sieben Wörter der Liste, erfüllen die Passwortregeln, keiner doppelt', () {
        final known = words.toSet();
        final seen = <String>{};
        for (var i = 0; i < 1000; i++) {
          final s = ExportPassphrase.suggest(lang);
          final parts = s.split('-');
          expect(parts, hasLength(7));
          expect(parts.every(known.contains), isTrue, reason: 'nur Wörter der Liste');
          expect(ExportPassword.check(s), isNull);
          seen.add(s);
        }
        expect(seen, hasLength(1000));
      });

      test('auch der kürzeste mögliche Vorschlag erfüllt die Mindestlänge', () {
        final shortest = words.map((w) => w.length).reduce(min);
        expect(shortest * 7 + 6, greaterThanOrEqualTo(ExportPassword.minLength));
      });
    });
  });

  test('andere Sprachen bekommen die englische Liste', () {
    expect(ExportPassphrase.words('fr'), ExportPassphrase.words('en'));
  });

  test('ohne Angabe zieht der Vorschlag aus Random.secure()', () {
    final source = File('lib/domain/export_passphrase.dart').readAsStringSync();
    expect(source, contains('random ?? Random.secure()'));
    expect(RegExp(r'Random\(').hasMatch(source), isFalse);
  });

  test('der Lizenztext der englischen Liste wird mit der App ausgeliefert', () {
    const path = 'assets/licenses/MIT-bip39-wordlist.txt';
    expect(File('pubspec.yaml').readAsStringSync(), contains('    - $path\n'));
    expect(File(path).readAsStringSync(), allOf(contains('Permission is hereby granted'), contains('Marek Palatinus')));
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #637: Die Datenschutzerklärung nennt für Datenschutzanfragen `data_protection@chaostribunal.de` und die
/// Postanschrift mit Land, in der deutschen (maßgeblichen) und in der englischen Fassung. Die frühere Adresse kommt
/// in keiner Fassung mehr vor.
void main() {
  final de = File('store/privacy/privacy-policy.de.md').readAsStringSync();
  final en = File('store/privacy/privacy-policy.en.md').readAsStringSync();
  const address = 'data_protection@chaostribunal.de';

  test('Kontaktzeile: neue Adresse, je Fassung genau einmal', () {
    expect(de.split('\n'), contains('- E-Mail für Datenschutzanfragen: **$address**'));
    expect(en.split('\n'), contains('- Email for privacy enquiries: **$address**'));
    expect(address.allMatches(de), hasLength(1), reason: 'deutsche Fassung');
    expect(address.allMatches(en), hasLength(1), reason: 'englische Fassung');
  });

  test('Postanschrift mit Land, je Fassung genau einmal', () {
    expect(de.split('\n').where((l) => l == '- Postanschrift: **Nahestrasse 31 - 55593 Rüdesheim, Deutschland**'), hasLength(1));
    expect(en.split('\n').where((l) => l == '- Postal address: **Nahestrasse 31 - 55593 Rüdesheim, Germany**'), hasLength(1));
    expect('Rüdesheim'.allMatches(de), hasLength(1), reason: 'keine zweite Anschrift ohne Land');
    expect('Rüdesheim'.allMatches(en), hasLength(1), reason: 'keine zweite Anschrift ohne Land');
  });

  test('die frühere Adresse steht in keiner Fassung', () {
    expect(de.toLowerCase(), isNot(contains('mortisnexus')));
    expect(en.toLowerCase(), isNot(contains('mortisnexus')));
  });
}

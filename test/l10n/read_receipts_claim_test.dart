import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// E-106 (#526): Der öffentliche Lesemarker ist kein Ende-zu-Ende-verschlüsselter Inhalt, sondern für den Server und den
/// Anbieter der Gesprächspartner sichtbar; Standard an, abschaltbar, nicht zurücknehmbar. Datenschutztexte der App,
/// Schalter und `STORE.md` nennen das (Pflichtaussagen; `metadata_claims_test.dart` prüft verbotene Formulierungen).
/// Die Prüfung der Datenschutzerklärung ist mit #709 entfallen (E-116).
Map<String, dynamic> _arb(String lang) => json.decode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

void main() {
  final de = _arb('de');
  final en = _arb('en');
  const keys = <String>[
    'chatStatusSent',
    'chatStatusRead',
    'chatStatusReadBy',
    'chatReadByTitle',
    'settingsShareReadReceipts',
    'settingsShareReadReceiptsHint',
  ];

  test('Schlüssel in de und en vorhanden und nicht leer', () {
    for (final k in keys) {
      expect((de[k] as String?) ?? '', isNotEmpty, reason: 'de $k');
      expect((en[k] as String?) ?? '', isNotEmpty, reason: 'en $k');
    }
  });

  test('Texte der Stufen und Plural von „Gelesen von n“', () {
    final d = AppLocalizationsDe();
    final e = AppLocalizationsEn();
    expect(d.chatStatusSent, 'Gesendet');
    expect(d.chatStatusRead, 'Gelesen');
    expect(d.chatStatusReadBy(1), 'Gelesen von 1');
    expect(d.chatStatusReadBy(3), 'Gelesen von 3');
    expect(e.chatStatusSent, 'Sent');
    expect(e.chatStatusRead, 'Read');
    expect(e.chatStatusReadBy(1), 'Read by 1');
    expect(e.chatStatusReadBy(3), 'Read by 3');
  });

  test('Schalter-Hinweis nennt Sichtbarkeit, Gegenseitigkeit und Unwiderruflichkeit (de und en)', () {
    expect(de['settingsShareReadReceiptsHint'], contains('Der Server und der Anbieter der Gesprächspartner sehen'));
    expect(de['settingsShareReadReceiptsHint'], contains('nur private Lesemarker'));
    expect(de['settingsShareReadReceiptsHint'], contains('nicht zurücknehmen'));
    expect(de['settingsShareReadReceiptsHint'], contains('nichts nachgesendet'));
    expect(en['settingsShareReadReceiptsHint'], contains('The server and the provider of your chat partners see'));
    expect(en['settingsShareReadReceiptsHint'], contains('only send private read markers'));
    expect(en['settingsShareReadReceiptsHint'], contains('cannot be taken back'));
    expect(en['settingsShareReadReceiptsHint'], contains('nothing is sent afterwards'));
  });

  test('privacy3Body: öffentliche Lesebestätigungen sind sichtbare Metadaten', () {
    expect(de['privacy3Body'], contains('öffentliche Lesebestätigungen'));
    expect(de['privacy3Body'], contains('Anbieter deiner Gesprächspartner'));
    expect(en['privacy3Body'], contains('public read receipts'));
    expect(en['privacy3Body'], contains('provider of your chat partners'));
  });

  test('privacy10Body: Lesebestätigung, Standard an, abschaltbar, nicht zurücknehmbar', () {
    expect(de['privacy10Title'], contains('Lesebestätigung'));
    expect(de['privacy10Body'], contains('standardmäßig an'));
    expect(de['privacy10Body'], contains('nicht zurücknehmen'));
    expect(en['privacy10Title'], contains('read receipts'));
    expect(en['privacy10Body'], contains('on by default'));
    expect(en['privacy10Body'], contains('cannot be taken back'));
  });

  test('privacy2Body: Lesestand der Mitglieder liegt lokal', () {
    expect(de['privacy2Body'], contains('Lesestand der Mitglieder'));
    expect(en['privacy2Body'], contains('read state'));
  });

  test('docs/STORE.md (Datensicherheit) nennt den Lesestatus', () {
    final t = File('docs/STORE.md').readAsStringSync();
    expect(t, contains('öffentliche Lesebestätigungen'));
    expect(t, contains('| Lesestatus (öffentlicher Lesemarker'));
    expect(t, contains('bereits gesendete Marker lassen sich nicht zurücknehmen'));
  });

  test('E-106 steht im Entscheidungsprotokoll und E-24 verweist darauf', () {
    final t = File('docs/ENTSCHEIDUNGEN.md').readAsStringSync();
    expect(t, contains('## E-106 Chat: Zustellstatus'));
    expect(t, contains('Angekommen beim Empfänger'));
    expect(t, contains('Issue #526, E-106):** „Lesebestätigungen privat“ gilt nur noch'));
  });
}

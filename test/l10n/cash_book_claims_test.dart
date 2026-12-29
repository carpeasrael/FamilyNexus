import 'dart:convert';
import 'dart:io';

import 'package:family_nexus/data/db/sql_data_inventory.dart';
import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// #311, E-113 (Teil 4b): Pflichtinhalt der Datenschutztexte zum Kassenbuch in der App und in `STORE.md`. Die
/// Prüfung der Store-Datenschutzerklärung und der Store-Texte ist mit #709 entfallen (Dateien nur lokal beim
/// Herausgeber, E-116). Belege der Aussagen im Code: Löschen erzeugt ein neues Ereignis
/// (`CashBookCodec`-Tombstone, nur die Bon-Datei wird in `book_receipts.dart` geschwärzt), `history_visibility: shared`
/// (`book_room_spec.dart`), EXIF/ICC leert `ReceiptPhotoProcessing` (`receipt_photo_processing_test.dart`), der Ersteller
/// verlässt beim Familienwechsel automatisch (`cash_book_sync_test.dart`, Gruppe „Familienwechsel“), `canLeave`
/// (`cash_book_controller_test.dart`), Entfernen durch den Abgleich (`book_gateway_test.dart`), lokales Wischen
/// (`logout_wipe_test.dart`).
Map<String, dynamic> _arb(String lang) => json.decode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

String _flat(String s) => s.replaceAll(RegExp(r'\s+'), ' ');

void main() {
  final de = _arb('de');
  final en = _arb('en');

  final needles = <String, Map<String, List<String>>>{
    'de': <String, List<String>>{
      'privacy2Body': <String>['Kassenbücher (Datum, Geschäft, Betrag, Währung, Notiz und optional ein Foto des Bons'],
      'privacy3Body': <String>['Mitglieder, Zeitpunkte und Größen der Ereignisse eines Kassenbuchs', 'nicht dessen Inhalt'],
      'privacy12Body': <String>[
        'Kassenbücher',
        'alle Mitglieder eines Buchs sehen alle Einträge und Bons',
        'sieht auch den bisherigen Verlauf, auch frühere Fassungen',
        'Kameradaten und Ortsangaben (EXIF) entfernt',
        'Karten- oder Personendaten',
        'Frühere Fassungen bleiben verschlüsselt im Verlauf',
        'nach bestem Bemühen geschwärzt',
        'behält, was er schon erhalten hat',
        'wer sie schon erhalten hat, behält sie',
        'kann ein Buch nicht von Hand verlassen',
        'verlässt sein Gerät das Buch automatisch',
        'bis der Abgleich auf dem Gerät des Erstellers',
        'nicht mehr Moderator',
      ],
      'reportOnlineNote': <String>['auch in Kassenbüchern'],
      'accountDeleteBody': <String>['Kassenbüchern angelegt hast, bleiben verschlüsselt im Buch bei den Mitgliedern, auch frühere Fassungen', '(frühere Fassungen bleiben dennoch im Verlauf)'],
      'cashInviteConfirmBody': <String>['bisherigen Verlauf'],
      'logoutBody': <String>['Kassenbücher', 'Kontakte', 'Geburts- und Gedenktage', 'Ferien und Urlaub', 'Avatar-Fotos', 'beim Beenden der Sitzung'],
    },
    'en': <String, List<String>>{
      'privacy2Body': <String>['cash books (date, store, amount, currency, note and optionally a photo of the receipt'],
      'privacy3Body': <String>['members, times and sizes of the events of a cash book', 'not its content'],
      'privacy12Body': <String>[
        'Cash books',
        'all members of a book see all entries and receipts',
        'also sees the earlier history, including earlier versions',
        'camera data and location data (EXIF) are removed',
        'card or personal data',
        'earlier versions remain encrypted in the history',
        'best-effort basis',
        'keeps what they have already received',
        'whoever already received it keeps it',
        'cannot leave a book by hand',
        'their device leaves the book automatically',
        'until the reconciliation on the creator’s device',
        'no longer a moderator',
      ],
      'reportOnlineNote': <String>['also in cash books'],
      'accountDeleteBody': <String>['cash books remain encrypted in the book with the members, including earlier versions', '(earlier versions still remain in the history)'],
      'cashInviteConfirmBody': <String>['earlier history'],
      'logoutBody': <String>['cash books', 'contacts', 'birthdays and memorial days', 'holidays and leave', 'avatar photos', 'when the session ends'],
    },
  };

  for (final lang in <String>['de', 'en']) {
    final a = lang == 'de' ? de : en;
    test('$lang: App-Texte nennen die Pflichtaussagen zum Kassenbuch', () {
      needles[lang]!.forEach((key, list) {
        for (final n in list) {
          expect(_flat(a[key] as String), contains(n), reason: '$key: $n');
        }
      });
    });
  }

  test('die erzeugten Texte (gen) stimmen mit den ARB-Dateien überein: logoutBody nennt Kontakte', () {
    expect(AppLocalizationsDe().logoutBody, de['logoutBody']);
    expect(AppLocalizationsEn().logoutBody, en['logoutBody']);
    expect(AppLocalizationsDe().logoutBody, contains('Kontakte'));
    expect(AppLocalizationsEn().logoutBody, contains('contacts'));
  });

  test('accountDeleteBody bleibt frei von „Matrix-ID“ (wording_test), die Wortlisten des Stores gelten auch hier', () {
    for (final t in <String>[de['accountDeleteBody'] as String, en['accountDeleteBody'] as String]) {
      expect(t, isNot(contains('Matrix-ID')));
      expect(t, isNot(contains('Matrix ID')));
    }
  });

  test('docs/STORE.md: Kassenbuch-Zeile, Finanzen als Zahlungs- und Kontodaten, Metadaten, Sperrhinweis', () {
    final t = File('docs/STORE.md').readAsStringSync();
    expect(t, contains('| Kassenbuch (Datum, Geschäft, Betrag, Währung, Notiz;'));
    expect(t, contains('| Standort, Kontakte, Fotos (automatisch), Gesundheit, Zahlungs- und Kontodaten | nein |'));
    expect(t, contains('bei Kassenbüchern Mitglieder, Zeitpunkte und Größen der Ereignisse'));
    expect(t, contains('Funktion freigeschaltet'));
  });

  test('logoutBody: jede lokal gespeicherte Datenart der Datenbank ist benannt oder ausdrücklich ausgenommen', () {
    // Tabelle → Stichwort in logoutBody (de und en); Tabellen ohne Stichwort sind Zubehör oder Einstellungen.
    const named = <String, (String, String)>{
      'events': ('Termine', 'Events'),
      'shopping_items': ('Einkaufszettel', 'shopping list'),
      'task_lists': ('Aufgaben', 'tasks'),
      'anniversaries': ('Geburts- und Gedenktage', 'birthdays and memorial days'),
      'time_off': ('Ferien und Urlaub', 'holidays and leave'),
      'avatar_photos': ('Avatar-Fotos', 'avatar photos'),
      'cash_books': ('Kassenbücher', 'cash books'),
      'cash_entries': ('Kassenbücher', 'cash books'),
      'contact_records': ('Kontakte', 'contacts'),
    };
    const accessory = <String>{
      'settings', // lokale Einstellungen bleiben (Sprache, Darstellung)
      'event_history', // Verlauf der Termine
      'rsvps', // Zusagen zu Terminen
      'event_reminders', // Erinnerungen zu Terminen
      'person_colors', // Farben der Personen
      'task_log', // Protokoll der Aufgaben
      'event_themes', // Themen der Termine
      'avatar_resets', // Rücksetzungen der Avatar-Fotos
      'member_policies', // Sperren der Moderatoren je Familie (Zubehör des Kontakt-Bereichs, kein eigenes Stichwort)
    };
    for (final t in SqlDataInventory.tables) {
      expect(named.containsKey(t) || accessory.contains(t), isTrue, reason: 'neue Tabelle „$t“: in logoutBody nennen oder als Zubehör begründen');
    }
    for (final e in named.entries) {
      expect(de['logoutBody'], contains(e.value.$1), reason: e.key);
      expect(en['logoutBody'], contains(e.value.$2), reason: e.key);
    }
  });
}

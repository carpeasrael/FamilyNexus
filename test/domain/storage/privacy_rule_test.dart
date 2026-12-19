import 'package:family_nexus/domain/storage/privacy_rule.dart';
import 'package:flutter_test/flutter_test.dart';

// #715 PR 2a (S1-AC6, Lösung 5.5, F12): Regel unter 14, reine Daten ohne Zeitzone (E-20). `today` wird
// übergeben; die Domäne liest keine Uhr. Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`.

/// Reines Datum aus `YYYY-MM-DD` (gültig vorausgesetzt).
PrivateFrom _d(String iso) => PrivateFrom.tryParse(iso)!;

final PrivateFrom _today = _d('2026-12-14');

/// `acceptUpdate` mit heute = 2026-12-14; [incoming] ist der Rohwert des Ereignisses (`null` = Zurücknehmen).
PrivacyDecision _accept({
  required bool moderator,
  required String? current,
  required String? incoming,
  required bool used,
}) =>
    PrivacyRule.acceptUpdate(
      current: current == null ? null : _d(current),
      incoming: incoming,
      today: _today,
      senderIsModerator: moderator,
      privateAreaUsed: used,
    );

void main() {
  group('AC-059 S1-AC6: PrivateFrom', () {
    for (final s in <String>[
      '2026-02-28',
      '2028-02-29',
      '2026-12-14',
      '2000-01-01',
      // Schaltjahr bei Teilbarkeit durch 400.
      '2000-02-29',
      // Grenzen des Jahres (1 bis 9999).
      '0001-01-01',
      '9999-12-31',
      // Schaltjahr bei Teilbarkeit durch 400 (nicht schon durch 200).
      '2400-02-29',
      // Schaltjahr, durch 4, 8, 10, 20 und 40 teilbar, nicht durch 100.
      '2040-02-29',
    ]) {
      test('AC-059 S1-AC6: gültig „$s“', () {
        expect(PrivateFrom.tryParse(s), isNotNull);
      });
    }

    for (final s in <String>[
      '2027-02-29',
      // Schaltjahr bei Teilbarkeit durch 100 nur, wenn auch durch 400 teilbar.
      '1900-02-29',
      '2100-02-29',
      '2026-02-30',
      '2026-2-3',
      '2026-13-01',
      '2026-00-10',
      '2026-01-00',
      'abc',
      '',
      ' 2026-01-01',
      '2026-01-01T00:00',
      '2026-01-01 ',
      '2026-01-01\n',
      // Zeichenweise Prüfung (10 Zeichen, sonst kalendergültig): Leerraum oder Vorzeichen am Feldrand liest
      // int.parse ohne Fehler (' 1', '1 ', '+026'), Leerraum im Feld ('20 6') wirft eine Ausnahme.
      '2026/01/01',
      '2026-01/01',
      '2026-+1-01',
      '2026-01-0x',
      '2026- 1-01',
      '2026-01-1 ',
      '+026-01-01',
      '20 6-01-01',
      // Untergrenze des Jahres (1).
      '0000-01-01',
      // Kein Schaltjahr: 2026 ist gerade, aber nicht durch 4 teilbar.
      '2026-02-29',
      // Kein Schaltjahr: durch 100 und 200 teilbar, nicht durch 400.
      '1800-02-29',
    ]) {
      test('AC-059 S1-AC6: ungültig „${s.replaceAll('\n', r'\n')}“', () {
        expect(PrivateFrom.tryParse(s), isNull);
      });
    }

    // Randzeichen der Ziffernprüfung: '/' (0x2f) liegt direkt vor '0', ':' (0x3a) direkt nach '9'. Je Feld (Jahr,
    // Monat, Tag) einmal, jeweils genau 10 Zeichen mit Bindestrichen an Stelle 4 und 7.
    for (final s in <String>[
      '202/-01-01',
      '202:-01-01',
      '2026-0/-01',
      '2026-0:-01',
      '2026-01-0/',
      '2026-01-0:',
    ]) {
      test('AC-059 S1-AC6: ungültig, Zeichen neben den Ziffern „$s“', () {
        expect(s.length, 10);
        expect(PrivateFrom.tryParse(s), isNull);
      });
    }

    // Monatslängen 2026 (kein Schaltjahr): letzter Tag gültig, der Tag danach ungültig.
    const daysIn2026 = <int>[31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    for (var month = 1; month <= 12; month++) {
      final mm = month.toString().padLeft(2, '0');
      final last = daysIn2026[month - 1];
      test('AC-059 S1-AC6: Monatslänge 2026-$mm: Tag $last gültig, Tag ${last + 1} ungültig', () {
        final lastDay = '2026-$mm-${last.toString().padLeft(2, '0')}';
        final afterLast = '2026-$mm-${(last + 1).toString().padLeft(2, '0')}';
        expect(PrivateFrom.tryParse(lastDay), isNotNull, reason: lastDay);
        expect(PrivateFrom.tryParse(afterLast), isNull, reason: afterLast);
      });
    }

    test('AC-059 S1-AC6: ungültig: Ziffern in voller Breite im Format YYYY-MM-DD (10 UTF-16-Einheiten)', () {
      // U+FF12 U+FF10 U+FF12 U+FF16 '-' U+FF10 U+FF11 '-' U+FF10 U+FF11 („２０２６-０１-０１“).
      final s = String.fromCharCodes(<int>[
        0xFF12, 0xFF10, 0xFF12, 0xFF16, 0x2D, 0xFF10, 0xFF11, 0x2D, 0xFF10, 0xFF11, //
      ]);
      expect(s.length, 10);
      expect(PrivateFrom.tryParse(s), isNull);
    });

    test('AC-059 S1-AC6: ungültig: sehr lange Eingabe (2026-01-01 zehntausendfach)', () {
      expect(PrivateFrom.tryParse('2026-01-01' * 10000), isNull);
    });
  });

  test('AC-059 S1-AC6: PrivateFrom ist ein reines Datum: Werte, ISO-Form und Vergleich', () {
    final pf = _d('2028-02-29');
    expect(<int>[pf.year, pf.month, pf.day], <int>[2028, 2, 29]);
    expect(pf.toString(), '2028-02-29');
    expect(_d('0001-01-01').toString(), '0001-01-01');
    expect(_d('9999-12-31').toString(), '9999-12-31');
    expect(_d('2026-12-14'), _d('2026-12-14'));
    // Ungleich, wenn sich genau ein Feld unterscheidet (Tag, Monat, Jahr).
    expect(_d('2026-12-14'), isNot(_d('2026-12-15')));
    expect(_d('2026-12-14'), isNot(_d('2026-11-14')));
    expect(_d('2026-12-14'), isNot(_d('2027-12-14')));
    expect(_d('2026-12-14').compareTo(_d('2026-12-14')), 0);
    expect(_d('2026-12-14').compareTo(_d('2027-01-01')), lessThan(0));
    expect(_d('2027-01-01').compareTo(_d('2026-12-31')), greaterThan(0));
  });

  test('AC-059 S1-AC6: PrivateFrom.hashCode ist für gleiche, getrennt geparste Werte gleich', () {
    expect(_d('2026-12-14').hashCode, _d('2026-12-14').hashCode);
  });

  group('AC-059 S1-AC6: readableByModerators und isPrivateReached', () {
    test('AC-059 S1-AC6: readableByModerators ohne Angabe falsch, vor dem Stichtag wahr, am und nach dem Stichtag falsch', () {
      expect(PrivacyRule.readableByModerators(null, _today), isFalse);
      expect(PrivacyRule.readableByModerators(_d('2026-12-15'), _today), isTrue);
      expect(PrivacyRule.readableByModerators(_d('2026-12-14'), _today), isFalse);
      expect(PrivacyRule.readableByModerators(_d('2026-12-13'), _today), isFalse);
    });

    test('AC-059 S1-AC6: isPrivateReached ohne Angabe falsch, ab dem Stichtag wahr, davor falsch', () {
      expect(PrivacyRule.isPrivateReached(null, _today), isFalse);
      expect(PrivacyRule.isPrivateReached(_d('2026-12-14'), _today), isTrue);
      expect(PrivacyRule.isPrivateReached(_d('2026-12-13'), _today), isTrue);
      expect(PrivacyRule.isPrivateReached(_d('2026-12-15'), _today), isFalse);
    });

    test('AC-059 S1-AC6: Vergleich über Monats- und Jahresgrenzen', () {
      expect(PrivacyRule.readableByModerators(_d('2027-01-01'), _d('2026-12-31')), isTrue);
      expect(PrivacyRule.readableByModerators(_d('2026-10-01'), _d('2026-09-30')), isTrue);
      expect(PrivacyRule.isPrivateReached(_d('2026-09-30'), _d('2026-10-01')), isTrue);
    });
  });

  group('AC-060 S1-AC6: acceptUpdate (Tabelle 5.5, erste zutreffende Zeile)', () {
    test('AC-060 S1-AC6: Absender kein Moderator → ignorieren (Erstangabe und Zurücknehmen)', () {
      expect(_accept(moderator: false, current: null, incoming: '2027-01-01', used: false), PrivacyDecision.ignore);
      expect(_accept(moderator: false, current: '2027-01-01', incoming: null, used: false), PrivacyDecision.ignore);
    });

    test('AC-060 S1-AC6: ungültiges Datum (2026-02-30) → ignorieren', () {
      expect(_accept(moderator: true, current: null, incoming: '2026-02-30', used: false), PrivacyDecision.ignore);
    });

    test('AC-060 S1-AC6: Zurücknehmen bei benutztem Bereich → annehmen (ab sofort privat)', () {
      expect(_accept(moderator: true, current: '2027-01-01', incoming: null, used: true), PrivacyDecision.accept);
    });

    test('AC-060 S1-AC6: Zurücknehmen bei erreichtem Stichtag (2026-12-01) → annehmen', () {
      expect(_accept(moderator: true, current: '2026-12-01', incoming: null, used: true), PrivacyDecision.accept);
    });

    test('AC-060 S1-AC6: Zurücknehmen ohne Stichtag bei benutztem Bereich → annehmen (Zurücknehmen vor „benutzter Bereich“)', () {
      expect(_accept(moderator: true, current: null, incoming: null, used: true), PrivacyDecision.accept);
    });

    test('AC-060 S1-AC6: Stichtag erreicht, neue Angabe in der Zukunft → ignorieren (nicht umkehrbar)', () {
      expect(_accept(moderator: true, current: '2026-12-01', incoming: '2027-06-01', used: true), PrivacyDecision.ignore);
    });

    test('AC-060 S1-AC6: Stichtag erreicht, nie benutzter Bereich, neue Angabe in der Zukunft → ignorieren (unabhängig von privateAreaUsed)', () {
      expect(_accept(moderator: true, current: '2026-12-01', incoming: '2027-06-01', used: false), PrivacyDecision.ignore);
      expect(_accept(moderator: true, current: '2026-12-14', incoming: '2027-06-01', used: false), PrivacyDecision.ignore);
      // Gegenfall: neue Angabe vor heute → annehmen.
      expect(_accept(moderator: true, current: '2026-12-01', incoming: '2026-11-01', used: false), PrivacyDecision.accept);
    });

    test('AC-060 S1-AC6: Stichtag heute erreicht (2026-12-14), neue Angabe morgen → ignorieren (Grenzfall)', () {
      expect(_accept(moderator: true, current: '2026-12-14', incoming: '2026-12-15', used: true), PrivacyDecision.ignore);
    });

    test('AC-060 S1-AC6: Stichtag erreicht (2026-12-01), neue Angabe morgen → ignorieren (Grenzfall)', () {
      expect(_accept(moderator: true, current: '2026-12-01', incoming: '2026-12-15', used: true), PrivacyDecision.ignore);
    });

    test('AC-060 S1-AC6: Stichtag morgen (2026-12-15), noch nicht erreicht, neue Angabe 2027-06-01 → annehmen (Grenzfall)', () {
      expect(_accept(moderator: true, current: '2026-12-15', incoming: '2027-06-01', used: true), PrivacyDecision.accept);
    });

    test('AC-060 S1-AC6: Erstangabe bei benutztem Bereich → ignorieren', () {
      expect(_accept(moderator: true, current: null, incoming: '2027-01-01', used: true), PrivacyDecision.ignore);
    });

    for (final incoming in <String>['2027-01-01', '2026-12-14', '2026-01-01']) {
      test('AC-060 S1-AC6: Erstangabe $incoming bei nie benutztem Bereich → annehmen', () {
        expect(_accept(moderator: true, current: null, incoming: incoming, used: false), PrivacyDecision.accept);
      });
    }

    for (final incoming in <String>['2027-06-01', '2026-12-20']) {
      test('AC-060 S1-AC6: Stichtag gesetzt, nicht erreicht, neue Angabe $incoming → annehmen (F9)', () {
        expect(_accept(moderator: true, current: '2027-01-01', incoming: incoming, used: true), PrivacyDecision.accept);
      });
    }

    for (final incoming in <String>['2026-12-14', '2026-11-01']) {
      test('AC-060 S1-AC6: Stichtag erreicht, neue Angabe $incoming ≤ heute → annehmen, bleibt privat', () {
        expect(_accept(moderator: true, current: '2026-12-01', incoming: incoming, used: true), PrivacyDecision.accept);
        expect(PrivacyRule.isPrivateReached(_d(incoming), _today), isTrue);
      });
    }

    // Benutzter Bereich (K-4): S3 leitet `privateAreaUsed` ab; in S1 sind die drei Fälle je `privateAreaUsed = true`.
    for (final usedCase in <String>['Manifest nur mit Löschmarken', 'leeres Manifest', 'nur PSK-Epoche']) {
      test('AC-060 S1-AC6 (K-4): benutzter Bereich „$usedCase“, Erstangabe → ignorieren', () {
        expect(_accept(moderator: true, current: null, incoming: '2027-01-01', used: true), PrivacyDecision.ignore);
      });
    }

    test('AC-060 S1-AC6: Zurücknehmen, dann neue Angabe: nie benutzt → annehmen, benutzt → ignorieren', () {
      expect(_accept(moderator: true, current: '2027-01-01', incoming: null, used: false), PrivacyDecision.accept);
      // Nach dem Zurücknehmen ist current == null.
      expect(_accept(moderator: true, current: null, incoming: '2027-03-01', used: false), PrivacyDecision.accept);
      expect(_accept(moderator: true, current: '2027-01-01', incoming: null, used: true), PrivacyDecision.accept);
      expect(_accept(moderator: true, current: null, incoming: '2027-03-01', used: true), PrivacyDecision.ignore);
    });
  });
}

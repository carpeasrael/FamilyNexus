import 'package:family_nexus/data/matrix/identity_pins.dart';
import 'package:flutter_test/flutter_test.dart';

/// #133: Nach „Identitätsänderung akzeptieren“ dürfen die Geräte nicht erneut gesperrt werden, solange die
/// Kontodaten noch den alten Pin zeigen; Sperren entfernt nur das ausdrückliche Akzeptieren (E-37).
void main() {
  const ben = '@ben:fake.test';
  const cara = '@cara:fake.test';
  const k1 = 'KEY1';
  const k2 = 'KEY2';
  const k3 = 'KEY3';

  group('decide', () {
    test('kein Pin und nichts gesperrt ⇒ firstSeen; passender Pin ⇒ ok', () {
      expect(decide(pinned: null, pub: k1, anyBlocked: false), IdentityDecision.firstSeen);
      expect(decide(pinned: k1, pub: k1, anyBlocked: false), IdentityDecision.ok);
    });

    test('anderer Schlüssel ⇒ changed (auch ohne gesperrte Geräte)', () {
      expect(decide(pinned: k1, pub: k2, anyBlocked: false), IdentityDecision.changed);
      expect(decide(pinned: k1, pub: k2, anyBlocked: true), IdentityDecision.changed);
    });

    test('Geräte noch gesperrt ⇒ changed, auch bei passendem oder fehlendem Pin (Akzeptieren bleibt möglich)', () {
      expect(decide(pinned: k1, pub: k1, anyBlocked: true), IdentityDecision.changed);
      expect(decide(pinned: null, pub: k1, anyBlocked: true), IdentityDecision.changed);
    });
  });

  group('anyBlocked', () {
    test('nur gesperrte Geräte mit gültiger Selbstsignatur zählen', () {
      expect(anyBlocked(const <({bool blocked, bool selfSigned})>[]), isFalse);
      expect(anyBlocked(const [(blocked: false, selfSigned: true)]), isFalse);
      expect(anyBlocked(const [(blocked: true, selfSigned: true)]), isTrue);
      expect(anyBlocked(const [(blocked: false, selfSigned: true), (blocked: true, selfSigned: true)]), isTrue);
    });

    test('ein Gerät mit ungültiger Selbstsignatur (SDK meldet es als gesperrt) löst keinen Dauer-Fehlalarm aus', () {
      expect(anyBlocked(const [(blocked: true, selfSigned: false)]), isFalse);
    });
  });

  test('canAccept: geändert in dieser Sitzung oder Geräte noch gesperrt (z. B. nach Neustart)', () {
    expect(canAccept(identityChanged: true, anyBlocked: false), isTrue);
    expect(canAccept(identityChanged: false, anyBlocked: true), isTrue, reason: 'nach Neustart ist die Markierung weg, die Sperre nicht');
    expect(canAccept(identityChanged: false, anyBlocked: false), isFalse);
  });

  group('IdentityPinBook', () {
    late IdentityPinBook book;
    setUp(() => book = IdentityPinBook());

    test('Rennfall: nach dem Akzeptieren gilt der neue Schlüssel, obwohl die Kontodaten noch den alten Pin zeigen', () {
      final account = <String, String>{ben: k1};
      book.accept(ben, k2, base: k1);
      book.synced(account); // der Sync hat noch nichts Neues gebracht
      expect(book.pinned(ben, account), k2);
      expect(decide(pinned: book.pinned(ben, account), pub: k2, anyBlocked: false), IdentityDecision.ok);
    });

    test('ohne Akzeptieren bleibt der Kontodaten-Pin maßgeblich', () {
      expect(book.pinned(ben, <String, String>{ben: k1}), k1);
      expect(decide(pinned: book.pinned(ben, <String, String>{ben: k1}), pub: k2, anyBlocked: false), IdentityDecision.changed);
    });

    test('der akzeptierte Pin entfällt, sobald die Kontodaten ihn zeigen', () {
      book.accept(ben, k2, base: k1);
      book.synced(<String, String>{ben: k2});
      expect(book.pinned(ben, <String, String>{ben: k2}), k2);
      // später ändern die Kontodaten den Pin: der alte akzeptierte Eintrag darf nicht mehr vorgehen
      expect(book.pinned(ben, <String, String>{ben: k3}), k3);
    });

    test('ein veralteter akzeptierter Pin wird verworfen, wenn die Kontodaten auf einen anderen Wert wechseln', () {
      book.accept(ben, k2, base: k1);
      book.synced(<String, String>{ben: k3}); // ein anderes eigenes Gerät hat anders entschieden
      expect(book.pinned(ben, <String, String>{ben: k3}), k3);
      expect(decide(pinned: book.pinned(ben, <String, String>{ben: k3}), pub: k2, anyBlocked: false), IdentityDecision.changed);
    });

    test('fehlte der Kontodaten-Pin beim Akzeptieren (base == null), genügt das Erscheinen eines Pins', () {
      book.accept(ben, k2, base: null);
      book.synced(<String, String>{});
      expect(book.pinned(ben, <String, String>{}), k2, reason: 'noch kein Pin: akzeptierter gilt weiter');
      book.synced(<String, String>{ben: k3});
      expect(book.pinned(ben, <String, String>{ben: k3}), k3);
    });

    test('kein verlorenes Update: beide Schreibpfade nehmen akzeptierte und ungespeicherte Pins mit', () {
      final account = <String, String>{ben: k1, cara: k1};
      book.accept(ben, k2, base: k1);
      book.accept(cara, k3, base: k1); // zwei Mitglieder nacheinander, noch vor dem Sync
      expect(book.merged(account), <String, String>{ben: k2, cara: k3});
      book.remember('@dora:fake.test', 'D1');
      final merged = book.merged(account);
      expect(merged['@dora:fake.test'], 'D1');
      expect(merged[ben], k2, reason: 'akzeptierter Pin geht den Kontodaten vor');
      book.persisted(merged);
      expect(book.hasPending, isFalse);
    });

    test('ein ungespeicherter erster Pin überschreibt keinen Kontodaten-Pin', () {
      book.remember(ben, k2);
      expect(book.merged(<String, String>{ben: k1})[ben], k1);
      expect(book.pinned(ben, <String, String>{ben: k1}), k1);
      expect(book.pinned(ben, <String, String>{}), k2);
    });

    test('Akzeptieren löscht einen ungespeicherten ersten Pin des Mitglieds', () {
      book.remember(ben, k1);
      expect(book.hasPending, isTrue);
      book.accept(ben, k2, base: null);
      expect(book.hasPending, isFalse, reason: 'sonst folgte ein überflüssiger Schreibversuch');
    });

    test('erneutes Akzeptieren desselben Pins (base == Pin) entfällt, sobald die Kontodaten ihn zeigen', () {
      book.accept(ben, k1, base: k1);
      book.synced(<String, String>{ben: k1});
      // Der akzeptierte Eintrag ist weg: ein späterer Kontodaten-Pin gilt wieder allein.
      expect(book.pinned(ben, <String, String>{ben: k3}), k3);
    });

    test('Mitglieder sind unabhängig voneinander', () {
      book.accept(ben, k2, base: k1);
      expect(book.pinned(cara, <String, String>{cara: k1}), k1);
    });

    test('Abmelden leert akzeptierte und ungespeicherte Pins', () {
      book.accept(ben, k2, base: k1);
      book.remember(cara, k3);
      book.clear();
      expect(book.hasPending, isFalse);
      expect(book.pinned(ben, <String, String>{ben: k1}), k1);
      expect(book.pinned(cara, <String, String>{}), isNull);
    });
  });
  group('#142: lokale Kopie hat Vorrang vor den Kontodaten', () {
    test('Vorrang: akzeptiert > lokal > Kontodaten > noch nicht gespeichert', () {
      final book = IdentityPinBook()..remember(ben, 'P');
      expect(book.pinned(ben, <String, String>{ben: 'A'}, local: <String, String>{ben: 'L'}), 'L');
      expect(book.pinned(ben, <String, String>{ben: 'A'}), 'A');
      expect(book.pinned(ben, const <String, String>{}), 'P');
      book.accept(ben, 'X', base: 'A');
      expect(book.pinned(ben, <String, String>{ben: 'A'}, local: <String, String>{ben: 'L'}), 'X');
    });

    test('Server löscht den Vermerk und tauscht den Schlüssel: weiter „changed“, keine Übernahme', () {
      final r = resolvePin(local: k1, account: null, pub: k2, anyBlocked: false);
      expect(r.decision, IdentityDecision.changed);
      expect(r.adopt, isFalse);
    });

    test('Server ändert den Vermerk auf den neuen Schlüssel: lokal gilt, weiter „changed“', () {
      final r = resolvePin(local: k1, account: k2, pub: k2, anyBlocked: false);
      expect(r.decision, IdentityDecision.changed);
      expect(r.pinned, k1);
      expect(r.adopt, isFalse);
    });

    test('lokaler Pin passt, Kontodaten fehlen oder weichen ab: „ok“, nichts zu übernehmen', () {
      for (final account in <String?>[null, k3]) {
        final r = resolvePin(local: k1, account: account, pub: k1, anyBlocked: false);
        expect(r.decision, IdentityDecision.ok);
        expect(r.adopt, isFalse);
      }
    });

    test('erster Kontakt wird übernommen; Pin aus den Kontodaten bei fehlendem lokalem Pin ebenfalls', () {
      final first = resolvePin(pub: k1, anyBlocked: false);
      expect(first.decision, IdentityDecision.firstSeen);
      expect(first.adopt, isTrue);
      final fromAccount = resolvePin(account: k1, pub: k1, anyBlocked: false);
      expect(fromAccount.decision, IdentityDecision.ok);
      expect(fromAccount.adopt, isTrue);
    });

    test('Migration: Pin nur in den Kontodaten, der Server liefert einen anderen Schlüssel: „changed“, keine Übernahme', () {
      final r = resolvePin(account: k1, pub: k2, anyBlocked: false);
      expect(r.decision, IdentityDecision.changed);
      expect(r.pinned, k1);
      expect(r.adopt, isFalse);
    });

    test('gesperrte Geräte bei passendem Pin: „changed“, keine Übernahme', () {
      final r = resolvePin(account: k1, pub: k1, anyBlocked: true);
      expect(r.decision, IdentityDecision.changed);
      expect(r.adopt, isFalse);
    });

    test('merged: lokale Vermerke stehen vor den Kontodaten (der Spiegel heilt sich selbst)', () {
      final book = IdentityPinBook()..remember(cara, k3);
      final merged = book.merged(<String, String>{ben: 'SERVER'}, local: <String, String>{ben: k1});
      expect(merged, <String, String>{cara: k3, ben: k1});
      book.accept(ben, k2, base: k1);
      expect(book.merged(<String, String>{ben: 'SERVER'}, local: <String, String>{ben: k1})[ben], k2);
    });

    test('neues Gerät ohne lokalen Pin folgt den Kontodaten', () {
      final book = IdentityPinBook();
      expect(book.pinned(ben, <String, String>{ben: k1}), k1);
    });
  });
  test('Rangfolge accepted vor local', () {
    final r = resolvePin(accepted: 'K2', local: 'K1', account: 'K0', pub: 'K2', anyBlocked: false);
    expect(r.pinned, 'K2');
    expect(r.decision, IdentityDecision.ok);
    expect(resolvePin(accepted: 'K2', local: 'K1', account: 'K0', pub: 'K1', anyBlocked: false).decision, IdentityDecision.changed);
  });

  group('#703: Spiegel, Räumen und Berichtigen im Pin-Buch', () {
    test('#703: mirrorOnce merkt einmal je Mitglied vor, nach remember nicht erneut, nie über einen Kontodaten-Eintrag; clear setzt zurück', () {
      final book = IdentityPinBook();
      expect(book.mirrorOnce(ben, k1), isTrue);
      expect(book.pending(ben), k1);
      expect(book.mirrorOnce(ben, k1), isFalse, reason: 'einmal je Sitzung');
      book.remember(cara, k2);
      expect(book.mirrorOnce(cara, k2), isFalse, reason: 'nach remember schon zum Schreiben vorgemerkt');
      // Rang wie remember: ein Kontodaten-Eintrag steht in merged vor dem vorgemerkten Pin.
      expect(book.merged(<String, String>{ben: 'SERVER'})[ben], 'SERVER');
      book.clear();
      expect(book.pending(ben), isNull);
      expect(book.mirrorOnce(ben, k1), isTrue, reason: 'clear gibt den Spiegel wieder frei');
    });

    test('#703: forgetPending entfernt nur den vorgemerkten Pin; der akzeptierte bleibt bis zum Echo, der Spiegel bleibt verbraucht', () {
      final book = IdentityPinBook()
        ..remember(ben, k1)
        ..accept(cara, k2, base: k1)
        ..remember(cara, k3);
      book.forgetPending(ben);
      expect(book.pending(ben), isNull);
      book.forgetPending(cara);
      expect(book.accepted(cara), k2, reason: 'ein akzeptierter, noch nicht bestätigter Pin bleibt');
      expect(book.merged(const <String, String>{})[cara], k2);
      expect(book.mirrorOnce(ben, k1), isFalse, reason: 'der Spiegel bleibt verbraucht');
    });

    test('#703: reaccept ersetzt einen zum Schreiben anstehenden akzeptierten Pin und bleibt bis zum eigenen Echo; ohne anstehenden Pin entsteht keiner', () {
      final book = IdentityPinBook()..accept(ben, k2, base: k1);
      book.reaccept(ben, k3);
      expect(book.accepted(ben), k3);
      // Das Echo des eigenen, überholten Schreibens (k2) räumt den Eintrag nicht.
      book.synced(<String, String>{ben: k2});
      expect(book.accepted(ben), k3, reason: 'eigener überholter Wert gilt nicht als Entscheidung eines anderen Geräts');
      // Das Echo des neuen Werts räumt ihn.
      book.synced(<String, String>{ben: k3});
      expect(book.accepted(ben), isNull);
      book.reaccept(cara, k1);
      expect(book.accepted(cara), isNull, reason: 'ohne anstehenden Pin entsteht keiner');
    });
  });
}

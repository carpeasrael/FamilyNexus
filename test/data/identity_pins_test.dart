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

  group('#711: Korrektur-Schreiben nach dem Echo eines ersetzten eigenen Werts', () {
    const a = '@a:x';

    /// Ablauf (a): k3 und k4 nacheinander gesendet (nicht gleichzeitig unterwegs, also kein Abschluss-Schreiben), k4 akzeptiert.
    IdentityPinBook twoWrites() {
      final b = IdentityPinBook();
      b.sending(const <String, String>{a: 'K3'});
      b.sent();
      b.sending(const <String, String>{a: 'K4'});
      b.sent();
      b.accept(a, 'K4', base: 'K1');
      return b;
    }

    test('Echo des eigenen ersetzten Werts ⇒ Korrektur; der akzeptierte Wert bleibt, auch wenn das neue Echo zuerst kam', () {
      final b = twoWrites();
      b.synced(const <String, String>{a: 'K4'});
      expect(b.accepted(a), isNull, reason: 'wie bisher geräumt');
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isTrue);
      expect(b.hasPending, isTrue);
      expect(b.merged(const <String, String>{a: 'K3'})[a], 'K4');
    });

    test('kein Korrektur-Schreiben, solange ein eigenes Schreiben unterwegs ist', () {
      final b = twoWrites();
      b.sending(const <String, String>{a: 'K4'});
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isFalse);
      expect(b.hasPending, isFalse);
      b.sent();
      expect(b.hasStale, isTrue);
    });

    test('nach gelungener Korrektur: derselbe veraltete Wert löst nichts mehr aus, jedes Schreiben trägt bis zur Änderung den akzeptierten Wert', () {
      final b = twoWrites();
      b.synced(const <String, String>{a: 'K3'});
      final body = b.merged(const <String, String>{a: 'K3'});
      b.sending(body, persist: true);
      b.persisted(body);
      b.sent();
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isFalse);
      expect(b.merged(const <String, String>{a: 'K3'})[a], 'K4', reason: 'vor dem Echo der Korrektur');
      b.synced(const <String, String>{a: 'K4'});
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isTrue, reason: 'ein neuer Vorfall');
    });

    test('ein Wert, den dieses Gerät nie gesendet hat, löst keine Korrektur aus', () {
      final b = twoWrites();
      b.synced(const <String, String>{a: 'K9'});
      expect(b.hasStale, isFalse);
      expect(b.merged(const <String, String>{a: 'K9'})[a], 'K9');
    });

    test('ein vor dem Akzeptieren unverändert mitgetragener Wert ist ein eigener (Probe C1 der Prüfung); ein nach dem Akzeptieren mitgetragener Wert eines anderen Geräts nicht', () {
      final b = IdentityPinBook();
      b.sending(const <String, String>{a: 'K1', '@c:x': 'K2'}); // Erstpin eines anderen Mitglieds, trägt a: K1 mit
      b.sending(const <String, String>{a: 'K3'});
      b.sent();
      b.sent();
      b.accept(a, 'K3', base: 'K1');
      b.synced(const <String, String>{a: 'K1', '@c:x': 'K2'});
      expect(b.hasStale, isTrue);
      expect(b.merged(const <String, String>{a: 'K1'})[a], 'K3');
      final c = IdentityPinBook();
      c.sending(const <String, String>{a: 'K3'});
      c.sent();
      c.accept(a, 'K3', base: 'K1');
      c.synced(const <String, String>{a: 'K5'}); // ein anderes eigenes Gerät entscheidet K5
      c.sending(const <String, String>{a: 'K5', '@c:x': 'K2'}); // ein späteres Schreiben trägt K5 mit
      c.sent();
      c.synced(const <String, String>{a: 'K5', '@c:x': 'K2'});
      expect(c.hasStale, isFalse);
    });

    test('auch gescheiterte Korrektur-Versuche zählen: nach maxCorrections Versuchen keine weiteren', () {
      final b = twoWrites();
      for (var i = 0; i < IdentityPinBook.maxCorrections; i++) {
        b.synced(const <String, String>{a: 'K3'});
        expect(b.hasStale, isTrue);
        b.sending(b.merged(const <String, String>{a: 'K3'}), persist: true);
        b.failed();
        b.sent();
      }
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isFalse);
      expect(b.merged(const <String, String>{a: 'K3'})[a], 'K4', reason: 'der Inhalt trägt weiter den akzeptierten Wert');
      // Ein gelungenes Schreiben (Netz wieder da) setzt die Fehlschläge zurück.
      final other = b.merged(const <String, String>{a: 'K3'});
      b.sending(other);
      b.persisted(other);
      b.sent();
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isTrue);
    });

    test('höchstens maxCorrections Korrekturen je Entscheidung; ein neues Akzeptieren gibt neues Budget', () {
      final b = twoWrites();
      for (var i = 0; i < IdentityPinBook.maxCorrections; i++) {
        b.synced(const <String, String>{a: 'K4'});
        b.synced(const <String, String>{a: 'K3'});
        expect(b.hasStale, isTrue);
        final body = b.merged(const <String, String>{a: 'K3'});
        b.sending(body, persist: true);
        b.persisted(body);
        b.sent();
      }
      b.synced(const <String, String>{a: 'K4'});
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isFalse);
      b.accept(a, 'K4', base: 'K3');
      b.synced(const <String, String>{a: 'K3'});
      expect(b.hasStale, isTrue);
    });

    test('ein geschriebener erster Pin bleibt im Inhalt, bis der Sync-Stand ihn zeigt (Schreiben aus nachhinkender Sicht)', () {
      final b = IdentityPinBook()..remember('@c:x', 'K2');
      final body = b.merged(const <String, String>{});
      b.sending(body, persist: true);
      b.persisted(body);
      b.sent();
      expect(b.hasPending, isFalse);
      expect(b.merged(const <String, String>{a: 'K1'})['@c:x'], 'K2', reason: 'der Sync-Stand kennt cara noch nicht');
      b.synced(const <String, String>{'@c:x': 'K7'});
      expect(b.merged(const <String, String>{'@c:x': 'K7'})['@c:x'], 'K7', reason: 'sobald der Sync-Stand einen Eintrag zeigt, gilt er');
    });

    test('gescheitertes Schreiben: failed meldet, ob es ein Korrektur-Versuch war', () {
      final b = twoWrites();
      b.sending(const <String, String>{'@c:x': 'K2'}, persist: true);
      expect(b.failed(), 0, reason: 'erster Pin, keine Korrektur');
      b.sent();
      b.synced(const <String, String>{a: 'K3'});
      b.sending(b.merged(const <String, String>{a: 'K3'}), persist: true);
      expect(b.failed(), 1, reason: 'erster Fehlschlag dieser Korrektur');
      b.sent();
    });

    test('nach dem Austritt trägt ein Schreiben für das Ex-Mitglied nicht mehr den korrigierten Wert; reaccept gibt neues Budget', () {
      final b = twoWrites();
      b.synced(const <String, String>{a: 'K4'}); // räumt den offenen Eintrag (#703 hielte ihn sonst für Ex-Mitglieder)
      b.synced(const <String, String>{a: 'K3'});
      final body = b.merged(const <String, String>{a: 'K3'});
      b.sending(body, persist: true);
      b.persisted(body);
      b.sent();
      expect(b.merged(const <String, String>{a: 'K3'})[a], 'K4', reason: 'korrigiert, Echo steht aus');
      b.synced(const <String, String>{a: 'K3'}, isMember: (_) => false);
      expect(b.merged(const <String, String>{a: 'K3'})[a], 'K3', reason: 'Ex-Mitglied: #711 schreibt nichts');
      b.reaccept(a, 'K5');
      b.synced(const <String, String>{a: 'K3'}, isMember: (_) => true);
      expect(b.hasStale, isTrue, reason: 'neues Budget, kein alter Korrektur-Vermerk');
      expect(b.merged(const <String, String>{a: 'K3'})[a], 'K5');
    });

    test('Abschluss-Schreiben: nach gleichzeitig unterwegs befindlichen Schreibvorgängen fällig, trägt die Ziele (auch fehlende), erledigt nach Erfolg', () {
      final b = IdentityPinBook()..remember('@c:x', 'K2');
      final first = b.merged(const <String, String>{});
      b.sending(first, persist: true); // erster Pin für c
      b.sending(const <String, String>{a: 'K3'}); // Akzeptieren für a, gleichzeitig unterwegs
      b.sent();
      b.persisted(first);
      expect(b.hasStale, isFalse, reason: 'noch ein Schreiben unterwegs');
      b.sent();
      b.accept(a, 'K3', base: null);
      b.synced(const <String, String>{a: 'K3'}); // das ältere Schreiben ohne c wurde zuletzt verarbeitet
      expect(b.hasStale, isTrue, reason: 'Abschluss-Schreiben fällig');
      final closing = b.merged(const <String, String>{a: 'K3'});
      expect(closing, <String, String>{a: 'K3', '@c:x': 'K2'});
      b.sending(closing, persist: true);
      b.persisted(closing);
      b.sent();
      b.synced(const <String, String>{a: 'K3', '@c:x': 'K2'});
      expect(b.hasStale, isFalse, reason: 'erledigt');
      expect(b.hasPending, isFalse);
    });

    test('Abschluss-Schreiben: ein Wert eines anderen eigenen Geräts bleibt; ein Fehlschlag zählt, nach drei Fehlschlägen keins mehr', () {
      final b = IdentityPinBook();
      b.sending(const <String, String>{a: 'K3'});
      b.sending(const <String, String>{a: 'K4'});
      b.sent();
      b.sent();
      b.accept(a, 'K4', base: null);
      b.synced(const <String, String>{a: 'K9'}); // nie von diesem Gerät gesendet
      expect(b.hasStale, isTrue);
      expect(b.merged(const <String, String>{a: 'K9'})[a], 'K9', reason: 'fremde Entscheidung bleibt');
      for (var i = 1; i <= IdentityPinBook.maxCorrections; i++) {
        b.sending(b.merged(const <String, String>{a: 'K9'}), persist: true);
        expect(b.failed(), i);
        b.sent();
      }
      b.synced(const <String, String>{a: 'K9'});
      expect(b.hasStale, isFalse);
    });

    test('reaccept ohne offenen Eintrag macht den neuen Wert zum Korrekturziel, korrigiert wird nur für Mitglieder; clear setzt alles zurück', () {
      final b = twoWrites();
      b.synced(const <String, String>{a: 'K4'});
      b.reaccept(a, 'K5'); // im Fremden-Zweig (nach dem Austritt) akzeptiert
      b.synced(const <String, String>{a: 'K3'}, isMember: (_) => false);
      expect(b.hasStale, isFalse, reason: 'kein Mitglied: kein Schreiben');
      b.synced(const <String, String>{a: 'K3'}, isMember: (_) => true);
      expect(b.hasStale, isTrue, reason: 'nach dem Wiederbeitritt');
      expect(b.merged(const <String, String>{a: 'K3'})[a], 'K5');
      final c = twoWrites()..clear();
      c.synced(const <String, String>{a: 'K3'});
      expect(c.hasStale, isFalse);
      expect(c.hasPending, isFalse);
    });

    test('fehlender Eintrag zu einem akzeptierten Wert: nur bei geändertem Sync-Stand ersetzt, ohne gleichzeitig unterwegs gewesene Schreibvorgänge (Lücke aus der Mutationsprobe M10)', () {
      const other = '@b:x';
      final b = IdentityPinBook()..synced(const <String, String>{});
      b.accept(a, 'K2', base: null);
      b.synced(const <String, String>{}); // Sync-Stand unverändert: nur das Echo steht aus
      expect(b.hasStale, isFalse);
      b.synced(const <String, String>{other: 'K1'}); // der Sync-Stand hat sich geändert, der Eintrag fehlt weiter
      expect(b.hasStale, isTrue, reason: 'ein älteres Schreiben ohne den Eintrag wurde zuletzt verarbeitet');
      expect(b.merged(const <String, String>{other: 'K1'})[a], 'K2');
    });

    test('ein geschriebener erster Pin ist Korrekturziel, auch nachdem der Sync-Stand ihn gezeigt hat und er danach fehlt (Lücke aus der Mutationsprobe M13)', () {
      const other = '@b:x';
      final b = IdentityPinBook()..synced(const <String, String>{});
      b.remember(a, 'K2');
      final body = b.merged(const <String, String>{});
      b.sending(body, persist: true);
      b.persisted(body);
      b.sent();
      b.synced(<String, String>{a: 'K2'}); // Echo: der geschriebene Pin ist nicht mehr nötig
      expect(b.hasStale, isFalse);
      b.synced(const <String, String>{other: 'K1'}); // ein älteres eigenes Schreiben ohne den Eintrag wurde zuletzt verarbeitet
      expect(b.hasStale, isTrue);
      expect(b.merged(const <String, String>{other: 'K1'})[a], 'K2');
    });
  });
}

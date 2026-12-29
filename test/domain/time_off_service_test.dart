import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_calc.dart';
import 'package:family_nexus/domain/time_off_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_time_off_store.dart';
import '../support/time_off_fixtures.dart';

/// #604, E-121: Rechte, Schlüsselräume, Entfernen, Grenzen.
void main() {
  late MemoryTimeOffStore store;
  late Map<String, Role> roles;
  var ids = 0;

  final today = DateTime.utc(2026, 7, 1);
  final from = DateTime.utc(2026, 7, 10);
  final to = DateTime.utc(2026, 7, 20);

  setUp(() {
    store = MemoryTimeOffStore();
    roles = <String, Role>{timeOffAnna: Role.moderator, timeOffBen: Role.member, timeOffCara: Role.member};
    ids = 0;
  });

  TimeOffService service(String me, {MemoryTimeOffStore? on}) => TimeOffService(
        store: on ?? store,
        myUserId: me,
        roleOf: (id) => roles[id],
        today: () => today,
        clock: () => timeOffAt,
        idGenerator: () => timeOffId(900000 + ++ids),
      );

  Matcher fails(TimeOffError e) => throwsA(isA<TimeOffException>().having((x) => x.error, 'error', e));

  bool visible(MemoryTimeOffStore s, String owner, String id) =>
      TimeOffCalc.between(s.entries.values, DateTime.utc(2000), DateTime.utc(2100), showsLeaveOf: (_) => true)
          .values
          .any((day) => day.any((h) => h.entry.owner == owner && h.entry.id == id));

  Future<void> receive(MemoryTimeOffStore s, Iterable<TimeOff> entries) async {
    final svc = service(timeOffCara, on: s);
    for (final t in entries) {
      await svc.applyIncoming(t);
    }
  }

  group('Schreiben', () {
    test('Moderator: Ferien anlegen, ändern, löschen; Name wird normalisiert', () async {
      final anna = service(timeOffAnna);
      final h = await anna.createHoliday(name: '  Sommer \n ferien ', from: from, to: to);
      expect((h.kind, h.owner, h.name, h.version, h.by), (TimeOffKind.holiday, '', 'Sommer ferien', 1, timeOffAnna));
      final h2 = await anna.updateHoliday(h.id, name: 'Herbst', from: from, to: from);
      expect((h2.name, h2.to, h2.version), ('Herbst', from, 2));
      await anna.deleteHoliday(h.id);
      final gone = (await store.get(TimeOffKind.holiday, '', h.id))!;
      expect((gone.deleted, gone.version, gone.name), (true, 3, ''));
      await expectLater(anna.deleteHoliday(h.id), fails(TimeOffError.notFound));
      await expectLater(anna.updateHoliday(h.id, name: 'x', from: from, to: to), fails(TimeOffError.notFound));
    });

    test('Mitglied und unbekannte Rolle: keine Ferien, kein Entfernen', () async {
      await receive(store, <TimeOff>[holiday(), leave(owner: timeOffCara)]);
      for (final role in <Role?>[Role.member, null]) {
        role == null ? roles.remove(timeOffBen) : roles[timeOffBen] = role;
        final ben = service(timeOffBen);
        await expectLater(ben.createHoliday(name: 'x', from: from, to: to), fails(TimeOffError.notAllowed));
        await expectLater(ben.updateHoliday(timeOffId(1), name: 'x', from: from, to: to), fails(TimeOffError.notAllowed));
        await expectLater(ben.deleteHoliday(timeOffId(1)), fails(TimeOffError.notAllowed));
        await expectLater(ben.removeLeave(timeOffCara, timeOffId(1)), fails(TimeOffError.notAllowed));
      }
      expect(store.entries, hasLength(2));
    });

    test('Urlaub: jeder für sich, ohne Namen möglich; fremder Urlaub ist unerreichbar', () async {
      final ben = service(timeOffBen);
      final l = await ben.createLeave(from: from, to: to);
      expect((l.owner, l.by, l.name), (timeOffBen, timeOffBen, ''));
      expect((await ben.updateLeave(l.id, from: from, to: from, name: 'Ostsee')).name, 'Ostsee');
      for (final other in <String>[timeOffAnna, timeOffCara]) {
        await expectLater(service(other).updateLeave(l.id, from: from, to: to), fails(TimeOffError.notFound));
        await expectLater(service(other).deleteLeave(l.id), fails(TimeOffError.notFound));
      }
      await ben.deleteLeave(l.id);
      expect((await store.get(TimeOffKind.leave, timeOffBen, l.id))!.deleted, isTrue);
    });

    test('ungültige Eingaben schreiben nichts', () async {
      final anna = service(timeOffAnna);
      await expectLater(anna.createHoliday(name: '  ', from: from, to: to), fails(TimeOffError.invalid));
      await expectLater(anna.createHoliday(name: 'x', from: to, to: from), fails(TimeOffError.invalid));
      await expectLater(anna.createLeave(from: DateTime.utc(2026), to: DateTime.utc(2027, 1, 2)), fails(TimeOffError.invalid));
      expect(store.entries, isEmpty);
    });

    test('Änderungen laufen nacheinander', () async {
      final ben = service(timeOffBen);
      final l = await ben.createLeave(from: from, to: to);
      await Future.wait<Object?>(<Future<Object?>>[for (var i = 0; i < 5; i++) ben.updateLeave(l.id, from: from, to: to, name: '$i')]);
      expect((await store.get(TimeOffKind.leave, timeOffBen, l.id))!.version, 6);
    });
  });

  group('Rechte beim Empfang', () {
    test('Ferien, auch ihre Löschmarke, und Entfernen nur von Moderatoren', () async {
      final cara = service(timeOffCara);
      expect(await cara.applyIncoming(holiday(by: timeOffBen)), isFalse);
      expect(await cara.applyIncoming(removal(owner: timeOffCara, by: timeOffBen)), isFalse);
      expect(await cara.applyIncoming(holiday(by: '@fremd:fake.test')), isFalse, reason: 'unbekannte Rolle');
      expect(store.entries, isEmpty);
      expect(await cara.applyIncoming(holiday()), isTrue);
      expect(await cara.applyIncoming(tombstoneOf(holiday(), by: timeOffBen)), isFalse);
      expect((await store.get(TimeOffKind.holiday, '', timeOffId(1)))!.deleted, isFalse);
    });

    test('Urlaub nur vom Besitzer, ohne Blick auf Rolle oder Mitgliedschaft', () async {
      final cara = service(timeOffCara);
      expect(await cara.applyIncoming(leave(by: timeOffAnna)), isFalse, reason: 'auch kein Moderator');
      expect(await cara.applyIncoming(leave()), isTrue);
      expect(await cara.applyIncoming(leave(owner: '@weg:fake.test')), isTrue, reason: 'Ausgetretene: nur die Anzeige hängt daran');
    });

    test('Entfernen mit owner == by wird wie jedes andere angenommen', () async {
      expect(await service(timeOffCara).applyIncoming(removal(owner: timeOffAnna)), isTrue);
    });

    test('Empfangenes gilt als gesendet; dieselbe Fassung noch einmal ändert nichts', () async {
      final cara = service(timeOffCara);
      expect(await cara.applyIncoming(leave(version: 3)), isTrue);
      expect(await store.pending(), isEmpty);
      expect(await cara.applyIncoming(leave(version: 3)), isFalse);
    });
  });

  group('Schlüsselräume', () {
    test('ein Urlaub mit der id fremder Ferien oder fremden Urlaubs trifft das Original nie, in jeder Reihenfolge', () async {
      final originals = <TimeOff>[holiday(), leave()];
      for (final attack in <TimeOff>[leave(owner: timeOffCara, version: 9), tombstoneOf(leave(owner: timeOffCara), version: 99)]) {
        for (final order in permutations(<TimeOff>[...originals, attack])) {
          final s = MemoryTimeOffStore();
          await receive(s, order);
          expect(s.entries.values.toSet(), <TimeOff>{...originals, attack});
          expect(visible(s, '', timeOffId(1)) && visible(s, timeOffBen, timeOffId(1)), isTrue);
        }
      }
    });
  });

  group('Reihenfolge und Entfernen', () {
    test('Löschmarke vor dem Original: bleibt gelöscht, auch gegen eine spätere höhere Fassung', () async {
      await receive(store, <TimeOff>[tombstoneOf(leave(), version: 2), leave(), leave(version: 50, to: DateTime.utc(2027))]);
      expect((await store.get(TimeOffKind.leave, timeOffBen, timeOffId(1)))!.deleted, isTrue);
    });

    test('verkürzte Fassung, danach die alte mit späterem Ende: die alte gewinnt nicht', () async {
      final short = leave(version: 2, to: DateTime.utc(2026, 7, 11));
      await receive(store, <TimeOff>[short, leave(to: DateTime.utc(2026, 12, 31))]);
      expect(store.entries.values.single, short);
    });

    test('Entfernen vor oder nach dem Urlaub: beide Zeilen bleiben, der Urlaub ist unsichtbar, auch in höherer Fassung', () async {
      for (final order in permutations(<TimeOff>[leave(), removal(), leave(version: 3, to: DateTime.utc(2026, 9, 1))])) {
        final s = MemoryTimeOffStore();
        await receive(s, order);
        expect(s.entries, hasLength(2));
        expect((await s.get(TimeOffKind.leave, timeOffBen, timeOffId(1)))!.version, 3);
        expect(visible(s, timeOffBen, timeOffId(1)), isFalse);
      }
    });

    test('Moderator entfernt fremden Urlaub, auch den eines Ausgetretenen und eines Moderators', () async {
      roles[timeOffCara] = Role.moderator;
      roles.remove(timeOffBen);
      await receive(store, <TimeOff>[leave(), leave(owner: timeOffCara)]);
      final anna = service(timeOffAnna);
      await anna.removeLeave(timeOffBen, timeOffId(1));
      await anna.removeLeave(timeOffCara, timeOffId(1));
      expect(await anna.isRemoved(timeOffBen, timeOffId(1)), isTrue);
      expect(visible(store, timeOffBen, timeOffId(1)) || visible(store, timeOffCara, timeOffId(1)), isFalse);
      expect((await store.pending()).map((t) => t.kind).toSet(), <TimeOffKind>{TimeOffKind.removal});
    });

    test('removeLeave: eigener Urlaub ist ungültig; unbekannt, gelöscht oder schon entfernt nicht gefunden', () async {
      final anna = service(timeOffAnna);
      final own = await anna.createLeave(from: from, to: to);
      await expectLater(anna.removeLeave(timeOffAnna, own.id), fails(TimeOffError.invalid));
      await expectLater(anna.removeLeave(timeOffBen, timeOffId(1)), fails(TimeOffError.notFound));
      await receive(store, <TimeOff>[leave()]);
      await anna.removeLeave(timeOffBen, timeOffId(1));
      await expectLater(anna.removeLeave(timeOffBen, timeOffId(1)), fails(TimeOffError.notFound));
      await receive(store, <TimeOff>[tombstoneOf(leave(id: timeOffId(2)))]);
      await expectLater(anna.removeLeave(timeOffBen, timeOffId(2)), fails(TimeOffError.notFound));
    });

    test('der Besitzer kann einen entfernten Urlaub nicht ändern', () async {
      final ben = service(timeOffBen);
      final l = await ben.createLeave(from: from, to: to);
      await receive(store, <TimeOff>[removal(id: l.id)]);
      await expectLater(ben.updateLeave(l.id, from: from, to: to), fails(TimeOffError.notFound));
    });

    for (final version in <int>[1, TimeOff.maxVersion]) {
      test('der Besitzer löscht einen entfernten Urlaub (Version $version): Löschmarke wartet, das Entfernen bleibt', () async {
        final mine = leave(version: version);
        await receive(store, <TimeOff>[mine, removal()]);
        final before = await store.counts(TimeOffKind.leave, timeOffBen);
        final ben = service(timeOffBen);
        await ben.deleteLeave(timeOffId(1));
        final gone = (await store.get(TimeOffKind.leave, timeOffBen, timeOffId(1)))!;
        expect((gone.deleted, gone.version), (true, version == 1 ? 2 : TimeOff.maxVersion));
        expect(await store.pending(), <TimeOff>[gone]);
        expect(await store.get(TimeOffKind.removal, timeOffBen, timeOffId(1)), removal());
        expect(await store.counts(TimeOffKind.leave, timeOffBen), before);
        expect(visible(store, timeOffBen, timeOffId(1)), isFalse);
        await expectLater(ben.deleteLeave(timeOffId(1)), fails(TimeOffError.notFound));
      });
    }

    test('alle 24 Reihenfolgen von v1, v2, Entfernen und Löschmarke enden gleich, ob das Entfernen gilt oder nicht', () async {
      final v1 = leave();
      final v2 = leave(version: 2);
      final dead = tombstoneOf(v2);
      for (final moderator in <bool>[true, false]) {
        roles[timeOffAnna] = moderator ? Role.moderator : Role.member;
        for (final order in permutations(<TimeOff>[v1, v2, removal(), dead])) {
          final s = MemoryTimeOffStore();
          await receive(s, order);
          expect(s.entries.values.toSet(), <TimeOff>{dead, if (moderator) removal()}, reason: '$order');
        }
      }
      // Vergleich: ohne Löschmarke und mit verworfenem Entfernen ist der Urlaub sichtbar.
      final s = MemoryTimeOffStore();
      await receive(s, <TimeOff>[v1, v2, removal()]);
      expect(visible(s, timeOffBen, timeOffId(1)), isTrue);
    });

    test('nach dem Löschen: Entfernen durch den Moderator nicht gefunden, ein eintreffendes Entfernen wird gespeichert', () async {
      await receive(store, <TimeOff>[leave(), tombstoneOf(leave())]);
      await expectLater(service(timeOffAnna).removeLeave(timeOffBen, timeOffId(1)), fails(TimeOffError.notFound));
      await receive(store, <TimeOff>[removal()]);
      expect(await store.get(TimeOffKind.removal, timeOffBen, timeOffId(1)), removal());
      expect(visible(store, timeOffBen, timeOffId(1)), isFalse);
    });
  });

  group('Grenzen beim Empfang', () {
    void fill(TimeOffKind kind, int n, {String Function(int i)? owner}) {
      for (var i = 0; i < n; i++) {
        final o = owner?.call(i) ?? timeOffBen;
        final id = timeOffId(1000 + i);
        final t = switch (kind) {
          TimeOffKind.holiday => holiday(id: id),
          TimeOffKind.leave => leave(owner: o, id: id),
          TimeOffKind.removal => removal(owner: o, id: id),
        };
        // Löschmarken zählen mit: jeder zweite Datensatz ist eine.
        store.entries[(kind, t.owner, id)] = i.isOdd && kind != TimeOffKind.removal ? tombstoneOf(t) : t;
      }
    }

    test('301. Urlaub je Besitzer verworfen, ob Mitglied oder nicht; bekannte Schlüssel, Ferien und andere bleiben annehmbar', () async {
      fill(TimeOffKind.leave, 299);
      final cara = service(timeOffCara);
      expect(await cara.applyIncoming(leave(id: timeOffId(1))), isTrue, reason: 'der 300.');
      for (final role in <Role?>[Role.member, null, Role.member]) {
        role == null ? roles.remove(timeOffBen) : roles[timeOffBen] = role;
        expect(await cara.applyIncoming(leave(id: timeOffId(2))), isFalse, reason: '$role');
      }
      expect(await cara.applyIncoming(leave(id: timeOffId(1), version: 2)), isTrue);
      expect(await cara.applyIncoming(leave(id: timeOffId(1001), version: 9)), isFalse, reason: 'Löschmarke lebt nicht wieder auf');
      expect(await cara.applyIncoming(holiday()), isTrue);
      expect(await cara.applyIncoming(leave(owner: timeOffCara, id: timeOffId(2))), isTrue);
    });

    test('501. Ferien-Datensatz verworfen', () async {
      fill(TimeOffKind.holiday, 499);
      final cara = service(timeOffCara);
      expect(await cara.applyIncoming(holiday(id: timeOffId(1))), isTrue);
      expect(await cara.applyIncoming(holiday(id: timeOffId(2))), isFalse);
    });

    test('301. Entfernen je Besitzer und 3001. insgesamt verworfen', () async {
      fill(TimeOffKind.removal, 299);
      final cara = service(timeOffCara);
      expect(await cara.applyIncoming(removal(id: timeOffId(1))), isTrue);
      expect(await cara.applyIncoming(removal(id: timeOffId(2))), isFalse);
      expect(await cara.applyIncoming(removal(owner: timeOffCara, id: timeOffId(2))), isTrue);
      store.entries.clear();
      fill(TimeOffKind.removal, 2999, owner: (i) => '@u$i:fake.test');
      expect(await cara.applyIncoming(removal(id: timeOffId(1))), isTrue);
      expect(await cara.applyIncoming(removal(owner: timeOffCara, id: timeOffId(2))), isFalse);
    });

    test('kein „aktiv“ beim Empfang: der 51. lebende Urlaub trifft vor der Löschmarke eines alten ein', () async {
      await receive(store, <TimeOff>[for (var i = 1; i <= 51; i++) leave(id: timeOffId(i))]);
      expect(store.entries, hasLength(51));
    });
  });

  group('Grenzen beim Schreiben', () {
    final past = (from: DateTime.utc(2026, 1, 1), to: DateTime.utc(2026, 1, 2));

    void put(TimeOff t) => store.entries[(t.kind, t.owner, t.id)] = t;

    test('51. laufender oder künftiger Urlaub scheitert; vergangene, entfernte und fremde zählen nicht', () async {
      for (var i = 0; i < 49; i++) {
        put(leave(id: timeOffId(1000 + i)));
        put(leave(id: timeOffId(2000 + i), from: past.from, to: past.to));
        put(leave(owner: timeOffCara, id: timeOffId(3000 + i)));
      }
      put(leave(id: timeOffId(4000)));
      put(removal(id: timeOffId(4000)));
      final ben = service(timeOffBen);
      final last = await ben.createLeave(from: today, to: today);
      await expectLater(ben.createLeave(from: from, to: to), fails(TimeOffError.limit));
      await ben.createLeave(from: past.from, to: past.to);
      // Die eigene Zeile zählt nicht doppelt: Ändern geht auch an der Grenze.
      await ben.updateLeave(last.id, from: from, to: to);
      await expectLater(ben.updateLeave(timeOffId(2000), from: from, to: to), fails(TimeOffError.limit));
      await ben.updateLeave(timeOffId(2000), from: past.from, to: past.from);
      // Mehr als 50 (zwei Geräte): Ändern ohne Zuwachs gelingt weiter.
      put(leave(id: timeOffId(5000)));
      await ben.updateLeave(last.id, from: from, to: from);
    });

    test('101. laufende oder künftige Ferien scheitern', () async {
      for (var i = 0; i < 99; i++) {
        put(holiday(id: timeOffId(1000 + i)));
      }
      final anna = service(timeOffAnna);
      await anna.createHoliday(name: 'x', from: from, to: to);
      await expectLater(anna.createHoliday(name: 'x', from: from, to: to), fails(TimeOffError.limit));
    });

    test('voller Schlüsselraum: Urlaub, Ferien, Entfernen je Besitzer und insgesamt', () async {
      final ben = service(timeOffBen);
      final anna = service(timeOffAnna);
      for (var i = 0; i < 300; i++) {
        put(tombstoneOf(leave(id: timeOffId(1000 + i))));
      }
      await expectLater(ben.createLeave(from: from, to: to), fails(TimeOffError.limit));
      for (var i = 0; i < 500; i++) {
        put(tombstoneOf(holiday(id: timeOffId(1000 + i))));
      }
      await expectLater(anna.createHoliday(name: 'x', from: from, to: to), fails(TimeOffError.limit));
      put(leave(owner: timeOffCara));
      for (var i = 0; i < 300; i++) {
        put(removal(owner: timeOffCara, id: timeOffId(1000 + i)));
      }
      await expectLater(anna.removeLeave(timeOffCara, timeOffId(1)), fails(TimeOffError.limit));
      store.entries.clear();
      put(leave());
      for (var i = 0; i < 3000; i++) {
        put(removal(owner: '@u$i:fake.test', id: timeOffId(1000 + i)));
      }
      await expectLater(anna.removeLeave(timeOffBen, timeOffId(1)), fails(TimeOffError.limit));
    });

    test('bei der Höchstversion ist Ändern unmöglich, Löschen nicht', () async {
      put(leave(version: TimeOff.maxVersion));
      await store.markPublished(leave(version: TimeOff.maxVersion));
      final ben = service(timeOffBen);
      await expectLater(ben.updateLeave(timeOffId(1), from: from, to: to), fails(TimeOffError.limit));
      await ben.deleteLeave(timeOffId(1));
      expect((await store.pending()).single.deleted, isTrue);
    });
  });
}

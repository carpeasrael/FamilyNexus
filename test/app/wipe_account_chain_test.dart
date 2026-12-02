import 'dart:async';

import 'package:family_nexus/domain/calendar_signal.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/domain/shopping.dart';
import 'package:family_nexus/domain/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_shopping_store.dart';
import '../support/test_app.dart';

const String _ben = '@ben:fake.test';

/// Einkaufs-Ablage, deren `get` der Test anhalten kann: Ein eingegangenes Signal bleibt so in der Warteschlange stehen.
class _HoldingShopping extends MemoryShoppingStore {
  Completer<void>? gate;
  final Completer<void> entered = Completer<void>();

  @override
  Future<ShoppingItem?> get(String id) async {
    final g = gate;
    if (g != null) {
      if (!entered.isCompleted) entered.complete();
      await g.future;
    }
    return super.get(id);
  }
}

/// #671, Teil 2: `AppServices.wipeAccountData` ist ein Glied der Kette der Ansprüche. Der Löschlauf wartet auf die
/// Warteschlangen der geschlossenen Familiendienste und ist fertig, bevor der Anspruch des nächsten Kontos liest.
/// Das Löschen ist ein Fake (`debugWipeAccountData`): Die Tests gelten der Reihenfolge, unabhängig von Teil 3.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(TimeZones.ensureInitialized);

  final at = DateTime.utc(2026, 11, 1, 12);

  ShoppingSignal milk() => ShoppingSignal(
        _ben,
        at,
        ShoppingCodec.encode(ShoppingItem(id: '00000000-0000-4000-8000-00000000f00d', title: 'Milch', by: _ben, updatedAt: at)),
      );

  /// Öffnet die Dienste und lässt ein eingegangenes Signal in der Warteschlange des Einkaufszettels hängen.
  Future<void> holdQueue(TestApp app, _HoldingShopping store) async {
    await app.services.openCalendar();
    store.gate = Completer<void>();
    app.gateway.injectSignal(milk());
    await store.entered.future;
  }

  void release(_HoldingShopping store) {
    final gate = store.gate;
    store.gate = null;
    if (gate != null && !gate.isCompleted) gate.complete();
  }

  test('das Löschen beginnt erst, wenn die Warteschlangen der geschlossenen Familiendienste ausgelaufen sind', () async {
    final store = _HoldingShopping();
    final app = await buildTestApp(shoppingItems: store);
    addTearDown(() {
      release(store);
      app.services.closeCalendar();
    });
    final files = app.services.files as FakeFileAccess;
    await holdQueue(app, store);
    List<String>? atWipe;
    app.services.debugWipeAccountData = () async => atWipe = store.items.values.map((i) => i.title).toList();

    // Wie `AppRoot` nach dem Sitzungsende (app_root.dart): schließen, dann löschen.
    app.services.closeCalendar(cancelReminders: true);
    app.services.closeContacts();
    final done = app.services.wipeAccountData();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(atWipe, isNull, reason: 'die Warteschlange des Einkaufszettels läuft noch aus');
    expect(files.cleared, 0, reason: 'auch das Aufräumen der Temp-Dateien gehört zum Glied');

    release(store);
    await done;
    expect(atWipe, <String>['Milch'], reason: 'der Nachzügler hat vor dem Löschen geschrieben, nicht danach');
    expect(files.cleared, 1);
  });

  test('der Löschlauf ist fertig, bevor der Anspruch des nächsten Kontos läuft (kein Löschen nach dem Anspruch)', () async {
    final log = <String>[];
    final app = await buildTestApp(familyDataClaim: (owner) async => log.add('Anspruch $owner'));
    final files = app.services.files as FakeFileAccess;
    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
      app.services.closeCalendar();
    });
    files.onClear = () => gate.future;
    app.services.debugWipeAccountData = () async => log.add('Löschen');

    // Der Server beendet Annas Sitzung, Ben meldet sich an.
    app.gateway.endSessionByServer();
    app.services.closeCalendar(cancelReminders: true);
    await app.gateway.login(server: ServerUrl.tryParse(app.server.host)!, username: 'ben', password: 'geheim456');
    await app.gateway.setUpSecurity();
    await app.gateway.createFamily('Familie Ben');
    final room = app.gateway.familyRoom!.id;

    final wipe = app.services.wipeAccountData();
    final open = app.services.openCalendar(); // direkt danach, ohne `await`
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(log, isEmpty, reason: 'der Anspruch wartet hinter dem Löschlauf, der am Aufräumen hängt');
    expect(app.services.calendar, isNull);

    gate.complete();
    await wipe;
    await open;
    expect(log, <String>['Löschen', 'Anspruch $_ben|$room']);
    expect(app.services.calendar, isNotNull);
  });

  test('ein Fehler im Löschlauf erreicht den Aufrufer und hält weder den folgenden Anspruch noch den nächsten Löschlauf auf', () async {
    final log = <String>[];
    final app = await buildTestApp(familyDataClaim: (owner) async => log.add('Anspruch'));
    addTearDown(app.services.closeCalendar);
    app.services.debugWipeAccountData = () async => throw StateError('gesperrt');

    final wipe = app.services.wipeAccountData();
    final open = app.services.openCalendar();
    await expectLater(wipe, throwsStateError);
    await open;
    expect(log, <String>['Anspruch']);
    expect(app.services.calendar, isNotNull);

    app.services.debugWipeAccountData = () async => log.add('Löschen');
    app.services.closeCalendar();
    await app.services.wipeAccountData();
    expect(log, <String>['Anspruch', 'Löschen']);
  });

  test('ein eingereihter Löschlauf wartet auch auf Dienste, die erst nach seinem Aufruf geschlossen wurden', () async {
    final store = _HoldingShopping();
    final app = await buildTestApp(shoppingItems: store);
    final files = app.services.files as FakeFileAccess;
    final first = Completer<void>();
    addTearDown(() {
      if (!first.isCompleted) first.complete();
      release(store);
      app.services.closeCalendar();
    });
    await holdQueue(app, store);
    var wiped = 0;
    app.services.debugWipeAccountData = () async => wiped++;

    // Ein erster Löschlauf hängt am Aufräumen; der zweite steht dahinter in der Kette.
    files.onClear = () => first.future;
    final one = app.services.wipeAccountData();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(files.cleared, 1, reason: 'der erste Lauf hängt am Aufräumen');
    files.onClear = null;
    final two = app.services.wipeAccountData();
    // Erst jetzt schließen die Familiendienste, ihre Warteschlange hängt noch.
    app.services.closeCalendar(cancelReminders: true);
    first.complete();
    await one;
    expect(wiped, 1);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(wiped, 1, reason: 'der zweite Lauf liest `_closing` bei der Ausführung, nicht beim Aufruf');

    release(store);
    await two;
    expect(wiped, 2);
  });

  test('der Vermerk keepAccountData gilt so, wie er beim Aufruf stand, auch wenn das Glied erst später läuft', () async {
    final app = await buildTestApp();
    final files = app.services.files as FakeFileAccess;
    final first = Completer<void>();
    addTearDown(() {
      if (!first.isCompleted) first.complete();
    });
    var wiped = 0;
    app.services.debugWipeAccountData = () async => wiped++;

    files.onClear = () => first.future;
    final one = app.services.wipeAccountData();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(files.cleared, 1, reason: 'der erste Lauf hängt am Aufräumen');
    files.onClear = null;
    app.services.keepAccountData = true;
    final two = app.services.wipeAccountData();
    app.services.keepAccountData = false; // eine Bestätigung, während der Lauf in der Kette wartet
    first.complete();
    await one;
    await two;
    expect(wiped, 1, reason: 'der zweite Lauf behält die Daten (#134)');
    expect(files.cleared, 2, reason: 'Temp-Dateien räumt jeder Lauf auf');
  });
}

import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/domain/calendar_event.dart';
import 'package:family_nexus/domain/registration.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/features/onboarding/account_create_step.dart';
import 'package:family_nexus/features/onboarding/login_step.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/shell_finders.dart';
import '../support/nav.dart';
import '../support/test_app.dart';

/// #663: Vorlesestruktur aller Bildschirme mit einem ExpansionTile, je zu- und aufgeklappt, unter Android, iOS und
/// macOS. Die Schnappschüsse in `expansion_tile_structure.snapshot.txt` wurden am Stand vor der Umstellung auf
/// `material_ui` aufgenommen (Flutter 3.50.1, `package:flutter/material.dart`). `material_ui` gibt dem Ansage-Knoten des
/// ExpansionTile unter Android einen eigenen Container; ohne `ExpansionSiblings` wandern benachbarte Texte in den
/// Elternknoten und werden vor allem anderen gelesen.
/// Ausnahme: Der Einladungsdialog (3) ist seit #766 neu aufgenommen; der Titel liegt im Bildlauf des Dialogs eine Ebene tiefer.
///
/// Die Bildschirme der angemeldeten App (1 bis 3) laufen mit freigeschalteten Kontakten, wie ausgeliefert; der
/// Familien-Schritt (4 bis 7) mit und ohne.
///
/// Neu aufnehmen (nur nach bewusster Änderung der Bildschirme): `FN_RECORD_STRUCTURE=1 flutter test <diese Datei>`.
const String _snapshotPath = 'test/features/expansion_tile_structure.snapshot.txt';
final bool _record = Platform.environment['FN_RECORD_STRUCTURE'] == '1';
final StringBuffer _recorded = StringBuffer();
Map<String, String>? _expected;

Map<String, String> _load() {
  final map = <String, String>{};
  String? key;
  final buf = StringBuffer();
  for (final line in File(_snapshotPath).readAsLinesSync()) {
    if (line.startsWith('== ')) {
      if (key != null) map[key] = buf.toString();
      key = line;
      buf.clear();
    } else {
      buf.writeln(line);
    }
  }
  if (key != null) map[key] = buf.toString();
  return map;
}

Finder byTypeName(String name) => find.byWidgetPredicate((w) => w.runtimeType.toString() == name);

void _visit(StringBuffer out, SemanticsNode n, int depth) {
  final d = n.getSemanticsData();
  final parts = <String>[
    if (d.label.isNotEmpty) 'L=${d.label.replaceAll('\n', ' | ')}',
    if (d.value.isNotEmpty) 'V=${d.value}',
    if (d.hint.isNotEmpty) 'H=${d.hint}',
    if (d.tooltip.isNotEmpty) 'T=${d.tooltip}',
    if (d.flagsCollection.isTextField) 'textfield',
    if (d.flagsCollection.isButton) 'button',
    if (d.flagsCollection.isLiveRegion) 'live',
    if (d.flagsCollection.isHeader) 'header',
    if (d.flagsCollection.isSelected == Tristate.isTrue) 'selected',
    if (d.flagsCollection.isEnabled == Tristate.isFalse) 'disabled',
    if (d.flagsCollection.isExpanded == Tristate.isTrue) 'expanded',
    if (d.flagsCollection.isExpanded == Tristate.isFalse) 'collapsed',
    if (d.hasAction(SemanticsAction.tap)) 'tap',
  ];
  out.writeln('${'  ' * depth}${parts.isEmpty ? '(leer)' : parts.join(' ')}');
  for (final c in n.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)) {
    _visit(out, c, depth + 1);
  }
}

void _check(String title, SemanticsNode node) {
  final key = '== $title [${defaultTargetPlatform.name}]';
  final out = StringBuffer();
  _visit(out, node, 1);
  if (_record) {
    _recorded
      ..writeln(key)
      ..write(out);
    return;
  }
  final expected = (_expected ??= _load())[key];
  expect(expected, isNotNull, reason: 'Schnappschuss „$key“ fehlt in $_snapshotPath');
  expect(out.toString(), expected, reason: 'Vorlesestruktur weicht ab: $key');
}

/// Ganzer Baum ab der Wurzel: so sind auch Beiträge sichtbar, die in einen Elternknoten wandern.
void dumpRoot(WidgetTester tester, String title) =>
    _check(title, tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);

/// Knoten des Schritts samt Teilbaum: dorthin wandern zusammengeführte Beiträge.
void dump(WidgetTester tester, String title, Finder f) => _check(title, tester.getSemantics(f));

Future<void> start(WidgetTester tester, TestApp app) async {
  tester.view.physicalSize = const Size(900, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FamilyNexusApp(services: app.services));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

final DateTime _now = DateTime.utc(2026, 3, 20, 10);

Future<void> open(WidgetTester tester, TestApp app, String entry) async {
  tester.view.physicalSize = const Size(900, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FamilyNexusApp(services: app.services));
  await tester.pumpAndSettle();
  await tester.tap(find.text(entry));
  await tester.pumpAndSettle();
  await continueFromServerStep(tester);
}

void main() {
  final variant = const TargetPlatformVariant(<TargetPlatform>{TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS});
  tearDownAll(() {
    if (_record) File(_snapshotPath).writeAsStringSync(_recorded.toString());
  });

  testWidgetsV('1 event_detail_parts.dart:213 Termin-Verlauf', variant, (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(clock: () => _now, contactsEnabled: true);
    await start(tester, app);
    final c = app.services.calendar!;
    final e = await c.create(
      title: 'Zahnarzt',
      start: DateTime.utc(2026, 3, 20, 14),
      end: DateTime.utc(2026, 3, 20, 15),
      visibility: EventVisibility.private,
    );
    await c.update(e.copyWith(title: 'Zahnarzt neu'));
    await tester.tap(navTab('Kalender'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zahnarzt neu').first);
    await tester.pumpAndSettle();
    expect(byTypeName('ExpansionTile'), findsOneWidget);
    dumpRoot(tester, '1 termin-detail, verlauf zu');
    await tapText(tester, find.textContaining('Letzte Änderungen auf diesem Gerät'));
    dumpRoot(tester, '1 termin-detail, verlauf auf');
    h.dispose();
  });

  testWidgetsV('2 family_screen.dart:470 Familie Erweitert', variant, (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(contactsEnabled: true);
    await start(tester, app);
    await openFamily(tester);
    expect(byTypeName('ExpansionTile'), findsOneWidget);
    dumpRoot(tester, '2 familie, erweitert zu');
    await tapText(tester, find.text('Erweitert'));
    dumpRoot(tester, '2 familie, erweitert auf');
    h.dispose();
  });

  testWidgetsV('3 invite_dialog.dart:174 Einladungsdialog Erweitert', variant, (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(contactsEnabled: true);
    await start(tester, app);
    await openFamily(tester);
    await tester.tap(find.text('Jemanden einladen'));
    await tester.pumpAndSettle();
    final dialog = byTypeName('AlertDialog');
    expect(dialog, findsOneWidget);
    final adv = find.descendant(of: dialog, matching: find.text('Erweitert'));
    expect(find.descendant(of: dialog, matching: byTypeName('ExpansionTile')), findsOneWidget);
    dumpRoot(tester, '3 einladungsdialog, erweitert zu');
    await tapText(tester, adv);
    dumpRoot(tester, '3 einladungsdialog, erweitert auf');
    h.dispose();
  });

  testWidgetsV('4 family_step.dart:236 Beitrittskarte Details', variant, (tester) async {
    final h = tester.ensureSemantics();
    final annaApp = await buildTestApp();
    final server = annaApp.server;
    server.now = () => DateTime.now().toUtc();
    final link = await annaApp.gateway.createInviteLink();
    final ben = await buildTestApp(loggedIn: false, server: server);
    await ben.gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
    await ben.gateway.setUpSecurity();
    await start(tester, ben);
    await tapText(tester, find.text('Beitreten'));
    await tester.enterText(find.byType(EditableText).first, link);
    await tester.pumpAndSettle();
    await tapText(tester, find.text('Weiter'));
    expect(find.text('Details'), findsOneWidget);
    expect(byTypeName('ExpansionTile'), findsOneWidget);
    dumpRoot(tester, '4 beitrittskarte, details zu');
    await tapText(tester, find.text('Details'));
    expect(find.text('@anna:fake.test'), findsOneWidget);
    dumpRoot(tester, '4 beitrittskarte, details auf');
    h.dispose();
  });

  testWidgetsV('5 family_step.dart:360 Beitreten Familien-Code', variant, (tester) async {
    final h = tester.ensureSemantics();
    final annaApp = await buildTestApp();
    final server = annaApp.server;
    final ben = await buildTestApp(loggedIn: false, server: server);
    await ben.gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
    await ben.gateway.setUpSecurity();
    await start(tester, ben);
    await tapText(tester, find.text('Beitreten'));
    expect(byTypeName('ExpansionTile'), findsOneWidget);
    dumpRoot(tester, '5 beitreten, familien-code zu');
    await tapText(tester, find.text('Ohne Link beitreten (Familien-Code)'));
    expect(find.textContaining('Frag einen Moderator'), findsOneWidget);
    dumpRoot(tester, '5 beitreten, familien-code auf');
    h.dispose();
  });

  // Mit freigeschalteten Kontakten (Auslieferungszustand) steht unter dem Schritt der Abschnitt „Ohne Familie
  // fortfahren“. Er muss von der Korrektur erfasst sein, sonst wandert sein Hinweis unter Android vor das Formular.
  testWidgetsV('6 Kontakte freigeschaltet: Auswahl, Beitreten Familien-Code', variant, (tester) async {
    final h = tester.ensureSemantics();
    final annaApp = await buildTestApp();
    final server = annaApp.server;
    final ben = await buildTestApp(loggedIn: false, server: server, contactsEnabled: true);
    await ben.gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
    await ben.gateway.setUpSecurity();
    await start(tester, ben);
    expect(find.text('Ohne Familie fortfahren (nur Kontakte)'), findsOneWidget);
    expect(byTypeName('ExpansionTile'), findsNothing);
    dumpRoot(tester, '6 kontakte, auswahl gründen (kein ExpansionTile)');
    await tapText(tester, find.text('Beitreten'));
    expect(byTypeName('ExpansionTile'), findsOneWidget);
    dumpRoot(tester, '6 kontakte, beitreten, familien-code zu');
    await tapText(tester, find.text('Ohne Link beitreten (Familien-Code)'));
    expect(find.textContaining('Frag einen Moderator'), findsOneWidget);
    dumpRoot(tester, '6 kontakte, beitreten, familien-code auf');
    h.dispose();
  });

  testWidgetsV('7 Kontakte freigeschaltet: Beitrittskarte Details', variant, (tester) async {
    final h = tester.ensureSemantics();
    final annaApp = await buildTestApp();
    final server = annaApp.server;
    server.now = () => DateTime.now().toUtc();
    final link = await annaApp.gateway.createInviteLink();
    final ben = await buildTestApp(loggedIn: false, server: server, contactsEnabled: true);
    await ben.gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'ben', password: 'geheim456');
    await ben.gateway.setUpSecurity();
    await start(tester, ben);
    await tapText(tester, find.text('Beitreten'));
    await tester.enterText(find.byType(EditableText).first, link);
    await tester.pumpAndSettle();
    await tapText(tester, find.text('Weiter'));
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Ohne Familie fortfahren (nur Kontakte)'), findsOneWidget);
    dumpRoot(tester, '7 kontakte, beitrittskarte, details zu');
    await tapText(tester, find.text('Details'));
    expect(find.text('@anna:fake.test'), findsOneWidget);
    dumpRoot(tester, '7 kontakte, beitrittskarte, details auf');
    h.dispose();
  });

  testWidgets('login leer, erweitert, ungültiger server, fehler', (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(loggedIn: false);
    await open(tester, app, 'Ich habe schon ein Konto');
    dump(tester, 'login leer', find.byType(LoginStep));
    await tester.enterText(find.byType(EditableText).at(0), 'anna');
    await tester.enterText(find.byType(EditableText).at(1), 'falsch');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anmelden').last);
    await tester.pumpAndSettle();
    dump(tester, 'login falsches passwort', find.byType(LoginStep));
    await tester.tap(find.text('Erweitert'));
    await tester.pumpAndSettle();
    dump(tester, 'login erweitert', find.byType(LoginStep));
    await tester.tap(find.text('Anderen Anbieter verwenden'));
    await tester.pumpAndSettle();
    final n = find.byType(EditableText).evaluate().length;
    await tester.enterText(find.byType(EditableText).at(n - 1), 'nicht erreichbar.test');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    dump(tester, 'login erweitert, server "nicht erreichbar.test"', find.byType(LoginStep));
    await tester.enterText(find.byType(EditableText).at(n - 1), 'anderswo.test');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    dump(tester, 'login erweitert, server "anderswo.test"', find.byType(LoginStep));
    h.dispose();
  }, variant: variant);

  testWidgets('login oauth', (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(loggedIn: false);
    app.server.registrationMode = RegistrationMode.oauth;
    await open(tester, app, 'Ich habe schon ein Konto');
    dump(tester, 'login oauth', find.byType(LoginStep));
    h.dispose();
  }, variant: variant);

  testWidgets('konto formular, erweitert', (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(loggedIn: false);
    await open(tester, app, 'Neue Familie gründen');
    dump(tester, 'konto leer', find.byType(AccountCreateStep));
    await tester.tap(find.text('Erweitert'));
    await tester.pumpAndSettle();
    dump(tester, 'konto erweitert', find.byType(AccountCreateStep));
    await tester.tap(find.text('Anderen Anbieter verwenden'));
    await tester.pumpAndSettle();
    final n = find.byType(EditableText).evaluate().length;
    await tester.enterText(find.byType(EditableText).at(n - 1), 'anderswo.test');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    dump(tester, 'konto erweitert, server "anderswo.test"', find.byType(AccountCreateStep));
    h.dispose();
  }, variant: variant);

  testWidgets('konto oauth', (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(loggedIn: false);
    app.server.registrationMode = RegistrationMode.oauth;
    await open(tester, app, 'Neue Familie gründen');
    dump(tester, 'konto oauth', find.byType(AccountCreateStep));
    h.dispose();
  }, variant: variant);

  testWidgets('konto extern', (tester) async {
    final h = tester.ensureSemantics();
    final app = await buildTestApp(loggedIn: false);
    app.server.registrationMode = RegistrationMode.disabled;
    app.element.installed = false;
    await open(tester, app, 'Neue Familie gründen');
    dump(tester, 'konto extern', find.byType(AccountCreateStep));
    await tester.tap(find.text('Element starten'));
    await tester.pumpAndSettle();
    dump(tester, 'konto extern, element fehlt', find.byType(AccountCreateStep));
    h.dispose();
  }, variant: variant);
}

void testWidgetsV(String d, TestVariant<Object?> v, Future<void> Function(WidgetTester) body) =>
    testWidgets(d, body, variant: v);

import 'dart:io';

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/domain/account_deletion.dart';
import 'package:family_nexus/domain/family.dart' show MemberStatus;
import 'package:family_nexus/domain/server.dart' show ServerUrl;
import 'package:family_nexus/features/common/prompt_dialog.dart';
import 'package:family_nexus/features/contacts/contact_controller.dart';
import 'package:family_nexus/features/contacts/contact_text.dart';
import 'package:family_nexus/features/contacts/contacts_screen.dart';
import 'package:family_nexus/features/contacts/group_info_screen.dart';
import 'package:family_nexus/features/settings/account_deletion_dialog.dart';
import 'package:family_nexus/l10n/app_delegates.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:family_nexus/ui/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/contact_peer.dart';
import '../support/fake_matrix.dart';
import '../support/test_app.dart';

/// #766: Dialoge bei großer Schrift auf kleinen Bildschirmen: Text ungekürzt, Ende und Eingabefeld erreichbar, Tasten treffbar.
/// Dass jeder Dialog der App so gebaut ist, hält `test/architecture_dialog_scroll_test.dart` fest.
///
/// Eigene Datei, weil die Schriften der App für alle Tests einer Datei gelten. Mit der breiteren Testschrift passen die Maße
/// nicht: „Konto löschen?“ liefe auch mit Bildlauf über.
const String _emil = '@emil:fake.test';
const String _dora = '@dora:fake.test';

Future<void> _loadFonts() async {
  for (final (family, file) in <(String, String)>[('SpaceGrotesk', 'SpaceGrotesk-Variable.ttf'), ('IBMPlexSans', 'IBMPlexSans-Variable.ttf')]) {
    final loader = FontLoader(family)..addFont(Future<ByteData>.value(ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync())));
    await loader.load();
  }
}

/// Bildschirm in dp, Schriftfaktor und Höhe der Tastatur.
Future<void> _screen(WidgetTester tester, Size size, {double scale = 1, double keyboard = 0}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpAndSettle();
}

/// Groß genug, um den Dialog ohne Störung durch die Seite dahinter zu öffnen.
Future<void> _roomy(WidgetTester tester) => _screen(tester, const Size(900, 2400));

Finder _inDialog(Finder f) => find.descendant(of: find.byType(AlertDialog), matching: f);

/// Der Text wird in voller Höhe dargestellt, nicht auf den Platz gestaucht, der übrig bleibt.
void _expectUncut(WidgetTester tester, Finder text) {
  final p = tester.renderObject<RenderParagraph>(find.descendant(of: text, matching: find.byType(RichText)));
  expect(p.size.height, moreOrLessEquals(p.getMaxIntrinsicHeight(p.size.width), epsilon: 0.5), reason: 'Text gekürzt');
  expect(p.didExceedMaxLines, isFalse, reason: 'Text auf eine Zeilenzahl gekürzt');
}

/// Der Bildlauf des Dialogs um den Text.
ScrollableState _scroll(WidgetTester tester, Finder text) {
  final f = _inDialog(find.ancestor(of: text, matching: find.byType(Scrollable)));
  expect(f, findsOneWidget, reason: 'genau ein Bildlauf um den Text');
  return tester.state<ScrollableState>(f);
}

/// Die Unterkante von [f] liegt im sichtbaren Bereich des Bildlaufs.
void _expectEndVisible(WidgetTester tester, ScrollableState scroll, Finder f) {
  final view = tester.getRect(find.byWidget(scroll.widget));
  final bottom = tester.getRect(f).bottom;
  expect(bottom, greaterThan(view.top), reason: 'Ende oberhalb des sichtbaren Bereichs');
  expect(bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: 'Ende unterhalb des sichtbaren Bereichs');
}

Future<void> _scrollTo(WidgetTester tester, ScrollableState scroll, Finder f, double alignment) async {
  await scroll.position.ensureVisible(tester.renderObject(f), alignment: alignment);
  await tester.pumpAndSettle();
}

/// Textdialog: ungekürzt, bis zum Ende scrollbar, der Titel scrollt mit, beide Tasten bleiben treffbar.
Future<void> _expectTextDialog(WidgetTester tester, {required String title, required Finder body}) async {
  expect(tester.takeException(), isNull);
  _expectUncut(tester, body);
  final scroll = _scroll(tester, body);
  final titleFinder = _inDialog(find.text(title)).first;
  expect(scroll.position.maxScrollExtent, greaterThan(0), reason: 'Der Fall braucht einen Dialog, der nicht ganz passt');
  final titleBefore = tester.getTopLeft(titleFinder).dy;
  await tester.drag(find.byWidget(scroll.widget), Offset(0, -scroll.position.maxScrollExtent - 100));
  await tester.pumpAndSettle();
  expect(scroll.position.pixels, moreOrLessEquals(scroll.position.maxScrollExtent), reason: 'durch Wischen bis ans Ende');
  expect(tester.getTopLeft(titleFinder).dy, lessThan(titleBefore), reason: 'Der Titel gibt seinen Platz frei');
  _expectEndVisible(tester, scroll, body);
  expect(_inDialog(find.byType(TextButton)).hitTestable(), findsOneWidget);
  expect(_inDialog(find.byType(FilledButton)).hitTestable(), findsOneWidget);
}

/// Dialog mit Eingabefeld: kein Überlauf, Textende und Feld erreichbar, das Feld nimmt Eingaben an.
Future<void> _expectInputDialog(WidgetTester tester, {required Finder body}) async {
  expect(tester.takeException(), isNull, reason: 'kein Überlauf');
  _expectUncut(tester, body);
  final field = _inDialog(find.byType(TextField));
  final scroll = _scroll(tester, body);
  await _scrollTo(tester, scroll, body, 1);
  _expectEndVisible(tester, scroll, body);
  await _scrollTo(tester, scroll, field, 0.5);
  expect(field.hitTestable(), findsOneWidget, reason: 'Feld nicht treffbar');
  await tester.tap(field);
  tester.testTextInput.enterText('geheim');
  await tester.pumpAndSettle();
  expect(tester.widget<TextField>(field).controller!.text, 'geheim');
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(_loadFonts);

  for (final (lang, l) in <(String, AppLocalizations)>[('de', AppLocalizationsDe()), ('en', AppLocalizationsEn())]) {
    Widget host(Widget home) => MaterialApp(
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          theme: buildTheme(Brightness.light),
          home: home,
        );

    /// Anna mit Familie (Emil ist Mitglied) und eingeschalteten Kontakten.
    Future<void> contacts(WidgetTester tester, Future<void> Function(FakeMatrixServer server, ContactController c, Future<void> Function() settle) body) async {
      final server = FakeMatrixServer();
      for (final n in <String>['anna', 'dora', 'emil']) {
        server.addAccount(n, 'pw-$n', displayName: n[0].toUpperCase() + n.substring(1));
      }
      final gateway = FakeMatrixGateway(server);
      await gateway.login(server: ServerUrl.tryParse(server.host)!, username: 'anna', password: 'pw-anna');
      final peer = await ContactPeer.create(server, 'anna', 'pw-anna', gateway: gateway);
      await peer.gateway.createFamily('Familie');
      server.rooms.values.first.membership[_emil] = MemberStatus.joined;
      final c = ContactController(gateway: peer.gateway, sync: peer.sync)..start();
      await c.setEnabled(true);
      try {
        await body(server, c, () async {
          server.notifyAll();
          for (var i = 0; i < 3; i++) {
            await peer.sync.idle();
            await c.idle();
            await tester.pumpAndSettle();
          }
        });
      } finally {
        await tester.pumpWidget(const SizedBox());
        c.dispose();
        peer.dispose();
        await tester.pump(const Duration(seconds: 1));
      }
    }

    String request(FakeMatrixServer server) =>
        server.createGroupRoom(_dora, 'Skat', joined: <String>[], invited: <String>['@anna:fake.test'], inviter: _dora).id;

    group('#766 ($lang)', () {
      testWidgets('„Der Gruppe beitreten?“: ganzer Text erreichbar (360 × 640, Schrift 2,0)', (tester) async {
        await _roomy(tester);
        await contacts(tester, (server, c, settle) async {
          await tester.pumpWidget(host(ContactsScreen(controller: c)));
          request(server);
          await settle();
          await tester.tap(find.text(l.contactsAccept));
          await tester.pumpAndSettle();
          await _screen(tester, const Size(360, 640), scale: 2);
          final body = l.contactsGroupAcceptBody(isolateText('Skat'), isolateText(_dora));
          await _expectTextDialog(tester, title: l.contactsGroupAcceptTitle, body: _inDialog(find.text(body)));
        });
      });

      testWidgets('„Änderung akzeptieren“ bei einem Familienmitglied in der Gruppe: der Titel scrollt mit (568 × 320, Schrift 2,0)', (tester) async {
        await _roomy(tester);
        await contacts(tester, (server, c, settle) async {
          await tester.pumpWidget(host(const SizedBox()));
          final id = request(server);
          await settle();
          await c.acceptGroup(id);
          server.groupRooms[id]!.dmMembers.add(_emil);
          server.rooms.values.first.identityChanged.add(_emil);
          await settle();
          await tester.pumpWidget(host(GroupInfoScreen(controller: c, roomId: id)));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l.contactAcceptChangeAction));
          await tester.pumpAndSettle();
          await _screen(tester, const Size(568, 320), scale: 2);
          await _expectTextDialog(
            tester,
            title: l.contactAcceptChangeAction,
            body: _inDialog(find.text('${l.contactAcceptChangeConfirm}\n\n${l.contactsGroupAcceptChangeFamilyNote}')),
          );
        });
      });

      testWidgets('„Konto löschen?“: Text und Passwortfeld erreichbar (360 × 640, Schrift 2,0, Tastatur)', (tester) async {
        await _roomy(tester);
        final app = await buildTestApp(lang: lang);
        await tester.pumpWidget(FamilyNexusApp(services: app.services));
        await tester.pumpAndSettle();
        showDialog<void>(
          context: tester.element(find.byType(Scaffold).first),
          builder: (_) => const AccountDeletionDialog(how: AccountDeletionInApp()),
        ).ignore();
        await tester.pumpAndSettle();
        await _screen(tester, const Size(360, 640), scale: 2, keyboard: 280);
        final gateway = app.services.gateway;
        await _expectInputDialog(tester, body: _inDialog(find.text(l.accountDeleteBody(gateway.userId!, gateway.server!.host))));
      });

      testWidgets('TextPromptDialog mit Hinweis: Text und Feld erreichbar (360 × 640, Schrift 2,0, Tastatur)', (tester) async {
        await _screen(tester, const Size(360, 640), scale: 2, keyboard: 280);
        await tester.pumpWidget(host(const Scaffold()));
        TextPromptDialog.show(
          tester.element(find.byType(Scaffold)),
          TextPromptDialog(title: l.securityPasswordTitle, hint: l.securityPasswordHint, label: l.accountPassword, confirmLabel: l.next, obscure: true),
        ).ignore();
        await tester.pumpAndSettle();
        await _expectInputDialog(tester, body: _inDialog(find.text(l.securityPasswordHint)));
      });
    });
  }
}

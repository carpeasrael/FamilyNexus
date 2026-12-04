import 'dart:io';

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/data/platform/browser_launcher.dart';
import 'package:family_nexus/domain/privacy_policy_links.dart';
import 'package:family_nexus/features/settings/privacy_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// #635: Die Datenschutzseite der App endet mit einer Karte, die die vollständige Erklärung auf der Website verlinkt
/// (bei deutscher App-Sprache die deutsche, sonst die englische Seite) und sie extern im Browser öffnet.
///
/// Grenze: Dass „extern“ `LaunchMode.externalApplication` bedeutet, steckt in `SystemBrowserLauncher` und ist hier nicht
/// prüfbar (Plattform-Pflichtschritt B-19a). Ob die Website erreichbar und inhaltsgleich ist, prüft kein Test.
const _labels = <String, ({String menu, String settings, String privacy, String title, String hint, String failed})>{
  'de': (
    menu: 'Menü öffnen',
    settings: 'Einstellungen',
    privacy: 'Datenschutzerklärung',
    title: 'Vollständige Datenschutzerklärung',
    hint: 'Maßgeblich ist die vollständige Datenschutzerklärung auf der Website',
    failed: 'Die Seite konnte nicht im Browser geöffnet werden. Adresse: ',
  ),
  'en': (
    menu: 'Open menu',
    settings: 'Settings',
    privacy: 'Privacy policy',
    title: 'Full privacy policy',
    hint: 'The full privacy policy on the website is authoritative',
    failed: 'The page could not be opened in the browser. Address: ',
  ),
};

Uri _expected(String lang) => lang == 'de' ? PrivacyPolicyLinks.de : PrivacyPolicyLinks.en;

/// Öffnet die Datenschutzseite: über Einstellungen → „Über die App“ oder direkt über den Eintrag im Burger-Menü.
Future<void> _openPrivacy(WidgetTester tester, String lang, {required bool viaSettings}) async {
  final t = _labels[lang]!;
  await tester.tap(find.byTooltip(t.menu));
  await tester.pumpAndSettle();
  if (viaSettings) {
    await tester.tap(find.widgetWithText(ListTile, t.settings));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(t.privacy));
    await tester.tap(find.text(t.privacy));
  } else {
    await tester.tap(find.widgetWithText(ListTile, t.privacy));
  }
  await tester.pumpAndSettle();
  expect(find.byType(PrivacyScreen), findsOneWidget);
}

/// Blättert bis zur Link-Karte am Ende der Seite und liefert den Finder des Eintrags. Fehlt die Karte, scheitert der
/// Test hier mit einer Erwartung (nicht mit einem Fehler des Finders).
Future<Finder> _scrollToLink(WidgetTester tester, String lang) async {
  final title = find.text(_labels[lang]!.title);
  final list = find.descendant(of: find.byType(PrivacyScreen), matching: find.byType(Scrollable)).first;
  for (var i = 0; i < 60 && title.evaluate().isEmpty; i++) {
    await tester.drag(list, const Offset(0, -400));
    await tester.pump();
  }
  await tester.pumpAndSettle();
  expect(title, findsOneWidget, reason: 'Link-Karte „${_labels[lang]!.title}“ am Ende der Datenschutzseite fehlt');
  await tester.ensureVisible(title);
  await tester.pumpAndSettle();
  return title;
}

void main() {
  for (final lang in <String>['de', 'en']) {
    final t = _labels[lang]!;
    final uri = _expected(lang);

    for (final viaSettings in <bool>[true, false]) {
      final way = viaSettings ? 'über Einstellungen' : 'über das Menü';
      testWidgetsApp('$lang, $way: Link-Karte am Ende öffnet die Seite der Sprache extern', (tester) async {
        tester.view.physicalSize = const Size(900, 3400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = await buildTestApp(lang: lang);
        await tester.pumpWidget(FamilyNexusApp(services: app.services));
        await tester.pumpAndSettle();
        await _openPrivacy(tester, lang, viaSettings: viaSettings);

        final title = await _scrollToLink(tester, lang);
        expect(title, findsOneWidget);
        expect(find.textContaining(t.hint), findsOneWidget, reason: 'Hinweis: Zusammenfassung, maßgeblich ist die Website');
        expect(find.text('${uri.host}${uri.path}'), findsOneWidget, reason: 'Untertitel nennt Host und Pfad');
        final tile = find.ancestor(of: title, matching: find.byType(ListTile));
        expect(tile, findsOneWidget);
        expect(
          find.ancestor(of: tile, matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.link == true)),
          findsWidgets,
          reason: 'als Link ausgezeichnet',
        );
        expect(app.browser.opened, isEmpty, reason: 'nichts öffnet sich ohne Tipp');

        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(app.browser.opened.single, uri);
        expect(app.browser.inApp.single, isFalse, reason: 'extern, nicht in der eingebetteten Ansicht');
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgetsApp('$lang: lässt sich kein Browser starten, nennt eine SnackBar die Adresse (kein Absturz)', (tester) async {
      tester.view.physicalSize = const Size(900, 3400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await buildTestApp(lang: lang);
      app.browser.available = false;
      await tester.pumpWidget(FamilyNexusApp(services: app.services));
      await tester.pumpAndSettle();
      await _openPrivacy(tester, lang, viaSettings: true);

      await tester.tap(await _scrollToLink(tester, lang));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.widgetWithText(SnackBar, '${t.failed}$uri'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(app.browser.opened, isEmpty);
      expect(find.byType(PrivacyScreen), findsOneWidget, reason: 'die Seite bleibt bedienbar');
    });
  }

  group('PrivacyPolicyLinks', () {
    test('forLanguage: de → deutsche Seite, sonst die englische', () {
      expect(PrivacyPolicyLinks.forLanguage('de'), PrivacyPolicyLinks.de);
      expect(PrivacyPolicyLinks.forLanguage('en'), PrivacyPolicyLinks.en);
      expect(PrivacyPolicyLinks.forLanguage('fr'), PrivacyPolicyLinks.en);
      expect(PrivacyPolicyLinks.de, isNot(PrivacyPolicyLinks.en));
    });

    test('beide Adressen: https, Host des Herausgebers, vom BrowserLauncher erlaubt', () {
      for (final u in <Uri>[PrivacyPolicyLinks.de, PrivacyPolicyLinks.en]) {
        expect(BrowserLauncher.isAllowed(u), isTrue, reason: '$u');
        expect(u.scheme, 'https');
        expect(u.host, 'familynexus.inneso.de');
      }
      expect(PrivacyPolicyLinks.de.path, '/datenschutz.html');
      expect(PrivacyPolicyLinks.en.path, '/en/datenschutz.html');
    });

    // Zweite Quelle (schwach: derselbe PR trägt die Adressen dort ein, #635 Vorgabe 4).
    test('beide Adressen stehen wörtlich in docs/STORE.md', () {
      final store = File('docs/STORE.md').readAsStringSync();
      for (final u in <Uri>[PrivacyPolicyLinks.de, PrivacyPolicyLinks.en]) {
        expect(store.contains('`$u`'), isTrue, reason: 'docs/STORE.md nennt `$u` nicht');
      }
    });
  });
}

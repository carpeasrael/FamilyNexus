import 'dart:async';

import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/data/crypto/export_cipher.dart';
import 'package:family_nexus/data/platform/file_access.dart';
import 'package:family_nexus/domain/encrypted_export.dart';
import 'package:family_nexus/features/settings/saved_report_screen.dart';
import 'package:family_nexus/l10n/app_delegates.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:family_nexus/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

const String _password = 'richtig-langes-passwort';
const String _text = 'FamilyNexus – Übersicht\nGeheimer Termin';

/// #563 (E-120): eine gespeicherte, verschlüsselte Datenübersicht wieder öffnen.
void main() {
  Future<AppLocalizations> open(WidgetTester tester, TestApp app, {String lang = 'de'}) async {
    await tester.pumpWidget(AppScope(
      services: app.services,
      child: MaterialApp(
        theme: buildTheme(Brightness.dark),
        locale: Locale(lang),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SavedReportScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(SavedReportScreen)));
  }

  Future<Uint8List> sealed([ExportKind kind = ExportKind.localReport]) => testExportCipher.seal(_text, password: _password, kind: kind);

  Future<void> choose(WidgetTester tester, TestApp app, AppLocalizations l, Uint8List? bytes) async {
    (app.services.files as FakeFileAccess).next = bytes == null ? null : PickedFile(name: 'a.fnexport', bytes: bytes);
    await tester.tap(find.text(l.exportOpenChoose));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, AppLocalizations l, String password) async {
    await tester.enterText(find.byType(TextField), password);
    await tester.pump();
    await tester.tap(find.text(l.exportOpenAction));
    await tester.pump(); // das nächste Bild folgt in der App sofort und startet das Ausblenden
    await pumpExport(tester);
  }

  for (final lang in <String>['de', 'en']) {
    for (final kind in ExportKind.values) {
      testWidgets('richtiges Passwort zeigt Text, Art und Herkunft ($lang, ${kind.name})', (tester) async {
        final app = await buildTestApp();
        final l = await open(tester, app, lang: lang);
        await choose(tester, app, l, await sealed(kind));
        expect(find.text(l.exportOpenPwHint), findsOneWidget);
        await enter(tester, l, _password);
        expect(tester.widget<SelectableText>(find.byType(SelectableText)).data, _text);
        expect(find.text(kind == ExportKind.localReport ? l.reportLocalTitle : l.reportOnlineTitle), findsOneWidget);
        expect(find.text(l.exportOpenedNote), findsOneWidget);
        expect(find.byTooltip(l.reportCopy), findsOneWidget);
        expect(find.byTooltip(l.reportSave), findsNothing);
      });
    }

    testWidgets('falsches Passwort: Meldung im Dialog, zweiter Versuch öffnet ($lang)', (tester) async {
      final app = await buildTestApp();
      final l = await open(tester, app, lang: lang);
      await choose(tester, app, l, await sealed());
      await enter(tester, l, 'falsch');
      expect(find.text(l.exportErrWrongPassword), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);
      await tester.enterText(find.byType(TextField), 'r');
      await tester.pumpAndSettle();
      expect(find.text(l.exportErrWrongPassword), findsNothing, reason: 'die Eingabe löscht die Meldung');
      await enter(tester, l, _password);
      expect(tester.widget<SelectableText>(find.byType(SelectableText)).data, _text);
      expect(find.text(l.exportErrWrongPassword), findsNothing);
      expect((app.services.files as FakeFileAccess).picks, 1, reason: 'die Datei muss nicht erneut gewählt werden');
    });
  }

  testWidgets('unbrauchbare Dateien melden ihren Grund ohne Passwortabfrage', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    final good = await sealed();
    for (final (bytes, text) in <(Uint8List, String)>[
      (Uint8List(100), l.exportErrNotExport),
      (Uint8List(0), l.exportErrNotExport),
      (Uint8List.fromList(good)..[8] = 2, l.exportErrVersion),
      (Uint8List.sublistView(good, 0, 40), l.exportErrDamaged),
      (Uint8List(ExportFormat.maxFileBytes + 1), l.exportErrTooLarge),
    ]) {
      await choose(tester, app, l, bytes);
      expect(find.byType(AlertDialog), findsNothing, reason: text);
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('Abbruch in der Dateiauswahl oder im Dialog zeigt weder Inhalt noch Fehler, danach geht es erneut', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await choose(tester, app, l, null);
    expect(find.byType(AlertDialog), findsNothing);
    await choose(tester, app, l, await sealed());
    await tester.tap(find.text(l.cancel));
    await pumpExport(tester);
    expect(find.byType(SelectableText), findsNothing);
    expect(find.text(l.exportErrWrongPassword), findsNothing);
    await choose(tester, app, l, await sealed());
    await enter(tester, l, _password);
    expect(find.byType(SelectableText), findsOneWidget);
  });

  testWidgets('eine neue, unbrauchbare Datei verdeckt den alten Inhalt; Abbruch der Auswahl lässt ihn stehen', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await choose(tester, app, l, await sealed());
    await enter(tester, l, _password);
    await choose(tester, app, l, null);
    expect(find.byType(SelectableText), findsOneWidget);
    await choose(tester, app, l, Uint8List(100));
    expect(find.byType(SelectableText), findsNothing);
    expect(find.byTooltip(l.reportCopy), findsNothing);
    expect((app.services.files as FakeFileAccess).limits, everyElement(ExportFormat.maxFileBytes));
  });

  testWidgets('neue Datei gewählt, Passwort abgebrochen: Der alte Inhalt ist weg', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await choose(tester, app, l, await sealed());
    await enter(tester, l, _password);
    await choose(tester, app, l, await sealed());
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    expect(find.byType(SelectableText), findsNothing);
  });

  testWidgets('zwei Tipps auf „Datei wählen“ öffnen genau eine Auswahl', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    final files = app.services.files as FakeFileAccess;
    final gate = files.pickGate = Completer<void>();
    await tester.tap(find.text(l.exportOpenChoose));
    await tester.tap(find.text(l.exportOpenChoose), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(files.picks, 1);
    gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('Seite während der Rechnung verlassen, falsches Passwort: keine neue Abfrage über der nächsten Seite', (tester) async {
    final app = await buildTestApp();
    await tester.pumpWidget(AppScope(
      services: app.services,
      child: MaterialApp(
        theme: buildTheme(Brightness.dark),
        locale: const Locale('de'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Text('unten')),
      ),
    ));
    tester.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(builder: (_) => const SavedReportScreen())).ignore();
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(SavedReportScreen)));
    await choose(tester, app, l, await sealed());
    await tester.enterText(find.byType(TextField), 'falsch');
    await tester.pump();
    await tester.tap(find.text(l.exportOpenAction));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    await tester.tap(find.byType(BackButton));
    await pumpExport(tester);
    expect(find.text('unten'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kopieren: vertraulich und genau der Text der Datei (SA-11)', (tester) async {
    const window = MethodChannel('de.inneso.familynexus/window');
    final calls = <(String, Object?)>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(window, (c) async {
      calls.add((c.method, c.arguments));
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(window, null));
    final app = await buildTestApp();
    final l = await open(tester, app);
    await choose(tester, app, l, await sealed());
    await enter(tester, l, _password);
    await tester.tap(find.byTooltip(l.reportCopy));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, <(String, Object?)>[('copySensitive', _text)]);
    expect(find.text(l.reportCopied), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(hours: 1, seconds: 1)); // Fristen von clearClipboardLater
  });

  testWidgets('leeres und zu langes Passwort werden nicht versucht; Bildschirmschutz bei lesbarer Eingabe', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await choose(tester, app, l, await sealed());
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, l.exportOpenAction)).onPressed, isNull);
    await enter(tester, l, 'a' * 513);
    expect(find.text(l.exportPwTooLong), findsOneWidget);
    final setting = app.services.settings.settings.secureScreen;
    await tester.tap(find.byTooltip(l.passwordShow));
    await tester.pumpAndSettle();
    expect(app.protection.last, isTrue);
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    expect(app.protection.last, setting);
  });

  testWidgets('entschlüsselt wird erst, wenn der Dialog weg und der Hinweis zu sehen ist', (tester) async {
    var derivations = 0;
    ({int dialogs, int hints})? seen;
    late final AppLocalizations l;
    final app = await buildTestApp(
      exportCipher: ExportCipher(
        cost: ExportKdfCost.minimum,
        derive: (input) async {
          derivations++;
          seen = (dialogs: find.byType(AlertDialog).evaluate().length, hints: find.text(l.exportDecrypting).evaluate().length);
          return ExportCipher.deriveKey(input);
        },
      ),
    );
    l = await open(tester, app);
    await choose(tester, app, l, await sealed());
    await enter(tester, l, _password);
    expect(derivations, 1);
    expect(seen, (dialogs: 0, hints: 1));
    expect(find.byType(SelectableText), findsOneWidget);
    expect(find.text(l.exportDecrypting), findsNothing);
  });

  testWidgets('Umgebungsfehler: allgemeine Meldung, kein Inhalt', (tester) async {
    final app = await buildTestApp(
      exportCipher: ExportCipher(cost: ExportKdfCost.minimum, derive: (_) async => throw UnsupportedError('geheim')),
    );
    final l = await open(tester, app);
    await choose(tester, app, l, await sealed());
    await enter(tester, l, _password);
    expect(find.text(l.errUnknown), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
  });
}

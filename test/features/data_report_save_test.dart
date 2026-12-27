import 'dart:async';
import 'dart:convert';

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/app/app_services.dart';
import 'package:family_nexus/data/crypto/export_cipher.dart';
import 'package:family_nexus/domain/data_inventory.dart' show LocalInventory, LocalTable;
import 'package:family_nexus/domain/encrypted_export.dart';
import 'package:family_nexus/domain/export_passphrase.dart';
import 'package:family_nexus/features/settings/data_report_screen.dart';
import 'package:family_nexus/features/settings/export_password_dialog.dart';
import 'package:family_nexus/l10n/app_delegates.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:family_nexus/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// Lokaler Bestand, dessen Übersicht über der Grenze von 8 MiB liegt. Viele kurze Zeilen: Eine einzige lange Zeile braucht
/// im Test Minuten für den Textsatz.
class _BigInventory extends FakeLocalDataInventory {
  @override
  Future<LocalInventory> read() async => LocalInventory(
        locations: FakeLocalDataInventory.fixed,
        keys: const [],
        tables: <LocalTable>[
          LocalTable('settings', <Map<String, Object?>>[
            for (var i = 0; i < ExportFormat.maxPlainBytes ~/ 64 + 1; i++) <String, Object?>{'key': 'x', 'value': 'a' * 64},
          ]),
        ],
      );
}

/// #563 (E-120): Die Datenübersicht wird nur noch verschlüsselt gespeichert.
void main() {
  Future<AppLocalizations> open(WidgetTester tester, TestApp app,
      {String lang = 'de', DataReportKind kind = DataReportKind.online}) async {
    await tester.pumpWidget(AppScope(
      services: app.services,
      child: MaterialApp(
        theme: buildTheme(Brightness.dark),
        locale: Locale(lang),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DataReportScreen(kind: kind),
      ),
    ));
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(DataReportScreen)));
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> tapSaveIcon(WidgetTester tester, AppLocalizations l) => tap(tester, find.byTooltip(l.reportSave));

  Finder saveButton(AppLocalizations l) => find.widgetWithText(FilledButton, l.save);
  bool enabled(WidgetTester tester, Finder f) => tester.widget<FilledButton>(f).onPressed != null;
  bool noted(WidgetTester tester) => tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value!;

  String suggestion(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .singleWhere(RegExp(r'^[a-z]+(-[a-z]+){6}$').hasMatch);

  /// Löst „Speichern“ aus und wartet auf das Ergebnis.
  Future<void> confirm(WidgetTester tester, AppLocalizations l) async {
    await tester.ensureVisible(saveButton(l));
    await tester.tap(saveButton(l));
    await pumpExport(tester);
  }

  Future<void> enterOwn(WidgetTester tester, String password, String repeat) async {
    await tester.enterText(find.byType(TextField).at(0), password);
    await tester.enterText(find.byType(TextField).at(1), repeat);
    await tester.pumpAndSettle();
  }

  for (final (kind, exportKind, prefix) in <(DataReportKind, ExportKind, String)>[
    (DataReportKind.local, ExportKind.localReport, 'familynexus-local-'),
    (DataReportKind.online, ExportKind.onlineReport, 'familynexus-online-'),
  ]) {
    testWidgets('gespeichert wird nur verschlüsselt, das Passwort öffnet genau den angezeigten Text (${kind.name})', (tester) async {
      final app = await buildTestApp();
      final l = await open(tester, app, kind: kind);
      final shown = tester.widget<SelectableText>(find.byType(SelectableText)).data!;
      expect(shown, contains('@anna:fake.test'));

      await tapSaveIcon(tester, l);
      final password = suggestion(tester);
      await tap(tester, find.text(l.exportPwNoted));
      await confirm(tester, l);

      final files = app.services.files as FakeFileAccess;
      expect(files.saved.single, matches('^$prefix\\d{4}-\\d{2}-\\d{2}\\.fnexport\$'));
      expect(files.mimeTypes.single, 'application/octet-stream');
      final bytes = files.contents.values.single;
      expect(ascii.decode(bytes.sublist(0, 8)), 'FNEXPORT');
      final raw = latin1.decode(bytes);
      for (final secret in <String>['@anna:fake.test', 'fake.test', 'Familie', password]) {
        expect(raw, isNot(contains(secret)), reason: secret);
      }
      final opened = await testExportCipher.open(bytes, password: password);
      expect(opened.text, shown);
      expect(opened.kind, exportKind);
      expect(find.text(l.reportSaved), findsOneWidget);
      expect(find.text(l.exportEncrypting), findsNothing);
    });
  }

  testWidgets('#136: Abgebrochenes Speichern des Protokolls meldet keinen Erfolg', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    final files = app.services.files as FakeFileAccess;

    files.cancelSave = true;
    await tapSaveIcon(tester, l);
    await tap(tester, find.text(l.exportPwNoted));
    await confirm(tester, l);
    expect(files.saved, isEmpty);
    expect(find.text('Übersicht gespeichert.'), findsNothing);

    files.cancelSave = false;
    await tapSaveIcon(tester, l);
    await tap(tester, find.text(l.exportPwNoted));
    await confirm(tester, l);
    expect(files.saved, hasLength(1));
    expect(find.text('Übersicht gespeichert.'), findsOneWidget);
  });

  testWidgets('Abbruch im Passwortdialog speichert nichts und meldet nichts, danach geht es erneut', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await tapSaveIcon(tester, l);
    await tap(tester, find.text(l.cancel));
    await pumpExport(tester);
    expect((app.services.files as FakeFileAccess).saved, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    await tapSaveIcon(tester, l);
    expect(find.text(l.exportPwTitle), findsOneWidget);
  });

  testWidgets('ein Tipp neben den Dialog schließt ihn nicht', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await tapSaveIcon(tester, l);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text(l.exportPwTitle), findsOneWidget);
  });

  for (final lang in <String>['de', 'en']) {
    testWidgets('Vorschlag ($lang): Wörter der App-Sprache; „Speichern“ erst mit Häkchen; Wechsel löscht es', (tester) async {
      final app = await buildTestApp();
      final l = await open(tester, app, lang: lang);
      await tapSaveIcon(tester, l);
      expect(find.text(l.exportPwHint), findsOneWidget);
      expect(find.text(l.exportPwSuggestedHint), findsOneWidget);
      final first = suggestion(tester);
      // Ein Wort darf doppelt vorkommen.
      expect(first.split('-'), everyElement(isIn(ExportPassphrase.words(lang))));
      expect(find.byType(SelectableText).evaluate().where((e) => (e.widget as SelectableText).data == first), isEmpty);
      expect(enabled(tester, saveButton(l)), isFalse);

      await tap(tester, find.text(l.exportPwNoted));
      expect(enabled(tester, saveButton(l)), isTrue);

      await tap(tester, find.text(l.exportPwOther));
      expect(suggestion(tester), isNot(first));
      expect(noted(tester), isFalse);
      expect(enabled(tester, saveButton(l)), isFalse);

      await tap(tester, find.text(l.exportPwNoted));
      await tap(tester, find.widgetWithText(RadioListTile<bool>, l.exportPwOwn));
      expect(find.text(l.exportPwHint), findsOneWidget, reason: 'der Verlusthinweis steht in beiden Fällen');
      expect(find.byType(CheckboxListTile), findsNothing, reason: 'beim eigenen Passwort nicht nötig');
      await tap(tester, find.widgetWithText(RadioListTile<bool>, l.exportPwSuggested));
      expect(noted(tester), isFalse);
      expect(enabled(tester, saveButton(l)), isFalse);
    });

    testWidgets('eigenes Passwort ($lang): 14 bis 512 Zeichen und gleiche Wiederholung', (tester) async {
      final app = await buildTestApp();
      final l = await open(tester, app, lang: lang);
      await tapSaveIcon(tester, l);
      await tap(tester, find.widgetWithText(RadioListTile<bool>, l.exportPwOwn));
      expect(find.text(l.exportPwOwnHint), findsOneWidget);

      await enterOwn(tester, 'a' * 13, 'a' * 13);
      await tap(tester, saveButton(l));
      expect(find.text(l.exportPwTooShort), findsOneWidget);

      await enterOwn(tester, 'a' * 513, 'a' * 513);
      expect(find.text(l.exportPwTooShort), findsNothing, reason: 'die Eingabe löscht den Fehler');
      await tap(tester, saveButton(l));
      expect(find.text(l.exportPwTooLong), findsOneWidget);

      await enterOwn(tester, 'a' * 14, 'a' * 15);
      await tap(tester, saveButton(l));
      expect(find.text(l.exportPwMismatch), findsOneWidget);
      expect((app.services.files as FakeFileAccess).saved, isEmpty);

      // 14 Unicode-Zeichen, aber 28 UTF-16-Einheiten.
      final own = '😀' * 14;
      await enterOwn(tester, own, own);
      await confirm(tester, l);
      final bytes = (app.services.files as FakeFileAccess).contents.values.single;
      expect((await testExportCipher.open(bytes, password: own)).kind, ExportKind.onlineReport);
    });
  }

  testWidgets('Passwortfelder: keine Vorschläge, kein Lernen, keine umgewandelten Zeichen', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await tapSaveIcon(tester, l);
    await tap(tester, find.widgetWithText(RadioListTile<bool>, l.exportPwOwn));
    for (final f in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(f.obscureText, isTrue);
    }
    // Nur bei lesbarer Eingabe wären umgewandelte Zeichen der Standard.
    await tap(tester, find.byTooltip(l.passwordShow));
    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields, hasLength(2));
    for (final f in fields) {
      expect(f.decoration!.errorMaxLines, greaterThanOrEqualTo(10), reason: 'große Schrift: nichts abschneiden');
      expect(f.decoration!.helperMaxLines, greaterThanOrEqualTo(10));
      expect(f.obscureText, isFalse);
      expect(f.autocorrect, isFalse);
      expect(f.enableSuggestions, isFalse);
      expect(f.enableIMEPersonalizedLearning, isFalse);
      expect(f.smartDashesType, SmartDashesType.disabled);
      expect(f.smartQuotesType, SmartQuotesType.disabled);
      expect(f.maxLength, isNull);
    }
  });

  for (final setting in <bool>[true, false]) {
    testWidgets('Bildschirmschutz, solange ein Passwort lesbar ist, danach gilt die Einstellung ($setting)', (tester) async {
      final app = await buildTestApp();
      await app.services.settings.update((s) => s.copyWith(secureScreen: setting));
      final l = await open(tester, app);
      app.protection.last = null;
      await tapSaveIcon(tester, l);
      expect(app.protection.last, isTrue, reason: 'der Vorschlag ist lesbar');
      await tap(tester, find.widgetWithText(RadioListTile<bool>, l.exportPwOwn));
      expect(app.protection.last, setting, reason: 'die Eingabe ist verdeckt');
      await tap(tester, find.byTooltip(l.passwordShow));
      expect(app.protection.last, isTrue);
      await tap(tester, find.byTooltip(l.passwordHide));
      expect(app.protection.last, setting);
      await tap(tester, find.widgetWithText(RadioListTile<bool>, l.exportPwSuggested));
      expect(app.protection.last, isTrue);
      await tap(tester, find.text(l.cancel));
      expect(app.protection.last, setting, reason: 'nach Abbruch');

      await tapSaveIcon(tester, l);
      expect(app.protection.last, isTrue);
      await tap(tester, find.text(l.exportPwNoted));
      await confirm(tester, l);
      expect(app.protection.last, setting, reason: 'nach dem Speichern');
    });
  }

  testWidgets('gerechnet wird erst, wenn der Dialog weg und der Hinweis zu sehen ist; kein zweites Auslösen', (tester) async {
    var derivations = 0;
    ({int dialogs, int hints})? seen;
    late final AppLocalizations l;
    final app = await buildTestApp(
      exportCipher: ExportCipher(
        cost: ExportKdfCost.minimum,
        derive: (input) async {
          derivations++;
          seen = (dialogs: find.byType(AlertDialog).evaluate().length, hints: find.text(l.exportEncrypting).evaluate().length);
          return ExportCipher.deriveKey(input);
        },
      ),
    );
    l = await open(tester, app);
    await tapSaveIcon(tester, l);
    await tap(tester, find.text(l.exportPwNoted));
    await tester.tap(saveButton(l));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(derivations, 0);
    final icon = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.save_alt_outlined));
    expect(icon.onPressed, isNull, reason: 'gesperrt, solange verschlüsselt wird');
    expect(find.byWidgetPredicate((w) => w is Semantics && w.properties.liveRegion == true), findsWidgets, reason: 'wird vorgelesen');
    await pumpExport(tester);
    expect(derivations, 1);
    expect(seen, (dialogs: 0, hints: 1));
    expect((app.services.files as FakeFileAccess).saved, hasLength(1));
  });

  testWidgets('wer den Bildschirm vorher verlässt, bekommt keinen Speicherdialog mehr', (tester) async {
    final app = await buildTestApp();
    final l = await open(tester, app);
    await tapSaveIcon(tester, l);
    await tap(tester, find.text(l.exportPwNoted));
    await tester.tap(saveButton(l));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await pumpExport(tester);
    expect((app.services.files as FakeFileAccess).saved, isEmpty);
  });

  for (final (name, leave) in <(String, Future<void> Function(WidgetTester, TestApp))>[
    ('„Zurück“', (tester, app) => tester.tap(find.byType(BackButton))),
    ('Abmelden', (tester, app) => app.gateway.logout()),
  ]) {
    testWidgets('$name nach „Speichern“: kein Speicherdialog, auch während der Seitenübergang noch läuft', (tester) async {
      final app = await buildTestApp();
      await tester.pumpWidget(FamilyNexusApp(services: app.services));
      await tester.pumpAndSettle();
      app.services.navigatorKey.currentState!
          .push(MaterialPageRoute<void>(builder: (_) => const DataReportScreen(kind: DataReportKind.online)))
          .ignore();
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(tester.element(find.byType(DataReportScreen)));
      await tapSaveIcon(tester, l);
      await tap(tester, find.text(l.exportPwNoted));
      await tester.tap(saveButton(l));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160)); // Dialog weg, der Hinweis steht
      expect(find.text(l.exportEncrypting), findsOneWidget);
      await leave(tester, app);
      await pumpExport(tester);
      expect(find.byType(DataReportScreen), findsNothing);
      expect((app.services.files as FakeFileAccess).saved, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('hasLeft: verdeckt ist nicht verlassen', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey: navigator, home: const SizedBox()));
    final page = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    navigator.currentState!.push(page).ignore();
    await tester.pumpAndSettle();
    expect(hasLeft(page), isFalse);
    navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => const SizedBox())).ignore();
    await tester.pumpAndSettle();
    expect(hasLeft(page), isFalse, reason: 'liegt nur unter einer anderen Seite');
    navigator.currentState!
      ..pop()
      ..pop();
    expect(hasLeft(page), isTrue, reason: 'schon vor dem Ende des Übergangs');
    await tester.pumpAndSettle();
  });

  testWidgets('eine Übersicht über 8 MiB: Meldung ohne Passwortabfrage, nichts gespeichert', (tester) async {
    final app = await buildTestApp(dataInventory: _BigInventory());
    final l = await open(tester, app, kind: DataReportKind.local);
    await tapSaveIcon(tester, l);
    expect(find.text(l.exportTooLargeSave), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await pumpExport(tester);
    expect((app.services.files as FakeFileAccess).saved, isEmpty);
  });

  testWidgets('solange der Systemdialog offen ist, startet nichts Zweites', (tester) async {
    final app = await buildTestApp();
    final files = app.services.files as FakeFileAccess;
    final gate = files.saveGate = Completer<void>();
    final l = await open(tester, app);
    await tapSaveIcon(tester, l);
    await tap(tester, find.text(l.exportPwNoted));
    await confirm(tester, l);
    await tapSaveIcon(tester, l);
    expect(find.byType(AlertDialog), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(files.saved, hasLength(1));
  });

  testWidgets('ein Fehler der Verschlüsselung wird gemeldet, gespeichert wird nichts', (tester) async {
    final app = await buildTestApp(
      exportCipher: ExportCipher(cost: ExportKdfCost.minimum, derive: (_) async => throw UnsupportedError('geheim')),
    );
    final l = await open(tester, app);
    await tapSaveIcon(tester, l);
    await tap(tester, find.text(l.exportPwNoted));
    await confirm(tester, l);
    expect((app.services.files as FakeFileAccess).saved, isEmpty);
    expect(find.text(l.errUnknown), findsOneWidget);
    expect(find.text(l.exportEncrypting), findsNothing);
    await tapSaveIcon(tester, l);
    expect(find.text(l.exportPwTitle), findsOneWidget, reason: 'nicht mehr gesperrt');
  });
}

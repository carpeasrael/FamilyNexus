import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:family_nexus/app/app.dart';
import 'package:family_nexus/data/platform/file_access.dart';
import 'package:family_nexus/domain/attachment_policy.dart';
import 'package:family_nexus/domain/chat.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/shell_finders.dart';
import '../support/caret.dart';
import '../support/photo_builder.dart';
import '../support/photo_samples.dart';
import '../support/test_app.dart';

/// #626: „Foto senden“ im Chat.
void main() {
  final tagged = splice(PhotoSamples.jpegSequential, afterJfif, exifSegment(orientation: 6));

  Future<({TestApp app, FakeFileAccess files, String dm})> open(WidgetTester tester, {String lang = 'de'}) async {
    final app = await buildTestApp(lang: lang);
    final ben = app.server.newDevice();
    await ben.login(server: ServerUrl.tryParse(app.server.host)!, username: 'ben', password: 'geheim456');
    final room = app.gateway.familyRoom!;
    room.membership['@ben:${app.server.host}'] = MemberStatus.joined;
    ben.attachFamilyRoom(room.id);
    final dm = await app.gateway.startDirectChat(ben.userId!);
    await ben.sendMessage('Hallo Anna', threadId: dm);
    await tester.pumpWidget(FamilyNexusApp(services: app.services));
    await tester.pumpAndSettle();
    await tester.tap(navTab('Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('thread-family')));
    await tester.pumpAndSettle();
    return (app: app, files: app.services.files as FakeFileAccess, dm: dm);
  }

  List<ChatMessage> sent(TestApp app, [String thread = ChatThread.familyId]) =>
      app.gateway.messagesIn(thread).where((m) => m.attachment != null).toList();

  Future<Uint8List> bytesOf(TestApp app, ChatMessage m, [String thread = ChatThread.familyId]) => app.gateway.loadAttachment(m.id, threadId: thread);

  Future<void> tapPhoto(WidgetTester tester, [String label = 'Foto senden']) async {
    await tester.tap(find.byTooltip(label));
    await tester.pumpAndSettle();
  }

  testWidgets('#626: „Foto senden“ sendet das Foto ohne Orts- und Kameradaten, Name bereinigt und angeglichen', (tester) async {
    final t = await open(tester);
    t.files.nextPhoto = PickedFile(name: 'IMG:0001.HEIC', bytes: tagged);
    await tapPhoto(tester);
    expect((t.files.photoPicks, t.files.picks, t.files.imagePicks), (1, 0, 0));
    final m = sent(t.app).single;
    expect(m.attachment!.name, 'IMG_0001.jpg');
    final bytes = await bytesOf(t.app, m);
    expect(latin1.decode(bytes), isNot(contains(gpsText)));
    expect(latin1.decode(bytes), isNot(contains(cameraText)));
    expect(jpegSegments(bytes).where((s) => s.marker == 0xE1), hasLength(1), reason: 'nur die Ausrichtung');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('#626: „Datei anhängen“ sendet dieselbe Datei weiter unverändert', (tester) async {
    final t = await open(tester);
    t.files.next = PickedFile(name: 'foto.jpg', bytes: tagged);
    await tester.tap(find.byTooltip('Datei anhängen'));
    await tester.pumpAndSettle();
    expect((t.files.photoPicks, t.files.picks), (0, 1));
    expect(await bytesOf(t.app, sent(t.app).single), tagged);
  });

  testWidgets('#626: Abbruch der Auswahl sendet nichts und meldet nichts', (tester) async {
    final t = await open(tester);
    await tapPhoto(tester);
    expect(t.files.photoPicks, 1);
    expect(sent(t.app), isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  for (final (lang, label, format, pixels, size) in <(String, String, String, String, String)>[
    (
      'de',
      'Foto senden',
      'Dieses Bild lässt sich nicht senden. Unterstützt werden JPEG, PNG, GIF und WebP.',
      'Dieses Foto ist zu groß (mehr als 50 Megapixel).',
      'Dieser Anhang ist nicht erlaubt (Typ oder Größe).',
    ),
    (
      'en',
      'Send photo',
      'This picture cannot be sent. Supported formats: JPEG, PNG, GIF and WebP.',
      'This photo is too large (more than 50 megapixels).',
      'This attachment is not allowed (type or size).',
    ),
  ]) {
    testWidgets('#626: Hinweis statt Senden bei HEIC, kaputter Datei, zu vielen Bildpunkten und zu großer Datei ($lang)', (tester) async {
      final t = await open(tester, lang: lang);
      final heic = latin1.encode('\x00\x00\x00\x18ftypheic$gpsText');
      for (final (name, bytes, message) in <(String, Uint8List, String)>[
        ('IMG_0001.HEIC', heic, format),
        ('IMG_0002.jpg', heic, format),
        ('kaputt.jpg', Uint8List.sublistView(tagged, 0, tagged.length - 50), format),
        ('gross.jpg', jpegWithSize(PhotoSamples.jpegSequential, 8000, 6251), pixels),
        ('riesig.jpg', Uint8List(AttachmentPolicy.maxBytes + 1), size),
      ]) {
        t.files.nextPhoto = PickedFile(name: name, bytes: bytes);
        await tapPhoto(tester, label);
        expect(find.text(message), findsOneWidget, reason: name);
        expect(sent(t.app), isEmpty, reason: name);
        ScaffoldMessenger.of(tester.element(find.byType(TextField))).removeCurrentSnackBar();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('#626: Gesprächswechsel während der Auswahl: Foto und Antwort gehen dorthin, wo getippt wurde', (tester) async {
    final t = await open(tester);
    Future<void> switchTo(String id) async {
      await tester.tap(find.byTooltip('Zurück zu den Gesprächen'));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey<String>('thread-$id')));
      await tester.pumpAndSettle();
    }

    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    t.files
      ..nextPhoto = PickedFile(name: 'foto.jpg', bytes: tagged)
      ..pickGate = gate;
    await switchTo(t.dm);
    await tester.longPress(find.text('Hallo Anna'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Antworten'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Foto senden'));
    await tester.pump();
    await switchTo(ChatThread.familyId);
    gate.complete();
    await tester.pumpAndSettle();
    expect(sent(t.app), isEmpty);
    expect(sent(t.app, t.dm).single.replyToId, isNotNull);
    await switchTo(t.dm);
    expect(find.byTooltip('Antwort abbrechen'), findsNothing, reason: 'der Bezug ist verbraucht');
  });

  // [height]: Höhe des leeren Felds, wo es einzeilig ist (Textzeile und zweimal 16 Abstand).
  for (final (name, size, scale, stacked, height) in <(String, Size, double, bool, double?)>[
    ('schmal, normale Schrift', const Size(320, 568), 1, false, 56),
    ('üblich, normale Schrift', const Size(390, 844), 1, false, 56),
    ('schmal, doppelte Schrift', const Size(320, 568), 2, true, null),
    ('breit, doppelte Schrift', const Size(500, 800), 2, false, 80),
  ]) {
    testWidgets('#626: $name: Knöpfe ${stacked ? 'übereinander, das Eingabefeld behält seine Breite' : 'nebeneinander'}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      expect(tester.takeException(), isNull);
      final photo = tester.getRect(find.widgetWithIcon(IconButton, Icons.photo_outlined));
      final file = tester.getRect(find.widgetWithIcon(IconButton, Icons.attach_file));
      final field = tester.getRect(find.byType(TextField));
      expect(photo.left, greaterThanOrEqualTo(0));
      if (stacked) {
        expect(photo.bottom, lessThanOrEqualTo(file.top));
        expect(photo.left, file.left);
      } else {
        expect(photo.right, lessThanOrEqualTo(file.left));
        expect(photo.top, file.top);
      }
      expect(file.right, lessThanOrEqualTo(field.left));
      expect(field.width, size.width - 16 - (stacked ? 2 : 3) * 48);
      if (height != null) expect(field.height, height);
      for (final r in <Rect>[photo, file]) {
        expect(r.shortestSide, greaterThanOrEqualTo(48));
      }
    });
  }

  const long = 'Ein recht langer Text, der im schmalen Feld über mehrere Zeilen läuft und umbricht';
  // [preview]: Die Antwortvorschau ist zu sehen; sonst weicht sie der Textzeile, die Antwort bleibt gesetzt.
  for (final (size, scale, keyboard, reply, preview) in <(Size, double, double, bool, bool)>[
    (const Size(360, 640), 1.3, 270, true, true),
    (const Size(320, 568), 2, 253, false, false),
    (const Size(320, 568), 2, 253, true, false),
    (const Size(320, 568), 2, 280, false, false),
    (const Size(320, 568), 3, 0, false, false),
    (const Size(844, 390), 1, 209, false, false),
  ]) {
    testWidgets('#626: wenig Platz ($size, Schrift $scale, Tastatur $keyboard, Antwort $reply): die Eingabeleiste bleibt ganz sichtbar, langer Text scrollt', (tester) async {
      await open(tester);
      if (reply) {
        await tester.tap(find.byTooltip('Zurück zu den Gesprächen'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Hallo Anna'));
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Hallo Anna'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Antworten'));
        await tester.pumpAndSettle();
      }
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), long);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Antwort abbrechen'), preview ? findsOneWidget : findsNothing);
      expectCaretVisible(tester, bottom: size.height - keyboard);
      for (final f in <Finder>[
        find.byType(TextField),
        find.byTooltip('Foto senden'),
        find.byTooltip('Datei anhängen'),
        find.byTooltip('Senden'),
      ]) {
        expect(tester.getRect(f).bottom, lessThanOrEqualTo(size.height - keyboard), reason: '$f');
      }
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, long);
      if (reply) {
        tester.view.viewInsets = FakeViewPadding.zero;
        tester.platformDispatcher.textScaleFactorTestValue = 1;
        await tester.pumpAndSettle();
        expect(find.byTooltip('Antwort abbrechen'), findsOneWidget, reason: 'die Antwort ist noch gesetzt');
      }
    });
  }
}

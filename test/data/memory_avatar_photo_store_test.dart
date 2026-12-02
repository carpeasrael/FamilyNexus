import 'dart:typed_data';

import 'package:family_nexus/domain/avatar_photo.dart';
import 'package:family_nexus/domain/avatar_photo_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_avatar_photo_store.dart';

/// #650: Das Double für Oberflächentests folgt demselben Vertrag wie `SqlAvatarPhotoStore`: Ein Foto, das während des
/// Sendens ersetzt oder entfernt wurde, wird Schwärz-Auftrag der aktuellen Zeile; nie das gültige Ereignis.
const String _room = '!familie:fake.test';
const String _anna = '@anna:fake.test';

StoredAvatarPhoto _stored(String id, int createdAt, {String eventId = '', bool published = false}) => StoredAvatarPhoto(
  photo: AvatarPhoto(owner: _anna, id: id, createdAt: createdAt, cleared: false, width: 64, height: 64, bytes: Uint8List.fromList(<int>[1, 2, 3])),
  eventId: eventId,
  published: published,
);

void main() {
  late MemoryAvatarPhotoStore store;
  setUp(() => store = MemoryAvatarPhotoStore());

  test('ersetzt während des Sendens: die Ereignis-ID wird Auftrag der neuen Zeile, einmalig', () async {
    await store.putPhoto(_room, _stored('a', 1000));
    await store.putPhoto(_room, _stored('b', 2000), queueRedactOfPrevious: true);
    await store.markPublished(_room, _anna, 'a', r'$evA');
    await store.markPublished(_room, _anna, 'a', r'$evA');
    final s = (await store.photo(_room, _anna))!;
    expect(s.photo.id, 'b');
    expect(s.redactIds, <String>[r'$evA']);
    expect(s.published, isFalse);
    expect(s.eventId, isEmpty);
  });

  test('offene Aufträge der aktuellen Zeile bleiben erhalten', () async {
    await store.putPhoto(_room, _stored('a', 1000, eventId: r'$evA1', published: true));
    await store.putPhoto(_room, _stored('b', 2000), queueRedactOfPrevious: true);
    await store.markPublished(_room, _anna, 'a', r'$evA2');
    expect((await store.photo(_room, _anna))!.redactIds, <String>[r'$evA1', r'$evA2']);
  });

  test('nie das gültige Ereignis der aktuellen Zeile, nie eine leere Ereignis-ID, ohne Zeile nichts', () async {
    await store.markPublished(_room, _anna, 'a', r'$evA');
    expect(await store.photo(_room, _anna), isNull);
    await store.putPhoto(_room, _stored('b', 2000, eventId: r'$evB', published: true));
    await store.markPublished(_room, _anna, 'a', r'$evB');
    await store.markPublished(_room, _anna, 'a', '');
    final s = (await store.photo(_room, _anna))!;
    expect(s.redactIds, isEmpty);
    expect(s.eventId, r'$evB');
    expect(s.published, isTrue);
  });
}

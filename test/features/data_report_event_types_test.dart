import 'package:family_nexus/domain/anniversary_codec.dart';
import 'package:family_nexus/domain/contacts.dart';
import 'package:family_nexus/domain/data_inventory.dart';
import 'package:family_nexus/domain/event_theme_codec.dart';
import 'package:family_nexus/domain/member_avatars.dart';
import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/reaction_codec.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:family_nexus/features/settings/data_report.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  String report(String locale) => DataReport.online(
        l: lookupAppLocalizations(Locale(locale)),
        now: DateTime(2026, 11, 1),
        version: '1.2.1',
        inventory: const OnlineInventory(
          server: 'https://fake.test',
          userId: '@ida:fake.test',
          deviceId: 'GERAET',
          displayName: null,
          hasAvatar: false,
          devices: [],
          crossSigning: false,
          keyBackup: false,
          accountDataTypes: <String>[],
          rooms: <InventoryRoom>[
            InventoryRoom(
              id: '!raum:fake.test',
              kind: InventoryRoomKind.family,
              name: '',
              encrypted: true,
              membership: 'join',
              joinedMembers: 2,
              invitedMembers: 0,
              cachedEvents: 3,
              eventTypes: <String, int>{ReactionCodec.type: 2, 'm.reaction': 1, EventThemeCodec.type: 3, AvatarPresets.type: 4, AnniversaryCodec.type: 5, TimeOffCodec.type: 6},
              attachments: 0,
            ),
          ],
        ),
      );

  test('#139: der neue Reaktionstyp erscheint wie der alte als „Reaktionen“', () {
    expect(report('de'), contains('Reaktionen (${ReactionCodec.type}): 2'));
    expect(report('de'), contains('Reaktionen (m.reaction): 1'));
    expect(report('en'), contains('Reactions (${ReactionCodec.type}): 2'));
  });

  test('E-99: der Ereignistyp der Kalender-Themen hat ein eigenes Label (de und en)', () {
    expect(report('de'), contains('Kalender-Themen (${EventThemeCodec.type}): 3'));
    expect(report('en'), contains('Calendar themes (${EventThemeCodec.type}): 3'));
  });

  test('E-104: der Ereignistyp der Geburts- und Gedenktage hat ein eigenes Label (de und en)', () {
    expect(report('de'), contains('Geburts- und Gedenktage (${AnniversaryCodec.type}): 5'));
    expect(report('en'), contains('Birthdays and memorial days (${AnniversaryCodec.type}): 5'));
  });

  test('E-121: der Ereignistyp für Ferien und Urlaub hat ein eigenes Label (de und en)', () {
    expect(report('de'), contains('Ferien und Urlaub (${TimeOffCodec.type}): 6'));
    expect(report('en'), contains('Holidays and leave (${TimeOffCodec.type}): 6'));
  });

  test('E-101: der Zustandstyp der Avatar-Wahl hat ein eigenes Label (de und en)', () {
    expect(report('de'), contains('Avatar-Wahl (${AvatarPresets.type}): 4'));
    expect(report('en'), contains('Avatar choice (${AvatarPresets.type}): 4'));
  });

  test('#261: lokales Protokoll nennt den eigenen Anzeigenamen, ohne Namen „nicht gesetzt“', () {
    const local = LocalInventory(
      locations: StorageLocations(
        databaseDirectory: '/tmp/db',
        appDatabase: '/tmp/db/app.db',
        matrixDatabase: '/tmp/db/matrix.db',
        keyStore: KeyStoreKind.linuxSecretService,
      ),
      keys: <LocalKey>[],
      tables: <LocalTable>[],
    );
    OnlineInventory matrix(String? name) => OnlineInventory(
          server: 'https://fake.test',
          userId: '@ida:fake.test',
          deviceId: 'GERAET',
          displayName: name,
          hasAvatar: false,
          devices: const [],
          crossSigning: false,
          keyBackup: false,
          accountDataTypes: const <String>[],
          rooms: const <InventoryRoom>[],
        );
    String localReport(String locale, String? name) => DataReport.local(
          l: lookupAppLocalizations(Locale(locale)),
          inventory: local,
          matrix: matrix(name),
          now: DateTime(2026, 11, 4),
          version: '1.2.2',
        );
    expect(localReport('de', null), contains('Anzeigename: nicht gesetzt'));
    expect(localReport('en', null), contains('Display name: not set'));
    expect(localReport('de', 'Ida'), contains('Anzeigename: Ida'));
  });

  test('#259: Online-Protokoll nennt den über .well-known ermittelten Homeserver nur, wenn er abweicht', () {
    String online(String locale, {required String server, String? homeserver}) => DataReport.online(
          l: lookupAppLocalizations(Locale(locale)),
          now: DateTime(2026, 11, 4),
          version: '1.2.2',
          inventory: OnlineInventory(
            server: server,
            homeserver: homeserver,
            userId: '@ida:chaostribunal.de',
            deviceId: 'GERAET',
            displayName: null,
            hasAvatar: false,
            devices: const [],
            crossSigning: false,
            keyBackup: false,
            accountDataTypes: const <String>[],
            rooms: const <InventoryRoom>[],
          ),
        );
    final de = online('de', server: 'https://matrix-synapse.example', homeserver: 'https://matrix.chaostribunal.de');
    expect(de, contains('Server: https://matrix-synapse.example\n'));
    expect(de, contains('Homeserver (über .well-known ermittelt): https://matrix.chaostribunal.de\n'));
    expect(de.indexOf('Server: '), lessThan(de.indexOf('Homeserver (')), reason: 'Zusatzzeile direkt nach „Server“');
    expect(
      online('en', server: 'https://matrix-synapse.example', homeserver: 'https://matrix.chaostribunal.de'),
      contains('Homeserver (resolved via .well-known): https://matrix.chaostribunal.de'),
    );
    for (final (server, homeserver) in <(String, String?)>[
      ('https://hs.example', 'https://hs.example'),
      ('https://hs.example', 'https://hs.example/'),
      ('https://hs.example', null),
    ]) {
      expect(online('de', server: server, homeserver: homeserver), isNot(contains('Homeserver')), reason: '$homeserver');
    }
  });

  test('#119 K5 (Abnahme 12): Kontaktdatensätze und Sperren der Moderatoren haben Namen (de und en), der Roh-Typ steht in Klammern', () {
    String rep(String locale) => DataReport.online(
      l: lookupAppLocalizations(Locale(locale)),
      now: DateTime(2026, 11, 29),
      version: '1.2.1',
      inventory: const OnlineInventory(
        server: 'https://fake.test',
        userId: '@ida:fake.test',
        deviceId: 'GERAET',
        displayName: null,
        hasAvatar: false,
        devices: [],
        crossSigning: false,
        keyBackup: false,
        accountDataTypes: <String>[],
        rooms: <InventoryRoom>[
          InventoryRoom(
            id: '!raum:fake.test',
            kind: InventoryRoomKind.private,
            name: '',
            encrypted: true,
            membership: 'join',
            joinedMembers: 1,
            invitedMembers: 0,
            cachedEvents: 5,
            eventTypes: <String, int>{ContactCodec.type: 3, MemberPolicyCodec.type: 2},
            attachments: 0,
          ),
        ],
      ),
    );
    expect(rep('de'), contains('Kontakte (Datensätze) (${ContactCodec.type}): 3'));
    expect(rep('de'), contains('Sperren der Kontakte durch Moderatoren (${MemberPolicyCodec.type}): 2'));
    expect(rep('en'), contains('Contacts (records) (${ContactCodec.type}): 3'));
    expect(rep('en'), contains('Contact blocks by moderators (${MemberPolicyCodec.type}): 2'));
  });

  test('#686 AC-003: lokale Datenübersicht nennt die volle Matrix-ID „Benutzer-ID“ / “User ID” (de und en)', () {
    const local = LocalInventory(
      locations: StorageLocations(
        databaseDirectory: '/tmp/db',
        appDatabase: '/tmp/db/app.db',
        matrixDatabase: '/tmp/db/matrix.db',
        keyStore: KeyStoreKind.linuxSecretService,
      ),
      keys: <LocalKey>[],
      tables: <LocalTable>[],
    );
    const matrix = OnlineInventory(
      server: 'https://fake.test',
      userId: '@ida:fake.test',
      deviceId: 'GERAET',
      displayName: null,
      hasAvatar: false,
      devices: [],
      crossSigning: false,
      keyBackup: false,
      accountDataTypes: <String>[],
      rooms: <InventoryRoom>[],
    );
    String localReport(String locale) => DataReport.local(
          l: lookupAppLocalizations(Locale(locale)),
          inventory: local,
          matrix: matrix,
          now: DateTime(2026, 12, 19),
          version: '1.3.0',
        );
    final de = localReport('de');
    final en = localReport('en');
    expect(_sectionLines(de, 'Matrix-Datenbank (Zwischenspeicher)'), contains('Benutzer-ID: @ida:fake.test (GERAET)'), reason: 'de');
    expect(_sectionLines(en, 'Matrix database (cache)'), contains('User ID: @ida:fake.test (GERAET)'), reason: 'en');
    for (final (lang, text) in [('de', de), ('en', en)]) {
      expect(text, isNot(contains('Benutzername:')), reason: lang);
      expect(text, isNot(contains('Username:')), reason: lang);
    }
  });

  test('#686 AC-004: Online-Datenübersicht nennt die volle Matrix-ID „Benutzer-ID“ / “User ID” (de und en)', () {
    final de = report('de');
    final en = report('en');
    expect(_sectionLines(de, 'Konto'), contains('Benutzer-ID: @ida:fake.test'), reason: 'de');
    expect(_sectionLines(en, 'Account'), contains('User ID: @ida:fake.test'), reason: 'en');
    for (final (lang, text) in [('de', de), ('en', en)]) {
      expect(text, isNot(contains('Benutzername:')), reason: lang);
      expect(text, isNot(contains('Username:')), reason: lang);
    }
  });
}

/// Die Zeilen des Abschnitts „== [heading] ==“ eines Berichts bis zur nächsten Überschrift; fehlt der Abschnitt, scheitert
/// der Test. Die ID-Zeile gilt nur im richtigen Abschnitt, nicht „irgendwo im Text“.
List<String> _sectionLines(String report, String heading) {
  final start = report.indexOf('== $heading ==');
  if (start < 0) fail('Abschnitt „$heading“ fehlt im Bericht:\n$report');
  final next = report.indexOf('\n== ', start + 1);
  return (next < 0 ? report.substring(start) : report.substring(start, next)).split('\n');
}

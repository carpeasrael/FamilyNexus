import 'package:family_nexus/data/db/app_database.dart';
import 'package:family_nexus/data/db/sql_time_off_store.dart';
import 'package:family_nexus/data/matrix/matrix_gateway.dart';
import 'package:family_nexus/data/matrix/sdk_matrix_gateway.dart';
import 'package:family_nexus/data/sync/time_off_sync.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/invite_link.dart';
import 'package:family_nexus/domain/permissions.dart';
import 'package:family_nexus/domain/security.dart';
import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_codec.dart';
import 'package:family_nexus/domain/time_off_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show Direction, EventTypes;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/time_off_fixtures.dart';
import 'e2e_support.dart';

/// #604, E-121: Ferien und Urlaub gegen den echten Synapse, über die ganze Kette (Gateway, Signal-Scan, Sync, lokale
/// Ablage). Läuft nur mit `tool/e2e.sh` (Docker, Synapse, vodozemac).
///
/// Der Schalter `TimeOffFlags.enabled` ist in diesem Stand `false`; er wirkt nur in der Factory. Die Tests bauen Dienst
/// und Sync unmittelbar.
Future<SdkMatrixGateway> _login(String prefix) async {
  final a = await E2e.loggedIn(prefix, ensureAvatarPermission: false);
  await E2e.until(() => a.gateway.initialSyncDone, what: 'Sync $prefix');
  await a.gateway.setUpSecurity();
  await E2e.until(() => a.gateway.securityState == SecurityState.ready, what: 'Sicherung $prefix');
  return a.gateway;
}

/// Beitritt über Anfrage → Bestätigung → Annahme (dupliziert aus `gateway_avatar_photo_e2e_test.dart`, dort dateiprivat).
Future<void> _join(SdkMatrixGateway mod, SdkMatrixGateway user) async {
  final link = InviteLink.tryParse(await mod.createInviteLink(), now: DateTime.now(), ownHost: 'localhost')!;
  await user.requestToJoin(link);
  await E2e.until(() => user.joinRequestPending, what: 'Anfrage wartet');
  await E2e.until(() => mod.family?.member(user.userId!)?.status == MemberStatus.requested, what: 'Moderator sieht Anfrage');
  await mod.approveRequest(user.userId!);
  await E2e.until(() => user.invitations.isNotEmpty, what: 'Einladung eingetroffen');
  await user.acceptInvitation(user.invitations.single.roomId);
  await E2e.until(() => user.family != null, what: 'Familie beim neuen Mitglied');
  await E2e.until(() => mod.family?.member(user.userId!)?.status == MemberStatus.joined, what: 'Mitglied beigetreten');
}

/// Ein Gerät mit lokaler Ablage, Dienst und Sync.
class _Peer {
  _Peer(this.gateway, this.db, this.store, this.service, this.sync);
  final SdkMatrixGateway gateway;
  final Database db;
  final SqlTimeOffStore store;
  final TimeOffService service;
  final TimeOffSync sync;

  String get userId => gateway.userId!;

  static Future<_Peer> start(SdkMatrixGateway g) async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(singleInstance: false));
    for (final m in AppDatabase.migrations) {
      await m(db);
    }
    final store = SqlTimeOffStore(db);
    final service = TimeOffService(
      store: store,
      myUserId: g.userId!,
      roleOf: (id) => Permissions.roleOf(g.family, id),
      today: () => DateTime.utc(2026, 7, 1),
      clock: () => DateTime.now().toUtc(),
    );
    final sync = TimeOffSync(gateway: g, service: service, store: store, retryInterval: const Duration(seconds: 2))..start();
    return _Peer(g, db, store, service, sync);
  }

  Future<TimeOff?> at(TimeOff t) => store.get(t.kind, t.owner, t.id);

  Future<void> close() async {
    sync.dispose();
    await db.close();
  }
}

void main() {
  group('Ferien und Urlaub (#604, E-121)', skip: E2e.enabled ? false : E2e.skipReason, () {
    final peers = <_Peer>[];
    tearDown(() async {
      for (final p in peers) {
        await p.close();
      }
      peers.clear();
    });

    final from = DateTime.utc(2026, 7, 10);
    final to = DateTime.utc(2026, 7, 20);

    /// [mod] hat die Familie angelegt, [member] ist beigetreten.
    Future<({_Peer mod, _Peer member})> twoMembers(String prefix) async {
      final g1 = await _login('${prefix}1');
      await g1.createFamily('Ferien-Familie');
      await E2e.until(() => g1.family != null, what: 'Familie angelegt');
      final g2 = await _login('${prefix}2');
      await _join(g1, g2);
      final mod = await _Peer.start(g1);
      final member = await _Peer.start(g2);
      peers.addAll(<_Peer>[mod, member]);
      return (mod: mod, member: member);
    }

    test('(a) Ferien und Urlaub kommen in beide Richtungen verschlüsselt an; Ferien eines Mitglieds werden verworfen', () async {
      final t = await twoMembers('to-a');
      final h = await t.mod.service.createHoliday(name: 'GEHEIME-FERIEN', from: from, to: to);
      await t.mod.sync.publishPending();
      await E2e.untilAsync(() async => await t.member.at(h) == h, what: 'Mitglied erhält die Ferien');

      final modLeave = await t.mod.service.createLeave(from: from, to: to);
      await t.mod.sync.publishPending();
      await E2e.untilAsync(() async => await t.member.at(modLeave) == modLeave, what: 'Mitglied erhält den Urlaub');

      // Das Gateway verweigert dem Mitglied Ferien; ein veränderter Client schickt sie am Gateway vorbei, verschlüsselt.
      final fake = holiday(name: 'Falsche Ferien', by: t.member.userId);
      await expectLater(
        t.member.gateway.publishTimeOff(fake),
        throwsA(isA<GatewayException>().having((e) => e.error, 'error', GatewayError.notAllowed)),
      );
      final room = t.member.gateway.sdkClient!.getRoomById(t.member.gateway.family!.roomId)!;
      expect(await room.sendEvent(TimeOffCodec.encode(fake), type: TimeOffCodec.type), isNotNull, reason: 'der Server nimmt es an');

      // Der Urlaub danach belegt, dass die falschen Ferien schon verarbeitet sind (gleiche Zeitleiste, Reihenfolge).
      final l = await t.member.service.createLeave(from: from, to: to, name: 'GEHEIMER-URLAUB');
      await t.member.sync.publishPending();
      await E2e.untilAsync(() async => await t.mod.at(l) == l, what: 'Moderator erhält den Urlaub');
      expect(await t.mod.at(fake), isNull);
      expect(await t.mod.store.all(), hasLength(3));

      final raw = await t.mod.gateway.sdkClient!.getRoomEvents(room.id, Direction.b, limit: 60);
      expect(raw.chunk.where((e) => e.type == EventTypes.Encrypted), isNotEmpty, reason: 'Kontrolle: der Server liefert die Ereignisse');
      expect(raw.chunk.where((e) => e.type == TimeOffCodec.type), isEmpty);
      final dump = raw.chunk.map((e) => '${e.type} ${e.content}').join('\n');
      for (final secret in <String>['GEHEIME-FERIEN', 'GEHEIMER-URLAUB', 'Falsche Ferien']) {
        expect(dump, isNot(contains(secret)));
      }
    });

    test('(b) Moderator entfernt fremden Urlaub; der Besitzer kann ihn danach noch löschen', () async {
      final t = await twoMembers('to-b');
      final l = await t.member.service.createLeave(from: from, to: to);
      await t.member.sync.publishPending();
      await E2e.untilAsync(() async => await t.mod.at(l) == l, what: 'Moderator erhält den Urlaub');

      await t.mod.service.removeLeave(t.member.userId, l.id);
      await t.mod.sync.publishPending();
      await E2e.untilAsync(() => t.member.service.isRemoved(t.member.userId, l.id), what: 'Besitzer erfährt vom Entfernen');
      await expectLater(t.member.service.updateLeave(l.id, from: from, to: from), throwsA(isA<TimeOffException>()));

      await t.member.service.deleteLeave(l.id);
      await t.member.sync.publishPending();
      await E2e.untilAsync(() async => (await t.mod.at(l))?.deleted ?? false, what: 'Löschmarke beim Moderator');
      expect(await t.mod.service.isRemoved(t.member.userId, l.id), isTrue, reason: 'das Entfernen bleibt gespeichert');
    });

    test('(c) ein später beigetretenes Mitglied erhält Ferien, Urlaub und Entfernen durch den Resync', () async {
      final t = await twoMembers('to-c');
      final h = await t.mod.service.createHoliday(name: 'Sommerferien', from: from, to: to);
      await t.mod.sync.publishPending();
      final gone = await t.member.service.createLeave(from: from, to: to, name: 'entfernt');
      final kept = await t.member.service.createLeave(from: from, to: to, name: 'bleibt');
      await t.member.sync.publishPending();
      await E2e.untilAsync(() async => await t.mod.at(gone) != null && await t.mod.at(kept) != null, what: 'Moderator erhält beide');
      await t.mod.service.removeLeave(t.member.userId, gone.id);
      await t.mod.sync.publishPending();
      await E2e.untilAsync(() => t.member.service.isRemoved(t.member.userId, gone.id), what: 'Besitzer erfährt vom Entfernen');

      final g3 = await _login('to-c3');
      await _join(t.mod.gateway, g3);
      final third = await _Peer.start(g3);
      peers.add(third);
      await E2e.untilAsync(
        () async => await third.at(h) == h && await third.at(kept) == kept && await third.service.isRemoved(t.member.userId, gone.id),
        timeout: const Duration(seconds: 60),
        what: 'Drittes Mitglied hat den Stand durch den Resync',
      );
    });
  });
}

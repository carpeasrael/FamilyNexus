import 'package:family_nexus/data/sync/time_off_sync.dart';
import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/permissions.dart';
import 'package:family_nexus/domain/server.dart';
import 'package:family_nexus/domain/time_off_service.dart';

import 'fake_matrix.dart';
import 'memory_time_off_store.dart';
import 'time_off_fixtures.dart';

/// Ein Gerät eines Nutzers mit Ferien und Urlaub: Gateway, lokale Ablage, Dienst und Sync (#604, E-121).
class TimeOffPeer {
  TimeOffPeer._(this.gateway, this.store);

  final FakeMatrixGateway gateway;
  final MemoryTimeOffStore store;
  late final TimeOffService service;
  late final TimeOffSync sync;

  /// Ersetzt die Rolle aus der Familie (z. B. „unbekannt“, solange die Mitgliederliste fehlt).
  Role? Function(String userId)? roleOverride;

  String get userId => gateway.userId!;

  static var _ids = 0;

  static Future<TimeOffPeer> create(
    FakeMatrixServer server,
    String user,
    String password, {
    String? familyRoomId,
    String? createFamily,
    MemoryTimeOffStore? store,
  }) async {
    final gw = server.newDevice();
    await gw.login(server: ServerUrl.tryParse(server.host)!, username: user, password: password);
    if (createFamily != null) await gw.createFamily(createFamily);
    if (familyRoomId != null) gw.attachFamilyRoom(familyRoomId);
    final peer = TimeOffPeer._(gw, store ?? MemoryTimeOffStore());
    peer.service = TimeOffService(
      store: peer.store,
      myUserId: gw.userId!,
      roleOf: (id) => peer.roleOverride != null ? peer.roleOverride!(id) : Permissions.roleOf(gw.family, id),
      today: () => DateTime.utc(2026, 7, 1),
      clock: () => server.now(),
      idGenerator: () => timeOffId(500000 + ++_ids),
    );
    peer.sync = TimeOffSync(
      gateway: gw,
      service: peer.service,
      store: peer.store,
      retryInterval: const Duration(hours: 1),
      // Der Peer sendet nur, wenn der Test publishPending() oder flush aufruft.
      kickDelay: const Duration(hours: 1),
    )..start();
    return peer;
  }

  Future<void> flush(List<TimeOffPeer> others) async {
    await sync.publishPending();
    await pumpAll(<TimeOffPeer>[this, ...others]);
  }

  static Future<void> pumpAll(List<TimeOffPeer> peers) async {
    for (var i = 0; i < 3; i++) {
      for (final p in peers) {
        await Future<void>.delayed(Duration.zero);
        await p.sync.idle();
      }
    }
  }

  void dispose() => sync.dispose();
}

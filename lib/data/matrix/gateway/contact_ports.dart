part of '../sdk_matrix_gateway.dart';

/// Member der Kontakt- und Gruppenmodule, die andere Module aufrufen (E-96, Nachtrag #652). Anbietende und aufrufende
/// Module nennen die Schnittstelle in `implements`; der Rumpf trägt `@override`, das aufrufende Modul deklariert den
/// Member nicht selbst (sonst meldet der Analyzer am Rumpf wieder `unused_element`).
abstract interface class _ContactPorts {
  List<ChatThread> _groupThreads();
  Future<bool> _syncGroupRooms(Client client, PolicyContext ctx, String me);
  Future<bool> _awaitMembers(Room r);
  Future<void> _openGroupThread(String threadId);

  /// Beigetretenes Mitglied einer eingestuften Gruppe (K4-3, `contact_groups.dart`): darf seine Schlüsseländerung akzeptieren.
  bool _groupMemberAcceptable(String userId);
  Future<void> _prepareGroupSend(String threadId);
  Room _requireGroupRoom(String threadId, Room room);
  Future<void> _leaveGroup(String threadId);
  PeerMembership _peerMembershipOf(Room r, String peer);
  String? _contactRoomOf(String peer);
  Room _requireContactRoom(String threadId, Room room);
  ContactReachability _reachabilityOf(String peer);
  Future<Map<String, ContactReachability>> _freshReachabilityMany(Iterable<String> userIds);
}

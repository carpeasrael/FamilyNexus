part of '../sdk_matrix_gateway.dart';

/// Zustandstypen, die das SDK auch bei einem nicht nachgeladenen Raum (`Room.partial`) immer im Speicher hält
/// (SDK-Vorgabe plus `importantStateEvents` in `_openClient`). Nur sie darf eine Wartebedingung verlangen: Bei allen
/// anderen (z. B. `m.room.power_levels`) liefe das Warten sonst immer in den Zeitablauf (#710).
const Set<String> _alwaysInMemoryStateTypes = <String>{
  'm.room.encryption',
  'm.room.history_visibility',
  'm.room.join_rules',
};

/// Trägt der Raum jedes Ereignis aus `initial_state` mit genau dem Inhalt, den `createRoom` mitbekam?
///
/// Verglichen wird der **Inhalt**, nicht das Vorhandensein: Ein Server darf vor `initial_state` die Ereignisse der
/// Voreinstellung `private_chat` senden (`m.room.join_rules` = `invite`, `m.room.history_visibility` = `shared`). Ein
/// solcher Zwischenstand genügt nicht. Der Name (`m.room.name`) und `m.room.power_levels` gehören bewusst nicht dazu.
bool _carriesInitialState(Room room, Iterable<({String type, Map<String, Object?> content})> initialState) {
  for (final s in initialState) {
    assert(_alwaysInMemoryStateTypes.contains(s.type), 'Typ ${s.type} steht bei einem partiellen Raum nicht im Speicher');
    final actual = room.getState(s.type)?.content;
    if (actual == null) return false;
    for (final e in s.content.entries) {
      if (actual[e.key] != e.value) return false;
    }
  }
  return true;
}

/// `m.room.create` steht in jedem Raum. Bei Synapse trägt schon die Einladung diesen Zustand (gestrippt), und er bleibt
/// beim Wechsel auf `join` im Speicher: Wirksam an den Beitritts-Stellen ist deshalb allein die Bedingung „Sync mit dem
/// Raum verarbeitet“ ([_RoomWatch]); `_hasCreate` verlangt zusätzlich, dass überhaupt Zustand vorliegt (sonst Zeitablauf
/// und danach die unveränderten fail-closed-Prüfungen der Stelle).
bool _hasCreate(Room room) => room.getState(EventTypes.RoomCreate) != null;

/// Wartet nach `createRoom` bzw. `joinRoomById` darauf, dass der Raum in einem vollständig verarbeiteten Sync steht und
/// den Zustand trägt, den die folgenden Zeilen brauchen (#710, E-118). Anders als das bisherige Warten des SDK auf den
/// Raum im Sync (hört nur auf Syncs nach dem Aufruf, kehrt mit dem ersten zurück, der den Raum nennt) gilt:
///
/// * Der Beobachter entsteht **vor** der Anfrage (Konstruktor, synchron). Ein Sync, der vor der Antwort des Servers
///   eintrifft, geht nicht verloren.
/// * Ein Raum zählt erst, wenn ein `onSync` ihn unter `join` gemeldet hat **und** danach `SyncStatus.finished` kam. Der
///   Status wird nur als Meldung gelesen, nie als Zustand: Unechte Syncs (lokales Echo, `requestHistory`) melden kein
///   `finished` und werden mit dem nächsten echten mitgezählt.
/// * Die Bedingung der Stelle wird beim Aufruf und nach jedem weiteren `finished` geprüft, auch nach einem Sync, der den
///   Raum nicht nennt (Kontodaten kommen getrennt vom Raum).
///
/// Rückkehr: An den Beitritts-Stellen immer erst nach `finished`. An den Anlege-Stellen kann die Sofortprüfung wahr
/// werden, bevor der Sync mit `initial_state` sein `finished` gemeldet hat; das Fenster reicht bis nach dem Abgleich der
/// Geräteschlüssel. Das ist unschädlich, weil ein eben angelegter Raum nur das eigene Konto als Mitglied hat.
///
/// Immer mit `try { … } finally { watch.cancel(); }` verwenden.
class _RoomWatch {
  _RoomWatch(this._client) {
    _syncs = _client.onSync.stream.listen((sync) {
      final joined = sync.rooms?.join;
      if (joined != null) _arrived.addAll(joined.keys);
    });
    _status = _client.onSyncStatus.stream.listen((s) {
      if (s.status != SyncStatus.finished) return;
      _processed.addAll(_arrived);
      _arrived.clear();
      _recheck?.call();
    });
  }

  final Client _client;
  StreamSubscription<Object?>? _syncs;
  StreamSubscription<Object?>? _status;
  void Function()? _recheck;

  /// Räume, die ein `onSync` unter `join` nannte, deren Sync aber noch nicht `finished` meldete.
  final Set<String> _arrived = <String>{};

  /// Räume, deren Sync vollständig verarbeitet ist.
  final Set<String> _processed = <String>{};

  /// `true`, sobald der Raum [roomId] verarbeitet ist, beigetreten und [ready] gilt; `false` nach [timeout] (kein Fehler).
  /// Zwischen der Sofortprüfung und dem Setzen von `_recheck` liegt kein `await`: kein Sync geht verloren.
  Future<bool> ready(String roomId, {required bool Function(Room room) ready, required Duration timeout}) async {
    bool isReady() {
      if (!_processed.contains(roomId)) return false;
      final room = _client.getRoomById(roomId);
      return room != null && room.membership == Membership.join && ready(room);
    }

    if (isReady()) return true;
    final done = Completer<bool>();
    _recheck = () {
      if (!done.isCompleted && isReady()) done.complete(true);
    };
    final timer = Timer(timeout, () {
      if (!done.isCompleted) done.complete(false);
    });
    try {
      return await done.future;
    } finally {
      timer.cancel();
      _recheck = null;
    }
  }

  /// Beendet beide Abos (jeder Weg: Rückkehr, Fehler, Zeitablauf). Mehrfacher Aufruf ist unschädlich.
  void cancel() {
    _syncs?.cancel();
    _status?.cancel();
    _syncs = null;
    _status = null;
    _recheck = null;
  }
}

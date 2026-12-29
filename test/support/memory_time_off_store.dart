import 'package:family_nexus/domain/time_off.dart';
import 'package:family_nexus/domain/time_off_store.dart';

/// [TimeOffStore] im Speicher für Tests ohne SQL (#604, E-121).
class MemoryTimeOffStore implements TimeOffStore {
  final Map<(TimeOffKind, String, String), TimeOff> entries = <(TimeOffKind, String, String), TimeOff>{};
  final Map<(TimeOffKind, String, String), int> _published = <(TimeOffKind, String, String), int>{};

  /// Zugriffe jeder Art: Ohne Freigabe darf niemand die Ablage anfassen.
  int calls = 0;

  static (TimeOffKind, String, String) _key(TimeOff t) => (t.kind, t.owner, t.id);

  @override
  Future<TimeOff?> get(TimeOffKind kind, String owner, String id) async {
    calls++;
    return entries[(kind, owner, id)];
  }

  @override
  Future<List<TimeOff>> all() async {
    calls++;
    return entries.values.toList();
  }

  @override
  Future<({int inSpace, int ofKind})> counts(TimeOffKind kind, String owner) async {
    calls++;
    final ofKind = entries.values.where((t) => t.kind == kind);
    return (inSpace: ofKind.where((t) => t.owner == owner).length, ofKind: ofKind.length);
  }

  @override
  Future<void> put(TimeOff entry, {int? publishedVersion}) async {
    calls++;
    entries[_key(entry)] = entry;
    if (publishedVersion != null) {
      _published[_key(entry)] = publishedVersion;
    } else {
      _published.putIfAbsent(_key(entry), () => 0);
    }
  }

  @override
  Future<List<TimeOff>> pending() async {
    calls++;
    return entries.values.where((t) => t.version > (_published[_key(t)] ?? 0)).toList();
  }

  @override
  Future<void> markPublished(TimeOff sent) async {
    calls++;
    final k = _key(sent);
    if (entries[k]?.deleted != sent.deleted) return;
    if ((_published[k] ?? 0) < sent.version) _published[k] = sent.version;
  }

  @override
  Future<void> requeueLastEditedBy(String userId) async {
    calls++;
    for (final t in entries.values) {
      if (t.by == userId) _published[_key(t)] = 0;
    }
  }

  @override
  Future<void> wipe() async {
    calls++;
    entries.clear();
    _published.clear();
  }
}

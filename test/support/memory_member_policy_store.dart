import 'package:family_nexus/domain/member_policy.dart';
import 'package:family_nexus/domain/member_policy_store.dart';

/// Speicher im Arbeitsspeicher für Tests.
class MemoryMemberPolicyStore implements MemberPolicyStore {
  final Map<(String, String), MemberPolicy> rows = <(String, String), MemberPolicy>{};

  @override
  Future<MemberPolicy?> get(String roomId, String target) async => rows[(roomId, target)];

  @override
  Future<List<MemberPolicy>> all(String roomId) async => <MemberPolicy>[
    for (final e in rows.entries)
      if (e.key.$1 == roomId) e.value,
  ];

  @override
  Future<List<MemberPolicy>> forTarget(String target) async => <MemberPolicy>[
    for (final e in rows.entries)
      if (e.key.$2 == target) e.value,
  ];

  @override
  Future<void> put(String roomId, MemberPolicy policy) async => rows[(roomId, policy.userId)] = policy;

  @override
  Future<void> wipe() async => rows.clear();

  @override
  Future<void> wipeExcept(String? roomId) async => rows.removeWhere((k, _) => roomId == null || roomId.isEmpty || k.$1 != roomId);
}

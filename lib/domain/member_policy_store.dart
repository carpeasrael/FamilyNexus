import 'member_policy.dart';

/// Port: lokale, verschlüsselte Ablage der Sperren durch Moderatoren (#119, K5). Schlüssel `(Raum, Ziel)`: Eine Sperre
/// aus Familie A wirkt nie in Familie B. Es liegt immer nur die aktuelle Fassung vor.
abstract class MemberPolicyStore {
  Future<MemberPolicy?> get(String roomId, String target);

  Future<List<MemberPolicy>> all(String roomId);

  /// Alle Zeilen für [target] über alle Räume (Kaltstart ohne bekannte Familie).
  Future<List<MemberPolicy>> forTarget(String target);

  Future<void> put(String roomId, MemberPolicy policy);

  /// Entfernt endgültig alle Zeilen.
  Future<void> wipe();

  /// Entfernt alle Zeilen außer denen des Raums [roomId] (Familienwechsel, `null` ⇒ alles).
  Future<void> wipeExcept(String? roomId);
}

part of 'contact_controller.dart';

/// Sperre der Kontakte außerhalb der Familie durch Moderatoren im Kontakt-Controller (#119, K5, E-114): nur Methoden, kein
/// Zustand. Der Teil nennt nur `_sync` (nie Dienst, Speicher oder Gateway); alles läuft über `ContactSync`.
extension ContactControllerMembers on ContactController {
  /// Verweigert jede Änderung, solange eine Sperre durch Moderatoren gilt (der Bildschirm zeigt dann die Sperransicht).
  void _requireUnlocked() {
    if (_sync.moderatorLocked) throw const ContactException(ContactError.notAllowed);
  }

  /// Hat ein Moderator für [userId] die Kontakte außerhalb der Familie gesperrt? Synchron, aus dem letzten Aufbau der Richtlinie.
  bool memberContactsBlocked(String userId) => _sync.memberContactsBlocked(userId);

  /// Sperrt ([blocked] `true`) oder erlaubt die Kontakte außerhalb der Familie für ein Mitglied (nur Moderatoren, nie für sich
  /// oder einen Moderator). Fehler gehen unverändert an die Oberfläche (`notAllowed`, `stale`, Gateway-Fehler); bei einem
  /// Fehler ändert sich lokal nichts.
  Future<void> setMemberContacts(String userId, {required bool blocked}) async {
    try {
      await _sync.setMemberContacts(userId, blocked: blocked);
    } finally {
      _onChanged();
    }
  }
}

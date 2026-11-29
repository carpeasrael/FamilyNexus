/// Reine Entscheidung, ob ein To-Device-Ereignis den Online-Status eines Familienmitglieds setzen darf (#119, K6, E-114, I4).
/// Aus `_onToDevice` herausgelöst, damit sie über alle Kombinationen testbar ist (Muster `ContactSignalScan.accepts`); das
/// Verhalten ist unverändert: Nur Ende-zu-Ende-verschlüsselt Angekommenes zählt, nur von einem **beigetretenen
/// Familienmitglied** (nie vom eigenen Konto, nie von Kontakten oder Fremden), und nur mit bekannter Familie.
class PresenceIntake {
  const PresenceIntake._();

  static bool accepts({
    required String type,
    required String expectedType,
    required bool encrypted,
    required bool familyKnown,
    required String sender,
    required String? me,
    required bool senderIsJoinedMember,
  }) {
    if (type != expectedType) return false;
    // Ein unverschlüsseltes Ereignis könnte der Server im Namen eines Mitglieds erzeugen.
    if (!encrypted) return false;
    if (!familyKnown) return false;
    if (me != null && sender == me) return false;
    return senderIsJoinedMember;
  }
}

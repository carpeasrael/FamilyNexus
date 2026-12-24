part of 'contact_controller.dart';

/// Wer eine Gruppenanfrage geschickt hat, **für die Anzeige** (#119, K4-4): vier Stufen, nie eine Einstufung. `unknown` heißt
/// „keine Beziehung bekannt“, nicht „Fremder“ (ohne geladene Familie wäre „nicht in deiner Familie“ falsch).
enum InviterKind { family, confirmedContact, pendingContact, unknown }

/// Eine Person, die in eine Gruppe eingeladen werden kann (bestätigter Kontakt oder Familienmitglied).
@immutable
class InviteCandidate {
  const InviteCandidate({required this.id, required this.title, this.isFamily = false});

  final String id;

  /// Spitzname, bereinigter „Name · server“ oder (Familie) Anzeigename; im Bildschirm mit `isolateText` zeigen.
  final String title;
  final bool isFamily;
}

/// Gruppen im Kontakt-Controller (#119, K4-4): nur Methoden, kein Zustand (Felder, `_reload` und die K4-3-Abläufe stehen in
/// `contact_controller.dart`). Die Bildschirme sehen nie das Gateway. Fehler werden nie verschluckt.
extension ContactControllerGroups on ContactController {
  /// Die Gruppen mit Datensatz (Reihenfolge des Gateways), nur bei eingeschaltetem Bereich.
  List<ChatThread> get groups =>
      !_enabled ? const <ChatThread>[] : <ChatThread>[for (final t in gateway.threads) if (t.kind == ThreadKind.group) t];

  /// Noch Platz für eine weitere Gruppe (höchstens [ContactLimits.maxGroups]).
  bool get canCreateGroup => groups.length < ContactLimits.maxGroups;

  Future<List<GroupMember>> groupMembers(String roomId) => gateway.groupMembers(roomId);

  Future<void> inviteToGroup(String roomId, String userId) async {
    try {
      await gateway.inviteToGroup(roomId, userId);
    } finally {
      _onChanged();
    }
  }

  Future<void> removeFromGroup(String roomId, String userId) async {
    try {
      await gateway.removeFromGroup(roomId, userId);
    } finally {
      _onChanged();
    }
  }

  Future<void> setGroupAdmin(String roomId, String userId, {required bool admin}) async {
    try {
      await gateway.setGroupAdmin(roomId, userId, admin: admin);
    } finally {
      _onChanged();
    }
  }

  /// Akzeptiert den Schlüsselwechsel eines Gruppenmitglieds (bestehende Gateway-Methode; bei einem **beigetretenen** Familienmitglied
  /// schreibt sie den Konto-Pin).
  Future<void> acceptMemberChange(String userId) async {
    try {
      await gateway.acceptIdentityChange(userId);
    } finally {
      _onChanged();
    }
  }

  /// Wer eingeladen werden kann: bestätigte Kontakte und beigetretene Familienmitglieder (nie ich), ohne bereits beigetretene oder
  /// eingeladene Mitglieder aus [members] und ohne lokal Blockierte (auch Familie).
  List<InviteCandidate> inviteCandidates(Iterable<GroupMember> members) {
    final taken = <String>{for (final m in members) m.userId};
    final out = <InviteCandidate>[];
    final seen = <String>{};
    bool free(String id) => id != myContactId && !taken.contains(id) && !_sync.isLocallyBlocked(id) && seen.add(id);
    for (final e in _contacts) {
      if (e.state == ContactStateView.confirmed && free(e.id)) out.add(InviteCandidate(id: e.id, title: e.title));
    }
    for (final f in gateway.family?.members ?? const <FamilyMember>[]) {
      if (f.status == MemberStatus.joined && free(f.userId)) out.add(InviteCandidate(id: f.userId, title: f.displayName, isFamily: true));
    }
    return out;
  }

  /// Wer die Gruppenanfrage [roomId] geschickt hat (Anzeige, vier Stufen). Unbekannte Anfrage und Blockierte: `unknown`.
  InviterKind inviterKind(String roomId) {
    final r = _request(roomId);
    if (r == null) return InviterKind.unknown;
    if (r.inviterIsFamily) return InviterKind.family;
    for (final e in _contacts) {
      if (e.id != r.fromUserId) continue;
      return switch (e.state) {
        ContactStateView.confirmed => InviterKind.confirmedContact,
        ContactStateView.waiting || ContactStateView.searching || ContactStateView.notSent => InviterKind.pendingContact,
        ContactStateView.blocked => InviterKind.unknown,
      };
    }
    return InviterKind.unknown;
  }
}

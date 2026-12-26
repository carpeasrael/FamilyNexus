part of 'family_screen.dart';

/// Sperre der Kontakte außerhalb der Familie je Mitglied, Seite der Moderatoren (#119, K5, E-114, §9.4). Alles läuft über
/// den [ContactController]; die Bildschirme kennen weder Gateway-Methode noch Dienst.
class MemberContactsLock {
  const MemberContactsLock._();

  /// Wert des Menüeintrags.
  static const String blockValue = 'contactslock';
  static const String allowValue = 'contactsallow';

  /// Wird der Eintrag angeboten? Nur mit Kontakt-Controller (also hinter der Freigabe), ich bin Moderator und das Ziel ist ein
  /// beigetretenes oder eingeladenes Mitglied mit Rolle `member` (nie ich, nie ein Moderator).
  static bool canOffer(ContactController? c, Family family, FamilyMember m) =>
      c != null &&
      Permissions.isModerator(family) &&
      m.userId != family.myUserId &&
      m.role == Role.member &&
      (m.status == MemberStatus.joined || m.status == MemberStatus.invited);

  static PopupMenuItem<String> menuItem(AppLocalizations l, {required bool blocked}) => PopupMenuItem<String>(
    value: blocked ? allowValue : blockValue,
    child: Text(blocked ? l.familyContactsAllow : l.familyContactsBlock),
  );

  /// Bestätigung mit Folgen, dann senden. Fehler (auch `stale`) erscheinen als Text, nie als Erfolg.
  static Future<void> run(BuildContext context, ContactController c, FamilyMember m, {required bool block}) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = isolateText(m.displayName);
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
            scrollable: true,
            title: Text(block ? l.familyContactsBlockTitle(name) : l.familyContactsAllowTitle(name)),
            content: Text(block ? l.familyContactsBlockBody(name) : l.familyContactsAllowBody(name)),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(d, false), child: Text(l.cancel)),
              FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(block ? l.familyContactsBlock : l.familyContactsAllow)),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    try {
      await c.setMemberContacts(m.userId, blocked: block);
      messenger.showSnackBar(SnackBar(content: Text(l.familyDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(l, e))));
    }
  }
}

/// Kennzeichen „Kontakte gesperrt“ in der Mitgliederkarte: Symbol **und** Text, `Semantics` mit demselben Text.
class MemberContactsLockBadge extends StatelessWidget {
  const MemberContactsLockBadge({super.key, required this.controller, required this.userId});

  final ContactController? controller;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (!c.memberContactsBlocked(userId)) return const SizedBox.shrink();
        final l = AppLocalizations.of(context);
        final t = AuroraTokens.of(context);
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Semantics(
            container: true,
            label: l.familyContactsBlockedBadge,
            child: ExcludeSemantics(
              child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                Icon(Icons.lock_outline, size: 14, color: t.textSecondary),
                const SizedBox(width: 4),
                Flexible(child: Text(l.familyContactsBlockedBadge, style: Theme.of(context).textTheme.labelSmall)),
              ]),
            ),
          ),
        );
      },
    );
  }
}

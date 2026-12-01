part of 'contacts_screen.dart';

/// Kennzeichen des Einladenden einer Gruppenanfrage (#119, K4-4): Symbol **und** Text, vier Stufen. Das Kennzeichen kommt nur aus
/// [InviterKind], nie aus einem Namen: Fremdtexte stehen isoliert in eigenen Zeilen und können es nicht nachbauen.
class _InviterBadge extends StatelessWidget {
  const _InviterBadge({required this.kind});

  final InviterKind kind;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (icon, text) = switch (kind) {
      InviterKind.family => (Icons.family_restroom, l.contactsGroupInviterFamily),
      InviterKind.confirmedContact => (Icons.person_outline, l.contactsGroupInviterKnown),
      InviterKind.pendingContact => (Icons.hourglass_empty, l.contactsGroupInviterPending),
      InviterKind.unknown => (Icons.help_outline, l.contactsGroupInviterUnknown),
    };
    return Row(children: <Widget>[
      Icon(icon, size: 18),
      const SizedBox(width: 6),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
    ]);
  }
}

/// Die Karte einer Gruppenanfrage: Gruppe, Einladender mit Server, Kennung, Kennzeichen; Annehmen, Ablehnen, Blockieren.
class _GroupRequestTile extends StatelessWidget {
  const _GroupRequestTile({required this.controller, required this.request, required this.onAccept, required this.onDecline, required this.onBlock});

  final ContactController controller;
  final ContactRequest request;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = request;
    final kind = controller.inviterKind(r.roomId);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      MergeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Text(l.contactsGroupRequestTitle(isolateText(r.groupName ?? '')), style: Theme.of(context).textTheme.titleMedium),
          Text(l.contactsGroupRequestFrom(isolateText(r.fromName))),
          Text(isolateText(r.fromUserId), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          _InviterBadge(kind: kind),
          if (kind == InviterKind.family) Text(l.contactsGroupInviterFamilyHint, style: Theme.of(context).textTheme.bodySmall),
          if (controller.requestCollides(r.roomId)) NotYourFamilyWarning(userId: r.fromUserId),
        ]),
      ),
      Wrap(spacing: 8, children: <Widget>[
        TextButton(onPressed: onDecline, child: Text(l.contactsDecline)),
        TextButton(onPressed: onBlock, child: Text(l.contactsBlock)),
        FilledButton(onPressed: onAccept, child: Text(l.contactsAccept)),
      ]),
    ]);
  }
}

/// Abschnitt „Gruppen“ der Kontakte: Liste mit Name, Zahl (nur wenn bekannt), Sperrtext in Worten, Ungelesenes; Tipp öffnet das
/// Gespräch, „Gruppeninfo“ die Verwaltung; „Neue Gruppe“ ist ab 50 Gruppen gesperrt (mit Text).
class _GroupsSection extends StatelessWidget {
  const _GroupsSection({required this.controller, required this.onOpen, required this.onInfo, required this.onNew});

  final ContactController controller;
  final void Function(String roomId) onOpen;
  final void Function(String roomId) onInfo;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = controller;
    final groups = c.groups;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Semantics(header: true, child: Text(l.contactsGroupsTitle, style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(height: 8),
          if (groups.isEmpty) Text(l.contactsGroupsEmpty),
          for (final t in groups)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                InkWell(
                  key: ValueKey<String>('group-${t.id}'),
                  onTap: () => onOpen(t.id),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: MergeSemantics(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                        Row(children: <Widget>[
                          const Icon(Icons.groups_2_outlined, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(isolateText(t.title), style: Theme.of(context).textTheme.titleMedium)),
                        ]),
                        if (t.memberCount > 0) Text(l.chatGroupMembers(t.memberCount), style: Theme.of(context).textTheme.bodySmall),
                        if (groupLockText(l, t.sendLock) case final lock?) Text(lock, style: Theme.of(context).textTheme.bodySmall),
                        if (t.unread > 0) Text(l.contactsGroupUnread(t.unread), style: Theme.of(context).textTheme.bodySmall),
                      ]),
                    ),
                  ),
                ),
                Wrap(spacing: 8, children: <Widget>[
                  TextButton(onPressed: () => onInfo(t.id), child: Text(l.chatGroupInfo)),
                ]),
              ]),
            ),
          if (!c.canCreateGroup) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.contactsGroupLimitReached)),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: c.canCreateGroup ? onNew : null,
              icon: const Icon(Icons.group_add_outlined),
              label: Text(l.contactsGroupNew),
            ),
          ),
        ]),
      ),
    );
  }
}

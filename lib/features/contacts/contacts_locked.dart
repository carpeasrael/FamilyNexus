part of 'contacts_screen.dart';

/// Sperransicht (#119, K5, §9.4): Ein Moderator der Familie hat die Kontakte außerhalb der Familie für dieses Konto gesperrt. Statt
/// Einführung und Liste steht hier der Grund als Text, ohne Einschalten-Taste und ohne den Namen des Moderators. Symbol **und**
/// Text, `Semantics` mit demselben Text, Mindesthöhe 48.
class ContactsLockedView extends StatelessWidget {
  const ContactsLockedView({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(padding: const EdgeInsets.all(16), children: <Widget>[
      Semantics(
        container: true,
        label: '${l.contactsLockedTitle}. ${l.contactsLockedBody}',
        child: ExcludeSemantics(
          child: GlassCard(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Row(children: <Widget>[
                  const Icon(Icons.lock_outline),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.contactsLockedTitle, style: theme.textTheme.titleLarge)),
                ]),
                const SizedBox(height: 12),
                Text(l.contactsLockedBody),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

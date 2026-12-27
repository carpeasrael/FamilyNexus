import 'package:material_ui/material_ui.dart';

import '../../data/platform/secret_clipboard.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/widgets/glass.dart';
import '../security/security_panel.dart' show clearClipboardLater;

/// Kopiert die Datenübersicht [text]. Alle Inhalte im Klartext: wie der Notfall-Schlüssel vertraulich kopieren und nach
/// einer Minute leeren (SA-11).
Future<void> copyReport(BuildContext context, String text) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  await copySensitive(text);
  clearClipboardLater(text);
  messenger.showSnackBar(SnackBar(content: Text(l.reportCopied)));
}

/// Hinweis über einer Datenübersicht.
class ReportNote extends StatelessWidget {
  const ReportNote({super.key, required this.text, this.title, this.icon = Icons.info_outline});
  final String text;
  final String? title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => GlassCard(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              if (title != null) Text(title!, style: Theme.of(context).textTheme.titleMedium),
              Text(text),
            ]),
          ),
        ]),
      );
}

/// „Wird verschlüsselt …“ bzw. „Wird entschlüsselt …“. Bewusst ohne Animation: Im Browser steht die Oberfläche, solange
/// gerechnet wird (E-120).
class ReportProgress extends StatelessWidget {
  const ReportProgress({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Semantics(liveRegion: true, child: ReportNote(text: text, icon: Icons.lock_outline)),
      );
}

/// Der Text einer Datenübersicht.
class ReportText extends StatelessWidget {
  const ReportText({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => GlassCard(
        child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      );
}

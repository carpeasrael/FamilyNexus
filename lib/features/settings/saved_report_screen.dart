import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../data/platform/file_access.dart';
import '../../domain/encrypted_export.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/layout/adaptive.dart';
import '../common/error_text.dart';
import 'export_password_dialog.dart';
import 'report_view.dart';

/// Öffnet eine gespeicherte, verschlüsselte Datenübersicht (#563, E-120). Der Inhalt bleibt im Arbeitsspeicher.
class SavedReportScreen extends StatefulWidget {
  const SavedReportScreen({super.key});

  @override
  State<SavedReportScreen> createState() => _SavedReportScreenState();
}

class _SavedReportScreenState extends State<SavedReportScreen> {
  ({ExportKind kind, String text})? _opened;
  String? _error;

  /// Vom Tipp auf „Datei wählen“ bis zum Ergebnis; sperrt ein zweites Auslösen.
  bool _busy = false;
  bool _decrypting = false;

  Future<void> _choose() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final file = await AppScope.read(context).files.pickFile(maxBytes: ExportFormat.maxFileBytes);
      if (file == null || !mounted) return;
      setState(() {
        _opened = null;
        _error = null;
      });
      // Fremde und beschädigte Dateien fallen vor der Passwortabfrage auf.
      ExportFormat.parse(file.bytes);
      await _decrypt(file, l);
    } on FileTooLargeException {
      _fail(l.exportErrTooLarge);
    } catch (e) {
      _fail(errorText(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fail(String text) {
    if (!mounted) return;
    setState(() {
      _opened = null;
      _error = text;
    });
  }

  /// Fragt das Passwort, bis die Datei aufgeht oder die Person abbricht.
  Future<void> _decrypt(PickedFile file, AppLocalizations l) async {
    final cipher = AppScope.read(context).exportCipher;
    final route = ModalRoute.of(context);
    String? wrong;
    while (true) {
      if (!mounted || hasLeft(route)) return;
      final password = await askExportPassword(context, error: wrong);
      if (password == null || !mounted) return;
      setState(() => _decrypting = true);
      try {
        final opened = await afterHintIsVisible(() => cipher.open(file.bytes, password: password));
        if (mounted) setState(() => _opened = (kind: opened.kind, text: opened.text));
        return;
      } on ExportException catch (e) {
        if (e.error != ExportError.wrongPasswordOrDamaged) rethrow;
        wrong = errorText(l, e);
      } finally {
        if (mounted) setState(() => _decrypting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final opened = _opened;
    final error = _error;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.exportOpenTitle),
        actions: <Widget>[
          if (opened != null)
            IconButton(
              icon: const Icon(Icons.copy_outlined),
              tooltip: l.reportCopy,
              onPressed: () => copyReport(context, opened.text),
            ),
        ],
      ),
      body: SafeArea(
        child: ContentWidth(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
            if (_decrypting) ReportProgress(text: l.exportDecrypting),
            Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: <Widget>[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _choose,
                    icon: const Icon(Icons.folder_open_outlined),
                    label: Text(l.exportOpenChoose),
                  ),
                ),
                if (error != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                ],
                if (opened != null) ...<Widget>[
                  const SizedBox(height: 12),
                  ReportNote(
                    title: opened.kind == ExportKind.localReport ? l.reportLocalTitle : l.reportOnlineTitle,
                    text: l.exportOpenedNote,
                  ),
                  const SizedBox(height: 12),
                  ReportText(text: opened.text),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

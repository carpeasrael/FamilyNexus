import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/app_version.dart';
import '../../core/app_log.dart';
import '../../domain/data_inventory.dart';
import '../../domain/encrypted_export.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/layout/adaptive.dart';
import '../common/error_text.dart';
import 'data_report.dart';
import 'export_password_dialog.dart';
import 'report_view.dart';

enum DataReportKind { local, online }

/// Zeigt das Protokoll der lokal bzw. online gespeicherten Daten; kopieren oder verschlüsselt speichern.
class DataReportScreen extends StatefulWidget {
  const DataReportScreen({super.key, required this.kind});
  final DataReportKind kind;

  @override
  State<DataReportScreen> createState() => _DataReportScreenState();
}

class _DataReportScreenState extends State<DataReportScreen> {
  Future<String>? _report;

  /// Vom Tipp auf „Als Datei speichern“ bis zum Ergebnis; sperrt ein zweites Auslösen.
  bool _saving = false;
  bool _encrypting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report ??= _build(AppLocalizations.of(context), AppScope.read(context));
  }

  Future<String> _build(AppLocalizations l, AppServices services) async {
    final now = DateTime.now();
    final gateway = services.gateway;
    switch (widget.kind) {
      case DataReportKind.online:
        return DataReport.online(l: l, inventory: await gateway.dataInventory(), now: now, version: appVersionWithBuild);
      case DataReportKind.local:
        final local = services.dataInventory;
        if (local == null) throw StateError('Keine lokale Datenbank');
        OnlineInventory? matrix;
        try {
          matrix = await gateway.dataInventory(refresh: false);
        } catch (e) {
          // Abgemeldet: der Abschnitt meldet „nicht verfügbar“.
          AppLog.d('report', 'Online-Inventar nicht verfügbar (${e.runtimeType})');
        }
        return DataReport.local(l: l, inventory: await local.read(), matrix: matrix, now: now, version: appVersionWithBuild);
    }
  }

  String _title(AppLocalizations l) => widget.kind == DataReportKind.local ? l.reportLocalTitle : l.reportOnlineTitle;

  /// Speichert die Übersicht nur verschlüsselt (#563, E-120). Wer den Bildschirm vorher verlässt, bricht damit ab.
  Future<void> _save(String text) async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final services = AppScope.read(context);
    // Vor der Passwortabfrage: Was sich nicht speichern lässt, soll kein Passwort kosten.
    if (utf8.encode(text).length > ExportFormat.maxPlainBytes) {
      messenger.showSnackBar(SnackBar(content: Text(l.exportTooLargeSave)));
      return;
    }
    final kind = switch (widget.kind) {
      DataReportKind.local => ExportKind.localReport,
      DataReportKind.online => ExportKind.onlineReport,
    };
    final route = ModalRoute.of(context);
    _saving = true;
    try {
      final password = await askNewExportPassword(context);
      if (password == null || !mounted) return;
      setState(() => _encrypting = true);
      final file = await afterHintIsVisible(() => services.exportCipher.seal(text, password: password, kind: kind));
      if (!mounted || hasLeft(route)) return;
      setState(() => _encrypting = false);
      final date = DataReport.formatTime(DateTime.now()).split(' ').first;
      final saved = await services.files.saveFile(
        name: 'familynexus-${widget.kind.name}-$date.${ExportFormat.extension}',
        bytes: file,
        mimeType: ExportFormat.mimeType,
      );
      if (saved) messenger.showSnackBar(SnackBar(content: Text(l.reportSaved)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(l, e))));
    } finally {
      _saving = false;
      if (mounted && _encrypting) setState(() => _encrypting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<String>(
      future: _report,
      builder: (context, snap) {
        final text = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(_title(l)),
            actions: <Widget>[
              if (text != null) ...<Widget>[
                IconButton(icon: const Icon(Icons.copy_outlined), tooltip: l.reportCopy, onPressed: () => copyReport(context, text)),
                IconButton(
                  icon: const Icon(Icons.save_alt_outlined),
                  tooltip: l.reportSave,
                  onPressed: _encrypting ? null : () => _save(text),
                ),
              ],
            ],
          ),
          body: SafeArea(
            child: ContentWidth(child: switch (snap.connectionState) {
              ConnectionState.done when snap.hasError => Center(
                  child: Padding(padding: const EdgeInsets.all(16), child: Text(errorText(l, snap.error!))),
                ),
              ConnectionState.done => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
                  if (_encrypting) ReportProgress(text: l.exportEncrypting),
                  Expanded(
                    child: ListView(padding: const EdgeInsets.all(16), children: <Widget>[
                      ReportNote(text: l.reportWarning),
                      const SizedBox(height: 12),
                      ReportText(text: text ?? ''),
                    ]),
                  ),
                ]),
              _ => Center(child: Semantics(label: l.loading, child: const CircularProgressIndicator())),
            }),
          ),
        );
      },
    );
  }
}

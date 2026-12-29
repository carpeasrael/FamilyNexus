import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/calendar_event.dart';
import '../../domain/task_models.dart' show hasBadTitleText, isBlankTitleText;
import '../../domain/time_off.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/widgets/length_limit.dart';
import '../common/error_text.dart';
import 'formatting.dart';

/// Fehler der Eingabeprüfung im Dialog (#604, E-121); gleiche Regeln wie `TimeOff.validate`.
enum TimeOffFormError { nameEmpty, nameInvalid, order, tooLong }

/// Eingabeprüfung des Dialogs als reine Funktion (testbar).
TimeOffFormError? checkTimeOffForm({required TimeOffKind kind, required String name, required DateTime from, required DateTime to}) {
  if (kind == TimeOffKind.holiday && isBlankTitleText(name)) return TimeOffFormError.nameEmpty;
  if (hasBadTitleText(name)) return TimeOffFormError.nameInvalid;
  if (to.isBefore(from)) return TimeOffFormError.order;
  if (to.difference(from).inDays + 1 > TimeOff.maxDays) return TimeOffFormError.tooLong;
  return null;
}

typedef TimeOffSave = Future<void> Function(String name, DateTime from, DateTime to);

/// Ferien ([TimeOffKind.holiday]) oder eigenen Urlaub anlegen bzw. ändern. Der Dialog speichert selbst über [save] und bleibt
/// bei einem Fehler (Grenze erreicht, Recht entzogen) mit der Eingabe offen; `true` nach dem Speichern. [showVisibleHint]:
/// Hinweis beim ersten Urlaub, dass ihn alle Familienmitglieder sehen.
Future<bool> showTimeOffDialog(
  BuildContext context, {
  required TimeOffKind kind,
  required DateTime today,
  required TimeOffSave save,
  TimeOff? existing,
  bool showVisibleHint = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _TimeOffDialog(kind: kind, today: today, save: save, existing: existing, showVisibleHint: showVisibleHint),
    ) ??
    false;

class _TimeOffDialog extends StatefulWidget {
  const _TimeOffDialog({required this.kind, required this.today, required this.save, required this.existing, required this.showVisibleHint});

  final TimeOffKind kind;
  final DateTime today;
  final TimeOffSave save;
  final TimeOff? existing;
  final bool showVisibleHint;

  @override
  State<_TimeOffDialog> createState() => _TimeOffDialogState();
}

class _TimeOffDialogState extends State<_TimeOffDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late DateTime _from = widget.existing?.from ?? widget.today;
  late DateTime _to = widget.existing?.to ?? widget.today;

  /// Solange „bis“ nicht selbst gewählt ist, folgt es „von“.
  late bool _toChosen = widget.existing != null;
  String? _error;
  bool _saving = false;

  bool get _holiday => widget.kind == TimeOffKind.holiday;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static DateTime _local(DateTime day) => DateTime(day.year, day.month, day.day);

  Future<void> _pick({required bool start}) async {
    final current = start ? _from : _to;
    final picked = await showDatePicker(
      context: context,
      initialDate: _local(current),
      // Der ganze gültige Bereich: Liegt ein empfangener Eintrag außerhalb, öffnet sich der Kalender nicht.
      firstDate: _local(CalendarEvent.minDate),
      lastDate: _local(CalendarEvent.maxDate),
    );
    if (picked == null || !mounted) return;
    final day = DateTime.utc(picked.year, picked.month, picked.day);
    setState(() {
      _error = null;
      if (start) {
        _from = day;
        if (!_toChosen) _to = day;
      } else {
        _to = day;
        _toChosen = true;
      }
    });
  }

  Future<void> _confirm() async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    final name = _name.text.trim();
    final error = checkTimeOffForm(kind: widget.kind, name: name, from: _from, to: _to);
    if (error != null) {
      setState(() => _error = _errorText(l, error));
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.save(name, _from, _to);
      // Nach „Abbrechen“ während des Speicherns blendet der Dialog noch aus; ein zweites `pop` träfe die Seite darunter.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorText(l, e);
        _saving = false;
      });
    }
  }

  String _errorText(AppLocalizations l, TimeOffFormError e) => switch (e) {
        TimeOffFormError.nameEmpty => l.timeOffNameEmpty,
        TimeOffFormError.nameInvalid => l.timeOffNameInvalid,
        TimeOffFormError.order => l.timeOffOrder,
        TimeOffFormError.tooLong => l.timeOffTooLong(TimeOff.maxDays),
      };

  Widget _dateTile(String label, DateTime day, {required bool start}) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.calendar_today_outlined),
        title: Text(label),
        subtitle: Text(formatDateNumeric(day, Localizations.localeOf(context).toLanguageTag())),
        onTap: _saving ? null : () => _pick(start: start),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = _error;
    final title = widget.existing == null
        ? (_holiday ? l.timeOffHolidayAdd : l.timeOffLeaveAdd)
        : (_holiday ? l.timeOffHolidayEdit : l.timeOffLeaveEdit);
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        if (widget.showVisibleHint)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(l.timeOffLeaveVisible, style: Theme.of(context).textTheme.bodyMedium),
          ),
        TextField(
          controller: _name,
          maxLength: TimeOff.maxName,
          inputFormatters: <TextInputFormatter>[MeasuredLengthFormatter(TimeOff.maxName, LengthMeasure.codePoints)],
          buildCounter: measuredCounter(_name, TimeOff.maxName, LengthMeasure.codePoints),
          textCapitalization: TextCapitalization.sentences,
          enableIMEPersonalizedLearning: false,
          decoration: InputDecoration(labelText: _holiday ? l.timeOffHolidayName : l.timeOffLeaveName),
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() => _error = null),
        ),
        // Eigene Material-Ebene: Der Dialog scrollt, die Kacheln brauchen eine Fläche für die Tinte.
        Material(
          type: MaterialType.transparency,
          child: Column(children: <Widget>[
            _dateTile(l.timeOffFrom, _from, start: true),
            _dateTile(l.timeOffTo, _to, start: false),
          ]),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ),
      ]),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _saving ? null : _confirm, child: Text(l.save)),
      ],
    );
  }
}

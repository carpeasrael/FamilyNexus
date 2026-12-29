import 'package:material_ui/material_ui.dart';

import '../../domain/family.dart';
import '../../domain/time_off.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/layout/adaptive.dart';
import '../../ui/widgets/expansion_siblings.dart';
import '../../ui/widgets/glass.dart';
import '../common/error_text.dart';
import 'calendar_controller.dart';
import 'formatting.dart';
import 'time_off_dialog.dart';

/// Kachel „Ferien und Urlaub“ in den Einstellungen, der einzige Einstieg (#604, E-121).
class TimeOffSettingsTile extends StatelessWidget {
  const TimeOffSettingsTile({super.key, required this.controller});

  final CalendarController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.beach_access),
      title: Text(l.eventTypeTimeOff),
      subtitle: Text(l.timeOffSettingsSubtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TimeOffScreen(controller: controller))),
    );
  }
}

/// Ferien und Urlaub pflegen (#604, E-121): Ferien ändern nur Moderatoren, Urlaub jedes Mitglied für sich. Fremden Urlaub kann
/// ein Moderator nur entfernen. Fehlende Rechte blenden Aktionen aus, statt sie zu deaktivieren (wie E-99).
class TimeOffScreen extends StatelessWidget {
  const TimeOffScreen({super.key, required this.controller});

  final CalendarController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.eventTypeTimeOff)),
      body: SafeArea(
        child: ContentWidth(
          child: ListenableBuilder(
            // Das Gateway meldet Rollen- und Mitgliederwechsel, der Controller geänderte Einträge.
            listenable: Listenable.merge(<Listenable>[controller, controller.gateway]),
            builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: <Widget>[
              ..._holidays(context, l),
              const SizedBox(height: 24),
              ..._leaves(context, l),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _holidays(BuildContext context, AppLocalizations l) {
    final moderator = controller.managesTimeOff;
    final all = <TimeOff>[for (final t in controller.timeOffEntries()) if (t.kind == TimeOffKind.holiday) t];
    Widget tile(TimeOff t) => _EntryTile(
          title: t.name,
          entry: t,
          actions: <Widget>[
            if (moderator) ...<Widget>[
              IconButton(tooltip: l.timeOffHolidayEdit, icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, TimeOffKind.holiday, existing: t)),
              IconButton(tooltip: l.timeOffHolidayDelete, icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, t)),
            ],
          ],
        );
    return <Widget>[
      _Header(l.timeOffHolidays),
      Text(moderator ? l.timeOffHolidaysHint : l.timeOffHolidaysModeratorsOnly),
      if (moderator)
        _AddButton(label: l.timeOffHolidayAdd, onPressed: () => _edit(context, TimeOffKind.holiday)),
      const SizedBox(height: 8),
      if (all.isEmpty) Text(l.timeOffHolidaysEmpty),
      ..._currentAndPast(l, all, tile, id: 'holidays'),
    ];
  }

  List<Widget> _leaves(BuildContext context, AppLocalizations l) {
    final joined = <String>{for (final m in controller.gateway.family?.joined ?? const <FamilyMember>[]) m.userId};
    final leaves = <TimeOff>[for (final t in controller.timeOffEntries()) if (t.kind == TimeOffKind.leave) t];
    final own = <TimeOff>[for (final t in leaves) if (t.owner == controller.me) t];
    final others = <TimeOff>[for (final t in leaves) if (t.owner != controller.me && joined.contains(t.owner)) t];
    final former = <TimeOff>[for (final t in leaves) if (t.owner != controller.me && !joined.contains(t.owner)) t];
    final hidden = controller.ownRemovedLeaves();
    final moderator = controller.managesTimeOff;
    Widget ownTile(TimeOff t) => _EntryTile(
          title: _leaveLabel(l, t),
          entry: t,
          actions: <Widget>[
            IconButton(tooltip: l.timeOffLeaveEdit, icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, TimeOffKind.leave, existing: t)),
            IconButton(tooltip: l.timeOffLeaveDelete, icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, t)),
          ],
        );
    Widget otherTile(TimeOff t) => _EntryTile(
          title: t.name.isEmpty ? _person(t) : '${_person(t)} · ${t.name}',
          entry: t,
          actions: <Widget>[if (moderator) TextButton(onPressed: () => _remove(context, t), child: Text(l.timeOffRemove))],
        );
    return <Widget>[
      _Header(l.timeOffLeave),
      Text(l.timeOffLeaveVisible),
      _AddButton(
        label: l.timeOffLeaveAdd,
        onPressed: () => _edit(context, TimeOffKind.leave, firstLeave: own.isEmpty && hidden.isEmpty),
      ),
      const SizedBox(height: 8),
      if (own.isEmpty) Text(l.timeOffLeaveEmpty),
      ..._currentAndPast(l, own, ownTile, id: 'own'),
      if (hidden.isNotEmpty)
        _Collapsed(id: 'hidden', title: l.timeOffHidden, subtitle: l.timeOffHiddenCount(hidden.length), children: <Widget>[
          Semantics(container: true, child: Text(l.timeOffHiddenHint)),
          for (final t in hidden)
            _EntryTile(
              title: _leaveLabel(l, t),
              entry: t,
              actions: <Widget>[
                IconButton(tooltip: l.timeOffLeaveDelete, icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, t)),
              ],
            ),
        ]),
      if (others.isNotEmpty) ...<Widget>[
        const SizedBox(height: 16),
        _Header(l.timeOffOthers, small: true),
        ..._currentAndPast(l, others, otherTile, id: 'others'),
      ],
      if (moderator && former.isNotEmpty)
        _Collapsed(id: 'former', title: l.timeOffFormer(former.length), children: <Widget>[for (final t in former) otherTile(t)]),
    ];
  }

  /// Laufende und künftige Einträge, danach die vergangenen eingeklappt.
  List<Widget> _currentAndPast(AppLocalizations l, List<TimeOff> entries, Widget Function(TimeOff) tile, {required String id}) {
    final today = controller.today;
    final past = <TimeOff>[for (final t in entries) if (!t.activeOn(today)) t];
    return <Widget>[
      for (final t in entries)
        if (t.activeOn(today)) tile(t),
      if (past.isNotEmpty) _Collapsed(id: 'past-$id', title: l.timeOffPast(past.length), children: <Widget>[for (final t in past) tile(t)]),
    ];
  }

  String _person(TimeOff t) => controller.displayNameOf(t.owner) ?? t.owner;

  static String _leaveLabel(AppLocalizations l, TimeOff t) => t.name.isEmpty ? l.timeOffLeave : t.name;

  static String _range(BuildContext context, TimeOff t) => formatDateRange(t.from, t.to, Localizations.localeOf(context).toLanguageTag());

  Future<void> _edit(BuildContext context, TimeOffKind kind, {TimeOff? existing, bool firstLeave = false}) async {
    final l = AppLocalizations.of(context);
    final m = ScaffoldMessenger.of(context);
    final saved = await showTimeOffDialog(
      context,
      kind: kind,
      today: controller.today,
      existing: existing,
      showVisibleHint: firstLeave,
      save: (name, from, to) => switch ((kind, existing)) {
        (TimeOffKind.holiday, null) => controller.createHoliday(name: name, from: from, to: to),
        (TimeOffKind.holiday, final e?) => controller.updateHoliday(e.id, name: name, from: from, to: to),
        (_, null) => controller.createLeave(name: name, from: from, to: to),
        (_, final e?) => controller.updateLeave(e.id, name: name, from: from, to: to),
      },
    );
    if (saved) m.showSnackBar(SnackBar(content: Text(l.timeOffSaved)));
  }

  /// Ferien (Moderator) oder eigenen Urlaub löschen.
  Future<void> _delete(BuildContext context, TimeOff t) async {
    final l = AppLocalizations.of(context);
    final holiday = t.kind == TimeOffKind.holiday;
    final ok = await _confirm(
      context,
      title: holiday ? l.timeOffHolidayDelete : l.timeOffLeaveDelete,
      body: l.timeOffDeleteBody(holiday ? t.name : _leaveLabel(l, t), _range(context, t)),
      action: l.delete,
    );
    if (!ok || !context.mounted) return;
    await _run(context, l.timeOffDeleted, () => holiday ? controller.deleteHoliday(t.id) : controller.deleteLeave(t.id));
  }

  /// Fremden Urlaub ausblenden (Moderator).
  Future<void> _remove(BuildContext context, TimeOff t) async {
    final l = AppLocalizations.of(context);
    final ok = await _confirm(
      context,
      title: l.timeOffLeaveRemove,
      body: l.timeOffRemoveBody(_person(t), _range(context, t)),
      action: l.timeOffRemove,
    );
    if (!ok || !context.mounted) return;
    await _run(context, l.timeOffRemoved, () => controller.removeLeave(t.owner, t.id));
  }

  Future<void> _run(BuildContext context, String done, Future<Object?> Function() change) async {
    final l = AppLocalizations.of(context);
    final m = ScaffoldMessenger.of(context);
    try {
      await change();
      m.showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      m.showSnackBar(SnackBar(content: Text(errorText(l, e))));
    }
  }

  Future<bool> _confirm(BuildContext context, {required String title, required String body, required String action}) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(body),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(AppLocalizations.of(c).cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
          ],
        ),
      ) ??
      false;
}

class _Header extends StatelessWidget {
  const _Header(this.title, {this.small = false});

  final String title;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(header: true, child: Text(title, style: small ? styles.titleMedium : styles.titleLarge)),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(onPressed: onPressed, icon: const Icon(Icons.add), label: Text(label)),
        ),
      );
}

/// Ein Eintrag mit Zeitraum. Die Aktionen brechen bei großer Schrift unter den Text um. Eigener Vorleseknoten: Sonst
/// verschmelzen in einem aufgeklappten Abschnitt die Texte aller Einträge, und die Aktionen gehören zu keinem.
class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.title, required this.entry, required this.actions});

  final String title;
  final TimeOff entry;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: <Widget>[
                  Text(title, style: styles.titleMedium),
                  Text(TimeOffScreen._range(context, entry), style: styles.bodyMedium),
                ]),
                if (actions.isNotEmpty) Wrap(children: actions),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Eingeklappter Teilabschnitt; [id] hält den Zustand beim Scrollen fest.
class _Collapsed extends StatelessWidget {
  _Collapsed({required String id, required this.title, required this.children, this.subtitle}) : super(key: PageStorageKey<String>('time-off-$id'));

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ExpansionSiblings(
        child: Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(title),
            subtitle: subtitle == null ? null : Text(subtitle!),
            children: children,
          ),
        ),
      );
}

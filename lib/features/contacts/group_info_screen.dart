import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../core/app_log.dart';
import '../../domain/chat.dart' show ChatThread, GroupMember, GroupMembership, GroupSendLock;
import '../../domain/contacts.dart' show ContactLimits, ContactReachability;
import '../../domain/family.dart' show IdentityStatus;
import '../../domain/group_rights.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/widgets/glass.dart';
import '../common/error_text.dart';
import 'contact_controller.dart';
import 'contact_text.dart';

/// Gruppeninfo und Verwaltung (#119, K4-4, §8.5): Mitglieder mit allen Merkmalen als Text, Einladen, Entfernen, Admin ernennen
/// oder entziehen, „Änderung akzeptieren“, Verlassen. Die Rechte kommen aus [GroupMember.power] (Standard-Schwellen 50; das
/// Gateway prüft mit den echten Raumschwellen). Ist die Liste **unvollständig** (Größe unbekannt oder über 50, oder der Eintrag
/// „Ich“ fehlt), gibt es nur die Liste, den Hinweis und Verlassen.
class GroupInfoScreen extends StatefulWidget {
  const GroupInfoScreen({super.key, required this.controller, required this.roomId});

  final ContactController controller;
  final String roomId;

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  List<GroupMember>? _members;
  Object? _error;
  bool _loading = true;
  bool _leaving = false;
  final Set<String> _busyRows = <String>{};
  bool _actionBusy = false;
  int _loadSeq = 0;

  /// Merkmale der Gruppe beim letzten Laden: ändern sie sich (Zahl, Ausgelassene, Schlüsselwechsel, Sperre), lädt die Liste neu.
  List<Object?> _sig = const <Object?>[];

  ContactController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    _sig = _signature(_thread);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final m = await c.groupMembers(widget.roomId);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _members = m;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  ChatThread? get _thread {
    for (final t in c.groups) {
      if (t.id == widget.roomId) return t;
    }
    return null;
  }

  List<Object?> _signature(ChatThread? t) => <Object?>[t?.memberCount, t?.unreachableCount, t?.identityChangedCount, t?.sendLock];

  GroupMember? get _me {
    for (final m in _members ?? const <GroupMember>[]) {
      if (m.isMe) return m;
    }
    return null;
  }

  /// Unvollständig: Zahl unbekannt (0) oder über 50, oder der Eintrag „Ich“ fehlt (nur lokal bekannte Mitglieder).
  bool _incomplete(ChatThread t) => t.memberCount == 0 || t.memberCount > ContactLimits.maxGroupMembers || _me == null;

  void _toast(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Eine Verwaltungsaktion mit Fehleranzeige; `groupBusy` ist ein Fehler (es wurde nichts ausgeführt), kein Erfolgshinweis.
  Future<void> _act(String? row, Future<void> Function() op, {String? success}) async {
    if (_actionBusy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _actionBusy = true;
      if (row != null) _busyRows.add(row);
    });
    try {
      await op();
      if (success != null && mounted) _toast(success);
    } catch (e) {
      if (mounted) _toast(errorText(l, e));
    } finally {
      if (mounted) {
        setState(() {
          _actionBusy = false;
          if (row != null) _busyRows.remove(row);
        });
      }
    }
    if (mounted) await _load();
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(action)),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _remove(GroupMember m) async {
    final l = AppLocalizations.of(context);
    if (!await _confirm(l.contactsGroupRemoveTitle, l.contactsGroupRemoveBody(isolateText(m.displayName)), l.contactsGroupRemove)) return;
    await _act(m.userId, () => c.removeFromGroup(widget.roomId, m.userId), success: l.contactsGroupRemoved);
  }

  Future<void> _setAdmin(GroupMember m, {required bool admin}) async {
    final l = AppLocalizations.of(context);
    if (!await _confirm(l.contactsGroupAdminTitle, l.contactsGroupAdminBody(isolateText(m.displayName)), admin ? l.contactsGroupMakeAdmin : l.contactsGroupRevokeAdmin)) return;
    await _act(m.userId, () => c.setGroupAdmin(widget.roomId, m.userId, admin: admin));
  }

  Future<void> _acceptChange(GroupMember m) async {
    final l = AppLocalizations.of(context);
    // Der kontoweite Pin gilt für jede Kennung im Familienraum; „Familienmitglied“ sagt der Hinweis nur für Beigetretene (#653).
    final note = m.isFamily
        ? l.contactsGroupAcceptChangeFamilyNote
        : m.inFamilyRoom
            ? l.contactsGroupAcceptChangeAllDevicesNote
            : null;
    final body = note == null ? l.contactAcceptChangeConfirm : '${l.contactAcceptChangeConfirm}\n\n$note';
    final messenger = ScaffoldMessenger.of(context);
    if (!await _confirm(l.contactAcceptChangeAction, body, l.contactAcceptChangeAction)) return;
    setState(() => _busyRows.add(m.userId));
    try {
      await c.acceptMemberChange(m.userId);
    } catch (e) {
      AppLog.w('contacts', 'Schlüsselwechsel eines Gruppenmitglieds konnte nicht akzeptiert werden (${e.runtimeType})');
      messenger.showSnackBar(SnackBar(content: Text(l.contactAcceptChangeFailed)));
    } finally {
      if (mounted) setState(() => _busyRows.remove(m.userId));
    }
    if (mounted) await _load();
  }

  Future<void> _invite() async {
    final l = AppLocalizations.of(context);
    final candidates = c.inviteCandidates(_members ?? const <GroupMember>[]);
    final picked = await showDialog<String>(
      context: context,
      builder: (d) {
        String? chosen;
        return StatefulBuilder(
          builder: (d, setD) => AlertDialog(
            title: Text(l.contactsGroupInvite),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text(l.contactsGroupPrivacy),
                const SizedBox(height: 8),
                if (candidates.isEmpty) Text(l.contactsGroupPickNone),
                for (final x in candidates)
                  Semantics(
                    inMutuallyExclusiveGroup: true,
                    checked: chosen == x.id,
                    child: ListTile(
                      key: ValueKey<String>('invite-${x.id}'),
                      contentPadding: EdgeInsets.zero,
                      selected: chosen == x.id,
                      leading: Icon(chosen == x.id ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                      onTap: () => setD(() => chosen = x.id),
                      title: Text(isolateText(x.title)),
                      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                        Text(isolateText(x.id)),
                        if (x.isFamily) Text('${l.contactsGroupFamily}: ${l.contactsGroupInviteWarnFamily(isolateText(x.title))}'),
                      ]),
                    ),
                  ),
              ]),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(d), child: Text(l.cancel)),
              FilledButton(onPressed: chosen == null ? null : () => Navigator.pop(d, chosen), child: Text(l.contactsGroupInviteConfirm)),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    await _act(null, () => c.inviteToGroup(widget.roomId, picked), success: l.contactsGroupInvited);
  }

  Future<void> _leave() async {
    final l = AppLocalizations.of(context);
    final members = _members ?? const <GroupMember>[];
    final t = _thread;
    final warn = t != null && !_incomplete(t) && GroupRights.isLastAdmin(members) && members.length > 1;
    final body = warn ? '${l.contactsGroupLeaveBody}\n\n${l.contactsGroupLeaveLastAdmin}' : l.contactsGroupLeaveBody;
    final nav = Navigator.of(context);
    if (!await _confirm(l.contactsGroupLeaveTitle, body, l.contactsGroupLeave)) return;
    setState(() {
      _actionBusy = true;
      _leaving = true;
    });
    try {
      await c.leaveGroup(widget.roomId);
      // Genau ein Pop der Info-Route: die Route darunter (Kontakte oder Shell) bleibt.
      if (mounted) nav.pop();
    } catch (e) {
      if (mounted) {
        _toast(errorText(l, e));
        setState(() {
          _actionBusy = false;
          _leaving = false;
        });
      }
    }
  }

  void _openChat() {
    AppScope.of(context).chatRequest.value = widget.roomId;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.contactsGroupInfoTitle)),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final t = _thread;
          if (t == null && !_leaving) return _gone(context, l);
          if (t != null && _members != null && !_loading && !listEquals(_signature(t), _sig)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_loading) _load();
            });
          }
          return _content(context, l, t);
        },
      ),
    );
  }

  Widget _gone(BuildContext context, AppLocalizations l) => ListView(padding: const EdgeInsets.all(16), children: <Widget>[
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(l.contactsGroupGone, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
          ]),
        ),
      ]);

  Widget _content(BuildContext context, AppLocalizations l, ChatThread? t) {
    final members = _members;
    if (members == null) {
      if (_loading) return Center(child: Semantics(label: l.contactsLoading, child: const CircularProgressIndicator()));
      return ListView(padding: const EdgeInsets.all(16), children: <Widget>[
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(l.contactsGroupLoadFailed, style: Theme.of(context).textTheme.titleMedium),
            if (_error != null) Text(errorText(l, _error!)),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: Text(l.retry)),
          ]),
        ),
      ]);
    }
    final me = _me;
    final incomplete = t == null || _incomplete(t);
    final rights = me == null ? null : GroupRights(myUserId: me.userId, myLevel: me.power);
    final manage = !incomplete && rights != null;
    final lastAdmin = GroupRights.isLastAdmin(members);
    final full = members.length >= ContactLimits.maxGroupMembers;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: <Widget>[
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Semantics(header: true, child: Text(isolateText(t?.title ?? ''), style: Theme.of(context).textTheme.titleLarge)),
          if (t != null && t.memberCount > 0) Text(l.chatGroupMembers(t.memberCount)),
          if (groupLockText(l, t?.sendLock ?? GroupSendLock.keiner) case final lock?) Text(lock),
          if (incomplete) Padding(padding: const EdgeInsets.only(top: 4), child: Text(l.contactsGroupMembersIncomplete)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: <Widget>[
            OutlinedButton.icon(onPressed: _openChat, icon: const Icon(Icons.chat_bubble_outline), label: Text(l.contactsGroupOpenChat)),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Semantics(header: true, child: Text(l.contactsGroupMembers, style: Theme.of(context).textTheme.titleMedium)),
          const SizedBox(height: 8),
          for (final m in members) _row(context, l, m, rights: manage ? rights : null, lastAdmin: lastAdmin, manage: manage),
          if (manage && rights.canInvite) ...<Widget>[
            if (full) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.errGroupFull)),
            OutlinedButton.icon(
              onPressed: full || _actionBusy ? null : _invite,
              icon: const Icon(Icons.person_add_alt),
              label: Text(l.contactsGroupInvite),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(onPressed: _actionBusy ? null : _leave, icon: const Icon(Icons.logout), label: Text(l.contactsGroupLeave)),
      ),
    ]);
  }

  Widget _row(BuildContext context, AppLocalizations l, GroupMember m, {required GroupRights? rights, required bool lastAdmin, required bool manage}) {
    final small = Theme.of(context).textTheme.bodySmall;
    final busy = _busyRows.contains(m.userId);
    final admin = m.power >= 50;
    final canRemove = rights?.canRemove(m.userId, m.power) ?? false;
    final canMake = rights?.canSetAdmin(m.userId, m.power, admin: true) ?? false;
    // Die Selbstabstufung des einzigen Admins wird nicht angeboten (das Gateway lehnt sie ab).
    final canRevoke = (rights?.canSetAdmin(m.userId, m.power, admin: false) ?? false) && !(m.isMe && lastAdmin);
    final canAccept = manage && m.identity == IdentityStatus.changed;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        MergeSemantics(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(isolateText(m.displayName), style: Theme.of(context).textTheme.titleSmall),
            Text(isolateText(m.userId), style: small),
            Text(<String>[
              m.membership == GroupMembership.join ? l.contactsGroupJoined : l.contactsGroupInvited,
              if (admin) l.contactsGroupAdmin,
              if (m.isFamily) l.contactsGroupFamily,
              if (m.isMe) l.contactsGroupMe,
            ].join(' · '), style: small),
            if (m.reachability == ContactReachability.notReachable) Text(l.contactsGroupMemberUnreachable, style: small),
            if (m.identity == IdentityStatus.changed) Text(l.contactsGroupMemberIdentityChanged(isolateText(m.displayName)), style: small),
          ]),
        ),
        if (busy)
          const Padding(padding: EdgeInsets.only(top: 4), child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)))
        else
          Wrap(spacing: 8, children: <Widget>[
            if (canAccept) TextButton(onPressed: _actionBusy ? null : () => _acceptChange(m), child: Text(l.contactAcceptChangeAction)),
            if (canMake) TextButton(onPressed: _actionBusy ? null : () => _setAdmin(m, admin: true), child: Text(l.contactsGroupMakeAdmin)),
            if (canRevoke) TextButton(onPressed: _actionBusy ? null : () => _setAdmin(m, admin: false), child: Text(l.contactsGroupRevokeAdmin)),
            if (canRemove) TextButton(onPressed: _actionBusy ? null : () => _remove(m), child: Text(l.contactsGroupRemove)),
          ]),
      ]),
    );
  }
}

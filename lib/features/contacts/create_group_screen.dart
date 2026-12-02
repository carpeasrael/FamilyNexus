import 'package:material_ui/material_ui.dart';

import '../../data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import '../../l10n/gen/app_localizations.dart';
import '../../ui/widgets/glass.dart';
import '../../ui/widgets/length_limit.dart';
import '../common/error_text.dart';
import 'contact_controller.dart';
import 'contact_text.dart';

/// Neue Gruppe (#119, K4-4, §8.5): Name (1 bis 60 Zeichen), Mehrfachauswahl aus bestätigten Kontakten und Familienmitgliedern
/// (höchstens 49 Einladungen), der Datenschutzhinweis steht dauerhaft über der Auswahl. Teilfehler beim Einladen bleiben
/// sichtbar, die Gruppe bleibt bestehen.
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key, required this.controller});

  final ContactController controller;

  /// Höchstens so viele Einladungen beim Anlegen (50 Mitglieder, ich eingeschlossen).
  static const int maxInvites = 49;

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _name = TextEditingController();
  final Set<String> _picked = <String>{};
  bool _busy = false;
  GroupCreation? _result;

  /// Namen der Auswahl zum Zeitpunkt des Anlegens (danach sind die Eingeladenen keine Kandidaten mehr).
  Map<String, String> _titles = const <String, String>{};

  ContactController get c => widget.controller;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Wie das Gateway zählt (UTF-16-Einheiten des getrimmten Namens).
  int get _length => _name.text.trim().length;

  bool get _nameOk => _length >= 1 && _length <= 60;

  Future<void> _create() async {
    if (_busy || !_nameOk || !c.canCreateGroup) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    _titles = <String, String>{for (final x in c.inviteCandidates(const [])) x.id: x.title};
    setState(() => _busy = true);
    try {
      final r = await c.createGroup(_name.text.trim(), invite: <String>[..._picked]);
      if (!mounted) return;
      if (r.invites.every((x) => x.ok)) {
        messenger.showSnackBar(SnackBar(content: Text(l.contactsGroupCreated)));
        nav.pop();
      } else {
        setState(() {
          _result = r;
          _busy = false;
        });
      }
    } catch (e) {
      // Das Gateway lehnt ab 50 Gruppen mit `notAllowed` ab: der Text der Höchstzahl nur, wenn der Controller sie so sieht.
      final limit = e is GatewayException && e.error == GatewayError.notAllowed && !c.canCreateGroup;
      messenger.showSnackBar(SnackBar(content: Text(limit ? l.contactsGroupLimitReached : errorText(l, e))));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.contactsGroupNew)),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final done = _result;
          if (done != null) return _summary(context, l, done);
          if (!c.canCreateGroup) {
            return ListView(padding: const EdgeInsets.all(16), children: <Widget>[GlassCard(child: Text(l.contactsGroupLimitReached))]);
          }
          final candidates = c.inviteCandidates(const []);
          final full = _picked.length >= CreateGroupScreen.maxInvites;
          return ListView(padding: const EdgeInsets.all(16), children: <Widget>[
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                TextField(
                  controller: _name,
                  enabled: !_busy,
                  inputFormatters: <MeasuredLengthFormatter>[MeasuredLengthFormatter(60, LengthMeasure.utf16)],
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(labelText: l.contactsGroupName, helperText: l.contactsGroupNameHint, counterText: l.contactsGroupNameCounter(_length)),
                  onChanged: (_) => setState(() {}),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text(l.contactsGroupPrivacy),
                const SizedBox(height: 12),
                Semantics(header: true, child: Text(l.contactsGroupPick, style: Theme.of(context).textTheme.titleMedium)),
                if (candidates.isEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.contactsGroupPickNone)),
                for (final x in candidates)
                  CheckboxListTile(
                    key: ValueKey<String>('pick-${x.id}'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _picked.contains(x.id),
                    onChanged: _busy || (full && !_picked.contains(x.id))
                        ? null
                        : (v) => setState(() {
                              if (v == true) {
                                _picked.add(x.id);
                              } else {
                                _picked.remove(x.id);
                              }
                            }),
                    title: Text(isolateText(x.title)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                      Text(isolateText(x.id)),
                      if (x.isFamily) Text('${l.contactsGroupFamily}: ${l.contactsGroupInviteWarnFamily(isolateText(x.title))}'),
                    ]),
                  ),
                if (full) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.contactsGroupPickLimit)),
              ]),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy || !_nameOk ? null : _create, child: Text(l.contactsGroupCreate)),
          ]);
        },
      ),
    );
  }

  /// Teilfehler: „{ok} von {total} eingeladen“ und je Person der Grund; die Gruppe bleibt.
  Widget _summary(BuildContext context, AppLocalizations l, GroupCreation r) {
    final titles = _titles;
    final ok = r.invites.where((x) => x.ok).length;
    return ListView(padding: const EdgeInsets.all(16), children: <Widget>[
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Text(l.contactsGroupCreated, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(l.contactsGroupInvitePartial(ok, r.invites.length)),
          for (final x in r.invites.where((x) => !x.ok))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l.contactsGroupInviteFailedFor(isolateText(titles[x.userId] ?? x.userId), errorText(l, GatewayException(x.error!)))),
            ),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
        ]),
      ),
    ]);
  }
}

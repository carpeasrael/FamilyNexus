import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../domain/encrypted_export.dart';
import '../../domain/export_passphrase.dart';
import '../../l10n/gen/app_localizations.dart';

/// Fragt das Passwort für eine neue Exportdatei ab (#563, E-120); `null` = abgebrochen.
Future<String?> askNewExportPassword(BuildContext context) => showDialog<String>(
      context: context,
      // Ein Tipp daneben verwürfe einen Vorschlag, der vielleicht schon notiert ist.
      barrierDismissible: false,
      builder: (_) => const NewExportPasswordDialog(),
    );

/// Fragt das Passwort einer vorhandenen Datei ab; [error] nennt, warum der vorige Versuch scheiterte. `null` = abgebrochen.
Future<String?> askExportPassword(BuildContext context, {String? error}) => showDialog<String>(
      context: context,
      builder: (_) => OpenExportPasswordDialog(error: error),
    );

/// Startet [work] erst, wenn der Passwortdialog ausgeblendet und der Hinweis „Wird verschlüsselt …“ zu sehen ist.
///
/// Im Browser rechnet Argon2id im selben Thread am Stück. `showDialog` kehrt schon beim Schließen zurück, der Dialog
/// blendet aber noch 150 ms aus: Ohne die erste Pause stünde er samt lesbarem Passwort über dem Hinweis, solange
/// gerechnet wird. `endOfFrame` allein genügt nicht, weil der Browser das Bild erst danach zeigt (gemessen, E-120).
Future<T> afterHintIsVisible<T>(Future<T> Function() work) async {
  await Future<void>.delayed(const Duration(milliseconds: 200));
  await WidgetsBinding.instance.endOfFrame;
  await Future<void>.delayed(const Duration(milliseconds: 50));
  return work();
}

/// Ob die Seite zu [route] verlassen ist. `mounted` genügt nicht: Es bleibt während des Seitenübergangs wahr, und danach
/// ginge noch ein Systemdialog oder eine Passwortabfrage auf.
bool hasLeft(ModalRoute<Object?>? route) => route != null && !route.isActive;

/// Solange ein Passwort lesbar ist, ist der Bildschirmschutz erzwungen, danach gilt wieder die Einstellung (wie beim
/// Notfall-Schlüssel, S6).
mixin _ProtectsPassword<T extends StatefulWidget> on State<T> {
  AppServices? _services;
  bool _protected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _services = AppScope.read(context);
  }

  void protect(bool on) {
    final s = _services;
    if (s == null || on == _protected) return;
    _protected = on;
    s.screenProtection.setSecure(on || s.settings.settings.secureScreen).ignore();
  }

  @override
  void dispose() {
    protect(false);
    super.dispose();
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.visible,
    required this.onChanged,
    required this.onSubmitted,
    this.focusNode,
    this.autofocus = false,
    this.action = TextInputAction.done,
    this.helper,
    this.error,
    this.onToggle,
  });

  final TextEditingController controller;
  final String label;
  final bool visible;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final FocusNode? focusNode;
  final bool autofocus;
  final TextInputAction action;
  final String? helper;
  final String? error;

  /// Anzeigen/Verbergen; `null` = ohne Schalter.
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      obscureText: !visible,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      // Sonst wandelt iOS Zeichen um, und die Datei ließe sich später nicht öffnen.
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      textInputAction: action,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        // Bei großer Schrift auf kleinen Bildschirmen soll nichts abgeschnitten werden; der Dialog lässt sich scrollen.
        helperMaxLines: 10,
        errorText: error,
        errorMaxLines: 10,
        suffixIcon: onToggle == null
            ? null
            : IconButton(
                tooltip: visible ? l.passwordHide : l.passwordShow,
                icon: Icon(visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: onToggle,
              ),
      ),
    );
  }
}

/// „Übersicht verschlüsseln“: vorgeschlagenes oder eigenes Passwort. Liefert es über `Navigator.pop`.
class NewExportPasswordDialog extends StatefulWidget {
  const NewExportPasswordDialog({super.key});

  @override
  State<NewExportPasswordDialog> createState() => _NewExportPasswordDialogState();
}

class _NewExportPasswordDialogState extends State<NewExportPasswordDialog> with _ProtectsPassword {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _repeat = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _repeatFocus = FocusNode();
  String? _suggestion;
  bool _own = false;
  bool _noted = false;
  bool _visible = false;
  ExportPasswordProblem? _problem;

  String get _language => Localizations.localeOf(context).languageCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _suggestion ??= ExportPassphrase.suggest(_language);
    _updateProtection();
  }

  @override
  void dispose() {
    for (final c in <TextEditingController>[_password, _repeat]) {
      c
        ..clear()
        ..dispose();
    }
    _passwordFocus.dispose();
    _repeatFocus.dispose();
    super.dispose();
  }

  void _updateProtection() => protect(!_own || _visible);

  void _choose(bool own) {
    setState(() {
      _own = own;
      _noted = false;
      _problem = null;
    });
    _updateProtection();
  }

  void _suggestAnother() => setState(() {
        _suggestion = ExportPassphrase.suggest(_language);
        _noted = false;
      });

  void _toggleVisible() {
    setState(() => _visible = !_visible);
    _updateProtection();
  }

  void _onInput(String _) {
    if (_problem != null) setState(() => _problem = null);
  }

  void _submitOwn() {
    final problem = ExportPassword.check(_password.text, repeated: _repeat.text);
    if (problem == null) {
      Navigator.pop(context, _password.text);
      return;
    }
    setState(() => _problem = problem);
    (problem == ExportPasswordProblem.mismatch ? _repeatFocus : _passwordFocus).requestFocus();
  }

  VoidCallback? _onSave() {
    if (_own) return _submitOwn;
    return _noted ? () => Navigator.pop(context, _suggestion) : null;
  }

  List<Widget> _suggested(AppLocalizations l, ThemeData theme) => <Widget>[
        Text(l.exportPwSuggestedHint),
        const SizedBox(height: 8),
        // Bewusst nicht markierbar und ohne „Kopieren“: Das Passwort soll nicht in die Zwischenablage.
        Text(_suggestion!, style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'monospace')),
        const SizedBox(height: 8),
        TextButton.icon(onPressed: _suggestAnother, icon: const Icon(Icons.refresh), label: Text(l.exportPwOther)),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(l.exportPwNoted),
          value: _noted,
          onChanged: (v) => setState(() => _noted = v ?? false),
        ),
      ];

  List<Widget> _ownFields(AppLocalizations l) => <Widget>[
        _PasswordField(
          controller: _password,
          focusNode: _passwordFocus,
          autofocus: true,
          label: l.exportPwOwn,
          helper: l.exportPwOwnHint,
          visible: _visible,
          onToggle: _toggleVisible,
          action: TextInputAction.next,
          error: switch (_problem) {
            ExportPasswordProblem.tooShort => l.exportPwTooShort,
            ExportPasswordProblem.tooLong => l.exportPwTooLong,
            _ => null,
          },
          onChanged: _onInput,
          onSubmitted: (_) => _repeatFocus.requestFocus(),
        ),
        const SizedBox(height: 12),
        _PasswordField(
          controller: _repeat,
          focusNode: _repeatFocus,
          label: l.exportPwRepeat,
          visible: _visible,
          error: _problem == ExportPasswordProblem.mismatch ? l.exportPwMismatch : null,
          onChanged: _onInput,
          onSubmitted: (_) => _submitOwn(),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.exportPwTitle),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        Text(l.exportPwHint),
        const SizedBox(height: 8),
        RadioGroup<bool>(
          groupValue: _own,
          onChanged: (v) => _choose(v ?? false),
          child: Column(children: <Widget>[
            RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: false, title: Text(l.exportPwSuggested)),
            RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: true, title: Text(l.exportPwOwn)),
          ]),
        ),
        const SizedBox(height: 8),
        ...(_own ? _ownFields(l) : _suggested(l, theme)),
      ]),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _onSave(), child: Text(l.save)),
      ],
    );
  }
}

/// „Passwort der Datei“ beim Öffnen. Liefert das Passwort über `Navigator.pop`.
class OpenExportPasswordDialog extends StatefulWidget {
  const OpenExportPasswordDialog({super.key, this.error});
  final String? error;

  @override
  State<OpenExportPasswordDialog> createState() => _OpenExportPasswordDialogState();
}

class _OpenExportPasswordDialogState extends State<OpenExportPasswordDialog> with _ProtectsPassword {
  final TextEditingController _password = TextEditingController();
  late String? _error = widget.error;
  bool _visible = false;

  @override
  void dispose() {
    _password
      ..clear()
      ..dispose();
    super.dispose();
  }

  void _submit() {
    if (_password.text.isEmpty) return;
    if (ExportPassword.canTry(_password.text)) {
      Navigator.pop(context, _password.text);
    } else {
      setState(() => _error = AppLocalizations.of(context).exportPwTooLong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.exportOpenPwTitle),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        Text(l.exportOpenPwHint),
        const SizedBox(height: 12),
        _PasswordField(
          controller: _password,
          autofocus: true,
          label: l.accountPassword,
          visible: _visible,
          onToggle: () {
            setState(() => _visible = !_visible);
            protect(_visible);
          },
          error: _error,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _submit(),
        ),
      ]),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _password.text.isEmpty ? null : _submit, child: Text(l.exportOpenAction)),
      ],
    );
  }
}

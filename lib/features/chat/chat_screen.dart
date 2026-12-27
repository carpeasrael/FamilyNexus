import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../core/app_log.dart';
import '../../core/platform_info.dart';
import '../../data/matrix/matrix_gateway.dart';
import '../../data/platform/file_access.dart';
import '../../domain/chat.dart';
import '../../domain/chat_read.dart';
import '../../domain/contacts.dart';
import '../../domain/family.dart' show IdentityStatus;
import '../../domain/moderation.dart';
import '../../domain/photo_metadata.dart';
import '../../domain/presence.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/layout/adaptive.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/glass.dart';
import '../../ui/widgets/length_limit.dart';
import '../calendar/event_detail_screen.dart' show RsvpButtons;
import '../calendar/formatting.dart';
import '../common/error_text.dart';
import '../contacts/contact_text.dart';
import '../contacts/contacts_screen.dart';
import '../contacts/group_info_screen.dart';
import '../contacts/not_your_family_warning.dart';
import '../family/member_avatar_view.dart';
import '../moderation/moderation_actions.dart';
import '../presence/presence_view.dart';
import 'chat_layout.dart';
import 'chat_view_model.dart';
import 'sender_name.dart';
import 'thread_preview.dart';

part 'widgets/attachment_view.dart';
part 'widgets/chat_parts.dart';
part 'widgets/contact_scope.dart';
part 'widgets/delivery_status.dart';
part 'widgets/message_bubble.dart';
part 'widgets/thread_and_lines.dart';
part 'widgets/thread_list.dart';

const List<String> _quickReactions = <String>['👍', '❤️', '😂', '🎉', '😮', '🙏'];

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.active = true, this.contactsOnly = false});

  /// Der Chat ist gerade sichtbar: Nachrichten gelten dann als gelesen.
  final bool active;

  /// Nur der Kontakte-Bereich, ohne Umschalter und ohne Familien-Bereich (#119, K3c-3: `ContactsHome` ohne Familie).
  final bool contactsOnly;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  ChatMessage? _replyTo;
  bool _sending = false;

  /// Entwurf und Antwortbezug **je Gespräch** (#119, B4): `_ctrl` und `_replyTo` gehören immer dem Gespräch
  /// [_draftOwner]; beim Wechsel des gezeigten Gesprächs (egal auf welchem Weg) wandern sie in diese Ablagen und der
  /// Stand des neuen Gesprächs wird geladen. Nur im Speicher, nie auf der Platte. So gelangt ein Entwurf nie in ein
  /// anderes Gespräch (Familie ↔ Einzelchat, später Kontakte und Gruppen).
  final Map<String, String> _drafts = <String, String>{};
  final Map<String, ChatMessage> _replies = <String, ChatMessage>{};
  String? _draftOwner;

  /// Sichert den Stand des bisherigen Gesprächs und lädt den des neuen ([shown], `null` = Gesprächsliste).
  void _switchDraft(String? shown) {
    if (shown == _draftOwner) return;
    final old = _draftOwner;
    if (old != null) {
      if (_ctrl.text.isEmpty) {
        _drafts.remove(old);
      } else {
        _drafts[old] = _ctrl.text;
      }
      final reply = _replyTo;
      if (reply == null) {
        _replies.remove(old);
      } else {
        _replies[old] = reply;
      }
    }
    _draftOwner = shown;
    _ctrl.value = TextEditingValue(text: shown == null ? '' : (_drafts[shown] ?? ''));
    _replyTo = shown == null ? null : _replies[shown];
  }

  /// Nach dem Senden: den gesendeten Stand des Gesprächs [threadId] verwerfen, aber nur wenn er unverändert ist; Neues
  /// (weitergetippt, nach einem Wechsel) bleibt. Gehört `_ctrl` inzwischen einem anderen Gespräch, liegt der Stand in
  /// den Ablagen.
  void _clearSent(String threadId, String? sentText, ChatMessage? sentReply) {
    if (_draftOwner == threadId) {
      if (sentText != null && _ctrl.text == sentText) _ctrl.clear();
      if (identical(_replyTo, sentReply)) setState(() => _replyTo = null);
    } else {
      if (sentText != null && _drafts[threadId] == sentText) _drafts.remove(threadId);
      if (sentReply != null && identical(_replies[threadId], sentReply)) _replies.remove(threadId);
    }
  }

  /// Vom Nutzer gewähltes Gespräch (#423): `null` = keines geöffnet, dann zeigt der Tab die Gesprächsliste (bei
  /// mehreren Gesprächen). Nur der **Wunsch**: Was gezeigt wird, entscheidet [resolveChatView] in `build`.
  String? _open;

  /// Gezeigte Gesprächs-ID, in jedem Aufbau aus der Ansicht abgeleitet (`null` bei Liste und Warten). Verlauf,
  /// Nachladen, Lesen und Senden nutzen sie, nie [_open]; die Behandler lesen sie **vor jedem `await`**.
  String? _shown;

  /// Gemerktes Gespräch, das beim ersten Aufbau des Tabs wiederhergestellt werden soll (#516, E-107); `null` =
  /// nichts (mehr) zu tun. Gilt nur, bis der Chat-Tab zum ersten Mal aktiv wird oder der Nutzer handelt.
  String? _restoreId;

  /// Der Chat-Tab war schon einmal aktiv: danach wird nicht mehr wiederhergestellt.
  bool _everActive = false;

  /// Eigener Controller der Liste; [_scroll] gehört nur dem Verlauf.
  final ScrollController _listScroll = ScrollController();
  final ScrollController _contactListScroll = ScrollController();

  /// Bereich des Tabs und geöffnetes Kontakt-Gespräch (#119, K3b-2a). Kontakt-Gespräche warten nie, werden nie als „letztes
  /// Gespräch“ gemerkt und fallen nie auf den Familienchat zurück; [_open] gehört nur dem Familien-Bereich.
  ChatScope _scope = ChatScope.family;
  String? _openContact;
  final Set<String> _contactOpening = <String>{};
  final Set<String> _contactFailed = <String>{};
  late final AppServices _services;

  /// Angefordertes Gespräch, das noch nicht in der Liste steht (z. B. gerade eröffneter
  /// Einzelchat). Bis es erscheint, wird gewartet statt auf den Familienchat zurückzufallen,
  /// sonst ginge eine private Nachricht an alle (#31).
  String? _waitingFor;
  Timer? _waitTimer;

  /// So lange wird höchstens auf ein angefordertes Gespräch gewartet.
  static const Duration openTimeout = Duration(seconds: 20);

  /// Marke „Neue Nachrichten“ (#254): Gespräch, für das sie beim Öffnen bestimmt wurde, und ihre Nachricht.
  /// Bestimmt wird einmal je Öffnen, vor dem Gelesen-Markieren; neue Nachrichten bei offenem Gespräch setzen
  /// keine neue Marke. Gesprächswechsel, Verlassen des Tabs und Hintergrund geben sie frei.
  String? _markerThread;
  String? _unreadFrom;
  bool _scrolledToMarker = false;
  final GlobalKey _markerKey = GlobalKey(debugLabel: 'unread-marker');

  /// Klappt aufgeklappte Zitate zu (Tab verlassen, Hintergrund; #254).
  final ValueNotifier<int> _collapseQuotes = ValueNotifier<int>(0);

  /// Vordergrund (`resumed`, `inactive`): Nur dann gilt das Gespräch als gelesen und als sichtbar (#254, E-88).
  bool _foreground = true;

  static bool _isForeground(AppLifecycleState? s) =>
      s == null || s == AppLifecycleState.resumed || s == AppLifecycleState.inactive;

  void _resetMarker() {
    _markerThread = null;
    _unreadFrom = null;
    _scrolledToMarker = false;
  }

  @override
  void initState() {
    super.initState();
    _services = AppScope.read(context);
    if (widget.contactsOnly) _scope = ChatScope.contacts;
    _services.chatRequest.addListener(_openRequested);
    WidgetsBinding.instance.addObserver(this);
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
    // Die Anforderung kann gestellt worden sein, bevor dieser Bildschirm entstand.
    final pending = _services.chatRequest.value;
    final saved = _services.settings.settings;
    if (pending == null && saved.restoreLastChat) _restoreId = saved.lastChatThread;
    if (pending != null) {
      _services.chatRequest.value = null;
      _selectAny(pending);
    }
    _scroll.addListener(() {
      // Liste ist umgekehrt: Ende = älteste geladene Nachricht.
      if (_scroll.hasClients && _scroll.position.extentAfter < 200) {
        final id = _shown;
        if (id != null) AppScope.of(context).gateway.loadOlderMessages(threadId: id).ignore();
      }
    });
  }

  /// Öffnet das angeforderte Gespräch (z. B. aus der Mitgliederliste).
  void _openRequested() {
    final id = _services.chatRequest.value;
    if (id == null) return;
    _restoreId = null;
    _services.chatRequest.value = null;
    // Immer öffnen, auch bei schon gewähltem Gespräch oder offener Liste (#423).
    if (mounted) setState(() => _selectAny(id));
  }

  /// Ein bekanntes Kontakt-Gespräch öffnet den Kontakte-Bereich, alles andere läuft wie bisher.
  void _selectAny(String id) {
    final cc = _services.contacts?.controller;
    final known = (cc?.enabled ?? false) && _services.gateway.threads.any((t) => t.id == id && t.isOutside);
    if (known) {
      _selectContact(id);
    } else {
      _select(id);
    }
  }

  void _selectContact(String id) {
    _scope = ChatScope.contacts;
    _openContact = id;
    _restoreId = null;
    _waitTimer?.cancel();
    _waitingFor = null;
    _resetMarker();
  }

  void _setScope(ChatScope scope) {
    if (scope == _scope) return;
    setState(() {
      _scope = scope;
      _waitTimer?.cancel();
      _waitingFor = null;
      _openContact = null;
      _resetMarker();
    });
    _services.visibleChatThread = null;
  }

  /// Das Kontakt-Gespräch wird nicht mehr gezeigt: Entwürfe und Antworten verwerfen (Datenschutz), Zustände löschen.
  void _dropContact(String id) {
    // Gehört `_ctrl` noch diesem Gespräch, sonst schriebe der nächste Wechsel den Entwurf zurück in die Ablage.
    if (_draftOwner == id) {
      _draftOwner = null;
      _ctrl.clear();
      _replyTo = null;
    }
    _drafts.remove(id);
    _replies.remove(id);
    _contactOpening.remove(id);
    _contactFailed.remove(id);
  }

  void _backToContacts() {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.isEndDrawerOpen) {
      scaffold.closeEndDrawer();
      return;
    }
    // Bewusst kein `_persistLast`: Das gemerkte Familiengespräch bleibt unberührt.
    setState(() {
      _openContact = null;
      _resetMarker();
    });
    _services.visibleChatThread = null;
  }

  /// Legt die Zeitleiste des Kontakt-Gesprächs an (nach dem Frame, nie im Build); wartende Gespräche bekommen keine.
  void _ensureContactOpen(MatrixGateway g, ChatThread thread) {
    final id = thread.id;
    if (thread.pending || g.isThreadOpen(id) || _contactOpening.contains(id) || _contactFailed.contains(id)) return;
    _contactOpening.add(id);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await g.openThread(id);
      } catch (_) {
        // Zustand unten: nicht offen = fehlgeschlagen.
      }
      if (!mounted) return;
      setState(() {
        _contactOpening.remove(id);
        if (!g.isThreadOpen(id)) _contactFailed.add(id);
      });
    });
  }

  Future<void> _blockContact(String userId, String name) async {
    final cc = _services.contacts?.controller;
    if (cc == null) return;
    final l = AppLocalizations.of(context);
    // In einer Gruppe blockiert man den Absender, nicht die Gruppe: der Dialog sagt, dass man bleibt. Ein Familienmitglied steht nur
    // in der lokalen Liste, die in der ganzen App gilt (K4-4). Wer nur eingeladen ist oder angeklopft hat, landet ebenso in der
    // lokalen Liste, heißt aber nicht „Familie“ (#653).
    final shown = _shown;
    final inGroup = _services.gateway.threads.any((t) => t.id == shown && t.kind == ThreadKind.group);
    final family = cc.isJoinedFamily(userId);
    final inFamilyRoom = cc.isFamily(userId);
    final body = <String>[
      l.contactsBlockBody(isolateText(name), isolateText(userId)),
      if (inGroup) l.groupBlockHint(isolateText(name)),
      if (family) l.groupBlockFamilyHint(isolateText(name)) else if (inFamilyRoom) l.groupBlockLocalHint,
    ].join('\n\n');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(l.contactsBlockTitle),
        content: Text(body),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.contactsBlock)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await cc.block(userId);
    } catch (e) {
      _toast(errorText(l, e));
    }
  }

  /// Startet den Emoji-Vergleich; den Dialog zeigt der globale `VerificationListener` (K3b-2b, B8).
  Future<void> _verifyContact(MatrixGateway g, String userId) async {
    if (userId.isEmpty) return;
    final l = AppLocalizations.of(context);
    try {
      await g.startVerification(userId: userId);
    } catch (e) {
      if (mounted) _toast(errorText(l, e));
    }
  }

  Future<void> _acceptContactChange(MatrixGateway g, String userId) async {
    if (userId.isEmpty) return;
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(l.contactAcceptChangeAction),
        content: Text(l.contactAcceptChangeConfirm),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.contactAcceptChangeAction)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await g.acceptIdentityChange(userId);
    } catch (e) {
      AppLog.w('chat', 'Schlüsseländerung eines Kontakts konnte nicht akzeptiert werden (${e.runtimeType})');
      if (mounted) _toast(l.contactAcceptChangeFailed);
    }
  }

  /// Öffnet die Gruppeninfo (Verwaltung läuft dort, nie hier).
  void _groupInfo(String roomId) {
    final cc = _services.contacts?.controller;
    if (cc == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GroupInfoScreen(controller: cc, roomId: roomId)));
  }

  void _manageContacts() {
    final cc = _services.contacts?.controller;
    if (cc == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ContactsScreen(controller: cc)));
  }

  @override
  void didUpdateWidget(ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active) {
      _resetMarker();
      _collapseQuotes.value++;
      _services.visibleChatThread = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = _isForeground(state);
    if (foreground != _foreground && mounted) setState(() => _foreground = foreground);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      // Rückkehr gilt wie Öffnen: Was im Hintergrund kam, bekommt eine neue Marke.
      _resetMarker();
      _collapseQuotes.value++;
    }
  }

  /// Merkt [id] als zuletzt offenes Gespräch (`null` = Liste), nur bei eingeschaltetem Schalter. Nie synchron:
  /// `SettingsController.update` benachrichtigt sofort, das darf nicht mitten im Aufbau geschehen (z. B. aus `initState`).
  void _persistLast(String? id) {
    if (!_services.settings.settings.restoreLastChat) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _services.settings.update((c) => c.restoreLastChat ? c.copyWith(lastChatThread: id) : c).ignore();
    });
  }

  void _select(String id) {
    _restoreId = null;
    _persistLast(id);
    _open = id;
    _resetMarker();
    _waitTimer?.cancel();
    _waitingFor = null;
    if (id == ChatThread.familyId) return;
    _waitingFor = id;
    _waitTimer = Timer(openTimeout, () {
      if (!mounted || _waitingFor != id) return;
      setState(() {
        _waitingFor = null;
        _open = ChatThread.familyId;
      });
      _persistLast(ChatThread.familyId);
      _toast(AppLocalizations.of(context).chatOpenFailed);
    });
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    _services.chatRequest.removeListener(_openRequested);
    WidgetsBinding.instance.removeObserver(this);
    _services.visibleChatThread = null;
    _collapseQuotes.dispose();
    _scroll.dispose();
    _listScroll.dispose();
    _contactListScroll.dispose();
    _drafts.clear();
    _replies.clear();
    _ctrl.dispose();
    super.dispose();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Zurück zur Gesprächsliste (#423). Ein offener Endrawer schließt zuerst und nur er: `PopScope(canPop: false)`
  /// lässt auch dann nichts zu, wenn der Drawer offen ist.
  void _backToList() {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.isEndDrawerOpen) {
      scaffold.closeEndDrawer();
      return;
    }
    _persistLast(null);
    setState(() {
      _restoreId = null;
      _open = null;
      _waitTimer?.cancel();
      _waitingFor = null;
      _resetMarker();
    });
    _services.visibleChatThread = null;
  }

  Future<void> _send(MatrixGateway g) async {
    final text = _ctrl.text.trim();
    final threadId = _shown;
    if (text.isEmpty || _sending || threadId == null) return;
    final l = AppLocalizations.of(context);
    // Stand beim Absenden (#410): `_ctrl` gehört allen Gesprächen und bleibt während des Sendens beschreibbar.
    final sentText = _ctrl.text;
    final sentReply = _replyTo;
    setState(() => _sending = true);
    try {
      await g.sendMessage(text, replyToId: sentReply?.id, threadId: threadId);
      if (!mounted) return;
      // Nur der unveränderte, schon gesendete Stand des gesendeten Gesprächs wird geleert (#119, B4).
      _clearSent(threadId, sentText, sentReply);
    } catch (e) {
      _toast(_sendErrorText(l, g, threadId, e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Fehlertext beim Senden: `notAllowed` bei geändertem Schlüssel des Kontakts nennt den Grund (B8).
  String _sendErrorText(AppLocalizations l, MatrixGateway g, String threadId, Object e) {
    if (e is GatewayException && e.error == GatewayError.notAllowed) {
      for (final t in g.threads) {
        if (t.id == threadId && t.isOutside && t.identity == IdentityStatus.changed) return l.contactSendBlockedChanged;
      }
    }
    return errorText(l, e);
  }

  Future<void> _attach(AppServices s) => _sendPicked(s, () async {
        final file = await s.files.pickFile();
        return file == null ? null : (name: file.name, bytes: file.bytes);
      });

  /// Foto aus der Auswahl des Systems, ohne Orts- und Kameradaten (#626). Erst bereinigen, dann senden: Das Vorschaubild
  /// entsteht beim Senden und übernähme sonst die Metadaten.
  Future<void> _attachPhoto(AppServices s) => _sendPicked(s, () async {
        final file = await s.files.pickPhoto();
        return file == null ? null : PhotoMetadata.prepare(file.name, file.bytes);
      });

  Future<void> _sendPicked(AppServices s, Future<({String name, Uint8List bytes})?> Function() pick) async {
    final l = AppLocalizations.of(context);
    // Gespräch vor der Dateiauswahl festhalten: ein Wechsel währenddessen darf das Ziel nicht ändern (#423).
    final threadId = _shown;
    if (threadId == null) return;
    // Antwortbezug ebenfalls vor dem Warten festhalten (#119, B4): Nach einem Wechsel gehört `_replyTo` einem anderen Gespräch.
    final sentReply = _replyTo;
    try {
      final file = await pick();
      if (file == null) return;
      await s.gateway.sendAttachment(fileName: file.name, bytes: file.bytes, replyToId: sentReply?.id, threadId: threadId);
      if (mounted) _clearSent(threadId, null, sentReply);
    } on FileTooLargeException {
      _toast(l.errAttachmentRejected);
    } on PhotoTooManyPixelsException {
      _toast(l.chatPhotoTooManyPixels);
    } on PhotoMetadataException {
      _toast(l.chatPhotoFormat);
    } catch (e) {
      _toast(_sendErrorText(l, s.gateway, threadId, e));
    }
  }

  Future<void> _actions(MatrixGateway g, ChatMessage m, {bool outside = false}) async {
    final l = AppLocalizations.of(context);
    final threadId = _shown;
    if (threadId == null) return;
    final foreign = m.senderId != g.userId;
    await showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Nicht Entschlüsseltes ist kein Antwortziel, das Gateway wiese es ab.
            if (!m.undecryptable)
              ListTile(
                leading: const Icon(Icons.reply),
                title: Text(l.chatReply),
                onTap: () {
                  Navigator.pop(c);
                  setState(() => _replyTo = m);
                },
              ),
            // Ungesendetes ist kein Reaktionsziel, das Gateway wiese es ab (E-86, #224).
            if (m.status == MessageStatus.sent && !outside)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  children: <Widget>[
                    for (final e in _quickReactions)
                      Semantics(
                        label: '${l.chatReact} $e',
                        button: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () async {
                            Navigator.pop(c);
                            try {
                              await g.sendReaction(m.id, e, threadId: threadId);
                            } catch (err) {
                              _toast(errorText(l, err));
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(e, style: const TextStyle(fontSize: 24)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (foreign) ...<Widget>[
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(l.chatReport),
                onTap: () {
                  Navigator.pop(c);
                  ModerationActions.report(
                    context,
                    _services,
                    message: m,
                    threadId: threadId,
                    onBlockOffer: outside
                        ? (id, name) => _blockContact(id, ContactNames.title(m.senderName, id))
                        : null,
                  ).ignore();
                },
              ),
              ListTile(
                leading: const Icon(Icons.block),
                title: Text(l.chatBlockSender(m.senderLabel(l, inSentence: true))),
                onTap: () {
                  Navigator.pop(c);
                  if (outside) {
                    _blockContact(m.senderId, ContactNames.title(m.senderName, m.senderId)).ignore();
                    return;
                  }
                  ModerationActions.block(
                    context,
                    _services,
                    userId: m.senderId,
                    name: m.senderLabel(l, inSentence: true),
                  ).ignore();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Das geöffnete Gespräch ist verschwunden (z. B. Mitglied entfernt, blockiert): zurück zum Familienchat, nicht
  /// zur Liste. Der Frame davor zeigt ihn schon (Rang 2 in [resolveChatView]); `_open` wird danach nachgezogen.
  void _followFamily(String vanished) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open == vanished) setState(() => _open = ChatThread.familyId);
    });
  }

  /// Marke „Neue Nachrichten“, Sichtbarkeit und Gelesen-Markierung des Gesprächs [threadId] (#254, #294, E-88).
  void _trackVisibility(AppServices services, MatrixGateway g, String threadId, int unread) {
    // Gesperrt gilt nichts als gesehen (E-88, #294): Marke zurücksetzen, beim Entsperren entsteht sie neu (E-42).
    final locked = services.lock.locked;
    if (locked) _resetMarker();
    if (widget.active && !locked && _markerThread != threadId) {
      // Vor dem Gelesen-Markieren: danach gäbe es keine ungelesene Nachricht mehr.
      _markerThread = threadId;
      _unreadFrom = unread > 0 ? g.firstUnreadIdIn(threadId) : null;
      _scrolledToMarker = false;
    }
    // Sichtbar heißt wie bei den Meldungen: Chat-Tab, dieses Gespräch, Vordergrund (#254). Im Hintergrund wird
    // nichts gelesen markiert; die Rückkehr baut neu und markiert dann.
    if (widget.active) services.visibleChatThread = threadId;
    if (widget.active && _foreground && !locked && unread > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!services.lock.locked) g.markChatRead(threadId: threadId).ignore();
      });
    }
  }

  /// Springt einmal zur Marke, sobald sie gebaut ist.
  void _scrollToMarkerOnce(List<ChatEntry> entries) {
    if (_scrolledToMarker || !entries.any((e) => e is UnreadMarkerEntry)) return;
    _scrolledToMarker = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Nur wenn die Marke gebaut ist (Sichtbereich + Vorlauf); weiter oben liegende Marken bleiben, wo sie sind.
      final ctx = _markerKey.currentContext;
      if (ctx != null && ctx.mounted) Scrollable.ensureVisible(ctx, alignment: 0.5).ignore();
    });
  }

  /// Stellt das gemerkte Gespräch her (#516, E-107): wie das Pinnen im Aufbau, ohne `setState`, ohne Speichern, ohne
  /// Warten und Meldung. Spätestens mit dem ersten Aufbau des aktiven Tabs verfällt der Wunsch.
  void _applyRestore(AppServices services, List<ChatThread> threads, bool initialSyncDone) {
    if (_restoreId == null) return;
    if (!services.settings.settings.restoreLastChat) {
      _restoreId = null;
      return;
    }
    final target = restoreTarget(_restoreId, threads, initialSyncDone, _everActive);
    if (target != null) _open = target;
    if (widget.active) _everActive = true;
    if (target != null || _everActive) _restoreId = null;
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final g = services.gateway;
    final cc = services.contacts?.controller;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[g, services.settings, services.lock, ?cc]),
      builder: (context, _) {
        final visible = visibleThreads(g.threads, services.settings.settings.blockedUsers);
        final enabled = cc?.enabled ?? false;
        // Familien-Bereich ohne Kontakt-Threads; ohne Freigabe ist das genau `visible` (Bestandsverhalten).
        final threads = <ChatThread>[
          for (final t in visible)
            if (!t.isOutside) t,
        ];
        final contactThreads = <ChatThread>[
          if (enabled)
            for (final t in visible)
              if (t.isOutside) t,
        ];
        if (!enabled && !widget.contactsOnly && (_scope == ChatScope.contacts || _openContact != null)) {
          // Kontakte ausgeschaltet: zurück zur Familie, Kontakt-Gespräche verworfen.
          if (_openContact != null) _dropContact(_openContact!);
          _scope = ChatScope.family;
          _openContact = null;
        }
        final Widget content = _scope == ChatScope.contacts
            ? _contactsContent(services, contactThreads)
            : _familyContent(services, threads);
        return Column(
          children: <Widget>[
            if (enabled && !widget.contactsOnly)
              _ScopeSwitcher(
                scope: _scope,
                familyUnread: g.familyUnreadCount,
                contactUnread: <int>[for (final t in contactThreads) t.unread].fold(0, (a, b) => a + b),
                onChanged: _setScope,
              ),
            Expanded(child: content),
          ],
        );
      },
    );
  }

  Widget _contactsContent(AppServices services, List<ChatThread> contactThreads) {
    final view = resolveContactView(contactThreads: contactThreads, open: _openContact);
    _shown = view.shownId;
    _switchDraft(view.shownId);
    if (view.vanished) {
      final gone = _openContact!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _openContact != gone) return;
        setState(() {
          _dropContact(gone);
          _openContact = null;
        });
      });
    }
    final canPop = !(widget.active && !services.lock.locked && _openContact != null);
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToContacts();
      },
      child: switch (view.kind) {
        ChatViewKind.conversation => _conversation(context, services, view, outside: true),
        _ => Builder(
          builder: (context) {
            _resetMarker();
            services.visibleChatThread = null;
            return contactThreads.isEmpty
                ? _ContactsEmpty(onManage: _manageContacts)
                : _ThreadList(
                    threads: contactThreads,
                    scroll: _contactListScroll,
                    onOpen: (id) => setState(() => _selectContact(id)),
                  );
          },
        ),
      },
    );
  }

  Widget _familyContent(AppServices services, List<ChatThread> threads) {
    final g = services.gateway;
    _applyRestore(services, threads, g.initialSyncDone);
    final view = resolveChatView(
      threads: threads,
      open: _open,
      waitingFor: _waitingFor,
      active: widget.active,
      initialSyncDone: g.initialSyncDone,
    );
    _shown = view.shownId;
    _switchDraft(view.shownId);
    if (view.followFamily) _followFamily(_open!);
    if (view.pin) _open = ChatThread.familyId;
    if (view.endWaiting) {
      _waitingFor = null;
      _waitTimer?.cancel();
    }
    // Zurück-Taste nur im offenen Gespräch des aktiven Tabs bei mehreren Gesprächen; sonst unverändert, auch
    // bei App-Sperre (die Sperre liegt über der App, ihr Zurück gehört nicht dem Chat).
    final canPop = !(widget.active && threads.length > 1 && _open != null && !services.lock.locked);
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToList();
      },
      child: _body(context, services, view, threads),
    );
  }

  Widget _body(BuildContext context, AppServices services, ChatView view, List<ChatThread> threads) {
    final l = AppLocalizations.of(context);
    switch (view.kind) {
      case ChatViewKind.opening:
        if (widget.active) services.visibleChatThread = null;
        return Column(children: <Widget>[
          if (view.showHeader) _ThreadHeader(thread: null, onBack: _backToList),
          Expanded(child: _ChatOpening(text: l.chatOpening)),
        ]);
      case ChatViewKind.list:
        // Jeder Aufbau der Liste: Marke frei, kein Gespräch sichtbar (nichts wird gelesen markiert).
        _resetMarker();
        services.visibleChatThread = null;
        return _ThreadList(threads: threads, scroll: _listScroll, onOpen: (id) => setState(() => _select(id)));
      case ChatViewKind.conversation:
        return _conversation(context, services, view);
    }
  }

  Widget _conversation(BuildContext context, AppServices services, ChatView view, {bool outside = false}) {
    final l = AppLocalizations.of(context);
    final g = services.gateway;
    final current = view.current;
    if (outside && current != null) _ensureContactOpen(g, current);
    final contactOpen = !outside || g.isThreadOpen(view.shownId!);
    final cc = services.contacts?.controller;
    // Eingabe gesperrt, solange das Gespräch nicht benutzbar ist (wartend, nicht erreichbar, öffnet, fehlgeschlagen).
    // Gruppen: zuerst der Sperrgrund aus dem Raumzustand in Worten (Text, Antwort und Anhang sind dann gesperrt).
    final groupLock = outside && current != null && current.kind == ThreadKind.group ? groupLockText(l, current.sendLock) : null;
    final String? composerNote = groupLock ??
        (!outside || current == null
            ? null
            : current.identity == IdentityStatus.changed && !current.pending
            ? l.contactIdentityChangedComposer
            : current.pending
            ? l.chatContactWaiting
            : !current.reachable
            ? l.errPeerNotReachable
            : !contactOpen
            ? (_contactFailed.contains(current.id) ? l.chatContactOpenFailed : l.chatContactOpening)
            : null);
    final blocked = services.settings.settings.blockedUsers;
    final threadId = view.shownId!;
    final all = g.messagesIn(threadId);
    final msgs = _uniqueById(visibleMessages(all, blocked, myUserId: g.userId));
    _trackVisibility(services, g, threadId, g.unreadIn(threadId));
    final entries = chatEntries(msgs, unreadFromId: _unreadFrom, allIds: <String>[for (final m in all) m.id]);
    _scrollToMarkerOnce(entries);
    // Querformat mit Tastatur (#548): Bei knapper Höhe entfallen Kopfzeile und Hinweis (sie kommen zurück, sobald die
    // Tastatur weg ist), unter 150 dp auch die Antwortvorschau (die Antwort bleibt gesetzt); die Eingabeleiste bleibt immer sichtbar. Das Eingabefeld behält dabei
    // den Fokus (Test).
    return LayoutBuilder(
      builder: (context, box) {
        final tight = box.maxHeight < 200;
        final veryTight = box.maxHeight < 150;
        return Column(
          children: <Widget>[
            if (outside && current != null)
              // Kopfzeile und Banner scrollen zusammen, begrenzt auf einen Teil der Höhe: Bei großer Schrift und knapper
              // Höhe sprengen sie die Spalte nicht (Banner bleibt immer sichtbar, §8.6).
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.35),
                child: SingleChildScrollView(
                  child: Column(
                    children: <Widget>[
                      if (view.showHeader && !tight) _ThreadHeader(thread: view.current, onBack: _backToContacts),
                      if (current.kind == ThreadKind.group)
                        _GroupBanner(thread: current, onInfo: () => _groupInfo(current.id))
                      else
                        _OutsideBanner(
                          name: ContactNames.title(current.peerName, current.peerId ?? ''),
                          userId: current.peerId ?? '',
                          collides: cc?.collides(current.peerId ?? '', current.peerName) ?? false,
                          onBlock: () => _blockContact(
                            current.peerId ?? '',
                            ContactNames.title(current.peerName, current.peerId ?? ''),
                          ),
                          onManage: _manageContacts,
                          identity: current.identity,
                          pending: current.pending,
                          onVerify: () => _verifyContact(g, current.peerId ?? ''),
                          onAccept: () => _acceptContactChange(g, current.peerId ?? ''),
                        ),
                    ],
                  ),
                ),
              )
            else ...<Widget>[
              if (view.showHeader && !tight) _ThreadHeader(thread: view.current, onBack: _backToList),
              if (!tight) _EncryptionNote(current: view.current),
            ],
            // Die Eingabeleiste nimmt höchstens den Platz unter Kopf und Hinweis: Reicht er nicht, scrollt der Text im
            // Eingabefeld, statt dass die Leiste unten aus dem Bild läuft (#626).
            Expanded(
              child: LayoutBuilder(
                builder: (context, rest) => Column(
                  children: <Widget>[
                    Expanded(
                      child: outside && !contactOpen && !current!.pending
                          ? (_contactFailed.contains(current.id)
                                ? _ContactOpenFailed(onRetry: () => setState(() => _contactFailed.remove(current.id)))
                                : _ChatOpening(text: l.chatContactOpening))
                          : msgs.isEmpty
                          ? Center(child: Text(l.emptyChat))
                          : _MessageList(
                              entries: entries,
                              byId: <String, ChatMessage>{for (final m in msgs) m.id: m},
                              scroll: _scroll,
                              markerKey: _markerKey,
                              collapseQuotes: _collapseQuotes,
                              gateway: g,
                              services: services,
                              threadId: threadId,
                              onLongPress: (m) => _actions(g, m, outside: outside),
                              outside: outside,
                            ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: rest.maxHeight),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          // Die Vorschau entfällt auch, wenn neben ihr keine Textzeile mehr Platz hätte.
                          if (_replyTo != null &&
                              !veryTight &&
                              rest.maxHeight >= _ReplyPreview.heightOf(context) + _Composer.minHeightOf(context))
                            _ReplyPreview(message: _replyTo!, onCancel: () => setState(() => _replyTo = null)),
                          Flexible(
                            child: _Composer(
                              controller: _ctrl,
                              sending: _sending,
                              onAttach: () => _attach(services),
                              onPhoto: () => _attachPhoto(services),
                              onSend: () => _send(g),
                              blockedText: composerNote,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Entfernt doppelte IDs, das erste Vorkommen bleibt: Die SDK-Zeitleiste kann an einer Seitengrenze ein Ereignis
/// doppelt liefern, und gleiche Keys sind in der Liste nicht zulässig (#130).
List<ChatMessage> _uniqueById(List<ChatMessage> messages) {
  final seen = <String>{};
  return <ChatMessage>[
    for (final m in messages)
      if (seen.add(m.id)) m,
  ];
}

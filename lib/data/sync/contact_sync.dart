import 'dart:async';

import 'package:flutter/foundation.dart' show ValueNotifier, visibleForTesting;

import '../../core/app_log.dart';
import '../../domain/calendar_signal.dart';
import '../../domain/chat.dart' show ThreadKind;
import '../../domain/contact_service.dart';
import '../../domain/contact_store.dart';
import '../../domain/contacts.dart';
import '../../domain/family.dart' show Role;
import '../../domain/member_policy.dart';
import '../../domain/member_policy_buffer.dart';
import '../../domain/member_policy_service.dart';
import '../../domain/moderation.dart';
import '../../domain/permissions.dart';
import '../../domain/server.dart' show MatrixIds;
import '../matrix/matrix_gateway.dart';
import 'send_backoff.dart';

/// Port zur lokalen Blockierliste (`AppSettings.blockedUsers`, E-48): Der Adapter entsteht in `bootstrap.dart`.
abstract class BlockedListPort {
  Set<String> get blocked;

  /// Trägt [ids] ein (Dubletten ignorieren; die Liste kennt eine Obergrenze).
  Future<void> add(Iterable<String> ids);

  /// Nimmt [ids] zurück (Entsperren eines Kontakts); Unbekanntes ändert nichts.
  Future<void> remove(Iterable<String> ids);
}

/// Verbindet die Kontaktliste mit dem **privaten** Raum des Kontos (#119, K2c, E-114), nach dem Muster von
/// `AnniversarySync`, aber **ohne Familienbindung**: Kontakte gehören zum Konto, nicht zur Familie (Konzept §10); sie
/// überstehen einen Familienwechsel und funktionieren auch ohne Familie.
///
/// * eingehend: nur [ContactSignal] (das Gateway lässt sie nur aus dem privaten Raum und vom eigenen Konto zu); streng
///   prüfen ([ContactCodec.decode] mit Absender == eigenes Konto), per [ContactService] zusammenführen;
/// * ausgehend: noch nicht gesendete eigene Datensätze, bei altem Zeitstempel zuvor neu gestempelt;
/// * Blockierliste: aktive `blocked`-Datensätze werden in die lokale Liste eingetragen (nur hinzufügen).
class ContactSync {
  ContactSync({
    required this.gateway,
    required this.service,
    required this.store,
    this.blockedList,
    this.memberPolicies,
    this.retryInterval = const Duration(seconds: 60),
    DateTime Function()? clock,
    Duration backoffBase = const Duration(seconds: 5),
    Duration backoffMax = const Duration(seconds: 60),
  }) : _backoff = SendBackoff(clock: clock, base: backoffBase, max: backoffMax),
       _buffer = MemberPolicyBuffer(clock: clock),
       _resender = MemberPolicyResender(clock: clock);

  final MatrixGateway gateway;
  final ContactService service;
  final ContactStore store;
  final BlockedListPort? blockedList;

  /// Sperre durch Moderatoren (K5); `null` ⇒ Verhalten wie bisher (keine Sperre, nichts wird gesendet oder angenommen).
  final MemberPolicyService? memberPolicies;
  final Duration retryInterval;
  final SendBackoff _backoff;

  /// Wird nach jeder Änderung des lokalen Bestands aufgerufen.
  void Function()? onChanged;

  /// Zähler, der nach jeder inhaltlichen Änderung (lokal, Abgleich, Empfang, Richtlinie, Blockierliste) steigt: Die
  /// Oberfläche hört darauf (K3b-1). Wird nie freigegeben, weil [start] wiederholbar ist.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  void _bump() => revision.value++;

  /// Verworfene (ungültige) Ereignisse.
  int rejected = 0;

  /// Verworfene Sperren der Moderatoren (nur Zähler, nie Kennungen oder Inhalte im Log).
  int rejectedMemberPolicies = 0;

  // Sperre durch Moderatoren (K5): Puffer der nicht entscheidbaren Ereignisse, Drosselung der Wiederholung, Stand für die
  // synchronen Leser der Oberfläche (Wert des letzten Aufbaus der Richtlinie).
  final MemberPolicyBuffer _buffer;
  final MemberPolicyResender _resender;
  Timer? _resendTimer;
  bool _moderatorLocked = false;
  Set<String> _memberBlocked = const <String>{};
  String? _lastFamilyKey;
  Future<void> _memberQueue = Future<void>.value();

  /// Gilt gerade eine Sperre durch Moderatoren für dieses Konto (Wert aus dem letzten Aufbau der Richtlinie)?
  bool get moderatorLocked => _moderatorLocked;

  /// Ist [userId] in der aktuellen Familie von einem Moderator gesperrt (letzter Aufbau der Richtlinie)?
  bool memberContactsBlocked(String userId) => _memberBlocked.contains(userId);

  /// Alle gesperrten Mitglieder der aktuellen Familie (letzter Aufbau der Richtlinie; für die Änderungserkennung der Oberfläche).
  Set<String> get memberBlockedTargets => _memberBlocked;

  /// Verfallene gepufferte Sperren (Zähler).
  int get expiredMemberPolicies => _buffer.expired;

  StreamSubscription<CalendarSignal>? _sub;
  Timer? _timer;
  Timer? _debounce;
  bool _publishing = false;
  bool _again = false;
  bool _listening = false;
  bool _disposed = false;

  // Richtlinie fürs Gateway (K3a-1): ein einziger Lauf, Anstöße während des Laufs werden zusammengefasst; jeder Lauf liest
  // den **aktuellen** Bestand, ein älterer Aufbau kann so nie nach einem neueren im Gateway landen.
  bool _policyRunning = false;
  bool _policyAgain = false;
  Future<void> _policyDone = Future<void>.value();
  Set<String> _lastLocalBlocked = const <String>{};

  // Abgleich `outgoing` → `accepted` (K3a-2b): ein Lauf, Anstöße fassen zusammen.
  bool _reconciling = false;
  bool _reconcileAgain = false;
  Future<void> _reconcileDone = Future<void>.value();
  Object? _lastState;

  String get _me => service.myUserId;

  @visibleForTesting
  SendBackoff get backoff => _backoff;

  Future<void> _queue = Future<void>.value();

  void _enqueue(CalendarSignal s) {
    _queue = _queue.then((_) => _onSignal(s)).catchError((Object e) {
      AppLog.e('contacts', 'Signal konnte nicht verarbeitet werden', e);
    });
  }

  /// Wartet, bis alle bisher eingegangenen Signale verarbeitet sind (Schließen, Tests).
  Future<void> idle() async {
    await _queue;
    await _policyDone;
    await _reconcileDone;
  }

  /// Rückruf des Dienstes bei jeder inhaltlichen Änderung: Richtlinie neu bauen und den Abgleich prüfen.
  void _onServiceChanged() {
    _schedulePolicy();
    _scheduleReconcile();
    _bump();
  }

  void _scheduleReconcile() {
    if (_disposed) return;
    if (_reconciling) {
      _reconcileAgain = true;
      return;
    }
    _reconciling = true;
    _reconcileDone = _reconcile();
  }

  /// Setzt `outgoing` auf `accepted`, sobald das Gegenüber **positiv beigetreten** ist (Kontakt-Thread ohne `pending`,
  /// K3a-2a): auch wenn die Gegenseite den Raum zuerst angelegt hat und wir ihn per Auto-Annahme betreten haben
  /// (gegenseitiges Hinzufügen). Ein lokal Blockierter wird nie `accepted`. Abgelehnt/verlassen ⇒ kein Thread ⇒ nie.
  Future<void> _reconcile() async {
    try {
      do {
        _reconcileAgain = false;
        if (_disposed) return;
        final outgoing = <Contact>[
          for (final c in await service.contacts())
            if (c.state == ContactState.outgoing) c,
        ];
        if (_disposed) return;
        final blocked = blockedList?.blocked ?? const <String>{};
        for (final c in outgoing) {
          if (blocked.contains(c.id)) continue;
          String? room;
          for (final t in gateway.threads) {
            if (t.kind == ThreadKind.contact && t.peerId == c.id && !t.pending) {
              room = t.id;
              break;
            }
          }
          if (room == null) continue;
          try {
            await service.markAccepted(c.id, room: room);
            if (_disposed) return;
            kick();
          } on ContactException {
            // Zwischenzeitlich geändert (entfernt, blockiert, schon bestätigt): der nächste Lauf entscheidet neu.
          }
        }
      } while (_reconcileAgain);
    } catch (e) {
      AppLog.e('contacts', 'Abgleich der Kontakte gescheitert', e);
    } finally {
      _reconciling = false;
    }
  }

  /// Plant den Aufbau der Richtlinie (läuft nie parallel; wirft nie).
  void _schedulePolicy() {
    if (_disposed) return;
    if (_policyRunning) {
      _policyAgain = true;
      return;
    }
    _policyRunning = true;
    _policyDone = _pushPolicy();
  }

  /// Schiebt die Richtlinie jetzt und wartet, bis der Lauf (samt zwischenzeitlich angemeldeter Anstöße) fertig ist. Der
  /// Controller ruft das nach `addAccepted`/`addOutgoing` auf, bevor er das Gateway braucht (Datensatz **vor** Raum).
  Future<void> pushPolicyNow() async {
    _schedulePolicy();
    await _policyDone;
  }

  Future<void> _pushPolicy() async {
    try {
      do {
        _policyAgain = false;
        final local = blockedList?.blocked ?? const <String>{};
        _lastLocalBlocked = <String>{...local};
        final records = await store.all();
        final family = gateway.family;
        final mp = memberPolicies;
        final locked = mp != null && await mp.locked(knowledge: _knowledge(), family: family, me: _me);
        _memberBlocked = mp != null && family != null ? await mp.blockedTargets(family.roomId) : const <String>{};
        final policy = ContactPolicy.of(records, localBlocked: local, moderatorLocked: locked);
        _moderatorLocked = locked;
        if (_disposed) break;
        gateway.setContactPolicy(policy);
        _scheduleReconcile();
        _bump();
      } while (_policyAgain);
    } catch (e) {
      AppLog.e('contacts', 'Kontaktrichtlinie konnte nicht aufgebaut werden', e);
    } finally {
      _policyRunning = false;
    }
  }

  void start() {
    _disposed = false;
    service.onChanged = _onServiceChanged;
    _sub ??= gateway.calendarSignals.listen(_enqueue);
    _timer ??= Timer.periodic(retryInterval, (_) => kick());
    _backoff.changed(_gatewayState());
    if (!_listening) {
      _listening = true; // start() darf mehrfach laufen: genau ein Zuhörer
      gateway.addListener(_onGatewayChanged);
    }
    reconcileBlocked().ignore();
    _lastFamilyKey = _familyKey();
    _schedulePolicy();
    _scheduleReconcile();
    _resender.trigger(); // einmal je Sitzungsstart (D10)
    _armResend();
    kick();
  }

  FamilyKnowledge _knowledge() => gateway.family != null
      ? FamilyKnowledge.known
      : (gateway.noFamilyConfirmed ? FamilyKnowledge.confirmedNone : FamilyKnowledge.unconfirmed);

  /// Familienstand (D5): Raum, meine Rolle, Moderatoren, Mitgliederzahlen und das Wissen über „keine Familie“. Bewusst
  /// nicht [_gatewayState]: dessen Änderung hebt das Sendefenster des Backoffs auf.
  String _familyKey() {
    final f = gateway.family;
    if (f == null) return 'none:${gateway.noFamilyConfirmed}';
    final mods = <String>[
      for (final m in f.joined)
        if (m.role == Role.moderator) m.userId,
    ]..sort();
    return '${f.roomId}|${Permissions.roleOf(f, _me)?.name}|${mods.join(',')}|${f.members.length}|${f.joined.length}';
  }

  Future<T> _memberSerial<T>(Future<T> Function() op) {
    final next = _memberQueue.then((_) => op());
    _memberQueue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Entscheidet ein Ereignis der Sperre endgültig; zurückgestellte kommen in den Puffer.
  Future<void> _applyMemberPolicy(String sender, MemberPolicy policy, String roomId) async {
    final mp = memberPolicies;
    if (mp == null) return;
    final verdict = await mp.apply(incoming: policy, sender: sender, signalRoomId: roomId, family: gateway.family);
    switch (verdict) {
      case MemberPolicyVerdict.apply:
        _schedulePolicy();
        _bump();
        onChanged?.call();
      case MemberPolicyVerdict.deferred:
        _buffer.add(sender: sender, policy: policy, roomId: roomId);
      case MemberPolicyVerdict.stale:
        break;
      case MemberPolicyVerdict.notModerator:
      case MemberPolicyVerdict.badTarget:
      case MemberPolicyVerdict.badSender:
      case MemberPolicyVerdict.badVersion:
      case MemberPolicyVerdict.otherFamily:
      case MemberPolicyVerdict.limit:
        rejectedMemberPolicies++;
        AppLog.w('contacts', 'Sperre verworfen (${verdict.name})');
    }
  }

  /// Bewertet den Puffer neu (Änderung des Familienstands).
  Future<void> _reevaluateMemberPolicies() async {
    for (final e in _buffer.reevaluate(gateway.family)) {
      await _applyMemberPolicy(e.sender, e.policy, e.roomId);
    }
  }

  void _armResend() {
    if (_disposed || memberPolicies == null) return;
    final at = _resender.dueAt;
    if (at == null || _resendTimer != null) return;
    final wait = _resender.due ? retryInterval : MemberPolicyLimits.resendCoalesce;
    _resendTimer = Timer(wait, () {
      _resendTimer = null;
      runResend().ignore();
    });
  }

  /// Sendet erneut, was dieses Konto selbst gesperrt hat (D10): ein Lauf, je Ziel höchstens ein Ereignis je Stunde, mit
  /// frischem `ts` und unveränderter `ver`; nur solange ich Moderator bin. Fehler lassen das Ziel vorgemerkt.
  Future<void> runResend() => _memberSerial(() async {
    final mp = memberPolicies;
    if (_disposed || mp == null || !_resender.due) {
      _armResend();
      return;
    }
    final family = gateway.family;
    if (family == null || !_canPublish || _backoff.blocked) {
      _armResend();
      return;
    }
    try {
      final byTarget = <String, MemberPolicy>{
        for (final p in await mp.resendable(me: _me, family: family)) p.userId: p,
      };
      for (final t in _resender.plan(byTarget.keys)) {
        if (_disposed || !_canPublish) break;
        final fresh = mp.restamp(byTarget[t]!);
        try {
          await gateway.publishMemberPolicy(fresh);
        } on GatewayException catch (err) {
          AppLog.w('contacts', 'Wiederholung der Sperre verschoben (${err.error.name})');
          _backoff.failure();
          break;
        }
        if (_disposed) return; // die Ablage gehört dem Gerät, sie kann schon dem nächsten Konto dienen (#757)
        await mp.applyLocal(family.roomId, fresh);
        _resender.sent(t);
        _backoff.success();
      }
    } catch (e) {
      AppLog.e('contacts', 'Wiederholung der Sperre gescheitert (${e.runtimeType})', null);
      _backoff.failure();
    }
    _armResend();
  });

  /// Sperrt oder erlaubt Kontakte außerhalb der Familie für [target] (nur Moderatoren, nie für sich oder einen Moderator).
  /// Senden zuerst, Ablage nach Erfolg; bei Fehler keine lokale Änderung, kein Warteschlangen-Eintrag. `stale`, wenn
  /// inzwischen eine neuere Fassung gespeichert ist.
  Future<void> setMemberContacts(String target, {required bool blocked}) => _memberSerial(() async {
    _requireOpen();
    final mp = memberPolicies;
    final family = gateway.family;
    if (!MatrixIds.isUserId(target)) throw const ContactException(ContactError.invalid);
    if (mp == null || !MemberPolicyRules.canSet(family, target, _me)) throw const ContactException(ContactError.notAllowed);
    final current = await mp.stored(family!.roomId, target);
    if (current != null && current.blocked == blocked) return; // schon so gesetzt (Doppeltipp): kein weiteres Ereignis
    final record = await mp.next(roomId: family.roomId, me: _me, target: target, blocked: blocked);
    _requireOpen();
    await gateway.publishMemberPolicy(record);
    _requireOpen();
    if (!await mp.applyLocal(family.roomId, record)) throw const ContactException(ContactError.stale);
    _schedulePolicy();
    await _policyDone;
    _bump();
  });

  /// Nach dem Schließen weder senden noch schreiben: Gateway und Ablage können schon dem nächsten Konto dienen (#757).
  void _requireOpen() {
    if (_disposed) throw const ContactException(ContactError.notAllowed);
  }

  Object _gatewayState() => (gateway.session, gateway.userId, gateway.server, gateway.initialSyncDone);

  /// Im Wartefenster nach einem Sendefehler löst eine Meldung des Gateways keinen neuen Versuch aus.
  void _onGatewayChanged() {
    final state = _gatewayState();
    // Sitzung, Konto oder lokale Blockierliste haben sich geändert: Richtlinie neu bauen (nach Abmelden setzt das Gateway
    // sie zurück; ein lokal Blockierter erreicht sie sonst erst mit der nächsten Datensatzänderung).
    final list = blockedList?.blocked ?? const <String>{};
    if (state != _lastState || list.length != _lastLocalBlocked.length || !list.containsAll(_lastLocalBlocked)) {
      _lastState = state;
      _schedulePolicy();
    }
    final familyKey = _familyKey();
    if (familyKey != _lastFamilyKey) {
      final oldRoom = _lastFamilyKey?.split('|').first;
      _lastFamilyKey = familyKey;
      if (oldRoom != null && oldRoom != familyKey.split('|').first) _resender.reset();
      _schedulePolicy();
      _queue = _queue.then((_) => _reevaluateMemberPolicies()).catchError((Object e) {
        AppLog.e('contacts', 'Sperren konnten nicht neu bewertet werden (${e.runtimeType})', null);
      });
    }
    _scheduleReconcile();
    final changed = _backoff.changed(state);
    if (!changed && _backoff.blocked) return;
    kick();
  }

  void dispose() {
    _disposed = true;
    if (service.onChanged == _onServiceChanged) service.onChanged = null;
    try {
      gateway.setContactPolicy(ContactPolicy.off);
    } catch (e) {
      // Ein bereits zerstörtes Gateway nimmt nichts mehr an; das ist hier gewollt und ohne Folgen.
      AppLog.w('contacts', 'Richtlinie beim Beenden nicht zurückgesetzt (${e.runtimeType})');
    }
    _sub?.cancel().ignore();
    _timer?.cancel();
    _debounce?.cancel();
    _resendTimer?.cancel();
    _resendTimer = null;
    if (_listening) {
      _listening = false;
      gateway.removeListener(_onGatewayChanged);
    }
  }

  void kick() {
    if (_disposed) return; // nach dispose entsteht kein neuer Timer mehr
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () => publishPending().ignore());
  }

  /// Merkt alle eigenen (nicht gelöschten) Datensätze erneut zum Senden vor (Resync, z. B. für ein neues Gerät).
  Future<void> resync() async {
    await store.requeueAll();
    kick();
  }

  /// Nur für Tests: verarbeitet ein Signal unmittelbar (ohne Gateway-Strom).
  @visibleForTesting
  Future<void> debugDeliver(CalendarSignal s) => _onSignal(s);

  Future<void> _onSignal(CalendarSignal s) async {
    if (s is MemberPolicySignal) {
      try {
        final policy = MemberPolicyCodec.decode(s.content, sender: s.sender, serverTime: s.timestamp);
        if (policy == null) {
          rejectedMemberPolicies++;
          AppLog.w('contacts', 'Ungültige Sperre verworfen');
          return;
        }
        await _applyMemberPolicy(s.sender, policy, s.roomId);
      } catch (e) {
        AppLog.e('contacts', 'Sperre konnte nicht verarbeitet werden', e);
      }
      return;
    }
    if (s is MemberJoinedSignal) {
      if (memberPolicies != null) {
        _resender.trigger(); // neues Mitglied: ein Lauf, zusammengefasst (D10)
        _armResend();
      }
      return;
    }
    if (s is! ContactSignal) return;
    try {
      final record = ContactCodec.decode(s.content, sender: s.sender, me: _me, serverTime: s.timestamp);
      if (record == null) {
        rejected++;
        AppLog.w('contacts', 'Ungültiger Kontaktdatensatz verworfen');
        return;
      }
      // Vorzustand vor dem Zusammenführen: nur die Löschmarke eines **blockierten** Kontakts gibt die lokale Liste frei.
      final prior = record is Contact ? await service.contact(record.id) : null;
      if (await service.applyIncoming(record)) {
        onChanged?.call();
        if (record is Contact && record.deleted && prior != null && !prior.deleted && prior.state == ContactState.blocked) {
          await forgetBlocked(record.id);
        }
        await reconcileBlocked();
      }
    } catch (e) {
      AppLog.e('contacts', 'Kontaktdatensatz konnte nicht verarbeitet werden', e);
    }
  }

  /// Trägt alle aktiven `blocked`-Datensätze in die lokale Blockierliste ein: nur hinzufügen (nie entfernen, die Liste
  /// kann auch lokal blockierte Mitglieder enthalten, E-48), nach Kennung sortiert, höchstens bis zur Obergrenze der Liste.
  /// Das stellt die bei einem Familienwechsel gelöschte Liste wieder her.
  Future<void> reconcileBlocked() => _blockedSerial(() async {
        final port = blockedList;
        if (port == null) return;
        try {
          // Die Datensätze werden **unmittelbar vor** dem Eintragen gelesen (und nur, was jetzt noch `blocked` ist, wird
          // eingetragen): ein vor dem Entsperren begonnener Lauf kann die Kennung nicht wieder eintragen.
          final contacts = await service.contacts();
          final current = port.blocked;
          final missing = <String>[
            for (final c in contacts)
              if (c.state == ContactState.blocked && !current.contains(c.id)) c.id,
          ]..sort();
          final room = BlockedUsers.maxEntries - current.length;
          if (missing.isEmpty || room <= 0) return;
          await port.add(missing.take(room));
          _bump();
        } catch (e) {
          AppLog.e('contacts', 'Blockierliste konnte nicht abgeglichen werden', e);
        }
      });

  // `reconcileBlocked` und `forgetBlocked` laufen nacheinander, in der Reihenfolge des Eintreffens.
  Future<void> _blockedQueue = Future<void>.value();

  Future<T> _blockedSerial<T>(Future<T> Function() op) {
    final next = _blockedQueue.then((_) => op());
    _blockedQueue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Ist die Kennung in der lokalen Blockierliste (E-48)?
  bool isLocallyBlocked(String id) => blockedList?.blocked.contains(id) ?? false;

  /// Nimmt die Kennung aus der lokalen Blockierliste (Entsperren eines Kontakts). Familienmitglieder bleiben blockiert
  /// (E-48: lokal blockierte Mitglieder gehören nicht zu den Kontakten). `true`, wenn die Kennung entfernt wurde.
  Future<bool> forgetBlocked(String id) => _blockedSerial(() async {
        final port = blockedList;
        if (port == null || !port.blocked.contains(id) || gateway.family?.member(id) != null) return false;
        try {
          await port.remove(<String>[id]);
        } catch (e) {
          AppLog.e('contacts', 'Blockierliste konnte nicht bereinigt werden', e);
          return false;
        }
        _schedulePolicy();
        _bump();
        return true;
      });

  /// Blockiert eine Person **nur lokal** (#119, K4-4): Eintrag in der lokalen Blockierliste, **kein** Kontakt-Datensatz. Der Weg
  /// für Familienmitglieder (die nie einen Kontakt-Datensatz bekommen) und gilt app-weit. Reihenfolge: ungültige Kennung ⇒
  /// `invalid`; keine Liste ⇒ `notAllowed` (kein stilles Gelingen); schon enthalten ⇒ Erfolg ohne Wirkung; Liste voll ⇒ `limit`;
  /// Eintragen (Fehler werden durchgereicht: es ist eine Nutzeraktion); danach Kontrolle, sonst `notAllowed`.
  Future<void> blockLocal(String id) => _blockedSerial(() async {
        if (!MatrixIds.isUserId(id)) throw const ContactException(ContactError.invalid);
        final port = blockedList;
        if (port == null) throw const ContactException(ContactError.notAllowed);
        final current = port.blocked;
        if (current.contains(id)) return;
        if (current.length >= BlockedUsers.maxEntries) throw const ContactException(ContactError.limit);
        try {
          await port.add(<String>[id]);
        } catch (e) {
          AppLog.e('contacts', 'Blockierliste konnte nicht erweitert werden (${e.runtimeType})', null);
          rethrow;
        }
        if (!port.blocked.contains(id)) throw const ContactException(ContactError.notAllowed);
        _schedulePolicy();
        _bump();
      });

  bool get _canPublish => gateway.session == SessionState.ready && gateway.initialSyncDone;

  /// Sendet alle noch nicht gesendeten eigenen Datensätze. Läuft nie parallel. Unerwartete Fehler werden protokolliert
  /// und zählen als Fehlversuch.
  Future<void> publishPending() async {
    if (_publishing) {
      _again = true;
      return;
    }
    _publishing = true;
    try {
      do {
        _again = false;
        if (!_canPublish) break;
        final records = await store.pending()
          ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
        for (final r in records) {
          // Nach dem Schließen gehören Ablage und Sitzung womöglich schon dem nächsten Konto (#757).
          if (_disposed || !_canPublish) return;
          try {
            // Ein lange wartender Datensatz würde beim Empfänger wegen des Zeitstempels verworfen: neu stempeln.
            final fresh = await service.restamp(r.kind, r.id, expectedVersion: r.version, expectedDeleted: r.deleted);
            if (fresh == null) continue; // zwischenzeitlich geändert: der nächste Durchlauf nimmt den neuen Stand
            await gateway.publishContactRecord(fresh);
            if (_disposed) return;
            await store.markPublished(fresh.kind, fresh.id, fresh.version);
          } on GatewayException catch (err) {
            if (err.error == GatewayError.invalidInput) {
              if (_disposed) return;
              AppLog.w('contacts', 'Datensatz nicht sendbar, Warteschlange bereinigt');
              await store.markPublished(r.kind, r.id, r.version);
              continue;
            }
            AppLog.w('contacts', 'Senden verschoben (${err.error.name})');
            _backoff.failure();
            return;
          }
        }
        _backoff.success();
      } while (_again);
    } catch (e) {
      AppLog.e('contacts', 'Sendedurchlauf gescheitert', e);
      _backoff.failure();
    } finally {
      _publishing = false;
    }
  }
}

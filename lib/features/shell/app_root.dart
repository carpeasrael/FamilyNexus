import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../core/app_log.dart';
import '../../data/matrix/matrix_gateway.dart';
import '../../data/platform/oauth_redirect.dart';
import '../../domain/invite_link.dart';
import '../../domain/security.dart';
import '../../domain/server.dart';
import '../../l10n/gen/app_localizations.dart';
import '../common/invite_link_text.dart';
import '../contacts/contacts_screen.dart' show ContactsHome;
import '../onboarding/onboarding_screen.dart';
import '../security/verification_dialog.dart';
import 'home_shell.dart';

/// Entscheidet zwischen Einrichtung und Hauptoberfläche.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  StreamSubscription<String>? _linkSub;
  bool _wasReady = false;

  /// Es gab im vorigen Aufbau eine Sitzung: Der Übergang zu „keine Sitzung“ ist das Ende einer Sitzung (#450).
  bool _hadSession = false;

  /// Post-Frame der vollständigen Löschung ist eingeplant (einmal je Übergang, #272).
  bool _resetScheduled = false;

  /// Die schlanke Kontakte-Hülle ohne Familie war im vorigen Aufbau zu sehen (#119, K3c-3).
  bool _wasContactsHome = false;

  /// Das Öffnen der Kontakt-Dienste ohne Familie läuft oder ist versucht (je Anmeldung einmal; ohne Freigabe entsteht nichts).
  bool _contactsOpenTried = false;
  bool _contactsOpening = false;

  /// Öffnet die Kontakt-Dienste des Kontos ohne Familie (#119, K3c-3), damit Einrichtung und Kontakte-Hülle sie finden.
  /// Ohne Freigabe geschieht nichts (keine Ablage, kein Anspruch).
  void _openContactsAccount(AppServices services) {
    if (_contactsOpening || _contactsOpenTried) return;
    _contactsOpening = true;
    services
        .openContactsAccount()
        .catchError((Object e) => AppLog.e('app', 'Kontakt-Dienste konnten nicht geöffnet werden', e))
        .whenComplete(() {
      _contactsOpening = false;
      _contactsOpenTried = true;
      if (mounted) setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    final services = AppScope.read(context);
    _restorePendingInvite(services);
    _linkSub = services.links.links.listen((s) => _handleLink(services, s));
    services.links.initialLink().then((s) {
      if (s != null) _handleLink(services, s);
    }).ignore();
  }

  /// Vor der Anmeldung geöffneter Einladungslink (E-56): nach einem Neustart weiter verwenden,
  /// sofern er noch gültig ist; sonst verwerfen.
  void _restorePendingInvite(AppServices services) {
    final raw = services.settings.settings.pendingInvite;
    if (raw == null || services.pendingInvite.value != null) return;
    final check = InviteLink.check(raw, now: DateTime.now(), ownHost: MatrixIds.serverName(services.gateway.userId ?? ''));
    if (check.ok && services.gateway.family == null) {
      services.pendingInvite.value = check.link;
    } else {
      // Nicht während des Aufbaus benachrichtigen.
      Future<void>.microtask(() => services.settings.update((c) => c.copyWith(pendingInvite: null))).ignore();
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel().ignore();
    super.dispose();
  }

  /// Einladungslink (Deep Link/QR): streng prüfen, nie automatisch handeln – nur vormerken.
  void _handleLink(AppServices services, String raw) {
    // Rücksprung der Anmeldung beim Anbieter (OAuth): gehört dem wartenden OAuthRedirect, keine Einladung.
    if (AppLinkOAuthRedirect.isCallback(raw)) return;
    final l = AppLocalizations.of(context);
    final ownHost = MatrixIds.serverName(services.gateway.userId ?? '');
    final check = InviteLink.check(raw, now: DateTime.now(), ownHost: ownHost);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final problem = check.problem;
    if (problem != null) {
      messenger?.showSnackBar(SnackBar(content: Text(inviteLinkProblemText(l, problem))));
      return;
    }
    final link = check.link!;
    if (services.gateway.family != null) {
      messenger?.showSnackBar(SnackBar(content: Text(l.joinAlreadyInFamily)));
      return;
    }
    // Vormerken (auch über einen Neustart hinweg); gehandelt wird erst nach Bestätigung.
    services.settings.update((c) => c.copyWith(pendingInvite: check.raw)).ignore();
    services.pendingInvite.value = link;
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[services.settings, services.gateway, services.resetting, services.contactsRevision]),
      builder: (context, _) {
        final session = services.gateway.session == SessionState.ready;
        final sessionEnded = _hadSession && !session;
        _hadSession = session;
        if (session && services.keepAccountData) {
          WidgetsBinding.instance.addPostFrameCallback((_) => services.sessionConfirmed().ignore());
        }
        // Ohne verifiziertes Gerät keine Hauptansicht (Schlüsselsicherung ist Pflicht, SA-1).
        final secure = services.gateway.securityState == SecurityState.ready;
        // Familie direkt gewechselt (#140), ohne Zwischenstand „keine Familie“: Die offenen Dienste gehören noch zur alten.
        // Der Abbau darunter setzt `openFamilyRoom` zurück, danach öffnet die neue Hauptansicht die Dienste für die neue Familie.
        final family = services.gateway.family;
        final open = services.openFamilyRoom;
        final familyChanged = open != null && family != null && open != family.roomId;
        final ready = services.settings.settings.onboardingDone && session && family != null && secure && !familyChanged;
        // Ohne Familie nur nach der ausdrücklichen Wahl „nur Kontakte“ (#119, K3c-3): Die Familie gewinnt immer, ohne
        // freigeschaltete Kontakte (`services.contacts == null`) gibt es die Hülle nicht.
        final contactsOnlyWanted = !ready && services.settings.settings.onboardingDone && session && secure && family == null && services.settings.settings.contactsOnly;
        final readyContactsOnly = contactsOnlyWanted && services.contacts != null;
        // Familie da: die Wahl „nur Kontakte“ ist erledigt (sonst käme sie nach einem späteren Austritt ungefragt zurück).
        if (family != null && services.settings.settings.contactsOnly) {
          Future<void>.microtask(() => services.settings.update((c) => c.copyWith(contactsOnly: false))).ignore();
        }
        if (!(session && secure && family == null)) _contactsOpenTried = false;
        // Nur wenn feststeht, dass es keine Familie gibt (erster Abgleich fertig) oder die Person „nur Kontakte“ gewählt hat:
        // Der Anspruch auf die lokalen Daten für ein Konto ohne Familie darf die Daten einer Familie nie vorzeitig entfernen.
        final noFamilyKnown = services.gateway.initialSyncDone || services.settings.settings.contactsOnly;
        if (session && secure && family == null && noFamilyKnown && services.contacts == null && !_contactsOpenTried) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _openContactsAccount(services);
          });
        }
        if (contactsOnlyWanted && !readyContactsOnly && !_contactsOpenTried) {
          // Beim Start wird gerade geprüft, ob die Kontakt-Dienste öffnen: neutral laden statt kurz die Einrichtung zu zeigen.
          return Scaffold(body: Center(child: Semantics(label: AppLocalizations.of(context).loading, child: const CircularProgressIndicator())));
        }
        if (session && services.settings.settings.onboardingDone && services.gateway.securityState == SecurityState.unknown) {
          return Scaffold(body: Center(child: Semantics(label: AppLocalizations.of(context).loading, child: const CircularProgressIndicator())));
        }
        // Vollständige lokale Löschung (#272): „Alle lokalen Daten löschen“ oder Konto gelöscht. Bis zum
        // Neustart neutral laden, keine Einrichtung (sie prüfte sofort den Standard-Anbieter).
        if (services.resetting.value || (!session && services.accountDeletionPending)) {
          _wasReady = false;
          if (!_resetScheduled) {
            _resetScheduled = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
              // Konto gelöscht: auch die lokalen Daten des Kontos entfernen (wie „Alle lokalen Daten löschen“).
              if (services.accountDeletionPending) {
                services.accountDeletionPending = false;
                final f = services.onFullReset?.call();
                // Bleibt der Baum (kein Neustart), danach wie gewohnt weiter aufbauen.
                (f ?? Future<void>.value()).whenComplete(() {
                  _resetScheduled = false;
                  if (mounted) setState(() {});
                }).ignore();
              }
            });
          }
          return Scaffold(body: Center(child: Semantics(label: AppLocalizations.of(context).loading, child: const CircularProgressIndicator())));
        }
        if (!ready) {
          // Nicht bereit: Synchronisation stoppen. Geplante Erinnerungen werden nur bei Abmeldung
          // entfernt, nicht bei vorübergehenden Zuständen (z. B. Kaltstart offline).
          final lostReady = _wasReady;
          final lostContactsHome = _wasContactsHome && !readyContactsOnly;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            services.closeCalendar(cancelReminders: !session && !services.keepAccountData);
            if (!session) services.closeContacts(); // Abmelden: Kontakt-Dienste vor dem Löschen der lokalen Daten
            // Sitzung beendet (Abmelden, Konto wechseln, auf einem anderen Gerät entfernt): Familiendaten vom Gerät.
            if (!session && !services.accountDeletionPending) {
              services.wipeAccountData().catchError((Object e) => AppLog.e('app', 'Lokale Familiendaten nicht gelöscht', e)).ignore();
              // Nur beim Ende einer Sitzung, nie in der Einrichtung vor der Anmeldung (E-56, #450).
              if (sessionEnded && !services.keepAccountData) {
                services.forgetPendingInvite().catchError((Object e) => AppLog.e('app', 'Vorgemerkter Link nicht entfernt', e)).ignore();
              }
            }
            // Beim Verlassen der Hauptansicht geöffnete Seiten (z. B. Einstellungen) schließen, sonst
            // blieben sie über der Einrichtung stehen. Dialoge der Einrichtung bleiben unberührt.
            if ((lostReady || lostContactsHome) && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            if (familyChanged && mounted) setState(() {});
          });
        } else if (_wasContactsHome) {
          // Von der Kontakte-Hülle zur Hauptansicht (Familie gewonnen): Seiten der Hülle schließen.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
          });
        }
        _wasReady = ready;
        _wasContactsHome = readyContactsOnly;
        return VerificationListener(child: ready ? const HomeShell() : (readyContactsOnly ? const ContactsHome() : const OnboardingScreen()));
      },
    );
  }
}

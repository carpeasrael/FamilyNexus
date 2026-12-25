import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/platform_info.dart';
import '../../domain/contacts.dart' show ContactFlags;
import '../../domain/data_inventory.dart';
import '../../domain/privacy_policy_links.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ui/layout/adaptive.dart';
import '../../ui/widgets/glass.dart';
import 'data_report.dart';

/// Plattform für den Datenschutztext (#160): Schlüsselspeicher, Berechtigungen und Backups unterscheiden sich.
enum PrivacyPlatform {
  android(KeyStoreKind.androidKeystore),
  ios(KeyStoreKind.appleKeychain),
  macos(KeyStoreKind.appleKeychain),
  windows(KeyStoreKind.windowsCredentialManager),
  linux(KeyStoreKind.linuxSecretService),
  linuxFlatpak(KeyStoreKind.linuxFlatpakPortal),
  web(KeyStoreKind.browserVault);

  const PrivacyPlatform(this.keyStore);

  final KeyStoreKind keyStore;

  bool get isWeb => this == web;

  /// Verschlüsselung der lokalen Datenbank: im Browser SQLite3MultipleCiphers (E-53), sonst SQLCipher (#225).
  String get dbCipher => isWeb ? 'SQLite3MultipleCiphers' : 'SQLCipher';
  bool get isDesktopLinuxOrWindows =>
      this == windows || this == linux || this == linuxFlatpak;

  /// Die Plattform, auf der die App läuft; Erkennung wie bei „Speicherorte“ (E-50, [PlatformInfo]).
  static PrivacyPlatform get current {
    if (PlatformInfo.isWeb) return web;
    if (PlatformInfo.isAndroid) return android;
    if (PlatformInfo.isIOS) return ios;
    if (PlatformInfo.isMacOS) return macos;
    if (PlatformInfo.isWindows) return windows;
    return PlatformInfo.detectFlatpak() ? linuxFlatpak : linux;
  }
}

/// Abschnitt 6 „Berechtigungen“ aus Bausteinen je Plattform (#160).
String privacyPermissions(AppLocalizations l, PrivacyPlatform p) {
  if (p.isWeb) return l.privacy6BodyWeb;
  final items = <String>[
    l.privacy6Net,
    if (p == PrivacyPlatform.android) l.privacy6NotifAndroid,
    if (p == PrivacyPlatform.ios || p == PrivacyPlatform.macos)
      l.privacy6NotifApple,
    if (!p.isDesktopLinuxOrWindows || p == PrivacyPlatform.windows)
      l.privacy6Lock,
  ];
  return '${items.join(', ')}. ${p.isDesktopLinuxOrWindows ? '${l.privacy6DesktopNote} ' : ''}${l.privacy6Tail}';
}

/// Abschnitt 7 „Sicherung und Löschung“: Backup-Satz je Plattform, Rest gemeinsam (#160).
String privacyBackup(AppLocalizations l, PrivacyPlatform p) {
  final first = switch (p) {
    PrivacyPlatform.android => l.privacy7BackupAndroid,
    PrivacyPlatform.ios => l.privacy7BackupIos,
    PrivacyPlatform.macos => l.privacy7BackupMacos,
    _ => l.privacy7BackupOther,
  };
  // Im Browser gibt es keine Erinnerungen (E-53, #225).
  // #685: Schlüsselsicherung beim Anbieter direkt nach dem Backup-Satz; Save, Wipe und Rest bleiben in dieser Folge (#225).
  return '$first ${l.privacy7KeyBackup} ${l.privacy7Save} ${p.isWeb ? l.privacy7WipeWeb : l.privacy7Wipe} ${l.privacy7Rest} ${l.privacy7Logout}';
}

/// Die Abschnitte der Datenschutzerklärung. Im Browser gibt es keine Erinnerungen und keine
/// Berechtigungen dafür (E-53, #145): Abschnitt 5 entfällt, Abschnitt 13 kommt hinzu. Schlüsselspeicher,
/// Berechtigungen und Backup-Aussage folgen [platform] (#160). [platform] ist ein Parameter, weil `kIsWeb`
/// im Test konstant false ist.
///
/// Kontakte (#119, K6, E-114): [contactsEnabled] (Standard [ContactFlags.enabled], seit der Freigabe an) hängt die Sektion „Kontakte und Gruppen“
/// an und ersetzt Abschnitt „Melden und Blockieren“ durch die Fassung, in der Blockierungen auch im privaten Raum liegen. Ohne
/// den Bereich bleibt die Erklärung bis auf Abschnitt 7 wortgleich wie vor K6 (`privacy11Body`: „nur auf diesem Gerät“ stimmt
/// dann); `privacy7Logout` nennt Kontakte auch dann, weil die App sie beim Abmelden immer entfernt (#685).
List<(String, String)> privacySections(
  AppLocalizations l, {
  required PrivacyPlatform platform,
  bool contactsEnabled = ContactFlags.enabled,
}) => <(String, String)>[
  (l.privacy1Title, l.privacy1Body),
  (
    l.privacy2Title,
    l.privacy2Body(DataReport.keyStoreText(l, platform.keyStore), platform.dbCipher),
  ),
  (l.privacy3Title, l.privacy3Body),
  (l.privacy4Title, l.privacy4Body),
  if (!platform.isWeb) (l.privacy5Title, l.privacy5Body),
  (l.privacy6Title, privacyPermissions(l, platform)),
  (l.privacy7Title, privacyBackup(l, platform)),
  (l.privacy8Title, l.privacy8Body),
  (l.privacy9Title, l.privacy9Body),
  // #635: „Deine Rechte“ verweist auf den direkt folgenden Abschnitt „Herausgeber und Kontakt“.
  (l.privacyPublisherTitle, l.privacyPublisherBody),
  (l.privacyLegalTitle, l.privacyLegalBody),
  (l.privacy10Title, l.privacy10Body),
  (l.privacy11Title, contactsEnabled ? l.privacy11BodyContacts : l.privacy11Body),
  (l.privacy12Title, l.privacy12Body),
  if (contactsEnabled) (l.privacyContactsTitle, l.privacyContactsBody),
  if (platform.isWeb) (l.privacy13Title, l.privacy13Body),
];

/// Datenschutzerklärung (de/en aus den ARB-Dateien). Der Text ist eine Zusammenfassung; die letzte Karte verlinkt die
/// vollständige Erklärung auf der Website ([PrivacyPolicyLinks], #635) und öffnet sie extern im Browser.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sections = privacySections(l, platform: PrivacyPlatform.current);
    final fullPolicy = PrivacyPolicyLinks.forLanguage(Localizations.localeOf(context).languageCode);
    return Scaffold(
      appBar: AppBar(title: Text(l.privacyTitle)),
      body: SafeArea(
        child: ContentWidth(child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            for (final s in sections)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          s.$1,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(s.$2),
                    ],
                  ),
                ),
              ),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l.privacyFullHint),
                  Semantics(
                    link: true,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.open_in_new),
                      title: Text(l.privacyFullTitle),
                      subtitle: Text('${fullPolicy.host}${fullPolicy.path}'),
                      onTap: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final failed = l.privacyFullOpenFailed(fullPolicy.toString());
                        // Extern (nicht in der eingebetteten Ansicht); `false`, wenn sich kein Browser starten ließ.
                        if (!await AppScope.read(context).browser.open(fullPolicy)) {
                          messenger.showSnackBar(SnackBar(content: Text(failed)));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        )),
      ),
    );
  }
}

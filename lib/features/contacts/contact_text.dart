import '../../domain/chat.dart' show GroupSendLock;
import '../../l10n/gen/app_localizations.dart';

/// Texte von Fremden (Name, Kennung) mit Unicode-Isolierung anzeigen (First-Strong-Isolate bis Pop-Directional-Isolate):
/// Eine Kennung oder ein Name mit Zeichen anderer Schreibrichtung kann so den umgebenden Text nicht umordnen
/// (#119, K3b-1).
String isolateText(String s) => '\u2068$s\u2069';

/// Der Grund, warum das Senden in einer Gruppe gesperrt ist, **in Worten** (#119, K4-4); `null` heißt: keine Sperre. Der
/// Switch hat bewusst keinen `default`: ein neuer Grund muss hier einen Text bekommen.
String? groupLockText(AppLocalizations l, GroupSendLock lock) => switch (lock) {
      GroupSendLock.keiner => null,
      GroupSendLock.zuGross => l.chatGroupLockTooBig,
      GroupSendLock.groesseUnbekannt => l.chatGroupLockSizeUnknown,
      GroupSendLock.unverschluesselt => l.chatGroupLockUnencrypted,
      GroupSendLock.regelGeaendert => l.chatGroupLockRule,
      GroupSendLock.verlaufGeoeffnet => l.chatGroupLockHistory,
      GroupSendLock.keineMitglieder => l.chatGroupLockNoMembers,
      GroupSendLock.wechsel => l.chatGroupLockBusy,
    };

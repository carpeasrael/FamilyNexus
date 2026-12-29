/// Nicht vertrauenswürdige Rohdaten eines empfangenen Ereignisses des Familienraums (Kalender, Einkaufsliste).
/// [sender] ist die vom Server/der Verschlüsselung gelieferte Absenderkennung;
/// [content] wird erst vom `EventCodec` geprüft.
sealed class CalendarSignal {
  const CalendarSignal(this.sender, this.timestamp);
  final String sender;
  final DateTime timestamp;
}

/// Geteilter Termin aus dem Familienraum.
class SharedEventSignal extends CalendarSignal {
  const SharedEventSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Privater Termin aus dem privaten Raum des eigenen Kontos.
class PrivateEventSignal extends CalendarSignal {
  const PrivateEventSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

class RsvpSignal extends CalendarSignal {
  const RsvpSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Ein Mitglied ist der Familie beigetreten (Auslöser für den Resync, E-13).
class MemberJoinedSignal extends CalendarSignal {
  const MemberJoinedSignal(super.sender, super.timestamp);
}

/// Eintrag der gemeinsamen Einkaufsliste aus dem Familienraum (E-40).
class ShoppingSignal extends CalendarSignal {
  const ShoppingSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Aufgabenliste (Definition) aus dem Familienraum (E-51).
class TaskListSignal extends CalendarSignal {
  const TaskListSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Protokolleintrag einer Aufgabenliste (erledigt/zurückgenommen) aus dem Familienraum (E-51).
class TaskLogSignal extends CalendarSignal {
  const TaskLogSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Geburts- oder Gedenktag einer Person (ein Datensatz je Person) aus dem Familienraum (E-104).
class AnniversarySignal extends CalendarSignal {
  const AnniversarySignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Ferien, Urlaub oder Entfernen eines Urlaubs (ein Datensatz je Eintrag) aus dem Familienraum (#604, E-121).
class TimeOffSignal extends CalendarSignal {
  const TimeOffSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Kontaktdatensatz aus dem **privaten** Raum des eigenen Kontos, nur vom eigenen Absender (#119, E-114).
class ContactSignal extends CalendarSignal {
  const ContactSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Kalender-Thema (ein Datensatz je Thema) aus dem Familienraum (E-99).
class EventThemeSignal extends CalendarSignal {
  const EventThemeSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Avatar-Foto (oder Löschmarke) eines Mitglieds aus dem Familienraum (#434, E-111). [eventId] ist die Matrix-ID des
/// Ereignisses; sie gehört zu eigenen Ereignissen und dient dem Aufräumen.
class AvatarPhotoSignal extends CalendarSignal {
  const AvatarPhotoSignal(super.sender, super.timestamp, this.content, {this.eventId = ''});
  final Map<String, Object?> content;
  final String eventId;
}

/// Zurücksetzen eines Avatar-Fotos durch einen Moderator aus dem Familienraum (#434, E-111).
class AvatarResetSignal extends CalendarSignal {
  const AvatarResetSignal(super.sender, super.timestamp, this.content);
  final Map<String, Object?> content;
}

/// Sperre der Kontakte außerhalb der Familie für ein Mitglied, gesendet von einem Moderator (#119, K5, E-114). [roomId]
/// ist die Raum-ID der gescannten Zeitleiste; ob der Absender Moderator ist, prüft `MemberPolicyRules.decide`.
class MemberPolicySignal extends CalendarSignal {
  const MemberPolicySignal(super.sender, super.timestamp, this.content, {required this.roomId});
  final Map<String, Object?> content;
  final String roomId;
}

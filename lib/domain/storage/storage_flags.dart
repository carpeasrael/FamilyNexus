/// Schalter des Familienspeichers (#715 S1, E-74; Lösung #715, 5.7).
library;

/// Schalter des Familienspeichers nach dem Muster von `ContactFlags`.
///
/// Solange [enabled] `false` ist, ist nichts verdrahtet und für Nutzer nichts sichtbar. Freigabe erst, wenn S2 bis S5
/// erledigt sind, die Löschmarken aufgeräumt werden (S4) und die Testvektoren in Chrome mit Release-Build (dart2js
/// `-O4`), in Firefox, in Safari und auf Geräten bestanden sind (Lösung #715, 5.7).
class StorageFlags {
  const StorageFlags._();

  /// `true` schaltet den Familienspeicher frei; bis zur Freigabe-Bedingung oben bleibt der Wert `false`.
  static const bool enabled = false;
}

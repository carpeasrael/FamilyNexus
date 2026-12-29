import 'time_off.dart';

/// Port: lokale, verschlüsselte Ablage von Ferien und Urlaub (#604, E-121).
abstract class TimeOffStore {
  Future<TimeOff?> get(TimeOffKind kind, String owner, String id);

  /// Aktuelle Fassungen aller Einträge (auch Löschmarken und Entfernungen).
  Future<List<TimeOff>> all();

  /// Zahl aller Datensätze (auch Löschmarken): `inSpace` im Schlüsselraum `(kind, owner)`, `ofKind` über alle Besitzer.
  Future<({int inSpace, int ofKind})> counts(TimeOffKind kind, String owner);

  /// Speichert die aktuelle Fassung. [publishedVersion]: dem Server bereits bekannte Version (eingehend: die eigene; neu
  /// angelegt: 0). Ohne Angabe bleibt der bisherige Vermerk.
  Future<void> put(TimeOff entry, {int? publishedVersion});

  Future<List<TimeOff>> pending();

  /// Vermerkt die **gesendete** Fassung. Hat sich `deleted` inzwischen geändert, bleibt der Eintrag wartend: Eine Löschmarke
  /// gleicher Version (Höchstversion) gilt nicht als gesendet, nur weil die lebende Fassung hinausging.
  Future<void> markPublished(TimeOff sent);

  /// Merkt alles erneut zum Senden vor, was [userId] zuletzt bearbeitet hat, auch Löschmarken (Resync für neue Mitglieder).
  Future<void> requeueLastEditedBy(String userId);

  /// Entfernt endgültig alle Daten.
  Future<void> wipe();
}

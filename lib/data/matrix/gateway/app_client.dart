part of '../sdk_matrix_gateway.dart';

/// SDK-Client, der während einer Browser-Anmeldung die beim Start geprüften OAuth-Metadaten festhält
/// (#222). Die OAuth-Erweiterungen des SDK rufen `getAuthMetadata` am Objekt und laden ohne Anmeldung
/// sonst jedes Mal neu; der Server könnte dann nach der Prüfung andere Endpunkte nennen.
class _AppClient extends Client {
  _AppClient(
    super.clientName, {
    required super.database,
    super.httpClient,
    super.supportedLoginTypes,
    super.verificationMethods,
    super.receiptsPublicByDefault,
    super.shareKeysWith,
    super.logLevel,
    super.requestHistoryOnLimitedTimeline,
    super.customImageResizer,
  });

  /// Gesetzt nur zwischen geprüftem Start und Abschluss/Abbruch der Browser-Anmeldung.
  GetAuthMetadataResponse? pinnedAuthMetadata;

  /// Die Sitzung dieses Objekts ist beendet (Abmelden, Kontolöschung, Ende durch den Server, Schließen). Jede Sitzung hat
  /// ihren eigenen Client (#757): Ein beendeter sendet und speichert nichts mehr, das Gateway verwendet ihn nicht wieder.
  bool sessionEnded = false;

  /// Der Nutzer hat das Abmelden oder Löschen des Kontos ausgelöst: Die lokalen Vermerke des Kontos gehen mit (#142).
  bool endedByUser = false;

  /// Vom Gateway abgetrennt: Die Datenbankdatei gehört der nächsten Sitzung.
  bool detached = false;

  @override
  Future<void> clear({SessionClearReason reason = SessionClearReason.unspecified}) async {
    // Ein spätes 401 räumte sonst an der Datei der neuen Sitzung auf.
    if (detached) return;
    if (!isLogged()) return super.clear(reason: reason);
    sessionEnded = true;
    final ended = rooms;
    await super.clear(reason: reason);
    // Wartende Sendungen beenden: Das SDK gibt sie sonst nicht frei, wenn die laufende an der geschlossenen Datenbank scheitert.
    for (final room in ended) {
      final waiting = List.of(room.sendingQueue);
      room.sendingQueue.clear();
      for (final c in waiting) {
        if (!c.isCompleted) c.complete();
      }
    }
  }

  /// Das SDK vermerkt gescheiterte und gelungene Sendungen lokal: nach dem Sitzungsende nicht mehr in die geleerte Datenbank.
  @override
  Future<void> handleSync(SyncUpdate sync, {Direction? direction}) async {
    if (sessionEnded) return;
    return super.handleSync(sync, direction: direction);
  }

  /// Die Sendeschleife des SDK versucht es bis zu einer Minute erneut; nach dem Sitzungsende endet sie sofort.
  @override
  Future<String> sendMessage(String roomId, String eventType, String txnId, Map<String, Object?> body) async {
    if (sessionEnded) throw MatrixException.fromJson(<String, Object?>{'errcode': 'M_FORBIDDEN', 'error': 'Sitzung beendet'});
    return super.sendMessage(roomId, eventType, txnId, body);
  }

  @override
  Future<GetAuthMetadataResponse> getAuthMetadata({
    Duration cacheLifetime = const Duration(days: 3),
    bool throwOnUpdateFailure = false,
  }) {
    final pinned = pinnedAuthMetadata;
    if (pinned != null) return Future<GetAuthMetadataResponse>.value(pinned);
    return super.getAuthMetadata(cacheLifetime: cacheLifetime, throwOnUpdateFailure: throwOnUpdateFailure);
  }
}

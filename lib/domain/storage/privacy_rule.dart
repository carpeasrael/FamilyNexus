/// Regel unter 14 für den privaten Bereich (#715 S1, E-74; Lösung #715, 5.5).
///
/// Reine Daten ohne Zeitzone: Der Stichtag und „heute“ sind Kalenderdaten, die der Aufrufer übergibt. Die Domäne
/// liest keine Uhr.
library;

/// Stichtag „privat ab“ als reines Datum (Jahr, Monat, Tag).
///
/// Werte entstehen nur über [tryParse]. Wertgleichheit und [compareTo] beruhen auf dem Datum; Vergleichsoperatoren
/// wie `<` gibt es nicht.
final class PrivateFrom implements Comparable<PrivateFrom> {
  const PrivateFrom._(this.year, this.month, this.day);

  /// Länge von `YYYY-MM-DD`.
  static const int _isoLength = 10;

  static const int _dash = 0x2d;

  /// Datum aus genau `YYYY-MM-DD` mit gültigem Kalenderdatum (Jahr 1 bis 9999, Schaltjahre), sonst `null`.
  ///
  /// Jede Code-Unit wird einzeln geprüft (Ziffern nur `0`–`9`, Bindestrich an Stelle 4 und 7); Leerzeichen,
  /// Zeilenumbrüche, Uhrzeiten und einstellige Monate oder Tage gelten als ungültig. O(1).
  static PrivateFrom? tryParse(String iso) {
    if (iso.length != _isoLength) return null;
    for (var i = 0; i < _isoLength; i++) {
      final unit = iso.codeUnitAt(i);
      final isValid = (i == 4 || i == 7) ? unit == _dash : (unit >= 0x30 && unit <= 0x39);
      if (!isValid) return null;
    }
    final year = int.parse(iso.substring(0, 4));
    final month = int.parse(iso.substring(5, 7));
    final day = int.parse(iso.substring(8, 10));
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > _daysIn(year, month)) return null;
    return PrivateFrom._(year, month, day);
  }

  /// Jahr, 1 bis 9999.
  final int year;

  /// Monat, 1 bis 12.
  final int month;

  /// Tag im Monat.
  final int day;

  int get _ordinal => year * 10000 + month * 100 + day;

  /// Negativ, wenn dieses Datum vor [other] liegt, 0 bei gleichem Datum, sonst positiv.
  @override
  int compareTo(PrivateFrom other) => _ordinal.compareTo(other._ordinal);

  @override
  bool operator ==(Object other) => other is PrivateFrom && other._ordinal == _ordinal;

  @override
  int get hashCode => _ordinal;

  /// ISO-Form `YYYY-MM-DD`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  static int _daysIn(int year, int month) => switch (month) {
        2 => _isLeapYear(year) ? 29 : 28,
        4 || 6 || 9 || 11 => 30,
        _ => 31,
      };

  static bool _isLeapYear(int year) => year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
}

/// Entscheidung über eine neue Angabe „privat ab“.
enum PrivacyDecision {
  /// Die Angabe gilt.
  accept,

  /// Die Angabe wird ignoriert; der bisherige Stand bleibt.
  ignore,
}

/// Regel unter 14 (Lösung #715, 5.5).
abstract final class PrivacyRule {
  /// `true`, solange Moderatoren den privaten Bereich lesen dürfen: Stichtag [privateFrom] gesetzt und [today] davor.
  /// Am Stichtag, danach und ohne Angabe ist der Bereich privat. O(1).
  static bool readableByModerators(PrivateFrom? privateFrom, PrivateFrom today) =>
      privateFrom != null && today.compareTo(privateFrom) < 0;

  /// `true`, wenn der Stichtag [current] gesetzt und erreicht ist ([today] am oder nach dem Stichtag). O(1).
  static bool isPrivateReached(PrivateFrom? current, PrivateFrom today) =>
      current != null && today.compareTo(current) >= 0;

  /// Entscheidet über eine neue Angabe [incoming] (Rohwert des Ereignisses; `null` heißt Zurücknehmen) zum
  /// gespeicherten Stichtag [current] derselben Person. Die erste zutreffende Zeile gilt:
  /// 1. Absender kein Moderator → [PrivacyDecision.ignore];
  /// 2. Zurücknehmen → [PrivacyDecision.accept] (ab sofort privat);
  /// 3. [incoming] ist kein gültiges Datum → `ignore`;
  /// 4. Stichtag erreicht und neue Angabe nach [today] → `ignore` (nicht umkehrbar);
  /// 5. kein Stichtag und Bereich schon benutzt ([privateAreaUsed]) → `ignore`;
  /// 6. kein Stichtag → `accept` (Erstangabe);
  /// 7. Stichtag nicht erreicht → `accept`;
  /// 8. Stichtag erreicht und neue Angabe am oder vor [today] → `accept` (bleibt privat).
  ///
  /// Vorbedingung an der Vertrauensgrenze: [senderIsModerator] stammt aus dem bestätigten Mitgliedszustand des
  /// Absenders (beigetretener Moderator), [current] ist der gespeicherte Stichtag derselben Person, und
  /// [privateAreaUsed] leitet der Aufrufer ab (privates Manifest oder PSK-Epoche vorhanden). O(1).
  static PrivacyDecision acceptUpdate({
    required PrivateFrom? current,
    required String? incoming,
    required PrivateFrom today,
    required bool senderIsModerator,
    required bool privateAreaUsed,
  }) {
    if (!senderIsModerator) return PrivacyDecision.ignore;
    if (incoming == null) return PrivacyDecision.accept;
    final next = PrivateFrom.tryParse(incoming);
    if (next == null) return PrivacyDecision.ignore;
    if (isPrivateReached(current, today) && next.compareTo(today) > 0) return PrivacyDecision.ignore;
    if (current == null && privateAreaUsed) return PrivacyDecision.ignore;
    return PrivacyDecision.accept;
  }
}

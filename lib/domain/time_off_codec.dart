import 'calendar_event.dart';
import 'server.dart';
import 'time_off.dart';

/// Ereignisformat von Ferien und Urlaub: ein verschlüsseltes Raumereignis je Eintrag im Familienraum (#604, E-121).
///
/// Sicherheitsregeln: Alle Felder werden streng typgeprüft und über [TimeOff.validate] begrenzt; `by` muss dem authentischen
/// Absender entsprechen. Wer was darf, prüft `TimeOffService.applyIncoming`.
class TimeOffCodec {
  const TimeOffCodec._();

  static const String type = 'de.inneso.familynexus.timeoff';
  static const int schema = 1;

  static int get _minMs => CalendarEvent.minDate.millisecondsSinceEpoch;
  static int get _maxMs => CalendarEvent.maxDate.millisecondsSinceEpoch;

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _day(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  static final RegExp _dayRe = RegExp(r'^([0-9]{4})-([0-9]{2})-([0-9]{2})$');

  /// `YYYY-MM-DD` als UTC-Mitternacht; `null` bei anderem Format oder unmöglichem Datum (31.2.).
  static DateTime? _parseDay(Object? raw) {
    if (raw is! String || raw.length != 10) return null;
    final m = _dayRe.firstMatch(raw);
    if (m == null) return null;
    final d = DateTime.utc(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    return _day(d) == raw ? d : null;
  }

  static Map<String, Object?> encode(TimeOff t) {
    final problems = t.validate();
    if (problems.isNotEmpty) throw StateError('Ungültiger Eintrag: ${problems.join(',')}');
    return <String, Object?>{
      'v': schema,
      'kind': t.kind.name,
      'id': t.id,
      'by': t.by,
      if (t.kind != TimeOffKind.holiday) 'owner': t.owner,
      'version': t.version,
      'deleted': t.deleted,
      'name': t.name,
      'from': _day(t.from),
      'to': _day(t.to),
      'ts': t.updatedAt.millisecondsSinceEpoch,
    };
  }

  /// `null` bei ungültigem Inhalt. `by` muss mit [sender] übereinstimmen.
  static TimeOff? decode(Map<String, Object?> c, {required String sender}) {
    if (!MatrixIds.isUserId(sender) || c['v'] != schema) return null;
    final kind = switch (c['kind']) {
      'holiday' => TimeOffKind.holiday,
      'leave' => TimeOffKind.leave,
      'removal' => TimeOffKind.removal,
      _ => null,
    };
    final id = c['id'];
    final by = c['by'];
    final owner = c['owner'];
    final version = c['version'];
    final deleted = c['deleted'];
    final name = c['name'];
    final from = _parseDay(c['from']);
    final to = _parseDay(c['to']);
    final ts = c['ts'];
    if (kind == null || id is! String || by is! String || version is! int || deleted is! bool) return null;
    if (name is! String || from == null || to == null || ts is! int || by != sender) return null;
    // Ferien gehören niemandem: Der Schlüssel muss fehlen, sonst nennt er das Mitglied.
    if (kind == TimeOffKind.holiday ? c.containsKey('owner') : owner is! String) return null;
    if (ts < _minMs || ts > _maxMs) return null;
    if (name.length > TimeOff.maxName * 2) return null;
    final entry = TimeOff(
      kind: kind,
      owner: owner is String ? owner : '',
      id: id,
      name: name,
      from: from,
      to: to,
      version: version,
      deleted: deleted,
      by: by,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true),
    );
    return entry.validate().isEmpty ? entry : null;
  }
}

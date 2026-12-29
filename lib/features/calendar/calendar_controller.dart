import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/app_log.dart';
import '../../core/coalesced_run.dart';
import '../../data/matrix/matrix_gateway.dart';
import '../../data/sync/anniversary_sync.dart';
import '../../data/sync/avatar_photo_sync.dart';
import '../../data/sync/calendar_sync.dart';
import '../../data/sync/cash_book_receipts.dart';
import '../../data/sync/cash_book_sync.dart';
import '../../data/sync/event_theme_sync.dart';
import '../../data/sync/time_off_sync.dart';
import '../../domain/anniversaries.dart';
import '../../domain/anniversary_calc.dart';
import '../../domain/anniversary_service.dart';
import '../../domain/avatar_photo_service.dart';
import '../../domain/calendar_event.dart';
import '../../domain/calendar_service.dart';
import '../../domain/calendar_view.dart';
import '../../domain/cash_book_service.dart';
import '../../domain/event_store.dart';
import '../../domain/event_theme_service.dart';
import '../../domain/event_themes.dart';
import '../../domain/family.dart';
import '../../domain/occurrence.dart';
import '../../domain/recurrence.dart';
import '../../domain/time_off.dart';
import '../../domain/time_off_calc.dart';
import '../../domain/time_off_service.dart';
import '../../domain/time_zones.dart';
import '../../ui/theme/tokens.dart';
import '../cashbook/cash_book_controller.dart';
import '../family/avatar_photo_images.dart';

/// Zustand und Aktionen des Kalenders für die Oberfläche.
class CalendarController extends ChangeNotifier {
  CalendarController({
    required this.service,
    required this.store,
    required this.sync,
    required this.gateway,
    required String zoneName,
    DateTime Function()? clock,
    this.themes,
    this.themeSync,
    this.anniversaries,
    this.anniversarySync,
    this.timeOff,
    this.timeOffSync,
    this.avatarPhotos,
    this.avatarPhotoSync,
    this.avatarPhotoImages,
    this.cashBooks,
    this.cashBookSync,
    this.cashBookReceipts,
    this.cashBookController,
  })  : zone = TimeZones.tryGet(zoneName) ?? TimeZones.utc,
        zoneName = TimeZones.tryGet(zoneName) == null ? 'UTC' : zoneName,
        _clock = clock ?? DateTime.now;

  final CalendarService service;
  final EventStore store;
  final CalendarSync sync;
  final MatrixGateway gateway;

  /// Kalender-Themen (E-99); `null`, wenn die Verdrahtung keine Themen vorsieht.
  final EventThemeService? themes;
  final EventThemeSync? themeSync;

  /// Geburts- und Gedenktage (E-104); `null`, wenn die Verdrahtung sie nicht vorsieht.
  final AnniversaryService? anniversaries;
  final AnniversarySync? anniversarySync;

  /// Ferien und Urlaub (#604, E-121); `null`, solange die Funktion nicht freigeschaltet ist (`TimeOffFlags.enabled`). Das ist die
  /// einzige Bedingung: Oberfläche und Laden fragen nur sie.
  final TimeOffService? timeOff;
  final TimeOffSync? timeOffSync;

  /// Avatar-Fotos (#434, E-111); `null`, wenn die Verdrahtung sie nicht vorsieht. Die Sync-Klasse ist bis zur Freigabe
  /// (`AvatarPhotoFlags.enabled`) inaktiv.
  final AvatarPhotoService? avatarPhotos;
  final AvatarPhotoSync? avatarPhotoSync;

  /// Zwischenspeicher der Avatar-Fotos als Bilder für die Anzeige (#434); gehört dem Controller und endet mit ihm.
  final AvatarPhotoImages? avatarPhotoImages;

  /// Kassenbuch (#311, E-113); `null`, wenn die Verdrahtung es nicht vorsieht. Die Sync-Klasse ist bis zur Freigabe
  /// (`CashBookFlags.enabled`) inaktiv.
  final CashBookService? cashBooks;
  final CashBookSync? cashBookSync;

  /// Bon-Fotos (Teil 3b); `null`, wenn die Verdrahtung kein Kassenbuch vorsieht.
  final CashBookReceipts? cashBookReceipts;

  /// Steuerung des Kassenbuchs für die Oberfläche (Teil 4); `null`, wenn die Verdrahtung kein Kassenbuch vorsieht.
  final CashBookController? cashBookController;

  /// Zeitzone des Geräts (Betrachter).
  final tz.Location zone;
  final String zoneName;
  final DateTime Function() _clock;

  List<CalendarEvent> _events = const <CalendarEvent>[];
  Map<String, Map<String, RsvpStatus>> _rsvps = const <String, Map<String, RsvpStatus>>{};
  Map<String, int> _colors = const <String, int>{};
  Map<String, List<int>> _reminders = const <String, List<int>>{};
  List<EventTheme> _themes = const <EventTheme>[];
  List<AnniversaryPerson> _people = const <AnniversaryPerson>[];

  /// Nicht gelöschte Ferien und Urlaube samt der gespeicherten Entfernungen.
  List<TimeOff> _timeOff = const <TimeOff>[];
  bool _started = false;

  String get me => service.myUserId;
  DateTime get now => _clock();
  List<CalendarEvent> get events => _events;

  /// Heutiger lokaler Kalendertag in der Zeitzone des Geräts (als UTC-Datum).
  DateTime get today {
    final l = tz.TZDateTime.from(_clock().toUtc(), zone);
    return DateTime.utc(l.year, l.month, l.day);
  }

  /// Aktuelle lokale Uhrzeit (Stunde/Minute) in der Zeitzone des Geräts.
  tz.TZDateTime get localNow => tz.TZDateTime.from(_clock().toUtc(), zone);
  Map<String, List<int>> get reminders => _reminders;

  /// [familyRoom]: Familie, zu der der lokale Bestand gehört (`AppServices.openCalendar`).
  void start({String? familyRoom}) {
    if (_started) return;
    _started = true;
    sync.onChanged = () => load().ignore();
    sync.start(familyRoom: familyRoom);
    final ts = themeSync;
    if (ts != null) {
      ts.onChanged = () => load().ignore();
      ts.start(familyRoom: familyRoom);
    }
    final an = anniversarySync;
    if (an != null) {
      an.onChanged = () => load().ignore();
      an.start(familyRoom: familyRoom);
    }
    final off = timeOffSync;
    if (off != null) {
      off.onChanged = () => load().ignore();
      off.start(familyRoom: familyRoom);
    }
    final photoSync = avatarPhotoSync;
    if (photoSync != null) {
      photoSync.onChanged = () => avatarPhotoImages?.invalidate();
      photoSync.start();
    }
    cashBookSync?.start();
    cashBookController?.start();
    load().ignore();
  }

  @override
  void dispose() {
    _disposed = true;
    sync.onChanged = null;
    sync.dispose();
    final ts = themeSync;
    if (ts != null) {
      ts.onChanged = null;
      ts.dispose();
    }
    final an = anniversarySync;
    if (an != null) {
      an.onChanged = null;
      an.dispose();
    }
    timeOffSync?.onChanged = null;
    timeOffSync?.dispose();
    avatarPhotoSync?.onChanged = null;
    avatarPhotoSync?.dispose();
    cashBookController?.dispose();
    cashBookSync?.dispose();
    cashBookReceipts?.dispose();
    avatarPhotoImages?.dispose();
    super.dispose();
  }

  /// Wartet, bis die bereits eingegangenen Signale von Kalender und Themen verarbeitet sind (Schließen der
  /// Familie, #140/#153).
  Future<void> idle() => Future.wait<void>(<Future<void>>[
        sync.idle(),
        themeSync?.idle() ?? Future<void>.value(),
        anniversarySync?.idle() ?? Future<void>.value(),
        timeOffSync?.idle() ?? Future<void>.value(),
        avatarPhotoSync?.idle() ?? Future<void>.value(),
        cashBookSync?.idle() ?? Future<void>.value(),
      ]);

  late final CoalescedRun _load = CoalescedRun(
    _loadOnce,
    onError: (e) => AppLog.e('calendar', 'Kalender konnte nicht geladen werden', e),
    stopped: () => _disposed,
    reportsError: true,
  );
  bool _disposed = false;

  /// Lädt Termine, Zusagen, Farben und Erinnerungen. Läuft nie parallel: Ein Aufruf während eines laufenden
  /// Ladens löst genau einen weiteren Durchlauf aus und wartet auf dessen Ende (#131), auch wenn der laufende
  /// scheitert (#800; nach zwei Fehlern in Folge ist Schluss, siehe [CoalescedRun]).
  Future<void> load() => _load.trigger();

  Future<void> _loadOnce() async {
    _events = await store.all();
    _occurrenceCache.clear();
    _rsvps = await store.rsvps();
    _colors = await store.personColors();
    _reminders = await store.reminders();
    final themeStore = themes?.store;
    if (themeStore != null) {
      _themes = <EventTheme>[for (final t in await themeStore.all()) if (!t.deleted) t]
        ..sort((a, b) {
          final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          return byName != 0 ? byName : a.id.compareTo(b.id);
        });
    }
    final anniversaryStore = anniversaries?.store;
    if (anniversaryStore != null) {
      _people = <AnniversaryPerson>[for (final p in await anniversaryStore.all()) if (!p.deleted) p]
        ..sort((a, b) {
          final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          return byName != 0 ? byName : a.id.compareTo(b.id);
        });
    }
    final timeOffStore = timeOff?.store;
    if (timeOffStore != null) {
      _timeOff = <TimeOff>[for (final t in await timeOffStore.all()) if (!t.deleted) t];
      _timeOffCache.clear();
    }
    if (!_disposed) notifyListeners();
  }

  // ------------------------------------------------------------- Abfragen

  /// Zwischenspeicher der Vorkommen je Fenster und Personenauswahl (#151): Die Ansichten rufen
  /// [occurrences] im `build` bei jeder Benachrichtigung auf, auch verdeckt im Tab-Stapel. Er hängt nur an
  /// [_events] (wird nur in [load] ersetzt, dort geleert) und an der festen Zeitzone des Controllers.
  final Map<String, List<Occurrence>> _occurrenceCache = <String, List<Occurrence>>{};
  static const int _occurrenceCacheSize = 6;

  /// Vorkommen im Zeitraum [from, to) für die Ansicht; [persons] leer = alle.
  /// Die Liste ist unveränderlich und wird für gleiche Anfragen wiederverwendet.
  List<Occurrence> occurrences(DateTime from, DateTime to, {Set<String> persons = const <String>{}}) {
    final key = '${from.microsecondsSinceEpoch}|${to.microsecondsSinceEpoch}|${(persons.toList()..sort()).join('\u0000')}';
    final cached = _occurrenceCache[key];
    if (cached != null) return cached;
    final out = <Occurrence>[];
    for (final e in _events) {
      if (e.deleted || !CalendarView.matchesPerson(e, persons)) continue;
      out.addAll(OccurrenceExpander.expand(e, from: from, to: to, viewer: zone));
    }
    out.sort(CalendarView.compare);
    final result = List<Occurrence>.unmodifiable(out);
    if (_occurrenceCache.length >= _occurrenceCacheSize) _occurrenceCache.remove(_occurrenceCache.keys.first);
    _occurrenceCache[key] = result;
    return result;
  }

  /// Kommende Vorkommen ab jetzt, begrenzt auf [limit]. Das Fenster beginnt zur vollen Minute, damit der
  /// Zwischenspeicher innerhalb einer Minute greift; der Filter nutzt die genaue Uhrzeit (#151).
  List<Occurrence> upcoming({int limit = 10, Duration window = const Duration(days: 30)}) {
    final n = _clock().toUtc();
    final minute = DateTime.utc(n.year, n.month, n.day, n.hour, n.minute);
    final end = n.add(window);
    final list = occurrences(minute, minute.add(window + const Duration(minutes: 1)))
        .where((o) => o.end.isAfter(n) && o.start.isBefore(end))
        .toList();
    return list.length > limit ? list.sublist(0, limit) : list;
  }

  CalendarEvent? eventById(String id) {
    for (final e in _events) {
      if (e.id == id) return e;
    }
    return null;
  }

  Map<String, RsvpStatus> rsvpsOf(String eventId) => _rsvps[eventId] ?? const <String, RsvpStatus>{};
  RsvpStatus? myRsvp(String eventId) => rsvpsOf(eventId)[me];

  /// Termine, die ich selbst abgesagt habe (keine Erinnerungen).
  Set<String> get declinedEventIds => <String>{
        for (final e in _rsvps.entries)
          if (e.value[me] == RsvpStatus.declined) e.key,
      };

  /// Aktive Kalender-Themen der Familie, nach Name sortiert (E-99).
  List<EventTheme> get eventThemes => _themes;

  /// Aktives Thema zur [id]; `null`, wenn unbekannt oder gelöscht.
  EventTheme? themeOf(String? id) {
    if (id == null) return null;
    for (final t in _themes) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Thema eines geteilten Termins; `null` bei privaten Terminen, ohne Thema, unbekanntem oder gelöschtem Thema.
  EventTheme? themeFor(CalendarEvent e) => e.isShared ? themeOf(e.themeId) : null;

  /// Farbindex der Anzeige (E-99): privat fest Himmelblau; geteilt mit bekanntem Thema die Themenfarbe; sonst
  /// das bisherige Verhalten ([displayColorIndex]). Der Altbestand wird nie umgefärbt.
  int displayColor(CalendarEvent e) {
    if (!e.isShared) return EventTheme.privateColorIndex;
    return themeFor(e)?.colorIndex ?? displayColorIndex(e);
  }

  /// Anzeigefarbe: eigene Termine in der selbst gewählten Farbe, fremde in der
  /// Personenfarbe des Besitzers (ein Absender kann sich keine fremde Farbe geben).
  int displayColorIndex(CalendarEvent e) => e.ownerId == me ? e.colorIndex : colorIndexFor(e.ownerId);

  /// Anzeigename einer Person (Familie), sonst die Kennung.
  String nameOf(String userId) => userId == me ? me : (displayNameOf(userId) ?? userId);

  /// Anzeigename aus der Familie; `null`, wenn die Person nicht (mehr) Mitglied oder der Name unbekannt ist (#98).
  String? displayNameOf(String userId) {
    final name = gateway.family?.member(userId)?.displayName;
    return name == null || name.isEmpty ? null : name;
  }

  /// Neonfarbe (Palettenindex) einer Person: gespeichert oder aus der ID abgeleitet.
  int colorIndexFor(String userId) => _colors[userId] ?? AuroraTokens.personColorFallback(userId);

  List<int> remindersOf(CalendarEvent e, List<int> defaults) => _reminders[e.id] ?? defaults;
  bool hasCustomReminders(String eventId) => _reminders.containsKey(eventId);

  Future<List<CalendarEvent>> history(String id) => store.history(id);

  // -------------------------------------------------------------- Aktionen

  Future<CalendarEvent> create({
    required String title,
    required DateTime start,
    required DateTime end,
    required EventVisibility visibility,
    bool allDay = false,
    String location = '',
    String note = '',
    int? colorIndex,
    Recurrence recurrence = Recurrence.none,
    List<String> attendees = const <String>[],
    List<int>? reminders,
    String? timeZone,
    String? themeId,
  }) async {
    final e = await service.create(
      title: title,
      start: start,
      end: end,
      timeZone: timeZone ?? zoneName,
      visibility: visibility,
      allDay: allDay,
      location: location,
      note: note,
      colorIndex: colorIndex ?? colorIndexFor(me),
      recurrence: recurrence,
      attendees: attendees,
      reminders: reminders,
      themeId: themeId,
    );
    await _changed();
    return e;
  }

  Future<CalendarEvent> update(
    CalendarEvent edited, {
    List<int>? reminders,
    bool resetReminders = false,
    EventVisibility? visibility,
  }) async {
    var target = edited;
    // Sichtbarkeitswechsel zuerst: Der bearbeitete Inhalt wird nie kurz in der alten
    // Sichtbarkeit gespeichert und veröffentlicht.
    if (visibility != null && visibility != edited.visibility) {
      // Die Sichtbarkeit wechselt nur der Besitzer; der Dienst lehnt den Wechsel für Fremde ab (E-112).
      final moved = await service.changeVisibility(edited.id, visibility);
      target = moved.copyWith(
        title: edited.title,
        start: edited.start,
        end: edited.end,
        timeZone: edited.timeZone,
        allDay: edited.allDay,
        location: edited.location,
        note: edited.note,
        colorIndex: edited.colorIndex,
        recurrence: edited.recurrence,
        attendees: moved.isShared ? edited.attendees : const <String>[],
        // Privat: nie ein Thema (E-99); der Wechsel auf privat setzt es zurück.
        themeId: moved.isShared ? edited.themeId : null,
      );
    }
    final e = await service.update(target);
    if (reminders != null) await store.setReminders(e.id, reminders);
    if (resetReminders) await store.setReminders(e.id, null);
    await _changed();
    return e;
  }

  Future<void> delete(String id) async {
    await service.delete(id);
    await _changed();
  }

  /// Nimmt ein einzelnes Vorkommen einer Serie aus (Ausnahme).
  Future<void> excludeOccurrence(CalendarEvent e, String dateKey) async {
    final r = e.recurrence;
    if (!r.isRecurring) return delete(e.id);
    await update(e.copyWith(recurrence: r.copyWith(exdates: <String>{...r.exdates, dateKey})));
  }

  Future<CalendarEvent> changeVisibility(String id, EventVisibility to) async {
    final e = await service.changeVisibility(id, to);
    await _changed();
    return e;
  }

  Future<void> setReminders(String eventId, List<int>? minutes) async {
    await store.setReminders(eventId, minutes);
    await _changed();
  }

  Future<void> respond(String eventId, RsvpStatus status) async {
    await sync.respond(eventId, status);
    await load();
  }

  Future<void> shareInChat(CalendarEvent e) async {
    // Nur der Besitzer teilt seinen Termin im Chat (E-112); die Oberfläche zeigt den Knopf nur ihm.
    if (e.ownerId != me) throw const CalendarException(CalendarError.notAllowed);
    // Die Karte verwiese sonst in der neuen Familie auf einen Termin der alten (#140).
    if (!sync.sameFamily) throw const GatewayException(GatewayError.serverUnreachable);
    await gateway.shareEventInChat(e);
  }

  // ------------------------------------------------- Geburts- und Gedenktage (E-104)

  /// Aktive Personen der Geburts- und Gedenktage, nach Name sortiert.
  List<AnniversaryPerson> get anniversaryPeople => _people;

  /// Nächste Vorkommen aller Personen ab heute, nach Datum sortiert (Liste).
  List<AnniversaryHit> get anniversaryUpcoming => AnniversaryCalc.upcoming(_people, today);

  /// Treffer mit wirksamem Datum in [from, to] (Kalendertage, einschließlich), nach Datum sortiert.
  List<AnniversaryHit> anniversariesOn(DateTime from, DateTime to) => AnniversaryCalc.between(_people, from, to, today);

  /// Treffer innerhalb von [leadDays] Tagen ab heute (Karte auf „Heute“).
  List<AnniversaryHit> anniversariesDue(int leadDays) => AnniversaryCalc.dueWithin(_people, today, leadDays);

  /// Jedes beigetretene Mitglied (der Dienst kennt keine Rechte); ohne den Anteil wirft der Aufruf einen [StateError].
  Future<AnniversaryPerson> createAnniversary({required String name, AnniversaryDate? birth, AnniversaryDate? death}) async {
    final p = await anniversaries!.create(name: name, birth: birth, death: death);
    await _anniversariesChanged();
    return p;
  }

  Future<AnniversaryPerson> updateAnniversary(String id, {required String name, AnniversaryDate? birth, AnniversaryDate? death}) async {
    final p = await anniversaries!.update(id, name: name, birth: birth, death: death);
    await _anniversariesChanged();
    return p;
  }

  Future<void> deleteAnniversary(String id) async {
    await anniversaries!.delete(id);
    await _anniversariesChanged();
  }

  Future<void> _anniversariesChanged() async {
    await load();
    anniversarySync?.kick();
  }

  // ------------------------------------------------- Ferien und Urlaub (#604, E-121)

  /// Zwischenspeicher von [timeOffBetween]; geleert mit jedem Laden. Der Schlüssel enthält die beigetretenen Mitglieder, weil
  /// der Urlaub Ausgetretener ohne Neuladen verschwindet.
  final Map<String, Map<DateTime, List<TimeOffHit>>> _timeOffCache = <String, Map<DateTime, List<TimeOffHit>>>{};
  static const int _timeOffCacheSize = 6;

  /// Treffer je Kalendertag in [from, to] (UTC-Mitternacht, beide einschließlich): Ferien immer, Urlaub nur von beigetretenen
  /// Mitgliedern, ohne entfernten, bei nicht leerem [persons] nur von diesen. Nicht verändern, die Map wird wiederverwendet.
  Map<DateTime, List<TimeOffHit>> timeOffBetween(DateTime from, DateTime to, {Set<String> persons = const <String>{}}) {
    if (timeOff == null) return const <DateTime, List<TimeOffHit>>{};
    final joined = <String>{for (final m in gateway.family?.joined ?? const <FamilyMember>[]) m.userId};
    final shown = persons.isEmpty ? joined : joined.intersection(persons);
    final key = '${from.microsecondsSinceEpoch}|${to.microsecondsSinceEpoch}|${(shown.toList()..sort()).join('\u0000')}';
    final cached = _timeOffCache[key];
    if (cached != null) return cached;
    if (_timeOffCache.length >= _timeOffCacheSize) _timeOffCache.remove(_timeOffCache.keys.first);
    return _timeOffCache[key] = TimeOffCalc.between(_timeOff, from, to, showsLeaveOf: shown.contains);
  }

  /// Ferien und nicht entfernte Urlaube aller Personen nach Art und Beginn, auch vergangene und die Ausgetretener (Pflege).
  List<TimeOff> timeOffEntries() => TimeOffCalc.managed(_timeOff);

  /// Darf Ferien pflegen und fremden Urlaub entfernen; dieselbe Quelle wie die Prüfung im Dienst.
  bool get managesTimeOff => timeOff?.roleOf(me) == Role.moderator;

  /// Eigene Urlaube, die ein Moderator entfernt hat und die noch nicht gelöscht sind, nach Beginn.
  List<TimeOff> ownRemovedLeaves() {
    final removed = TimeOffCalc.removedLeaves(_timeOff);
    return <TimeOff>[
      for (final t in _timeOff)
        if (t.kind == TimeOffKind.leave && t.owner == me && removed.contains((t.owner, t.id))) t,
    ]..sort(TimeOffCalc.compare);
  }

  /// Ferien: nur Moderatoren (der Dienst prüft das). Ohne die Funktion wirft jeder dieser Aufrufe.
  Future<TimeOff> createHoliday({required String name, required DateTime from, required DateTime to}) =>
      _timeOffChange((s) => s.createHoliday(name: name, from: from, to: to));

  Future<TimeOff> updateHoliday(String id, {required String name, required DateTime from, required DateTime to}) =>
      _timeOffChange((s) => s.updateHoliday(id, name: name, from: from, to: to));

  Future<void> deleteHoliday(String id) => _timeOffChange((s) => s.deleteHoliday(id));

  /// Urlaub: jedes Mitglied für sich selbst.
  Future<TimeOff> createLeave({required DateTime from, required DateTime to, String name = ''}) =>
      _timeOffChange((s) => s.createLeave(from: from, to: to, name: name));

  Future<TimeOff> updateLeave(String id, {required DateTime from, required DateTime to, String name = ''}) =>
      _timeOffChange((s) => s.updateLeave(id, from: from, to: to, name: name));

  Future<void> deleteLeave(String id) => _timeOffChange((s) => s.deleteLeave(id));

  /// Fremden Urlaub ausblenden: nur Moderatoren.
  Future<void> removeLeave(String owner, String id) => _timeOffChange((s) => s.removeLeave(owner, id));

  Future<T> _timeOffChange<T>(Future<T> Function(TimeOffService service) change) async {
    final result = await change(timeOff!);
    await load();
    timeOffSync?.kick();
    return result;
  }

  // ------------------------------------------------------------ Themen (E-99)

  /// Nur Moderatoren (der Dienst prüft das); ohne Themenanteil wirft der Aufruf einen [StateError].
  Future<EventTheme> createTheme({required String name, required int colorIndex}) async {
    final t = await themes!.create(name: name, colorIndex: colorIndex);
    await _themesChanged();
    return t;
  }

  Future<EventTheme> updateTheme(String id, {required String name, required int colorIndex}) async {
    final t = await themes!.update(id, name: name, colorIndex: colorIndex);
    await _themesChanged();
    return t;
  }

  Future<void> deleteTheme(String id) async {
    await themes!.delete(id);
    await _themesChanged();
  }

  Future<void> _themesChanged() async {
    await load();
    themeSync?.kick();
  }

  Future<void> _changed() async {
    await load();
    sync.kick();
  }
}

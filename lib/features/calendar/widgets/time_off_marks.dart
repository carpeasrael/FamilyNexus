import 'package:material_ui/material_ui.dart';

import '../../../domain/time_off.dart';
import '../../../domain/time_off_calc.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ui/theme/tokens.dart';

/// Darstellung von Ferien und Urlaub im Kalender (#604, E-121): Tönung, Symbol und Text, nie nur Farbe.

/// Tönung eines Tages oder einer Zeile; Ferien gehen vor. `null` ohne Treffer.
Color? timeOffTint(AuroraTokens t, {required bool holiday, required bool leave}) => holiday
    ? t.success.withValues(alpha: 0.16)
    : leave
        ? t.info.withValues(alpha: 0.16)
        : null;

/// Füllfarbe einer Monatszelle: Auswahl über der Tönung [tint]. Ohne Tönung wie seit jeher.
Color? monthCellColor(AuroraTokens t, {required bool selected, Color? tint}) {
  if (!selected) return tint;
  final selection = t.primary.withValues(alpha: 0.22);
  return tint == null ? selection : Color.alphaBlend(selection, tint);
}

IconData _icon(TimeOffKind kind) => kind == TimeOffKind.holiday ? Icons.beach_access : Icons.luggage;

/// Eine Zeile eines Tages: ein Ferien-Eintrag oder eine Person mit Urlaub.
class TimeOffLine {
  const TimeOffLine(this.entry, {this.person = ''});

  final TimeOff entry;

  /// Anzeigename des Mitglieds; bei Ferien leer.
  final String person;
}

/// Die Zeilen eines Tages: je Ferien-Eintrag und je Person höchstens eine, zusammen höchstens [max].
class TimeOffLines {
  const TimeOffLines._(this.shown, this.more);

  static const int max = 4;
  static const TimeOffLines none = TimeOffLines._(<TimeOffLine>[], 0);

  final List<TimeOffLine> shown;

  /// Zahl der nicht gezeigten Zeilen.
  final int more;

  bool get isEmpty => shown.isEmpty;
  bool get isNotEmpty => shown.isNotEmpty;

  /// [hits] sind die Treffer eines Tages in der Ordnung von [TimeOffCalc.compare] (Beginn, dann `id`): Der erste Urlaub einer
  /// Person stellt ihre Zeile. Personen stehen nach Anzeigename, dann Benutzer-ID.
  factory TimeOffLines.of(List<TimeOffHit>? hits, String Function(String userId) nameOf) {
    if (hits == null || hits.isEmpty) return none;
    final holidays = <TimeOffLine>[];
    final people = <String, TimeOffLine>{};
    for (final h in hits) {
      final e = h.entry;
      if (e.kind == TimeOffKind.holiday) {
        holidays.add(TimeOffLine(e));
      } else {
        people.putIfAbsent(e.owner, () => TimeOffLine(e, person: nameOf(e.owner)));
      }
    }
    final leaves = people.values.toList()
      ..sort((a, b) {
        final byName = a.person.toLowerCase().compareTo(b.person.toLowerCase());
        return byName != 0 ? byName : a.entry.owner.compareTo(b.entry.owner);
      });
    final all = <TimeOffLine>[...holidays, ...leaves];
    return all.length <= max ? TimeOffLines._(all, 0) : TimeOffLines._(all.sublist(0, max), all.length - max);
  }

  /// Zusatz zur Beschriftung einer Monatszelle: „, Ferien: Sommerferien, Urlaub: Anna, Ben, und 2 weitere“.
  String semanticsSuffix(AppLocalizations l) {
    final people = <String>[for (final s in shown) if (s.entry.kind == TimeOffKind.leave) s.person];
    return <String>[
      for (final s in shown)
        if (s.entry.kind == TimeOffKind.holiday) ', ${l.timeOffHolidayLine(s.entry.name)}',
      if (people.isNotEmpty) ', ${l.timeOffLeaveLine(people.join(', '))}',
      if (more > 0) ', ${l.timeOffMore(more)}',
    ].join();
  }
}

/// Streifen am oberen Rand jeder Monatszelle: Urlaub links, Ferien rechts, in der Mitte der Balken des gewählten Tages (eine
/// Form, weil sich Auswahl und Tönung in der Helligkeit kaum unterscheiden). Feste Positionen, damit nichts überläuft.
class TimeOffStrip extends StatelessWidget {
  const TimeOffStrip({super.key, required this.holiday, required this.leave, required this.selected});

  static const double height = 10;
  static const Key selectionKey = ValueKey<String>('month-cell-selection');

  final bool holiday;
  final bool leave;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = AuroraTokens.of(context);
    return SizedBox(
      height: height,
      child: Stack(children: <Widget>[
        if (leave) Positioned(left: 2, top: 0, child: Icon(_icon(TimeOffKind.leave), size: 9, color: t.textSecondary)),
        if (holiday) Positioned(right: 2, top: 0, child: Icon(_icon(TimeOffKind.holiday), size: 9, color: t.textSecondary)),
        if (selected)
          Align(
            child: Container(
              key: selectionKey,
              width: 8,
              height: 3,
              decoration: BoxDecoration(color: t.textPrimary, borderRadius: BorderRadius.circular(1.5)),
            ),
          ),
      ]),
    );
  }
}

/// Getönte Zeile unter der Tagesüberschrift: „Ferien: Sommerferien“ oder „Urlaub: Anna · Ostsee“.
class TimeOffBanner extends StatelessWidget {
  const TimeOffBanner({super.key, required this.line});

  final TimeOffLine line;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = AuroraTokens.of(context);
    final e = line.entry;
    final holiday = e.kind == TimeOffKind.holiday;
    final text = holiday
        ? l.timeOffHolidayLine(e.name)
        : e.name.isEmpty
            ? l.timeOffLeaveLine(line.person)
            : l.timeOffLeaveNamedLine(line.person, e.name);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: timeOffTint(t, holiday: holiday, leave: !holiday), borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Icon(_icon(e.kind), size: 18, color: t.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: t.textPrimary))),
        ]),
      ),
    );
  }
}

/// Die Zeilen eines Tages als Widgets, am Ende „und n weitere“.
List<Widget> timeOffBanners(BuildContext context, TimeOffLines lines) => <Widget>[
      for (final s in lines.shown) TimeOffBanner(line: s),
      if (lines.more > 0)
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 4),
          child: Text(AppLocalizations.of(context).timeOffMore(lines.more), style: Theme.of(context).textTheme.bodySmall),
        ),
    ];

/// Legende zu Symbolen und Tönung in Monat und Woche.
class TimeOffLegend extends StatelessWidget {
  const TimeOffLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = AuroraTokens.of(context);
    Widget item(TimeOffKind kind, String label) {
      final holiday = kind == TimeOffKind.holiday;
      return Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: timeOffTint(t, holiday: holiday, leave: !holiday),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: t.textSecondary),
          ),
          child: Icon(_icon(kind), size: 12, color: t.textSecondary),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
      ]);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Wrap(spacing: 16, runSpacing: 4, children: <Widget>[
        item(TimeOffKind.holiday, l.timeOffHolidays),
        item(TimeOffKind.leave, l.timeOffLeave),
      ]),
    );
  }
}

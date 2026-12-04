import 'dart:io';

import 'package:family_nexus/app/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

/// Die AppStream-Metainfo des Flatpaks nennt die Versionen der App. Beim Versionswechsel wurde
/// der Eintrag zweimal vergessen (#448, #656), weil nichts ihn erzwang: `flatpak/build-app.sh`
/// installiert die Datei unverändert. Der erste Test wird deshalb bei jedem Versionswechsel rot,
/// bis die Metainfo nachgezogen ist (gewollt).
void main() {
  const path = 'flatpak/de.inneso.familynexus.metainfo.xml';
  final xml = File(path).readAsStringSync();

  /// Einträge in Dateireihenfolge (oben der neueste), nur in der Schreibweise
  /// `<release version="…" date="…" />`.
  final releases = RegExp(r'<release version="([^"]*)" date="([^"]*)"\s*/>')
      .allMatches(xml)
      .map((m) => (version: m.group(1)!, date: m.group(2)!))
      .toList();

  List<int> numbersOf(String version) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)$').firstMatch(version);
    expect(match, isNotNull, reason: 'Version „$version“ hat nicht die Form x.y.z');
    return [for (var i = 1; i <= 3; i++) int.parse(match!.group(i)!)];
  }

  int compareVersions(String a, String b) {
    final left = numbersOf(a);
    final right = numbersOf(b);
    for (var i = 0; i < 3; i++) {
      if (left[i] != right[i]) return left[i].compareTo(right[i]);
    }
    return 0;
  }

  DateTime dateOf(String date) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(date);
    expect(match, isNotNull, reason: 'Datum „$date“ hat nicht die Form JJJJ-MM-TT');
    final year = int.parse(match!.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final parsed = DateTime.utc(year, month, day);
    // DateTime rechnet über: aus 2026-02-30 würde der 2. März.
    expect(
      [parsed.year, parsed.month, parsed.day],
      [year, month, day],
      reason: 'Datum „$date“ gibt es nicht',
    );
    return parsed;
  }

  test('der neueste Eintrag der Flatpak-Metainfo ist die Version der App (#656)', () {
    expect(releases, isNotEmpty, reason: '$path enthält keinen <release>-Eintrag');
    expect(
      releases.first.version,
      appVersion,
      reason: '$path: Der Eintrag für die aktuelle Version fehlt oder steht nicht an erster Stelle. '
          'Beim Versionswechsel gehört <release version="$appVersion" date="JJJJ-MM-TT" /> nach oben.',
    );
  });

  test('Einträge sind absteigend sortiert, eindeutig und tragen gültige Daten (#656)', () {
    final versions = [for (final r in releases) r.version];
    expect(versions.toSet().length, versions.length, reason: 'eine Version steht doppelt: $versions');
    for (final r in releases) {
      numbersOf(r.version);
      dateOf(r.date);
    }
    for (var i = 0; i + 1 < releases.length; i++) {
      final newer = releases[i];
      final older = releases[i + 1];
      expect(
        compareVersions(newer.version, older.version),
        greaterThan(0),
        reason: '${newer.version} steht vor ${older.version}, ist aber nicht neuer',
      );
      expect(
        dateOf(newer.date).isBefore(dateOf(older.date)),
        isFalse,
        reason: '${newer.version} (${newer.date}) ist älter datiert als ${older.version} (${older.date})',
      );
    }
  });

  test('alle <release>-Tags der Metainfo werden von der Prüfung erfasst (#656)', () {
    expect('<releases>'.allMatches(xml), hasLength(1), reason: 'genau ein <releases>-Block');
    expect('</releases>'.allMatches(xml), hasLength(1), reason: 'genau ein <releases>-Block');
    expect(releases, isNotEmpty);
    // Ein Eintrag in anderer Schreibweise (andere Attributfolge, Kindelemente) fiele sonst still
    // aus den Prüfungen oben.
    expect(
      RegExp(r'<release\s').allMatches(xml),
      hasLength(releases.length),
      reason: 'nicht jeder <release>-Eintrag hat die Form <release version="…" date="…" />',
    );
    final block = xml.substring(xml.indexOf('<releases>'), xml.indexOf('</releases>'));
    expect(
      RegExp(r'<release\s').allMatches(block),
      hasLength(releases.length),
      reason: 'ein <release>-Eintrag steht außerhalb des <releases>-Blocks',
    );
  });
}

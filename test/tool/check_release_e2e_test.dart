import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// E-103: `tool/check_release_e2e.sh` lässt einen Plattform-Build nur zu, wenn für genau diesen Code-Stand ein
/// E2E-Lauf der Plattform mit Screenshots belegt ist. Die Tests laufen in einem eigenen Git-Repository.
void main() {
  final root = Directory.current.path;
  late Directory repo;

  ProcessResult sh(String cmd) => Process.runSync('bash', ['-c', cmd], workingDirectory: repo.path);

  setUp(() {
    repo = Directory.systemTemp.createTempSync('rel_e2e_');
    Directory('${repo.path}/tool').createSync();
    for (final f in ['check_release_review.sh', 'check_release_e2e.sh']) {
      File('$root/tool/$f').copySync('${repo.path}/tool/$f');
    }
    File('${repo.path}/pubspec.yaml').writeAsStringSync('name: x\nversion: 9.9.9+1\n');
    File('${repo.path}/pubspec.lock').writeAsStringSync('');
    Directory('${repo.path}/lib').createSync();
    File('${repo.path}/lib/a.dart').writeAsStringSync('void main() {}\n');
    final git = sh('git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm init');
    expect(git.exitCode, 0, reason: '${git.stderr}');
  });
  tearDown(() => repo.deleteSync(recursive: true));

  String fingerprint() =>
      (sh('tool/check_release_review.sh --print').stdout as String).split('\n').firstWhere((l) => l.startsWith('Fingerabdruck:')).split(': ').last.trim();

  // Kennungen echter Bilddateien; das Byte dahinter macht jede Datei eindeutig.
  const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  const jpeg = [0xFF, 0xD8, 0xFF, 0xE0];

  File shot(String name) => File('${repo.path}/User E2E Test Report/lauf1/screenshots/$name');

  void report({
    String? fp,
    String result = 'bestanden',
    int shots = 3,
    bool createShots = true,
    String platform = 'android',
    bool viewed = true,
  }) {
    Directory('${repo.path}/docs/release-e2e').createSync(recursive: true);
    final run = Directory('${repo.path}/User E2E Test Report/lauf1')..createSync(recursive: true);
    File('${run.path}/Testreport.md').writeAsStringSync('# Lauf\n');
    Directory('${run.path}/screenshots').createSync();
    final lines = StringBuffer();
    for (var i = 0; i < shots; i++) {
      lines.writeln('- Screenshot: screenshots/s$i.png');
      if (createShots) File('${run.path}/screenshots/s$i.png').writeAsBytesSync([...png, i]);
    }
    File('${repo.path}/docs/release-e2e/9.9.9+1.md').writeAsStringSync(
        '# Release-E2E 9.9.9+1\n\n- Version: 9.9.9+1\n- Fingerabdruck: ${fp ?? fingerprint()}\n\n## $platform\n- Testlauf: lauf1\n- Ergebnis: $result\n${viewed ? '- Bilder gesichtet: ja\n' : ''}$lines');
  }

  ProcessResult check([String platform = 'android']) => sh('tool/check_release_e2e.sh $platform');

  test('ohne Bericht bricht die Prüfung ab', () {
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('docs/release-e2e/9.9.9+1.md fehlt'));
  });

  test('vollständiger Beleg besteht', () {
    report();
    final r = check();
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect(r.stdout, contains('3 Screenshots'));
  });

  test('geänderter App-Code bei gleicher Version verlangt einen neuen Lauf', () {
    report();
    File('${repo.path}/lib/a.dart').writeAsStringSync('void main() { print(1); }\n');
    sh('git add -A && git -c user.name=t -c user.email=t@t commit -qm change');
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('passt nicht zum Code'));
  });

  test('Ergebnis nicht "bestanden" sperrt die Plattform', () {
    report(result: 'fehlgeschlagen');
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('verlangt ist "bestanden"'));
  });

  test('weniger als drei Screenshots genügen nicht', () {
    report(shots: 2);
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('mindestens 3'));
  });

  test('genannter Screenshot, der nicht existiert, sperrt', () {
    report(createShots: false);
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('Screenshot fehlt'));
  });

  test('Abschnitt einer anderen Plattform zählt nicht', () {
    report(platform: 'ios');
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('Abschnitt "## android" fehlt'));
  });

  test('mehrere Plattformen: jede braucht ihren Abschnitt', () {
    report(platform: 'ios');
    final r = check('ios macos');
    expect(r.exitCode, 1);
    expect(r.stdout, contains('E2E ios'));
    expect(r.stderr, contains('Abschnitt "## macos" fehlt'));
  });

  test('Pfad aus dem Testlauf heraus wird abgelehnt', () {
    report();
    final f = File('${repo.path}/docs/release-e2e/9.9.9+1.md');
    f.writeAsStringSync(f.readAsStringSync().replaceFirst('screenshots/s0.png', '../../../etc/hosts.png'));
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('Screenshot-Pfad nicht erlaubt'));
  });
  group('#702: jedes Bild zählt nur einmal und ist eine Bilddatei', () {
    File beleg() => File('${repo.path}/docs/release-e2e/9.9.9+1.md');

    test('bytegleiche Bilder unter verschiedenen Namen sperren', () {
      report();
      shot('s2.png').writeAsBytesSync(shot('s0.png').readAsBytesSync());
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('bytegleich'));
      expect(r.stderr, contains('screenshots/s0.png'));
      expect(r.stderr, contains('screenshots/s2.png'));
      expect(r.stderr, contains('eines der beiden aus dem Beleg nehmen'));
    });

    test('dieselbe Datei dreimal genannt zählt nicht als drei Screenshots', () {
      report();
      beleg().writeAsStringSync(
          beleg().readAsStringSync().replaceAll('screenshots/s1.png', 'screenshots/s0.png').replaceAll('screenshots/s2.png', 'screenshots/s0.png'));
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('bytegleich'));
    });

    test('vier Bilder, davon zwei bytegleich: gesperrt, obwohl drei verschiedene bleiben', () {
      report(shots: 4);
      shot('s3.png').writeAsBytesSync(shot('s0.png').readAsBytesSync());
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('bytegleich'));
    });

    test('dasselbe Bild in zwei Plattformen eines Aufrufs sperrt die zweite', () {
      report(platform: 'ios');
      final ios = beleg().readAsStringSync();
      beleg().writeAsStringSync('$ios\n## macos\n${ios.substring(ios.indexOf('- Testlauf:'))}');
      final r = check('ios macos');
      expect(r.exitCode, 1);
      expect(r.stdout, contains('E2E ios'));
      expect(r.stderr, contains('macos: Screenshot ist bytegleich'));
    });

    test('Datei mit Bildendung ohne Bildkennung sperrt', () {
      report();
      shot('s1.png').writeAsStringSync('kein Bild');
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('keine gültige Bilddatei'));
    });

    test('JPEG mit JPEG-Kennung besteht, JPEG-Inhalt mit Endung png sperrt', () {
      report();
      shot('s1.jpg').writeAsBytesSync([...jpeg, 7]);
      beleg().writeAsStringSync(beleg().readAsStringSync().replaceFirst('screenshots/s1.png', 'screenshots/s1.jpg'));
      final ok = check();
      expect(ok.exitCode, 0, reason: '${ok.stderr}');
      shot('s2.png').writeAsBytesSync([...jpeg, 8]);
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('keine gültige Bilddatei'));
    });

    test('ohne die Zeile "Bilder gesichtet: ja" sperrt die Plattform', () {
      report(viewed: false);
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('"Bilder gesichtet" ist "leer"'));
    });

    test('"Bilder gesichtet: nein" sperrt', () {
      report();
      beleg().writeAsStringSync(beleg().readAsStringSync().replaceFirst('Bilder gesichtet: ja', 'Bilder gesichtet: nein'));
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('"Bilder gesichtet" ist "nein"'));
    });

    test('Beleg mit Windows-Zeilenenden: Zeile "Bilder gesichtet" und Zwillingsprüfung arbeiten wie sonst', () {
      report();
      beleg().writeAsStringSync(beleg().readAsStringSync().replaceAll('\n', '\r\n'));
      final ok = check();
      expect(ok.exitCode, 0, reason: '${ok.stderr}');
      shot('s2.png').writeAsBytesSync(shot('s0.png').readAsBytesSync());
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('bytegleich'));
    });

    test('zwei Plattformen eines Aufrufs mit verschiedenen Bildern bestehen beide', () {
      report(platform: 'ios');
      final ios = beleg().readAsStringSync();
      final section = ios.substring(ios.indexOf('- Testlauf:'));
      for (var i = 0; i < 3; i++) {
        shot('m$i.png').writeAsBytesSync([...png, 100 + i]);
      }
      beleg().writeAsStringSync('$ios\n## macos\n${section.replaceAll('screenshots/s', 'screenshots/m')}');
      final r = check('ios macos');
      expect(r.exitCode, 0, reason: '${r.stderr}');
      expect(r.stdout, contains('E2E ios'));
      expect(r.stdout, contains('E2E macos'));
    });

    test('Verzeichnis mit Bildendung sperrt mit Meldung', () {
      report();
      shot('s1.png').deleteSync();
      Directory(shot('s1.png').path).createSync();
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('keine gültige Bilddatei'));
    });

    test('PNG kürzer als die Kennung sperrt', () {
      report();
      shot('s1.png').writeAsBytesSync(png.sublist(0, 3));
      final r = check();
      expect(r.exitCode, 1);
      expect(r.stderr, contains('keine gültige Bilddatei'));
    });
  });
}

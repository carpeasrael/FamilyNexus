import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../support/text_norm.dart';

/// AP-5 (#363): Beim Auslagern der Gateway-Module werden Klassen-Statics im verschobenen Text als
/// `SdkMatrixGateway.<name>` qualifiziert. In einer String-Interpolation ist `'$SdkMatrixGateway.knockReasonPrefix'`
/// aber kein Zugriff auf das Static, sondern `$SdkMatrixGateway` plus Literaltext; der Analyzer meldet das nicht.
/// Richtig ist `'${SdkMatrixGateway.knockReasonPrefix}'`.
void main() {
  test('kein ungeklammertes \$SdkMatrixGateway in einer String-Interpolation in lib/', () {
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = posix(f.path);
      if (!path.endsWith('.dart') || path.contains('/l10n/gen/')) continue;
      final lines = readNormalized(f.path).split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (RegExp(r'\$SdkMatrixGateway\b').hasMatch(lines[i])) found.add('$path:${i + 1}');
      }
    }
    expect(found, isEmpty, reason: r'Interpolation mit $SdkMatrixGateway ohne geschweifte Klammern');
  });

  // E-96, Nachtrag #652: `unused_element` und `override_on_non_overriding_member` sind die Warnungen, die beim Aufteilen
  // des Gateways in Module entstehen. Sie werden nicht unterdrückt, sonst bleibt `flutter analyze` für toten Code blind.
  // Ein Member, den andere Module aufrufen, steht in der Klasse oder in `_ContactPorts` (`gateway/contact_ports.dart`).
  test('kein unterdrücktes unused_element im Gateway', () {
    // Der Analyzer liest die Regelnamen ohne Groß-/Kleinschreibung und kennt Sammelangaben (`type=warning`, `type=lint`),
    // die `unused_element` mit unterdrücken: beides zählt als Treffer. Erlaubt bleiben einzelne andere Regeln
    // (`implementation_imports`). Nicht erfasst: `analysis_options.yaml` und Unterordner von `gateway/`.
    final pattern = RegExp(
      r'//\s*ignore(_for_file)?:.*(\b(unused_element|override_on_non_overriding_member)\b|\btype\s*=)',
      caseSensitive: false,
    );
    final files = [
      File('lib/data/matrix/sdk_matrix_gateway.dart'),
      ...Directory('lib/data/matrix/gateway').listSync().whereType<File>().where((f) => f.path.endsWith('.dart')),
    ];
    expect(files.length, greaterThan(1), reason: 'Gateway-Module nicht gefunden');
    final found = <String>[];
    for (final f in files) {
      final lines = readNormalized(f.path).split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) found.add('${posix(f.path)}:${i + 1}');
      }
    }
    expect(found, isEmpty, reason: 'Unterdrückte Warnung im Gateway (E-96, Nachtrag #652): ${found.length} Treffer');
  });
}

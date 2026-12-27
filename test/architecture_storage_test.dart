import 'dart:io';

import 'package:family_nexus/domain/storage/storage_flags.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/text_norm.dart';

// #715 S1-AC7 (PR 1 und PR 2a) mit den Festlegungen 3 und 6 der Prüfer (Fassung 5): Ort der Kryptobibliothek,
// Importregeln der Speicherschicht und keine Verschiebungsoperatoren in ihr (dart2js-Falle ab 2^32).
// `test/architecture_test.dart` bleibt unverändert; die Prüfung `StorageFlags.enabled == false` steht seit PR 2a in
// der Gruppe „Schalter und Zufall“ (Q-03 von PR 1), ebenso die Regel gegen `random:` (K-2) und die Positivprobe der
// neuen Domänendateien.
//
// Grenzen (bewusst): Geprüft werden Import-, Export- und Part-Anweisungen bzw. der Quelltext ohne Kommentare
// ([stripComments]); Zeichenketten werden dabei konservativ mitgeprüft. Regel (a) prüft zusätzlich den Text ohne
// Kommentare (fängt mehrzeilige bedingte Importe), Regel (b) die ganze Datei einschließlich Kommentaren.
// Zwei bewusste Grenzen:
// - Zur Laufzeit zusammengesetzte Bezeichner fallen nicht auf.
// - Unformatierte Vergleiche mit `<` direkt vor einem Bezeichner vor einem `>>` in derselben Anweisung (z. B.
//   `f(a<b, c<d>>e)`) heben die Meldung auf; `dart format` setzt Leerraum um binäre Operatoren, Ausgleich:
//   Formatierung und Review (Entwurf, R4).

const String _domainStorage = 'lib/domain/storage';
const String _dataStorage = 'lib/data/storage';
const String _cryptoFile = 'lib/data/storage/storage_crypto.dart';

/// Zweite Datei mit `package:webcrypto`: die passwortverschlüsselte Exportdatei (#563, E-120). Gehört nicht zum
/// Familienspeicher; die übrigen Regeln dieser Datei gelten für sie nicht.
const String _exportCryptoFile = 'lib/data/crypto/export_cipher.dart';

/// `*.dart` unter [dir]. Fehlt der Ordner, ist die Liste leer; das meldet die Positivprobe (g).
List<File> _dartFiles(String dir) {
  final d = Directory(dir);
  if (!d.existsSync()) return <File>[];
  return d
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !posix(f.path).contains('/l10n/gen/'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

/// Import-, Export- und Part-Anweisungen einer Datei.
List<String> _directives(File f) => f
    .readAsLinesSync()
    .map((l) => l.trim())
    .where((l) => l.startsWith('import ') || l.startsWith('export ') || l.startsWith('part '))
    .toList();

/// Rahmen des Lexers: Code (mit Tiefe der geschweiften Klammern) oder String (Begrenzer, raw).
final class _Frame {
  _Frame.code()
      : delimiter = null,
        raw = false;
  _Frame.string(String this.delimiter, {required this.raw});
  final String? delimiter;
  final bool raw;
  int braces = 0;
}

final RegExp _identChar = RegExp(r'[A-Za-z0-9_$]');

/// Zeichen, vor dem ein `<` ein Typargument öffnet: Bezeichneranfang oder `(` (Record-Typ wie `List<(int, String)>`).
final RegExp _typeArgStart = RegExp(r'[A-Za-z_$(]');

/// 64-Bit-Zugriffe: `getUint64`/`setUint64`, nach Entwurf auch `getInt64`/`setInt64`, `Uint64List`, `Int64List`.
final RegExp _int64Access = RegExp(r'\b(get|set)U?[Ii]nt64\b|\bU?[Ii]nt64List\b');

bool _isQuote(String c) => c == "'" || c == '"';

/// Lexer hinter [stripComments]: ein Schritt je Aufruf von [_stepCode] bzw. [_stepString], Position [_i], Ausgabe
/// [_out], Rahmen-Stack [_stack] (unterster Rahmen ist Code).
final class _CommentStripper {
  _CommentStripper(this._src);

  final String _src;
  final StringBuffer _out = StringBuffer();
  final List<_Frame> _stack = <_Frame>[_Frame.code()];
  int _i = 0;

  String run() {
    while (_i < _src.length) {
      final delimiter = _stack.last.delimiter;
      if (delimiter == null) {
        _stepCode();
      } else {
        _stepString(delimiter);
      }
    }
    return _out.toString();
  }

  /// Schreibt die nächsten [n] Zeichen unverändert und rückt vor.
  void _emit(int n) {
    _out.write(_src.substring(_i, _i + n));
    _i += n;
  }

  void _stepCode() {
    if (_src.startsWith('//', _i)) {
      _skipLineComment();
    } else if (_src.startsWith('/*', _i)) {
      _skipBlockComment();
    } else if (!_tryOpenString()) {
      _codeChar();
    }
  }

  /// `//` und `///` bis vor das Zeilenende; der Zeilenumbruch bleibt.
  void _skipLineComment() {
    while (_i < _src.length && _src[_i] != '\n') {
      _i++;
    }
  }

  /// `/* … */`, auch verschachtelt; Zeilenumbrüche bleiben, der Kommentar wird zu einem Leerzeichen.
  void _skipBlockComment() {
    var nest = 0;
    do {
      if (_src.startsWith('/*', _i)) {
        nest++;
        _i += 2;
      } else if (_src.startsWith('*/', _i)) {
        nest--;
        _i += 2;
      } else {
        if (_src[_i] == '\n') _out.write('\n');
        _i++;
      }
    } while (nest > 0 && _i < _src.length);
    _out.write(' ');
  }

  /// Öffnet eine Zeichenkette (`'`, `"`, `'''`, `"""`, roh mit `r` nicht hinter einem Bezeichnerzeichen).
  bool _tryOpenString() {
    final isRaw = _src[_i] == 'r' &&
        _i + 1 < _src.length &&
        _isQuote(_src[_i + 1]) &&
        (_i == 0 || !_identChar.hasMatch(_src[_i - 1]));
    final q = isRaw ? _i + 1 : _i;
    if (!_isQuote(_src[q])) return false;
    final d = _src.startsWith(_src[q] * 3, q) ? _src[q] * 3 : _src[q];
    _stack.add(_Frame.string(d, raw: isRaw));
    _emit(q + d.length - _i);
    return true;
  }

  /// Ein Codezeichen; `}` auf Klammertiefe 0 innerhalb einer Interpolation schließt deren Rahmen.
  void _codeChar() {
    final top = _stack.last;
    final c = _src[_i];
    if (c == '{') {
      top.braces++;
    } else if (c == '}') {
      if (top.braces == 0 && _stack.length > 1) {
        _stack.removeLast(); // Ende einer Interpolation
      } else {
        top.braces--;
      }
    }
    _emit(1);
  }

  /// Ein Schritt in einer Zeichenkette mit Begrenzer [delimiter]: Escape, Ende, `${` oder ein Zeichen.
  void _stepString(String delimiter) {
    final raw = _stack.last.raw;
    if (!raw && _src[_i] == r'\' && _i + 1 < _src.length) {
      _emit(2);
    } else if (_src.startsWith(delimiter, _i)) {
      _stack.removeLast();
      _emit(delimiter.length);
    } else if (!raw && _src.startsWith(r'${', _i)) {
      _stack.add(_Frame.code());
      _emit(2);
    } else {
      _emit(1);
    }
  }
}

/// Quelltext ohne Kommentare (`//`, `///`, `/* … */`, auch verschachtelt); Zeilenumbrüche bleiben erhalten.
/// Zeichenketten bleiben unverändert und werden mitgeprüft (konservativ, Entwurf zu AC-023). Der Scanner erkennt sie
/// (`'`, `"`, `'''`, `"""`, roh mit `r`, Escapes, `${…}`), damit `//` in einer Zeichenkette keinen Kommentar beginnt.
/// Erklärende Kommentare (z. B. „nie mit << zerlegen“) machen den Test damit nicht rot.
String stripComments(String src) => _CommentStripper(src).run();

/// Fundstellen (Offset, Name) der 64-Bit-Zugriffe in [code].
List<(int, String)> _int64Findings(String code) => <(int, String)>[
      for (final m in _int64Access.allMatches(code)) (m.start, m.group(0)!),
    ];

/// Scanner hinter [shiftFindings]: Position [_i], Zahl offener Typargumente [_open], Fundstellen [_found].
final class _ShiftScanner {
  _ShiftScanner(this._code);

  final String _code;
  final List<(int, String)> _found = <(int, String)>[];
  int _open = 0;
  int _i = 0;

  List<(int, String)> run() {
    while (_i < _code.length) {
      final c = _code[_i];
      if (c == ';' || c == '{' || c == '}') {
        _open = 0;
        _i++;
      } else if (c == '<') {
        _scanLess();
      } else if (c == '>' && !(_i > 0 && _code[_i - 1] == '=')) {
        _scanGreater();
      } else {
        _i++;
      }
    }
    return _found;
  }

  /// `<<`/`<<=` wird immer gemeldet; ein einzelnes `<` vor [_typeArgStart] öffnet ein Typargument.
  void _scanLess() {
    if (_code.startsWith('<<', _i)) {
      final op = _code.startsWith('<<=', _i) ? '<<=' : '<<';
      _found.add((_i, op));
      _i += op.length;
      return;
    }
    if (_i + 1 < _code.length && _typeArgStart.hasMatch(_code[_i + 1])) _open++;
    _i++;
  }

  /// Folge von n `>` (ohne vorangehendes `=`): gemeldet, wenn n ≥ 2 und weniger als n Typargumente offen sind;
  /// sonst schließt sie n offene.
  void _scanGreater() {
    var n = 1;
    while (_i + n < _code.length && _code[_i + n] == '>') {
      n++;
    }
    final assign = _i + n < _code.length && _code[_i + n] == '=';
    if (n >= 2 && _open < n) {
      _found.add((_i, '${'>' * n}${assign ? '=' : ''}'));
      _open = 0;
      _i += n + (assign ? 1 : 0);
      return;
    }
    _open = _open >= n ? _open - n : 0;
    _i += n;
  }
}

/// Fundstellen (Offset, Operator) von Verschiebungsoperatoren (`<<`, `>>`, `>>>`, auch mit `=`) und von 64-Bit-Zugriffen
/// (`getUint64`/`setUint64`, dazu nach Entwurf `getInt64`/`setInt64`, `Uint64List`, `Int64List`) in [code] (ohne
/// Kommentare, siehe [stripComments]). Schließende Typargumente zählen nicht: Ein `<` direkt vor einem Bezeichner
/// öffnet ein Typargument, `>>` bzw. `>>>` schließen zwei bzw. drei offene. `;`, `{` und `}` beenden jede offene
/// Typangabe. Damit wird auch `x>>(y)` gemeldet, `Map<String, List<int>>()` und `Future<List<(int, String)>>` aber nicht.
/// Grenze: Unformatierte Vergleiche wie in `f(a<b, c<d>>e)` (`<` direkt vor einem Bezeichner, danach `>>` in derselben
/// Anweisung) gelten als offene Typargumente und heben die Meldung auf; Ausgleich über `dart format` und Review (R4).
List<(int, String)> shiftFindings(String code) =>
    <(int, String)>[..._int64Findings(code), ..._ShiftScanner(code).run()]..sort((a, b) => a.$1.compareTo(b.$1));

List<String> _ops(String source) => shiftFindings(stripComments(source)).map((f) => f.$2).toList();

/// Regel (a) auf dem Text ohne Kommentare: `package:webcrypto` irgendwo im Code oder in einer Zeichenkette (auch der
/// zweite Teil eines mehrzeiligen bedingten Imports). Erklärende Kommentare zählen nicht.
bool mentionsWebcrypto(String source) => stripComments(source).contains('package:webcrypto');

/// Regel (e) auf dem Text ohne Kommentare: `Random(…)` bzw. `Random.new` (ungesicherter Zufall). Erlaubt ist nur
/// `Random.secure()`; Bezeichner, die auf `Random` enden (z. B. `StorageRandom(`), zählen nicht.
bool usesPlainRandom(String source) => RegExp(r'\bRandom\s*(\(|\.\s*new\b)').hasMatch(stripComments(source));

/// Regel AC-036 (K-2) auf dem Text ohne Kommentare: ein benanntes Argument `random:` (Leerraum vor dem `:` erlaubt).
/// Zeichenketten werden mitgeprüft (konservativ wie Regel (a) von AC 022 (PR 1)); die Deklaration des Parameters
/// (`StorageRandom? random`) hat kein `:` und fällt nicht auf. `_random:` oder `xrandom:` zählen nicht.
bool passesRandomArgument(String source) => RegExp(r'(?<![A-Za-z0-9_$])random\s*:').hasMatch(stripComments(source));

/// Regel AC-036 (K-2) auf dem Text ohne Kommentare: eine Klasse implementiert oder erweitert `StorageRandom` (auch als
/// weiterer Typ einer `implements`-Liste und mit Importpräfix wie `sc.StorageRandom`). Erlaubt nur in
/// `lib/data/storage/storage_crypto.dart`. Jedes Listenelement vor `StorageRandom` ist ein Typname mit optionalem
/// Präfix und optionalen Typargumenten; diese dürfen Kommas, Leerzeichen und Klammern enthalten (z. B.
/// `Comparable<(int, int)>`), aber kein `{`, `}` oder `;`. Eine Typschranke wie `<T extends Object>(StorageRandom r)`
/// zählt nicht: Hinter dem Typ der Schranke folgt `>`, kein `,` einer Liste.
bool implementsStorageRandom(String source) => _implementsStorageRandom.hasMatch(stripComments(source));

final RegExp _implementsStorageRandom = RegExp(
  r'\b(?:implements|extends)\s+'
  r'(?:(?:[A-Za-z_$][\w$]*\.)?[A-Za-z_$][\w$]*(?:<[^{};]*?>)?\s*,\s*)*'
  r'(?:[A-Za-z_$][\w$]*\.)?StorageRandom\b',
);

/// Dateien unter `lib/domain/storage/`, die PR 2a neu anlegt (Positivprobe AC-037).
const List<String> _domainFiles2a = <String>[
  'lib/domain/storage/storage_flags.dart',
  'lib/domain/storage/storage_item.dart',
  'lib/domain/storage/manifest_codec.dart',
  'lib/domain/storage/manifest_view.dart',
  'lib/domain/storage/manifest_ops.dart',
  'lib/domain/storage/storage_key_ring.dart',
  'lib/domain/storage/storage_quota.dart',
  'lib/domain/storage/privacy_rule.dart',
  'lib/domain/storage/storage_paths.dart',
];

void main() {
  final lib = _dartFiles('lib');

  group('Speicherschicht: Ort der Bibliothek und Importregeln (#715)', () {
    test('AC-022 S1-AC7 (a): package:webcrypto nur in storage_crypto.dart und export_cipher.dart (#563), dort tatsächlich importiert', () {
      final users = <String>[
        for (final f in lib)
          if (_directives(f).any((d) => d.contains('package:webcrypto/'))) posix(f.path),
      ];
      expect(users, <String>[_exportCryptoFile, _cryptoFile]);
      // Zusätzlich der Text ohne Kommentare jeder anderen Datei (mehrzeilige bedingte Importe, Zeichenketten).
      final textHits = <String>[
        for (final f in lib)
          if (!users.contains(posix(f.path)) && mentionsWebcrypto(f.readAsStringSync())) posix(f.path),
      ];
      expect(textHits, isEmpty);
    });

    test('AC-022 (a): Selbsttest, der Text ohne Kommentare fängt mehrzeilige bedingte Importe, Kommentare nicht', () {
      const positives = <String>[
        "import 'stub.dart'\n    if (dart.library.js_interop) 'package:webcrypto/webcrypto.dart';",
        "export 'a.dart'\n    if (dart.library.io) 'package:webcrypto/webcrypto.dart';",
        "const lib = 'package:webcrypto';",
      ];
      for (final s in positives) {
        expect(mentionsWebcrypto(s), isTrue, reason: 'nicht gemeldet: $s');
      }
      const negatives = <String>[
        "// package:webcrypto nur in storage_crypto.dart\nimport 'dart:typed_data';",
        '/// Siehe package:webcrypto/webcrypto.dart',
        "/* import 'package:webcrypto/webcrypto.dart'; */",
      ];
      for (final s in negatives) {
        expect(mentionsWebcrypto(s), isFalse, reason: 'fälschlich gemeldet: $s');
      }
    });

    test('AC-022 S1-AC7 (b): package:boring kommt unter lib/ nirgends vor', () {
      final hits = <String>[
        for (final f in lib)
          if (f.readAsStringSync().contains('package:boring')) posix(f.path),
      ];
      expect(hits, isEmpty);
    });

    test('AC-022 S1-AC7 (c): lib/features und lib/ui ohne package:webcrypto, package:crypto/ und /data/storage/', () {
      final hits = <String>[];
      for (final f in <File>[..._dartFiles('lib/features'), ..._dartFiles('lib/ui')]) {
        for (final d in _directives(f)) {
          for (final bad in <String>['package:webcrypto', 'package:crypto/', '/data/storage/']) {
            if (d.contains(bad)) hits.add('${posix(f.path)}: $d');
          }
        }
      }
      expect(hits, isEmpty);
    });

    test('AC-022 S1-AC7 (d): lib/domain/storage ohne dart:io, http, Kryptobibliotheken und fremde Domänenregeln', () {
      const forbidden = <String>[
        'dart:io',
        'package:http',
        'package:webcrypto',
        'package:cryptography',
        'attachment_policy.dart',
        'calendar_event.dart',
        'server.dart',
      ];
      final hits = <String>[];
      for (final f in _dartFiles(_domainStorage)) {
        for (final d in _directives(f)) {
          for (final bad in forbidden) {
            if (d.contains(bad)) hits.add('${posix(f.path)}: $d');
          }
        }
      }
      expect(hits, isEmpty);
    });

    test('AC-022 S1-AC7 (e): lib/data/storage ohne Flutter, cryptography, AES-CBC/-CTR und fillRandomBytes (K-2)', () {
      final hits = <String>[];
      for (final f in _dartFiles(_dataStorage)) {
        for (final d in _directives(f)) {
          for (final bad in <String>['package:flutter/', 'package:cryptography']) {
            if (d.contains(bad)) hits.add('${posix(f.path)}: $d');
          }
        }
        final code = stripComments(f.readAsStringSync());
        for (final id in <String>['AesCbcSecretKey', 'AesCtrSecretKey', 'fillRandomBytes']) {
          if (RegExp('\\b$id\\b').hasMatch(code)) hits.add('${posix(f.path)}: $id');
        }
        if (usesPlainRandom(f.readAsStringSync())) hits.add('${posix(f.path)}: Random() statt Random.secure()');
      }
      expect(hits, isEmpty);
    });

    test('AC-022 (e): Selbsttest, Random() und Random.new werden gemeldet, Random.secure() und Kommentare nicht', () {
      const positives = <String>[
        'final r = Random();',
        'final r = Random(42);',
        'final r = math.Random(7);',
        'final r = Random ();',
        'final make = Random.new;',
        "final s = 'Länge \${Random().nextInt(9)}';",
      ];
      for (final s in positives) {
        expect(usesPlainRandom(s), isTrue, reason: 'nicht gemeldet: $s');
      }
      const negatives = <String>[
        'final r = Random.secure();',
        'final r = math.Random.secure();',
        'final r = QueueStorageRandom(values);',
        'final r = _SecureRandom();',
        'final r = StorageRandom.secure();',
        'factory StorageRandom.secure() = _SecureStorageRandom;',
        'final r = _SecureStorageRandom();',
        'StorageRandom random',
        '// nie Random() verwenden, nur Random.secure()',
        '/* Random(42) */',
      ];
      for (final s in negatives) {
        expect(usesPlainRandom(s), isFalse, reason: 'fälschlich gemeldet: $s');
      }
    });

    test('AC-022 S1-AC7 (f): lib/app, lib/features und lib/ui importieren weder domain/storage noch data/storage', () {
      final hits = <String>[];
      for (final f in <File>[..._dartFiles('lib/app'), ..._dartFiles('lib/features'), ..._dartFiles('lib/ui')]) {
        for (final d in _directives(f)) {
          if (d.contains('domain/storage/') || d.contains('data/storage/')) hits.add('${posix(f.path)}: $d');
        }
      }
      expect(hits, isEmpty);
    });

    test('AC-022 S1-AC7 (g): Positivprobe, beide Ordner existieren und enthalten Dart-Dateien', () {
      expect(_dartFiles(_domainStorage), isNotEmpty, reason: '$_domainStorage fehlt oder ist leer');
      expect(_dartFiles(_dataStorage), isNotEmpty, reason: '$_dataStorage fehlt oder ist leer');
      expect(File(_cryptoFile).existsSync(), isTrue, reason: '$_cryptoFile fehlt');
    });
  });

  group('Speicherschicht: keine Verschiebungen, kein Uint64 (Festlegung 3, #715)', () {
    test('AC-023 S1-AC7: kein <<, >>, >>> (auch mit =), kein getUint64/setUint64 (und kein Int64) in lib/domain/storage und lib/data/storage', () {
      final files = <File>[..._dartFiles(_domainStorage), ..._dartFiles(_dataStorage)];
      expect(files, isNotEmpty, reason: 'ein leerer Lauf prüft nichts');
      final hits = <String>[];
      for (final f in files) {
        final code = stripComments(f.readAsStringSync());
        for (final (at, op) in shiftFindings(code)) {
          final line = '\n'.allMatches(code.substring(0, at)).length + 1;
          hits.add('${posix(f.path)}:$line: $op');
        }
      }
      expect(hits, isEmpty);
    });

    test('AC-023: Selbsttest, das Muster meldet die zehn Positivbeispiele aus AC-023', () {
      const expected = <String, List<String>>{
        'a << 1': <String>['<<'],
        'a<<32': <String>['<<'],
        'x <<= 2': <String>['<<='],
        'len >> 32': <String>['>>'],
        'len>>8': <String>['>>'],
        'x >>> 1': <String>['>>>'],
        'x >>= 8': <String>['>>='],
        'x >>>= 1': <String>['>>>='],
        'getUint64(0)': <String>['getUint64'],
        'setUint64(0, v)': <String>['setUint64'],
      };
      expected.forEach((source, ops) {
        expect(_ops(source), ops, reason: 'Quelle: $source');
      });
    });

    test('AC-023: Selbsttest, weitere Fundstellen (Ausdrücke, Interpolation, Strings, 64-Bit-Typen) werden gemeldet', () {
      const expected = <String, List<String>>{
        'final h = (len + 0xffff) >> 16;': <String>['>>'],
        'final m = <List<int>>[a >> 2];': <String>['>>'],
        'final t = List<int>.filled(2, 0)..[0] = len >> 32;': <String>['>>'],
        'x>>(y)': <String>['>>'],
        "final s = 'Länge \${len >> 8}';": <String>['>>'],
        "const s = 'a >> b';": <String>['>>'],
        "f('https://x'); a << 1;": <String>['<<'],
        'getInt64(0)': <String>['getInt64'],
        'setInt64(0, v)': <String>['setInt64'],
        'Uint64List(2)': <String>['Uint64List'],
        'Int64List(2)': <String>['Int64List'],
      };
      expected.forEach((source, ops) {
        expect(_ops(source), ops, reason: 'Quelle: $source');
      });
    });

    test('AC-023: Selbsttest, die acht Negativbeispiele aus AC-023 und Kommentare werden nicht gemeldet', () {
      const negatives = <String>[
        'List<List<int>>',
        'List<List<List<int>>>',
        'Map<String, List<int>>',
        '<List<int>>[]',
        'Future<List<Uint8List>> f()',
        'a >= b',
        'a > b',
        '(x) => x',
        // weitere Typargumente und Vergleiche
        'final List<List<int?>> x = <List<int?>>[];',
        'Future<Map<String, List<int>>> load() async => <String, List<int>>{};',
        'final m = Map<String, List<int>>();',
        'if (a < b && c > d) {}',
        'Map<String,\n    List<int>> split;',
        // Record-Typ als Typargument (`<(` öffnet ein Typargument)
        'Future<List<(int, String)>> f()',
        'final x = <(int, List<int>)>[];',
        // Kommentare
        '// a << 1',
        '/* x >> 32 */',
        '/// len >>> 1',
        '// nie len >> 32 verwenden, nur ~/ und %',
        '/// Zerlegung ohne << und ohne getUint64',
        '/* x >>> 1 /* geschachtelt << */ */',
        "final u = 'https://x'; // a << 1",
      ];
      for (final s in negatives) {
        expect(_ops(s), isEmpty, reason: 'fälschlich gemeldet: $s');
      }
    });

    test('AC-023: Selbsttest, der Kommentarfilter lässt Code und Zeichenketten unverändert', () {
      const code = "final s = 'a // b'; // Kommentar\nfinal t = r'\\'; /* x */ final u = '''\n<<\n''';";
      expect(stripComments(code), "final s = 'a // b'; \nfinal t = r'\\';   final u = '''\n<<\n''';");
    });
  });

  // #715 PR 2a: Schalter (Q-03 von PR 1), Regel gegen `random:` (K-2) und Positivprobe der neuen Domänendateien.
  group('Speicherschicht: Schalter und Zufall, neue Domänendateien (#715 PR 2a)', () {
    const flagsFile = 'lib/domain/storage/storage_flags.dart';

    test('AC-035 S1-AC7: StorageFlags.enabled == false', () {
      expect(StorageFlags.enabled, isFalse);
    });

    test('AC-035 S1-AC7: storage_flags.dart folgt dem Muster von ContactFlags (privater Konstruktor, static const bool enabled = false)', () {
      expect(File(flagsFile).existsSync(), isTrue, reason: '$flagsFile fehlt');
      final code = stripComments(readNormalized(flagsFile));
      expect(code, contains('class StorageFlags'));
      expect(RegExp(r'const\s+StorageFlags\._\(\)\s*;').hasMatch(code), isTrue, reason: 'privater const-Konstruktor');
      expect(RegExp(r'static\s+const\s+bool\s+enabled\s*=\s*false\s*;').hasMatch(code), isTrue);
    });

    test('AC-035 S1-AC7: Dart-Doc von storage_flags.dart nennt die Freigabe-Bedingung (S2, S5, S4, Löschmarken, -O4, Firefox, Safari, Geräte)', () {
      final doc = readNormalized(flagsFile)
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.startsWith('///'))
          .join(' ');
      for (final term in <String>['S2', 'S5', 'S4', 'Löschmarken', '-O4', 'Firefox', 'Safari', 'Geräte']) {
        expect(doc, contains(term), reason: 'Dart-Doc nennt „$term“ nicht');
      }
    });

    test('AC-036 S1-AC7: unter lib/ übergibt kein Aufruf und keine Zeichenkette außerhalb von Kommentaren random:', () {
      expect(lib, isNotEmpty, reason: 'ein leerer Lauf prüft nichts');
      final hits = <String>[
        for (final f in lib)
          if (passesRandomArgument(f.readAsStringSync())) posix(f.path),
      ];
      expect(hits, isEmpty);
    });

    test('AC-036 S1-AC7: implements/extends StorageRandom steht unter lib/ nur in storage_crypto.dart', () {
      final hits = <String>[
        for (final f in lib)
          if (implementsStorageRandom(f.readAsStringSync())) posix(f.path),
      ];
      expect(hits, <String>[_cryptoFile], reason: 'nur _SecureStorageRandom in $_cryptoFile');
    });

    test('AC-036 S1-AC7: Selbsttest, das Muster meldet random:-Argumente, Zeichenketten und eigene StorageRandom', () {
      const randomArgs = <String>[
        'StorageCrypto(random: r)',
        'BlobUploader(remote: x, random: r)',
        'f(random:r)',
        "const s = 'random: ';",
      ];
      for (final s in randomArgs) {
        expect(passesRandomArgument(s), isTrue, reason: 'nicht gemeldet: $s');
      }
      expect(implementsStorageRandom('class W implements StorageRandom {}'), isTrue, reason: 'implements nicht gemeldet');
      expect(implementsStorageRandom('class W extends StorageRandom {}'), isTrue, reason: 'extends nicht gemeldet');
      expect(implementsStorageRandom('class W implements Comparable<W>, StorageRandom {}'), isTrue,
          reason: 'StorageRandom als weiterer Typ der implements-Liste nicht gemeldet');
      const withPrefixOrRecord = <String>[
        'class W implements sc.StorageRandom {}',
        'class W extends sc.StorageRandom {}',
        'class W implements Comparable<W>, sc.StorageRandom {}',
        'class W implements Comparable<(int, int)>, StorageRandom {}',
        'class W implements a.Comparable<Map<String, (int, int)>>, b.Other, sc.StorageRandom {}',
        'class W extends Base with M implements Comparable<W>,\n    StorageRandom {}',
      ];
      for (final s in withPrefixOrRecord) {
        expect(implementsStorageRandom(s), isTrue, reason: 'nicht gemeldet: $s');
      }
    });

    test('AC-036 S1-AC7: Selbsttest, das Muster meldet nicht Aufrufe ohne random:, die Deklaration und Kommentare', () {
      const negatives = <String>[
        'StorageCrypto()',
        '{StorageRandom? random}',
        'final StorageRandom random;',
        '// StorageCrypto(random: r)',
        "/// Beispiel: 'random: '",
      ];
      for (final s in negatives) {
        expect(passesRandomArgument(s), isFalse, reason: 'fälschlich gemeldet: $s');
        expect(implementsStorageRandom(s), isFalse, reason: 'fälschlich als StorageRandom gemeldet: $s');
      }
      expect(implementsStorageRandom('// class W implements StorageRandom {}'), isFalse, reason: 'Kommentar');
      expect(implementsStorageRandom('void f<T extends Object>(StorageRandom r) {}'), isFalse, reason: 'Typschranke');
      const otherNegatives = <String>[
        'void f<T extends Comparable<(int, int)>>(StorageRandom r) {}',
        'void f<T extends sc.Base>(sc.StorageRandom r) {}',
        'void f<T extends Object, U>(StorageRandom r) {}',
        'class W implements MyStorageRandom {}',
        'class W implements sc.StorageRandomFactory {}',
        'class W extends Base<StorageRandom> {}',
        '// class W implements sc.StorageRandom {}',
      ];
      for (final s in otherNegatives) {
        expect(implementsStorageRandom(s), isFalse, reason: 'fälschlich als StorageRandom gemeldet: $s');
      }
    });

    test('AC-037 S1-AC7: Positivprobe, die geprüften Dateien enthalten manifest_codec.dart, manifest_ops.dart und storage_quota.dart', () {
      final checked = <String>[
        for (final f in <File>[..._dartFiles(_domainStorage), ..._dartFiles(_dataStorage)]) posix(f.path),
      ];
      for (final path in <String>[
        'lib/domain/storage/manifest_codec.dart',
        'lib/domain/storage/manifest_ops.dart',
        'lib/domain/storage/storage_quota.dart',
      ]) {
        expect(checked, contains(path), reason: '$path wird von AC 022 (PR 1) und AC 023 (PR 1) nicht geprüft');
      }
      for (final path in _domainFiles2a) {
        expect(checked, contains(path), reason: 'neue Domänendatei $path fehlt oder wird nicht geprüft');
      }
    });

    test('AC-037 S1-AC7: lib/domain/permissions.dart importiert weder data/storage noch package:webcrypto', () {
      const permissions = 'lib/domain/permissions.dart';
      final directives = _directives(File(permissions));
      expect(directives, isNotEmpty, reason: '$permissions hat keine Importe; die Speicherrechte fehlen');
      final hits = <String>[
        for (final d in directives)
          if (d.contains('data/storage') || d.contains('package:webcrypto')) d,
      ];
      expect(hits, isEmpty);
      expect(mentionsWebcrypto(File(permissions).readAsStringSync()), isFalse);
      // Die Speicherrechte stützen sich auf die Bereichstypen der Domäne (A-02); daran ist belegt, dass die geprüfte
      // Datei die geänderte Fassung ist.
      expect(directives.any((d) => d.contains('storage/storage_area.dart')), isTrue, reason: 'A-02: Import von StorageArea');
    });
  });

  // #715 PR 2a, AC-085 (Fassung für 2a): Hier stehen nur Teile, die auch nach 2a gelten dürfen und keine nach AC-085
  // zulässige spätere Änderung sperren: die fünf entfernten Ordnerpfade (#709) und die öffentlichen Signaturen von
  // `storage_area.dart` aus PR 1 (ergänzen bleibt erlaubt). Alles, was AC-085 nur als Bedingung an den Diff dieses PRs
  // gegen `c02970cd` stellt, wird per Befehl mit Ausgabe im Testbericht nachgewiesen (Q-04): Namensliste, unveränderte
  // Dateien, in `storage_area.dart` nur Zeile 4 (bei `==` auch Z. 11–12) geändert, in dieser Datei nur Kommentarzeilen,
  // `docs/ENTSCHEIDUNGEN.md` nur hinzugefügte Zeilen, Statuszeile der FS. Darum prüft diese Gruppe weder die
  // Abwesenheit von `==`/`hashCode` noch den Wortlaut der Kommentare noch die Zahl der Getter und Felder; ein `==`
  // auf Bereichen (etwa in 2b) bleibt damit möglich.
  group('Speicherschicht: Bestand und Wächter #709 (#715 PR 2a, Teil von AC-085)', () {
    test('AC-085 (Teil; Diff-Teile per Befehl, Q-04): die Testdateien von 2a und alle Dateien der Speicher-Testordner enthalten keinen der fünf entfernten Ordnerpfade', () {
      final files = <String>{
        ..._ac085TestFiles2a,
        for (final dir in _ac085StorageTestDirs)
          if (Directory(dir).existsSync())
            for (final f in Directory(dir).listSync(recursive: true, followLinks: false).whereType<File>()) posix(f.path),
      }.toList()
        ..sort();
      final missing = <String>[for (final p in _ac085TestFiles2a) if (!File(p).existsSync()) p];
      expect(missing, isEmpty, reason: 'Testdateien von 2a fehlen (Arbeitsverzeichnis?)');
      expect(files, contains(_ac085Self), reason: 'diese Datei muss sich selbst mitprüfen');
      expect(files.length, greaterThan(_ac085TestFiles2a.length), reason: 'Speicher-Testordner nicht gefunden');
      expect(ac085Findings(files), isEmpty, reason: '#709 (E-116): Ordner liegen nur lokal beim Herausgeber');
    });

    test('AC-085 (Teil; Selbsttest): jedes Muster wird gemeldet, auch direkt hinter test/; Dateiname mit Unterstrich und fremde Pfade nicht', () {
      for (final pattern in _ac085Removed) {
        expect(ac085PatternsIn('a $pattern/x.md'), <String>[pattern], reason: 'nicht gemeldet: $pattern');
        // Anders als removed_paths_test.dart: auch ein Vorkommen direkt hinter „test/“ zählt (AC-085 kennt keine Ausnahme).
        expect(ac085PatternsIn('test/$pattern'), <String>[pattern], reason: 'hinter test/ nicht gemeldet: $pattern');
      }
      const negatives = <String>[
        'integration_test/' 'store_' 'screenshots_test.dart',
        'https://play.google.com/' 'store/apps/details?id=x',
        'docs/' 'export_compliance.md',
        'store/' 'privac',
      ];
      for (final s in negatives) {
        expect(ac085PatternsIn(s), isEmpty, reason: 'fälschlich gemeldet: $s');
      }

      // Kontrolldatei im temporären Ordner: Die Dateiprüfung meldet Pfad und Muster.
      final dir = Directory.systemTemp.createTempSync('fn_ac085');
      addTearDown(() => dir.deleteSync(recursive: true));
      final control = File('${dir.path}/control.dart')..writeAsStringSync("// '" 'docs/' 'export-compliance' "/x.md'\n");
      final clean = File('${dir.path}/clean.dart')..writeAsStringSync('// nichts\n');
      expect(
        ac085Findings(<String>[posix(control.path), posix(clean.path)]),
        <String>['${posix(control.path)}: ' 'docs/' 'export-compliance'],
      );
    });

    test('AC-085 (Teil; Selbsttest): diese Datei enthält keines der Muster als ein Literal', () {
      final source = readNormalized(_ac085Self);
      expect(ac085PatternsIn(source), isEmpty, reason: 'Muster aus zwei Literalen zusammensetzen');
    });

    test('AC-085 (Teil; Diff-Teile per Befehl, Q-04): storage_area.dart behält jede öffentliche Signatur aus PR 1', () {
      expect(ac085MissingAreaSignatures(readNormalized(_ac085AreaFile)), isEmpty);
    });

    test('AC-085 (Teil; Selbsttest): die Signaturprüfung meldet geänderte Signaturen, Kommentare zählen nicht', () {
      final original = readNormalized(_ac085AreaFile);
      expect(ac085MissingAreaSignatures(original.replaceFirst('PrivateArea(String personId)', 'PrivateArea(String id)')),
          <String>['PrivateArea(String personId)']);
      expect(ac085MissingAreaSignatures(original.replaceFirst('String get areaLabel;', 'String get label;')),
          <String>['String get areaLabel;']);
      expect(ac085MissingAreaSignatures('// sealed class StorageArea {'), contains('sealed class StorageArea {'));
    });

    test('AC-085 (Teil; Selbsttest): nach AC-085 zulässige Ergänzungen (== mit hashCode, neuer Kommentar, neues Mitglied) melden nichts', () {
      final original = readNormalized(_ac085AreaFile);
      expect(ac085MissingAreaSignatures(original), isEmpty, reason: 'Vorbedingung: Stand aus PR 1 vollständig');
      final extended = original
          .replaceFirst(
            "String get areaLabel => 'shared';",
            "String get areaLabel => 'shared';\n\n  @override\n  bool operator ==(Object other) => other is SharedArea;\n\n"
                '  @override\n  int get hashCode => 1;',
          )
          .replaceFirst('Kein `==` und kein eigenes', 'Mit `==` und ohne eigenes')
          .replaceFirst(
            'sealed class ManifestArea implements StorageArea {}',
            'sealed class ManifestArea implements StorageArea {\n  bool get hasManifest => true;\n}',
          );
      expect(
        extended,
        allOf(contains('bool operator ==(Object other)'), contains('Mit `==` und ohne eigenes'), contains('hasManifest')),
        reason: 'Vorbedingung: alle drei Ergänzungen greifen',
      );
      expect(ac085MissingAreaSignatures(extended), isEmpty);
    });
  });
}

/// Diese Datei (AC-085, Selbstprüfung).
const String _ac085Self = 'test/architecture_storage_test.dart';

/// Neue bzw. geänderte Dateien von 2a unter `test/` (Stand des Design-Gates); jede muss vorhanden sein.
const List<String> _ac085TestFiles2a = <String>[
  _ac085Self,
  'test/data/storage/manifest_benchmark_test.dart',
  'test/docs/storage_domain_docs_test.dart',
  'test/domain/storage/manifest_codec_test.dart',
  'test/domain/storage/manifest_ops_test.dart',
  'test/domain/storage/manifest_view_test.dart',
  'test/domain/storage/privacy_rule_test.dart',
  'test/domain/storage/storage_key_ring_test.dart',
  'test/domain/storage/storage_paths_test.dart',
  'test/domain/storage/storage_permissions_test.dart',
  'test/domain/storage/storage_quota_test.dart',
  'test/fixtures/storage/storage_items.dart',
];

/// Ordner, deren Dateien (jede Dateiart) zusätzlich geprüft werden: fängt neue Dateien von 2a dort ohne Listenpflege.
const List<String> _ac085StorageTestDirs = <String>[
  'test/domain/storage',
  'test/data/storage',
  'test/fixtures/storage',
];

/// Die fünf Ordner aus AC-085 (#709), je aus zwei Literalen, damit diese Datei sich nicht selbst trifft.
const List<String> _ac085Removed = <String>[
  'store/' 'privacy',
  'store/' 'metadata',
  'store/' 'drafts',
  'store/' 'screenshots',
  'docs/' 'export-compliance',
];

/// Die in [text] wörtlich enthaltenen Muster aus [_ac085Removed], in Listenreihenfolge, ohne Ausnahme für „test/“.
List<String> ac085PatternsIn(String text) => <String>[for (final p in _ac085Removed) if (text.contains(p)) p];

/// Befunde „Pfad: Muster, …“ je Datei aus [paths] (Bytes einzeln als Zeichen gelesen, jede Dateiart).
List<String> ac085Findings(Iterable<String> paths) => <String>[
      for (final path in paths)
        if (ac085PatternsIn(String.fromCharCodes(File(path).readAsBytesSync())) case final hits when hits.isNotEmpty)
          '$path: ${hits.join(', ')}',
    ];

const String _ac085AreaFile = 'lib/domain/storage/storage_area.dart';

/// Öffentliche Signaturen von `storage_area.dart` auf `c02970cd` (Leerraum zu einem Leerzeichen zusammengefasst).
/// Klassenköpfe enden mit `{`, damit neue Mitglieder („wird nur ergänzt“, AC-085) nicht als Änderung gelten.
const List<String> _ac085AreaSignatures = <String>[
  'sealed class StorageArea {',
  'int get kindByte;',
  'String get areaLabel;',
  'sealed class ManifestArea implements StorageArea {',
  'final class SharedArea extends StorageArea implements ManifestArea {',
  'const SharedArea() : super._();',
  'final class PrivateArea extends StorageArea implements ManifestArea {',
  'PrivateArea(String personId)',
  'final class AttachmentArea extends StorageArea {',
  'AttachmentArea(String personId)',
];

/// Signaturen aus [_ac085AreaSignatures], die im Code ohne Kommentare von [source] fehlen. Keine Zählung von Gettern
/// oder Feldern und keine Prüfung auf Abwesenheit: Ergänzungen sperrt AC-085 nicht.
List<String> ac085MissingAreaSignatures(String source) {
  final code = stripComments(source).replaceAll(RegExp(r'\s+'), ' ');
  return <String>[for (final s in _ac085AreaSignatures) if (!code.contains(s)) s];
}

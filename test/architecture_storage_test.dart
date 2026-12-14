import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/text_norm.dart';

// #715 S1-AC7 (PR 1 von 2) mit den Festlegungen 3 und 6 der Prüfer (Fassung 5): Ort der Kryptobibliothek,
// Importregeln der Speicherschicht und keine Verschiebungsoperatoren in ihr (dart2js-Falle ab 2^32).
// `test/architecture_test.dart` bleibt unverändert; die Prüfung `StorageFlags.enabled == false` kommt mit PR 2 (Q-03).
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

void main() {
  final lib = _dartFiles('lib');

  group('Speicherschicht: Ort der Bibliothek und Importregeln (#715)', () {
    test('AC-022 S1-AC7 (a): package:webcrypto nur in lib/data/storage/storage_crypto.dart, dort tatsächlich importiert', () {
      final users = <String>[
        for (final f in lib)
          if (_directives(f).any((d) => d.contains('package:webcrypto/'))) posix(f.path),
      ];
      expect(users, <String>[_cryptoFile]);
      // Zusätzlich der Text ohne Kommentare jeder anderen Datei (mehrzeilige bedingte Importe, Zeichenketten).
      final textHits = <String>[
        for (final f in lib)
          if (posix(f.path) != _cryptoFile && mentionsWebcrypto(f.readAsStringSync())) posix(f.path),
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
}

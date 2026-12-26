import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #766: Jeder `AlertDialog` der App hat `scrollable: true`. Ohne das stehen Titel und Tasten fest und der Inhalt bekommt nur
/// die Resthöhe: Bei großer Schrift wird ein Text ohne Fehlermeldung abgeschnitten, ein Eingabefeld ist bei offener Tastatur
/// nicht mehr erreichbar. Ein eigener `SingleChildScrollView` als `content` genügt nicht, denn auch er bekommt nur die Resthöhe.
///
/// Grenze: Der Wächter liest den Quelltext unter `lib/`. Er kennt keine eigenen Hüllen um `AlertDialog` aus Paketen und prüft
/// nicht, ob die feststehenden Tasten genug Platz lassen; das misst `test/features/dialog_scroll_test.dart` an vier Dialogen.
void main() {
  test('jeder AlertDialog unter lib/ hat scrollable: true und keinen eigenen Bildlauf als content', () {
    final faults = <String>[];
    var dialogs = 0;
    final files = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.contains('l10n/gen/'));
    for (final f in files) {
      final (count, found) = _check(f.readAsStringSync());
      dialogs += count;
      faults.addAll(found.map((e) => '${f.path}:$e'));
    }
    expect(faults, isEmpty);
    expect(dialogs, greaterThan(30), reason: 'Der Wächter findet die Dialoge nicht mehr');
  });

  group('Der Wächter erkennt', () {
    List<String> faults(String source) => _check(source).$2;

    test('fehlendes scrollable, auch ohne content, bei adaptive und new', () {
      expect(faults("AlertDialog(title: Text('a'), content: Text('b'))"), hasLength(1));
      expect(faults("AlertDialog(title: Text('a'))"), hasLength(1));
      expect(faults("const AlertDialog.adaptive(content: Text('b'))"), hasLength(1));
      expect(faults("AlertDialog.new(content: Text('b'))"), hasLength(1));
      expect(faults("\n\nAlertDialog(\n  content: Text('b'),\n)"), <String>['3: scrollable: true fehlt']);
    });

    test('scrollable nur in einem inneren Widget, mit anderem Wert, im Text oder im Kommentar', () {
      expect(faults('AlertDialog(content: TabBar(scrollable: true))'), hasLength(1));
      expect(faults('AlertDialog(scrollable: false, content: x)'), hasLength(1));
      expect(faults('AlertDialog(scrollable: true && kurz, content: x)'), hasLength(1));
      expect(faults("AlertDialog(content: Text(', scrollable: true,'))"), hasLength(1));
      expect(faults('AlertDialog(\n// scrollable: true,\n/* scrollable: true, */ content: x)'), hasLength(1));
    });

    test('einen SingleChildScrollView als content trotz scrollable: true', () {
      expect(faults('AlertDialog(scrollable: true, content: SingleChildScrollView(child: x))'), <String>['1: SingleChildScrollView als content']);
      expect(faults('AlertDialog(scrollable: true, content: const SingleChildScrollView(child: x))'), hasLength(1));
    });

    test('jeden Dialog einer Datei, auch verschachtelt', () {
      final (count, found) = _check('AlertDialog(scrollable: true, content: x); AlertDialog(content: y)');
      expect(count, 2);
      expect(found, <String>['1: scrollable: true fehlt']);
      expect(faults('AlertDialog(scrollable: true, actions: [B(onPressed: () => f(AlertDialog(content: y)))])'), hasLength(1));
    });

    test('richtige Dialoge als richtig, trotz Klammern und Anführungszeichen in Texten', () {
      expect(faults("AlertDialog(title: Text('a) (b'), scrollable: true, content: Text(\"c')\"))"), isEmpty);
      expect(faults(r"AlertDialog(title: Text('a ${f('x)', {1: '}'})} b)'), scrollable: true)"), isEmpty);
      expect(faults(r"AlertDialog(title: Text(r'a\'), scrollable: true)"), isEmpty);
      expect(faults("AlertDialog(title: Text('''a' ) b'''), scrollable: true)"), isEmpty);
      expect(faults('AlertDialog(scrollable: true, content: Column(children: [SingleChildScrollView(child: x)]))'), isEmpty);
    });

    test('keine Dialoge in Kommentaren, Texten und anderen Namen', () {
      expect(_check("// AlertDialog(content: x)\nfinal a = 'AlertDialog(content: x)'; MyAlertDialog(content: x); find.byType(AlertDialog);").$1, 0);
    });
  });
}

/// Zahl der Dialoge in [source] und je Verstoß „Zeile: Grund“.
(int, List<String>) _check(String source) {
  final code = _mask(source);
  final faults = <String>[];
  var count = 0;
  for (final m in RegExp(r'\bAlertDialog(\.adaptive|\.new)?\(').allMatches(code)) {
    count++;
    final line = '\n'.allMatches(code.substring(0, m.start)).length + 1;
    final args = _arguments(code, m.end);
    if (!args.any(RegExp(r'^scrollable\s*:\s*true$').hasMatch)) faults.add('$line: scrollable: true fehlt');
    if (args.any(RegExp(r'^content\s*:\s*(const\s+)?SingleChildScrollView\b').hasMatch)) faults.add('$line: SingleChildScrollView als content');
  }
  return (count, faults);
}

/// Argumente der obersten Ebene eines Aufrufs; [start] steht hinter der öffnenden Klammer.
List<String> _arguments(String code, int start) {
  final args = <String>[];
  var depth = 0;
  var from = start;
  for (var i = start; i < code.length; i++) {
    final c = code[i];
    if ('([{'.contains(c)) {
      depth++;
    } else if (')]}'.contains(c)) {
      if (depth-- == 0) return args..add(code.substring(from, i).trim());
    } else if (c == ',' && depth == 0) {
      args.add(code.substring(from, i).trim());
      from = i + 1;
    }
  }
  fail('Ende des Aufrufs nicht gefunden');
}

/// Ersetzt Kommentare und Zeichenketten (samt `${…}`) durch Leerzeichen. Länge und Zeilen bleiben gleich.
String _mask(String s) {
  final out = StringBuffer();
  void blank(int from, int to) => out.write(s.substring(from, to).replaceAll(RegExp(r'[^\n]'), ' '));
  var i = 0;
  while (i < s.length) {
    final end = _skip(s, i);
    if (end > i) {
      blank(i, end);
      i = end;
    } else {
      out.write(s[i++]);
    }
  }
  return out.toString();
}

/// Ende des Kommentars oder der Zeichenkette ab [i]; [i] selbst, wenn dort nichts davon beginnt.
int _skip(String s, int i) {
  if (s.startsWith('//', i)) {
    final e = s.indexOf('\n', i);
    return e < 0 ? s.length : e;
  }
  if (s.startsWith('/*', i)) return s.indexOf('*/', i + 2) + 2;
  final raw = s[i] == 'r' && i + 1 < s.length && '\'"'.contains(s[i + 1]) && (i == 0 || !RegExp(r'\w').hasMatch(s[i - 1]));
  final q = raw ? i + 1 : i;
  if (!'\'"'.contains(s[q])) return i;
  final quote = s.startsWith(s[q] * 3, q) ? s[q] * 3 : s[q];
  var j = q + quote.length;
  while (!s.startsWith(quote, j)) {
    if (!raw && s[j] == r'\') {
      j += 2;
    } else if (!raw && s.startsWith(r'${', j)) {
      j += 2;
      for (var depth = 1; depth > 0;) {
        final e = _skip(s, j);
        if (e > j) {
          j = e;
          continue;
        }
        if (s[j] == '{') depth++;
        if (s[j] == '}') depth--;
        j++;
      }
    } else {
      j++;
    }
  }
  return j + quote.length;
}

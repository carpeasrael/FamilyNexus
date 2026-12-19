import 'dart:convert';
import 'dart:typed_data';

import 'package:family_nexus/domain/storage/manifest_codec.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:family_nexus/domain/storage/storage_item.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_items.dart';
import '../../fixtures/storage/storage_vectors.dart';

// #715 PR 2a (S1-AC8, Lösung 4.5): Codec v1 mit Strukturregeln, Zahlregel, Größe und `ManifestGuard`.
// Kontext der Dekodierung ist F aus V, `shared`, Kopf-Epoche 3, sofern nicht anders genannt.
// Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`. Für die Verschiebungsfalle der Grenzfälle ab 2^32
// zählt der DDC-Lauf (Festlegung 3). Fälle mit 10 000 Einträgen haben ein höheres `timeout` (D-5), gleiche Erwartungen.

Matcher _fails(ManifestError error) =>
    throwsA(isA<ManifestException>().having((e) => e.error, 'error', error));

void _expectError(Uint8List bytes, ManifestError error, {ManifestArea area = const SharedArea(), int headerEpoch = 3}) {
  expect(() => decodeIn(bytes, area: area, headerEpoch: headerEpoch), _fails(error));
}

/// Gültiges Manifest mit einer lebenden Datei (Kontext F, `shared`, Epoche 3, `rev` 17).
Map<String, Object?> _valid() => manifestJson(<Object?>[fileJson()]);

/// [_valid] ohne das Feld [field] oben.
Map<String, Object?> _without(String field) => _valid()..remove(field);

/// [_valid] mit `field: value` oben.
Map<String, Object?> _with(String field, Object? value) => _valid()..[field] = value;

/// Manifest mit genau einem Eintrag [entry].
Uint8List _oneEntry(Map<String, Object?> entry) => jsonBytes(manifestJson(<Object?>[entry]));

/// JSON von [value], in dem die Zeichenkette `"<placeholder>"` durch das wörtliche Token [token] ersetzt ist
/// (Zahl-Token wie `1.0`, `1e3` oder `9.466848e11`, die `jsonEncode` nicht schreibt).
Uint8List _withToken(Object? value, String placeholder, String token) {
  final text = jsonEncode(value);
  expect(text, contains('"$placeholder"'));
  return rawJson(text.replaceFirst('"$placeholder"', token));
}

/// Zahl-Token eines JSON-Texts außerhalb von Zeichenketten. Ein Token beginnt mit `-` oder einer Ziffer (JSON-Grammatik)
/// und läuft über `[0-9.eE+-]`; die Literale `true`, `false` und `null` sind keine Zahl-Token (ihr `e` zählt nicht).
List<String> _numberTokens(String json) {
  const digits = '0123456789';
  const numberChars = '0123456789.eE+-';
  final out = <String>[];
  var i = 0;
  while (i < json.length) {
    final c = json[i];
    if (c == '"') {
      i++;
      while (i < json.length && json[i] != '"') {
        i += json[i] == r'\' ? 2 : 1;
      }
      i++;
      continue;
    }
    if (c == '-' || digits.contains(c)) {
      final start = i;
      i++;
      while (i < json.length && numberChars.contains(json[i])) {
        i++;
      }
      out.add(json.substring(start, i));
      continue;
    }
    i++;
  }
  return out;
}

const String _p = vPerson;

const Timeout _long = Timeout(Duration(minutes: 5));

void main() {
  group('AC-038 S1-AC8: Rundlauf, Feldsätze, Ganzzahl-Token', () {
    final input = manifestOf(
      <StorageItem>[
        dirItem(id: hexId(1), name: 'Fotos'),
        fileItem(
          id: hexId(2),
          parent: hexId(1),
          name: 'Zeugnis.pdf',
          size: 65537,
          blob: hexId(0x22),
          key: keyB64(0x77),
          sha256: shaHex(0x99),
          owner: kid,
          by: mod,
          v: 3,
          created: tOld,
          ts: tNow,
        ),
        fileMark(id: hexId(3), blob: hexId(0x33)),
        dirMark(id: hexId(4)),
      ],
      epoch: 3,
      rev: 17,
    );

    test('AC-038 S1-AC8: kodiert und dekodiert ergibt dieselben Werte', () {
      final bytes = ManifestCodec.encode(input);
      final back = decodeIn(bytes);
      expect(back.family, vFamily);
      expect(back.area, isA<SharedArea>());
      expect(back.epoch, 3);
      expect(back.rev, 17);
      expect(back.entries.map(fieldsOf).toList(), input.entries.map(fieldsOf).toList());
      expect(ManifestCodec.encode(back), bytes, reason: 'zweite Kodierung byte-gleich');
    });

    test('AC-038 S1-AC8: Feldsätze genau: Löschmarke, lebender Ordner, lebende Datei', () {
      final json = jsonDecode(utf8.decode(ManifestCodec.encode(input))) as Map<String, Object?>;
      expect(json.keys.toSet(), <String>{'v', 'family', 'area', 'epoch', 'rev', 'entries'});
      expect(json['v'], 1);
      expect(json['area'], 'shared');
      final entries = (json['entries']! as List<Object?>).cast<Map<String, Object?>>();
      const mark = <String>{'id', 'kind', 'v', 'del', 'owner', 'by', 'created', 'ts', 'parent'};
      expect(entries[0].keys.toSet(), <String>{...mark, 'name'}, reason: 'lebender Ordner');
      expect(
        entries[1].keys.toSet(),
        <String>{...mark, 'name', 'mime', 'size', 'enc', 'blob', 'key', 'sha256'},
        reason: 'lebende Datei',
      );
      expect(entries[2].keys.toSet(), <String>{...mark, 'blob'}, reason: 'Löschmarke einer Datei');
      expect(entries[3].keys.toSet(), mark, reason: 'Löschmarke eines Ordners');
      expect(entries[0]['kind'], 'dir');
      expect(entries[1]['kind'], 'file');
      expect(entries[2]['del'], isTrue);
      expect(entries[1]['del'], isFalse);
    });

    test('AC-038 S1-AC8: "v":1.0 und "rev":1e3 werden zu "v":1 und "rev":1000; kein Zahl-Token mit . e E', () {
      final text = jsonEncode(manifestJson(<Object?>[fileJson()], v: '__V__', rev: '__REV__'))
          .replaceFirst('"__V__"', '1.0')
          .replaceFirst('"__REV__"', '1e3');
      final back = decodeIn(rawJson(text));
      expect(back.rev, 1000);
      final out = utf8.decode(ManifestCodec.encode(back));
      final top = jsonDecode(out) as Map<String, Object?>;
      expect(top['v'], 1);
      expect(top['rev'], 1000);
      expect(out, contains('"rev":1000'));
      final tokens = _numberTokens(out);
      expect(tokens, isNotEmpty);
      for (final t in tokens) {
        expect(t, isNot(matches(RegExp('[.eE]'))), reason: 'Zahl-Token „$t“');
      }
    });

    test('AC-038 S1-AC8: Selbsttest der Token-Hilfe: true, false, null und Zeichenketten ergeben keine Zahl-Token', () {
      expect(_numberTokens('{"a":false,"b":true,"c":null,"d":1}'), <String>['1']);
      expect(_numberTokens(r'{"s":"x1.5e","k":"a\"1e3","x":7}'), <String>['7']);
    });

    test('AC-038 S1-AC8: Selbsttest der Token-Hilfe: 1.0, 1e3, -2 und 4E+2 werden als Zahl-Token erkannt', () {
      expect(_numberTokens('{"v":1.0,"rev":1e3,"n":-2,"m":[3,4E+2]}'), <String>['1.0', '1e3', '-2', '3', '4E+2']);
      expect(_numberTokens('[1.0]'), <String>['1.0']);
      expect(_numberTokens('[1e3]'), <String>['1e3']);
    });

    test('AC-038 S1-AC8: Ausgabe ist gültiges UTF-8-JSON mit einem Objekt auf oberster Ebene', () {
      final bytes = ManifestCodec.encode(input);
      final text = utf8.decode(bytes, allowMalformed: false);
      expect(jsonDecode(text), isA<Map<String, Object?>>());
    });

    test('AC-038 S1-AC8: fremder Ordner mit einzelnem Surrogat im Namen: dekodieren, kodieren, dekodieren ergibt dasselbe', () {
      final text = jsonEncode(manifestJson(<Object?>[dirJson(name: '__N__')])).replaceFirst('__N__', r'a\ud800b');
      final first = decodeIn(rawJson(text));
      expect(first.entries.single.name, 'a${String.fromCharCode(0xd800)}b');
      final again = ManifestCodec.encode(first);
      expect(() => utf8.decode(again), returnsNormally, reason: 'gültiges UTF-8');
      final second = decodeIn(again);
      expect(second.entries.map(fieldsOf).toList(), first.entries.map(fieldsOf).toList());
      expect(ManifestCodec.encode(second), again);
    });
  });

  // Kein Abnahmekriterium, sondern die Sicherheitsregeln der Anforderung (STD-SEC-04: keine Geheimnisse in
  // `toString()` und Ausnahmen; Fehler tragen nur die Fehlerart, TB1 „I“); darum ohne AC-Kennung im Namen.
  group('Sicherheit (STD-SEC-04): keine Geheimnisse in toString() und Ausnahmen', () {
    test('Sicherheit (STD-SEC-04): toString() von StorageItem, StorageManifest und ManifestSeen ohne Geheimnis und ohne Namen', () {
      final item = fileItem(
        id: hexId(2),
        name: 'Zeugnis.pdf',
        key: keyB64(0x77),
        sha256: shaHex(0x99),
        owner: kid,
      );
      final manifest = manifestOf(<StorageItem>[item], epoch: 3, rev: 17);
      for (final text in <String>[item.toString(), manifest.toString()]) {
        expect(text, isNot(contains(keyB64(0x77))));
        expect(text, isNot(contains(shaHex(0x99))));
        expect(text, isNot(contains('Zeugnis.pdf')));
        expect(text, isNot(contains(kid)));
        expect(text, isNot(contains(hexId(2))));
      }
      final seen = ManifestSeen(epoch: 3, rev: 17, sha256: shaHex(0xabc));
      expect(seen.toString(), isNot(contains(shaHex(0xabc))));
    });

    test('Sicherheit (STD-SEC-04, STD-SEC-10): ManifestException trägt nur die Fehlerart, keinen key und keinen Klartext', () {
      final secretKey = keyB64(0x5eed);
      final bytes = _oneEntry(fileJson(name: 'Geheimakte.pdf', key: secretKey)..['x'] = 1);
      Object? caught;
      try {
        decodeIn(bytes);
      } on ManifestException catch (e) {
        caught = e;
      }
      expect(caught, isA<ManifestException>().having((e) => e.error, 'error', ManifestError.invalid));
      final text = caught.toString();
      expect(text, isNot(contains(secretKey)));
      expect(text, isNot(contains('Geheimakte')));
      expect(text, isNot(contains(mem)));
    });
  });

  group('AC-039 S1-AC8: Fehler auf oberster Ebene (Tabelle 4.5)', () {
    final invalidRaw = <String, Uint8List>{
      'Bytes ff fe': Uint8List.fromList(<int>[0xff, 0xfe]),
      '{': rawJson('{'),
      '[]': rawJson('[]'),
      '"x"': rawJson('"x"'),
      '{} ohne v': rawJson('{}'),
      'v "1"': jsonBytes(_with('v', '1')),
      'v null': jsonBytes(_with('v', null)),
      'v true': jsonBytes(_with('v', true)),
    };
    invalidRaw.forEach((label, bytes) {
      test('AC-039 S1-AC8: $label → invalid', () => _expectError(bytes, ManifestError.invalid));
    });

    for (final v in <int>[2, 0, -1]) {
      test('AC-039 S1-AC8: v $v mit übrigen Feldern → unsupportedVersion', () {
        _expectError(jsonBytes(_with('v', v)), ManifestError.unsupportedVersion);
      });
    }

    test('AC-039 S1-AC8: {"v":2} ohne weitere Felder → unsupportedVersion (v vor allen übrigen Feldern)', () {
      _expectError(rawJson('{"v":2}'), ManifestError.unsupportedVersion);
    });

    test('AC-039 S1-AC8: gültiges Manifest plus Feld "x":1 oben → invalid', () {
      _expectError(jsonBytes(_with('x', 1)), ManifestError.invalid);
    });

    for (final field in <String>['family', 'area', 'epoch', 'entries', 'rev']) {
      test('AC-039 S1-AC8: $field fehlt → invalid', () => _expectError(jsonBytes(_without(field)), ManifestError.invalid));
    }

    for (final field in <String>['family', 'area']) {
      for (final value in <Object?>[1, null]) {
        test('AC-039 S1-AC8: $field = $value (keine Zeichenkette) → invalid', () {
          _expectError(jsonBytes(_with(field, value)), ManifestError.invalid);
        });
      }
    }

    test('AC-039 S1-AC8: epoch "3" → invalid', () => _expectError(jsonBytes(_with('epoch', '3')), ManifestError.invalid));
    test('AC-039 S1-AC8: epoch 3.5 → invalid', () {
      _expectError(_withToken(_with('epoch', '__E__'), '__E__', '3.5'), ManifestError.invalid);
    });
    for (final epoch in <int>[0, 2147483648]) {
      test('AC-039 S1-AC8: epoch $epoch (außerhalb 1 bis 2 147 483 647) → invalid', () {
        _expectError(jsonBytes(_with('epoch', epoch)), ManifestError.invalid);
      });
    }

    final badEntries = <String, Object?>{
      'entries {}': <String, Object?>{},
      'entries "x"': 'x',
      'entries null': null,
      'Element 1': <Object?>[1],
      'Element null': <Object?>[null],
      'Element []': <Object?>[<Object?>[]],
    };
    badEntries.forEach((label, value) {
      test('AC-039 S1-AC8: $label → invalid', () => _expectError(jsonBytes(_with('entries', value)), ManifestError.invalid));
    });

    test('AC-039 S1-AC8: family ≠ F → contextMismatch', () {
      _expectError(jsonBytes(_with('family', otherId)), ManifestError.contextMismatch);
    });
    test('AC-039 S1-AC8: area private:<p> statt shared → contextMismatch', () {
      _expectError(jsonBytes(_with('area', 'private:$_p')), ManifestError.contextMismatch);
    });
    test('AC-039 S1-AC8: area shared im privaten Kontext → contextMismatch', () {
      _expectError(jsonBytes(_valid()), ManifestError.contextMismatch, area: PrivateArea(_p));
    });
    for (final epoch in <int>[4, 2147483647]) {
      test('AC-039 S1-AC8: epoch $epoch bei Kopf-Epoche 3 → contextMismatch', () {
        _expectError(jsonBytes(_with('epoch', epoch)), ManifestError.contextMismatch);
      });
    }

    test('AC-039 S1-AC8: epoch 3.0 wird angenommen (Zahlregel)', () {
      final back = decodeIn(_withToken(_with('epoch', '__E__'), '__E__', '3.0'));
      expect(back.epoch, 3);
    });

    test('AC-039 S1-AC8: privater Kontext mit area private:<p> wird angenommen', () {
      final back = decodeIn(jsonBytes(_with('area', 'private:$_p')), area: PrivateArea(_p));
      expect(back.area, isA<PrivateArea>().having((a) => a.personId, 'personId', _p));
    });

    for (final rev in <int>[0, 4503599627370497]) {
      test('AC-039 S1-AC8: rev $rev → invalid', () => _expectError(jsonBytes(_with('rev', rev)), ManifestError.invalid));
    }
    test('AC-039 S1-AC8: rev 1.5 → invalid', () {
      _expectError(_withToken(_with('rev', '__R__'), '__R__', '1.5'), ManifestError.invalid);
    });
    test('AC-039 S1-AC8: rev "17" → invalid', () => _expectError(jsonBytes(_with('rev', '17')), ManifestError.invalid));

    test('AC-039 S1-AC8: rev 1 wird angenommen', () {
      expect(decodeIn(jsonBytes(_with('rev', 1))).rev, 1);
    });

    test('AC-039 S1-AC8: entries [] wird angenommen (leeres Manifest)', () {
      expect(decodeIn(jsonBytes(_with('entries', <Object?>[]))).entries, isEmpty);
    });

    test('AC-039 S1-AC8: 10 000 Einträge bestehen, 10 001 → tooLarge', () {
      List<Object?> entries(int n) => <Object?>[for (var i = 0; i < n; i++) dirJson(id: hexId(i + 1), name: 'D$i')];
      expect(decodeIn(jsonBytes(_with('entries', entries(10000)))).entries, hasLength(10000));
      _expectError(jsonBytes(_with('entries', entries(10001))), ManifestError.tooLarge);
    }, timeout: _long);

    test('AC-039 S1-AC8: zwei Einträge mit gleicher id → invalid', () {
      _expectError(
        jsonBytes(_with('entries', <Object?>[fileJson(), dirJson(id: fileJson()['id']! as String)])),
        ManifestError.invalid,
      );
    });

    test('AC-039 S1-AC8: ein Eintrag verletzt eine Strukturregel → invalid für das ganze Manifest', () {
      _expectError(jsonBytes(_with('entries', <Object?>[dirJson(), fileJson(id: 'x')])), ManifestError.invalid);
    });
  });

  group('AC-040 S1-AC8: Strukturregeln je Eintrag mit Grenzwerten (Tabelle 4.5)', () {
    final matrix3 = '@a:';
    final matrix255 = '@${'a' * 253}:';
    final accepted = <String, Map<String, Object?>>{
      'name mit 1 Einheit': fileJson(name: 'a'),
      'name mit 100 Einheiten': fileJson(name: '${'a' * 96}.pdf'),
      'owner mit 3 Einheiten': fileJson(owner: matrix3),
      'owner mit 255 Einheiten': fileJson(owner: matrix255),
      'by mit 3 Einheiten': fileJson(by: matrix3),
      'by mit 255 Einheiten': fileJson(by: matrix255),
      'ts 946 684 800 000': fileJson(ts: 946684800000),
      'ts 4 102 444 800 000': fileJson(ts: 4102444800000),
      'created 946 684 800 000': fileJson(created: 946684800000),
      'created 4 102 444 800 000': fileJson(created: 4102444800000),
      'v 1': fileJson(v: 1),
      'v 2 147 483 647': fileJson(v: 2147483647),
      'size 0 (enc 44)': fileJson(size: 0),
      'size 1 099 511 627 776 (enc passend)': fileJson(size: 1099511627776),
      'mime mit 1 Zeichen': fileJson(mime: 'a'),
      'mime mit 127 Zeichen': fileJson(mime: 'a' * 127),
    };
    accepted.forEach((label, entry) {
      test('AC-040 S1-AC8: angenommen: $label', () {
        expect(decodeIn(_oneEntry(entry)).entries, hasLength(1));
      });
    });

    test('AC-040 S1-AC8: angenommen: rev 4 503 599 627 370 496 (2^52)', () {
      expect(decodeIn(jsonBytes(_with('rev', 4503599627370496))).rev, 4503599627370496);
    });

    test('AC-040 S1-AC8: name mit 100 UTF-16-Einheiten aus Surrogatpaaren wird angenommen, 101 nicht', () {
      final emoji = String.fromCharCodes(<int>[0xd83d, 0xde00]);
      expect(decodeIn(_oneEntry(dirJson(name: emoji * 50))).entries, hasLength(1));
      _expectError(_oneEntry(dirJson(name: '${emoji * 50}a')), ManifestError.invalid);
    });

    final rejected = <String, Map<String, Object?>>{
      'name mit 0 Einheiten': fileJson(name: ''),
      'name mit 101 Einheiten': fileJson(name: '${'a' * 97}.pdf'),
      'owner mit 2 Einheiten': fileJson(owner: '@:'),
      'owner mit 256 Einheiten': fileJson(owner: '@${'a' * 254}:'),
      'by mit 2 Einheiten': fileJson(by: '@:'),
      'by mit 256 Einheiten': fileJson(by: '@${'a' * 254}:'),
      'ts 946 684 799 999': fileJson(ts: 946684799999),
      'ts 4 102 444 800 001': fileJson(ts: 4102444800001),
      'created 946 684 799 999': fileJson(created: 946684799999),
      'created 4 102 444 800 001': fileJson(created: 4102444800001),
      'v 0': fileJson(v: 0),
      'v 2 147 483 648': fileJson(v: 2147483648),
      'size −1': fileJson(size: 0, enc: 44)..['size'] = -1,
      'size 1 099 511 627 777': fileJson(size: 0, enc: 1099780063261)..['size'] = 1099511627777,
      'mime mit 0 Zeichen': fileJson(mime: ''),
    };
    rejected.forEach((label, entry) {
      test('AC-040 S1-AC8: invalid: $label', () => _expectError(_oneEntry(entry), ManifestError.invalid));
    });

    final id = fileJson()['id']! as String;
    final forms = <String, Map<String, Object?>>{
      'id mit 31 Zeichen': fileJson(id: id.substring(1)),
      'id mit 33 Zeichen': fileJson(id: '${id}1'),
      'id mit Großbuchstaben': fileJson(id: 'A${id.substring(1)}'),
      'id mit g': fileJson(id: 'g${id.substring(1)}'),
      'kind "link"': fileJson()..['kind'] = 'link',
      'del 0': fileJson()..['del'] = 0,
      'owner ohne @': fileJson(owner: 'mem:x'),
      'owner ohne :': fileJson(owner: '@memx'),
      'by ohne @': fileJson(by: 'mem:x'),
      'by ohne :': fileJson(by: '@memx'),
      'parent = eigene id': fileJson(parent: id),
      'parent mit 31 Zeichen': fileJson(parent: hexId(9).substring(1)),
      'parent mit 33 Zeichen': fileJson(parent: '${hexId(9)}0'),
      'parent mit Großbuchstaben': fileJson(parent: 'ABCDEF${hexId(9).substring(6)}'),
      'mime mit Großbuchstaben': fileJson(mime: 'Application/pdf'),
      'mime mit 128 Zeichen': fileJson(mime: 'a' * 128),
      'enc = sealedLength + 1': fileJson(enc: encFor(100) + 1),
      'enc = sealedLength − 1': fileJson(enc: encFor(100) - 1),
      'blob mit 31 Zeichen': fileJson(blob: hexId(7).substring(1)),
      'blob mit 33 Zeichen': fileJson(blob: '${hexId(7)}0'),
      'blob mit Großbuchstaben': fileJson(blob: 'ABC${hexId(7).substring(3)}'),
      'key mit 42 Zeichen': fileJson(key: keyB64(1).substring(1)),
      'key mit 44 Zeichen': fileJson(key: '${keyB64(1)}A'),
      'key mit +': fileJson(key: '+${keyB64(1).substring(1)}'),
      'sha256 mit Großbuchstaben': fileJson(sha256: 'A${shaHex(1).substring(1)}'),
      'sha256 mit 63 Zeichen': fileJson(sha256: shaHex(1).substring(1)),
      'sha256 mit 65 Zeichen': fileJson(sha256: '${shaHex(1)}0'),
      'unbekanntes Feld x im Eintrag': fileJson()..['x'] = 1,
      'name in einer Löschmarke': fileMarkJson()..['name'] = 'a.pdf',
      'blob in einem lebenden Ordner': dirJson()..['blob'] = hexId(7),
      'blob in der Löschmarke eines Ordners': dirMarkJson()..['blob'] = hexId(7),
      'key in der Löschmarke einer Datei': fileMarkJson()..['key'] = keyB64(1),
      'mime in einem lebenden Ordner': dirJson()..['mime'] = 'application/pdf',
    };
    forms.forEach((label, entry) {
      test('AC-040 S1-AC8: Form: $label → invalid', () => _expectError(_oneEntry(entry), ManifestError.invalid));
    });

    final fieldSets = <String, Map<String, Object?>>{
      'lebende Datei': fileJson(),
      'lebender Ordner': dirJson(),
      'Löschmarke einer Datei': fileMarkJson(),
      'Löschmarke eines Ordners': dirMarkJson(),
    };
    fieldSets.forEach((setName, full) {
      test('AC-040 S1-AC8: vollständiger Feldsatz „$setName“ wird angenommen (Gegenprobe)', () {
        expect(decodeIn(_oneEntry(full)).entries, hasLength(1));
      });
      for (final field in full.keys) {
        test('AC-040 S1-AC8: Pflichtfeld $field fehlt in „$setName“ → invalid', () {
          _expectError(_oneEntry(Map<String, Object?>.of(full)..remove(field)), ManifestError.invalid);
        });
      }
    });

    const stringFields = <String>['id', 'kind', 'owner', 'by', 'parent', 'name', 'mime', 'blob', 'key', 'sha256'];
    for (final field in stringFields) {
      for (final value in <Object?>[1, null]) {
        test('AC-040 S1-AC8: JSON-Typ: $field = $value → invalid', () {
          _expectError(_oneEntry(fileJson()..[field] = value), ManifestError.invalid);
        });
      }
    }
    const numberFields = <String>['v', 'created', 'ts', 'size', 'enc'];
    for (final field in numberFields) {
      for (final value in <Object?>['1', null]) {
        test('AC-040 S1-AC8: JSON-Typ: $field = ${jsonEncode(value)} → invalid', () {
          _expectError(_oneEntry(fileJson()..[field] = value), ManifestError.invalid);
        });
      }
    }
    for (final value in <Object?>[0, 'false', null]) {
      test('AC-040 S1-AC8: JSON-Typ: del = ${jsonEncode(value)} → invalid', () {
        _expectError(_oneEntry(fileJson()..['del'] = value), ManifestError.invalid);
      });
    }
  });

  group('AC-041 S1-AC8: Zahlregel und Grenzfälle ab 2^32 (Festlegung 3, K-3)', () {
    test('AC-041 S1-AC8: angenommen: v = 1.0 auf Manifest-Ebene', () {
      final m = decodeIn(_withToken(_with('v', '__T__'), '__T__', '1.0'));
      expect(m.entries, hasLength(1));
    });

    test('AC-041 S1-AC8: angenommen und als Ganzzahl dekodiert: rev = 1e3', () {
      expect(decodeIn(_withToken(_with('rev', '__T__'), '__T__', '1e3')).rev, 1000);
    });

    for (final field in <String>['ts', 'created']) {
      for (final token in <String>['946684800000.0', '9.466848e11']) {
        test('AC-041 S1-AC8: angenommen und als Ganzzahl dekodiert: $field = $token', () {
          final entry = fileJson()..[field] = '__T__';
          final m = decodeIn(_withToken(manifestJson(<Object?>[entry]), '__T__', token));
          final e = m.entries.single;
          expect(field == 'ts' ? e.ts : e.created, 946684800000);
          final out = utf8.decode(ManifestCodec.encode(m));
          expect(out, contains('"$field":946684800000'));
          expect(out, isNot(contains(token)));
        });
      }
    }

    test('AC-041 S1-AC8: angenommen: v = 1.0 eines Eintrags', () {
      final entry = fileJson()..['v'] = '__T__';
      final m = decodeIn(_withToken(manifestJson(<Object?>[entry]), '__T__', '1.0'));
      expect(m.entries.single.v, 1);
    });

    test('AC-041 S1-AC8: invalid: v = 1.5 auf Manifest-Ebene', () {
      _expectError(_withToken(_with('v', '__T__'), '__T__', '1.5'), ManifestError.invalid);
    });
    test('AC-041 S1-AC8: invalid: v = "1" auf Manifest-Ebene', () {
      _expectError(jsonBytes(_with('v', '1')), ManifestError.invalid);
    });
    test('AC-041 S1-AC8: invalid: v = 1.5 auf Eintragsebene', () {
      final entry = fileJson()..['v'] = '__T__';
      _expectError(_withToken(manifestJson(<Object?>[entry]), '__T__', '1.5'), ManifestError.invalid);
    });
    test('AC-041 S1-AC8: invalid: v = "1" auf Eintragsebene', () {
      _expectError(_oneEntry(fileJson()..['v'] = '1'), ManifestError.invalid);
    });
    for (final field in <String>['ts', 'created']) {
      test('AC-041 S1-AC8: invalid: $field = "946684800000"', () {
        _expectError(_oneEntry(fileJson()..[field] = '946684800000'), ManifestError.invalid);
      });
      test('AC-041 S1-AC8: invalid: $field = 946684800000.5', () {
        final entry = fileJson()..[field] = '__T__';
        _expectError(_withToken(manifestJson(<Object?>[entry]), '__T__', '946684800000.5'), ManifestError.invalid);
      });
    }
    test('AC-041 S1-AC8: invalid: size = 0.5', () {
      final entry = fileJson(size: 0)..['size'] = '__T__';
      _expectError(_withToken(manifestJson(<Object?>[entry]), '__T__', '0.5'), ManifestError.invalid);
    });

    test('AC-041 S1-AC8: size 4 294 967 296 mit enc 4 296 015 900 angenommen, mit 4 296 015 901 invalid', () {
      final ok = decodeIn(_oneEntry(fileJson(size: 4294967296, enc: 4296015900)));
      expect(ok.entries.single.size, 4294967296);
      expect(ok.entries.single.enc, 4296015900);
      _expectError(_oneEntry(fileJson(size: 4294967296, enc: 4296015901)), ManifestError.invalid);
    });

    test('AC-041 S1-AC8: size 1 099 511 627 776 mit enc 1 099 780 063 260 angenommen; size 1 099 511 627 777 invalid', () {
      final ok = decodeIn(_oneEntry(fileJson(size: 1099511627776, enc: 1099780063260)));
      expect(ok.entries.single.enc, 1099780063260);
      _expectError(_oneEntry(fileJson(size: 0, enc: 1099780063260)..['size'] = 1099511627777), ManifestError.invalid);
    });

    test('AC-041 S1-AC8: Rundlauf von size und enc ab 2^32 bleibt exakt (Verschiebungsfalle)', () {
      final m = decodeIn(_oneEntry(fileJson(size: 4294967296, enc: 4296015900)));
      final out = utf8.decode(ManifestCodec.encode(m));
      expect(out, contains('"size":4294967296'));
      expect(out, contains('"enc":4296015900'));
    });
  });

  group('AC-042 S1-AC8: größter ehrlicher Eintrag mal 10 000 passt in 16 MiB (4.5 „Größe“)', () {
    test('AC-042 S1-AC8: 10 000 größte ehrliche Einträge ≤ 16 777 216 Byte und dekodieren fehlerfrei', () {
      final owner = '@${'o' * 253}:';
      final by = '@${'b' * 253}:';
      expect(hostileMime.length, 127);
      StorageItem largest(int i) => fileItem(
            id: hexId(0x10000000 + i),
            parent: hexId(0x0fffffff),
            name: '€' * 100,
            mime: hostileMime,
            size: 1099511627776,
            owner: owner,
            by: by,
            v: 2147483647,
            created: 4102444800000,
            ts: 4102444800000,
            blob: hexId(0x20000000 + i),
            key: keyB64(i + 1),
            sha256: shaHex(i + 1),
          );
      final one = ManifestCodec.encode(manifestOf(<StorageItem>[largest(0)], epoch: 3, rev: 4503599627370496));
      final empty = ManifestCodec.encode(manifestOf(<StorageItem>[], epoch: 3, rev: 4503599627370496));
      final entryBytes = one.length - empty.length;
      final bytes = ManifestCodec.encode(
        manifestOf(<StorageItem>[for (var i = 0; i < 10000; i++) largest(i)], epoch: 3, rev: 4503599627370496),
      );
      debugPrint('AC-042 #715: größter ehrlicher Eintrag $entryBytes Byte (Fassung 4: 1 357), 10 000 Einträge ${bytes.length} Byte');
      expect(bytes.length, lessThanOrEqualTo(16777216));
      final back = decodeIn(bytes);
      expect(back.entries, hasLength(10000));
      expect(back.rev, 4503599627370496);
    }, timeout: _long);
  });

  group('AC-043 S1-AC8: ManifestGuard.accept(seen, neu)', () {
    final h = shaHex(0xaa);
    final h2 = shaHex(0xbb);
    final seen = ManifestSeen(epoch: 3, rev: 10, sha256: h);
    final cases = <String, (ManifestSeen, bool)>{
      '(2, 11, H′) → rollback (kleinere Epoche)': (ManifestSeen(epoch: 2, rev: 11, sha256: h2), false),
      '(3, 9, H′) → rollback (kleinere rev, Replay)': (ManifestSeen(epoch: 3, rev: 9, sha256: h2), false),
      '(3, 10, H′) → rollback (Gabelung)': (ManifestSeen(epoch: 3, rev: 10, sha256: h2), false),
      '(4, 10, H′) → rollback (gleiche rev, anderer Hash, größere Epoche)': (ManifestSeen(epoch: 4, rev: 10, sha256: h2), false),
      '(3, 10, H) → angenommen': (ManifestSeen(epoch: 3, rev: 10, sha256: h), true),
      '(3, 11, H′) → angenommen': (ManifestSeen(epoch: 3, rev: 11, sha256: h2), true),
      '(4, 11, H′) → angenommen': (ManifestSeen(epoch: 4, rev: 11, sha256: h2), true),
    };
    cases.forEach((label, c) {
      test('AC-043 S1-AC8: seen (3, 10, H), neu $label', () {
        expect(ManifestGuard.accept(seen, c.$1), c.$2);
      });
    });

    test('AC-043 S1-AC8: seen = null nimmt jedes neu an', () {
      for (final neu in <ManifestSeen>[
        ManifestSeen(epoch: 1, rev: 1, sha256: h),
        ManifestSeen(epoch: 2147483647, rev: 4503599627370496, sha256: h2),
      ]) {
        expect(ManifestGuard.accept(null, neu), isTrue);
      }
    });
  });
}

/// #715: eingeschleuster Zufall für `StorageCrypto` (einzige Testnaht, Fassung 4, Abschnitt 8). Ohne `dart:io`.
/// Getrennt von `storage_vectors.dart`, damit die Domänentests nicht von der Datenschicht abhängen.
library;

import 'dart:typed_data';

import 'package:family_nexus/data/storage/storage_crypto.dart';

import 'storage_vectors.dart';

/// Liefert die Folgen in der gegebenen Reihenfolge, je als Kopie. Weicht die angefragte Länge ab oder ist die Folge
/// erschöpft, kommt `StateError`. Damit sind Reihenfolge und Längen der Ziehungen geprüft (Entwurf: Präfix 8,
/// Umhüllungs-Nonce 12, MDEK 32).
final class QueueStorageRandom implements StorageRandom {
  QueueStorageRandom(List<Uint8List> values) : _values = List<Uint8List>.of(values);

  /// Ziehungen für einen Inhalt nach V: Präfix `a0..a7`.
  factory QueueStorageRandom.content() => QueueStorageRandom(<Uint8List>[vContentPrefix()]);

  /// Ziehungen für das Manifest nach V: Präfix `d0..d7`, Umhüllungs-Nonce `b0..bb`, MDEK `c0..df`.
  factory QueueStorageRandom.manifest() =>
      QueueStorageRandom(<Uint8List>[vManifestPrefix(), vWrapNonce(), vMdek()]);

  final List<Uint8List> _values;

  /// Angefragte Längen in der Reihenfolge der Aufrufe.
  final List<int> requests = <int>[];

  /// Noch nicht gezogene Folgen.
  int get remaining => _values.length;

  @override
  Uint8List nextBytes(int length) {
    requests.add(length);
    if (_values.isEmpty) throw StateError('QueueStorageRandom: Folge erschöpft (Länge $length)');
    final next = _values.removeAt(0);
    if (next.length != length) {
      throw StateError('QueueStorageRandom: Länge $length angefragt, ${next.length} vorgesehen');
    }
    return Uint8List.fromList(next);
  }
}

/// Fortlaufender Bytezähler (mod 256) über alle Ziehungen: deterministisch, und innerhalb zweier Versiegelungen
/// wiederholt sich keine Ziehung.
final class CountingStorageRandom implements StorageRandom {
  CountingStorageRandom([this._next = 0]);
  int _next;

  @override
  Uint8List nextBytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _next % 256;
      _next++;
    }
    return out;
  }
}

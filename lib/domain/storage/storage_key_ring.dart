/// Schlüsselring eines Bereichs mit Epochen (#715 S1, E-74; Lösung #715, 5.2).
library;

import 'dart:typed_data';

import 'fnx_format.dart';

/// Ergebnis von [StorageKeyRing.add].
enum KeyRingAdd {
  /// Neue Epoche aufgenommen.
  added,

  /// Die Epoche ist mit genau diesem Schlüssel schon bekannt.
  duplicate,

  /// Die Epoche ist mit einem anderen Schlüssel bekannt; der bekannte bleibt.
  conflict,

  /// Epoche außerhalb 1 bis 2 147 483 647 oder Schlüssel nicht 32 Byte.
  invalid,

  /// Der Ring hat schon [StorageKeyRing.maxEpochs] Epochen.
  limit,
}

/// Bereichsschlüssel je Epoche, als Quelle für `StorageKeyLookup` beim Öffnen von Manifesten.
///
/// Vorbedingung: ein Ring je Bereich. Der Familienring gehört nur zum gemeinsamen Bereich (`SharedArea`), der Ring
/// der Person p nur zu ihrem privaten Bereich (`PrivateArea(p)`). Der Ring trägt seinen Bereich nicht und kann eine
/// Verwechslung darum nicht erkennen. Folge eines falschen Rings: Ein Writer für `PrivateArea(p)` mit dem
/// Familienring legt bei der Ersteinrichtung das private Manifest unter dem Familienschlüssel an; die Selbstprüfung
/// besteht, und jedes Mitglied mit dem Familienschlüssel kann dann die Inhaltsschlüssel (`key`) und die privaten
/// Inhalte lesen. Ring und Bereich müssen darum gemeinsam erzeugt und weitergegeben werden.
///
/// Schlüssel werden beim Aufnehmen und Ausgeben kopiert, nie verglichen mit frühem Abbruch und nie ausgegeben
/// ([toString]). Einfacher veränderlicher Wert im aufrufenden Isolate, ohne Synchronisation.
final class StorageKeyRing {
  /// Leerer Ring.
  StorageKeyRing();

  /// Höchstzahl der Epochen eines Rings.
  static const int maxEpochs = 1000;

  /// Länge eines Bereichsschlüssels in Byte (AES-256).
  static const int _keyByteLength = 32;

  final Map<int, Uint8List> _keys = <int, Uint8List>{};

  int? _current;

  /// Nimmt [key] für [epoch] auf; Prüfreihenfolge `invalid` → schon bekannte Epoche (`duplicate` bzw.
  /// `conflict`, auch bei vollem Ring) → `limit` → `added`.
  ///
  /// Kopiert [key]; ein späteres Ändern des Puffers ändert den Ring nicht. Bei `conflict` bleibt der bekannte
  /// Schlüssel. Der Vergleich prüft immer alle 32 Byte. Aufwand O(1).
  KeyRingAdd add(int epoch, Uint8List key) {
    if (epoch < FnxFormat.minManifestEpoch || epoch > FnxFormat.maxManifestEpoch || key.length != _keyByteLength) {
      return KeyRingAdd.invalid;
    }
    final known = _keys[epoch];
    if (known != null) return _isSameKey(known, key) ? KeyRingAdd.duplicate : KeyRingAdd.conflict;
    if (_keys.length >= maxEpochs) return KeyRingAdd.limit;
    _keys[epoch] = Uint8List.fromList(key);
    final current = _current;
    if (current == null || epoch > current) _current = epoch;
    return KeyRingAdd.added;
  }

  /// Kopie des Schlüssels der Epoche [epoch] oder `null`; passt als `StorageKeyLookup`. Aufwand O(1).
  Uint8List? keyFor(int epoch) {
    final key = _keys[epoch];
    return key == null ? null : Uint8List.fromList(key);
  }

  /// Höchste aufgenommene Epoche oder `null` bei leerem Ring.
  int? get current => _current;

  /// Vergleich aller 32 Byte ohne frühen Abbruch.
  static bool _isSameKey(Uint8List a, Uint8List b) {
    var diff = 0;
    for (var i = 0; i < _keyByteLength; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Nur die Zahl der Epochen, nie Schlüssel.
  @override
  String toString() => 'StorageKeyRing(${_keys.length} epochs)';
}

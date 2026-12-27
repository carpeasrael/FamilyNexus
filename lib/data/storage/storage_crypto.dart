/// Verschlüsselung des Familienspeichers im Format v1 (#715, E-74; `docs/NEXTCLOUD_FAMILIENSPEICHER.md`,
/// Abschnitt 5.6): AES-256-GCM über `package:webcrypto` (nativ BoringSSL, im Browser WebCrypto).
///
/// Einzige Datei des Familienspeichers mit der Kryptobibliothek (`test/architecture_storage_test.dart`); die Exportdatei
/// (#563) nutzt sie in `lib/data/crypto/export_cipher.dart`. Eigener Code baut nur den Rahmen:
/// Kontext C, Nonces, AAD, Blöcke und die Umhüllung des MDEK. Kopf und Längen prüft `FnxFormat` in der Domäne,
/// SHA-256 kommt aus `package:crypto`, Zufall nur aus [StorageRandom].
///
/// Fehler (Festlegung 2): Ein Dateischaden wird genau eine [FnxException]; `OperationError` der Bibliothek wird
/// `authFailed`, `FormatException` wird `damaged`. Programmier- und Umgebungsfehler (`ArgumentError`, `StateError`,
/// `UnsupportedError`, Ladefehler des Native Assets) gehen unverändert nach oben. Es wird nichts protokolliert.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:webcrypto/webcrypto.dart';

import '../../domain/storage/fnx_format.dart';
import '../../domain/storage/storage_area.dart';
import '../../domain/storage/storage_format_v1.dart';

/// Schlüssel des Bereichs für eine Epoche, oder `null`, wenn die Epoche unbekannt ist.
typedef StorageKeyLookup = Uint8List? Function(int epoch);

/// Quelle der Zufallsbytes für Präfixe, Umhüllungs-Nonces und MDEK.
///
/// Produktivcode nutzt nur [StorageRandom.secure]. Eigene Implementierungen übergeben nur Tests (einzige Testnaht,
/// für deterministische Vektoren). Reihenfolge der Ziehungen je Versiegelung: Inhalt ein Präfix (8 Byte); Manifest
/// Präfix (8), Umhüllungs-Nonce (12), MDEK (32). Alle Ziehungen liegen vor dem ersten `await`.
abstract interface class StorageRandom {
  /// Standardquelle über `Random.secure()`. Wirft [UnsupportedError], wenn die Plattform keinen sicheren Zufall hat.
  factory StorageRandom.secure() = _SecureStorageRandom;

  /// Liefert genau [length] frische Zufallsbytes.
  Uint8List nextBytes(int length);
}

final class _SecureStorageRandom implements StorageRandom {
  _SecureStorageRandom();

  final Random _random = Random.secure();

  @override
  Uint8List nextBytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _random.nextInt(256);
    }
    return out;
  }
}

/// Ergebnis von [StorageCrypto.openManifest]: Klartext und Epoche aus dem Kopf. Ohne eigenes `toString()`, damit
/// kein Klartext in Texte gerät.
final class OpenedManifest {
  OpenedManifest._(this.plain, this.epoch);

  /// Klartext des Manifests, erst nach Prüfung aller Blöcke.
  final Uint8List plain;

  /// Epoche aus dem Kopf (mindestens 1).
  final int epoch;
}

/// Versiegeln und Öffnen von Inhalten und Manifesten im Format v1.
///
/// Alle Methoden sind asynchron; jede Ausnahme kommt über das zurückgegebene Future, keine synchron. Die
/// übergebenen Puffer dürfen bis zum Abschluss des Futures nicht verändert werden; `StorageCrypto` verändert sie
/// nie. Schlüssel müssen genau 32 Byte haben (AES-256; die Bibliothek nähme auch 16 Byte als AES-128 an).
final class StorageCrypto {
  /// `random` übergeben nur Tests; ohne Angabe gilt [StorageRandom.secure].
  ///
  /// Wirft [UnsupportedError] synchron, wenn ohne `random` kein sicherer Zufall verfügbar ist.
  StorageCrypto({StorageRandom? random}) : _random = random ?? StorageRandom.secure();

  final StorageRandom _random;

  static const int _keyLength = 32;
  static const int _nonceLength = 12;
  static const int _tagBits = 128;
  static const String _manifestObject = 'manifest';

  /// Versiegelt den Inhalt [plain] einer Datei mit dem DEK [dek] im Bereich [area] der Familie [familyId] unter der
  /// Blob-ID [blobId] (Kopf mit Epoche 0, Kontext C mit `blobId`).
  ///
  /// Den DEK je Blob frisch erzeugen und nicht für mehrere Inhalte wiederverwenden: Die Nonce besteht aus einem
  /// 8-Byte-Zufallspräfix und dem Blockzähler.
  ///
  /// Vorbedingungen: [dek] genau 32 Byte; [familyId] und [blobId] je 32 Zeichen `[0-9a-f]`; [plain] höchstens
  /// 2^40 Byte. Gibt die `.fnx` zurück (`FnxFormat.sealedLength` Byte). Das Future endet mit [ArgumentError] bei
  /// verletzter Vorbedingung, mit [StateError], wenn [StorageRandom] eine falsche Länge liefert, und mit den
  /// Ausnahmen der Bibliothek; in keinem Fall gibt es ein Teil-Ergebnis. Die übergebenen Puffer dürfen bis zum
  /// Abschluss des Futures nicht verändert werden.
  Future<Uint8List> sealContent({
    required Uint8List dek,
    required String familyId,
    required StorageArea area,
    required String blobId,
    required Uint8List plain,
  }) async {
    _checkKey(dek, 'dek');
    _checkId(familyId, 'familyId');
    _checkId(blobId, 'blobId');
    final prefix = _draw(FnxFormat.prefixLength);
    final head = FnxFormat.contentHeader(area: area, prefix: prefix, plainLength: plain.length);
    final context = _context(familyId, area, blobId);
    final key = await AesGcmSecretKey.importRawKey(dek);
    return _sealBlocks(_BlockFrame(key, prefix, context, head), plain);
  }

  /// Öffnet den Inhalt [file] mit dem DEK [dek] für den Bereich [area] der Familie [familyId] und die Blob-ID
  /// [blobId] und prüft ihn gegen [expectedSha256].
  ///
  /// Prüfreihenfolge (5.6.4): Vorbedingungen, Kopf und Längen (`FnxFormat.checkHeader`), SHA-256 der ganzen Datei
  /// (vollständig verglichen), dann alle Blöcke. Klartext gibt es erst nach dem letzten Block. [file] darf eine
  /// beliebige `Uint8List`-Sicht sein. Die übergebenen Puffer dürfen bis zum Abschluss des Futures nicht verändert
  /// werden. Die Bindung an [expectedSha256] (SA-9) gilt nur, solange [file] bis zum Abschluss des Futures unverändert
  /// bleibt.
  ///
  /// Vorbedingungen: [dek] genau 32 Byte; [familyId] und [blobId] je 32 Zeichen `[0-9a-f]`; [expectedSha256] genau
  /// 64 Zeichen `[0-9a-f]`; geprüft vor jedem Hash- und Kryptoaufruf, sonst [ArgumentError].
  ///
  /// Das Future endet mit [FnxException] (`notFnx`, `damaged`, `unsupportedVersion`, `wrongKind`, `wrongArea`,
  /// `tooLarge`, `hashMismatch`, `authFailed`) oder mit einem Umgebungsfehler, der unverändert nach oben geht.
  Future<Uint8List> openContent({
    required Uint8List dek,
    required String familyId,
    required StorageArea area,
    required String blobId,
    required Uint8List file,
    required String expectedSha256,
  }) async {
    _checkKey(dek, 'dek');
    _checkId(familyId, 'familyId');
    _checkId(blobId, 'blobId');
    if (!StorageFormatV1.isSha256Hex(expectedSha256)) {
      throw ArgumentError('genau 64 Zeichen [0-9a-f] erwartet', 'expectedSha256');
    }
    final header = FnxFormat.checkHeader(file, kind: FnxKind.content, area: area);
    if (!_sameHex(hash.sha256.convert(file).toString(), expectedSha256)) {
      throw const FnxException(FnxFailure.hashMismatch);
    }
    final context = _context(familyId, area, blobId);
    final key = await AesGcmSecretKey.importRawKey(dek);
    return _openBlocks(_BlockFrame.fromFile(key, context, file, header), file, header);
  }

  /// Versiegelt das Manifest [plain] des Bereichs [area] der Familie [familyId] unter dem Bereichsschlüssel
  /// [areaKey] der Epoche [epoch]. Ein frischer MDEK verschlüsselt die Blöcke; der Bereichsschlüssel verschlüsselt
  /// nur diesen MDEK (Umhüllung mit 12-Byte-Zufalls-Nonce).
  ///
  /// Vor 2^32 Versiegelungen je Bereichsschlüssel ist eine neue Epoche fällig (Zufalls-Nonce der Umhüllung).
  ///
  /// Vorbedingungen: [areaKey] genau 32 Byte; [familyId] 32 Zeichen `[0-9a-f]`; [epoch] 1 bis 2 147 483 647;
  /// [plain] höchstens 16 777 216 Byte. Gibt die `.fnx` zurück. Das Future endet mit [ArgumentError] bei verletzter
  /// Vorbedingung, mit [StateError], wenn [StorageRandom] eine falsche Länge liefert, und mit den Ausnahmen der
  /// Bibliothek; in keinem Fall gibt es ein Teil-Ergebnis. Die übergebenen Puffer dürfen bis zum Abschluss des
  /// Futures nicht verändert werden.
  Future<Uint8List> sealManifest({
    required Uint8List areaKey,
    required int epoch,
    required String familyId,
    required ManifestArea area,
    required Uint8List plain,
  }) async {
    _checkKey(areaKey, 'areaKey');
    _checkId(familyId, 'familyId');
    final prefix = _draw(FnxFormat.prefixLength);
    final wrapNonce = _draw(FnxFormat.wrapNonceLength);
    final mdek = _draw(_keyLength);
    final start = FnxFormat.manifestHeaderStart(
      area: area,
      epoch: epoch,
      prefix: prefix,
      plainLength: plain.length,
      wrapNonce: wrapNonce,
    );
    final context = _context(familyId, area, _manifestObject);
    final wrapKey = await AesGcmSecretKey.importRawKey(areaKey);
    final wrapped = await wrapKey.encryptBytes(
      mdek,
      wrapNonce,
      additionalData: _join(context, start),
      tagLength: _tagBits,
    );
    final head = Uint8List(StorageFormatV1.manifestHeaderLength)
      ..setRange(0, FnxFormat.wrapAadHeaderLength, start)
      ..setRange(FnxFormat.wrappedKeyOffset, StorageFormatV1.manifestHeaderLength, wrapped);
    final key = await AesGcmSecretKey.importRawKey(mdek);
    return _sealBlocks(_BlockFrame(key, prefix, context, head), plain);
  }

  /// Öffnet das Manifest [file] des Bereichs [area] der Familie [familyId]; den Bereichsschlüssel liefert [keyFor]
  /// für die Epoche aus dem Kopf.
  ///
  /// Prüfreihenfolge (5.6.4): [familyId], Kopf und Längen (`FnxFormat.checkHeader`), Schlüssel der Epoche
  /// (`unknownEpoch`, wenn [keyFor] `null` liefert), Umhüllung, alle Blöcke. [keyFor] wird erst nach der
  /// Kopfprüfung und höchstens einmal aufgerufen. [file] darf eine beliebige `Uint8List`-Sicht sein. Die übergebenen
  /// Puffer (auch der Schlüssel aus [keyFor]) dürfen bis zum Abschluss des Futures nicht verändert werden.
  ///
  /// Ein älteres, gültiges Manifest derselben Epoche wird nicht erkannt; die Abwehr von Replays (`rev`) liegt beim
  /// Aufrufer (`ManifestGuard`, zweiter Teil von #715 S1).
  ///
  /// Gibt Klartext und Kopf-Epoche zurück. Das Future endet mit [ArgumentError], wenn [familyId] nicht 32 Zeichen
  /// `[0-9a-f]` hat oder [keyFor] einen Schlüssel ungleich 32 Byte liefert, mit [FnxException] (`notFnx`,
  /// `damaged`, `unsupportedVersion`, `wrongKind`, `wrongArea`, `tooLarge`, `unknownEpoch`, `authFailed`) oder mit
  /// einem Umgebungsfehler, der unverändert nach oben geht.
  Future<OpenedManifest> openManifest({
    required StorageKeyLookup keyFor,
    required String familyId,
    required ManifestArea area,
    required Uint8List file,
  }) async {
    _checkId(familyId, 'familyId');
    final header = FnxFormat.checkHeader(file, kind: FnxKind.manifest, area: area);
    final areaKey = keyFor(header.epoch);
    if (areaKey == null) throw const FnxException(FnxFailure.unknownEpoch);
    _checkKey(areaKey, 'keyFor');
    final context = _context(familyId, area, _manifestObject);
    final wrapKey = await AesGcmSecretKey.importRawKey(areaKey);
    final mdek = await _decrypt(
      wrapKey,
      Uint8List.fromList(Uint8List.sublistView(file, FnxFormat.wrapNonceOffset, FnxFormat.wrappedKeyOffset)),
      _join(context, Uint8List.sublistView(file, 0, FnxFormat.wrapAadHeaderLength)),
      Uint8List.sublistView(file, FnxFormat.wrappedKeyOffset, StorageFormatV1.manifestHeaderLength),
    );
    final key = await AesGcmSecretKey.importRawKey(mdek);
    final plain = await _openBlocks(_BlockFrame.fromFile(key, context, file, header), file, header);
    return OpenedManifest._(plain, header.epoch);
  }

  /// Zieht [length] Bytes und kopiert sie, damit der Lieferant den Puffer nicht mit der Ausgabe teilt.
  Uint8List _draw(int length) {
    final bytes = _random.nextBytes(length);
    if (bytes.length != length) throw StateError('StorageRandom: falsche Länge');
    return Uint8List.fromList(bytes);
  }

  /// Blöcke nacheinander versiegeln (Speicher: Ausgabe plus ein Blockergebnis). Je Block neue Nonce und AAD.
  static Future<Uint8List> _sealBlocks(_BlockFrame frame, Uint8List plain) async {
    final blocks = FnxFormat.blocksFor(plain.length);
    final out = Uint8List(frame.head.length + plain.length + StorageFormatV1.tagLength * blocks)
      ..setRange(0, frame.head.length, frame.head);
    var pos = frame.head.length;
    for (var i = 0; i < blocks; i++) {
      final start = i * StorageFormatV1.blockSize;
      final end = min(start + StorageFormatV1.blockSize, plain.length);
      final sealed = await frame.key.encryptBytes(
        Uint8List.sublistView(plain, start, end),
        frame.nonce(i),
        additionalData: frame.aad(i, last: i == blocks - 1),
        tagLength: _tagBits,
      );
      out.setRange(pos, pos + sealed.length, sealed);
      pos += sealed.length;
    }
    return out;
  }

  /// Blöcke nacheinander öffnen; den Klartextpuffer gibt es erst hier, nachdem Kopf, Länge und (bei Inhalten) Hash
  /// geprüft sind, also nie in Höhe einer nur behaupteten Länge. Ein Teil-Klartext verlässt die Funktion nie.
  static Future<Uint8List> _openBlocks(_BlockFrame frame, Uint8List file, FnxHeader header) async {
    final blocks = header.blockCount;
    final plain = Uint8List(header.plainLength);
    var pos = header.headerLength;
    for (var i = 0; i < blocks; i++) {
      final start = i * StorageFormatV1.blockSize;
      final end = min(start + StorageFormatV1.blockSize, header.plainLength);
      final sealedLength = end - start + StorageFormatV1.tagLength;
      final opened = await _decrypt(
        frame.key,
        frame.nonce(i),
        frame.aad(i, last: i == blocks - 1),
        Uint8List.sublistView(file, pos, pos + sealedLength),
      );
      plain.setRange(start, end, opened);
      pos += sealedLength;
    }
    return plain;
  }

  /// Einzige Stelle, an der Ausnahmen der Bibliothek zu Fehlerarten der Datei werden; nur um `decryptBytes`, damit
  /// keine eigene Ausnahme umgedeutet wird.
  static Future<Uint8List> _decrypt(AesGcmSecretKey key, Uint8List nonce, Uint8List aad, Uint8List sealed) async {
    try {
      return await key.decryptBytes(sealed, nonce, additionalData: aad, tagLength: _tagBits);
    } on OperationError {
      throw const FnxException(FnxFailure.authFailed);
    } on FormatException {
      throw const FnxException(FnxFailure.damaged);
    }
  }

  /// Kontext C (5.6.3): je Feld `uint16 Länge ‖ UTF-8` für Kennung, Familie, Bereichskennung und Objekt. Bildet immer
  /// der Aufrufer aus seiner Erwartung, nie aus der Datei. Alle Felder sind geprüft bzw. konstant, also kürzer als
  /// 65 536 Byte.
  static Uint8List _context(String familyId, StorageArea area, String objectId) {
    final fields = <Uint8List>[
      utf8.encode(StorageFormatV1.contextDomain),
      utf8.encode(familyId),
      utf8.encode(area.areaLabel),
      utf8.encode(objectId),
    ];
    var size = 0;
    for (final f in fields) {
      size += 2 + f.length;
    }
    final out = Uint8List(size);
    final data = ByteData.sublistView(out);
    var pos = 0;
    for (final f in fields) {
      data.setUint16(pos, f.length);
      out.setRange(pos + 2, pos + 2 + f.length, f);
      pos += 2 + f.length;
    }
    return out;
  }

  static Uint8List _join(Uint8List a, Uint8List b) => Uint8List(a.length + b.length)
    ..setRange(0, a.length, a)
    ..setRange(a.length, a.length + b.length, b);

  /// Vergleicht zwei gleich lange Hex-Werte vollständig, ohne vorzeitigen Abbruch (5.6.4, `openContent` Schritt 10).
  /// Die Bitoperationen wirken nur auf Code-Units unter 2^16.
  static bool _sameHex(String actual, String expected) {
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }

  static void _checkKey(Uint8List key, String name) {
    if (key.length != _keyLength) throw ArgumentError('genau 32 Byte erwartet', name);
  }

  static void _checkId(String id, String name) {
    if (!StorageFormatV1.isId(id)) throw ArgumentError('genau 32 Zeichen [0-9a-f] erwartet', name);
  }
}

/// Rahmen der Blöcke einer Datei: Schlüssel (einmal importiert), Nonce-Präfix, Kontext C und vollständiger Kopf.
final class _BlockFrame {
  _BlockFrame(this.key, this.prefix, this.context, this.head);

  /// Rahmen zum Öffnen von [file] mit dem geprüften Kopf [header]: Präfix (kopiert) und Kopf aus der Datei.
  factory _BlockFrame.fromFile(AesGcmSecretKey key, Uint8List context, Uint8List file, FnxHeader header) =>
      _BlockFrame(
        key,
        Uint8List.fromList(Uint8List.sublistView(file, FnxFormat.prefixOffset, FnxFormat.lengthOffset)),
        context,
        Uint8List.sublistView(file, 0, header.headerLength),
      );

  final AesGcmSecretKey key;
  final Uint8List prefix;
  final Uint8List context;
  final Uint8List head;

  /// Nonce von Block [index]: `Präfix(8) ‖ uint32(index)`, je Aufruf neu angelegt.
  Uint8List nonce(int index) {
    final out = Uint8List(StorageCrypto._nonceLength)..setRange(0, FnxFormat.prefixLength, prefix);
    ByteData.sublistView(out).setUint32(FnxFormat.prefixLength, index);
    return out;
  }

  /// AAD von Block [index]: `C ‖ Kopf ‖ uint32(index) ‖ uint8(last ? 1 : 0)`, je Aufruf neu angelegt.
  Uint8List aad(int index, {required bool last}) {
    final at = context.length + head.length;
    final out = Uint8List(at + 5)
      ..setRange(0, context.length, context)
      ..setRange(context.length, at, head);
    ByteData.sublistView(out).setUint32(at, index);
    out[at + 4] = last ? 1 : 0;
    return out;
  }
}

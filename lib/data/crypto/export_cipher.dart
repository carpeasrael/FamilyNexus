/// Verschlüsselt und öffnet Exportdateien mit einem Passwort (#563, E-120): Argon2id aus `package:hashlib`, AES-256-GCM
/// aus `package:webcrypto` (nativ BoringSSL, im Browser WebCrypto). Eigener Code baut nur den Rahmen; Kopf und Grenzen
/// prüft `ExportFormat`. Es wird nichts protokolliert.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hashlib/hashlib.dart' show Argon2, Argon2Type, Argon2Version;
import 'package:webcrypto/webcrypto.dart';

import '../../domain/encrypted_export.dart';

/// Eingaben der Schlüsselableitung.
typedef ExportKdfInput = ({Uint8List password, Uint8List salt, int memoryKiB, int iterations});

typedef ExportKeyDerivation = Future<Uint8List> Function(ExportKdfInput input);

/// Inhalt einer geöffneten Datei. Ohne eigenes `toString()`, damit kein Klartext in Texte gerät.
final class OpenedExport {
  const OpenedExport({required this.kind, required this.text});
  final ExportKind kind;
  final String text;
}

final class ExportCipher {
  /// [cost] und [derive] setzen nur Tests: niedriger Aufwand bzw. Nachweis, dass nicht abgeleitet wird.
  const ExportCipher({this.cost = ExportKdfCost.standard, this.derive = deriveInBackground});

  /// Aufwand beim Versiegeln. Beim Öffnen gilt der Wert aus der Datei.
  final ExportKdfCost cost;
  final ExportKeyDerivation derive;

  static const int _tagBits = ExportFormat.tagLength * 8;

  /// Nativ in einem eigenen Isolate. Im Browser rechnet `compute` im selben Thread am Stück; der Aufrufer zeigt vorher
  /// einen Hinweis an.
  static Future<Uint8List> deriveInBackground(ExportKdfInput input) => compute(deriveKey, input);

  /// Argon2id (Version 1.3) mit Parallelität 1. Nur die Bytes verlassen die Funktion: `Argon2HashDigest.toString()`
  /// enthielte den Schlüssel.
  static Uint8List deriveKey(ExportKdfInput input) => Argon2(
        type: Argon2Type.argon2id,
        version: Argon2Version.v13,
        parallelism: ExportFormat.parallelism,
        memorySizeKB: input.memoryKiB,
        iterations: input.iterations,
        hashLength: ExportFormat.keyLength,
        salt: input.salt,
      ).convert(input.password).bytes;

  /// Versiegelt [text] mit [password]; Salt und Nonce je Aufruf neu.
  ///
  /// Gespeichert wird UTF-8: Ein einzelnes Surrogat wird zu U+FFFD, ein U+FEFF ganz am Anfang entfällt beim Öffnen. Die
  /// Datenübersicht beginnt immer mit ihrer Überschrift.
  ///
  /// Wirft [ExportException] (`tooLarge`) über [ExportFormat.maxPlainBytes] und [ArgumentError], wenn [password] die
  /// Regeln aus [ExportPassword.check] verletzt.
  Future<Uint8List> seal(String text, {required String password, required ExportKind kind}) async {
    if (ExportPassword.check(password) != null) throw ArgumentError('verletzt die Passwortregeln', 'password');
    final plain = utf8.encode(text);
    if (plain.length > ExportFormat.maxPlainBytes) throw const ExportException(ExportError.tooLarge);
    final random = Random.secure();
    final salt = _draw(random, ExportFormat.saltLength);
    final nonce = _draw(random, ExportFormat.nonceLength);
    final head = ExportFormat.header(kind: kind, cost: cost, salt: salt, nonce: nonce);
    final key = await _key(password, salt, cost);
    final sealed = await key.encryptBytes(plain, nonce, additionalData: head, tagLength: _tagBits);
    return Uint8List(head.length + sealed.length)
      ..setAll(0, head)
      ..setAll(head.length, sealed);
  }

  /// Öffnet [file]. Klartext gibt es erst, wenn die ganze Datei samt Kopf geprüft ist.
  ///
  /// Wirft [ExportException]; Umgebungsfehler der Bibliotheken gehen unverändert nach oben. [ArgumentError], wenn
  /// [ExportPassword.canTry] nicht gilt.
  Future<OpenedExport> open(Uint8List file, {required String password}) async {
    final head = ExportFormat.parse(file);
    if (!ExportPassword.canTry(password)) throw ArgumentError('leer oder zu lang', 'password');
    final key = await _key(password, head.salt, head.cost);
    final Uint8List plain;
    try {
      plain = await key.decryptBytes(head.sealed, head.nonce, additionalData: head.bytes, tagLength: _tagBits);
    } on OperationError {
      throw const ExportException(ExportError.wrongPasswordOrDamaged);
    }
    final kind = ExportKind.fromCode(head.kindCode);
    if (kind == null) throw const ExportException(ExportError.unsupportedVersion);
    try {
      return OpenedExport(kind: kind, text: const Utf8Decoder().convert(plain));
    } on FormatException {
      throw const ExportException(ExportError.damaged);
    }
  }

  Future<AesGcmSecretKey> _key(String password, Uint8List salt, ExportKdfCost cost) async {
    final secret = await derive((
      password: utf8.encode(password),
      salt: Uint8List.fromList(salt),
      memoryKiB: cost.memoryKiB,
      iterations: cost.iterations,
    ));
    // `importRawKey` nähme auch 16 Byte an und rechnete dann AES-128.
    if (secret.length != ExportFormat.keyLength) throw StateError('Schlüsselableitung: falsche Länge');
    return AesGcmSecretKey.importRawKey(secret);
  }

  static Uint8List _draw(Random random, int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = random.nextInt(256);
    }
    return out;
  }
}

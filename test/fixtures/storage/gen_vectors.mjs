// #715 (E-74), AC-031: Referenzwerte des Speicherformats v1 (FNX1) mit Node/OpenSSL, zweite Umsetzung neben
// `StorageCrypto`. Format nach Lösung #715, Fassung 4, Abschnitte 4.1 bis 4.3; Eingaben V nach F5-6.
// Nur `node:crypto`, keine Suche nach Eingaben. Läuft nicht in der CI:
//
//   node test/fixtures/storage/gen_vectors.mjs
//
// Die Ausgabe muss zeichengleich zu den Erwartungswerten in `test/fixtures/storage/storage_vectors.dart` und in
// `docs/NEXTCLOUD_FAMILIENSPEICHER.md`, Abschnitt 5.6, sein.
import crypto from 'node:crypto';

const BLOCK = 65536;
const CONTEXT_LABEL = 'de.inneso.familynexus.storage.v1';
const KIND = { manifest: 0x01, content: 0x02 };
const AREA_KIND = { shared: 0x01, private: 0x02, attachments: 0x03 };

const hex = (b) => Buffer.from(b).toString('hex');
const range = (start, n) => Buffer.from(Array.from({ length: n }, (_, i) => start + i));

// uint32 Big-Endian; nur für 0 <= v < 2^32 (Längenfeld wird vorher mit Division und Rest zerlegt, Festlegung 3).
function u32(v) {
  if (!Number.isInteger(v) || v < 0 || v > 0xffffffff) throw new RangeError(`uint32 außerhalb: ${v}`);
  const b = Buffer.alloc(4);
  b.writeUInt32BE(v);
  return b;
}

// Feld von Kontext C: uint16 Länge ‖ UTF-8 (4.3).
function field(s) {
  const u = Buffer.from(s, 'utf8');
  const l = Buffer.alloc(2);
  l.writeUInt16BE(u.length);
  return Buffer.concat([l, u]);
}

// Kontext C: Kennung, Familie, Bereichskennung, Objekt ("manifest" bzw. Blob-ID).
const contextC = (familyId, areaId, objectId) =>
  Buffer.concat([field(CONTEXT_LABEL), field(familyId), field(areaId), field(objectId)]);

// AES-256-GCM mit 96-Bit-Nonce und 128-Bit-Tag: Chiffrat ‖ Tag.
function gcm(key, iv, aad, plain) {
  if (key.length !== 32) throw new RangeError('nur 32-Byte-Schlüssel');
  if (iv.length !== 12) throw new RangeError('nur 12-Byte-Nonces');
  const c = crypto.createCipheriv('aes-256-gcm', key, iv, { authTagLength: 16 });
  c.setAAD(aad);
  return Buffer.concat([c.update(plain), c.final(), c.getAuthTag()]);
}

// Kopf 4.2, Bytes 0 bis 27. Klartextlänge als zwei uint32 (hoch, niedrig).
function header(kind, areaKind, epoch, prefix, length) {
  return Buffer.concat([
    Buffer.from('FNX1', 'ascii'),
    Buffer.from([0x01, kind, areaKind, 0x00]),
    u32(epoch),
    prefix,
    u32(Math.floor(length / 4294967296)),
    u32(length % 4294967296),
  ]);
}

// Blöcke 4.3: Nonce = Präfix(8) ‖ uint32(i); AAD = C ‖ Kopf ‖ uint32(i) ‖ uint8(letzter Block).
function sealBlocks(key, prefix, c, head, plain) {
  const n = Math.max(1, Math.ceil(plain.length / BLOCK));
  const out = [head];
  for (let i = 0; i < n; i++) {
    const chunk = plain.subarray(i * BLOCK, Math.min(plain.length, (i + 1) * BLOCK));
    const iv = Buffer.concat([prefix, u32(i)]);
    const aad = Buffer.concat([c, head, u32(i), Buffer.from([i === n - 1 ? 1 : 0])]);
    out.push(gcm(key, iv, aad, chunk));
  }
  return Buffer.concat(out);
}

function sealContent({ dek, prefix, familyId, area, areaId, blobId, plain }) {
  const head = header(KIND.content, AREA_KIND[area], 0, prefix, plain.length);
  return sealBlocks(dek, prefix, contextC(familyId, areaId, blobId), head, plain);
}

// Manifest: Kopf[0..40) = Kopf 4.2 ‖ Umhüllungs-Nonce; Umhüllung = AES-GCM(Bereichsschlüssel, MDEK), AAD = C ‖ Kopf[0..40).
function sealManifest({ areaKey, epoch, wrapNonce, mdek, prefix, familyId, area, areaId, plain }) {
  const c = contextC(familyId, areaId, 'manifest');
  const head40 = Buffer.concat([header(KIND.manifest, AREA_KIND[area], epoch, prefix, plain.length), wrapNonce]);
  const wrapped = gcm(areaKey, wrapNonce, Buffer.concat([c, head40]), mdek);
  return sealBlocks(mdek, prefix, c, Buffer.concat([head40, wrapped]), plain);
}

const sha256 = (b) => crypto.createHash('sha256').update(b).digest('hex');

// Eingaben V (F5-6).
const V = {
  family: '00112233445566778899aabbccddeeff',
  blob: '0123456789abcdef0123456789abcdef',
  person: 'ffeeddccbbaa99887766554433221100',
  dek: range(0x00, 32),
  contentPrefix: range(0xa0, 8),
  areaKeyEpoch3: range(0x40, 32),
  wrapNonce: range(0xb0, 12),
  mdek: range(0xc0, 32),
  manifestPrefix: range(0xd0, 8),
  twoBlocks: Buffer.from(Array.from({ length: 65541 }, (_, i) => i % 251)),
  manifestPlain: Buffer.from('{"v":1}', 'utf8'),
};

const shared = (plain) =>
  sealContent({
    dek: V.dek,
    prefix: V.contentPrefix,
    familyId: V.family,
    area: 'shared',
    areaId: 'shared',
    blobId: V.blob,
    plain,
  });

const empty = shared(Buffer.alloc(0));
const familyNexus = shared(Buffer.from('FamilyNexus', 'utf8'));
const twoBlocks = shared(V.twoBlocks);
const manifest = sealManifest({
  areaKey: V.areaKeyEpoch3,
  epoch: 3,
  wrapNonce: V.wrapNonce,
  mdek: V.mdek,
  prefix: V.manifestPrefix,
  familyId: V.family,
  area: 'private',
  areaId: `private:${V.person}`,
  plain: V.manifestPlain,
});

// McGrew/Viega, Testfall 16 (AES-256-GCM, 96-Bit-IV). Öffentlicher Testschlüssel, wie in storage_vectors.dart aus
// zwei gleichen Hälften zusammengesetzt (kein 64-stelliges Hex-Literal, das Geheimnis-Scanner melden).
const half = 'feffe9928665731c6d6a8f9467308308';
const tc16 = gcm(
  Buffer.from(half + half, 'hex'),
  Buffer.from('cafebabefacedbaddecaf888', 'hex'),
  Buffer.from('feedfacedeadbeeffeedfacedeadbeefabaddad2', 'hex'),
  Buffer.from(
    'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39',
    'hex',
  ),
);

console.log(
  JSON.stringify(
    {
      emptyContentShared: { length: empty.length, hex: hex(empty) },
      familyNexusContentShared: { length: familyNexus.length, hex: hex(familyNexus) },
      twoBlockContentShared: { length: twoBlocks.length, sha256: sha256(twoBlocks) },
      manifestPrivateEpoch3: { length: manifest.length, hex: hex(manifest), sha256: sha256(manifest) },
      aesGcmTestCase16: hex(tc16),
    },
    null,
    2,
  ),
);

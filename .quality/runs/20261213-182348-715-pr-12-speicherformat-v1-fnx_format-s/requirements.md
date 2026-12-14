# Anforderung: #715 PR 1 von 2 – Speicherformat v1 (FNX1), StorageCrypto mit webcrypto 0.6.4, Tests, Doku

## Kontext

**Ziel:** Erster von zwei gestapelten PRs zu #715 (Familienspeicher S1, Teil von #120, E-74, SA-9). PR 1 legt das schwer rückholbare Ablageformat v1 (`.fnx`, Magic `FNX1`) fest und setzt es um. Dazu gehören die Verschlüsselungsschicht `StorageCrypto` (AES-256-GCM über `package:webcrypto` 0.6.4), feste Testvektoren und die Dokumentation des Formats. PR 2 (`feat/715-storage-domain`, `Closes #715`) bringt die übrige Domäne, Rechte, `StorageRemote`, Writer, Uploader und Fake.

**Nutzen:** Das Format ist vor jedem Altbestand eingefroren und gegen eine zweite Umsetzung (Node/OpenSSL) belegt, auf der VM und im Browser (Chrome mit DDC und Wasm). Die Kryptobibliothek ist gepflegt (Nachweis nach STD-SEC-09 in Fassung 5, F5-2). Für Nutzer ist nichts sichtbar.

**Grundlage (maßgeblich):** `build/qg-input/issue715_loesung.md`:
- Fassung 4: Teile 1 bis 4 vom 11.12.2026, Entscheidung F12, Nachtrag vom 11.12.2026, Hinweise der Prüfer (Iteration 4).
- Fassung 5 vom 13.12.2026: ersetzt F1 und die Stellen aus ihrer Ersetzungstabelle.
- Hinweise der Prüfer zu Fassung 5 (Iteration 5): Festlegungen 1 bis 7 sind verbindlich, 1 bis 4 schon vor PR 1.

Dazu die Entscheidungen des Herausgebers vom 13.12.2026 (`build/qg-input/entscheidungen_herausgeber_20261213.md`): Q-01 bis Q-07 wie vorgeschlagen entschieden, F13 bis F17 bestätigt, D-1 bis D-3 sowie K-1 und K-2 gelten.

Überholt ist `docs/qg-auftraege-release-1.3.md` (Zeilen 9 und 81, `cryptography` 2.9.0).

**Kein Fix:** Es ist ein neues Feature. Es gibt keine Root Cause. Ist-Stand (am Stand `acbf8d42` geprüft):
- `lib/domain/storage/` und `lib/data/storage/` gibt es nicht.
- Weder `webcrypto` noch `boring` stehen in `pubspec.yaml` oder `pubspec.lock`.
- `docs/NEXTCLOUD_FAMILIENSPEICHER.md` (im Folgenden „FS“) hat keinen Abschnitt 5.6, §5.1 nennt die Bibliothek noch offen (FS:111-114).
- E-74 steht in `docs/ENTSCHEIDUNGEN.md:472`, Überschrift mit dem Status „geplant, nicht umgesetzt“.
- Wächter für direkte Abhängigkeiten: `test/store/docs_consistency_test.dart:60-79`.
- `test/architecture_test.dart:19-53` kennt keine Kryptobibliothek.
- Die Quellen der eingefrorenen Werte bestehen weiter: `attachment_policy.dart:26-42` (Endungen) und `:48` (Zeichenliste).
- `pubspec.lock:1148-1150`: Block `sdks:` mit `dart: ">=3.13.5 <4.0.0"` und `flutter: ">=3.47.0"`.

**Betroffene Komponenten:**
- Neu: `lib/domain/storage/` (reines Dart, einschließlich `storage_area.dart` in schlanker Form, D-4) und `lib/data/storage/storage_crypto.dart` (einzige Datei mit `package:webcrypto`).
- `pubspec.*`: trägt der Orchestrator ein.
- Neue Tests.
- Doku: FS, E-74, `docs/ABHAENGIGKEITEN.md`, `docs/ARCHITEKTUR.md`, `README.md`, Codetestplan, Checkliste der Gerätenachtests.

## Umfang

- **In Scope:**
  - **Abhängigkeit:**
    - `pubspec.yaml`: `webcrypto: 0.6.4`, exakt gepinnt.
    - `pubspec.lock` aus `flutter pub get`: genau die 7 Änderungen aus F5-3. Beide Dateien trägt der Orchestrator ein, nicht der Implementierer.
    - `docs/ABHAENGIGKEITEN.md` nach F5-7 und Festlegung 1.
  - **Domäne (`lib/domain/storage/`):**
    - `fnx_format.dart`: Kopfkonstanten, Kopfaufbau und -prüfung, `sealedLength`, `blocksFor`.
    - `storage_format_v1.dart`: eingefrorene Konstanten als Literale, `readInt`, Formen von ID, Matrix-ID und MIME (Fassung 4, Abschnitt 7).
    - `storage_names.dart`: `StorageNames.normalizeV1`, `StorageTypesV1`, `WriteRules` (Fassung 4, Abschnitt 7).
    - `storage_area.dart` in schlanker Form (Q-01, D-4), nur:
      - sealed `StorageArea` mit den drei Unterarten `SharedArea`, `PrivateArea`, `AttachmentArea`;
      - `ManifestArea` für gemeinsam und privat;
      - Bereichsart-Byte (`0x01`/`0x02`/`0x03`);
      - Bereichskennung für die AAD (`shared`, `private:<p>`, `attachments:<p>`);
      - `personId` wird beim Anlegen auf `^[0-9a-f]{32}$` geprüft (`ArgumentError`).
  - **Daten (`lib/data/storage/storage_crypto.dart`):**
    - Versiegeln und Öffnen von Inhalten und Manifesten nach Fassung 4, 4.2 bis 4.4.
    - Vorbedingungen beim Versiegeln aus den Wertebereichen von 4.2 (Epoche 1 bis 2 147 483 647, Manifestgröße; AC-033).
    - `familyId` und `blobId` prüft `StorageCrypto` mit den Formen aus `StorageFormatV1` (`ArgumentError`, Q-01).
    - `openManifest` erhält die Schlüssel über `keyFor`, eine Funktion Epoche → Schlüssel oder `null`, kein `StorageKeyRing` (der kommt in PR 2; Q-01).
    - Fehlerabbildung nach Festlegung 2; nur 32-Byte-Schlüssel (Festlegung 5).
    - `StorageRandom` als einzige Testnaht.
    - Eingaben bleiben bis zum Ende des Futures unverändert; der Schlüssel wird einmal je Datei importiert.
  - **Tests:**
    - S1-AC5: Vektoren mit allen Eingaben aus F5-6, browserfähig.
    - S1-AC1: Manipulation, Krypto-Teil.
    - Aus S1-AC8 nur Kopf und Namen.
    - S1-AC7: Architektur mit Festlegungen 3 und 6.
    - Browserfähige Grenzfälle ab 2^32 (Festlegung 3).
    - Generator `test/fixtures/storage/gen_vectors.mjs`.
    - VM-Test der Isolat-Fähigkeit: `Isolate.run` gegen Haupt-Isolat, 1 MiB (AC-034, Q-04).
  - **Doku:**
    - FS Abschnitt 5.6 „Format v1“.
    - FS §5.1, Punkt „Algorithmen“: Bibliothek `webcrypto`, BoringSSL nativ, WebCrypto im Browser (Q-02).
    - E-74-Nachtrag mit F16, F17, den Festlegungen 1, 4 und 7 und der Bestätigung F13 bis F17.
    - `docs/ARCHITEKTUR.md` (neue Ordner, Ort der Bibliothek).
    - `README.md`, Abschnitt „Requirements“.
    - Zeile #715 im Codetestplan.
    - Plattform-Pflichtschritt in `User E2E Test/Checkliste_Geraetenachtests.md` (F5-5 Punkt 7, Festlegung 7).
    - PR-Text mit dem STD-SEC-09-Nachweis und der Bestätigung F13 bis F17 (AC-026).
- **Out of Scope (PR 2 oder später):**
  - Domäne: `StorageItem`, `ManifestCodec`, `ManifestGuard`, `ManifestView`, `StorageTree`, `ManifestOps`, `StorageKeyRing`, `StorageQuota`, Regel unter 14 (`privacy_rule.dart`), `StoragePaths`.
  - Rechte in `lib/domain/permissions.dart`.
  - Daten: `StorageRemote`, `ManifestWriter`, `BlobUploader`, `test/support/fake_nextcloud.dart`.
  - Tests S1-AC2, S1-AC3, S1-AC4, S1-AC6, S1-AC9, S1-AC10, S1-AC11, S1-AC12 und die Codec- und Anzeigeteile von S1-AC8. Dazu die browserfähigen Grenzfälle von `storage_quota_test` und vom Codec-Fall `enc` (Festlegung 3, gehören zu PR 2).
  - FS: übrige Abschnitte und Statuszeile (§6, §7, §8, §9, §10, §11, §12, :158). Von §5.1 kommt nur der Punkt „Algorithmen“ in PR 1 (Q-02).
  - Status in der Überschrift von E-74: bleibt in PR 1 unverändert; PR 2 zieht ihn zusammen mit der FS-Statuszeile nach (Q-07).
  - `docs/OFFEN.md`, mit Flatpak-Download (F5-5 Punkt 5) und Windows ARM (Punkt 4, F15).
  - `StorageFlags` (`storage_flags.dart`) und die Prüfung `StorageFlags.enabled == false`: kommen mit PR 2 (Q-03).
  - Nutzung von `Isolate.run`/`compute` im Produktcode (S2). AC-034 belegt in PR 1 nur die Fähigkeit.
  - Streaming-API (S5), Verdrahtung, Oberfläche, l10n und Nutzertexte (S2).
  - Chrome-Job in der CI (Governance, `dart.yml` bleibt unverändert).
  - Release, Merge und `tool/e2e.sh`.
  - Änderungen an `tool/`, `.github/workflows/`, `test/architecture_test.dart`, `lib/domain/attachment_policy.dart` und `docs/qg-auftraege-*.md`.
  - Vermerke in den Issues #716, #563, #664 und #684 (Aufgabe des Orchestrators bzw. Herausgebers, nicht dieses PRs).
- Der Umfang bleibt im Verhältnis zum Ticket. Zusätzliche Anforderungen aus der Analyse (Nebenwirkungen, Randfälle) gehören als offene Frage Q-xx oder als Out of Scope in die Anforderung, nicht als weitere Abnahmekriterien.

**Benannte Abweichungen von Fassung 4, Abschnitt 15 (PR-Aufteilung)** — D-1 bis D-3 gelten (bestätigt durch den Herausgeber am 13.12.2026), D-4 nach Q-01 (entschieden am 13.12.2026):
- **D-1 (bestätigt):** Die Zeile im Codetestplan und der Plattform-Pflichtschritt in der Checkliste kommen schon in PR 1, nicht erst in PR 2. Grund: Laut F5-5 Punkt 7 ist der Schritt mit dem ersten Release-Build nach PR 1 fällig; der Auftrag nennt beide für PR 1.
- **D-2 (bestätigt):** `README.md` („Requirements“) kommt in PR 1 (Hinweis der Prüfer, Iteration 5, „Doku“). Grund: Der Build-Hook läuft ab PR 1 in jedem Build.
- **D-3 (bestätigt):** Zusätzliche Testdateien, die die Lösung nicht nennt, keine Abweichung im Verhalten:
  - `test/domain/storage/storage_format_v1_test.dart`: Der Inhalt von `storage_format_v1.dart` kommt mit PR 1 und braucht einen Test (STD-TEST-01, STD-TEST-05).
  - `test/docs/storage_format_docs_test.dart`: STD-TEST-01 für die Doku-AC, nach dem Muster von `docs_consistency_test.dart`.
  - Eine Laufzeitmessung (STD-PERF-01, STD-TEST-07).
- **D-4 (Q-01, entschieden):** `lib/domain/storage/storage_area.dart` kommt in schlanker Form (siehe In Scope) schon in PR 1, obwohl Abschnitt 15 die Datei PR 2 zuordnet. Grund: `openManifest` verlangt einen Kontext vom Typ `ManifestArea` (Fassung 4, 4.4 und 4.6); ohne diese Typen müsste PR 2 die Signaturen von `StorageCrypto` wieder ändern. Die übrigen Teile der Bereichsdomäne (z. B. `StorageKeyRing`) bleiben in PR 2.

**Benannte Konkretisierungen (keine Abweichung im Verhalten, aber nicht wörtlich in der Lösung)** — K-1 und K-2 gelten (bestätigt durch den Herausgeber am 13.12.2026):
- **K-1 (bestätigt):** AC-033 verlangt beim Versiegeln die Wertebereiche, die 4.2 für den Kopf festlegt (Manifest-Epoche ≥ 1 als uint32, Manifest ≤ 16 777 216 Byte). Die Lösung nennt sie nur für das Lesen (4.4). Ohne die Prüfung entstünden still Dateien, die der eigene Leser ablehnt. Die Obergrenze der Epoche beim Versiegeln ist 2 147 483 647 (Q-06, entschieden).
- **K-2 (bestätigt):** AC-022 (e) prüft zusätzlich den Bezeichner `fillRandomBytes` automatisch. Die Lösung legt nur fest, dass er nicht genutzt wird (F5-4, Fassung 5 Abschnitt „Einzige Stelle mit `package:webcrypto`“), und nennt ihn nicht in der Liste von S1-AC7.

## Abnahmekriterien

Begriffe: „Inhalt“ ist eine `.fnx` der Art `0x02`, „Manifest“ eine der Art `0x01`. Fehlerarten (Fassung 4, 4.4): `notFnx`, `damaged`, `unsupportedVersion`, `wrongKind`, `wrongArea`, `tooLarge`, `hashMismatch`, `authFailed`, `unknownEpoch`. Testnamen enthalten die AC-ID dieser Datei und, wo vorhanden, die S1-AC-ID der Lösung (STD-TEST-01). Ausnahme nach Q-05 (entschieden, wie bei #744): AC-001 (Diff-Teil), AC-024 und AC-031 werden mit Befehl und vollständiger Ausgabe im Testbericht belegt; alle übrigen AC haben einen Test mit AC-ID im Namen.

**Vektoreingaben V** (F5-6):

| Eingabe | Wert |
|---|---|
| Familie | `00112233445566778899aabbccddeeff` |
| Blob-ID (Inhalte) | `0123456789abcdef0123456789abcdef` |
| Person (privates Manifest) | `ffeeddccbbaa99887766554433221100` |
| DEK | Bytes `00` bis `1f` |
| Präfix (Inhalte) | Bytes `a0` bis `a7` |
| Bereichsschlüssel (Epoche 3) | Bytes `40` bis `5f` |
| Umhüllungs-Nonce | Bytes `b0` bis `bb` |
| MDEK | Bytes `c0` bis `df` |
| Präfix (Manifest) | Bytes `d0` bis `d7` |
| Zwei-Block-Inhalt | 65 541 Byte, Byte i = `i mod 251` |
| Manifest-Klartext | `{"v":1}` (7 Byte) |

### Abhängigkeit

- **AC-001** – Abhängigkeit gepinnt, Lock nur mit den 7 erwarteten Änderungen
  - **Gegeben:** der Branch gegenüber `main` @ `acbf8d42`.
  - **Wenn:** `pubspec.yaml` und `pubspec.lock` verglichen werden.
  - **Dann gilt in `pubspec.yaml`:**
    - Unter `dependencies:` steht genau die Zeile `  webcrypto: 0.6.4`, ohne `^` und ohne Bereich, mit einem Kommentar zu Zweck und Lizenz im Stil der vorhandenen Einträge.
    - `cryptography` steht nirgends.
    - `boring` steht nicht als direkte Abhängigkeit.
  - **Dann gilt in `pubspec.lock`:** Es ändern sich genau diese 7 Pakete, alle übrigen Einträge bleiben byte-gleich:

    | Paket | vorher | nachher | Art im Lock |
    |---|---|---|---|
    | `webcrypto` | – | 0.6.4 | direct main |
    | `boring` | – | 0.6.0 | transitive |
    | `native_toolchain_cmake` | – | 0.3.4 | transitive |
    | `change_case` | – | 2.2.0 | transitive |
    | `code_assets` | 1.2.1 | 2.2.0 | transitive |
    | `native_toolchain_c` | 0.19.2 | 0.19.6 | transitive |
    | `objective_c` | 9.5.0 | 9.6.4 | transitive |

    - Zu den unveränderten Einträgen gehört der Block `sdks:` (`dart: ">=3.13.5 <4.0.0"`, `flutter: ">=3.47.0"`). F5-3 nennt dafür keine Änderung. Ändert `flutter pub get` ihn doch, meldet der Orchestrator das als Abweichung von F5-3 an den Herausgeber, statt dieses AC still anzupassen.
  - **Nachweis:**
    - Test mit AC-001 im Namen in `test/docs/storage_format_docs_test.dart`: Pin in `pubspec.yaml`, die 7 Versionen und der Block `sdks:` in `pubspec.lock`.
    - Diff-Teil: Befehl `git diff main -- pubspec.lock` mit vollständiger Ausgabe im Testbericht; sie zeigt nur diese 7 Pakete. Ausnahme von STD-TEST-01 nach Q-05 (wie bei #744).

- **AC-002** – `docs/ABHAENGIGKEITEN.md` nach F5-7 und Festlegung 1
  - **Gegeben:** AC-001 ist erfüllt.
  - **Wenn:** `docs/ABHAENGIGKEITEN.md` gelesen wird.
  - **Dann:**
    - Es gibt genau eine Zeile `` | `webcrypto` | direct main | 0.6.4 | 2026-12-10 | apache-2.0 | … | … | ``. Ihr Hinweis nennt AES-256-GCM des Familienspeichers (#715, E-74) und verweist auf den STD-SEC-09-Nachweis in E-74.
    - Es gibt je eine Zeile „transitive“:
      - `boring` 0.6.0 (bsd-3-clause): BoringSSL als Native Asset.
      - `native_toolchain_cmake` 0.3.4 (apache-2.0): nur beim Bau aus Quellen.
      - `change_case` 2.2.0 (mit): Der Hinweis lautet sinngemäß „nicht aktiv gepflegt, nur Build-Hook über `native_toolchain_cmake`, F17, E-74“.
    - Die Zeilen `code_assets`, `native_toolchain_c` und `objective_c` tragen 2.2.0, 0.19.6 und 9.6.4. Für diese drei Zeilen gilt außerdem:
      - Spalte „Veröffentlicht“: das Datum der neuen Version aus dem Pub-Cache, sonst „—“ (A-06). Das alte Datum (2026-06-01, 2026-06-29, 2026-07-27) steht nicht mehr da.
      - Spalte „Pub-Punkte“: „—“ (A-06). Die alten Werte 160 bzw. 150 gehören zur alten Version.
      - Spalte „Lizenz“ bleibt `bsd-3-clause`.
      - Der Hinweis ist nachgezogen: kein veraltetes „neuer: …“, das kleiner oder gleich der neuen Version ist.
    - Die Stand-Zeile ist auf 2026-12-13 nachgezogen, wie in Annahme A-06 beschrieben.
    - Für jedes der 7 Pakete ist die Version in der Datei gleich der Version in `pubspec.lock`.
    - Der Bestandstest `test/store/docs_consistency_test.dart` („führt jede direkte Abhängigkeit …“) ist grün.
  - **Nachweis:** Test in `test/docs/storage_format_docs_test.dart` (Versionen gegen das Lock, Art, Lizenz, für die drei angehobenen Zeilen kein altes Datum und Pub-Punkte „—“) und der Bestandstest.

### Format v1, Kopf und Längen (S1-AC8, Teil Kopf)

- **AC-003** – Kopf v1 Byte für Byte (Fassung 4, 4.2)
  - **Gegeben:** Kopfdaten Art Inhalt, Bereich `shared`, Epoche 0, Präfix `a0..a7`, Klartextlänge 0. Dazu Kopfdaten Art Manifest, Bereich privat, Epoche 3, Präfix `d0..d7`, Länge 7, Umhüllungs-Nonce `b0..bb`.
  - **Wenn:** Der Kopf wird gebaut.
  - **Dann:**
    - Der Inhalts-Kopf ist genau 28 Byte lang: `464e5831 01 02 01 00 00000000 a0a1a2a3a4a5a6a7 00000000 00000000`.
    - Die ersten 40 Byte des Manifest-Kopfs sind `464e5831 01 01 02 00 00000003 d0d1d2d3d4d5d6d7 00000000 00000007 b0b1b2b3b4b5b6b7b8b9babb`. Der vollständige Kopf ist 88 Byte lang (Bytes 40 bis 87: umhüllter MDEK, 48 Byte).
    - Die Bereichsart ist `0x01` für shared, `0x02` für private, `0x03` für attachments.
  - **Nachweis:** `test/domain/storage/fnx_format_test.dart` und der Vergleich mit den Vektoren aus AC-006.

- **AC-004** – `sealedLength` und `blocksFor` an den Blockgrenzen
  - **Gegeben:** Klartextlängen L = 0, 1, 65 536 und 65 537.
  - **Wenn:** `blocksFor(L)` und `sealedLength(Art, L)` berechnet werden.
  - **Dann:**
    - Blöcke: 1, 1, 1, 2.
    - Inhalt: 44, 45, 65 580, 65 597.
    - Manifest: 104, 105, 65 640, 65 657.
    - Gegenprobe mit den Vektoren: Inhalt L = 65 541 ergibt 65 601, Manifest L = 7 ergibt 111.
  - **Nachweis:** `test/domain/storage/fnx_format_test.dart`.

- **AC-005** – Grenzfälle ab 2^32, browserfähig (Festlegung 3)
  - **Gegeben:** L = 4 294 967 295 (2^32 − 1), 4 294 967 296 (2^32) und 1 099 511 627 776 (2^40).
  - **Wenn:** `blocksFor`, `sealedLength` (Inhalt) und das Längenfeld (Offset 20 bis 27, zwei uint32 hoch/niedrig) berechnet bzw. geschrieben und gelesen werden.
  - **Dann:**

    | L | Blöcke | `sealedLength` (Inhalt) | Längenfeld (Bytes 20 bis 27) |
    |---|---|---|---|
    | 2^32 − 1 | 65 536 | 4 296 015 899 | `00000000 ffffffff` |
    | 2^32 | 65 536 | 4 296 015 900 | `00000001 00000000` |
    | 2^40 | 16 777 216 | 1 099 780 063 260 | `00000100 00000000` |

    - Das Lesen ergibt jeweils wieder L (Rundlauf).
    - Ein Kopf mit Längenfeld 2^40 + 1 (`00000100 00000001`) ergibt bei der Kopfprüfung `tooLarge`. Ein Kopf mit genau 2^40 besteht die Grenzprüfung.
    - Die Testdatei kommt ohne `dart:io` und ohne Isolate aus und hat keine Einschränkung `@TestOn`. Sie ist grün auf der VM, mit `flutter test --platform chrome` und mit `flutter test --platform chrome --wasm`.
  - **Nachweis:** `test/domain/storage/fnx_format_test.dart` in allen drei Läufen.

### StorageCrypto: Vektoren und Rundlauf (S1-AC5)

- **AC-006** – Testvektoren byte-gleich zu Node/OpenSSL (F5-6)
  - **Gegeben:** die Eingaben V.
    - Die Zufallswerte (Präfix, Umhüllungs-Nonce, MDEK) liefert ein eingeschleuster `StorageRandom` mit fester Folge.
    - Der DEK bzw. Bereichsschlüssel wird übergeben.
  - **Wenn:** versiegelt wird.
  - **Dann:**
    - Leerer Inhalt, Bereich shared: genau `464e58310102010000000000a0a1a2a3a4a5a6a70000000000000000ea40d036d9dce2d44c5ca67905f6b2e9` (44 Byte).
    - `FamilyNexus` (11 Byte), Bereich shared: genau `464e58310102010000000000a0a1a2a3a4a5a6a7000000000000000bb83883c13d4b3c40af0aa923dc63b08826fc31a6dc80f262cb5d46` (55 Byte).
    - Zwei-Block-Inhalt, Bereich shared: 65 601 Byte, SHA-256 `c9fc3f19cba0edefa80739500210a9a08f81481e894cc1ef05627125ab125bad`.
    - Manifest privat, Person aus V, Epoche 3: genau `464e58310101020000000003d0d1d2d3d4d5d6d70000000000000007b0b1b2b3b4b5b6b7b8b9babbc3c14246058f2d5ef327ed33213b82046ed956fb90c000482b1fbae0556d2c4f4f1299361b79bc5470b3cde6adc02f46aebbe7206d8f22d573932a13e4feb54e0df2bf51167ea3` (111 Byte), SHA-256 `34b72e00cc688b8ef93111e63db6be40c98b22743d0de7b74b5eba11275063e9`.
    - AES-GCM-Testfall 16 (McGrew/Viega) mit der gepinnten Version und demselben Aufrufweg wie `StorageCrypto` (`AesGcmSecretKey.importRawKey`, `encryptBytes`, Tag 128 Bit) ergibt `522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f66276fc6ece0f4e1768cddf8853bb2d551b`. Eingaben:
      - Schlüssel `feffe9928665731c6d6a8f9467308308feffe9928665731c6d6a8f9467308308`
      - IV `cafebabefacedbaddecaf888`
      - AAD `feedfacedeadbeeffeedfacedeadbeefabaddad2`
      - Klartext `d9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39`
  - **Nachweis:** `test/data/storage/storage_crypto_vectors_test.dart` (VM).

- **AC-007** – Vektoren und Fehlerabbildung im Browser
  - **Gegeben:** dieselbe Testdatei wie in AC-006, ohne `dart:io`, ohne Isolate, ohne Einschränkung `@TestOn`.
  - **Wenn:** Sie läuft mit `flutter test --platform chrome` und mit `flutter test --platform chrome --wasm`.
  - **Dann:**
    - Alle Fälle aus AC-006 sind in beiden Läufen grün.
    - Die Datei enthält dazu mindestens diese Fälle mit genau der Fehlerart, damit `OperationError → authFailed` auch über WebCrypto ausgeführt wird:
      - Zwei-Block-Inhalt mit gekipptem Bit im Chiffrat von Block 1: mit echtem Hash `hashMismatch`, mit dem Hash der Manipulation `authFailed`.
      - Inhalt mit anderer Familie im Kontext: `authFailed`.
      - Manifest-Vektor mit gekipptem Tag: `authFailed`.
  - **Nachweis:** Ausgabe beider Chrome-Läufe im Testbericht (`All tests passed`, Anzahl der Tests).

- **AC-008** – Rundlauf
  - **Gegeben:** die Vektordateien aus AC-006.
  - **Wenn:**
    - `openContent` mit DEK, Kontext (Familie, Bereich, Blob-ID) und SHA-256 der Datei aufgerufen wird,
    - bzw. `openManifest` mit `keyFor(3)` = `40..5f` und Kontext privat (Person aus V),
    - bzw. die Bereichskennung für die AAD von `SharedArea`, `PrivateArea(p)` und `AttachmentArea(p)` mit p = Person aus V direkt gelesen wird.
  - **Dann:**
    - Der Klartext ist byte-gleich: leer, `FamilyNexus`, Zwei-Block-Inhalt.
    - Beim Manifest ist er `{"v":1}`, und die gelieferte Kopf-Epoche ist 3.
    - Dasselbe gilt für Inhalte in den Bereichen private und attachments (Kopf `0x02` bzw. `0x03`, Bereichskennung `private:<p>` bzw. `attachments:<p>`) und für ein gemeinsames Manifest.
    - Die Bereichskennung ist genau `shared` (`SharedArea`), genau `private:ffeeddccbbaa99887766554433221100` (`PrivateArea(p)`) bzw. genau `attachments:ffeeddccbbaa99887766554433221100` (`AttachmentArea(p)`), nach Fassung 4, 4.1. Der Rundlauf allein bemerkt eine falsche Kennung nicht, weil Versiegeln und Öffnen C gleich bilden.
  - **Nachweis:** `storage_crypto_vectors_test.dart` (VM und Chrome). Die direkte Prüfung der Bereichskennungen im Vektortest oder in einer Testdatei unter `test/domain/storage/` (entscheidet der Entwurf).

### StorageCrypto: Prüfungen beim Öffnen (S1-AC1)

- **AC-009** – Kopf- und Längenprüfung von Inhalten in der Reihenfolge von 4.4
  - **Gegeben:** der Zwei-Block-Vektor bzw. der leere Vektor, `expectedSha256` = Hash der unveränderten Datei.
  - **Wenn:** `openContent` die folgenden Dateien öffnet.
  - **Dann:** genau diese Fehlerarten:

    | Datei | Fehlerart |
    |---|---|
    | leer (0 Byte); 3 Byte `FNX`; Magic gekippt; PNG-Signatur `89504e470d0a1a0a` mit 20 weiteren Byte | `notFnx` |
    | genau 4 Byte `FNX1`; 5 Byte `FNX1 01`; die ersten 27 Byte eines gültigen Kopfs | `damaged` |
    | Version `0x00` oder `0x02` (ab 5 Byte Länge) | `unsupportedVersion` |
    | Art `0x01` (Manifest) oder `0x00` | `wrongKind` |
    | Bereichsart ≠ erwartet (`0x02`, `0x03`, `0x00` bei Erwartung shared); privater Inhalt mit Kontext shared geöffnet | `wrongArea` |
    | reserviertes Byte `0x01` | `damaged` |
    | Epoche ≠ 0 (z. B. 1) | `damaged` |
    | Längenfeld um +1 oder −1 geändert (innerhalb der Grenze); um 1 Byte abgeschnitten; 1 Byte angehängt | `damaged` |

  - **Nachweis:** `test/data/storage/storage_crypto_tamper_test.dart`.

- **AC-010** – Zwei Schutzschichten für Inhalte: Hash vor AES-GCM
  - **Gegeben:** der Zwei-Block-Vektor. Für den Tausch der Blöcke dient ein Inhalt aus zwei vollen Blöcken (131 072 Byte), sonst gleiche Eingaben V.
  - **Wenn:** nach der Kopfprüfung ein Byte verändert ist. Fälle:
    - Präfix
    - Chiffrat in Block 0 und in Block 1
    - Tag
    - beide Blöcke vertauscht
    - letzter Block entfernt und Längenfeld angepasst, sodass die Gesamtlänge stimmt
  - **Dann:**
    - Jeder Fall ergibt mit dem echten `expectedSha256` die Fehlerart `hashMismatch`.
    - Mit dem SHA-256 der manipulierten Datei ergibt jeder Fall `authFailed`.
    - Mit richtigem Hash, aber falschem DEK bzw. falschem Kontext ergibt sich `authFailed`. Falscher Kontext: andere Familie, andere Blob-ID, andere Person bei Kontext privat.
    - Die unveränderte Datei ergibt mit einem `expectedSha256`, der nur im letzten Byte des Hashwerts (Byte 31) vom echten abweicht, `hashMismatch`. Das belegt den vollständigen Vergleich nach 4.4 Schritt 10.
  - **Nachweis:** `storage_crypto_tamper_test.dart`.

- **AC-011** – Fälschung mit bekanntem DEK wird erkannt (SA-9)
  - **Gegeben:** Ein Angreifer kennt DEK und Blob-ID des Vektors.
  - **Wenn:** Er versiegelt einen anderen Klartext gültig unter derselben Blob-ID und demselben Kontext neu.
  - **Dann:**
    - `openContent` mit dem `expectedSha256` des Originals ergibt `hashMismatch`.
    - Im selben Test liefert `openContent` mit dem Hash der Fälschung deren Klartext. Das belegt, dass nur die Hashprüfung die Fälschung abfängt.
  - **Nachweis:** `storage_crypto_tamper_test.dart`.

- **AC-012** – Prüfungen von Manifesten (4.4, `openManifest`, Schritte 1 bis 11)
  - **Gegeben:**
    - der Manifest-Vektor (privat, Epoche 3, 111 Byte);
    - `keyFor` (Funktion Epoche → Schlüssel oder `null`, Q-01) kennt die Epochen 3 und 4 (Epoche 4: anderer 32-Byte-Schlüssel) und liefert sonst `null`;
    - der Kontext ist vom Typ `ManifestArea` aus `storage_area.dart` (nur gemeinsam oder privat, Q-01), bei den ersten drei Zeilen privat mit der Person aus V.
  - **Wenn:** `openManifest` die folgenden Dateien öffnet.
  - **Dann:** genau diese Fehlerarten:

    | Datei | Fehlerart |
    |---|---|
    | Schritt 1 („wie oben“, 4.4 Schritt 1): leer (0 Byte); 3 Byte `FNX`; Magic des Manifest-Vektors gekippt; PNG-Signatur `89504e470d0a1a0a` mit 80 weiteren Byte (88 Byte) | `notFnx` |
    | Schritt 1 („wie oben“, 4.4 Schritte 2 und 3): genau 4 Byte `FNX1`; 5 Byte `FNX1 01`; die ersten 27 Byte des Manifest-Vektors | `damaged` |
    | Schritt 1 („wie oben“, 4.4 Schritt 2): Version des Manifest-Vektors auf `0x00` bzw. `0x02` gesetzt (volle Länge) | `unsupportedVersion` |
    | Inhalt (Art `0x02`) als Manifest geöffnet | `wrongKind` |
    | privates Manifest mit Kontext shared; Kopf mit Bereichsart `0x03` (bei beiden Kontexten) | `wrongArea` |
    | reserviertes Byte ≠ 0; Epoche 0 | `damaged` |
    | Epoche 5 (unbekannt) | `unknownEpoch` |
    | Epoche 3 im Kopf auf 4 umgeschrieben (bekannt) | `authFailed` |
    | Längenfeld geändert (innerhalb der Grenze); abgeschnitten; 1 Byte angehängt; Gesamtlänge 28 bis 87 Byte | `damaged` |
    | ein Bit gekippt in Präfix, Umhüllungs-Nonce, umhülltem MDEK, Chiffrat oder Tag | `authFailed` |
    | Manifest mit zwei vollen Blöcken, Blöcke vertauscht; letzter Block entfernt und Längenfeld angepasst | `authFailed` |
    | richtige Datei, aber andere Familie oder andere Person im Kontext; anderer Bereichsschlüssel für Epoche 3 | `authFailed` |

    - Die Werte der ersten drei Zeilen folgen 4.4 („Schritte 1 bis 3 wie oben“) und der Fall-Tabelle von 4.4 („nur Magic (4 Byte); Magic + Version mit 5 bis 27 Byte → `damaged`“). Sie sind dieselben wie bei `openContent` in AC-009.
    - Dazu: Ein Manifest, als Inhalt mit `openContent` geöffnet, ergibt `wrongKind`.
  - **Nachweis:** `storage_crypto_tamper_test.dart`.

- **AC-013** – Größengrenzen vor jeder Entschlüsselung (STD-SEC-06)
  - **Gegeben:** ein gültiger Kopf ohne passende Nutzdaten.
  - **Wenn:** Das Längenfeld steht auf einem Grenzwert.
  - **Dann:**
    - Inhalt:
      - Längenfeld 2^40 (1 099 511 627 776) mit einer 28-Byte-Datei ergibt `damaged`. Die Grenzprüfung ist bestanden, die Gesamtlänge stimmt nicht.
      - 2^40 + 1 ergibt `tooLarge`.
    - Manifest:
      - Längenfeld 16 777 216 mit einer 88-Byte-Datei ergibt `damaged`.
      - 16 777 217 ergibt `tooLarge`.
    - In keinem Fall reserviert der Code Speicher in Höhe der behaupteten Länge.
    - Jeder Fall endet ohne Aufruf von SHA-256 über Nutzdaten und ohne Entschlüsselung. Belege:
      - Der Fall endet auch mit einem DEK, der beim Entschlüsseln scheitern würde, mit `damaged` bzw. `tooLarge`.
      - Die beiden Inhaltsfälle enden auch mit einem wohlgeformten, aber nicht passenden `expectedSha256` (SHA-256 über einen anderen Inhalt) mit `damaged` bzw. `tooLarge`, nicht mit `hashMismatch`. Das belegt, dass der Hash erst nach der Längenprüfung kommt.
  - **Nachweis:** `storage_crypto_tamper_test.dart`. Der Inhaltsfall 2^40 bzw. 2^40 + 1 läuft zusätzlich browserfähig in AC-005.

- **AC-014** – Fehlerabbildung fail-closed (Festlegung 2), kein Klartext, keine Interna
  - **Gegeben:** alle Fehlerfälle aus AC-009 bis AC-013.
  - **Wenn:** `openContent` bzw. `openManifest` fehlschlägt.
  - **Dann:**
    - Es kommt eine Ausnahme mit genau einer Fehlerart aus der Liste oben, kein Rückgabewert und kein Teil-Klartext.
    - `OperationError` aus `webcrypto` wird `authFailed`. `FormatException` aus `webcrypto` wird `damaged`.
    - Umgebungsfehler werden **nicht** zu einer Fehlerart der Datei, sondern gehen unverändert nach oben: `UnsupportedError`, `ArgumentError`, `StateError`, Ladefehler des Native Assets.
    - Ausnahmen beim Versiegeln gehen nach oben, ohne Teil-Ergebnis.
    - Programmierfehler werden nicht pauschal gefangen (kein `catch` ohne Typ, STD-CODE-06).
    - Die Textdarstellung jeder Ausnahme (`toString()`) enthält weder die Hex-Darstellung noch die Dezimalliste (`List<int>.toString()`, z. B. `[0, 1, 2, …]`) des DEK, des Bereichsschlüssels oder des Klartexts, noch Dateibytes in einer dieser beiden Darstellungen. Geprüft wird jeder nicht leere Wert. Dieselbe Prüfung gilt für jeden `ArgumentError` aus AC-015 (a) und AC-033.
  - **Nachweis:**
    - `storage_crypto_tamper_test.dart`: Fehlerart, kein Rückgabewert, Textdarstellung.
    - AC-015 und AC-033: `ArgumentError` geht nach oben; Textdarstellung bei AC-015 (a) und AC-033 wie oben.
    - Code-Review: `FormatException` und die Umgebungsfehler `UnsupportedError`/Ladefehler. Sie sind ohne zweite Testnaht nicht auslösbar (Fassung 4, Abschnitt 8: `StorageRandom` ist die einzige Testnaht) und gelten im Bericht als **nicht getestet**.

- **AC-015** – Nur 32-Byte-Schlüssel (Festlegung 5) und gültige IDs (Q-01)
  - **Gegeben:**
    - (a) DEK bzw. Bereichsschlüssel der Länge 0, 16, 31 oder 33 Byte, mit erkennbaren Bytes als Prüfwert: Byte i = i, also `00..0f`, `00..1e` bzw. `00..20` (DEK aus V gekürzt bzw. verlängert). Der Klartext ist nicht leer (`FamilyNexus` bzw. `{"v":1}` aus V).
    - (b) Ungültige IDs, sonst Eingaben aus V und gültige 32-Byte-Schlüssel: je eine ID mit 31 Zeichen, mit 33 Zeichen, mit einem Großbuchstaben und mit dem Zeichen `g` (Formen aus `StorageFormatV1`, AC-021).
  - **Wenn:**
    - (a) `sealContent`, `openContent` oder `sealManifest` aufgerufen wird, bzw. `openManifest` mit einem `keyFor`, das für die Epoche einen 16-Byte-Schlüssel liefert.
    - (b1) eine ungültige `personId` beim Anlegen eines Bereichs mit Person übergeben wird (privater Bereich, Anhangsbereich, privater `ManifestArea`);
    - (b2) eine ungültige `familyId` an `sealContent`, `openContent`, `sealManifest` oder `openManifest` übergeben wird;
    - (b3) eine ungültige `blobId` an `sealContent` oder `openContent` übergeben wird;
    - (b4) `openContent` den passenden gültigen Vektor aus AC-006 mit Schlüssel und IDs aus V erhält und dazu einen `expectedSha256`, der kein SHA-256-Wert in der vom Entwurf festgelegten Form ist: leer, um eine Einheit zu kurz und um eine Einheit zu lang. Eine Einheit ist ein Byte bzw. ein Hex-Zeichen, je nach dem Typ, den der Entwurf festlegt. Bei Hex-Text kommen dazu ein Wert mit einem Großbuchstaben und ein Wert mit einem Nicht-Hex-Zeichen, jeweils in der richtigen Länge.
    - Bei den Öffnungsfällen ist die Datei jeweils der passende gültige Vektor aus AC-006.
  - **Dann:**
    - Jeder Aufruf endet mit `ArgumentError`, nicht mit einer Fehlerart der Datei und nicht mit `unknownEpoch`.
    - Es entsteht keine Ausgabe. Insbesondere gibt es bei 16 Byte kein AES-128-Ergebnis, und bei (b1) entsteht kein Bereichsobjekt.
    - Bei (a) enthält die Textdarstellung jeder Ausnahme weder die Hex-Darstellung noch die Dezimalliste (`List<int>.toString()`) des übergebenen Schlüssels oder des Klartexts, noch Dateibytes (Prüfung wie AC-014). Bei der Schlüssellänge 0 entfällt die Prüfung für den Schlüssel.
    - (b1) prüft `storage_area.dart` beim Anlegen; (b2), (b3) und (b4) prüft `StorageCrypto` (Q-01, für (b4) A-05).
    - (b4) endet vor jedem Hash- und Kryptoaufruf (kein SHA-256 über die Datei, kein Schlüsselimport, keine Entschlüsselung) und liefert keinen Klartext.
  - **Nachweis:** `storage_crypto_tamper_test.dart` oder eine eigene Datei unter `test/data/storage/`; die Fälle (b1) ggf. in einer eigenen Datei unter `test/domain/storage/` (D-4, entscheidet der Entwurf).

- **AC-033** – Vorbedingungen beim Versiegeln, fail-closed (Wertebereiche aus 4.2, K-1)
  - **Gegeben:** gültige 32-Byte-Schlüssel und Kontexte aus V, ein eingeschleuster `StorageRandom`.
  - **Wenn:** `sealManifest` bzw. `sealContent` mit den Werten unten aufgerufen wird.
  - **Dann:**
    - `sealManifest` nimmt die Epochen 1 bis 2 147 483 647 an (Q-06, wie `StorageKeyRing` in 5.2).
    - `sealManifest` mit Epoche 2 147 483 648, 0, −1 oder 4 294 967 296 (2^32) endet mit `ArgumentError`. Begründung: 4.2 verlangt für Manifeste Epoche ≥ 1 als uint32, und der Writer versiegelt nur mit `ring.current` (4.6), dessen Epochen höchstens 2 147 483 647 sind. Ein Wert außerhalb würde sonst als anderer Wert in den Kopf geschrieben (z. B. 2^32 als 0, −1 als `ffffffff`), und der eigene Leser lehnte die Datei ab oder öffnete sie unter einer anderen Epoche.
    - `sealManifest` mit Epoche 1 ergibt eine Datei, die `openManifest` mit `keyFor(1)` öffnet; die gelieferte Kopf-Epoche ist 1.
    - `sealManifest` mit Epoche 2 147 483 647 ergibt eine Datei, die `openManifest` mit `keyFor(2147483647)` öffnet; die gelieferte Kopf-Epoche ist 2 147 483 647.
    - `openManifest` bleibt wie in 4.4: Jede Epoche ≥ 1 besteht die Kopfprüfung, eine unbekannte ergibt über `keyFor` `unknownEpoch`.
    - `sealManifest` mit 16 777 216 Byte Klartext (Byte i = `i mod 251`) ergibt eine Datei von 16 781 400 Byte (88 + 16 777 216 + 16 · 256), die `openManifest` byte-gleich öffnet.
    - `sealManifest` mit 16 777 217 Byte Klartext endet mit `ArgumentError`.
    - In jedem Fehlerfall gibt es keinen Rückgabewert und kein Teil-Ergebnis. Die Textdarstellung der Ausnahme enthält weder die Hex-Darstellung noch die Dezimalliste (`List<int>.toString()`) des Schlüssels oder des Klartexts (Prüfung wie AC-014).
    - `sealContent` hat keinen Parameter für die Epoche und schreibt immer 0 (4.2). Die Grenze 2^40 Byte für den Klartext ist im Dart-Doc von `sealContent` als Vorbedingung genannt. Eine Prüfung mit `ArgumentError` ist erlaubt, aber mangels Speicher nicht testbar und gilt im Bericht als **nicht getestet**.
  - **Nachweis:** `storage_crypto_tamper_test.dart` oder eine eigene Datei unter `test/data/storage/` (VM). Die 2^40-Vorbedingung im Code-Review.

- **AC-016** – Frische Zufallswerte je Versiegelung (4.3, keine Nonce-Wiederverwendung)
  - **Gegeben:** ein eingeschleuster `StorageRandom` mit fester, sich nicht wiederholender Folge. Gleicher Schlüssel, gleicher Kontext, gleicher Klartext.
  - **Wenn:** zweimal hintereinander versiegelt wird.
  - **Dann:**
    - Bei Inhalten unterscheiden sich die Präfixe (Bytes 12 bis 19) und die Dateien.
    - Bei Manifesten unterscheiden sich Präfix (12 bis 19), Umhüllungs-Nonce (28 bis 39) und umhüllter MDEK (40 bis 87).
    - `StorageCrypto` bezieht Zufall nur aus `StorageRandom`. Standard ist `Random.secure()`; `fillRandomBytes` von `webcrypto` wird nicht verwendet.
  - **Nachweis:**
    - `storage_crypto_tamper_test.dart` (zwei Versiegelungen verschieden).
    - AC-006: Die Vektoren entstehen allein aus der eingeschleusten Folge.
    - AC-022 (e): `fillRandomBytes` kommt unter `lib/data/storage` nicht vor (automatisch).
    - Code-Review: Standard `Random.secure()`.

- **AC-017** – Eingaben bleiben unverändert, gleichzeitige Aufrufe sind unabhängig
  - **Gegeben:** Puffer des Aufrufers (Klartext, DEK, Bereichsschlüssel, Datei).
  - **Wenn:**
    - versiegelt bzw. geöffnet wird;
    - bzw. die vier Vektoren aus AC-006 gleichzeitig versiegelt werden (`Future.wait`, je ein eigener `StorageRandom`).
  - **Dann:**
    - Alle Puffer des Aufrufers sind danach byte-gleich zu vorher.
    - Jedes gleichzeitige Ergebnis ist byte-gleich zu seinem Vektor.
  - **Nachweis:** `storage_crypto_vectors_test.dart` (VM und Chrome). Die Regeln „Puffer nicht wiederverwenden“ und „Schlüssel einmal je Datei importieren“ prüft das Code-Review (siehe NFR Sicherheit).

### Namen und Typen (S1-AC8, Teil Namen)

- **AC-018** – `StorageNames.normalizeV1`: Grenzfälle (Fassung 4, 5.6)
  - **Gegeben:** die Eingaben unten. Die Schreibweise `'a'*99` bedeutet 99-mal `a`.
  - **Wenn:** `normalizeV1` angewendet wird.
  - **Dann:** genau dieses Ergebnis. Jedes Ergebnis ist Fixpunkt (`normalizeV1(r) == r`) und übersteht `jsonEncode`/`jsonDecode` und `utf8.encode`/`utf8.decode` unverändert.

    | Eingabe | Ergebnis | UTF-16-Einheiten |
    |---|---|---|
    | `'a'*99 + ' b'` | `'a'*99` | 99 |
    | `'a'*99 + ' '` | `'a'*99` | 99 |
    | `'. .x'` | `'x'` | 1 |
    | `'..'` | `''` (leer) | 0 |
    | `'a'*98 + '😀b'` | `'a'*98 + '😀'` | 100 |
    | `'a'*99 + '😀'` | `'a'*99` (Paar nicht getrennt) | 99 |
    | `'\uD800'`; `'\uDC00'` | `'_'` | 1 |
    | `'x'*95 + ' '*10 + '.pdf'` | `'x'*95 + ' .pdf'` (Stamm auf 96 Einheiten gekürzt, Endung `.pdf` erhalten) | 100 |
    | `'dir/sub\\file.txt'` | `'file.txt'` | 8 |
    | `'a‮b.pdf'` | `'a_b.pdf'` | 7 |

  - **Nachweis:** `test/domain/storage/storage_names_test.dart`.

- **AC-019** – `normalizeV1`: Eigenschaften über 10 000 Zufallsfälle
  - **Gegeben:** 10 000 Eingaben aus einem `Random` mit fester Saat.
    - Länge 0 bis 130 UTF-16-Einheiten.
    - Alphabet mindestens: `a`–`z`, `ä`, `€`, Leerzeichen, `.`, `/`, `\`, jedes Zeichen aus `<>:"|?*`, `U+0000`, `U+001F`, `U+007F`, `U+009F`, `U+061C`, `U+200B`, `U+202E`, `U+2066`, `U+FEFF`, einzelne Surrogate, `😀`.
  - **Wenn:** `normalizeV1` angewendet wird.
  - **Dann gilt für jedes Ergebnis r:**
    - r ist Fixpunkt.
    - r hat höchstens 100 UTF-16-Einheiten.
    - r übersteht JSON und UTF-8 unverändert.
    - r enthält kein Zeichen der eingefrorenen Liste aus Schritt 2 und kein einzelnes Surrogat.
    - r beginnt weder mit `.` noch mit Leerraum und endet nicht mit Leerraum. „Leerraum“ sind genau die Zeichen, die Dart `String.trim` am Rand entfernt (Schritt 3 von 5.6 nutzt `trim`). Prüfung: `r.trim() == r` und `!r.startsWith('.')`.
    - Verstöße: 0.
  - **Nachweis:** `storage_names_test.dart`.

- **AC-020** – `StorageTypesV1` und `WriteRules`, eingefroren
  - **Gegeben:** `StorageTypesV1`.
  - **Wenn:** die Zuordnung gelesen wird.
  - **Dann:**
    - Sie enthält genau diese 15 Paare, als Literale, ohne Import von `attachment_policy.dart`:
      - `jpg`, `jpeg` → `image/jpeg`; `png` → `image/png`; `gif` → `image/gif`; `webp` → `image/webp`
      - `pdf` → `application/pdf`; `txt` → `text/plain`; `csv` → `text/csv`; `ics` → `text/calendar`
      - `doc` → `application/msword`; `docx` → `application/vnd.openxmlformats-officedocument.wordprocessingml.document`
      - `xls` → `application/vnd.ms-excel`; `xlsx` → `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet`
      - `ppt` → `application/vnd.ms-powerpoint`; `pptx` → `application/vnd.openxmlformats-officedocument.presentationml.presentation`
    - Die Nachschlagefunktion folgt Annahme A-04.
    - Die Standard-`WriteRules` verwenden `normalizeV1` und `StorageTypesV1`.
  - **Nachweis:** `storage_names_test.dart`.

- **AC-021** – `StorageFormatV1`: Konstanten, Zahlregel, Formen (Fassung 4, 4.1 und 4.5)
  - **Gegeben:** `StorageFormatV1`.
  - **Wenn:** Konstanten, `readInt` und Formprüfungen aufgerufen werden.
  - **Dann gilt für die Konstanten:** Alle haben genau diese Literalwerte:
    - Blockgröße 65 536; Tag 16; Kopf Inhalt 28, Manifest 88
    - Inhalt höchstens 1 099 511 627 776; Manifest höchstens 16 777 216
    - 10 000 Einträge; `rev` 1 bis 4 503 599 627 370 496; Eintrag `v` 1 bis 2 147 483 647
    - `ts`/`created` 946 684 800 000 bis 4 102 444 800 000
    - Name 1 bis 100; MIME 1 bis 127; Matrix-ID 3 bis 255; Tiefe 16
    - Kontextkennung `de.inneso.familynexus.storage.v1`
  - **Dann gilt für `readInt(x, 0, 4503599627370496)`** mit x aus `jsonDecode`:
    - `1` → 1, `1.0` → 1, `1e3` → 1000, `1.5` → `null`, `-0` → 0, `9007199254740993` → `null`, `4503599627370497` → `null`.
    - `"1"` (String), `null` und `true` → `null`.
    - Unter- und Obergrenze werden angenommen, Grenze ± 1 abgelehnt.
  - **Dann gilt für die Formen:**
    - ID: 32 Kleinbuchstaben-Hex ok. 31 und 33 Zeichen, ein Großbuchstabe und `g` werden abgelehnt.
    - Matrix-ID: `@a:` (3) ok, 255 Einheiten ok. 2 und 256 Einheiten, ohne führendes `@` und ohne `:` werden abgelehnt.
    - MIME: `application/pdf` ok, 127 Zeichen ok. Leer, 128 Zeichen, `Text/Plain` und `a b` werden abgelehnt.
  - **Dann gilt für die Plattformen:** Die Datei ist browserfähig wie in AC-005. Die Zahlregel ergibt auf der VM, in Chrome (DDC) und in Chrome (Wasm) dasselbe.
  - **Nachweis:** `test/domain/storage/storage_format_v1_test.dart` in allen drei Läufen.

### Architektur (S1-AC7 mit Festlegungen 3 und 6)

- **AC-022** – Ort der Bibliothek und Importregeln
  - **Gegeben:** alle `*.dart` unter `lib/`.
  - **Wenn:** `test/architecture_storage_test.dart` läuft.
  - **Dann:**
    - (a) `package:webcrypto` wird in `lib/` nur von der Datei `lib/data/storage/storage_crypto.dart` importiert. Positivprobe: Diese Datei importiert es tatsächlich.
    - (b) `package:boring` kommt unter `lib/` nirgends vor.
    - (c) `lib/features` und `lib/ui` importieren weder `package:webcrypto` noch `package:crypto/` noch `/data/storage/`.
    - (d) `lib/domain/storage` importiert nichts davon: `dart:io`, `package:http`, `package:webcrypto`, `package:cryptography`, `attachment_policy.dart`, `calendar_event.dart`, `server.dart`.
    - (e) `lib/data/storage` enthält weder einen Import von `package:flutter/` oder `package:cryptography` noch die Bezeichner `AesCbcSecretKey`, `AesCtrSecretKey` und `fillRandomBytes` (letzterer nach K-2).
    - (f) Nichts unter `lib/app`, `lib/features` oder `lib/ui` importiert `domain/storage` oder `data/storage`.
    - (g) Positivprobe gegen einen leeren Lauf: `lib/domain/storage` und `lib/data/storage` existieren und enthalten mindestens eine `*.dart`.
    - `test/architecture_test.dart` bleibt unverändert.
    - Die Prüfung `StorageFlags.enabled == false` aus der Liste von S1-AC7 (F5-6) gehört zu PR 2 (Q-03, entschieden).
  - **Nachweis:** `test/architecture_storage_test.dart` (VM).

- **AC-023** – Keine Verschiebungsoperatoren und kein Uint64 (Festlegung 3), mit Selbsttest
  - **Gegeben:** Quelltext unter `lib/domain/storage` und `lib/data/storage`.
  - **Wenn:** der Architekturtest läuft.
  - **Dann:**
    - Kein Vorkommen von `getUint64`, `setUint64` und keines der Operatoren `<<`, `>>`, `>>>`, `<<=`, `>>=`, `>>>=`.
    - Zerlegung nur mit `~/` und `%`.
    - Ein Selbsttest des Erkennungsmusters meldet diese Zeichenketten:
      - `a << 1`, `a<<32`, `x <<= 2`
      - `len >> 32`, `len>>8`, `x >>> 1`, `x >>= 8`, `x >>>= 1`
      - `getUint64(0)`, `setUint64(0, v)`
    - Er meldet diese nicht:
      - `List<List<int>>`, `List<List<List<int>>>`, `Map<String, List<int>>`
      - `<List<int>>[]`, `Future<List<Uint8List>> f()`
      - `a >= b`, `a > b`, `(x) => x`
    - Ob Kommentare geprüft werden, entscheidet der Entwurf. Erklärende Kommentare in diesen Ordnern dürfen den Test nicht fälschlich rot machen.
  - **Nachweis:** `test/architecture_storage_test.dart`.

- **AC-024** – Nichts sichtbar, Bestand unverändert
  - **Gegeben:** der Branch gegenüber `main` @ `acbf8d42`.
  - **Wenn:** `git diff --name-status main...HEAD` ausgewertet wird.
  - **Dann:**
    - Keine Änderung unter `lib/app/`, `lib/features/`, `lib/ui/`, `lib/l10n/`, `tool/`, `.github/`.
    - Keine Änderung an `lib/domain/attachment_policy.dart`, `lib/domain/permissions.dart`, `test/architecture_test.dart` und `docs/OFFEN.md`.
    - Unter `test/` und `integration_test/` gibt es nur neue Dateien (Status `A`), keine geänderte oder gelöschte.
    - Keine neue Datei unter `test/` enthält eine der Zeichenfolgen aus dem Wächter von #709 (`store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots`, `docs/export-compliance`). `test/tool/removed_paths_test.dart` ist grün.
  - **Nachweis:** Befehl mit vollständiger Ausgabe im Testbericht, als Ausnahme von STD-TEST-01 nach Q-05 (wie bei #744); dazu der Bestandstest von #709.

### Dokumentation

- **AC-025** – FS Abschnitt 5.6 „Format v1“ und §5.1 „Algorithmen“
  - **Gegeben:** `docs/NEXTCLOUD_FAMILIENSPEICHER.md`.
  - **Wenn:** Abschnitt 5.6 und in §5.1 der Punkt „Algorithmen“ gelesen werden.
  - **Dann gilt für 5.6:** Er steht als `### 5.6 Format v1` nach 5.5 und enthält:
    - Fassung 4, 4.1 bis 4.7, mit diesen Ergänzungen:
      - die Fehlerabbildung nach Festlegung 2 statt „jede andere Ausnahme wird `damaged`“;
      - die Prüfer-Festlegungen der Iteration 4 Nr. 1 bis 3 in 4.6 (Nutzbarkeitsprüfung nur für die Felder der Operation; Blob nur bei ausdrücklichem `conflict` löschen; neue Blob-ID nach 412 mit frischem DEK und Präfix);
      - den Hinweis, dass 4.7 Punkt 9 nur für Verschärfungen gilt.
    - die dart2js-Regeln nach Festlegung 3 (Längenfeld als zwei uint32, keine Verschiebungsoperatoren, Konstanten nur als Literale, Zahlregel);
    - „nur 32-Byte-Schlüssel“ (Festlegung 5);
    - die Vorbedingungen beim Versiegeln nach AC-033 (Manifest-Epoche 1 bis 2 147 483 647 nach Q-06, Manifest ≤ 16 777 216 Byte, Inhalt ≤ 2^40 Byte);
    - die Bibliothek `webcrypto` 0.6.4 (BoringSSL nativ, WebCrypto im Browser);
    - die Tabelle der Vektoreingaben V und alle Erwartungswerte aus AC-006, zeichengleich mit dem Vektortest, mit vollständigen SHA-256-Werten.
  - **Dann gilt für §5.1 „Algorithmen“ (Q-02):**
    - Der Punkt nennt die Bibliothek `webcrypto` mit BoringSSL nativ und WebCrypto im Browser.
    - Der Satz „Die Bibliothek wird in `ABHAENGIGKEITEN.md` geprüft …“ (FS:113-114) steht dort nicht mehr.
    - Die übrigen Aussagen von §5.1 bleiben unverändert (übrige FS-Abschnitte in PR 2).
  - **Nachweis:**
    - `test/docs/storage_format_docs_test.dart`: Überschrift, jede Eingabe aus V und jeder Erwartungswert aus AC-006 wörtlich, dazu die neun Fehlerarten und `OperationError`. Dazu im Punkt „Algorithmen“ von §5.1: `webcrypto`, `BoringSSL` und `WebCrypto` kommen vor, „wird in `ABHAENGIGKEITEN.md` geprüft“ kommt nicht vor.
    - Durchsicht auf Vollständigkeit von 4.1 bis 4.7.

- **AC-026** – E-74-Nachtrag (S1, PR 1) und PR-Text
  - **Gegeben:** `docs/ENTSCHEIDUNGEN.md`.
  - **Wenn:** Der Abschnitt `## E-74 …` bis vor `## E-75` gelesen wird.
  - **Dann:** Er enthält einen Nachtrag vom 13.12.2026 (#715). Sein erster Satz sagt, dass mit PR 1 nur das Format v1 und `StorageCrypto` im Code sind, nichts verdrahtet und nichts sichtbar (Q-07). Der Nachtrag enthält:
    1. Bibliothek `webcrypto` 0.6.4 mit dem STD-SEC-09-Nachweis aus F5-2: Begründung, Pflege, Lizenz, GHSA, Lieferkette mit fixiertem Hash, vorgebaute Ziele, Dart-Version. Pub-Punkte sind als „nicht geprüft“ vermerkt.
    2. Die Tabelle der transitiven Pakete aus Festlegung 1 (`boring`, `native_toolchain_cmake`, `change_case`). Dazu F17 mit Begründung: im Modus `fetch` nicht ausgeführt, über den Hash im Lock fixiert, Upstream will die Abhängigkeit entfernen (dart-lang/tools#2980, #2981).
    3. F16: `fetch` statt `checkout`, mit dem Unterschied zu E-50, E-52 und E-54 (SQLCipher ohne heruntergeladenes Binary). Grund für 0.6.4 sind die Fehlerbehebungen aus CHANGELOG 0.6.3 und 0.6.4, nicht der fehlende CMake (Festlegung 4).
    4. Format v1 mit Verweis auf FS 5.6, die Abweichungen 4.7 und die Leitregeln L1 und L2.
    5. Grenzen mit Messung, Operationen und `expectedBlob`, `ManifestGuard` (`rev`, Epoche, Hash), Hashprüfung der Inhalte.
    6. Die dart2js-Fallen nach Festlegung 3. Konstante Laufzeit nach F5-4: nativ BoringSSL, Software-AES konstantzeitig laut Quelltext, im Browser WebCrypto.
    7. Build-Folgen aus F5-5:
       - Hook in jedem Build, auch in `flutter test`;
       - Download von den GitHub-Releases von dart-lang/tools mit fixierter Prüfsumme;
       - glibc ≥ 2.34; Windows nur x64; Flatpak erst nach #664;
       - Link-Hook-Befund macOS: kein `bssl_dart` im Release-Paket.
    8. Der Plattform-Pflichtschritt (F5-5 Punkt 7) und der Exportvermerk für #684 nach F5-5 Punkt 8 mit Festlegung 7: Liegt `bssl_dart` im Paket, gehört BoringSSL schon für 1.3.0 in die Unterlagen.
    9. Der geplante Schalter `StorageFlags.enabled = false`, ausdrücklich als „kommt mit PR 2“ bezeichnet (Q-03, entschieden). Dazu die Freigabe-Bedingung nach 5.7 in der Fassung der Ersetzungstabelle:
       - S2 bis S5 erledigt, Aufräumen der Löschmarken (S4);
       - Chrome mit Release-Build (dart2js `-O4`), Firefox, Safari, Geräte.
    10. **Verworfen:**
        - aus Fassung 4: `pointycastle`; zufällige Nonce je Block; Manifest ohne Umhüllung; tolerantes Einlesen unbekannter Felder; ganze Fassungen mit Totalordnung; stilles Neuanlegen bei 404; `AttachmentPolicy` direkt im Leser; Kontingent auf Manifest-PUTs; „letzter gewinnt“ bei `replace`;
        - zusätzlich: `cryptography` 2.9.0 (Pflege, unbehobene Meldungen), `cryptography_plus`, `pointycastle` (F5-1), `webcrypto` ≤ 0.6.2 (Bau aus Quellen mit CMake).
    11. Die Bestätigung von F13 bis F17 durch den Herausgeber am 13.12.2026 (A-F13 bis A-F17), je mit diesem Inhalt:
        - F13: `webcrypto: 0.6.4` exakt gepinnt;
        - F14: Build-Hook von `boring` schon in 1.3.0, mit dem Plattform-Pflichtschritt „`bssl_dart` im Paket?“; gemessen ist, dass im macOS-Release-Paket kein BoringSSL steckt;
        - F15: Flatpak (#664) und Windows ARM nur vorgemerkt;
        - F16: `fetch` statt `checkout`, ohne Änderung an den Workflows;
        - F17: `change_case` 2.2.0 angenommen, mit Vermerk in E-74 (Punkt 2).
        - Der Vermerk „Bestätigung durch den Herausgeber bei der Freigabe offen“ steht nicht im Nachtrag.
  - **Dann gilt für die Überschrift (Q-07):** Die Überschrift von E-74 bleibt in PR 1 unverändert, also zeichengleich zu `main` @ `acbf8d42` (`docs/ENTSCHEIDUNGEN.md:472`, Status „2026-10-28, geplant, nicht umgesetzt“). PR 2 zieht sie zusammen mit der FS-Statuszeile nach.
  - **Dann gilt für den PR-Text:** Er enthält `Refs #715` und `Refs #120`, den STD-SEC-09-Nachweis (Festlegung 1) und die Bestätigung F13 bis F17 mit denselben Inhalten wie Punkt 11.
  - **Nachweis:**
    - `test/docs/storage_format_docs_test.dart`: Der E-74-Abschnitt enthält `webcrypto`, `0.6.4`, `boring`, `native_toolchain_cmake`, `change_case`, `fetch`, `checkout`, `STD-SEC-09`, `BoringSSL`, `#684`, `F13`, `F14`, `F15`, `F16` und `F17`. Die Überschriftszeile von E-74 ist gleich der Zeile auf `main` @ `acbf8d42` (als Literal im Test).
    - Durchsicht der Punkte 1 bis 11, des ersten Satzes und der Überschrift.
    - Durchsicht des PR-Texts durch den Orchestrator.

- **AC-027** – `docs/ARCHITEKTUR.md`
  - **Gegeben:** `docs/ARCHITEKTUR.md`.
  - **Wenn:** der Baum und „Schichten“ bzw. „Sicherheitsgrundlagen“ gelesen werden.
  - **Dann:**
    - Der Baum nennt `domain/storage/` (Format v1: `FnxFormat`, `StorageFormatV1`, `StorageNames`) und `data/storage/` (`StorageCrypto`, AES-256-GCM).
    - Ein Satz hält fest: `package:webcrypto` nur in `lib/data/storage/storage_crypto.dart`, geprüft von `test/architecture_storage_test.dart`.
    - Der Bestandstest „ARCHITEKTUR.md folgt dem Code (#657)“ bleibt grün.
  - **Nachweis:** `test/docs/storage_format_docs_test.dart` (die drei Bezeichner und der Dateipfad) und der Bestandstest.

- **AC-028** – `README.md`, Abschnitt „Requirements“
  - **Gegeben:** die Tabelle unter `## Requirements` (README:81-92).
  - **Wenn:** sie gelesen wird.
  - **Dann:** Sie nennt auf Englisch:
    - Netzzugriff auf die GitHub-Releases von dart-lang/tools beim ersten Build, für die vorgebaute, per Prüfsumme geprüfte BoringSSL von `webcrypto`, auch für `flutter test`;
    - glibc ≥ 2.34 auf Linux-Hosts, auch für `flutter test`;
    - optional eine C-Toolchain für das Tree-Shaking in Release-Builds;
    - keine vorgebaute Bibliothek für Windows ARM64.
    - Die Bestandstests zur README in `docs_consistency_test.dart` bleiben grün.
  - **Nachweis:** `test/docs/storage_format_docs_test.dart` (Begriffe `webcrypto`, `glibc 2.34` bzw. `2.34`, `ARM64` im Abschnitt „Requirements“).

- **AC-029** – Codetestplan, Zeile #715
  - **Gegeben:** `User E2E Test/Codetestplan_Offene_Issues.md`.
  - **Wenn:** die Zeile #715 gelesen wird.
  - **Dann:**
    - Es gibt genau eine Zeile zu #715 (PR 1 von 2) mit:
      - den Testdateien dieses PRs;
      - den Chrome-Läufen (DDC und Wasm) mit den browserfähigen Dateien;
      - der Lücke (Teile von PR 2);
      - dem Plattform-Pflichtschritt (AC-030).
    - Als nicht ausführbar vermerkt: Firefox, Safari, Release-Build im Browser, Geräte.
    - Die Stand-Zeile nennt den Eintrag #715 mit Datum 2026-12-13.
  - **Nachweis:** `test/docs/storage_format_docs_test.dart` (genau eine Zeile, die mit `| #715` beginnt, nennt `--platform chrome` und `--wasm`).

- **AC-030** – Plattform-Pflichtschritt in der Checkliste (F5-5 Punkt 7, Festlegung 7)
  - **Gegeben:** `User E2E Test/Checkliste_Geraetenachtests.md`.
  - **Wenn:** Der neue Punkt zu #715 wird gelesen.
  - **Dann:** Er nennt:
    - **Fälligkeit:** mit dem ersten Release-Build nach PR 1, also schon für 1.3.0.
    - **Je Plattform:** Release-Build und Start der App (Android, iOS, macOS, Linux, Windows; Web ohne Native Asset, `flutter build web --release` mit den Hooks).
    - **Prüfpunkt:** Liegt `bssl_dart` im Paket? Orte: `lib/<abi>/libbssl_dart.so` in APK und AAB, `Frameworks/` bei iOS und macOS, die DLL unter Windows, das Bundle unter Linux. Erwartet: kein `bssl_dart`.
    - **Folge:** Der Befund steuert den Exportvermerk für #684.
    - **Grenze:** Der Schritt belegt nur Build, Paketierung und Signatur, nicht das Laden. Geladen wird erst beim ersten FFI-Aufruf nach der Freigabe des Schalters.
    - **Vormerkung für die Freigabe des Schalters:** Vektoren im Chrome-Release-Build (dart2js `-O4`), in Firefox, in Safari und auf Geräten.
  - **Nachweis:** `test/docs/storage_format_docs_test.dart` (Punkt mit `#715`, `bssl_dart`, `#684`) und Durchsicht.

### Generator und Laufzeit

- **AC-031** – Generator der Vektoren
  - **Gegeben:** `test/fixtures/storage/gen_vectors.mjs`. Nur `node:crypto`, ohne die Suchschleife des Prototyps, mit genau den Eingaben V.
  - **Wenn:** `node test/fixtures/storage/gen_vectors.mjs` läuft (nicht in der CI).
  - **Dann:** Die Ausgabe enthält die Werte aus AC-006 zeichengleich.
  - **Nachweis:** Befehl mit vollständiger Ausgabe im Testbericht, als Ausnahme von STD-TEST-01 nach Q-05 (wie bei #744), falls Node verfügbar ist; sonst als **nicht getestet** vermerkt.

- **AC-032** – Laufzeitmessung 8 MiB (Budget, STD-PERF-01, STD-TEST-07)
  - **Gegeben:** 8 388 608 Byte Klartext (Byte i = `i mod 251`), Eingaben V.
  - **Wenn:** Ein VM-Test (`@TestOn('vm')`) versiegelt und mit Hashprüfung öffnet.
  - **Dann:**
    - Der Rundlauf ist byte-gleich.
    - Die gemessenen Zeiten für Versiegeln und Öffnen stehen in der Testausgabe bzw. im Testbericht.
    - Bewertet wird gegen das Budget unter „Performance“. Der Test selbst hat keine harte Zeitschranke (Determinismus, STD-TEST-04).
  - **Nachweis:** `test/data/storage/storage_crypto_benchmark_test.dart` und die Werte im Bericht.

- **AC-034** – `StorageCrypto` in `Isolate.run` liefert dieselben Bytes wie im Haupt-Isolat (F5-4, Q-04)
  - **Gegeben:** 1 048 576 Byte (1 MiB) Klartext (Byte i = `i mod 251`), DEK, Familie und Blob-ID aus V, Bereich shared. Im Haupt-Isolat und im Hintergrund-Isolat je ein eigener eingeschleuster `StorageRandom` mit derselben festen Folge.
  - **Wenn:** Ein VM-Test (`@TestOn('vm')`) den Inhalt einmal im Haupt-Isolat und einmal in `Isolate.run` mit `sealContent` versiegelt.
  - **Dann:**
    - Beide Ergebnisse sind byte-gleich und je 1 048 860 Byte lang (`sealedLength` Inhalt für 16 Blöcke: 28 + 1 048 576 + 16 · 16).
    - Keine harte Zeitschranke (STD-TEST-04).
  - **Nachweis:** zusätzlicher Fall in `test/data/storage/storage_crypto_benchmark_test.dart` (`@TestOn('vm')`), mit AC-034 im Testnamen.

## Nicht-funktionale Anforderungen

- **Performance:**
  - **Datenmengen:**
    - Format: Inhalt bis 2^40 Byte, Manifest bis 16 MiB.
    - Die S1-API arbeitet vollständig im Speicher (`Uint8List`); Streaming kommt erst mit S5.
    - Übliche Größen: Dokumente und Fotos von 10 KB bis 25 MB; das Manifest bis 13,57 MB bei 10 000 Einträgen.
  - **Budget** (macOS arm64, VM/JIT, Entwicklungsrechner; Messwerte F5-8: 11 ms und 63 ms):
    - 8 MiB versiegeln ≤ 500 ms.
    - 8 MiB öffnen einschließlich SHA-256 ≤ 1 000 ms.
    - Gemessen nach AC-032, nicht als harte Schranke im Test.
  - **Laufzeitverhalten:**
    - Linear in der Zahl der Blöcke (STD-PERF-02).
    - Blöcke als Sicht (`sublistView`) statt Kopie.
    - Je Datei ein Schlüsselimport, kein Import je Block. Im Browser ist jeder Import ein eigener SubtleCrypto-Aufruf.
    - Die Vorbedingungen aus AC-033 sind reine Zahlvergleiche vor jedem Kryptoaufruf.
  - **Speicher:**
    - Öffnen: höchstens Datei plus Klartext plus Puffer eines Blocks je laufendem Aufruf.
    - Keine Reservierung nach der behaupteten Länge (AC-013).
    - Der 16-MiB-Fall aus AC-033 braucht im Test rund 3 × 16 MiB (Klartext, Datei, geöffneter Klartext).
  - **Event-Loop (STD-PERF-05):** Die native Umsetzung rechnet synchron auf dem aufrufenden Isolat. Ab S2 laufen große Inhalte über `Isolate.run`/`compute` (Out of Scope, F5-4). AC-034 belegt schon in PR 1, dass `StorageCrypto` in `Isolate.run` dieselben Bytes liefert (Q-04).

- **Sicherheit:**
  - **Datenklassen:**
    - Geheimnisse: DEK, MDEK, Bereichsschlüssel FSK/PSK.
    - Personenbezogene Inhalte: Dateien und Manifest-Klartext mit Namen und Matrix-IDs, auch von Kindern.
    - Die Testvektoren sind öffentliche Konstanten (`00..1f` usw.), keine Geheimnisse (STD-SEC-04).
  - **Regeln:**
    - AES-256-GCM nur über `AesGcmSecretKey.importRawKey` (genau 32 Byte, eigene Längenprüfung) und `encryptBytes`/`decryptBytes` mit Tag 128 Bit (STD-SEC-05).
    - Nonces immer 12 Byte nach Format.
    - SHA-256 aus `package:crypto`.
    - Zufall nur aus `StorageRandom` (Standard `Random.secure()`).
    - Kein `fillRandomBytes`, kein AES-CBC/-CTR, kein direkter Import von `package:boring`.
    - Kontext C bildet immer der Leser aus seiner Erwartung, nie aus der Datei.
    - Kein Klartext vor vollständiger Prüfung aller Blöcke.
    - Der Schreiber erzeugt nur Köpfe in den Wertebereichen von 4.2 (AC-033); keine still abgeschnittenen Epochen.
    - Keine Protokollierung in `StorageCrypto`. Ausnahmen tragen nur die Fehlerart.
    - Eingabepuffer werden nicht verändert und nicht wiederverwendet, solange ein Future läuft (`webcrypto.dart:17-28`). Prüfung im Code-Review.
  - **Lieferkette (STD-SEC-09):**
    - Nachweis für `webcrypto` 0.6.4 (F5-2) und die drei neuen transitiven Pakete (Festlegung 1) in E-74 und im PR-Text, dort jeweils mit der Bestätigung F13 bis F17 (AC-026).
    - Exakter Pin; Inhalt über die Hashes in `pubspec.lock` fixiert.
    - BoringSSL-Binary über die im Paket fest eingetragene SHA-256 geprüft. Bei Abweichung bricht der Build ab.
  - **Bedrohungsmodell (STRIDE je Vertrauensgrenze):**

    | Vertrauensgrenze | S | T | R | I | D | E |
    |---|---|---|---|---|---|---|
    | **TB1** Nextcloud bzw. Dateibytes → `openContent`/`openManifest` (untrusted) | Datei aus anderer Familie, anderem Bereich oder unter anderer Blob-ID untergeschoben → Kontext C in der AAD, Bereichsart im Kopf (`authFailed`/`wrongArea`, AC-010, AC-012) | Bitfehler, Tausch, Abschneiden, Anhängen → Hash und AES-GCM, Längen- und Letzter-Block-Kennzeichen (AC-009 bis AC-012) | entfällt in S1 (Beleg über `storage_item` ab S2) | Kein Klartext vor vollständiger Prüfung, keine Schlüssel oder Bytes in Ausnahmen (AC-014) | Riesige Längenangabe → Grenzprüfung vor Hash und Entschlüsselung, keine Reservierung nach Angabe (AC-013) | entfällt (keine Rechte in S1) |
    | **TB2** Manifest-Eintrag (DEK, `sha256`, Blob-ID; im gemeinsamen Bereich von jedem Mitglied schreibbar) → `openContent` | entfällt | Neuversiegelung mit bekanntem DEK → `hashMismatch` (AC-011). Rest-Risiko 8 aus Fassung 4 (Manifest selbst änderbar) bleibt bis `storage_item` (S2) | entfällt in S1 | entfällt | entfällt | entfällt |
    | **TB3** Build-Lieferkette (pub.dev, GitHub-Releases von dart-lang/tools) → Binary | gefälschtes Binary → fixierte SHA-256 im Paket, Abbruch | Paketinhalt → Hash im Lock | entfällt | entfällt | Ausfall der Download-Quelle → Build bricht ab (Risiko 20, Ausweg `checkout`) | `change_case` im Build-Hook → im Modus `fetch` nicht ausgeführt (F17) |
    | **TB4** Laufzeitumgebung (WebCrypto ohne sicheren Kontext, fehlendes Native Asset) | entfällt | entfällt | entfällt | entfällt | `UnsupportedError`/Ladefehler → nach oben, fail-closed, kein Klartext, keine falsche Meldung „Datei beschädigt“ (AC-014) | entfällt |

- **Dokumentation:**
  - Dart-Doc-Kommentare (`///`) für alle öffentlichen Symbole in den neuen Dateien (STD-DOC-01): Zweck, Parameter, Rückgabe, ausgelöste Fehler. Bei `sealContent` und `sealManifest` gehören die Vorbedingungen aus AC-033 dazu (Schlüssellänge, Epochenbereich 1 bis 2 147 483 647, Manifest ≤ 16 777 216 Byte, Inhalt ≤ 2^40 Byte).
  - Kommentare erklären das Warum (z. B. dart2js-Fallen), ohne die Muster aus AC-023 fälschlich auszulösen.
  - FS 5.6 und §5.1 „Algorithmen“, E-74-Nachtrag, `ABHAENGIGKEITEN.md`, `ARCHITEKTUR.md`, README „Requirements“, Codetestplan und Checkliste nach AC-002 und AC-025 bis AC-030.
  - Kein CHANGELOG und kein `docs/adr/` im Repository: Die Entscheidung steht als E-74-Nachtrag (STD-DOC-04 sinngemäß).
  - Commit nach Conventional Commits (z. B. `feat(storage): …`).
  - PR mit `Refs #715` und `Refs #120`, dem STD-SEC-09-Nachweis (Festlegung 1) und der Bestätigung F13 bis F17 im PR-Text (AC-026).

## Teststrategie

**Test-first (STD-TEST-02):**
- Zuerst alle neuen Testdateien gegen leere Stubs bzw. fehlende Dateien schreiben und das Rot belegen (Kompilierfehler oder fehlschlagende Erwartungen).
- Voraussetzung: `pubspec.*` mit `webcrypto` hat der Orchestrator eingetragen.
- Alle Tests sind deterministisch: Zufall nur über `StorageRandom` bzw. `Random` mit Saat, kein Netz, keine echte Zeit außer der reinen Messung in AC-032 ohne Schranke, kein `.only`/`.skip` (STD-TEST-04).

| AC | Ebene | Datei | Browserfähig (Chrome-Pflichtläufe) |
|---|---|---|---|
| AC-001, AC-002 | Unit (Datei-Lesetest) + Befehl (Diff-Teil von AC-001 nach Q-05) | `test/docs/storage_format_docs_test.dart`, Bestand `docs_consistency_test.dart`, `git diff` | nein (VM, `dart:io`) |
| AC-003, AC-004, AC-005 | Unit | `test/domain/storage/fnx_format_test.dart` | **ja** |
| AC-006, AC-007, AC-008, AC-017 | Unit/Integration mit echter Bibliothek | `test/data/storage/storage_crypto_vectors_test.dart` (Eingaben und Erwartungswerte ggf. in einer gemeinsamen Datei ohne `dart:io` unter `test/fixtures/storage/`) | **ja** |
| AC-009 bis AC-016, AC-033 | Unit/Integration, Negativ- und Grenzfälle | `test/data/storage/storage_crypto_tamper_test.dart` (ggf. aufgeteilt; Fälle (b1) von AC-015 ggf. unter `test/domain/storage/`) | empfohlen, nicht Pflicht |
| AC-018 bis AC-020 | Unit, Grenzfälle, Eigenschaftstest | `test/domain/storage/storage_names_test.dart` | empfohlen |
| AC-021 | Unit, Grenzfälle | `test/domain/storage/storage_format_v1_test.dart` | **ja** |
| AC-022, AC-023 | Architektur, mit Selbsttest und Positivproben | `test/architecture_storage_test.dart` | nein |
| AC-024 | Befehl (Q-05) + Bestandstest | `git diff --name-status main...HEAD`, `test/tool/removed_paths_test.dart` | nein |
| AC-025 bis AC-030 | Datei-Lesetest + Durchsicht | `test/docs/storage_format_docs_test.dart` | nein |
| AC-031 | Befehl (Q-05) | `node test/fixtures/storage/gen_vectors.mjs` | – |
| AC-032 | Messung | `test/data/storage/storage_crypto_benchmark_test.dart` (`@TestOn('vm')`) | nein |
| AC-034 | Integration, Isolat-Vergleich | `test/data/storage/storage_crypto_benchmark_test.dart` (`@TestOn('vm')`) | nein |

**Pflicht-Nachweise (Befehl und Ausgabe im Testbericht):**
1. `flutter analyze`: keine Befunde.
2. `flutter test` (ganze Suite): 0 fehlgeschlagen.
   - Zahlen „bestanden/übersprungen“ vorher (`main` @ `acbf8d42`, mit dem Lock vor PR 1) und nachher.
   - Die Differenz entspricht den neuen Tests.
   - Kein bestehender Test geändert oder abgeschwächt.
3. `dart tool/check_lib_size.dart`: grün (Grenze 1 000 Zeilen je Datei).
4. Chrome-Läufe mit den browserfähigen Dateien, beide grün:
   - `flutter test --platform chrome test/data/storage/storage_crypto_vectors_test.dart test/domain/storage/fnx_format_test.dart test/domain/storage/storage_format_v1_test.dart`
   - derselbe Lauf mit `--wasm`
   - Der Wasm-Lauf rechnet mit 64 Bit und deckt die dart2js-Falle der Verschiebungen nicht ab; dafür zählt der DDC-Lauf (Festlegung 3).
5. Rot-Gegenprobe nach STD-TEST-02 (siehe oben).
6. Nach Q-05: `git diff main -- pubspec.lock` (AC-001), `git diff --name-status main...HEAD` (AC-024) und `node test/fixtures/storage/gen_vectors.mjs` (AC-031), je mit vollständiger Ausgabe.

**Empfohlen, nicht Pflicht:**
- dart2js-Lauf mit der echten `StorageCrypto` und den Vektoren: `dart compile js -O4`, headless Chrome, außerhalb des Repositorys (F5-6, Hinweis der Prüfer).
- Chrome-Läufe auch für Tamper- und Namenstests.

**Kein** `tool/e2e.sh` (keine Matrix-Abläufe). Die CI (`dart.yml`) belegt den Build-Hook auf Android, Linux, Windows, macOS und iOS im Debug-Build.

**Nicht ausführbar hier (als „nicht getestet“ zu führen, nie als bestanden):**
- WebCrypto ohne sicheren Kontext (`UnsupportedError`);
- fehlendes Native Asset;
- `FormatException` aus `webcrypto` (nur Review);
- `sealContent` mit mehr als 2^40 Byte Klartext (Speicher; nur Review, AC-033);
- Firefox und Safari;
- Release-Builds und Start auf Android, iOS, Linux und Windows (Plattform-Pflichtschritt AC-030);
- Pub-Punkte.

## Erwartete Änderungsbereiche

**Neu:**
- `lib/domain/storage/fnx_format.dart` (ca. 50 bis 90 Zeilen)
- `lib/domain/storage/storage_format_v1.dart` (ca. 100)
- `lib/domain/storage/storage_names.dart` (ca. 110)
- `lib/domain/storage/storage_area.dart` (ca. 60 bis 80; schlanke Form nach Q-01, D-4)
- `lib/data/storage/storage_crypto.dart` (ca. 260)
- `test/domain/storage/fnx_format_test.dart`, `test/domain/storage/storage_names_test.dart`, `test/domain/storage/storage_format_v1_test.dart`
- ggf. eine Testdatei unter `test/domain/storage/` für die Fälle (b1) von AC-015 (entscheidet der Entwurf)
- `test/data/storage/storage_crypto_vectors_test.dart`, `test/data/storage/storage_crypto_tamper_test.dart`, `test/data/storage/storage_crypto_benchmark_test.dart` (mit AC-032 und AC-034)
- `test/architecture_storage_test.dart`
- `test/docs/storage_format_docs_test.dart`
- `test/fixtures/storage/gen_vectors.mjs`, ggf. eine gemeinsame Vektordatei unter `test/fixtures/storage/`

Nicht in PR 1: `lib/domain/storage/storage_flags.dart` (Q-03, PR 2).

**Geändert:**
- `pubspec.yaml`, `pubspec.lock` (Orchestrator)
- `docs/ABHAENGIGKEITEN.md`
- `docs/NEXTCLOUD_FAMILIENSPEICHER.md` (5.6 und §5.1 „Algorithmen“ nach Q-02)
- `docs/ENTSCHEIDUNGEN.md` (E-74-Nachtrag; Überschrift unverändert nach Q-07)
- `docs/ARCHITEKTUR.md`
- `README.md`
- `User E2E Test/Codetestplan_Offene_Issues.md`
- `User E2E Test/Checkliste_Geraetenachtests.md`

**Größe:** rund 20 Dateien, davon etwa 590 bis 710 Zeilen in `lib/` und etwa 1 250 bis 1 650 Zeilen Tests. Dazu kommt die Doku.

## Annahmen

- **A-01:** `pubspec.yaml` und `pubspec.lock` trägt der Orchestrator ein (`flutter pub get`), bevor die Tests kompilieren können. Der Implementierer ändert beide Dateien nicht.
- **A-02:** Der Build-Hook von `boring` kann die vorgebaute BoringSSL in dieser Umgebung und in der CI laden. Danach liegt sie im Build-Cache unter `.dart_tool/hooks_runner/shared/boring/`. Ohne Netz beim ersten Build scheitern `flutter test` und alle Builds (F5-5 Punkt 1).
- **A-03:** Chrome bzw. Chromium ist für `--platform chrome` installiert (F5-8, gemessen).
- **A-04:** Die Nachschlagefunktion von `StorageTypesV1` folgt `AttachmentPolicy.mimeForName` am 11.12.2026:
  - Endung nach dem letzten Punkt, ohne Unterscheidung von Groß- und Kleinschreibung.
  - Ohne Punkt oder mit Punkt am Ende ergibt sie `null`.
  - Wirkung nur auf die Anzeigeregel „nicht nutzbar“ (PR 2), nicht auf die Gültigkeit des Formats (L2).
- **A-05:** Ein falsch geformter `expectedSha256` ist ein Programmierfehler und ergibt `ArgumentError`. Der Codec garantiert die Form ab PR 2. Wie AC-015 ist das fail-closed, geprüft in AC-015 (b4).
- **A-06:** `docs/ABHAENGIGKEITEN.md`:
  - Pub-Punkte der neuen und der drei angehobenen Zeilen stehen als „—“ mit dem Hinweis „nicht geprüft“, weil pub.dev hier nicht erreichbar ist (F5-2). Nachgetragen wird mit `tool/sbom.py` bzw. vom Herausgeber.
  - Das Datum „Veröffentlicht“ kommt aus den Versionsdaten im Pub-Cache (`~/.pub-cache/hosted/pub.dev/.cache/*-versions.json`), sonst „—“. Für `webcrypto` ist es 2026-12-10 (F5-7).
  - Die Stand-Zeile nennt 2026-12-13 und dass die Zeilen zu #715 von Hand nach `pubspec.lock` nachgezogen sind. Die übrigen Zeilen behalten ihren Stand vom 2026-11-24 aus `tool/sbom.py`.
- **A-07:** Der Testfall 16 läuft über denselben Aufrufweg wie `StorageCrypto`: entweder über eine nur für Tests sichtbare Funktion in `storage_crypto.dart` oder über einen direkten Import von `package:webcrypto` im Test. Die Ortsregel AC-022 gilt nur für `lib/`. Das entscheidet der Entwurf.
- **A-08:** Grundlage der Vorher-Zahl der ganzen Suite ist `main` @ `acbf8d42`. Laut F5-8 dauert ein Lauf rund 13 min.
- **A-09:** `ByteData.setUint32` legt für Werte außerhalb 0 bis 2^32 − 1 kein Verhalten fest, das der Schreiber nutzen dürfte (auf der VM werden die unteren 32 Bit geschrieben). Deshalb prüft `sealManifest` die Epoche vor dem Schreiben (AC-033).

**Standardannahmen der Lösung, bestätigt durch den Herausgeber am 13.12.2026** (Inhalt der Bestätigung im E-74-Nachtrag und im PR-Text, AC-026 Punkt 11):
- **A-F13 (bestätigt):** `webcrypto: 0.6.4` wird exakt gepinnt, obwohl die Version erst seit dem 10.12.2026 auf pub.dev ist (F5-2, Abschnitt „Version“).
- **A-F14 (bestätigt):** Der Build-Hook von `boring` läuft mit Download beim Build schon in 1.3.0, auch hinter dem Schalter. Dazu kommt der Plattform-Pflichtschritt „Release-Build und Start je Plattform, `bssl_dart` im Paket?“. Gemessen ist, dass im macOS-Release-Paket kein BoringSSL steckt.
- **A-F15 (bestätigt):** Flatpak-Bau mit BoringSSL-Download (#664) und Windows ARM: nur Vormerkung in #664 bzw. `docs/OFFEN.md` (PR 2), nicht Teil von S1.
- **A-F16 (bestätigt):** `fetch` (Standard von `boring`) statt `checkout`. Kein CMake, Ninja oder NASM in den Workflows, keine Änderung an den Workflows, keine Governance-Änderung.
- **A-F17 (bestätigt):** Die transitive, nicht aktiv gepflegte Build-Abhängigkeit `change_case` 2.2.0 wird mit der Begründung aus Festlegung 1 angenommen, mit Vermerk in E-74. Ein späteres Update von `boring` ohne `native_toolchain_cmake` ist ein eigener PR.
- Bereits entschieden und nur zur Vollständigkeit genannt:
  - F1′ (`webcrypto` statt `cryptography`, 13.12.2026);
  - F10′ (Exportvermerk nach F5-5 Punkt 8 mit Festlegung 7);
  - F12;
  - F2 bis F11 als Standardannahmen aus Fassung 4.

## Offene Fragen

Keine offenen Fragen mehr. Alle Fragen sind durch den Herausgeber am 13.12.2026 entschieden (`build/qg-input/entscheidungen_herausgeber_20261213.md`), jeweils wie vorgeschlagen.

- **Q-01** Mit welchen Typen bekommt `StorageCrypto` in PR 1 Bereich und Kontext? — **beantwortet (Herausgeber, 13.12.2026):** `lib/domain/storage/storage_area.dart` kommt in schlanker Form (sealed `StorageArea` mit drei Unterarten, `ManifestArea`, Bereichsart-Byte, Bereichskennung für die AAD) schon in PR 1 als benannte Abweichung von Abschnitt 15, `personId` prüft der Bereich, `familyId` und `blobId` prüft `StorageCrypto` (je `ArgumentError`), `keyFor` ist eine Funktion Epoche → Schlüssel oder `null`. Eingearbeitet in: Kontext, In Scope, D-4, AC-012, AC-015, Teststrategie, Änderungsbereiche.
- **Q-02** Kommt die Änderung von FS §5.1 „Algorithmen“ in PR 1 oder in PR 2? — **beantwortet (Herausgeber, 13.12.2026):** in PR 1 (Bibliothek `webcrypto`, BoringSSL nativ, WebCrypto im Browser), AC-025 ist entsprechend erweitert. Eingearbeitet in: In Scope, Out of Scope, AC-025, NFR Dokumentation, Änderungsbereiche.
- **Q-03** Kommt `lib/domain/storage/storage_flags.dart` (`StorageFlags.enabled = false`) schon in PR 1? — **beantwortet (Herausgeber, 13.12.2026):** Nein, `StorageFlags` und die Prüfung `StorageFlags.enabled == false` kommen mit PR 2, AC-026 Punkt 9 behält „kommt mit PR 2“. Eingearbeitet in: Out of Scope, AC-022, AC-026, Änderungsbereiche.
- **Q-04** Kommt der VM-Test „`StorageCrypto` in `Isolate.run` liefert dieselben Bytes wie im Haupt-Isolat“ (1 MiB) schon in PR 1? — **beantwortet (Herausgeber, 13.12.2026):** Ja, als eigenes AC in PR 1 (AC-034, Fall in `storage_crypto_benchmark_test.dart`). Eingearbeitet in: In Scope, Out of Scope, AC-034, NFR Performance, Teststrategie.
- **Q-05** Dürfen AC-001 (Diff-Teil), AC-024 und AC-031 mit Befehlsausgabe statt mit einem Test mit AC-ID im Namen belegt werden? — **beantwortet (Herausgeber, 13.12.2026):** Ja, mit Befehl und vollständiger Ausgabe im Testbericht als Ausnahme von STD-TEST-01 wie bei #744; alle übrigen AC haben einen Test mit AC-ID im Namen. Eingearbeitet in: Einleitung der Abnahmekriterien, AC-001, AC-024, AC-031, Teststrategie.
- **Q-06** Welche Obergrenze gilt für die Epoche beim Versiegeln eines Manifests? — **beantwortet (Herausgeber, 13.12.2026):** `sealManifest` nimmt die Epochen 1 bis 2 147 483 647 an, AC-033 prüft 2 147 483 647 (gültig) sowie 2 147 483 648, 0, −1 und 2^32 (je `ArgumentError`). Eingearbeitet in: In Scope, K-1, AC-025, AC-033, NFR Dokumentation.
- **Q-07** Ändert PR 1 den Status in der Überschrift von E-74? — **beantwortet (Herausgeber, 13.12.2026):** Nein, die Überschrift bleibt in PR 1 unverändert, PR 2 zieht sie zusammen mit der FS-Statuszeile nach. Eingearbeitet in: Out of Scope, AC-026, Änderungsbereiche.

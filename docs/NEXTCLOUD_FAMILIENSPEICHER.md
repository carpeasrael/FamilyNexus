# Familienspeicher auf Nextcloud (Feature-Beschreibung)

Stand: 2026-10-28 · Status: **abgestimmt, nicht umgesetzt** · Entscheidung: E-74 · Sicherheitsabweichung: SA-9

## 1. Ziel

FamilyNexus erhält einen **Familienspeicher** für Dateien (Dokumente, Fotos, Scans). Die Daten liegen auf einem
**Nextcloud-Server**, der frei wählbar ist – auch ein selbst betriebener. Es gibt zwei Bereiche:

| Bereich | Wer liest | Wer schreibt | Ort im Familienkonto |
|---|---|---|---|
| **Gemeinsamer Bereich** (Family Space) | alle beigetretenen Mitglieder und Moderatoren | alle beigetretenen Mitglieder und Moderatoren | `FamilyNexus/<familien-id>/shared` |
| **Privater Bereich** (je Person) | die Person selbst; bei Kindern **unter 14** zusätzlich die Moderatoren (Abschnitt 6) | nur die Person selbst | `FamilyNexus/<familien-id>/private/<personen-id>` |

Alle auf Nextcloud abgelegten Inhalte sind **Ende-zu-Ende-verschlüsselt**. Der Nextcloud-Server (und sein Betreiber)
sieht nur verschlüsselte Blöcke. Die Schlüssel des gemeinsamen Bereichs bekommen ausschließlich beigetretene
Familienmitglieder und Moderatoren – über die bestehende Matrix-E2EE der Familie.

Zusätzlich kann jede Person einstellen, ob ihre **Chat-Anhänge** auf dem Gerät oder im eigenen Bereich auf Nextcloud
liegen (Abschnitt 8).

## 2. Grundentscheidung: Nextcloud als „dummer“ verschlüsselter Speicher

- **Gewählt:** Verschlüsselung in FamilyNexus (clientseitig), Nextcloud dient nur als Ablage über **WebDAV**. Die
  Schlüssel werden über den Familienraum (Megolm) bzw. den privaten Raum (E-09) und den Matrix-Geheimspeicher (SSSS,
  Notfall-Schlüssel E-57) verteilt und gesichert.
- **Verworfen:** Nextclouds eigene Ende-zu-Ende-Verschlüsselung (App „end_to_end_encryption“): Schlüssel hängen an
  Nextcloud-Konten statt an Matrix-Identitäten, Rechte (E-10) müssten doppelt gepflegt werden, keine stabile
  Schnittstelle für Dritt-Apps, Vertrauen in die Server-PKI statt in die eigene Cross-Signing-Verifizierung.
- **Verworfen:** Nextcloud-Server-Side-Encryption – der Server hält die Schlüssel, keine E2EE.
- **Folge:** Nextcloud-Funktionen, die Klartext brauchen (Vorschaubilder, Volltextsuche, Online-Bearbeitung,
  Web-Oberfläche), funktionieren für diese Dateien **nicht**. Das ist gewollt.

## 3. Ein Nextcloud-Konto für die ganze Familie

### 3.1 Einrichtung
- Ein Moderator verbindet **ein** Nextcloud-Konto für die Familie („Familienkonto“) über **Login Flow v2** (Browser,
  wie OAuth in E-55). Die App erhält ein **App-Passwort**; das Kontopasswort berührt die App nie und bleibt beim
  Moderator bzw. Server-Betreiber.
- Die App legt `FamilyNexus/<familien-id>/` mit `shared/` und `private/` an.
- Zugangsdaten (`loginName`, App-Passwort, Generation) gehen als verschlüsseltes Raumereignis
  `de.inneso.familynexus.storage_credential` in den Familienraum – nur an cross-signierte Geräte
  (`ShareKeysWith.crossVerified`). Jedes Gerät legt sie im sicheren Schlüsselspeicher (`flutter_secure_storage`) ab,
  nie in Dateien oder Logs (`AppLog` redigiert sie).
- Mitglieder müssen nichts tun: Sobald Konfiguration, Zugangsdaten und Schlüssel angekommen sind, erscheint
  „Dateien“ in der App.
- Bevorzugt ein eigenes Konto nur für FamilyNexus (keine anderen Daten darin), ohne Administratorrechte.

### 3.2 Zuordnung von Dateien zu Personen
Auf Nextcloud lädt alles dasselbe Konto hoch – der Server weiß nicht, **wer** eine Datei abgelegt hat. Die Zuordnung
läuft deshalb über Matrix:
- Jede Änderung (hochladen, ersetzen, umbenennen, löschen) wird als verschlüsseltes Raumereignis
  `de.inneso.familynexus.storage_item` (`{ v: 1, area, fileId, version, hash, op }`) angekündigt.
  **Besitzer = Matrix-Absender**, wie bei Terminen (E-13/E-30).
- Ein Manifest-Eintrag gilt nur, wenn ein passendes `storage_item`-Ereignis eines berechtigten Absenders existiert
  (gleiche `fileId`, `version`, `hash`). Einträge ohne Beleg zeigt die App als „nicht bestätigt“ und nutzt sie nicht
  für Rechteprüfungen.
- Private Bereiche: Ereignisse über den privaten Raum der Person (E-09), nicht über den Familienraum.

### 3.3 Mitglied entfernen → Zugangsdaten erneuern
1. Moderator entfernt das Mitglied (bestehender Ablauf, E-10).
2. Die App des Moderators erneuert das App-Passwort (`POST /ocs/v2.php/core/apppassword/rotate`) und verteilt die
   neue Generation über `storage_credential` – die neue Megolm-Sitzung erreicht das entfernte Mitglied nicht mehr.
3. Bis die anderen Geräte die neue Generation empfangen haben, schlagen deren Zugriffe mit `401` fehl; die App wartet
   dann auf das nächste `storage_credential` und versucht es erneut (kein Fehlerdialog).
4. Danach Schlüsselwechsel (Abschnitt 5.4).

### 3.4 Grenzen des gemeinsamen Kontos (SA-9)
- Wer die Zugangsdaten hat, kann auf Nextcloud **jede** Datei löschen oder überschreiben, auch in fremden privaten
  Bereichen. **Lesen** kann er sie nicht (E2EE), **unbemerkt fälschen** auch nicht (AEAD + Hash im Manifest + Beleg
  per `storage_item`).
- Abhilfe: Papierkorb und Versionen von Nextcloud bleiben aktiv; die App erkennt fehlende oder veränderte Blobs und
  bietet „aus Version wiederherstellen“ an (`/remote.php/dav/versions/…`, `/remote.php/dav/trashbin/…`).
- Die Rechte aus Abschnitt 7 setzt nur die App durch, nicht der Nextcloud-Server.

## 4. Eigener Nextcloud-Server

- Eingabe der Server-URL beim Einrichten (Einstellungen → Familienspeicher). Vorbelegung ist **kein** Server –
  FamilyNexus empfiehlt keinen Anbieter.
- Prüfung (`NextcloudProbe`, analog `ServerProbe`):
  - nur `https://` (Network-Security-Config **und** `HttpsOnlyClient`, E-26); keine selbstsignierten Zertifikate,
  - `GET /status.php`: `installed`, `maintenance == false`, **Mindestversion 32.0.5**,
  - `GET /ocs/v2.php/cloud/capabilities`: WebDAV, Chunked Upload v2, Versionen, Papierkorb,
  - `PROPFIND` auf das Wurzelverzeichnis: `quota-available-bytes`, `quota-used-bytes` (Abschnitt 9).
- Server-URL, Pfad und Kontingent werden als verschlüsseltes Raumereignis `de.inneso.familynexus.storage_config`
  (`{ v: 1, url, root, quotaGb, minVersion: "32.0.5" }`) im Familienraum veröffentlicht. Nur Moderatoren dürfen es
  setzen (Prüfung in App **und** Power-Level 50 für den Ereignistyp).
- Ist der verbundene Server älter als 32.0.5 (z. B. nach einem Zurückspielen), sperrt die App Schreibzugriffe und
  zeigt einen Hinweis; Lesen bleibt möglich.
- Serverwechsel: neue Konfiguration + Umzug durch die App (herunterladen, unverändert verschlüsselt hochladen –
  Neuverschlüsselung nicht nötig). Späteres Ausbauziel.
- `docs/EIGENER_SERVER.md` erhält einen Abschnitt „Eigene Nextcloud“: TLS, eigenes Konto für FamilyNexus,
  Benutzerkontingent (bis 1024 GB), Upload-Grenzen des Reverse-Proxys, Papierkorb und Versionen aktiv lassen.

## 5. Verschlüsselung

### 5.1 Schlüsselhierarchie
```
Familienspeicher-Schlüssel FSK (256 Bit, je Epoche e)    Privater Speicher-Schlüssel PSK (256 Bit, je Person, je Epoche)
          │ verteilt über Familienraum (Megolm)                 │ verteilt über privaten Raum (E-09);
          │ gesichert im SSSS jedes Mitglieds                    │ unter 14 zusätzlich an Moderatoren (Abschnitt 6)
          ▼                                                      ▼
   Manifest des Bereichs, verschlüsselt mit einem MDEK, den FSK_e bzw. PSK_e umhüllt (5.6.7 Punkt 3)
          │ enthält je Datei: Name, Typ, Größe, Besitzer, Zeitstempel, Dateischlüssel DEK, Hash
          ▼
   Datei-Inhalt, verschlüsselt mit zufälligem DEK (je Datei, je Version neu)
```

- **Umschlagverschlüsselung:** Jede Datei hat einen eigenen zufälligen DEK, der nur im verschlüsselten Manifest
  steht. Bei einem Schlüsselwechsel muss nur das Manifest neu verschlüsselt werden, nicht jede Datei.
- **Algorithmen:** AES-256-GCM für Manifest und Inhalte; Inhalte in Blöcken zu 64 KiB mit Blockzähler und
  „letzter Block“-Kennzeichen in den Zusatzdaten (Schutz gegen Umsortieren/Abschneiden), damit große Dateien
  gestreamt werden können. Bibliothek: `webcrypto` 0.6.4, nativ BoringSSL, im Browser WebCrypto (Nachweis E-74,
  Format 5.6); `vodozemac` bietet keine allgemeine Datei-AEAD.
- **Zusatzdaten (AAD):** Kontext C aus Kennung, Familien-ID, Bereichskennung
  (`shared`/`private:<person>`/`attachments:<person>`) und `blobId` bzw. `"manifest"`, dazu der Kopf mit
  Formatversion und Epoche; die Epoche steht im Kopf und ist bei Inhalten 0 (5.6.3; Abweichungen 5.6.7 Punkte 1
  und 2). Eine Datei kann so nicht unbemerkt in einen anderen Bereich verschoben werden.

### 5.2 Ablageformat auf Nextcloud
```
FamilyNexus/<familien-id>/
  shared/manifest.fnx                     verschlüsseltes Verzeichnis (ETag-gesichert)
  shared/blobs/<zufalls-id>.fnx           verschlüsselte Inhalte
  private/<personen-id>/manifest.fnx
  private/<personen-id>/blobs/<zufalls-id>.fnx
  attachments/<personen-id>/<zufalls-id>.fnx   Chat-Anhänge (Abschnitt 8)
```
- `<personen-id>` ist ein zufälliger, pro Familie fester Bezeichner (nicht die Matrix-ID); die Zuordnung steht nur im
  verschlüsselten Familienraum.
- Kopf jeder `.fnx`-Datei (5.6.2): Magic `FNX1`, Formatversion, Art, Bereichsart, reserviertes Byte, Epoche (bei
  Inhalten 0), Nonce-Präfix, Klartextlänge und beim Manifest die Umhüllung (Nonce und umhüllter MDEK).
- **Dateinamen, Ordnerstruktur, Typen und Besitzer** stehen nur im verschlüsselten Manifest.
- Für den Server sichtbar bleiben: Anzahl der Dateien je Bereich, ungefähre Größen, Zeitpunkte. Optional: Auffüllen
  auf Größenklassen (Padding) – Kosten: Speicher und Kontingent.

### 5.3 Schlüsselverteilung gemeinsamer Bereich
- Erzeugung durch den Moderator, der den Speicher einrichtet: FSK Epoche 1.
- Verteilung als verschlüsseltes Raumereignis `de.inneso.familynexus.storage_key` (`{ v: 1, epoch, key, createdBy }`)
  im Familienraum, nur an cross-signierte Geräte – dieselbe Vertrauensgrenze wie für Chat und Kalender.
- **Neue Mitglieder:** Megolm gibt alte Sitzungen nicht an Neue weiter. Nach dem Beitritt sendet die App eines
  Moderators (Ersatz: eines beliebigen beigetretenen Mitglieds, wie der Einkaufszettel-Resync) Konfiguration,
  aktuelle Zugangsdaten und alle gültigen Epochen erneut.
- **Gerätewiederherstellung:** Jedes Gerät legt bekannte FSK-Epochen zusätzlich im SSSS ab (Geheimnis
  `de.inneso.familynexus.storage_keys`). Mit dem Notfall-Schlüssel (E-57) ist der Speicher auf einem neuen Gerät
  sofort wieder lesbar.
- Annahme eines Schlüssels nur, wenn verschlüsselt angekommen (E-27), Absender beigetretenes Mitglied, Epoche neu
  bzw. identisch mit bekanntem Wert. Abweichender Schlüssel für eine bekannte Epoche → Warnung, nicht übernehmen.

### 5.4 Entfernen eines Mitglieds (Schlüsselwechsel)
1. Zugangsdaten erneuern (3.3) → das entfernte Mitglied kommt nicht mehr an die verschlüsselten Dateien.
2. Neue Epoche `e+1`: neuer FSK an die verbleibenden Mitglieder; Manifest mit `FSK_{e+1}` neu verschlüsselt. Neue
   Dateien und neue Versionen erhalten neue DEKs.
3. Bekannte Grenze: Was das entfernte Mitglied vorher geöffnet oder heruntergeladen hat (inkl. DEKs alter Dateien),
   kann es behalten. „Neu verschlüsseln“ einzelner Dateien (neuer DEK, neues Blob, altes löschen) ist möglich; die App
   erklärt das, statt mehr zu versprechen.

### 5.5 Privater Bereich
- PSK entsteht beim ersten Öffnen von „Privat“, liegt im SSSS des Kontos und wird über den privaten Raum (E-09) an
  eigene, verifizierte Geräte verteilt. **Nie** im Familienraum.
- Durchsetzung wie bei privaten Terminen: getrennte Bereichstypen (`SharedArea` / `PrivateArea`, beide
  `ManifestArea`) für denselben Eintragstyp `StorageItem`, getrennte Sendewege; dass PSK und private Manifeste den
  Familienraum nie erreichen, belegt ein Test mit S3.
- Ausnahme Kinder unter 14: Abschnitt 6.

### 5.6 Format v1

Verbindlich seit #715 (S1, PR 1), **schwer rückholbar** (E-74). Umgesetzt in `lib/domain/storage/` (`FnxFormat`,
`StorageFormatV1`, `StorageNames`, `StorageArea`; reines Dart) und `lib/data/storage/storage_crypto.dart`
(`StorageCrypto`). Nichts davon ist in PR 1 verdrahtet oder sichtbar. Grundlage: Lösung #715, Fassung 4, 4.1 bis 4.7,
mit Fassung 5 und den Festlegungen der Prüfer. §5.1 (Zusatzdaten) und §5.2 (Kopf) werden mit dem zweiten Teil von S1
an diesen Abschnitt angeglichen; bis dahin gilt 5.6.

#### 5.6.1 Kennungen

- `familyId`, `personId`, `fileId`, `blobId`: je 128 Bit Zufall, genau 32 Kleinbuchstaben-Hex (`^[0-9a-f]{32}$`). Nie
  eine Matrix-ID, denn der Pfad ist für den Server sichtbar (5.2). Die Familien-ID entsteht in S2.
- Bereichskennung (nur in der AAD): `shared`, `private:<personId>`, `attachments:<personId>`.
- `blobId` ist der Dateiname auf dem Server, für jede Version neu, mit neuem DEK. `fileId` ist die logische Datei im
  Manifest.

#### 5.6.2 Kopf der `.fnx` (Big-Endian)

| Offset | Länge | Feld | Wert v1 |
|---|---|---|---|
| 0 | 4 | Magic | ASCII `FNX1` (`46 4E 58 31`) |
| 4 | 1 | Formatversion | `0x01` |
| 5 | 1 | Art | `0x01` Manifest, `0x02` Inhalt |
| 6 | 1 | Bereichsart | `0x01` shared, `0x02` private, `0x03` attachments (Manifest nur `0x01`/`0x02`) |
| 7 | 1 | reserviert | `0x00` |
| 8 | 4 | Epoche, uint32 | Manifest ≥ 1 (Epoche des Bereichsschlüssels); Inhalt `0` |
| 12 | 8 | Nonce-Präfix | Zufall, je Datei neu |
| 20 | 4 + 4 | Klartextlänge als zwei uint32 (hoch, niedrig) | Inhalt ≤ 1 099 511 627 776 (2^40), Manifest ≤ 16 777 216 (16 MiB) |
| 28 | 12 | nur Manifest: Nonce der Umhüllung | Zufall, je Schreibvorgang neu |
| 40 | 48 | nur Manifest: umhüllter MDEK | AES-256-GCM(Bereichsschlüssel der Epoche, MDEK 32 Byte) = 32 Byte Chiffrat + 16 Byte Tag |

Kopflänge: Inhalt 28 Byte, Manifest 88 Byte.

#### 5.6.3 Blöcke, Nonce, AAD, Hash

- **Blöcke:** 65 536 Byte Klartext, festgelegt durch die Formatversion. Anzahl `n = max(1, ceil(L / 65536))`; eine
  leere Datei hat einen leeren Block. Jeder Block ist `Chiffrat ‖ Tag(16)`. `sealedLength = Kopf + L + 16·n`
  (`FnxFormat`).
- **Nonce von Block i:** `Präfix(8) ‖ uint32(i)`.
- **Keine Wiederverwendung:** frischer DEK je Inhaltsversion; frischer MDEK je Schreibvorgang und je Versuch. Der
  langlebige Bereichsschlüssel verschlüsselt nur die Umhüllung, mit zufälliger 96-Bit-Nonce: ein Aufruf je
  Schreibvorgang, weit unter 2^32 (NIST SP 800-38D, 8.3).
- **Kontext C:** für jedes Feld `"de.inneso.familynexus.storage.v1"`, `familyId`, Bereichskennung, `objectId`
  (`"manifest"` bzw. `blobId`) in dieser Reihenfolge `uint16 Länge ‖ UTF-8`.
- **AAD der Umhüllung:** `C ‖ Kopf[0..40)`.
- **AAD von Block i:** `C ‖ Kopf (vollständig) ‖ uint32(i) ‖ uint8(letzter Block ? 1 : 0)`.
- **C bildet immer der Leser** aus seiner Erwartung (Familie, Bereich, Datei), nie aus der Datei.
- Klartextlänge und „letzter Block“ sichern doppelt ab. Die Länge erlaubt die Prüfung vor dem Entschlüsseln
  (STD-SEC-06); das Kennzeichen trägt in S5 beim gestreamten Lesen.
- **Inhalte zusätzlich durch SHA-256:** Der Manifest-Eintrag trägt `sha256` über die ganze `.fnx`; `openContent`
  prüft ihn vor dem Entschlüsseln. Wer einen DEK kennt (jedes Mitglied für gemeinsame Dateien, ein entferntes Mitglied
  für alte Dateien, 5.4 Punkt 3), kann unter derselben `blobId` gültig neu versiegeln. AES-GCM besteht dann; erst der
  Hash bindet den Eintrag an genau diese Bytes (SA-9).

#### 5.6.4 Lesen: Reihenfolge und Fehlerarten (fail-closed)

Fehlerarten: `notFnx`, `damaged`, `unsupportedVersion`, `wrongKind`, `wrongArea`, `tooLarge`, `hashMismatch`,
`authFailed`, `unknownEpoch`. Die erste verletzte Prüfung bestimmt die Fehlerart.

Vorbedingungen beim Öffnen: Bei `openContent` hat `dek` 32 Byte, `familyId` und `blobId` folgen 5.6.1 und
`expectedSha256` hat 64 Zeichen `[0-9a-f]`; bei `openManifest` folgt `familyId` 5.6.1. Sonst folgt `ArgumentError`
vor jeder Datei-, Hash- und Kryptoprüfung; das ist keine Fehlerart der Datei. Den Schlüssel aus `keyFor` holt
`openManifest` erst nach der Kopf- und Längenprüfung (Schritt 8): `null` ergibt `unknownEpoch`, eine Länge ≠ 32 Byte
`ArgumentError` (keine Fehlerart der Datei), beides vor dem Öffnen der Umhüllung.

**`openContent(dek, Kontext, file, expectedSha256)`:**
1. Länge ≥ 4 und Magic (`notFnx`).
2. Länge ≥ 5 (`damaged`); Version = 1 (`unsupportedVersion`).
3. Länge ≥ 28 (`damaged`).
4. Art = Inhalt (`wrongKind`).
5. Bereichsart = erwartet (`wrongArea`).
6. Reserviert = 0 (`damaged`).
7. Epoche = 0 (`damaged`).
8. Klartextlänge ≤ 2^40 (`tooLarge`).
9. Gesamtlänge = `sealedLength` (`damaged`).
10. SHA-256 aller Bytes = `expectedSha256`, vollständig verglichen (`hashMismatch`).
11. Alle Blöcke entschlüsseln (`authFailed`).
12. Erst dann Klartext.

**`openManifest(keyFor, Kontext, file)`:** Der Kontext hat den Typ `ManifestArea`, also nur gemeinsam oder privat.
1. Schritte 1 bis 3 wie oben.
2. Art = Manifest (`wrongKind`).
3. Bereichsart = erwartet (`wrongArea`; ein Manifest-Kopf mit Bereichsart Anhänge endet hier immer).
4. Reserviert (`damaged`).
5. Epoche ≥ 1 (`damaged`).
6. Klartextlänge ≤ 16 MiB (`tooLarge`).
7. Gesamtlänge (`damaged`).
8. Schlüssel der Epoche aus `keyFor`, einmal geholt: `null` ergibt `unknownEpoch`; Länge ≠ 32 Byte ergibt
   `ArgumentError` (keine Fehlerart der Datei).
9. Umhüllung öffnen (`authFailed`).
10. Blöcke entschlüsseln (`authFailed`).
11. Ergebnis: Klartext und Kopf-Epoche.

**Fehlerabbildung (Festlegung 2, ersetzt „jede andere Ausnahme wird `damaged`“):**
- `OperationError` aus `webcrypto` (Tag, Schlüssel oder AAD falsch) wird `authFailed`, `FormatException` aus
  `webcrypto` wird `damaged`. Die Kopf- und Längenprüfungen behalten ihre eigenen Fehlerarten.
- Umgebungsfehler wie `UnsupportedError` (WebCrypto ohne sicheren Kontext), `ArgumentError` bzw. ein Ladefehler bei
  fehlendem Native Asset und `StateError` sind **kein** Dateischaden. Sie gehen nach oben, fail-closed: kein Klartext,
  kein PUT. Sonst würde eine Wiederherstellung angeboten, obwohl die Datei heil ist.
- Programmierfehler werden nicht pauschal gefangen. Eine Ausnahme trägt nur die Fehlerart, keine Bytes und keine
  Schlüssel; protokolliert wird nur die Fehlerart.

| Fall | Erwartet |
|---|---|
| leere Datei; Magic gekippt; fremde Datei (PNG) | `notFnx` |
| nur Magic (4 Byte); Magic + Version mit 5 bis 27 Byte | `damaged` |
| Version ≠ 1 | `unsupportedVersion` |
| Art gekippt; Manifest als Inhalt geöffnet; Inhalt als Manifest geöffnet | `wrongKind` |
| Bereichsart gekippt; Datei eines anderen Bereichstyps; Manifest-Kopf mit Bereichsart `0x03` | `wrongArea` |
| reserviert ≠ 0; Inhalt mit Epoche ≠ 0; Manifest mit Epoche 0 | `damaged` |
| Manifest mit unbekannter Epoche | `unknownEpoch` |
| Manifest-Epoche auf eine andere **bekannte** Epoche umgeschrieben | `authFailed` |
| Länge > 2^40 (Inhalt) bzw. > 16 MiB (Manifest) | `tooLarge` |
| Längenfeld geändert (in der Grenze); abgeschnitten; ein Byte angehängt | `damaged` |
| **Inhalt: irgendein Byte nach der Kopfprüfung verändert** (Präfix, Chiffrat, Tag, vertauscht, abgeschnitten mit angepasster Länge); **gültig neu versiegelt mit bekanntem DEK und gleicher `blobId`** | `hashMismatch` |
| Inhalt mit richtigem Hash, aber falschem DEK oder falschem Kontext C (andere Familie, Person, `blobId`) | `authFailed` |
| Manifest: Bit in Präfix, Umhüllung, Chiffrat oder Tag; Blöcke vertauscht; abgeschnitten mit angepasster Länge; andere Familie oder Person in C | `authFailed` |

Eine Klartextlänge von genau 2^40 besteht die Grenzprüfung; bei unpassender Gesamtlänge folgt `damaged`.

Für Inhalte prüft der Manipulationstest jeden Fall zweimal: mit dem echten `expectedSha256` (`hashMismatch`) und mit
dem Hash der manipulierten Datei (`authFailed`). So sind beide Schutzschichten einzeln belegt.

#### 5.6.5 Manifest: eingefrorene Strukturregeln v1 (L2)

```json
{ "v": 1, "family": "<32hex>", "area": "shared", "epoch": 3, "rev": 17, "entries": [ … ] }
```

Alle Konstanten stehen als Literale in `StorageFormatV1`, ohne Verweis auf `CalendarEvent`, `MatrixIds` oder
`AttachmentPolicy`.

**Zahlregel (gleich auf VM, dart2js und Wasm):** `readInt(x, min, max)` nimmt eine JSON-Zahl genau dann an, wenn
`x is num && x.isFinite && x == x.truncate()` gilt und `min ≤ x.toInt() ≤ max`. `1`, `1.0` und `1e3` werden zu 1, 1
und 1000; `1.5` und Werte außerhalb der Grenze werden abgelehnt. Grund: Unter dart2js ist `1.0 is int` wahr, auf der VM
falsch. Alle Grenzen liegen unter 2^53. Der Writer schreibt immer Ganzzahl-Token.

| Feld | Strukturregel v1 (Verstoß → ganzes Manifest `invalid`) |
|---|---|
| `id` | 32 hex, eindeutig im Manifest |
| `kind` | `"file"` oder `"dir"` |
| `v` | `readInt`, 1 bis 2 147 483 647 |
| `del` | bool |
| `owner`, `by` | String, 3 bis 255 UTF-16-Einheiten, beginnt mit `@`, enthält `:` |
| `created`, `ts` | `readInt`, 946 684 800 000 (2000-01-01T00:00Z) bis 4 102 444 800 000 (2100-01-01T00:00Z) |
| `parent` | `""` oder 32 hex, ungleich `id` |
| `name` | String, 1 bis 100 UTF-16-Einheiten (nur lebende Einträge) |
| `mime` | String, 1 bis 127 Zeichen aus `[a-z0-9.+/-]` (nur lebende Dateien) |
| `size` | `readInt`, 0 bis 1 099 511 627 776 |
| `enc` | `readInt`, = `FnxFormat.sealedLength(content, size)` |
| `blob` | 32 hex (Dateien, auch in der Löschmarke, für das Aufräumen in S4) |
| `key` | 43 Zeichen `[A-Za-z0-9_-]` (base64url ohne Auffüllung, 32 Byte; nur lebende Dateien) |
| `sha256` | 64 Zeichen `[0-9a-f]` (nur lebende Dateien) |
| Feldsatz | Löschmarke: `id, kind, v, del, owner, by, created, ts, parent` (+ `blob` bei Dateien). Lebender Ordner: dieselben plus `name`. Lebende Datei: alle Felder. Ein fehlendes Pflichtfeld oder **ein unbekanntes Feld → `invalid`** |

| Fall auf oberster Ebene | Erwartet |
|---|---|
| kein gültiges UTF-8 oder JSON; oberste Ebene kein Objekt; `v` fehlt oder keine Zahl | `invalid` |
| `v` ist eine Ganzzahl ≠ 1 | `unsupportedVersion` |
| unbekanntes Feld oben | `invalid` |
| `family` ≠ Kontext; `area` ≠ Bereichskennung; `epoch` ≠ Kopf-Epoche | `contextMismatch` |
| `rev` nicht `readInt` 1 bis 4 503 599 627 370 496 (2^52) | `invalid` |
| mehr als 10 000 Einträge | `tooLarge` |
| doppelte `id`; ein Eintrag verletzt eine Strukturregel | `invalid` |

**Anzeigeregeln, kein Dekodierfehler** (`ManifestView`, je Eintrag):

| Fall | Anzeige |
|---|---|
| `name` ist kein Fixpunkt von `StorageNames.normalizeV1` | „nicht nutzbar“: nicht öffnen, nicht herunterladen; umbenennen und löschen nach Abschnitt 7 erlaubt |
| `mime` nicht in `StorageTypesV1` oder passt nicht zur Endung | „nicht nutzbar“ |
| privater Bereich: `owner` ≠ Person des Bereichs | „nicht nutzbar“ |
| Elternteil fehlt, ist gelöscht, ist eine Datei, liegt in einem Zyklus, oder `StorageTree.depthOf(e) > 16` | Eintrag an der Wurzel |

- **Tiefe** (eine Definition für Writer und Anzeige): `StorageTree.depthOf(e)` = 1 + Anzahl der lebenden
  Ordner-Vorfahren; ein Eintrag an der Wurzel hat Tiefe 1, erlaubt ist ≤ 16. Eine kaputte Kette (fehlend, gelöscht,
  Datei, Zyklus) ergibt „keine Tiefe“: Die Anzeige stellt den Eintrag an die Wurzel, der Writer lehnt ein `create`
  darunter mit `notFound` ab.
- **Größe:** Der größte strukturell erlaubte Eintrag eines ehrlichen Writers hat 1 357 Byte; 10 000 Einträge sind
  13,57 MB < 16 MiB. Der Writer prüft die tatsächliche Bytegröße trotzdem, weil fremde, böswillig übergroße Einträge
  unverändert mitgeschrieben werden.
- **`ManifestGuard.accept(seen, neu)`:** `seen` und `neu` sind `(epoch, rev, sha256)`, `sha256` über die
  **versiegelte `.fnx`**. Abgelehnt (`rollback`), wenn `neu.epoch < seen.epoch`, `neu.rev < seen.rev` oder
  `neu.rev == seen.rev` mit anderem `sha256`. Ohne `seen` wird angenommen.
- **Namensregel `StorageNames.normalizeV1`** (eingefroren, Stand `AttachmentPolicy` am 11.12.2026): letztes Segment
  nach `/` oder `\`; Steuerzeichen, `<>:"|?*` und unsichtbare bzw. richtungsändernde Zeichen sowie einzelne Surrogate
  werden `_`; führende Punkte und Leerraum sowie abschließender Leerraum entfallen; über 100 UTF-16-Einheiten wird
  gekürzt (Endung bis 10 Zeichen bleibt, kein Surrogatpaar wird getrennt). Das Ergebnis ist ein Fixpunkt und darf leer
  sein (beim Schreiben `invalid:name`). **Typen `StorageTypesV1`:** 15 Endungen (jpg, jpeg, png, gif, webp, pdf, txt,
  csv, ics, doc, docx, xls, xlsx, ppt, pptx).

#### 5.6.6 Operationen und Schreiben mit `rev`, Epoche, `lastSeen` (L1)

- **Typen:**
  - `sealed class StorageArea` mit `SharedArea`, `PrivateArea(personId)` und `AttachmentArea(personId)`; `SharedArea`
    und `PrivateArea` sind zusätzlich `ManifestArea`. Anhänge haben kein Manifest; Writer (`ManifestWriter`),
    Operationen (`ManifestOps`) und `openManifest` nehmen nur `ManifestArea` an.
  - `WriteContext`: `area` (`ManifestArea`), `areaOwner` (Matrix-ID der Person; Pflicht bei `PrivateArea`), `actor`,
    `actorIsJoined`, `actorIsModerator`, `now` (ms UTC), `writeRules` (aktuelle Namens- und Typregel; Standard
    `StorageNames.normalizeV1` und `StorageTypesV1`).
- **Für jede Operation gilt zuerst** das Schreibrecht im Bereich, `canWriteArea(ctx)` (Abschnitt 7), sonst `denied`.

| Operation | Prüfungen in dieser Reihenfolge | Wirkung |
|---|---|---|
| `create(id, kind, parent, name, [mime, size, enc, blob, key, sha256])` | Eintrag mit `id` vorhanden: identisch (lebend, `owner == actor`, gleiche `id, kind, parent, name, blob, key, sha256`; `created` und `ts` zählen nicht) → `alreadyDone`, sonst `exists`. `parent ≠ ""` ohne lebende Ordnerkette → `notFound`. Tiefe des neuen Eintrags > 16 → `invalid:depth`. Name kein Fixpunkt von `writeRules.name` oder leer → `invalid:name`. Typ nach `writeRules.type` → `invalid:type`. `size` < 0 oder > 1 099 511 627 776 (2^40) oder `enc ≠ sealedLength(size)` → `invalid:enc`. 10 000 Einträge erreicht → `limit:entries` | neuer Eintrag; `owner = by = actor`; `v = 1`; `created = ts = now` |
| `rename(id, name)` | fehlt oder gelöscht → `notFound`; gleicher Name → `alreadyDone`; kein Recht (`canRenameStorageItem`) → `denied`; Name, Typ zur bestehenden `mime` → `invalid:name` / `invalid:type`; `v` schon 2 147 483 647 → `limit:version` | `name`; `v+1`; `by = actor`; `ts = now` |
| `replace(id, expectedBlob, blob, key, sha256, size, enc, mime)` | fehlt, gelöscht oder ein Ordner (keine Datei mit dieser `id`) → `notFound`; `blob` schon gesetzt → `alreadyDone`; kein Recht (`canReplaceStorageItem`) → `denied`; aktuelles `blob ≠ expectedBlob` → **`conflict`**; Typ → `invalid:type`; `size` < 0 oder > 1 099 511 627 776 (2^40) oder `enc ≠ sealedLength(size)` → `invalid:enc`; `v` schon 2 147 483 647 → `limit:version` | Inhaltsfelder; `v+1`; `by`; `ts` |
| `delete(id)` | fehlt → `notFound`; schon gelöscht → `alreadyDone`; kein Recht (`canDeleteStorageItem`) → `denied`; Ordner mit lebenden Kindern → `notEmpty` | Löschmarke; `v+1`, höchstens 2 147 483 647; `by = actor`; `ts = now` |

- **Gleichzeitigkeit:**
  - Ersetzen und Umbenennen zugleich: beide Änderungen bleiben, weil `rename` das Blob nicht ändert.
  - Zwei Ersetzungen: die zweite bekommt `conflict`, löscht ihr gerade hochgeladenes Blob (nach bestem Bemühen; sonst
    räumt S4 es auf) und meldet „inzwischen ersetzt“. Nicht „letzter gewinnt“: Sonst ginge eine Fassung still verloren,
    und S4 würde ihr Blob als verwaist löschen.
  - Löschen gegen Umbenennen: in jeder Reihenfolge bleibt die Datei gelöscht; ein Umbenennen nach dem Löschen meldet
    `notFound`.
  - Zwei Umbenennungen: die später geschriebene gilt (nur der Name, kein Datenverlust).
  - `alreadyDone` macht Operationen nach einem Netzfehler wiederholbar, ohne zweiten PUT. `delete` meldet
    `alreadyDone` auch, wenn ein anderer gelöscht hat. Wurde inzwischen umbenannt, meldet ein wiederholtes `create`
    `exists`.
  - Ergebnis je Operation. Eine abgelehnte Operation bricht die übrigen nicht ab; ist keine `ok`, gibt es keinen PUT.
  - Neue Einträge erzeugen nie kaputte Ketten (`create` lehnt sie ab). Die Anzeigeregel „an der Wurzel“ ist nur
    Rückfall für fremde Writer und Manipulation.
- **Höchste Eintragsversion (`v` = 2 147 483 647, #778):**
  - Löschen scheitert nie an der Version: Am Höchstwert behält die Löschmarke `v`. Umbenennen und Ersetzen enden dort
    mit `limit:version`, der Eintrag bleibt unverändert.
  - Die Löschmarke trägt dann dasselbe `v` wie der gelöschte Eintrag. Jede Auswertung von `v` (Beleg nach 3.2,
    Zusammenführen in S2) zieht deshalb bei gleichem `v` die Löschmarke vor und erkennt sie an `del` bzw. `op`, nicht
    an `v`.
  - Ein für `replace` schon hochgeladenes Blob wird nach `limit:version` nicht gelöscht (Festlegung 2 unten); S4 räumt
    es auf.
- **Writer (`ManifestWriter.update(ops, ctx, {lastSeen, create = false})`):**
  0. `ctx.now` außerhalb 946 684 800 000 bis 4 102 444 800 000 → `clockOutOfRange` (0 PUTs). Anfangs gilt
     `seen = lastSeen`, in dieser Schleife ist noch kein Manifest gesehen.
  1. GET Manifest. 404 nur bei ausdrücklicher Ersteinrichtung (`create`), ohne `lastSeen` und ohne ein in dieser
     Schleife schon gesehenes Manifest: Basis leer, `Basis.rev = 0`, `Basis.epoch = 0`, PUT später mit
     `If-None-Match: *`. Sonst `manifestMissing` (0 PUTs; nie still neu anlegen), auch bei 404 nach einem in derselben
     Schleife gesehenen Manifest. 200: öffnen (5.6.4) und dekodieren (5.6.5), gelesen = (Kopf-Epoche, `rev`, SHA-256
     der `.fnx`); jeder Fehler ergibt denselben Fehler (0 PUTs, nie überschreiben);
     `ManifestGuard.accept(seen, gelesen)`, sonst `rollback` (0 PUTs); danach `seen = gelesen`.
  2. Operationen auf eine Kopie der Basis; ist keine `ok`: Rückgabe (Ergebnisse, `seen`), kein PUT.
  3. `epoch = ring.current`. `ring.current < Basis.epoch` → `unknownEpoch` (in der Praxis schon in Schritt 1);
     `ring.current > Basis.epoch` ist ein Epochenwechsel nach oben (S4) und erlaubt. `rev = Basis.rev + 1`. JSON mit
     `family`, `area`, `epoch`, `rev` und Einträgen kodieren; über 16 MiB → `limit:manifestBytes` (0 PUTs).
  4. **Selbstprüfung:** mit dem Schlüssel von `epoch` versiegeln (frischer MDEK), mit demselben Leser und Kontext
     öffnen und dekodieren, neu = (`epoch`, `rev`, SHA-256 der versiegelten Bytes); verlangt sind
     `ManifestGuard.accept(seen, neu)` und `neu.rev > Basis.rev`, und in `ManifestView` ist jeder in diesem Lauf
     geschriebene Eintrag nutzbar. Scheitert etwas → `invalid:selfCheck(<Ursache>)` (0 PUTs).
  5. PUT mit `If-Match: <ETag>` bzw. `If-None-Match: *`. 2xx → Rückgabe (Ergebnisse, `lastSeen = neu`).
     412 → nächster Versuch ab Schritt 1, höchstens 8 Versuche; Pause nach Versuch k (k = 1..7)
     `min(100 ms · 2^(k−1), 2000 ms)` + Zufall 0..100 ms, keine Pause nach dem 8. Versuch (Summe höchstens
     7 100 ms + 700 ms = 7 800 ms; Pausen eingeschleust, im Test 0); nach 8 Versuchen `tooManyConflicts` (der Aufrufer
     behält seine Operationen). 401 → `unauthorized`; 507 → `quotaExceeded` (die App selbst sperrt Manifest-PUTs nie);
     409 → `parentMissing` (Ordner fehlt oder falscher root; kein Wiederholen; Einrichtung in S2).
- **`rev`, Epoche, `lastSeen`:** `rev` sinkt nie: Der Writer schreibt immer `Basis.rev + 1`, auch beim Epochenwechsel;
  eine Rücksicherung einer älteren Fassung ergibt `rollback`. Der Writer versiegelt mit `ring.current`; das JSON-Feld
  `epoch` ist gleich der Kopf-Epoche (5.6.5), Kopf und Inhalt stimmen also immer überein.
  `lastSeen = (epoch, rev, SHA-256 der versiegelten .fnx)`; der Writer aktualisiert es bei jedem Lesen und gibt nach
  eigenem PUT das neue zurück.
- **Festlegungen der Prüfer (Iteration 4):**
  1. Die Nutzbarkeitsprüfung der Selbstprüfung gilt nur für die Felder, die die Operation selbst setzt: bei `create`
     und `replace` der ganze Eintrag (ohne fremden `owner`), bei `rename` nur Name und Typ, Löschmarken nie.
     Unzulässiges weist schon die Operation ab; eine abgelehnte Operation bricht die übrigen nicht ab.
  2. Ein Blob wird nur gelöscht, wenn die Operation ausdrücklich mit `conflict` endete und das Blob im aktuellen
     Manifest nicht referenziert ist; nie bei Netzfehler, fehlender Antwort oder `exists`.
  3. Eine neue `blobId` nach 412 im `BlobUploader` bekommt immer einen frischen DEK und ein frisches Nonce-Präfix.
- **`BlobUploader.upload(area, plain, ctx, quota)`** (alle drei Bereichsarten): Schreibrecht `canWriteArea` (bei
  Anhängen nur die Person selbst, `actor == areaOwner`), sonst `denied` (0 PUTs, kein verwaistes Blob); DEK und
  `blobId` erzeugen, `enc = sealedLength(L)`; Kontingent nur hier (`used + enc ≤ effektiv`, sonst `quotaExceeded`,
  0 PUTs); versiegeln, `sha256` der `.fnx`; `PUT If-None-Match: *` (409 → `parentMissing`, 507 → `quotaExceeded`,
  412 → neue `blobId`, einmal wiederholen); liefert `blob, key, sha256, size, enc` für `create` bzw. `replace`.
- Die Typen und Abläufe außer `StorageArea`, `StorageNames`, `StorageTypesV1`, `WriteRules` und `StorageCrypto` kommen
  mit dem zweiten Teil von S1.

#### 5.6.7 Bewusste Abweichungen von dieser Beschreibung

1. AAD bindet `blobId` statt „Datei-ID“ (5.1). Die Bindung `fileId → blobId, DEK, sha256` leistet das
   authentifizierte Manifest.
2. Inhalte tragen Epoche 0 (5.2). Sonst müsste ein Epochenwechsel jede Datei neu verschlüsseln, was 5.1 ausschließt.
3. Manifest mit umhülltem MDEK statt direkt mit FSK/PSK (5.1). Grund: Nonce-Sicherheit unter dem langlebigen
   Schlüssel.
4. Zusätzliche Kopffelder: Art, reserviertes Byte, Klartextlänge, Umhüllung.
5. „Hash“ ist SHA-256 über die ganze `.fnx` und wird vor dem Entschlüsseln **geprüft**.
6. §8 `nc_file`: Das Feld `iv` entfällt mit FNX1 (Präfix im Kopf). Vormerkung für S5.
7. §6: „einmal privat“ = Stichtag gesetzt und erreicht. Eine Erstangabe gilt nur, solange der private Bereich nie
   benutzt wurde. Zurücknehmen heißt „ab sofort privat“.
8. §10: Operationen statt ganzer Fassungen; `replace` mit `expectedBlob`.
9. §11: Allowlist und Bereinigung aus `AttachmentPolicy` gelten als eingefrorene v1-Fassung (`StorageNames`,
   `StorageTypesV1`). Spätere Änderungen übernimmt nur die Schreibseite, und nur ausdrücklich. Punkt 9 gilt nur für
   Verschärfungen: Eine erweiterte Typliste scheitert an der Selbstprüfung mit `StorageTypesV1`.
10. §9: Das App-Kontingent prüft nur neue Inhalte (Blob-Uploads), nicht das Manifest. Löschen und Umbenennen sperrt die
    App wegen des Kontingents nie; Nextcloud kann einen Manifest-PUT bei vollem Server mit 507 ablehnen.

#### 5.6.8 Umsetzungsregeln

- **Bibliothek:** `webcrypto` 0.6.4, exakt gepinnt (BoringSSL nativ als Native Asset, WebCrypto im Browser), im
  Familienspeicher nur in `lib/data/storage/storage_crypto.dart`. AES-256-GCM nur über `AesGcmSecretKey.importRawKey` und
  `encryptBytes`/`decryptBytes` mit Tag 128 Bit; kein AES-CBC/-CTR. SHA-256 aus `package:crypto`. Zufall nur aus
  `StorageRandom` (Standard `Random.secure()`), nicht aus der Bibliothek.
- **Nur 32-Byte-Schlüssel** (Festlegung 5): `importRawKey` nähme auch 16 Byte an und rechnete dann AES-128.
  `StorageCrypto` prüft die Länge selbst (`ArgumentError`, kein Ergebnis).
- **Vorbedingungen beim Versiegeln:** Manifest-Epoche 1 bis 2 147 483 647, Manifest ≤ 16 777 216 Byte, Inhalt
  ≤ 2^40 Byte, IDs in der Form aus 5.6.1. Sonst `ArgumentError` ohne Teil-Ergebnis; es entsteht nie ein Kopf, den der
  eigene Leser ablehnt oder unter einer anderen Epoche liest.
- **DEK je Blob frisch, nie wiederverwendet:** Die Nonce eines Inhaltsblocks besteht aus 8 Zufallsbyte und dem
  Blockzähler; eindeutig ist sie nur, solange jeder DEK genau einen Inhalt verschlüsselt.
- Vor 2^32 Manifest-Versiegelungen je Bereichsschlüssel ist eine neue Epoche fällig (Zufalls-Nonce der Umhüllung).
- **dart2js (Festlegung 3):** Längenfeld als zwei uint32; in `lib/domain/storage` und `lib/data/storage` keine
  Verschiebungsoperatoren (Zerlegung nur mit `~/` und `%`) und kein 64-Bit-Zugriff auf `ByteData`; Konstanten über
  2^31 nur als Literale; Zahlregel `readInt` (5.6.5). Geprüft von `test/architecture_storage_test.dart`; die
  Grenzfälle ab 2^32 laufen zusätzlich in Chrome (DDC; Wasm rechnet mit 64 Bit).
- **Puffer:** Eingaben bleiben bis zum Ende des Futures unverändert; Nonce und AAD werden je Block neu angelegt; der
  Schlüssel wird einmal je Datei importiert. Die Hashbindung gilt nur, solange die Datei bis dahin unverändert bleibt.
- **Grenze:** Ein älteres, gültiges Manifest derselben Epoche öffnet fehlerfrei (Replay); die Abwehr kommt mit
  `ManifestGuard` und `rev` im zweiten Teil von S1.

#### 5.6.9 Testvektoren

Erzeugt mit Node/OpenSSL (`test/fixtures/storage/gen_vectors.mjs`), zeichengleich in
`test/fixtures/storage/storage_vectors.dart`; `StorageCrypto` liefert dieselben Bytes auf der VM und in Chrome (DDC,
Wasm).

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

| Vektor | Erwartung |
|---|---|
| leerer Inhalt, gemeinsamer Bereich (44 Byte) | `464e58310102010000000000a0a1a2a3a4a5a6a70000000000000000ea40d036d9dce2d44c5ca67905f6b2e9` |
| `FamilyNexus` (11 Byte), gemeinsamer Bereich (55 Byte) | `464e58310102010000000000a0a1a2a3a4a5a6a7000000000000000bb83883c13d4b3c40af0aa923dc63b08826fc31a6dc80f262cb5d46` |
| Zwei-Block-Inhalt, gemeinsamer Bereich: 65 601 Byte, SHA-256 | `c9fc3f19cba0edefa80739500210a9a08f81481e894cc1ef05627125ab125bad` |
| Manifest privat, Person aus der Tabelle, Epoche 3 (111 Byte) | `464e58310101020000000003d0d1d2d3d4d5d6d70000000000000007b0b1b2b3b4b5b6b7b8b9babbc3c14246058f2d5ef327ed33213b82046ed956fb90c000482b1fbae0556d2c4f4f1299361b79bc5470b3cde6adc02f46aebbe7206d8f22d573932a13e4feb54e0df2bf51167ea3` |
| Manifest privat, SHA-256 | `34b72e00cc688b8ef93111e63db6be40c98b22743d0de7b74b5eba11275063e9` |
| AES-GCM-Testfall 16 (McGrew/Viega, 256 Bit, 96-Bit-IV, Tag 128 Bit) über `importRawKey` und `encryptBytes` der gepinnten Version: Chiffrat ‖ Tag | `522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f66276fc6ece0f4e1768cddf8853bb2d551b` |

## 6. Kinder unter 14 Jahren

- **Regel:** Unter 14 Jahren ist der private Bereich für die **Moderatoren lesbar** (nicht schreibbar). Ab 14 ist er
  vollständig privat.
- **Angabe:** Ein Moderator setzt für ein Mitglied „privat ab“ (Datum des 14. Geburtstags) – kein Geburtsdatum.
  Verschlüsseltes Raumereignis `de.inneso.familynexus.member_privacy` (`{ v: 1, userId, privateFrom }`), nur von
  Moderatoren angenommen. Ohne Angabe gilt das Mitglied als 14 oder älter (privat).
- **Schlüssel:** Solange `privateFrom` in der Zukunft liegt, sendet die App des Kindes jede PSK-Epoche zusätzlich als
  Olm-verschlüsselte Gerätenachricht an die verifizierten Geräte der beigetretenen Moderatoren; diese legen sie in
  ihrem SSSS ab. Andere Mitglieder erhalten den PSK nie.
- **Übergang mit 14:** Am Stichtag erzeugt die App des Kindes eine neue PSK-Epoche, die **nur** an eigene Geräte geht,
  und verschlüsselt im Hintergrund **alle** bestehenden privaten Dateien neu (neue DEKs, neue Blobs, alte löschen) –
  so sind auch früher hochgeladene Inhalte danach nicht mehr mit den Schlüsseln der Moderatoren lesbar. Fortschritt
  sichtbar, fortsetzbar nach Abbruch. Gilt auch für Anhänge (Abschnitt 8).
- **Nicht umkehrbar** (5.6.7 Punkt 7, `PrivacyRule`): Einmal privat ist ein Mitglied, wenn der Stichtag gesetzt und
  erreicht ist; danach ignoriert seine App Angaben, die `privateFrom` in die Zukunft verlegen. Eine Erstangabe gilt
  nur, solange der private Bereich nie benutzt wurde (kein privates Manifest, keine PSK-Epoche). Zurücknehmen
  (`privateFrom` fehlt) heißt ab sofort privat; eine spätere neue Angabe gilt wieder nur bei nie benutztem Bereich.
- **Transparenz:** Das Kind sieht in „Privat“ dauerhaft den Hinweis „Bis <Datum> können die Moderatoren deiner Familie
  diesen Bereich lesen.“ Ab dem Stichtag: „Nur du kannst diesen Bereich lesen.“
- Bezug: ergänzt E-11 (Minderjährige); Hinweis zur Einwilligung der Sorgeberechtigten im Datenschutztext ergänzen.

## 7. Rechte

| Aktion | Mitglied | Moderator |
|---|---|---|
| Gemeinsamen Bereich lesen, herunterladen | ✔ | ✔ |
| Datei hochladen, Ordner anlegen | ✔ | ✔ |
| Eigene Datei umbenennen, ersetzen, löschen | ✔ | ✔ |
| Fremde Datei im gemeinsamen Bereich löschen / umbenennen | ✘ | ✔ (landet im Nextcloud-Papierkorb) |
| Speicher einrichten, Server/Kontingent ändern, Zugangsdaten und Schlüssel erneuern | ✘ | ✔ |
| „Privat ab“ für ein Mitglied setzen | ✘ | ✔ |
| Privaten Bereich eines Kindes unter 14 lesen | ✘ | ✔ (nur lesen) |
| Privaten Bereich anderer ab 14 lesen | ✘ | ✘ |

- Regeln in `domain/permissions.dart` (deny by default): `canConfigureStorage(f)`,
  `canWriteArea({area, actor, actorIsJoined, areaOwner})`, `canDeleteStorageItem` und
  `canRenameStorageItem({area, ownerId, actor, actorIsModerator, areaOwner})`,
  `canReplaceStorageItem({area, ownerId, actor, areaOwner})` und
  `canReadPrivateArea({targetUserId, me, family, privateFrom, today})`. Moderatoren schreiben fremde private Bereiche
  nie, auch unter 14 nicht; im privaten Bereich zählt `actor == areaOwner`, nicht `owner`. Voraussetzung: `areaOwner`
  ist die Matrix-ID der Person des Bereichs aus dem bestätigten Mitgliedszustand.
- Anders als bei Terminen (E-10) dürfen Moderatoren fremde Dateien löschen – sonst ließe sich der Speicher nicht
  aufräumen. Der Besitz (3.2) bleibt im Manifest erhalten; die Löschung wird mit Absender protokolliert.

## 8. Chat-Anhänge: Gerät oder Nextcloud (Einstellung je Person)

Einstellungen → Chat → „Anhänge speichern“: **Auf dem Gerät** (Standard) oder **In meinem Nextcloud-Bereich**.
Die Einstellung liegt in `AppSettings` (lokal, je Gerät; über den privaten Raum auf die eigenen Geräte gespiegelt).
Ohne eingerichteten Familienspeicher ist nur „Auf dem Gerät“ wählbar.

| | Auf dem Gerät | In meinem Nextcloud-Bereich |
|---|---|---|
| Eigene gesendete Anhänge | wie heute (E-19): verschlüsselt über den Matrix-Server, Kopie im verschlüsselten Cache | verschlüsselt nach `attachments/<personen-id>/`; die Nachricht enthält Verweis + DEK + Hash (Megolm) statt Matrix-Medien |
| Empfangene Anhänge | Cache in der verschlüsselten Datenbank (Gerätespeicher) | nach dem Öffnen nicht im Gerätespeicher behalten, sondern bei Bedarf erneut laden; ausdrücklich „behalten“ legt eine neu verschlüsselte Kopie im eigenen Anhangs-Bereich ab |

- Empfänger können Nextcloud-Anhänge immer lesen, unabhängig von **ihrer** Einstellung – alle Geräte der Familie haben
  die Zugangsdaten (3.1), der DEK steht in der Nachricht.
- Nachrichtenformat: `msgtype` wie bisher, zusätzlich `de.inneso.familynexus.nc_file: { v: 1, path, key, iv, hash,
  size, mime }`. Ältere App-Versionen zeigen den Text-Fallback „Anhang im Familienspeicher – bitte App aktualisieren“.
- Regeln aus E-19 gelten unverändert in beiden Varianten (Allowlist, 25 MB, bereinigter Dateiname, keine
  automatische Ausführung). Nextcloud-Anhänge zählen gegen das Familienkontingent.
- Wechsel der Einstellung wirkt nur für **neue** Anhänge; bestehende bleiben, wo sie sind. Optional später:
  „vorhandene Anhänge verschieben“.
- Löscht eine Person ihre Anhänge oder ihr Konto (E-73), sind Verweise in alten Nachrichten nicht mehr ladbar; die App
  zeigt „Anhang nicht mehr verfügbar“.
- Datenschutz: Bei „Nextcloud“ liegen Anhänge nicht mehr auf dem Matrix-Server, sondern verschlüsselt auf dem
  Nextcloud-Server der Familie.

## 9. Kontingent (bis 1024 GB, in Server und App)

- **Moderator** legt das Familienkontingent fest: 1 GB bis **1024 GB** (Schieberegler/Eingabe in GB, Standard 10 GB).
  Wert in `storage_config.quotaGb`; jederzeit änderbar (vergrößern und verkleinern).
- **Server:** Das Nextcloud-Benutzerkontingent des Familienkontos setzt der Server-Betreiber (Anleitung in
  `EIGENER_SERVER.md`); die App liest es per `PROPFIND` (`quota-available-bytes`, `quota-used-bytes`).
- **App:** Wirksam ist das **kleinere** von App-Kontingent und Server-Kontingent. Vor jedem Upload prüft die App
  `belegt + Dateigröße (verschlüsselt) ≤ wirksames Kontingent`; reicht der Platz nicht, wird nicht hochgeladen
  („Familienspeicher voll – Moderator kann das Kontingent erhöhen“). Eine eigene Grenze je Datei gibt es nicht; große
  Dateien gehen über **Chunked Upload v2**.
- Das App-Kontingent prüft nur neue Inhalte (Blob-Uploads, `StorageQuota.checkUpload`); Löschen und Umbenennen sperrt
  die App wegen des Kontingents nie (Nextcloud kann einen Manifest-PUT bei vollem Server mit 507 ablehnen). 1 GB = 2^30 Byte
  (1 073 741 824 Byte). Anhänge zählen erst mit S5 ins Kontingent.
- Ist das Server-Kontingent kleiner als das eingestellte App-Kontingent, sehen Moderatoren den Hinweis „Server erlaubt
  nur X GB“.
- Anzeige: belegt/frei gesamt sowie je Bereich (gemeinsam, privat je Person, Anhänge je Person) aus den Manifesten.
- Verkleinern unter die aktuelle Belegung löscht nichts; nur neue Uploads werden gesperrt, bis Platz frei ist.

## 10. Gleichzeitiges Arbeiten

- Manifest-Änderungen als Operationen statt ganzer Fassungen (5.6.6): `PUT` mit `If-Match: <ETag>`; bei `412` lädt
  der Writer das Manifest neu und wendet dieselben Operationen erneut an, höchstens 8 Versuche mit Pausen bis 7,8 s.
  `replace` trägt `expectedBlob`; weicht das aktuelle Blob ab, endet es mit `conflict` statt „letzter gewinnt“.
- Blobs werden **vor** dem Manifest-Eintrag hochgeladen. Verwaiste Blobs räumt erst S4 auf, nur über die
  `lastSeen`-Kette (nur Blobs, die in keiner bekannten Fassung des Manifests referenziert sind; Vormerkung S4).
- Andere Geräte erfahren Änderungen über die `storage_item`-Ereignisse (3.2), nicht über Abfragen in festen
  Abständen.

## 11. Lokale Speicherung und Plattformen

- Kein Klartext im Dateisystem (E-19): Vorschau nur im Arbeitsspeicher; Zwischenspeicher nur verschlüsselt (Blobs wie
  vom Server) bzw. in der SQLCipher-Datenbank (Manifest-Kopie). Ausnahme wie SA-3: bewusstes „Datei speichern/öffnen
  mit…“ durch den Nutzer, mit Hinweis.
- Dateien im Familienspeicher: eingefrorene Regeln v1 (`StorageNames.normalizeV1`, `StorageTypesV1`; Stand von
  `AttachmentPolicy` am 11.12.2026, 5.6.7 Punkt 9), Größe nur durch das Kontingent begrenzt, keine automatische
  Ausführung.
- Upload/Download im Hintergrund mit Fortschritt, Abbruch und Wiederaufnahme (Chunked Upload).
- **Web-Version (E-53):** Nextcloud sendet für WebDAV standardmäßig keine CORS-Header. Ohne Anpassung am Server (oder
  Proxy) ist der Familienspeicher im Browser nicht nutzbar → OFFEN.md, Hinweis in der App; Anhänge fallen dort auf
  „Auf dem Gerät“ zurück.

## 12. Architektur (Einordnung)

```
domain/storage/            StorageItem (shared/private/attachment), Manifest + Codec (Format v1), Zusammenführung,
                           StorageKeyRing (Epochen), PrivacyRule (unter 14), Quota, Pfad-/Namensregeln
data/storage/              NextcloudProbe, NextcloudAuth (Login Flow v2, App-Passwort-Rotation), WebDavClient
                           (über HttpsOnlyClient), StorageCrypto (AEAD, Blockformat), SqlStorageCache
data/sync/StorageSync      Manifest ↔ Dienst; storage_config/credential/key/item, member_privacy ↔ MatrixGateway
data/matrix/               MatrixGateway: sendStorageEvent / storageEvents, Gerätenachrichten an Moderatoren,
                           SSSS-Geheimnisse lesen/schreiben, Anhänge mit nc_file senden/lesen
features/storage/          Ansicht „Dateien“ (Tabs Gemeinsam / Privat), Einrichtung, Kontingent, Fortschritt
features/settings/         „Anhänge speichern“, „Familienspeicher“
```
- Schichtenregeln gelten unverändert (Architekturtest): `features` kennt kein WebDAV und keine Kryptobibliothek.
- `FakeNextcloud` in `test/support` (WebDAV, Kontingent, Versionen, App-Passwort-Rotation im Speicher).

## 13. Abnahmekriterien

1. Ein Moderator bindet einen beliebigen Nextcloud-Server ≥ 32.0.5 mit gültigem TLS ein; ältere Versionen,
   `http://` und selbstsignierte Zertifikate werden abgelehnt.
2. Jedes beigetretene Mitglied und jeder Moderator liest und beschreibt den gemeinsamen Bereich, ohne selbst
   Zugangsdaten oder Schlüssel einzugeben.
3. Private Bereiche ab 14 kann niemand außer der Person lesen (Test: PSK/Manifest nie im Familienraum, nie an
   Moderatoren).
4. Private Bereiche unter 14 können Moderatoren lesen, aber nicht ändern; andere Mitglieder nicht. Nach dem Stichtag
   sind alle privaten Dateien neu verschlüsselt und mit den Schlüsseln der Moderatoren nicht mehr lesbar (Test).
5. Auf dem Server liegen nur `.fnx`-Dateien mit zufälligen Namen; keine Klartext-Dateinamen, -Inhalte oder -Typen
   (Test gegen echten Nextcloud-Container 32.0.5).
6. Ein entferntes Mitglied: altes App-Passwort ungültig, keine neuen Schlüssel; danach hochgeladene Dateien sind für
   es nicht entschlüsselbar.
7. Ein neues Gerät desselben Kontos liest nach Eingabe des Notfall-Schlüssels alle berechtigten Bereiche.
8. Manipulierte, vertauschte oder abgeschnittene Blobs werden erkannt, nicht angezeigt, und Wiederherstellung aus
   Nextcloud-Versionen wird angeboten.
9. Upload über das wirksame Kontingent (min. von App und Server, höchstens 1024 GB) wird abgelehnt, bevor Daten
   übertragen werden.
10. „Anhänge in Nextcloud“: gesendeter Anhang liegt verschlüsselt unter `attachments/`, nicht auf dem Matrix-Server;
    Empfänger mit Einstellung „Gerät“ können ihn öffnen.
11. Zwei gleichzeitige Uploads verlieren keinen Manifest-Eintrag.
12. Keine Zugangsdaten, URLs mit Token oder Dateinamen im Log.

## 14. Umsetzung in Phasen

| Phase | Inhalt |
|---|---|
| **S1** | Domäne (Manifest, Codec, Schlüsselring, Rechte, Kontingent, Regel unter 14), `StorageCrypto` mit Testvektoren, `FakeNextcloud` |
| **S2** | Einrichtung durch Moderator: Probe (≥ 32.0.5), Login Flow v2, `storage_config`/`storage_credential`/`storage_key`, gemeinsamer Bereich, Ansicht „Gemeinsam“, Kontingent |
| **S3** | Private Bereiche inkl. Regel unter 14 (Gerätenachrichten an Moderatoren, Übergang mit Neuverschlüsselung), Ansicht „Privat“ |
| **S4** | Mitgliederwechsel: Resync für Neue, App-Passwort-Rotation, Epochenwechsel, Aufräumen, Wiederherstellung aus Versionen |
| **S5** | Chat-Anhänge in Nextcloud (Einstellung, `nc_file`), Chunked Upload, Hintergrundübertragung, `EIGENER_SERVER.md`, E2E-Tests gegen Nextcloud-Container in `tool/e2e.sh` |
| später | Serverumzug, vorhandene Anhänge verschieben, Padding, Web-Version mit CORS-Anleitung |

## 15. Entscheidungen der Abstimmung (2026-10-28)

| Frage | Entscheidung |
|---|---|
| Moderatoren dürfen fremde Dateien löschen? | Ja |
| Nextcloud-Konten | Ein Konto für die ganze Familie |
| Mindestversion Nextcloud | 32.0.5 |
| Größe | Kontingent skalierbar bis 1024 GB, durchgesetzt in Server und App |
| Chat-Anhänge | Einstellung je Person: Gerätespeicher oder eigener Nextcloud-Bereich |
| Privater Bereich Minderjähriger | Unter 14: Moderatoren können lesen; ab 14: vollständig privat |

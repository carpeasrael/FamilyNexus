# Anforderung: #715 PR 2a – Domäne des Familienspeichers (Codec, Wächter, Anzeige, Operationen, Rechte, Schlüsselring, Kontingent, Regel unter 14, Pfade, Schalter)

## Kontext

**Ziel:** PR 2a ist der erste von zwei gestapelten Teilen des zweiten PRs zu #715 (Familienspeicher S1, Teil von #120, E-74, SA-9). Der Herausgeber hat am 15.12.2026 entschieden, PR 2 in zwei gestapelte Runs zu teilen:
- **2a (dieser Run):** die reine Domäne unter `lib/domain/storage/`, die Speicherrechte in `lib/domain/permissions.dart`, ihre Tests und die Doku, soweit sie die Domäne betrifft.
- **2b (folgt, gestapelt auf 2a):** Datenteil (`StorageRemote`, `ManifestWriter`, `BlobUploader`), `FakeNextcloud`, Sicherheitsereignisse, übrige Doku; 2b trägt `Closes #715`.

Branch `feat/715-storage-domain`, gestapelt auf PR 1 (#751, `feat/715-storage-format`, Commit `c02970cd`). PR 2a trägt `Refs #715` und `Refs #120`, **nicht** `Closes`.

**Nutzen:** Nach 2a liegen alle Regeln der Domäne von S1 als reines Dart mit Tests vor: Manifest-Codec v1 mit Strukturregeln, Replay-Abwehr `ManifestGuard`, Anzeigeregeln, Operationen mit Prüfreihenfolge, Rechte, Schlüsselring, Kontingent, Regel unter 14 und Pfade. 2b baut den Writer darauf. Für Nutzer bleibt alles unsichtbar: `StorageFlags.enabled = false`, nichts ist verdrahtet.

**Grundlage (maßgeblich):**
- `build/qg-input/pr2-vorlage/requirements.md`: vom Herausgeber freigegebene Anforderung v1 für PR 2, mit AC-035 bis AC-095 (im Folgenden „Vorlage“). Die AC von 2a sind daraus möglichst wörtlich und mit denselben Nummern übernommen; Änderungen nennt der Abschnitt „Abweichungen von der Vorlage“.
- `build/qg-input/issue715_loesung.md`: Fassung 4 (Teile 1 bis 4 vom 11.12.2026, Entscheidung F12, Nachtrag vom 11.12.2026, Hinweise der Prüfer, Iteration 4) und Fassung 5 vom 13.12.2026 mit Ersetzungstabelle; die Hinweise der Prüfer (Iteration 5) sind als Festlegungen verbindlich.
- `build/qg-input/issue715.md`, `build/qg-input/pr751_pr1.md` (Abschnitt „Vormerkungen für PR 2“).
- `build/qg-input/pr2-vorlage/design.md` (Entwurf des abgebrochenen Runs) nur zur Orientierung, nicht verbindlich. Ausnahme: Für die Bereichsbindung des `StorageKeyRing` verweist der Auftrag ausdrücklich auf den Entwurf; dort ist er maßgeblich (A-06).
- `build/qg-input/pr2b/` gehört zu 2b und dient hier nur der Abgrenzung.

**Bereits entschieden (Herausgeber, 13.12.2026, aus PR 1):**
- Q-03 (PR 1), beantwortet (Herausgeber, 13.12.2026): `StorageFlags.enabled = false` in `lib/domain/storage/storage_flags.dart` und ein Test darauf kommen mit PR 2; in der Teilung mit 2a (AC-035).
- Q-07 (PR 1), beantwortet (Herausgeber, 13.12.2026): PR 2 zieht die Überschrift von E-74 und die Statuszeile der Feature-Beschreibung nach; in der Teilung mit 2b (AC 087 (2b), AC 090 (2b)).
- F12 und F13 bis F17 gelten. F2 bis F11 gelten als Standardannahmen.
- `storage_area.dart` liegt in schlanker Form vor (D-4 von PR 1); 2a baut darauf auf.

**Bestätigt (Herausgeber, 14.12.2026), gilt für 2a weiter:**
- Die benannten Abweichungen D-1 bis D-5 und die Konkretisierungen K-1 bis K-8 der Vorlage. Für 2a gelten D-1 (in der Fassung für 2a, siehe unten), D-2, D-4 und D-5 (je soweit 2a), K-2, K-3, K-4, K-7 (Domänenteil) und K-8. D-3, K-1, K-5 und K-6 gehören zu 2b.
- A-05: Die Abweichungen von STD-CODE-04 und STD-CODE-06 aus PR 1 gelten auch für die neuen Typen.
- Die Fragen Q-01 bis Q-05 der Vorlage sind beantwortet (Abschnitt „Offene Fragen“).

**Kein Fix:** neues Feature, keine Root Cause. **Ist-Stand** auf `c02970cd` (= aktueller `HEAD`), am Code geprüft:
- `lib/domain/storage/` enthält nur `fnx_format.dart`, `storage_format_v1.dart`, `storage_names.dart` und `storage_area.dart`. Zeile 4 von `storage_area.dart` lautet: „Die übrigen Teile der Bereichsdomäne (z. B. der Schlüsselring) folgen im zweiten Teil von #715 S1.“ Z. 11–12: „Kein `==` und kein eigenes `toString()`: Kein Aufrufer im Speicherformat v1 braucht sie.“
- `lib/data/storage/` enthält nur `storage_crypto.dart` (mit `StorageKeyLookup`, `openManifest(keyFor: …)`).
- Es gibt weder `StorageFlags`, `StorageItem`, Codec, `ManifestGuard`, `ManifestView`, `StorageTree`, `ManifestOps`, `StorageKeyRing`, `StorageQuota`, Regel unter 14 noch `StoragePaths`. `lib/domain/permissions.dart` hat keine Speicherrechte.
- Im Arbeitsbaum liegen **nicht verfolgte** Domänentests aus dem abgebrochenen Run: `test/domain/storage/manifest_codec_test.dart`, `manifest_ops_test.dart`, `manifest_view_test.dart`, `privacy_rule_test.dart`, `storage_key_ring_test.dart`, `storage_paths_test.dart`, `storage_permissions_test.dart`, `storage_quota_test.dart` und `test/fixtures/storage/storage_items.dart`. Sie sind Entwurfsstand; maßgeblich sind die AC dieser Anforderung. Ein AC-046-Test und Tests zu AC-035 bis AC-037 fehlen darin.
- `test/architecture_storage_test.dart` Z. 9: „die Prüfung `StorageFlags.enabled == false` kommt mit PR 2 (Q-03)“.
- `test/docs/storage_format_docs_test.dart`:
  - AC 026 (PR 1) vergleicht die Überschrift von E-74 zeichengleich mit dem Literal `_e74Heading` („geplant, nicht umgesetzt“) und verlangt, dass der Abschnitt E-74 nicht „Bestätigung durch den Herausgeber bei der Freigabe offen“ enthält;
  - AC 027 (PR 1) verlangt Begriffe in `docs/ARCHITEKTUR.md`;
  - AC 029 (PR 1) verlangt genau eine Zeile `| #715` im Codetestplan (mit `--platform chrome`, `--wasm`, den drei browserfähigen Testdateien von PR 1, `Firefox`, `Safari`) und eine Stand-Zeile mit `2026-12-13` und `#715`.
- `docs/NEXTCLOUD_FAMILIENSPEICHER.md` („FS“):
  - §5.1 „Zusatzdaten“ (FS:115-116) und §5.2 „Kopf“ (FS:129) widersprechen 5.6;
  - §5.5:158 nennt `SharedStorageItem`/`PrivateStorageItem`;
  - Tabelle 5.6.6, Zeile `create` (FS:366): nur „`enc ≠ sealedLength(size)` → `invalid:enc`“, ohne den Fall `size` außerhalb 0 bis 2^40 (K-7);
  - Tabelle 5.6.6, Zeile `replace` (FS:368): nur „fehlt oder gelöscht → `notFound`“, ohne den Fall Ordner (Q-01 (d));
  - §6:513-515 widerspricht 5.5 (Fassung 4, Abschnitt 1, Punkt 9);
  - §7:533-534 nennt veraltete Signaturen;
  - §9, §10 und §11 sind nicht nach Fassung 4, Abschnitt 13, gefasst; §10:582-583: „verwaiste Blobs (ohne Manifest-Eintrag, älter als 24 h) räumt ein Moderator-Gerät auf“.
- `docs/ENTSCHEIDUNGEN.md`: Überschrift von E-74 (:472) mit „geplant, nicht umgesetzt“; Nachtrag PR 1 (:484-496), darin die benannten Abweichungen mit „(Bestätigung durch den Herausgeber erbeten)“ (:496).
- `docs/ARCHITEKTUR.md` Z. 13: Baum `domain/storage/` nennt nur `FnxFormat, StorageFormatV1, StorageNames, StorageArea`.
- `User E2E Test/Codetestplan_Offene_Issues.md`: Zeile #715 (Z. 77) „#715 Familienspeicher S1, PR 1 von 2 (Format v1, StorageCrypto)“ mit der Lücke „Teile von PR 2: …“ und „Replay derselben Epoche (R14, Abwehr in PR 2)“; Stand-Zeile (Z. 3) beginnt mit „Stand: 2026-12-13 (Eintrag #715)“.

**Betroffene Komponenten:**
- neu: neun Dateien unter `lib/domain/storage/`;
- geändert: `lib/domain/permissions.dart`, `lib/domain/storage/storage_area.dart` (nur Kommentar), `test/architecture_storage_test.dart` (D-1 in der Fassung für 2a);
- Tests: acht Domänentests, Fixture, Doku-Test, Laufzeitmessung;
- Doku: FS (§5.1, §5.2, §5.5, 5.6.6-Tabelle, §6, §7, §9, §10, §11), E-74 (nur neuer Nachtrag), Codetestplan, `docs/ARCHITEKTUR.md`.

## Umfang

- **In Scope (2a):**
  - **Domäne (`lib/domain/storage/`, reines Dart):**
    - `storage_flags.dart`: Schalter (Fassung 4, 5.7).
    - `storage_item.dart`: Eintrag und Strukturprüfung (4.5, 5.1).
    - `manifest_codec.dart`: Codec v1, Fehlerarten des Codecs, `ManifestGuard` und der gesehene Stand `(epoch, rev, sha256)` (4.5).
    - `manifest_view.dart`: Anzeigeregeln und `StorageTree.depthOf` (4.5, K-8).
    - `manifest_ops.dart`: Operationen, `WriteContext` und Ergebnisse (4.6, K-7).
    - `storage_key_ring.dart`: Epochen (5.2; zur Bereichsbindung siehe A-06).
    - `storage_quota.dart`: Kontingent (5.3).
    - `privacy_rule.dart`: Regel unter 14 (5.5).
    - `storage_paths.dart`: `root` und Pfadbauer (5.6).
    - `storage_area.dart` aus PR 1 wird nur ergänzt, wo der Entwurf es braucht und benennt; dazu darf die Kommentarzeile 4 nachgezogen werden, bei einem neuen `==` auch der Kommentar in Z. 11–12 (AC-085).
  - **Rechte:** `lib/domain/permissions.dart` mit den Regeln aus 5.4.
  - **Vormerkungen aus PR 1, die in 2a fallen**, als AC: Architekturregel gegen `random:` im Produktivcode (AC-036); Replay älterer Manifeste über `ManifestGuard` abwehren, soweit Domäne (AC-043); FS §5.1 und §5.2 an 5.6 angleichen (AC-088).
  - **Tests:**
    - die Lösungs-AC S1-AC2 (Operationen, rein), S1-AC3 (Rechte), S1-AC4 (Kontingent, rein), S1-AC6, S1-AC11 und S1-AC12;
    - Codec- und Anzeigeteile von S1-AC8;
    - Schalter und `random:`-Regel aus S1-AC7;
    - die browserfähigen Grenzfälle aus Festlegung 3: Codec-Fall `enc` mit `size` ab 2^32 und `storage_quota_test` mit 4 GB und 1024 GB;
    - jede neue Testdatei ohne `dart:io`, Isolate und `@TestOn` läuft zusätzlich mit `flutter test --platform chrome` und `--platform chrome --wasm` (Pflicht-Nachweis 4; Ausnahmen nur nach D-5).
  - **Doku:**
    - FS: §5.1 „Zusatzdaten“, §5.2 „Kopf“ (AC-088), §5.5, §6, §7, §9, §10, §11 (AC-089, Domänenteil), die Zeilen `create` und `replace` der Tabelle 5.6.6 (AC-096);
    - E-74: ein eigener Nachtrag „S1, PR 2a“ (AC-097); Überschrift und Nachtrag von PR 1 bleiben unverändert;
    - Zeile #715 im Codetestplan mit Stand 2a (AC-092);
    - `docs/ARCHITEKTUR.md`: Baum bei `domain/storage/` (AC-095, Domänenteil);
    - PR-Text mit `Refs #715`, `Refs #120`, gestapelt auf #751 (AC-093).
- **Außerhalb des Umfangs, folgt in 2b:**
  - AC 063 bis AC 084 (2b) und AC 094 (2b): `StorageRemote`, `FakeNextcloud`, `ManifestWriter` (einschließlich Selbstprüfung und Testnaht nach K-6), `BlobUploader`, Löschen nach `conflict` (K-1), Sicherheitsereignisse und Protokoll (K-5), Download-Puffer (D-3), Importprüfung von `storage_remote.dart` (AC 063 (2b)) und Uhrprüfung des Fakes (AC 067 (2b)) im Architekturtest.
  - Der Befund aus der letzten Runde zur Testnaht der Selbstprüfung (`lastSeen: null`).
  - Der Writer-Teil von AC-046 (Lesen und genau ein PUT gegen den Fake).
  - Der Writer-Teil von AC-086: Writer-Runde mit 10 000 Einträgen samt Speicherbudget (höchstens 10 × Klartextgröße, bestätigt am 14.12.2026), große Writer-Runde nahe 16 MiB.
  - AC 087 (2b) (Statuszeile der FS, Intro von 5.6, letzter Punkt von 5.6.6 und 5.6.8 „Grenze“ mit dem Verweis auf „den zweiten Teil“). 2a lässt diese Stellen unverändert.
  - Aus AC-089 die Abschnitte §8 (`iv` entfällt) und §12 (`StorageRemote`, `ManifestWriter`, `BlobUploader`, `FakeNextcloud`).
  - Weitere Abgleiche der FS, die der Datenteil braucht (z. B. 5.6.5 „Größe“ und Löschmarken in der Anzeige, 5.6.6 `CreateFolder`/`CreateFile` und Signatur des Uploaders), soweit 2b sie festlegt.
  - AC 090 (2b): Überschrift von E-74 nach Q-07 von PR 1, die drei Zeitangaben im Nachtrag von PR 1, Nachtrag PR 2; damit auch der D-1-Teil für `test/docs/storage_format_docs_test.dart` (Literal `_e74Heading`, Testname und `reason` von AC 026 (PR 1)).
  - AC 091 (2b) (`docs/OFFEN.md`).
  - Aus AC-095 die Teile `data/storage/` und der Satz zu `test/support/fake_nextcloud.dart`.
  - Der Abschluss des Codetestplans (Zeile #715 mit allen Testdateien von PR 2, Container und Umgebungsfehler der Selbstprüfung).
  - `Closes #715` und die vollständige Liste der Vormerkungen für S2 bis S5.
- **Out of Scope (S2 bis S5 oder Governance, unverändert aus der Vorlage):**
  - Verdrahtung in `AppServices`, Oberfläche, l10n, Nutzertexte; jeder Import der Speicherschicht aus `lib/app`, `lib/features` und `lib/ui` (AC 022 (f) (PR 1) bleibt).
  - Ereignis-Codecs `storage_config`, `storage_credential`, `storage_key`, `storage_item`, `member_privacy` (S2, S3).
  - SSSS-Ablage des Rings und Annahmeregeln (F4), dauerhaftes Speichern von `lastSeen` (S2).
  - Private Abläufe, Ableitung von `privateAreaUsed`, Übergang mit 14 (S3).
  - Epochenwechsel und Rotation im Ablauf, Aufräumen verwaister Blobs und von Löschmarken, Wiederherstellung aus Versionen (S4).
  - Anhänge im Kontingent (S5).
  - Ein Chrome-Job in der CI (Governance; die Chrome-Läufe sind lokale Pflicht-Nachweise).
  - Gesperrt sind Änderungen an `pubspec.*`, `tool/`, `.github/workflows/`, `test/architecture_test.dart`, `lib/domain/attachment_policy.dart` und `docs/qg-auftraege-*.md`.
  - Keine neue Abhängigkeit.
  - Release, Merge, `tool/e2e.sh`.
  - Vermerke in #716, #563, #664, #684 (Aufgabe von Orchestrator bzw. Herausgeber).
- Der Umfang bleibt im Verhältnis zum Ticket. Zusätzliche Anforderungen aus der Analyse (Nebenwirkungen, Randfälle) gehören als offene Frage Q-xx oder als Out of Scope in die Anforderung, nicht als weitere Abnahmekriterien.

**Vormerkungen mit Domänenbezug (nicht umsetzen; im PR-Text von 2a kurz genannt, AC-093; die vollständige Liste bringt 2b):**
- **S2:** Rechte und Besitzanzeige nur auf bestätigte Einträge (`storage_item`) stützen; `areaOwner`, `actor`, `actorIsJoined` und `actorIsModerator` nur aus bestätigtem Mitgliedszustand; Annahmeregeln für den Schlüsselring (F4); Sicherheitsanforderung mit Test: Ring an den Bereich binden (Ring und Writer je Bereich gemeinsam erzeugen, Bereich am Ring geprüft; A-06).
- **S3:** `privateAreaUsed` liefern; den angenommenen Zustand der Regel unter 14 speichern, statt den Verlauf neu auszuwerten; Einträge im privaten Bereich unter 14 nur mit `owner` = Kind als nutzbar annehmen.
- **S4:** Löschmarken aufräumen (Bedingung für die Freigabe); mit `rev = 2^52` ist der Bereich gesperrt, bis wiederhergestellt wird; Mindestepoche aus `storage_key`.
- **S5:** Anhänge zählen ins Kontingent.

**Benannte Abweichungen von der Lösung, soweit 2a (D-x; bestätigt, Herausgeber, 14.12.2026):**
- **D-1 (Fassung für 2a) – Eine Testdatei aus PR 1 wird ergänzt, nicht abgeschwächt.** In 2a ändert sich unter den Testdateien aus PR 1 nur `test/architecture_storage_test.dart`:
  - Der Kommentar zu Q-03 (Z. 9, „die Prüfung `StorageFlags.enabled == false` kommt mit PR 2 (Q-03)“) und, wo nötig, weitere Kommentarzeilen werden auf den Stand von 2a nachgezogen.
  - Neue Tests für AC-035 bis AC-037 kommen dazu.
  - Keine Zeile mit `test(`, `expect(` oder einer Erwartung entfällt oder ändert sich.
  - `test/docs/storage_format_docs_test.dart` bleibt in 2a unverändert, weil die Überschrift von E-74 in 2a gleich bleibt; seine Anpassung (Literal `_e74Heading`, Testname und `reason` von AC 026 (PR 1)) folgt mit 2b (AC 090 (2b)).
- **D-2 – Keine Änderung an `User E2E Test/Checkliste_Geraetenachtests.md`.** 2a ist reines Dart ohne Native Asset und ohne sichtbare Wirkung; ein neuer Gerätenachtest entsteht nicht.
- **D-4 (soweit 2a) – Zusätzliche Testdateien, keine Abweichung im Verhalten:** `test/docs/storage_domain_docs_test.dart` für die Doku-AC von 2a (STD-TEST-01, Muster wie bei PR 1) und die Laufzeitmessung `test/data/storage/manifest_benchmark_test.dart` (AC-086, Domänenteil; STD-PERF-01, STD-TEST-07). Ort wie in der Vorlage, damit 2b dieselbe Datei um die Writer-Runden ergänzt.
- **D-5 (soweit 2a) – Ausnahmen von den Chrome-Läufen.** Pflicht ist der Lauf in Chrome (DDC) und Chrome (Wasm) für **jede** neue Testdatei von 2a. Ausgenommen sind nur:
  - `test/architecture_storage_test.dart`: liest Quelldateien über `dart:io` (AC-035 bis AC-037);
  - `test/docs/storage_domain_docs_test.dart` und `test/docs/storage_format_docs_test.dart`: lesen Dokumente über `dart:io`;
  - `test/data/storage/manifest_benchmark_test.dart` (`@TestOn('vm')`): misst Zeiten auf der VM (AC-086); Browserwerte wären kein Maß für das VM-Budget.
  - Jede weitere Ausnahme braucht ein eigenes D-x im Entwurf mit Begründung. Ein `skip`, `@TestOn` oder `onPlatform`-Ausschluss für den Browser in einer anderen Datei ist ohne D-x nicht zulässig.
  - Fälle mit 10 000 Einträgen bzw. Ordnern (z. B. AC-039, AC-042, AC-044, AC-045, AC-047) dürfen ein höheres `timeout` bekommen (gleiche Erwartungen); der Entwurf benennt sie.

**Benannte Konkretisierungen, soweit 2a (K-x; bestätigt, Herausgeber, 14.12.2026), Wortlaut aus der Vorlage:**
- **K-2 – Regel gegen `random:` (AC-036).** Unter `lib/` übergibt kein Aufruf einen `random:`, und außerhalb von `storage_crypto.dart` implementiert oder erweitert keine Klasse `StorageRandom`.
- **K-3 – Zahlregel im Codec für `ts` (AC-041).** `1e3` liegt für `ts` unter der Untergrenze 946 684 800 000. Für `ts` gelten deshalb die Gleitkommaformen `946684800000.0` und `9.466848e11`.
- **K-4 – Regel unter 14, „benutzter Bereich“ (AC-060).** `privateAreaUsed` ist in S1 ein Eingabewert, den S3 ableitet. Die drei Fälle aus Fassung 4, Abschnitt 8 („nur Löschmarken“, „leeres Manifest“, „nur PSK-Epoche“) werden in S1 als `privateAreaUsed = true` geprüft, je als eigener Testfall mit dem Fall im Namen.
- **K-7 (Domänenteil) – Formverstöße in den Eingaben von `create`, `rename`, `replace`, `delete` (AC-047, AC-049):**
  - `ManifestOps.apply` wirft bei keinem Formverstoß eine Ausnahme.
  - `size` < 0 oder > 1 099 511 627 776 ergibt bei `create` und `replace` `invalid:enc`, an der Stelle von `invalid:enc` in der Reihenfolge. `FnxFormat.sealedLength` wird dann nicht aufgerufen bzw. sein `ArgumentError` nicht nach außen gegeben.
  - Die übrigen Formverstöße fallen dort auf, wo die Tabelle sie natürlich erfasst: `parent` nicht `""` und nicht 32 hex → `notFound`; `id` nicht 32 hex bei `rename`/`replace`/`delete` → `notFound`; `expectedBlob` ungleich dem aktuellen `blob` → `conflict`; `mime` ≠ `writeRules.type(name)` → `invalid:type`.
  - Was die Tabelle nicht erfasst (`id` nicht 32 hex bei `create`; `blob` nicht 32 hex; `key` nicht 43 Zeichen base64url; `sha256` nicht 64 hex; `mime`-Form unter erweiterten `WriteRules`; `actor` keine Matrix-ID nach 4.5), ergibt in `apply` das Ergebnis nach der Tabelle. Abgewehrt wird es durch die Selbstprüfung des Writers (AC 073 (2b)). Das Dart-Doc von `ManifestOps.apply` nennt diese Grenze.
  - `now` außerhalb 946 684 800 000 bis 4 102 444 800 000 prüft `apply` nicht (der Writer lehnt ihn in 2b vorher ab, AC 072 (2b)); ein direkter Aufruf von `apply` ergibt das Ergebnis nach der Tabelle, ohne Ausnahme.
  - `create` hat getrennte Signaturen für Ordner und Datei, z. B. `CreateFolder(id, parent, name)` und `CreateFile(id, parent, name, mime, size, enc, blob, key, sha256)`. Bei der Datei sind alle sechs Dateifelder Pflicht und nicht nullbar; der Ordner hat keine Dateifelder; `kind` folgt aus der Signatur. Namen und Form legt der Entwurf fest; die Signaturen prüft das Code-Review.
- **K-8 – `StorageTree.depthOf` ohne Schrittgrenze, mit linearem Aufwand (AC-044, AC-045, AC-047, AC-086; STD-PERF-02, TB1):** unverändert aus der Vorlage:
  - Tiefe = 1 + Anzahl der lebenden Ordner-Vorfahren, ohne Obergrenze; ein Eintrag an der Wurzel (`parent` = `""`) hat Tiefe 1.
  - Eine kaputte Kette ergibt „keine Tiefe“ (`null` o. ä.; Darstellung nach Entwurf): Ein Vorfahr fehlt, ist gelöscht, ist eine Datei, oder die Kette führt in einen Zyklus, unabhängig von Kettenlänge und Zyklusgröße. Einen dritten Wert (etwa „zu tief“) gibt es nicht.
  - Anzeige: Lebende Einträge ohne Tiefe oder mit Tiefe über 16 stehen an der Wurzel; Löschmarken zeigt `ManifestView` nicht (Q-05 der Vorlage). `create`: Elternteil ohne Tiefe → `notFound`; neuer Eintrag mit Tiefe über 16 → `invalid:depth`. `rename`, `replace` und `delete` prüfen keine Tiefe.
  - **Je Manifest (`ManifestView`):** Tiefen aller Einträge einmal je Manifest, mit Cache und Zykluserkennung; jeder Eintrag höchstens einmal, insgesamt O(n) Nachschläge über `Map`; ohne Stapelüberlauf auch bei 10 000 Ordnern, in VM, Chrome (DDC) und Chrome (Wasm).
  - **Einzeln (Tiefenprüfung bei `create`):** `depthOf(parent)` geht den Weg einmal ungekürzt, mit Zykluserkennung über die besuchten `id` dieses Aufrufs: O(Tiefe), höchstens n Nachschläge.
  - Beide Berechnungen beruhen auf derselben Definition in `StorageTree` und liefern dasselbe Ergebnis (AC-045). FS 5.6.5 braucht deshalb keinen Nachzug.

## Abnahmekriterien

Begriffe und Werte:
- „V“ sind die Vektoreingaben aus PR 1 (FS 5.6.9): Familie `00112233445566778899aabbccddeeff`, Person `ffeeddccbbaa99887766554433221100`.
- Matrix-IDs in Beispielen: `@mod:x` (beigetretener Moderator), `@mem:x` (beigetretenes Mitglied), `@kid:x` (Person des privaten Bereichs).
- Unsichtbare Zeichen stehen in dieser Datei nie als Zeichen, sondern als Code-Punkt (U+200B) bzw. als Dart-Ausdruck (`String.fromCharCode(0x200B)`).
- Fehlerarten des Codecs: `invalid`, `unsupportedVersion`, `contextMismatch`, `tooLarge`.
- Ergebnisse der Operationen: `ok`, `alreadyDone`, `exists`, `notFound`, `denied`, `conflict`, `notEmpty`, `invalid:depth`, `invalid:name`, `invalid:type`, `invalid:enc`, `limit:entries`.
- „Tiefe“ und „keine Tiefe“ nach K-8.
- Die genaue Darstellung (Enum, sealed class, Zeichenkette) legt der Entwurf fest. Tests prüfen genau die genannte Art.
- Verweise auf AC von 2b (AC 069 (2b), AC 070 (2b), AC 072 (2b), AC 073 (2b), AC 094 (2b)) sind nur Erläuterung; in 2a wird nichts davon geprüft.

Jeder Testname enthält die AC-ID und, wo vorhanden, die S1-AC-ID der Lösung (STD-TEST-01). Ausnahme nach Q-05 von PR 1, für PR 2 bestätigt in Q-04 der Vorlage (Herausgeber, 14.12.2026): AC-085 und AC-093 werden mit Befehl und Ausgabe bzw. Durchsicht belegt.

### Schalter und Architektur (S1-AC7, Rest)

- **AC-035** – Schalter `StorageFlags.enabled = false` (Q-03 von PR 1)
  - **Gegeben:** `lib/domain/storage/storage_flags.dart`.
  - **Wenn:** `test/architecture_storage_test.dart` läuft.
  - **Dann:**
    - Die Datei enthält die Klasse `StorageFlags` nach dem Muster von `ContactFlags`: privater Konstruktor, `static const bool enabled = false;`, Dart-Doc mit der Freigabe-Bedingung aus 5.7 in der Fassung der Ersetzungstabelle. Diese lautet: S2 bis S5 erledigt, Löschmarken aufgeräumt (S4), Vektoren im Chrome-Release-Build (dart2js `-O4`), in Firefox, in Safari und auf Geräten.
    - Ein Test mit AC-035 im Namen prüft `StorageFlags.enabled == false`.
    - Ein Test mit AC-035 im Namen liest die Datei und prüft, dass die Zeilen mit `///` zusammen jeden dieser Begriffe enthalten: `S2`, `S5`, `S4`, `Löschmarken`, `-O4`, `Firefox`, `Safari`, `Geräte`. Die Vollständigkeit des Satzes prüft das Code-Review.
    - AC 022 (f) (PR 1) bleibt grün.
  - **Nachweis:** `test/architecture_storage_test.dart`.

- **AC-036** – Kein `random:` und kein eigenes `StorageRandom` im Produktivcode (Vormerkung PR 1, K-2)
  - **Gegeben:** alle `*.dart` unter `lib/`, ohne Kommentare (`stripComments` aus PR 1). Zeichenketten bleiben stehen und werden mitgeprüft (konservativ wie Regel (a) von AC 022 (PR 1)).
  - **Wenn:** der Architekturtest läuft.
  - **Dann:**
    - Kein Aufruf unter `lib/` übergibt ein benanntes Argument `random:`. Erlaubt ist nur die Deklaration des Parameters (`StorageRandom? random`) in `lib/data/storage/`.
    - Auch eine Zeichenkette außerhalb eines Kommentars, die `random:` enthält, wird gemeldet (z. B. `const s = 'random: x';`). Unter `lib/` steht `random:` deshalb in keiner Zeichenkette.
    - Unter `lib/` steht `implements StorageRandom` oder `extends StorageRandom` nur in `lib/data/storage/storage_crypto.dart` (`_SecureStorageRandom`).
    - Ein Selbsttest des Musters:
      - meldet `StorageCrypto(random: r)`, `BlobUploader(remote: x, random: r)`, `f(random:r)`, `class W implements StorageRandom {}` und `const s = 'random: ';` (Zeichenkette außerhalb eines Kommentars);
      - meldet nicht `StorageCrypto()`, `{StorageRandom? random}`, `final StorageRandom random;`, `// StorageCrypto(random: r)` und `/// Beispiel: 'random: '` (Zeichenkette in einem Kommentar).
    - Der Selbsttest arbeitet auf Zeichenketten; dass es `BlobUploader` in 2a noch nicht gibt, ändert daran nichts.
  - **Nachweis:** `test/architecture_storage_test.dart`.

- **AC-037** – Bestehende Regeln gelten auch für die neuen Dateien (Fassung für 2a)
  - **Gegeben:** die neuen Dateien unter `lib/domain/storage/` und die geänderte `lib/domain/permissions.dart`.
  - **Wenn:** AC 022 (a) bis (g) (PR 1) und AC 023 (PR 1) laufen, unverändert aus PR 1.
  - **Dann:**
    - Alle Regeln sind grün.
    - Positivprobe: Die Liste der geprüften Dateien enthält `manifest_codec.dart`, `manifest_ops.dart` und `storage_quota.dart`. (Die Dateien der Datenschicht ergänzt 2b.)
    - Insbesondere steht `package:webcrypto` nur in `storage_crypto.dart`, und `lib/data/storage` enthält keinen Import von `package:flutter/`.
    - `lib/domain/permissions.dart` importiert weder `data/storage` noch `package:webcrypto`; der Bestandstest „Domäne ist reines Dart“ bleibt grün.
  - **Nachweis:** `test/architecture_storage_test.dart` (Positivprobe als eigener Test mit AC-037).

### Manifest: Eintrag, Codec, Wächter, Anzeige (S1-AC8, Rest)

- **AC-038** – Codec v1: Rundlauf, Feldsätze, Ganzzahl-Token
  - **Gegeben:** ein Manifest `{v:1, family: F aus V, area: "shared", epoch: 3, rev: 17}` mit vier Einträgen:
    - lebender Ordner;
    - lebende Datei mit allen Feldern;
    - Löschmarke einer Datei, mit `blob`;
    - Löschmarke eines Ordners.
  - **Wenn:** kodiert und mit dem Kontext (F, `shared`, Kopf-Epoche 3) wieder dekodiert wird.
  - **Dann:**
    - Das Ergebnis ist gleich der Eingabe.
    - Die Feldsätze sind genau:
      - Löschmarke: `id, kind, v, del, owner, by, created, ts, parent`, bei Dateien dazu `blob`;
      - lebender Ordner: dieselben plus `name`;
      - lebende Datei: dazu `mime, size, enc, blob, key, sha256`.
    - Ein Manifest mit `"v":1.0` und `"rev":1e3` wird dekodiert und neu kodiert als `"v":1` bzw. `"rev":1000`. Kein Zahl-Token der Ausgabe enthält `.`, `e` oder `E`.
    - Die Ausgabe ist gültiges UTF-8-JSON mit einem Objekt auf oberster Ebene.
  - **Nachweis:** `test/domain/storage/manifest_codec_test.dart`.

- **AC-039** – Codec v1: Fehler auf oberster Ebene (Tabelle 4.5)
  - **Gegeben:** Kontext F, `shared`, Kopf-Epoche 3.
  - **Wenn:** dekodiert wird.
  - **Dann:** genau diese Fehlerart bzw. Annahme, je Zelle ein Testfall:

    | Eingabe | Fehlerart |
    |---|---|
    | Bytes `ff fe`; `{`; `[]`; `"x"`; `{}` (ohne `v`); `{"v":"1", …}`; `{"v":null, …}`; `{"v":true, …}` | `invalid` |
    | `{"v":2, …}`; `{"v":0, …}`; `{"v":-1, …}`; `{"v":2}` ohne weitere Felder | `unsupportedVersion` |
    | gültiges Manifest plus Feld `"x":1` oben | `invalid` |
    | `family`, `area`, `epoch` bzw. `entries` fehlt | `invalid` |
    | `family` bzw. `area` keine Zeichenkette (`1`, `null`) | `invalid` |
    | `epoch` keine Ganzzahl nach der Zahlregel (`"3"`, `3.5`) oder außerhalb 1 bis 2 147 483 647 (`0`, `2147483648`) | `invalid` |
    | `entries` kein Array (`{}`, `"x"`, `null`); ein Element von `entries` kein Objekt (`[1]`, `[null]`, `[[]]`) | `invalid` |
    | `family` ≠ F; `area` = `private:<p>` statt `shared`; `epoch` = 4 bzw. 2 147 483 647 bei Kopf-Epoche 3 | `contextMismatch` |
    | `epoch` = `3.0` | angenommen (Zahlregel) |
    | `rev` 0; `rev` 4 503 599 627 370 497; `rev` `1.5`; `rev` `"17"`; `rev` fehlt | `invalid` |
    | `rev` 1 | angenommen |
    | `entries` = `[]` | angenommen (leeres Manifest) |
    | 10 001 Einträge (10 000 bestehen) | `tooLarge` |
    | zwei Einträge mit gleicher `id`; ein Eintrag verletzt eine Strukturregel | `invalid` |

  - `contextMismatch` gilt nur, wenn das Feld vorhanden ist, den richtigen Typ hat (`family`, `area`: Zeichenkette; `epoch`: Ganzzahl nach der Zahlregel im Bereich 1 bis 2 147 483 647, wie die Epochen des Rings in AC-056) und im Wert abweicht. Sonst gilt `invalid`.
  - `v` wird vor allen übrigen Feldern geprüft, weil eine andere Version eine andere Struktur haben darf (4.5: „`v` ist eine Ganzzahl ≠ 1 → `unsupportedVersion`“). Jeder übrige Fall weicht in genau einem Punkt von einem gültigen Manifest ab; die Reihenfolge der übrigen Prüfungen bei mehreren Verstößen legt der Entwurf fest.
  - **Nachweis:** `manifest_codec_test.dart`.

- **AC-040** – Strukturregeln je Eintrag mit Grenzwerten (Tabelle 4.5)
  - **Gegeben:** ein sonst gültiges Manifest mit genau einem veränderten Eintrag.
  - **Wenn:** dekodiert wird.
  - **Dann gilt für die Grenzwerte:**
    - angenommen: `name` mit 1 und 100 UTF-16-Einheiten, `owner` und `by` je mit 3 und 255 Einheiten, `ts` und `created` je 946 684 800 000 und 4 102 444 800 000, `v` 1 und 2 147 483 647, `size` 0 und 1 099 511 627 776 (mit passendem `enc`), `mime` mit 1 und 127 Zeichen, `rev` 4 503 599 627 370 496;
    - `invalid`: `name` mit 0 und 101 Einheiten, `owner` und `by` je mit 2 und 256 Einheiten, `ts` und `created` je 946 684 799 999 und 4 102 444 800 001, `v` 0 und 2 147 483 648, `size` −1 und 1 099 511 627 777, `mime` mit 0 Zeichen (`""`).
  - **Dann gilt für die Formen:** Jede dieser Verletzungen ergibt `invalid` für das ganze Manifest:
    - `id` mit 31 bzw. 33 Zeichen, mit Großbuchstaben bzw. mit `g`;
    - `kind` = `"link"`; `del` = `0`;
    - `owner` bzw. `by` ohne `@` bzw. ohne `:`;
    - `parent` = eigene `id`; `parent` mit 31 bzw. 33 Zeichen bzw. mit Großbuchstaben;
    - `mime` mit Großbuchstaben bzw. 128 Zeichen;
    - `enc` = `sealedLength + 1` bzw. `sealedLength − 1`;
    - `blob` mit 31 bzw. 33 Zeichen bzw. mit Großbuchstaben;
    - `key` mit 42 bzw. 44 Zeichen bzw. mit `+`;
    - `sha256` mit Großbuchstaben bzw. 63 bzw. 65 Zeichen;
    - fehlendes Pflichtfeld: jedes Feld jedes der drei Feldsätze einzeln weggelassen, je ein Testfall (dazu gehört die Löschmarke einer Datei ohne `blob`);
    - unbekanntes Feld `"x"` im Eintrag;
    - ein Feld außerhalb des Feldsatzes, z. B. `name` in einer Löschmarke, `blob` in einem lebenden Ordner bzw. in der Löschmarke eines Ordners, `key` in der Löschmarke einer Datei.
  - **Dann gilt für den JSON-Typ:** Jedes Feld mit falschem JSON-Typ ergibt `invalid`, je Feld ein Testfall:
    - Zeichenkettenfelder (`id`, `kind`, `owner`, `by`, `parent`, `name`, `mime`, `blob`, `key`, `sha256`) mit der Zahl `1` und mit `null`;
    - Zahlfelder (`v`, `created`, `ts`, `size`, `enc`) mit einer Zeichenkette (z. B. `"1"`) und mit `null`; Bruchwerte regelt AC-041;
    - `del` mit `0`, mit `"false"` und mit `null`.
  - **Nachweis:** `manifest_codec_test.dart`.

- **AC-041** – Zahlregel im Codec und Grenzfälle ab 2^32, browserfähig (Festlegung 3, K-3)
  - **Gegeben:** Einträge mit Gleitkomma-Token und großen Längen.
  - **Wenn:** dekodiert wird.
  - **Dann:**
    - angenommen und als Ganzzahl dekodiert: `v` = `1.0`, `rev` = `1e3`, `ts` = `946684800000.0` und `9.466848e11`, `created` = `946684800000.0` und `9.466848e11`;
    - `invalid`: `v` = `1.5` und `v` = `"1"`, je auf Manifest-Ebene (oberstes `v`) und auf Eintragsebene (`v` eines Eintrags), je ein Testfall; dazu `ts` = `"946684800000"`, `created` = `"946684800000"`, `ts` = `946684800000.5`, `created` = `946684800000.5` und `size` = `0.5`.
    - Datei mit `size` 4 294 967 296 und `enc` 4 296 015 900 wird angenommen, mit `enc` 4 296 015 901 nicht (`invalid`).
    - Datei mit `size` 1 099 511 627 776 und `enc` 1 099 780 063 260 wird angenommen; `size` 1 099 511 627 777 ergibt `invalid`.
    - Die Testfälle dieses AC stehen in einer Datei ohne `dart:io`, ohne Isolate und ohne `@TestOn`. Sie sind grün auf der VM, mit `flutter test --platform chrome` und mit `flutter test --platform chrome --wasm`. Für die Verschiebungsfalle zählt der DDC-Lauf.
  - **Nachweis:** `manifest_codec_test.dart` in allen drei Läufen (Ausgabe im Testbericht).

- **AC-042** – Größter ehrlicher Eintrag mal 10 000 passt in 16 MiB (4.5 „Größe“)
  - **Gegeben:** ein lebender Dateieintrag mit dem größten Feldinhalt eines ehrlichen Writers:
    - `owner` und `by` je 255 Einheiten (gültige Matrix-ID aus ASCII);
    - `name` = `'€' * 100`;
    - `mime` mit 127 Zeichen aus `[a-z0-9.+/-]`;
    - `size` 1 099 511 627 776 mit passendem `enc`;
    - `v` 2 147 483 647; `ts` und `created` 4 102 444 800 000; `parent` mit 32 Zeichen.
  - **Wenn:** 10 000 solcher Einträge mit verschiedenen `id` kodiert werden (`rev` 4 503 599 627 370 496).
  - **Dann:**
    - Die UTF-8-Länge ist höchstens 16 777 216 Byte.
    - Das Manifest dekodiert fehlerfrei.
    - Die Größe eines Eintrags steht in der Testausgabe; zum Vergleich hat Fassung 4 1 357 Byte gemessen.
  - **Nachweis:** `manifest_codec_test.dart`.

- **AC-043** – `ManifestGuard.accept(seen, neu)` (4.5; Replay-Abwehr, Vormerkung PR 1)
  - **Gegeben:** `seen = (epoch 3, rev 10, H)` mit H = 64 Hex-Zeichen; H' ≠ H.
  - **Wenn:** `accept(seen, neu)` aufgerufen wird.
  - **Dann:**

    | `neu` | Ergebnis |
    |---|---|
    | (2, 11, H') | `rollback` (kleinere Epoche) |
    | (3, 9, H') | `rollback` (kleinere `rev`, Replay derselben Epoche) |
    | (3, 10, H') | `rollback` (Gabelung: gleiche `rev`, anderer Hash) |
    | (4, 10, H') | `rollback` (gleiche `rev`, anderer Hash, auch bei größerer Epoche) |
    | (3, 10, H) | angenommen |
    | (3, 11, H') | angenommen |
    | (4, 11, H') | angenommen |
    | `seen` = `null`, beliebiges `neu` | angenommen |

  - Den Einbau in den Writer (Schritt 1 und Selbstprüfung) prüft 2b (AC 076 (2b)).
  - **Nachweis:** `manifest_codec_test.dart` (oder eigene Datei; entscheidet der Entwurf).

- **AC-044** – Anzeigeregeln ohne Dekodierfehler (4.5, `ManifestView`, K-8)
  - **Gegeben:** Manifeste, die strukturell gültig sind.
  - **Wenn:** `ManifestView` sie auswertet (privater Bereich mit `areaOwner` = `@kid:x`).
  - **Dann:**
    - Jedes Manifest dekodiert fehlerfrei.
    - „Nicht nutzbar“ sind:
      - Name `' a.pdf'` (kein Fixpunkt);
      - Name `'a' + String.fromCharCode(0x200B) + 'b.pdf'` (U+200B ZERO WIDTH SPACE zwischen `a` und `b`);
      - `mime` = `application/x-foo` bei `a.foo`;
      - Name `setup.exe` mit `mime` `application/pdf`;
      - Name `a.pdf` mit `mime` `image/png`;
      - im privaten Bereich ein Eintrag mit `owner` = `@mod:x`.
    - Ein Eintrag `a.pdf` mit `application/pdf`, `owner` = `@kid:x` ist nutzbar.
    - Die Typregel (`mime` in `StorageTypesV1` und passend zur Endung) gilt nur für lebende Dateien; für Ordner gibt es keine Typprüfung. Ein lebender Ordner mit dem Namen `a.pdf` und `owner` = `@kid:x` ist nutzbar (eigener Testfall).
    - Namensregel und Regel zum fremden `owner` gelten für Ordner wie für Dateien: Ein Ordner `' a'` (kein Fixpunkt) und ein Ordner mit `owner` = `@mod:x` sind „nicht nutzbar“ (je ein Testfall).
    - Jeder lebende Eintrag, dessen `depthOf` „keine Tiefe“ oder eine Tiefe über 16 ergibt (K-8), erscheint an der Wurzel. Belegt mit: Elternteil fehlt, ist gelöscht, ist eine Datei; die Ordner A und B eines Zyklus A↔B; jeder Ordner eines Zyklus aus 18 Ordnern; eine Datei unter einem Ordner eines Zyklus; ein Eintrag in Tiefe 17.
    - Ein Eintrag in Tiefe 16 bleibt unter seinem Elternordner.
    - Eine Kette aus 10 000 lebenden Ordnern D1 (an der Wurzel) bis D10 000: D1 bis D16 stehen verschachtelt, D17 bis D10 000 erscheinen an der Wurzel; die Auswertung endet ohne Stapelüberlauf, auch in Chrome (DDC) und Chrome (Wasm) (Laufzeit gemessen in AC-086).
    - Löschmarken (Q-05 der Vorlage): `ManifestView` zeigt nur lebende Einträge. Eine Löschmarke erscheint weder im Baum noch an der Wurzel und hat keine Nutzbarkeitsprüfung (wie später in der Selbstprüfung des Writers, AC 094 (c) (2b)); als Elternteil zählt sie als „gelöscht“ (Einträge darunter ohne Tiefe, AC-045). Ein Testfall: Die Löschmarke einer Datei und die eines Ordners erscheinen nicht.
    - Aufwand: `ManifestView` wertet n Einträge in O(n) aus: Die Tiefen werden einmal je Manifest mit Cache und Zykluserkennung berechnet, jeder Eintrag höchstens einmal (K-8); Zuordnung der Kinder über einen Index (`Map`), kein Durchlauf aller Einträge je Eintrag und kein eigener Weg nach oben je Eintrag. Das prüft das Code-Review.
  - **Nachweis:** `test/domain/storage/manifest_view_test.dart`.

- **AC-045** – `StorageTree.depthOf`, eine Definition für Writer und Anzeige (K-8)
  - **Gegeben:**
    - eine Kette lebender Ordner D1 (an der Wurzel) bis D20, je mit dem Vorgänger als Elternteil;
    - eine Kette aus 10 000 lebenden Ordnern, aufgebaut wie D1 bis D20;
    - Zyklen aus 2, 17 und 18 Ordnern, je mit einer Datei unter einem Ordner des Zyklus;
    - eine Kette aus 20 Ordnern, deren oberster ein gelöschtes Elternteil hat.
  - **Wenn:** die Tiefe je Eintrag einzeln (`depthOf`) und je Manifest (Berechnung für `ManifestView`, K-8) berechnet wird.
  - **Dann:**
    - D1 hat Tiefe 1, D16 Tiefe 16, D17 Tiefe 17, D18 Tiefe 18, D20 Tiefe 20 (keine Obergrenze); der unterste Ordner der Kette aus 10 000 hat Tiefe 10 000.
    - Ein Eintrag an der Wurzel hat Tiefe 1.
    - Elternteil fehlt, ist gelöscht oder ist eine Datei → „keine Tiefe“.
    - Zyklen aus 2, 17 und 18 Ordnern → „keine Tiefe“ für jeden Ordner des Zyklus und für die Datei darunter.
    - Kette aus 20 Ordnern mit gelöschtem Elternteil des obersten → „keine Tiefe“ für jeden der 20 Ordner, auch für den untersten.
    - Für jeden Eintrag dieser Fälle liefern Einzelberechnung und Berechnung je Manifest dasselbe Ergebnis (ein Testfall je Fall).
    - Beide Berechnungen enden in jedem Fall, ohne Endlosschleife und ohne Stapelüberlauf, in VM, Chrome (DDC) und Chrome (Wasm).
    - Aufwand nach K-8: Einzelberechnung O(Tiefe), höchstens n Nachschläge; Berechnung je Manifest O(n), jeder Eintrag höchstens einmal. Das prüft das Code-Review.
    - `ManifestOps` (AC-047) nutzt die Einzelberechnung, `ManifestView` (AC-044) die Berechnung je Manifest; beide beruhen auf derselben Definition in `StorageTree`. Das prüft das Code-Review.
  - **Nachweis:** `manifest_view_test.dart`.

- **AC-046** – Verschärfte Schreibregeln sperren keinen Bereich (4.7 Punkt 9 mit Hinweis der Prüfer; Domänenteil)
  - **Gegeben:** ein gemeinsames Manifest mit zwei `docx`-Einträgen und einem `pdf`-Eintrag, kodiert mit dem Codec v1. `WriteRules` ist verschärft: Die Typregel liefert für `docx` `null`.
  - **Wenn:** das Manifest mit dem Kontext dekodiert wird und `ManifestOps.apply` auf der dekodierten Basis mit den verschärften `WriteRules` ein `rename` des `pdf`-Eintrags und ein `create` eines neuen `docx` ausführt.
  - **Dann:**
    - Das Manifest wird gelesen (kein Dekodierfehler; der Codec hängt nicht an `WriteRules`).
    - `rename` ergibt `ok`, `create` ergibt `invalid:type`.
    - Das Ergebnis von `apply` meldet eine Änderung (nicht „nichts geändert“, AC-051); der Writer würde also schreiben.
    - Die beiden `docx`-Einträge sind im Ergebnis von `apply` feldgleich zu vorher.
    - Dass der Writer daraus genau einen PUT macht, prüft 2b (Writer-Teil von AC-046).
  - **Nachweis:** `manifest_ops_test.dart` (oder eine andere Testdatei der Domäne nach Entwurf), Testname mit AC-046.

### Operationen (S1-AC2, rein)

Gemeinsamer Rahmen für AC-047 bis AC-051: `ManifestOps.apply(Basis, ops, WriteContext)` mit `now` = 1 765 000 000 000 und `writeRules` = Standard v1, sofern nicht anders genannt. Jede Operation prüft zuerst `canWriteArea` (`denied`), dann die Spalte „Prüfungen“ der Tabelle 4.6 in dieser Reihenfolge. Bei mehreren Verstößen bestimmt der erste das Ergebnis. `apply` wirft bei keinem Formverstoß der Eingaben eine Ausnahme (K-7).

- **AC-047** – `create`
  - **Dann gilt in dieser Reihenfolge:**
    1. ohne Schreibrecht → `denied`, auch bei sonst ungültigen Eingaben.
    2. `id` vorhanden:
       - lebend, `owner == actor`, gleiche `id, kind, parent, name, blob, key, sha256` → `alreadyDone`, auch bei anderem `created` und `ts`;
       - jede andere Abweichung → `exists`: ein anderer Wert in einem dieser Felder (`kind`, `parent`, `name`, `blob`, `key`, `sha256`), `owner` ≠ `actor` oder eine vorhandene Löschmarke mit dieser `id`. Je ein Testfall für `kind`, `parent`, `name`, `blob`, `key`, `sha256`, `owner` und die Löschmarke.
    3. `parent` ≠ `""`, und das Elternteil fehlt, ist gelöscht, ist eine Datei oder `depthOf(parent)` ergibt „keine Tiefe“ (Kette weiter oben kaputt oder Zyklus, gleich wie lang die Kette bzw. wie groß der Zyklus ist; K-8) → `notFound`. Dazu zählt ein `parent`, der nicht 32 hex ist (z. B. 31 Zeichen). Je ein Testfall: Elternteil ist ein Ordner eines Zyklus aus 2, aus 17 bzw. aus 18 Ordnern; Elternteil ist der unterste Ordner einer Kette aus 20 Ordnern, deren oberster ein gelöschtes Elternteil hat.
    4. Der neue Eintrag hätte eine Tiefe über 16 (`depthOf(parent)` ≥ 16, ohne Obergrenze; K-8) → `invalid:depth`; Tiefe 16 ist erlaubt. Je ein Testfall: Elternteil D15 einer Kette ab der Wurzel → `ok` (Tiefe 16); Elternteil D16 → `invalid:depth`; Elternteil D10 000 einer Kette aus 10 000 Ordnern → `invalid:depth`.
    5. Name leer, `'..'` oder kein Fixpunkt von `writeRules.name` (z. B. `' a.pdf'`, oder ein Name mit 101 UTF-16-Einheiten, den `normalizeV1` kürzt) → `invalid:name`. Der Name wird nicht still normalisiert.
    6. Datei, deren `mime` ≠ `writeRules.type(name)` (z. B. `a.exe`, oder `a.pdf` mit `image/png`, oder `a.pdf` mit `Application/PDF`) → `invalid:type`. Für Ordner gibt es keine Typprüfung.
    7. `size` < 0 oder > 1 099 511 627 776, oder `enc` ≠ `FnxFormat.sealedLength(content, size)` → `invalid:enc`. Mit `size` −1 und mit 1 099 511 627 777 ergibt sich `invalid:enc` ohne Ausnahme (K-7).
    8. Das Manifest hat schon 10 000 Einträge, Löschmarken mitgezählt → `limit:entries`.
  - **Dann gilt für die Reihenfolge:** Je ein Fall mit genau zwei Verstößen ergibt das frühere Ergebnis:
    - `exists` vor `notFound`;
    - `exists` vor `invalid:name`;
    - `notFound` vor `invalid:name`;
    - `invalid:depth` vor `invalid:name`;
    - `invalid:name` vor `invalid:type`;
    - `invalid:type` vor `invalid:enc`;
    - `invalid:enc` vor `limit:entries`.
  - **Dann gilt für die Wirkung von `ok`:** neuer Eintrag mit `owner = by = actor`, `v = 1`, `created = ts = now`, `del = false`; die übergebenen Felder sind unverändert.
  - **Dann gilt für Formverstöße ohne eigene Prüfung (K-7):** `create` mit `blob` aus 33 Zeichen bzw. mit `actor` = `@x` wirft keine Ausnahme; das Ergebnis folgt der Tabelle. Die Abwehr belegt AC 073 (2b) am Writer.
  - **Nachweis:** `test/domain/storage/manifest_ops_test.dart`.

- **AC-048** – `rename`
  - **Dann gilt in dieser Reihenfolge:**
    - `denied` ohne Schreibrecht;
    - `notFound`, wenn die `id` fehlt, eine Löschmarke ist oder nicht 32 hex ist;
    - `alreadyDone` bei gleichem Name;
    - `denied`, wenn `canRenameStorageItem` nein ergibt;
    - `invalid:name` nach denselben Regeln wie AC-047 Schritt 5, je ein Testfall: leer, `'..'`, kein Fixpunkt (z. B. `' b.pdf'`), 101 UTF-16-Einheiten;
    - `invalid:type`, wenn eine Datei `a.pdf` mit `application/pdf` nach `a.png` umbenannt wird.
  - **Dann gilt für Ordner:** Für Ordner gibt es keine Typprüfung. Ein Ordner `Fotos` wird nach `Urlaub.jpg` umbenannt → `ok` (eigener Testfall). Die Namensregeln gelten für Ordner wie für Dateien.
  - **Dann gilt für die Wirkung von `ok`:** `name` neu, `v + 1`, `by = actor`, `ts = now`. `owner`, `created`, `blob`, `key` und `sha256` bleiben unverändert.
  - **Nachweis:** `manifest_ops_test.dart`.

- **AC-049** – `replace(id, expectedBlob, …)`
  - **Dann gilt in dieser Reihenfolge:**
    - `denied` ohne Schreibrecht;
    - `notFound`, wenn die `id` fehlt, eine Löschmarke ist, ein Ordner ist (Q-01 (d) der Vorlage, „keine Datei mit dieser `id`“; eigener Testfall) oder nicht 32 hex ist;
    - `alreadyDone`, wenn das aktuelle `blob` dem neuen `blob` gleicht;
    - `denied`, wenn `canReplaceStorageItem` nein ergibt;
    - `conflict`, wenn das aktuelle `blob` ≠ `expectedBlob` (auch bei einem `expectedBlob`, der nicht 32 hex ist);
    - `invalid:type`, wenn die neue `mime` ≠ `writeRules.type(name)`;
    - `invalid:enc`, wenn `size` < 0 oder > 1 099 511 627 776 ist (ohne Ausnahme, K-7) oder `enc` ≠ `sealedLength(size)`.
  - **Dann gilt für die Wirkung von `ok`:** `blob`, `key`, `sha256`, `size`, `enc` und `mime` neu; `v + 1`, `by = actor`, `ts = now`. `name`, `owner` und `created` bleiben unverändert.
  - **Dann gilt für Formverstöße ohne eigene Prüfung (K-7):** `replace` mit `key` aus 42 Zeichen bzw. `sha256` aus 63 Zeichen wirft keine Ausnahme; das Ergebnis folgt der Tabelle.
  - **Nachweis:** `manifest_ops_test.dart`.

- **AC-050** – `delete`
  - **Dann gilt in dieser Reihenfolge:**
    - `denied` ohne Schreibrecht;
    - `notFound`, wenn die `id` fehlt oder nicht 32 hex ist (K-7);
    - `alreadyDone`, wenn sie schon eine Löschmarke ist, auch wenn ein anderer gelöscht hat;
    - `denied`, wenn `canDeleteStorageItem` nein ergibt;
    - `notEmpty` bei einem Ordner mit mindestens einem lebenden Kind. Ein Ordner, dessen Kinder alle Löschmarken sind, wird gelöscht.
  - **Dann gilt für die Wirkung von `ok`:**
    - Löschmarke mit genau dem Feldsatz aus AC-038;
    - bei Dateien bleibt `blob`;
    - `name`, `mime`, `size`, `enc`, `key` und `sha256` entfallen;
    - `v + 1`, `by = actor`, `ts = now`.
  - **Nachweis:** `manifest_ops_test.dart`.

- **AC-051** – `apply`: Ergebnis je Operation, Kopie, Wiederholbarkeit
  - **Gegeben:** eine Liste von Operationen.
  - **Wenn:** `apply` läuft.
  - **Dann:**
    - Es gibt genau ein Ergebnis je Operation, in der Reihenfolge der Liste.
    - Die Operationen wirken nacheinander: `create` Ordner D, dann `create` einer Datei unter D in derselben Liste ergibt `[ok, ok]`.
    - Eine abgelehnte Operation bricht die übrigen nicht ab: `[create mit invalid:name, create gültig]` ergibt `[invalid:name, ok]`.
    - Die übergebene Basis ist danach unverändert.
    - Ist keine Operation `ok`, meldet das Ergebnis „nichts geändert“; der Writer macht dann keinen PUT (AC 070 (2b)).
    - **Wiederholbarkeit:** Eine Liste, in der jede `id` von höchstens einer Operation betroffen ist, ergibt noch einmal auf das Ergebnis angewendet für `create`, `rename`, `replace` und `delete` jeweils `alreadyDone`. Geprüft mit einer Liste aus je einer Operation jeder Art auf vier verschiedene `id`.
    - **Grenze der Wiederholbarkeit:** Die Liste `[create X, delete X]` ergibt `[ok, ok]`; noch einmal angewendet ergibt sie `[exists, alreadyDone]` (vorhandene Löschmarke, AC-047 Schritt 2).
  - **Nachweis:** `manifest_ops_test.dart`.

### Rechte (S1-AC3, `lib/domain/permissions.dart`, 5.4 und FS §7)

- **AC-052** – `canConfigureStorage` und `canWriteArea`
  - **Dann:**
    - `canConfigureStorage(f)` ist genau dann wahr, wenn `isModerator(f)`.
    - `canWriteArea`:
      - `SharedArea`: wahr genau bei `actorIsJoined`, auch für einen nicht beigetretenen Moderator falsch;
      - `PrivateArea` und `AttachmentArea`: wahr genau bei `areaOwner != null && actor == areaOwner`. Mit `areaOwner == null` ist es falsch; für `@mod:x` im Bereich von `@kid:x` ist es falsch, auch wenn `@kid:x` unter 14 ist.
  - **Nachweis:** `test/domain/storage/storage_permissions_test.dart`.

- **AC-053** – `canDeleteStorageItem` und `canRenameStorageItem`
  - **Dann (beide Regeln gleich):**
    - `SharedArea`:
      - `ownerId == actor` → wahr;
      - Moderator bei fremdem Eintrag → wahr;
      - Mitglied bei fremdem Eintrag → falsch.
    - `PrivateArea`/`AttachmentArea`:
      - `actor == areaOwner` → wahr, auch bei `ownerId` = `@mod:x` (fremder `owner`, „nicht nutzbar“);
      - Moderator (≠ `areaOwner`) → falsch, auch unter 14 (Kriterium 4);
      - `areaOwner == null` → falsch.
  - **Nachweis:** `storage_permissions_test.dart`.

- **AC-054** – `canReplaceStorageItem`
  - **Dann:**
    - `SharedArea`:
      - `ownerId == actor` → wahr;
      - Moderator bei fremdem Eintrag → falsch;
      - Mitglied bei fremdem Eintrag → falsch.
    - `PrivateArea`/`AttachmentArea`: wahr genau bei `actor == areaOwner`, auch bei `ownerId` = `@mod:x`.
  - **Nachweis:** `storage_permissions_test.dart`.

- **AC-055** – `canReadPrivateArea` (deny by default)
  - **Gegeben:** Familie mit `@mod:x` (beigetretener Moderator), `@mem:x` (beigetretenes Mitglied), `@kid:x` (beigetreten), `@inv:x` (eingeladen, nicht beigetreten) und `@mod2:x` (Moderator, nicht beigetreten); heute = 2026-12-14.
  - **Dann:**

    | `me` | `target` | `privateFrom` | Ergebnis |
    |---|---|---|---|
    | `@kid:x` | `@kid:x` | beliebig, auch `null` | wahr |
    | `@mod:x` | `@kid:x` | 2027-01-01 | wahr |
    | `@mod:x` | `@kid:x` | 2026-12-14 (Stichtag) | falsch |
    | `@mod:x` | `@kid:x` | 2026-12-13 | falsch |
    | `@mod:x` | `@kid:x` | `null` | falsch |
    | `@mem:x` | `@kid:x` | 2027-01-01 | falsch |
    | `@mod2:x` | `@kid:x` | 2027-01-01 | falsch |
    | `@mod:x` | `@inv:x` | 2027-01-01 | falsch |
    | `@mod:x` | `@kid:x` | 2027-01-01, Familie `null` | falsch |

  - **Nachweis:** `storage_permissions_test.dart`.

### Schlüsselring (S1-AC11)

- **AC-056** – `StorageKeyRing` (mit der Bereichsbindung aus dem Entwurf, siehe A-06)
  - **Dann:**
    - `add(1, K1)` → `added`; `add(1, K1)` → `duplicate`; `add(1, K2)` → `conflict`, danach liefert `keyFor(1)` K1.
    - `add` mit Epoche 0, −1 oder 2 147 483 648 → `invalid`; mit 31- oder 33-Byte-Schlüssel → `invalid`; Epoche 2 147 483 647 → `added`.
    - Zwei Schlüssel, die nur im letzten Byte abweichen → `conflict`.
    - Der Vergleich prüft immer alle 32 Bytes ohne frühen Abbruch; das prüft das Code-Review.
    - Epochen {1, 3, 2} → `current` = 3; leerer Ring → `current` = `null`; `keyFor(7)` → `null`.
    - 1 000 Epochen → alle `added`; die 1 001. → `limit`.
    - Ein Aufrufer, der den übergebenen oder gelieferten Puffer verändert, verändert den Ring nicht.
    - `keyFor` passt als `StorageKeyLookup` an `openManifest`.
    - Bereichsbindung nach A-06: Der Ring trägt in S1 keinen Bereich. Das Dart-Doc von `StorageKeyRing` nennt die Vorbedingung „ein Ring je Bereich“ (Familienring nur für `SharedArea`, Ring der Person p nur für `PrivateArea(p)`) und die Folge eines falschen Rings nach R13 des Entwurfs. Das prüft das Code-Review.
  - **Nachweis:** `test/domain/storage/storage_key_ring_test.dart`.

### Kontingent (S1-AC4, rein)

- **AC-057** – `appBytes`, `effectiveLimit`, `checkUpload`, `serverBelowApp`, browserfähig (Festlegung 3)
  - **Dann:**
    - `appBytes`:
      - 1 → 1 073 741 824; 4 → 4 294 967 296; 10 (Standard) → 10 737 418 240; 1024 → 1 099 511 627 776;
      - 0 und 1025 werden abgelehnt; es entsteht kein Byte-Wert. Die Art der Ablehnung (z. B. `ArgumentError` oder `null`) legt der Entwurf fest; der Test prüft genau diese Art.
    - `effectiveLimit(10, used, available)`:
      - `used` = 5 000 000 000, `available` = 2 000 000 000 → 7 000 000 000;
      - `available` = 100 000 000 000 → 10 737 418 240;
      - `available` = 0 → `min(app, used)`;
      - `available` −1, −2 und −3 → 10 737 418 240.
    - `checkUpload(used, enc, limit)`: erlaubt bei `used + enc == limit`, abgelehnt bei `limit + 1`. Geprüft mit `limit` = 4 294 967 296 und mit 1 099 511 627 776.
    - `serverBelowApp`:
      - wahr bei `used + available` < App-Kontingent;
      - falsch bei Gleichheit;
      - falsch bei −1, −2 und −3.
    - `effectiveLimit` und `serverBelowApp` mit `available` unter −3 (z. B. −4) oder mit negativem `used` (z. B. −1) → `ArgumentError` (Q-01 (c) der Vorlage; fail-closed, kein stilles „nur App-Kontingent“), je Funktion und Wert ein Testfall.
    - Die Datei ist browserfähig wie AC-041 und grün in VM, Chrome (DDC) und Chrome (Wasm).
  - **Nachweis:** `test/domain/storage/storage_quota_test.dart` in allen drei Läufen.

- **AC-058** – `usageByArea`
  - **Gegeben:** ein Manifest mit lebenden Dateien (`enc` 100 und 4 296 015 900), einer Löschmarke mit `blob` und einem Ordner.
  - **Dann:** Das Ergebnis ist 4 296 016 000. Löschmarken und Ordner zählen nicht.
  - **Nachweis:** `storage_quota_test.dart`.

### Regel unter 14 (S1-AC6, F12)

- **AC-059** – `PrivateFrom`, `readableByModerators`, `isPrivateReached`
  - **Dann:**
    - Gültig: `2026-02-28`, `2028-02-29`.
    - Ungültig: `2027-02-29`, `2026-02-30`, `2026-2-3`, `2026-13-01`, `2026-00-10`, `2026-01-00`, `abc`, `""`, ` 2026-01-01` (Leerzeichen vorn), `2026-01-01T00:00`.
    - `readableByModerators(pf, today)`:
      - `null` → falsch;
      - `today` < `pf` → wahr;
      - `today` = `pf` → falsch;
      - `today` > `pf` → falsch.
    - `isPrivateReached(current, today)`:
      - `null` → falsch;
      - `today` ≥ `current` → wahr;
      - `today` < `current` → falsch.
    - `today` ist ein reines Datum und wird übergeben; die Domäne liest keine Uhr.
  - **Nachweis:** `test/domain/storage/privacy_rule_test.dart`.

- **AC-060** – `acceptUpdate` (Tabelle 5.5, erste zutreffende Zeile gilt; K-4)
  - **Gegeben:** heute = 2026-12-14.
  - **Dann:**

    | Absender Moderator | `current` | `incoming` | `privateAreaUsed` | Ergebnis |
    |---|---|---|---|---|
    | nein | `null` | 2027-01-01 (gültig) | nein | ignorieren |
    | nein | 2027-01-01 | `null` (Zurücknehmen) | nein | ignorieren |
    | ja | `null` | `2026-02-30` (ungültig) | nein | ignorieren |
    | ja | 2027-01-01 | `null` | ja | annehmen (ab sofort privat) |
    | ja | 2026-12-01 (erreicht) | 2027-06-01 | ja | ignorieren |
    | ja | `null` | 2027-01-01 | ja | ignorieren |
    | ja | `null` | 2027-01-01 / 2026-12-14 / 2026-01-01 | nein | annehmen (Erstangabe) |
    | ja | 2027-01-01 (nicht erreicht) | 2027-06-01 bzw. 2026-12-20 | ja | annehmen (F9) |
    | ja | 2026-12-01 (erreicht) | 2026-12-14 bzw. 2026-11-01 | ja | annehmen, bleibt privat |

    - Benutzter Bereich: Die Fälle „Manifest nur mit Löschmarken“, „leeres Manifest“ und „nur PSK-Epoche“ ergeben bei einer Erstangabe je „ignorieren“. Abgebildet sind sie als `privateAreaUsed = true` (K-4), je ein Testfall.
    - Zurücknehmen, dann neue Angabe: Bei nie benutztem Bereich wird die neue Erstangabe angenommen, bei benutztem ignoriert.
  - **Nachweis:** `privacy_rule_test.dart`.

### Pfade (S1-AC12)

- **AC-061** – `root`
  - **Dann:**
    - Gültig: `FamilyNexus`, `A/B/C/D`, ein Segment mit 64 Zeichen.
    - Ungültig: `A/B/C/D/E`, `""`, `/FamilyNexus`, `FamilyNexus/`, `..`, `a/../b`, `.`, `a\b`, `%2e%2e`, `a b`, `ä`, ein Segment mit 65 Zeichen, `-a`, `a//b`.
    - Die Art der Ablehnung bei der Prüfung von `root` selbst (z. B. `false` einer Prüffunktion oder eine Ausnahme) legt der Entwurf fest; der Test prüft genau diese Art. Unabhängig davon baut `StoragePaths` mit einem ungültigen `root` keinen Pfad und wirft `ArgumentError` (AC-062).
  - **Nachweis:** `test/domain/storage/storage_paths_test.dart`.

- **AC-062** – Pfadbauer mit geprüften IDs (STD-SEC-07)
  - **Gegeben:** `root` = `FamilyNexus`, `fid` = F aus V, `p` = Person aus V, `b` = `0123456789abcdef0123456789abcdef`.
  - **Dann:** Zeichen für Zeichen (Namen der Bauer nach Entwurf):
    - Dateien:
      - `sharedManifest` = `FamilyNexus/<fid>/shared/manifest.fnx`, `sharedBlob(b)` = `…/shared/blobs/<b>.fnx`;
      - `privateManifest(p)` = `…/private/<p>/manifest.fnx`, `privateBlob(p, b)` = `…/private/<p>/blobs/<b>.fnx`;
      - `attachment(p, b)` = `…/attachments/<p>/<b>.fnx`.
    - Ordner (für `makeDirectory`, je ein Bauer):
      - `familyDir` = `FamilyNexus/<fid>`;
      - `sharedDir` = `…/shared`, Blob-Ordner gemeinsam = `…/shared/blobs`;
      - Ordner aller privaten Bereiche = `…/private`, `privateDir(p)` = `…/private/<p>`, Blob-Ordner privat = `…/private/<p>/blobs`;
      - Ordner aller Anhänge = `…/attachments`, Anhangsordner = `…/attachments/<p>`.
    - Mit `root` = `A/B/C/D` beginnt jeder Pfad mit `A/B/C/D/<fid>/` bzw. ist `familyDir` = `A/B/C/D/<fid>`.
    - Jeder Bauer mit ID-Parameter wirft `ArgumentError` bei einer ID mit 31 oder 33 Zeichen, mit Großbuchstaben, mit `g` und bei `../x`. Es entsteht dann kein Pfad.
    - `root` und Familien-ID werden ebenfalls geprüft, auch wenn sie keine Parameter der einzelnen Bauer sind (z. B. Parameter des Konstruktors). Die Stelle, an der sie übergeben werden (Konstruktor, Fabrik oder Bauer; nach Entwurf), wirft `ArgumentError`:
      - bei einem ungültigen `root`, also bei jeder ungültigen Form aus AC-061 (z. B. `a/../b`, `/FamilyNexus`);
      - bei einer ungültigen Familien-ID: 31 oder 33 Zeichen, mit Großbuchstaben, mit `g`, `../x`.
      - Es entsteht dann weder ein Pfad noch ein nutzbares `StoragePaths`; kein Bauer liefert einen Pfad mit ungeprüftem `root` oder ungeprüfter Familien-ID.
      - Je ein Testfall mit AC-062 im Namen: einer für `root` (alle ungültigen Formen aus AC-061) und einer für die Familien-ID (die vier Formen).
    - Diese Formen sind genau die zulässigen Formen des Fakes (AC 069 (2b)).
  - **Nachweis:** `storage_paths_test.dart`.

### Bestand und Pflichtläufe

- **AC-085** – Nichts sichtbar, Bestand unverändert, Wächter #709 (Fassung für 2a)
  - **Gegeben:** der Branch gegenüber PR 1 (`c02970cd`).
  - **Wenn:** `git diff --name-status c02970cd...HEAD`, `git diff c02970cd...HEAD -- test/`, `git diff c02970cd...HEAD -- lib/domain/storage/storage_area.dart` und `git diff c02970cd...HEAD -- docs/ENTSCHEIDUNGEN.md` ausgewertet werden.
  - **Dann:**
    - Keine Änderung unter `lib/app/`, `lib/features/`, `lib/ui/`, `lib/l10n/`, `lib/data/`, `lib/core/`, `tool/`, `.github/`.
    - Keine Änderung an `pubspec.yaml`, `pubspec.lock`, `lib/domain/attachment_policy.dart`, `test/architecture_test.dart`, `User E2E Test/Checkliste_Geraetenachtests.md` (D-2), `docs/OFFEN.md` (AC 091 (2b)) und `docs/qg-auftraege-*.md`.
    - Dateien aus PR 1 unter `lib/` (`fnx_format.dart`, `storage_format_v1.dart`, `storage_names.dart`, `storage_crypto.dart`) bleiben unverändert.
    - `storage_area.dart` wird nur ergänzt; keine bestehende öffentliche Signatur ändert sich. Ausdrücklich erlaubt ist die Anpassung der Kommentarzeile 4 („Die übrigen Teile der Bereichsdomäne (z. B. der Schlüsselring) folgen im zweiten Teil von #715 S1.“) auf den Stand nach 2a. Führt der Entwurf ein `==` (mit `hashCode`) auf Bereichen ein, ist zusätzlich die Anpassung des Kommentars in Z. 11–12 erlaubt; ohne `==` bleibt er unverändert. Sonst entfällt oder ändert sich in dieser Datei keine Zeile.
    - Unter `test/` ist nur `test/architecture_storage_test.dart` geändert (Status `M`, D-1 in der Fassung für 2a). `test/docs/storage_format_docs_test.dart` ist unverändert. Alle übrigen Dateien unter `test/` im Diff sind neu (Status `A`); `test/support/fake_nextcloud.dart` und Tests des Writers, Uploaders und `StorageRemote` sind nicht dabei.
    - In `test/architecture_storage_test.dart` entfallen bzw. ändern sich nur Kommentarzeilen. Die Zahl der Zeilen mit `test(` und mit `expect(` in Testdateien aus PR 1 ist nicht kleiner als auf `c02970cd`.
    - `docs/ENTSCHEIDUNGEN.md` hat nur hinzugefügte Zeilen (keine Zeile mit `-` im Diff außer der Kopfzeile); Überschrift von E-74 und der Nachtrag von PR 1 bleiben zeichengleich (AC-097).
    - Zeile 3 von `docs/NEXTCLOUD_FAMILIENSPEICHER.md` (Statuszeile) ist unverändert (AC 087 (2b)).
    - Keine neue oder geänderte Datei unter `test/` und `integration_test/` enthält `store/privacy`, `store/metadata`, `store/drafts`, `store/screenshots` oder `docs/export-compliance`. `test/tool/removed_paths_test.dart` ist grün.
  - **Nachweis:** Befehle mit vollständiger Ausgabe im Testbericht (Ausnahme von STD-TEST-01 nach Q-05 von PR 1, bestätigt in Q-04 der Vorlage) und der Bestandstest.

- **AC-086** – Laufzeitbudget von `apply` und Anzeige (Domänenteil; STD-PERF-01, STD-TEST-07; Fassung 4, Risiko 3; Hinweis der Prüfer, Iteration 5)
  - **Gegeben:**
    - „Typischer Eintrag“: lebende Datei, `name` `Dokument-NNNNN.pdf` (18 Zeichen, laufende Nummer), `mime` `application/pdf`, `owner` = `by` = `@mitglied1:example.org`, `size` 1 048 576 mit `enc` 1 048 860, `v` 1, `created` = `ts` = 1 765 000 000 000, `parent` `""`; etwa 444 Byte JSON je Eintrag.
    - Basen für `apply`: 1 000 bzw. 9 999 typische Einträge im gemeinsamen Bereich; dazu für die Tiefenprüfung die Kette aus 10 000 lebenden Ordnern (AC-044).
    - Basen für `ManifestView`: 10 000 typische Einträge; eine Kette aus 10 000 lebenden Ordnern (AC-044).
  - **Wenn:** Ein VM-Test (`@TestOn('vm')`, D-5) misst:
    - `ManifestOps.apply` mit je einem `create` (neue Datei), `rename`, `replace` (`expectedBlob` = aktuelles `blob`) und `delete` auf verschiedene Einträge, je Basis mit typischen Einträgen;
    - `ManifestOps.apply` mit einem `create` unter D10 000 der Kette aus 10 000 Ordnern (Einzelberechnung der Tiefe über den ganzen Weg, K-8);
    - `ManifestView` über jede ihrer beiden Basen (alle Einträge ausgewertet).
  - **Messverfahren (wie AC 032 (PR 1)):**
    - je Messgröße 1 Aufwärmlauf (nicht gemessen), dann 5 gemessene Läufe mit `Stopwatch`;
    - die Ausgabe nennt alle 5 Werte, Median und Maximum in ms sowie das Budget;
    - bewertet wird das **Maximum** gegen das Budget unter „Performance“;
    - Reihenfolge in der Datei: zuerst `apply`, dann `ManifestView`. (2b stellt die Writer-Runde als erste speicherintensive Messung davor.)
    - Die Ausgabe nennt Dart-Version und Plattform (`Platform.version`, `Platform.operatingSystem`).
    - Bewertet werden nur die Werte des Einzellaufs der Datei (Pflicht-Nachweis 7), ohne parallel laufende Testdateien. Im Lauf der ganzen Suite läuft die Datei mit; dort zählt nur die Korrektheit (erster Punkt unter „Dann“).
    - Der Test hat keine harte Schranke (STD-TEST-04). Eine Überschreitung ist ein Befund im Testbericht, den das Code-Gate bewertet.
  - **Dann:**
    - Die Ergebnisse sind korrekt: Die vier Operationen ergeben je `ok`; das `create` unter D10 000 ergibt `invalid:depth`; `ManifestView` liefert für die Kette D1 bis D16 verschachtelt und D17 bis D10 000 an der Wurzel.
    - Die Werte stehen in der Testausgabe und im Testbericht.
  - **Nachweis:** `test/data/storage/manifest_benchmark_test.dart` (D-4) und die Werte im Bericht.

### Dokumentation

- **AC-088** – FS §5.1 „Zusatzdaten“ und §5.2 „Kopf“ an 5.6 angleichen (Vormerkung PR 1)
  - **Dann:**
    - §5.1, Punkt „Zusatzdaten (AAD)“: Kontext C (Kennung, Familien-ID, Bereichskennung, `blobId` bzw. `"manifest"`) und der Kopf mit Formatversion und Epoche, mit Verweis auf 5.6.3.
      - „Datei-ID“ steht dort nicht mehr.
      - Die Epoche steht im Kopf; bei Inhalten ist sie 0.
      - Dazu ein Verweis auf die Abweichungen 5.6.7 Punkte 1 und 2.
    - §5.1, Schaubild: Das Manifest ist mit einem MDEK verschlüsselt, den FSK_e bzw. PSK_e umhüllt (5.6.7 Punkt 3).
    - §5.2, Punkt „Kopf jeder `.fnx`-Datei“: verweist auf 5.6.2 und nennt Magic, Formatversion, Art, Bereichsart, reserviertes Byte, Epoche (Inhalt 0), Nonce-Präfix, Klartextlänge und beim Manifest die Umhüllung. „Schlüssel-ID“ entfällt.
    - Der Punkt „Algorithmen“ bleibt, wie ihn PR 1 geprüft hat (AC 025 (PR 1)).
  - **Nachweis:** `test/docs/storage_domain_docs_test.dart`:
    - §5.1 enthält `blobId` und `5.6.3`, aber nicht `Datei-ID`;
    - §5.2 enthält `5.6.2`, aber nicht `Schlüssel-ID`.
    - Dazu eine Durchsicht.

- **AC-089** – FS §5.5, §6, §7, §9, §10 und §11 (Domänenteil; Fassung 4, Abschnitt 13, und Hinweise der Prüfer)
  - **Dann:**
    - §5.5:158 nennt statt `SharedStorageItem`/`PrivateStorageItem` die getrennten Bereichstypen `SharedArea`/`PrivateArea` (`ManifestArea`) und `StorageItem`. Der Test „PSK und private Manifeste erreichen den Familienraum nie“ bleibt als S3-Vormerkung.
    - §6: gefasst nach 5.5 (Regel unter 14):
      - „einmal privat“ = Stichtag gesetzt und erreicht;
      - eine Erstangabe gilt nur, solange der private Bereich nie benutzt wurde;
      - Zurücknehmen = ab sofort privat (F12).
      - Der Widerspruch FS:505 gegen FS:513-515 ist aufgelöst.
    - §7: Die Signaturen der Rechte aus 5.4 lauten `canConfigureStorage`, `canWriteArea`, `canDeleteStorageItem`, `canRenameStorageItem`, `canReplaceStorageItem` und `canReadPrivateArea`. Der Satz nennt: Moderatoren schreiben fremde private Bereiche nie; im privaten Bereich zählt `actor == areaOwner`, nicht `owner`.
    - §9 enthält sinngemäß: „Das App-Kontingent prüft nur neue Inhalte; Löschen und Umbenennen sperrt die App nie (Nextcloud kann einen Manifest-PUT bei vollem Server mit 507 ablehnen)“. Dazu: 1 GB = 2^30 Byte (F2); Anhänge im Kontingent kommen mit S5.
    - §10: Operationen statt ganzer Fassungen, `replace` mit `expectedBlob` und `conflict`, höchstens 8 Versuche mit Pausen bis 7,8 s, Verweis auf 5.6.6.
      - Der Satz zu verwaisten Blobs (FS:582-583: „älter als 24 h“, „räumt ein Moderator-Gerät auf“) verweist auf die Vormerkung S4: Aufräumen verwaister Blobs nur über die `lastSeen`-Kette, umgesetzt mit S4. Die 24-Stunden-Regel und das Moderator-Gerät stehen dort nicht mehr als geltende Regel von S1.
    - §11: eingefrorene Regeln v1 (`StorageNames`, `StorageTypesV1`) statt „aus `AttachmentPolicy`“.
    - §8 und §12 bleiben in 2a unverändert (2b).
  - **Nachweis:** `storage_domain_docs_test.dart`:
    - §5.5 ohne `SharedStorageItem` und ohne `PrivateStorageItem`, mit `StorageItem`, `SharedArea`, `PrivateArea` und `ManifestArea`;
    - §6 mit `Stichtag gesetzt und erreicht`, `nie benutzt` und `ab sofort privat`, ohne `Ist ein Mitglied einmal privat`;
    - §7 mit allen sechs Namen und `actor == areaOwner`, ohne die alten Signaturen `canDeleteStorageItem(owner, me, isModerator)` und `canReadPrivateArea(target, me, today)`;
    - §9 mit `507`, `S5` und `2^30` (bzw. `1 073 741 824`);
    - §10 mit `expectedBlob`, `conflict`, `lastSeen`, `S4` und `5.6.6`, ohne `älter als 24 h` und ohne `räumt ein Moderator-Gerät auf`;
    - §11 mit `StorageTypesV1` und `StorageNames`, ohne die Zeichenfolge `` Namensbereinigung aus `AttachmentPolicy` `` (mit den Backticks um `AttachmentPolicy`, wie in FS:592).
    - Dazu eine Durchsicht.

- **AC-096** – FS 5.6.6: Tabellenzeilen `create` und `replace` folgen der Umsetzung (neu; offener Punkt der letzten Runde)
  - **Gegeben:** Tabelle der Operationen in FS 5.6.6 (FS:364-369).
  - **Dann:**
    - Zeile `create`: Die Prüfung zu `invalid:enc` nennt auch `size` außerhalb 0 bis 1 099 511 627 776 (2^40), z. B. „`size` < 0 oder > 1 099 511 627 776 oder `enc ≠ sealedLength(size)` → `invalid:enc`“ (K-7, AC-047 Schritt 7).
    - Zeile `replace`: Die erste Prüfung nennt auch den Ordner, z. B. „fehlt, gelöscht oder ein Ordner (keine Datei mit dieser `id`) → `notFound`“ (Q-01 (d) der Vorlage, AC-049); die Prüfung zu `invalid:*` nennt `size` außerhalb des Bereichs wie bei `create` (AC-049).
    - Die übrigen Zeilen und die Reihenfolge der Prüfungen bleiben, soweit sie AC-047 bis AC-050 entsprechen. Die Prüfungen von PR 1 (AC 025 (PR 1)) bleiben grün.
  - **Nachweis:** `storage_domain_docs_test.dart`: Die Tabellenzeile, die mit `` | `create( `` beginnt, enthält `invalid:enc` und `1 099 511 627 776` oder `2^40`; die Zeile, die mit `` | `replace( `` beginnt, enthält `Ordner` und `notFound`. Dazu eine Durchsicht.

- **AC-097** – E-74: eigener Nachtrag „S1, PR 2a“ (neu)
  - **Gegeben:** `docs/ENTSCHEIDUNGEN.md`.
  - **Dann:**
    - Überschrift von E-74 und der Nachtrag vom 13.12.2026 (PR 1, :484-496) bleiben zeichengleich, auch „(Bestätigung durch den Herausgeber erbeten)“ an den benannten Abweichungen. AC 026 (PR 1) bleibt grün.
    - Im Abschnitt E-74 steht nach dem Nachtrag von PR 1 ein neuer Aufzählungspunkt auf oberster Ebene, der mit `**Nachtrag 15.12.2026 (#715, S1 PR 2a):**` beginnt. Er nennt:
      - die neuen Dateien in `lib/domain/storage/` und die Speicherrechte in `lib/domain/permissions.dart`; nichts ist verdrahtet;
      - den Schalter `StorageFlags.enabled = false` mit der Freigabe-Bedingung (5.7);
      - `ManifestGuard` gegen Replay und Gabelung, mit dem Rest-Risiko ohne `lastSeen`; den Einbau in den Writer bringt PR 2b;
      - die Teilung von PR 2 in 2a und 2b (Entscheidung des Herausgebers vom 15.12.2026); 2b bringt `StorageRemote`, `ManifestWriter`, `BlobUploader` und `FakeNextcloud` und schließt #715;
      - D-1 (in der Fassung für 2a, sachlich wie oben: in 2a ist nur `test/architecture_storage_test.dart` geändert, Kommentar Z. 9 nachgezogen und neue Tests; keine Zeile mit `test(` oder `expect(` entfällt oder ändert sich; `test/docs/storage_format_docs_test.dart` bleibt unverändert, seine Anpassung folgt mit PR 2b), D-2, D-4, D-5, K-2, K-3, K-4, K-7 und K-8, je mit Kennung und Kurzbeschreibung, als „bestätigt (Herausgeber, 14.12.2026)“; für D-1 steht dort wörtlich „D-1 bestätigt (Herausgeber, 14.12.2026); in 2a nur der Teil zu `test/architecture_storage_test.dart`, der Teil zu `storage_format_docs_test.dart` folgt mit PR 2b“ (Wortlaut bestätigt (Herausgeber, 15.12.2026));
      - D-3, K-1, K-5 und K-6 als „folgen mit PR 2b“;
      - A-05: Die Abweichungen von STD-CODE-06 (Ausnahmen ohne `cause`) und STD-CODE-04 (benannte Pflichtparameter statt Objektparameter bei mehr als 4 Parametern) aus PR 1 gelten für die neuen Typen von 2a, „bestätigt (Herausgeber, 14.12.2026)“. Die Bestätigung steht nur in diesem Nachtrag, nicht im Text von PR 1.
    - Der Abschnitt E-74 enthält nicht „Bestätigung durch den Herausgeber bei der Freigabe offen“ (AC 026 (PR 1)).
  - **Nachweis:** `storage_domain_docs_test.dart`: genau eine Überschrift `## E-74 ` (Zeichengleichheit prüft AC 026 (PR 1)); der Nachtrag-Punkt enthält `15.12.2026`, `#715`, `PR 2a`, `PR 2b`, `StorageFlags.enabled = false`, `ManifestGuard`, `lastSeen`, `permissions.dart`, `D-1`, `D-2`, `D-4`, `D-5`, `K-2`, `K-3`, `K-4`, `K-7`, `K-8`, `STD-CODE-04`, `STD-CODE-06` und `bestätigt (Herausgeber, 14.12.2026)`; der Abschnitt E-74 enthält weiter `**Nachtrag 13.12.2026 (#715, S1 PR 1):**` und `(Bestätigung durch den Herausgeber erbeten)`. Unverändertheit der übrigen Zeilen: Diff aus AC-085. Dazu eine Durchsicht der Kurzbeschreibungen, besonders D-1.

- **AC-092** – Codetestplan, Zeile #715 (Stand 2a)
  - **Gegeben:** `User E2E Test/Codetestplan_Offene_Issues.md`.
  - **Dann:**
    - Es gibt weiterhin genau eine Zeile, die mit `| #715` beginnt.
    - Die Bezeichnung in ihrer ersten Spalte nennt nicht mehr „PR 1 von 2 (Format v1, StorageCrypto)“, sondern PR 1 und PR 2a, z. B. `#715 Familienspeicher S1, PR 1 und 2a (Format v1, StorageCrypto, Domäne)`.
    - Sie nennt zusätzlich zum Stand von PR 1:
      - die Testdateien von 2a: `manifest_codec_test.dart`, `manifest_view_test.dart`, `manifest_ops_test.dart`, `storage_permissions_test.dart`, `storage_key_ring_test.dart`, `storage_quota_test.dart`, `privacy_rule_test.dart`, `storage_paths_test.dart`, `manifest_benchmark_test.dart` und `storage_domain_docs_test.dart`, dazu AC-035 bis AC-037 in `test/architecture_storage_test.dart`;
      - die Chrome-Läufe (DDC und Wasm) für alle browserfähigen Testdateien von 2a (Liste aus Pflicht-Nachweis 4) und die Ausnahmen nach D-5 (Wort `ausgenommen`);
      - die Pflichtläufe (`flutter analyze`, `flutter test`, `dart tool/check_lib_size.dart`).
    - Die Lücke nennt statt „Teile von PR 2: …“ den Datenteil mit Fake (PR 2b: `StorageRemote`, `ManifestWriter`, `BlobUploader`, `FakeNextcloud`) und S2 bis S5. Zum Replay derselben Epoche nennt sie `ManifestGuard` als umgesetzt in 2a und den Einbau in den Writer mit PR 2b.
    - Als nicht ausführbar vermerkt sind: Firefox, Safari, Release-Build im Browser, Geräte.
    - Die Stand-Zeile beginnt mit `Stand: 2026-12-15 (Eintrag #715, PR 2a)` und enthält weiterhin `2026-12-13`.
    - AC 029 (PR 1) bleibt grün.
  - **Nachweis:** `storage_domain_docs_test.dart` (Zeile nennt die zehn Dateinamen, `--platform chrome`, `--wasm`, `ausgenommen`, `flutter analyze`, `PR 2b`, `S2 bis S5`, `ManifestGuard`, `Firefox`, `Safari`, `Release-Build`, `Geräte` und enthält weder `PR 1 von 2` noch `Teile von PR 2:`; Stand-Zeile).

- **AC-095** – `docs/ARCHITEKTUR.md`: Baum nach 2a (Domänenteil, Q-02 der Vorlage)
  - **Gegeben:** `docs/ARCHITEKTUR.md`, deren Baum nur die Symbole von PR 1 nennt (AC 027 (PR 1)).
  - **Wenn:** 2a die Datei nachzieht.
  - **Dann:**
    - Im Baum nennt der Eintrag `domain/storage/` zusätzlich die neuen Typen von 2a, mindestens die in dieser Anforderung festgelegten: `StorageFlags`, `StorageItem`, `ManifestGuard`, `ManifestView`, `StorageTree`, `ManifestOps`, `StorageKeyRing` und `StoragePaths`; weitere Namen nach Entwurf.
    - Der Eintrag `data/storage/` bleibt in 2a unverändert (2b).
    - Die Prüfungen von PR 1 (AC 027 (PR 1)) bleiben grün.
  - **Nachweis:** `storage_domain_docs_test.dart` (Begriffstest: die Datei enthält `StorageFlags`, `StorageItem`, `ManifestGuard`, `ManifestView`, `StorageTree`, `ManifestOps`, `StorageKeyRing` und `StoragePaths`). Dazu eine Durchsicht.

- **AC-093** – PR-Text (Fassung für 2a)
  - **Dann:** Der PR-Text enthält:
    - `Refs #715` und `Refs #120`; kein `Closes`, `Fixes` oder `Resolves` zu #715 oder #120;
    - den Hinweis „gestapelt auf #751“ (Basis `feat/715-storage-format`) und dass PR 2b gestapelt auf 2a folgt und #715 schließt;
    - die Teilung von PR 2 in 2a und 2b (Entscheidung des Herausgebers vom 15.12.2026);
    - D-1 (Fassung für 2a, sachlich wie in AC-097), D-2, D-4, D-5, K-2, K-3, K-4, K-7 und K-8, mit dem Vermerk der Bestätigung durch den Herausgeber (14.12.2026); D-3, K-1, K-5 und K-6 als „folgen mit PR 2b“;
    - die Abweichungen von STD-CODE-06 und STD-CODE-04 wie in PR 1, soweit sie für die neuen Typen gelten, mit dem Vermerk der Bestätigung durch den Herausgeber (14.12.2026; A-05);
    - die Vormerkungen mit Domänenbezug (Abschnitt „Umfang“); die vollständige Liste für S2 bis S5 folgt im PR-Text von 2b;
    - „nicht getestet“: Firefox, Safari, Release-Build im Browser (dart2js `-O4`), Geräte;
    - die Messwerte aus AC-086 mit Budget;
    - die Zahlen der ganzen Suite vorher und nachher, die Chrome-Läufe (Zahl je Lauf, Versionen) und das Ergebnis der Befehle aus AC-085.
  - **Nachweis:** Durchsicht durch den Orchestrator (Ausnahme von STD-TEST-01, bestätigt in Q-04 der Vorlage).

## Nicht-funktionale Anforderungen

- **Performance:**
  - **Datenmengen:** Manifest bis 10 000 Einträge bzw. 16 MiB; üblich sind 10 bis 2 000 Einträge. 10 000 typische Einträge (AC-086) sind rund 4,4 MB, 10 000 größte ehrliche Einträge 13,57 MB (AC-042).
  - **Budget** (macOS arm64, VM/JIT, Entwicklungsrechner; gemessen nach AC-086 als Maximum über 5 Läufe nach 1 Aufwärmlauf, ohne harte Schranke im Test):
    - `ManifestOps.apply` mit 4 Operationen auf 1 000 Einträge: < 100 ms (Fassung 4, Risiko 3; Hinweis der Prüfer, Iteration 5).
    - `ManifestOps.apply` mit 4 Operationen auf 9 999 Einträge: < 1 000 ms (linear zum 1 000er-Budget).
    - `ManifestOps.apply` mit einem `create` unter D10 000 einer Kette aus 10 000 Ordnern (Tiefenprüfung über den ganzen Weg, K-8): < 100 ms.
    - `ManifestView` über 10 000 typische Einträge und über eine Kette aus 10 000 Ordnern: je < 100 ms.
    - Laufzeit- und Speicherbudget der Writer-Runde (< 1 000 ms; Speicher ≤ 10 × Klartextgröße, bestätigt am 14.12.2026) gelten unverändert und werden in 2b gemessen.
  - **Laufzeitverhalten:**
    - `apply`, Codec und `ManifestView` sind linear in der Zahl der Einträge (Lookups über `Map`/`Set`, STD-PERF-02).
    - `ManifestView` berechnet die Tiefen einmal je Manifest mit Cache und Zykluserkennung (O(n)); die Tiefenprüfung bei `create` geht den Weg einmal ungekürzt mit Zykluserkennung (O(Tiefe), höchstens n) (K-8). Damit kann ein Angreifer mit einer langen Kette oder einem großen Zyklus im entfernten Manifest (TB1) die Anzeige nicht quadratisch machen, und `apply` bleibt linear je Operation.
    - Keine Operation ist quadratisch über alle Einträge; z. B. prüft `notEmpty` über einen Index der Kinder oder einen einzigen Durchlauf.
    - `StorageKeyRing`: höchstens 1 000 Epochen, Schlüsselvergleich O(32) ohne frühen Abbruch.
  - **Event-Loop (STD-PERF-05):** In S1 ist nichts verdrahtet. `Isolate.run`/`compute` mit begrenzter Parallelität kommt mit S2 (Vormerkung, PR-Text von 2b).

- **Sicherheit:**
  - **Datenklassen:**
    - Geheimnisse: DEK (`key` im Manifest-Eintrag), Bereichsschlüssel (FSK/PSK) im `StorageKeyRing`.
    - Personenbezogen: Namen, Matrix-IDs (auch von Kindern), Zeitstempel im Manifest, „privat ab“ eines Kindes.
    - Metadaten, die der Server später sieht: Pfade mit zufälligen IDs (aus `StoragePaths`).
  - **Regeln:**
    - Deny by default in allen Rechten (STD-SEC-02); `canReadPrivateArea` ist nur in den Fällen aus AC-055 wahr.
    - Jede Operation prüft zuerst `canWriteArea`.
    - Fail-closed im Codec: jeder Verstoß gegen eine Strukturregel ergibt `invalid` für das ganze Manifest (L2); `apply` wirft bei Formverstößen keine Ausnahme und gibt keinen `ArgumentError` aus `sealedLength` weiter (K-7).
    - Zufall nur über `StorageRandom.secure()` im Produktivcode (AC-036).
    - Pfade nur aus geprüften IDs, `root` und Familien-ID (STD-SEC-07, AC-062).
    - Keine Geheimnisse in `toString()` und Ausnahmen (STD-SEC-04): `StorageKeyRing` gibt keine Schlüssel aus, `StorageItem` und Fehler des Codecs nennen keinen `key` und keinen Klartext. Das prüft das Code-Review.
    - Die Domäne protokolliert nicht: Codec, `ManifestGuard`, `ManifestView`, `ManifestOps`, `StorageKeyRing`, Rechte und Regel unter 14 schreiben keine Logzeile (K-5 der Vorlage; die Zeile schreibt in 2b nur der Writer). Das prüft das Code-Review.
    - Vorbedingung an der Vertrauensgrenze im Dart-Doc von `WriteContext`, `ManifestView` und den Speicherrechten: `areaOwner` ist die Matrix-ID der Person des Bereichs; die Domäne kann die Zuordnung `personId` → Matrix-ID nicht prüfen (Zuordnung ab S2/S3 aus bestätigtem Zustand).
    - Vorbedingung im Dart-Doc von `StorageKeyRing`: ein Ring je Bereich, mit der Folge eines falschen Rings nach R13 des Entwurfs; die technische Bindung (Bereich am Ring geprüft) ist Sicherheitsanforderung für S2 (A-06).
    - Keine echten oder echt wirkenden Geheimnisse in Testdateien; der secrets-Check des Quality-Gates bleibt grün.
    - Schichten: `lib/domain/storage/` importiert nichts aus `lib/data/`, `lib/app/`, `lib/features/` und `lib/ui/`; `lib/app`, `lib/features` und `lib/ui` importieren die Speicherschicht nicht direkt (AC 022 (f) (PR 1)).
  - **Bedrohungsmodell (STRIDE je Vertrauensgrenze, soweit 2a):**

    | Vertrauensgrenze | S | T | R | I | D | E |
    |---|---|---|---|---|---|---|
    | **TB1** Manifest-Klartext → Codec/`ManifestGuard`/`ManifestView` (untrusted, ab 2b aus Nextcloud über `openManifest`) | Abweichendes `family`/`area`/`epoch` im JSON → `contextMismatch` (AC-039) | Zurückgespielte oder gegabelte Fassung → `ManifestGuard` (`rollback`, AC-043); Rest: Gerät ohne `lastSeen` (Risiko 5) | `by`/`ts` sind selbst behauptet; Beleg über `storage_item` (S2) | Fehler tragen nur die Fehlerart, keinen Klartext | > 10 000 Einträge → `tooLarge`; lange Ketten und große Zyklen → Tiefen einmal je Manifest mit Cache (O(n)), Einzelberechnung O(Tiefe) mit Zykluserkennung (K-8, AC-044, AC-045, AC-086) | Gefälschtes `owner` im gemeinsamen Manifest verschafft nur in der eigenen App Rechte (Risiko 14); im privaten Bereich zählt nur `actor == areaOwner` (AC-053); fremder `owner` im privaten Bereich → „nicht nutzbar“ (AC-044) |
    | **TB2** Aufrufer → `ManifestOps`/Rechte/`PrivacyRule`/`StoragePaths` (in 2a nur Tests, ab S2 Oberfläche und Ereignisse) | Fremder `actor` → `canWriteArea`, `canDelete…` (AC-052 bis AC-054); Nicht-Moderator ändert „privat ab“ nicht (AC-060) | Namen nur als Fixpunkt, Typ nach Allowlist, `enc` und `size` geprüft (AC-047); Formverstöße ohne eigene Prüfung fängt die Selbstprüfung in 2b (K-7) | `by`, `ts` je Änderung gesetzt (STD-DI-01) | — | Grenzen für Einträge und Tiefe (AC-047); keine Ausnahme bei `size` außerhalb (AC-047, AC-049); ungültige IDs/`root` → `ArgumentError` ohne Pfad (AC-062) | Moderator schreibt nie in fremde private Bereiche oder Anhänge (AC-052); Moderator liest einen privaten Bereich nur vor dem Stichtag (AC-055); `privateFrom` kann nach Erreichen nicht in die Zukunft verlegt werden (AC-060) |
    | **TB5** Produktivcode → Zufallsquelle | Schwache Quelle über `random:` → Architekturregel (AC-036) | — | — | Vorhersagbare Nonce/DEK ausgeschlossen | — | — |
    | **TB7** Schlüsselmaterial → `StorageKeyRing` (ab S2 aus `storage_key`-Ereignissen) | Abweichender Schlüssel für bekannte Epoche → `conflict`, alter bleibt (AC-056) | Puffer des Aufrufers verändert den Ring nicht (Kopien, AC-056) | — | Schlüssel nicht in `toString()`; Vergleich ohne frühen Abbruch | > 1 000 Epochen → `limit` | Falscher Ring für einen Bereich (R13 des Entwurfs): in S1 nur Vorbedingung „ein Ring je Bereich“ im Dart-Doc mit dieser Folge, kein Produktivaufrufer (`StorageFlags.enabled = false`); Bereich am Ring geprüft ab S2 (A-06) |

- **Dokumentation:**
  - Dart-Doc (`///`) für alle öffentlichen Symbole der neuen Dateien und die neuen Rechte (STD-DOC-01): Zweck, Parameter, Rückgabe und Fehler. Dazu:
    - bei `ManifestOps.apply` die Grenze aus K-7 (Formverstöße ohne eigene Prüfung fängt die Selbstprüfung des Writers, 2b);
    - bei `StorageTree.depthOf` die Definition aus K-8 (Tiefe ohne Obergrenze, „keine Tiefe“ bei kaputter Kette oder Zyklus), die Zykluserkennung und den Aufwand der Einzelberechnung und der Berechnung je Manifest;
    - bei `StorageKeyRing` „ein Ring je Bereich“ (Lösung 5.2; L-17 des Entwurfs) und die Folge eines falschen Rings nach R13 des Entwurfs (A-06);
    - bei `StorageFlags` die Freigabe-Bedingung (AC-035);
    - bei `WriteContext`, `ManifestView` und den Speicherrechten die Vorbedingung zu `areaOwner`.
  - Kommentare erklären das Warum und lösen die Muster aus AC 023 (PR 1) und AC-036 nicht fälschlich aus (Regeln prüfen ohne Kommentare, Zeichenketten aber mit).
  - Doku-Dateien nach AC-088, AC-089, AC-092, AC-095, AC-096 und AC-097. Datum der Doku: 2026-12-15 (Tag der Teilungsentscheidung und dieser Anforderung), unabhängig vom Umsetzungstag; bestätigt (Herausgeber, 15.12.2026).
  - Kein CHANGELOG und kein `docs/adr/`: Die Entscheidung steht als E-74-Nachtrag (wie in PR 1).
  - Commit nach Conventional Commits, z. B. `feat(storage): …`.

## Teststrategie

**Test-first (STD-TEST-02):**
- Die acht Domänentests und die Fixture liegen als Entwurf schon vor (nicht verfolgt). Sie werden an die AC dieser Anforderung angeglichen (Testnamen mit AC-ID, Fälle vollständig); fehlende Tests (AC-035 bis AC-037, AC-046, Doku-Test, Laufzeitmessung) werden vor dem Code geschrieben. Das Rot wird gegen fehlende Dateien bzw. leere Stubs belegt.
- Deterministisch und ohne Netz (STD-TEST-04): Zufall nur über eingeschleuste `StorageRandom` bzw. `Random` mit Saat; `now` und `today` übergeben; keine echte Zeit außer der reinen Messung in AC-086; kein `.only`/`.skip`.
- Bestehende Tests werden nicht abgeschwächt (D-1 in der Fassung für 2a).
- **Browserfähigkeit:** Jede neue Testdatei außer den Ausnahmen aus D-5 importiert weder `dart:io` noch `dart:isolate` und hat kein `@TestOn`; ebenso `test/fixtures/storage/storage_items.dart` und neue Hilfen unter `test/fixtures/storage/`. Die Dateien tragen den Kopfkommentar wie in PR 1 („Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`“).

| AC | Ebene | Datei | Chrome DDC + Wasm (Pflicht-Nachweis 4) |
|---|---|---|---|
| AC-035 bis AC-037 | Architektur mit Selbsttest und Positivprobe | `test/architecture_storage_test.dart` (ergänzt) | nein (D-5, `dart:io`) |
| AC-038 bis AC-043 | Unit, Grenz- und Negativfälle | `test/domain/storage/manifest_codec_test.dart` (AC-043 ggf. eigene Datei) | **ja** |
| AC-044, AC-045 | Unit, auch Kette aus 10 000 Ordnern und Zyklen | `test/domain/storage/manifest_view_test.dart` | **ja** |
| AC-046 (Domänenteil), AC-047 bis AC-051 | Unit, je Zeile der Tabelle 4.6 | `test/domain/storage/manifest_ops_test.dart` | **ja** |
| AC-052 bis AC-055 | Unit, Entscheidungstabellen | `test/domain/storage/storage_permissions_test.dart` | **ja** |
| AC-056 | Unit; Bereichsbindung nach A-06 per Code-Review | `test/domain/storage/storage_key_ring_test.dart` | **ja** |
| AC-057, AC-058 | Unit, Werte ab 2^32 | `test/domain/storage/storage_quota_test.dart` | **ja** |
| AC-059, AC-060 | Unit, Entscheidungstabelle | `test/domain/storage/privacy_rule_test.dart` | **ja** |
| AC-061, AC-062 | Unit | `test/domain/storage/storage_paths_test.dart` | **ja** |
| AC-085 | Befehl + Bestandstest | `git diff`, `test/tool/removed_paths_test.dart` | – |
| AC-086 (Domänenteil) | Messung | `test/data/storage/manifest_benchmark_test.dart` (`@TestOn('vm')`) | nein (D-5) |
| AC-088, AC-089, AC-092, AC-095, AC-096, AC-097 | Datei-Lesetest + Durchsicht | `test/docs/storage_domain_docs_test.dart`; `test/docs/storage_format_docs_test.dart` unverändert grün | nein (D-5, `dart:io`) |
| AC-093 | Durchsicht | PR-Text | – |

Legt der Entwurf weitere Testdateien an (z. B. eine eigene Datei für `ManifestGuard`), gehören sie ohne eigenes D-x ebenfalls in die Chrome-Läufe.

**Pflicht-Nachweise** (Befehl und Ausgabe im Testbericht):
1. `flutter analyze`: keine Befunde.
2. `flutter test` (ganze Suite): 0 fehlgeschlagen.
   - Zahlen vorher (`c02970cd`: 5281 bestanden, 130 übersprungen) und nachher.
   - Vorher- und Nachher-Zahl stammen vom selben Rechner mit derselben Flutter-Version; weicht die neu gemessene Vorher-Zahl von A-13 ab, gilt die neu gemessene.
   - Die Differenz entspricht den neuen Tests.
   - Kein bestehender Test abgeschwächt (D-1).
3. `dart tool/check_lib_size.dart`: grün (höchstens 1 000 Zeilen je Datei).
4. Chrome-Läufe, beide grün, mit allen browserfähigen Testdateien von 2a und zur Kontrolle denen von PR 1:
   - `flutter test --platform chrome test/domain/storage/manifest_codec_test.dart test/domain/storage/manifest_view_test.dart test/domain/storage/manifest_ops_test.dart test/domain/storage/storage_permissions_test.dart test/domain/storage/storage_key_ring_test.dart test/domain/storage/storage_quota_test.dart test/domain/storage/privacy_rule_test.dart test/domain/storage/storage_paths_test.dart test/data/storage/storage_crypto_vectors_test.dart test/domain/storage/fnx_format_test.dart test/domain/storage/storage_format_v1_test.dart`
   - derselbe Lauf mit `--wasm`
   - Die Liste wird um jede weitere neue browserfähige Testdatei des Entwurfs ergänzt.
   - Für die Verschiebungsfalle (AC-041, AC-057) zählt der DDC-Lauf (Festlegung 3).
   - Die Zahl der im Browser gelaufenen Tests je Lauf steht im Bericht; sie entspricht der VM-Zahl dieser Dateien (kein Test im Browser ausgelassen).
   - Der Bericht nennt die Versionen von Flutter, Dart und Chrome.
5. Rot-Gegenprobe nach STD-TEST-02.
6. AC-085: `git diff --name-status c02970cd...HEAD`, `git diff c02970cd...HEAD -- test/`, `git diff c02970cd...HEAD -- lib/domain/storage/storage_area.dart` und `git diff c02970cd...HEAD -- docs/ENTSCHEIDUNGEN.md`.
7. AC-086: Ausgabe von `flutter test test/data/storage/manifest_benchmark_test.dart` mit allen Messwerten, als Einzellauf ohne parallel laufende Testdateien.

**Kein** `tool/e2e.sh` (keine Matrix-Abläufe, kein Container).

**Nicht ausführbar hier** (als „nicht getestet“ zu führen, nie als bestanden): Firefox, Safari, Chrome mit Release-Build (dart2js `-O4`), Geräte.

## Erwartete Änderungsbereiche

**Neu (`lib/domain/storage/`):**
- `storage_flags.dart` (ca. 15)
- `storage_item.dart` (ca. 150 bis 180)
- `manifest_codec.dart` (ca. 240 bis 250)
- `manifest_view.dart` (ca. 100 bis 170)
- `manifest_ops.dart` (ca. 230 bis 290)
- `storage_key_ring.dart` (ca. 80)
- `storage_quota.dart` (ca. 80)
- `privacy_rule.dart` (ca. 110 bis 120)
- `storage_paths.dart` (ca. 100 bis 120)

**Geändert (`lib/`):**
- `lib/domain/permissions.dart` (+ ca. 60 bis 80)
- `lib/domain/storage/storage_area.dart` (Kommentarzeile 4; bei einem neuen `==` auch Z. 11–12; ggf. Ergänzungen)

**Tests:**
- neu (bzw. aus dem Entwurfsstand übernommen): unter `test/domain/storage/` `manifest_codec_test`, `manifest_view_test`, `manifest_ops_test`, `storage_permissions_test`, `storage_key_ring_test`, `storage_quota_test`, `privacy_rule_test`, `storage_paths_test`; `test/fixtures/storage/storage_items.dart`; `test/data/storage/manifest_benchmark_test.dart`; `test/docs/storage_domain_docs_test.dart`;
- geändert (D-1, Fassung für 2a): `test/architecture_storage_test.dart` (AC-035 bis AC-037, Kommentar Z. 9).

**Doku:**
- `docs/NEXTCLOUD_FAMILIENSPEICHER.md` (§5.1, §5.2, §5.5, Tabelle 5.6.6, §6, §7, §9, §10, §11)
- `docs/ENTSCHEIDUNGEN.md` (nur neuer Nachtrag PR 2a)
- `User E2E Test/Codetestplan_Offene_Issues.md` (Zeile #715, Stand-Zeile)
- `docs/ARCHITEKTUR.md` (Baum `domain/storage/`)

**Größe:** 11 Dateien in `lib/` (9 neu, 2 geändert) mit etwa 1 150 bis 1 400 Zeilen; 11 neue und 1 geänderte Testdatei mit etwa 1 800 bis 2 200 Zeilen; 4 Dokumente.

## Annahmen

- **A-02:** `lib/domain/permissions.dart` importiert für die neuen Rechte Typen aus `lib/domain/storage/` (`StorageArea`, `PrivateFrom`). Damit erreicht `lib/app`/`lib/features` die Speicherdomäne nur transitiv über `permissions.dart`. AC 022 (f) (PR 1) prüft direkte Importe und bleibt erfüllt; Fassung 4 (Abschnitt 3 und 7) legt den Ort der Rechte so fest.
- **A-03:** `ManifestOps.apply` wendet die Operationen einer Liste nacheinander auf die fortlaufende Kopie an (AC-051). Fassung 4 nennt „Ergebnis je Operation“ und „eine abgelehnte bricht die übrigen nicht ab“, das schließt die Reihenfolge ein.
- **A-05:** Bestätigt (Herausgeber, 14.12.2026). Die in PR 1 zur Bestätigung vorgelegten Abweichungen gelten sinngemäß für die neuen Typen von 2a und werden im E-74-Nachtrag PR 2a (AC-097) und im PR-Text (AC-093) genannt:
  - STD-CODE-06: Ausnahmen ohne `cause`, z. B. eine Ausnahme des Codecs, falls der Entwurf eine einführt;
  - STD-CODE-04: benannte Pflichtparameter statt Objektparameter bei mehr als 4 Parametern, z. B. bei `canReadPrivateArea`, `WriteContext` und der Operation `create` für Dateien.
- **A-06 (bestätigt (Herausgeber, 15.12.2026), Variante 1):** Bereichsbindung des `StorageKeyRing` wie im geprüften Entwurf, Vorbedingung „ein Ring je Bereich“ im Dart-Doc, Restrisiko R13; die geprüfte Bindung folgt in S2. Der Auftrag lautet wörtlich „AC-056 (StorageKeyRing, mit der Bereichsbindung aus dem Entwurf)“. Maßgeblich ist damit der Entwurf `build/qg-input/pr2-vorlage/design.md`:
  - Der Ring hat in S1 keinen Bereich: „Bereich am `StorageKeyRing` in S1“ steht unter „Verworfen (gesamt)“ (Z. 144–145).
  - Die Bindung besteht als Vorbedingung „ein Ring je Bereich“ (L-17, Z. 118–125; Lösung 5.2: Familienring nur für `SharedArea`, Ring der Person p nur für `PrivateArea(p)`) im Dart-Doc von `StorageKeyRing`, mit der Folge eines falschen Rings nach R13 (Z. 1296): Ein Writer für `PrivateArea(p)` mit dem Familienring legt bei der Ersteinrichtung das private Manifest unter dem FSK an; die Selbstprüfung besteht, und alle Mitglieder mit FSK können die Inhaltsschlüssel (`key`) und die privaten Inhalte lesen.
  - Die technische Bindung (Writer und Ring je Bereich gemeinsam erzeugt, Bereich am Ring geprüft, Test-Fixtures dann mit getrennten Ringen je Bereich) ist als Sicherheitsanforderung mit Test für S2 vorgemerkt (Z. 1265–1266; R13, Z. 1296).
  - Folge für 2a: Die Erwartungen von AC-056 bleiben wie in der Vorlage, der Ring hat keinen Bereichsparameter, und die vorhandenen Tests behalten ihren Konstruktor. Hinzu kommt nur der Dart-Doc-Punkt aus AC-056, den das Code-Review prüft.
- **A-07:** `today` und `PrivateFrom` sind reine Daten ohne Zeitzone (E-20). Die Domäne bildet sie selbst ab, ohne `calendar_event.dart` (AC 022 (d) (PR 1)).
- **A-08:** Der Codec kodiert mit `jsonEncode` (kompakt, ohne Leerraum) oder einem gleichwertigen Encoder des SDK. AC-042 misst die Größe selbst.
- **A-11:** `storage_key_ring.dart` importiert `lib/data/storage/` nicht; `keyFor` passt strukturell zum Typ `StorageKeyLookup` aus `storage_crypto.dart` (AC-056). Der Test darf `StorageCrypto` aus PR 1 verwenden; `package:webcrypto` 0.6.4 läuft in Chrome (DDC und Wasm) wie in PR 1 gemessen.
- **A-12:** Basis von 2a ist `c02970cd` (PR 1). Wird PR 1 vor 2a gemergt oder neu aufgesetzt, gilt als Basis der Diff-Befehle aus AC-085 der Commit, auf dem 2a aufsetzt; der Bericht nennt ihn.
- **A-13:** Die Vorher-Zahl der ganzen Suite ist der Stand von PR 1 (`c02970cd`): 5281 bestanden, 130 übersprungen, 0 fehlgeschlagen; bestätigt (Herausgeber, 15.12.2026). Ein Lauf dauert 13 bis 15 min. (In der Vorlage A-06; umnummeriert, weil A-06 hier die Bereichsbindung des Rings trägt.)
- A-01, A-04, A-09 und A-10 der Vorlage betreffen Writer, Uploader und Fake und gelten erst in 2b.

## Offene Fragen

- **Q-01** Was liefern Uploader, Writer und Domäne in Fällen, die die Lösung nicht festlegt? — beantwortet (Herausgeber, 14.12.2026): Alle Vorschläge (a) bis (d) angenommen. Für 2a gelten (c) und (d); (a) und (b) gelten in 2b.
  - (c) `effectiveLimit`/`serverBelowApp` mit `available` < −3 oder negativem `used` → `ArgumentError` (fail-closed). Eingearbeitet in AC-057.
  - (d) `replace` auf einen Ordner → `notFound` („keine Datei mit dieser `id`“). Eingearbeitet in AC-049 und AC-096.
  - (a) `BlobUploader`: zweiter 412 → `preconditionFailed` nach genau 2 PUTs (2b).
  - (b) `other`, `notFound` beim PUT und Transportausnahmen gehen unverändert nach oben (2b).
- **Q-02** Wird `docs/ARCHITEKTUR.md` in PR 2 nachgezogen? — beantwortet (Herausgeber, 14.12.2026): Ja, umgesetzt als AC-095. In 2a der Teil `domain/storage/`; `data/storage/` und der Satz zum Fake folgen in 2b.
- **Q-03** (nicht zu verwechseln mit Q-03 von PR 1) Sind `unknownEpoch` bei leerem Ring und vorhandenem Manifest und `unsupportedVersion` Sicherheitsereignisse? — beantwortet (Herausgeber, 14.12.2026): Nein, Vorschläge (a) und (b) angenommen. Betrifft K-5 und AC 084 (2b) und damit nur 2b. Für 2a folgt daraus nur: Die Domäne protokolliert nicht (Nicht-funktionale Anforderungen, Sicherheit).
- **Q-04** Gilt die Ausnahme von STD-TEST-01 aus Q-05 von PR 1 auch für AC-085 und AC-093? — beantwortet (Herausgeber, 14.12.2026): Ja, mit derselben Bedingung wie in PR 1. Gilt für AC-085 und AC-093 in der Fassung für 2a gleich.
- **Q-05** Wie behandelt `ManifestView` Löschmarken? — beantwortet (Herausgeber, 14.12.2026): `ManifestView` zeigt nur lebende Einträge, keine Löschmarken; eingearbeitet in K-8 und AC-044.
- Die Bereichsbindung des `StorageKeyRing` ist keine offene Frage mehr; sie steht als Annahme A-06, bestätigt (Herausgeber, 15.12.2026) in Variante 1.

## Abweichungen von der Vorlage

| AC / Punkt | Art | Änderung und Begründung |
|---|---|---|
| AC-035, AC-036, AC-038 bis AC-045, AC-047 bis AC-055, AC-057 bis AC-062, AC-088 | unverändert | Wortlaut der Vorlage. Verweise auf AC von 2b (AC 069 (2b), AC 070 (2b), AC 073 (2b), AC 076 (2b), AC 094 (2b)) tragen den Zusatz „2b“; AC-036 hat einen erläuternden Satz zum Selbsttest mit `BlobUploader(…)`; AC-043 nennt, dass der Einbau in den Writer in 2b geprüft wird. Keine Erwartung geändert. |
| AC-037 | gekürzt | Positivprobe nur mit den Dateien der Domäne (`manifest_codec.dart`, `manifest_ops.dart`, `storage_quota.dart`); `storage_remote.dart`, `manifest_writer.dart` und `blob_uploader.dart` entstehen erst in 2b. |
| AC-046 | geteilt | Domänenteil in 2a: Dekodieren ohne Fehler, `apply` mit verschärften `WriteRules` ergibt `[ok, invalid:type]` mit Änderung, `docx`-Einträge feldgleich; Nachweis in einem Domänentest statt `manifest_writer_test.dart`. „Genau ein PUT“ gegen den Fake ist der Writer-Teil in 2b. |
| AC-056 | ergänzt (A-06) | Testbare Erwartungen wie in der Vorlage. Die im Auftrag genannte „Bereichsbindung aus dem Entwurf“ ist nach dem Entwurf (L-17, Verworfen Z. 144–145, Vormerkung S2 Z. 1265–1266, R13) als Vorbedingung im Dart-Doc gefasst: ein Punkt für das Code-Review in AC-056, kein Bereich am Ring in S1. Annahme A-06, bestätigt (Herausgeber, 15.12.2026) in Variante 1. |
| AC-085 | angepasst | Fassung für 2a: zusätzlich keine Änderung unter `lib/data/` und `lib/core/`, an `docs/OFFEN.md` und an der FS-Statuszeile; unter `test/` ist nur `test/architecture_storage_test.dart` geändert, `test/docs/storage_format_docs_test.dart` bleibt unverändert; `docs/ENTSCHEIDUNGEN.md` hat nur hinzugefügte Zeilen (vierter Diff-Befehl). Grund: Überschrift von E-74, OFFEN und Statuszeile ändern sich erst in 2b. |
| AC-086 | gekürzt | Nur `apply` und `ManifestView` mit ihren Budgets; Writer-Runde, große Runde und Speicherbudget folgen in 2b (gleiche Datei, D-4). Reihenfolge in 2a: `apply`, dann `ManifestView`. |
| AC-089 | gekürzt, präzisiert | §5.5, §6, §7, §9, §10, §11; §8 und §12 folgen in 2b. Nachweis ergänzt um die Begriffe, die der vorbereitete Test für 2b ohnehin prüft (§5.5 Bereichstypen, §6, §7 alte Signaturen, §10 `conflict` und `5.6.6`, §11 `StorageNames`), damit 2a und 2b dieselben Prüfungen haben. Die verbotene Zeichenfolge zu §11 ist als Code-Span mit doppelten Backticks geschrieben, weil sie selbst Backticks enthält (FS:592). |
| AC-092 | angepasst | Stand 2a: Bezeichnung „PR 1 und 2a“, Testdateien von 2a, Lücke „PR 2b“ und S2 bis S5, Stand-Zeile `Stand: 2026-12-15 (Eintrag #715, PR 2a)`. Container und Umgebungsfehler der Selbstprüfung sowie der Abschluss der Zeile folgen in 2b. |
| AC-093 | angepasst | `Refs #715` statt `Closes #715`; Teilungsentscheidung; nur die D/K-Punkte von 2a, die übrigen als „folgen mit PR 2b“; Vormerkungen nur mit Domänenbezug; „nicht getestet“ ohne Container und Umgebungsfehler (2b). |
| AC-095 | gekürzt | Nur der Baum `domain/storage/`; `data/storage/` und der Satz zum Fake folgen in 2b. |
| AC-096 | neu | Offener Punkt der letzten Runde: Zeilen `create` (`size` außerhalb → `invalid:enc`, K-7) und `replace` (Ordner → `notFound`, Q-01 (d)) der Tabelle FS 5.6.6 folgen der Umsetzung. |
| AC-097 | neu | Eigener E-74-Nachtrag „S1, PR 2a“ mit den D/K-Punkten von 2a, D-1 sachlich für 2a beschrieben, und A-05 (Bestätigung von STD-CODE-04/06 im eigenen Nachtrag, nicht im Text von PR 1). Ersetzt für 2a den Teil „Nachtrag PR 2“ aus AC 090 (2b); Überschrift und Zeitangaben aus AC 090 (2b) bleiben in 2b. |
| AC 063 bis AC 084 (2b), AC 087 (2b), AC 090 (2b), AC 091 (2b), AC 094 (2b) | entfallen in 2a | Folgen in 2b (Abschnitt „Umfang“). |
| D-1 | neu gefasst | In 2a ändert sich nur `test/architecture_storage_test.dart`; der Teil zu `test/docs/storage_format_docs_test.dart` folgt mit AC 090 (2b). |
| D-4, D-5 | gekürzt | Nur die Testdateien von 2a; Ausnahmen ohne `manifest_writer_test.dart` und Fake. |
| D-3, K-1, K-5, K-6 | entfallen in 2a | Betreffen Writer, Uploader, Remote und Fake (2b), auch der Befund zur Testnaht mit `lastSeen: null`. K-7 nur mit dem Domänenteil. |
| Ort der Laufzeitmessung | eigene Festlegung, bestätigt (Herausgeber, 15.12.2026) | `test/data/storage/manifest_benchmark_test.dart` wie in der Vorlage, obwohl 2a dort nur Domänencode (`apply`, `ManifestView`) misst. Grund: 2b ergänzt dieselbe Datei um die Writer-Runden (D-4); ein Umzug zwischen 2a und 2b entfällt. |
| Nicht-funktionale Anforderungen | angepasst | Budgets nur für `apply` und `ManifestView`; Writer-Budgets als in 2b gemessen vermerkt. Sicherheitsregeln und STRIDE auf die Grenzen der Domäne beschränkt, ergänzt um TB7 (Schlüsselmaterial → Ring, mit der Vorbedingung „ein Ring je Bereich“ nach A-06) und die Regel „Domäne protokolliert nicht“ (aus K-5). Pflicht-Nachweis 8 der Vorlage (secrets-Check zu AC 063 (2b)) entfällt; der secrets-Check des Quality-Gates läuft weiter. |
| Annahmen | angepasst | A-01, A-04, A-09, A-10 nach 2b; neu A-06 (Bereichsbindung des Rings nach dem Entwurf, bestätigt (Herausgeber, 15.12.2026) in Variante 1), A-11 (Ring ohne Import der Datenschicht) und A-12 (Basis der Diffs). Die Vorher-Zahl der Suite (A-06 der Vorlage) steht als A-13; Pflicht-Nachweis 2 verweist auf A-13. |
| Doku-Datum | eigene Festlegung, bestätigt (Herausgeber, 15.12.2026) | 2026-12-15 für Nachtrag und Stand-Zeile (Tag der Teilungsentscheidung und dieser Anforderung), analog zur Regel der Vorlage „Datum der Anforderung, nicht der Umsetzung“. Hinweis für 2b: Der vorbereitete Doku-Test `build/qg-input/pr2b/test/docs/storage_domain_docs_test.dart` prüft auf 2026-12-14 (`_implDate`, Z. 10–12) und muss nachgezogen werden; dasselbe Datum steht in der vorbereiteten E-74-Überschrift in `build/qg-input/pr2b/test/docs/storage_format_docs_test.dart` (Z. 66), die 2b mit AC 090 (2b) festlegt. |
| Verweise auf AC anderer PRs | Schreibweise | Verweise auf Kriterien anderer PRs (PR 1, 2b) sind ohne Bindestrich mit Herkunft geschrieben (z. B. `AC 022 (PR 1)`, `AC 063 (2b)`, `AC 063 bis AC 084 (2b)`), damit die Kennungserkennung des Gates (`/\bAC-\d{3}\b/`) genau die 37 eigenen AC dieses Runs erfasst und keine Schein-Verknüpfungen in Tests nötig werden. |

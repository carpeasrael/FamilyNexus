# Entwürfe für Store-Texte und Datenschutzerklärung: Kontakte und Gruppen (1.3.0)

**Nicht ausgeliefert, seit der Freigabe Spiegel der ausgelieferten Dateien.** Dieser Ordner liegt bewusst außerhalb von `store/metadata/` und `store/privacy/`. Nichts hier wird von einem Workflow gelesen oder in einen Store hochgeladen. Er gehört zu K6 von #119 (E-114). Die Ersatzdateien sind mit der Freigabe (`ContactFlags.enabled == true`) nach `store/metadata/` übernommen worden und werden seither byte-gleich mitgeführt (`test/store/contacts_drafts_test.dart`). Die Abschnitte unten beschreiben die Übernahme, wie sie im Freigabe-PR erfolgt ist; offen bleiben die Entscheidungen des Herausgebers (`docs/TESTPLAN_KONTAKTE.md`, Abschnitt „Freigabe (Herausgeber)“).

## Inhalt

| Datei | Übernahme |
|---|---|
| `{ios,macos,android}/<Sprache>/description.txt` bzw. `full_description.txt` | Ersatz der gleichnamigen Datei unter `store/metadata/`, mit Abschnitt „Kontakte und Gruppen (optional, standardmäßig aus)“ |
| `{ios,macos}/<Sprache>/release_notes.txt` | Ersatz; erste Zeile `Neu in 1.3.0:` bzw. `New in 1.3.0:`; der Block 1.2.2 entfällt (4000-Zeichen-Grenze), 1.2.3 bleibt (Tests der Notizen) |
| `android/<Sprache>/release_notes.txt` | Ersatz; die ganze Datei höchstens 500 Zeichen (Play) |
| `review_notes.ios.txt`, `review_notes.macos.txt` | Ersatz von `store/metadata/{ios,macos}/review_notes.txt`; ersetzt den Satz „messages only go to invited family members“ durch Aussage und Prüfweg zu Kontakten. Herausgeber-Platzhalter (Notfall-Schlüssel des Prüfkontos) bleiben Platzhalter |
| `privacy-policy.{de,en}.contacts.md` | **Einfügungen** E1 bis E5 (keine Volltextkopie, gegen Drift) mit Zielmarke; kommen in `store/privacy/privacy-policy.{de,en}.md` |
| `STORE.md.contacts.md` | Text für `docs/STORE.md` (Datensicherheit, Altersfreigabe, Richtlinie 1.2): **Entscheidung offen**, keine Aussage |

## Kürzungen in den Review-Notizen (Entscheidung des Herausgebers)

Die Notizen sind in App Store Connect auf 4000 Zeichen begrenzt; macOS lag schon bei 4000. Der Ersatz bleibt darunter, indem er kürzt: die Zeile „Notifications“ (de und en) und den Zusatz „Standard algorithms …“; bei macOS zusätzlich die Zeile „No ads, no analytics, no tracking. Source code: AGPL-3.0.“ und den Satz „Moderators can remove members from the family.“. Wer das nicht will, kürzt an anderer Stelle.

## Prüfung (`test/store/contacts_drafts_test.dart`)

- Immer: Entwürfe vorhanden; Parität de/en der Einfügungen (Anzahl, Aufzählungen, Absätze, Zahlen); Längen (Play 500/4000, App Store 4000, Review-Notizen 4000); zitierte Beschriftungen stehen in den ARB-Dateien; Wortlisten (britisches Englisch, „DSGVO“, `store_wording_test`).
- Solange der Bereich aus ist: je Entwurfsdatei ein stabiler Kernsatz, der in `store/metadata/**`, `store/privacy/**` und in der In-App-Datenschutzerklärung **nicht** vorkommt.
- Sobald `ContactFlags.enabled == true`: die Ersatzdateien sind **byte-gleich** zum Entwurf; die Einfügungen stehen vollständig in der Datenschutzerklärung; der Altsatz „messages only go to invited family members“ ist weg; die In-App-Datenschutzerklärung enthält die neue Sektion und nicht mehr die Altaussage „nur auf diesem Gerät“.

## Bekannte Grenzen

- Ein umformulierter Text unter `store/metadata/**` (statt Übernahme) wird nicht erkannt.
- Die Byte-Gleichheit wird rot, wenn jemand `store/metadata/**` ändert, ohne den Entwurf nachzuziehen (Drift): dann beide im selben PR bewusst abgleichen. Das ist kein Fehlalarm.
- Die Entwürfe laufen **nicht** durch die Claim-Tests (`test/l10n/*_claims_test.dart`, `metadata_claims_test`, `release_notes_test`, `privacy_policy_parity_test`). Nach der Übernahme können diese rot werden (Wortlisten, Metadaten-Aussagen, Datum, Zahlen); das gehört in die Freigabe-Checkliste.
- Nicht belegt, weil nicht Sache von Agenten: Altersfreigabe und Zielgruppe, Datensicherheit/Datenschutzkennzeichen, Konformität mit Apple 1.2 und Play (Meldeweg geht an den Betreiber des **eigenen** Homeservers, E-48, nicht an den Herausgeber).
- Seit #655 enthalten die Ersatzdateien auch die übrigen Neuerungen von 1.3.0 (Kassenbuch, Avatar-Foto, Terminbearbeitung durch Moderatoren); wer `store/metadata/**` ändert, zieht den Entwurf im selben PR nach.

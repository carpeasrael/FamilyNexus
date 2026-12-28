# Kontakte und Gruppen außerhalb der Familie (Release V1.4)

Stand: 2026-10-31 · **Hinweis 2026-11-25:** E-75 und SA-11 sind inzwischen anderweitig vergeben; die Entscheidung zu diesem Konzept ist **E-114** (Phase K1 umgesetzt, Rest offen) · Status: **umgesetzt in K1 bis K6, im Code freigegeben (`ContactFlags.enabled == true`, Freigabe-PR als Draft); Herausgeber-Entscheidungen (Altersfreigabe, Datensicherheit, Richtlinie 1.2) und Release stehen aus** · Basis: Version 1.2.1 (22) · Entscheidung: E-114
· Sicherheitsabweichung: SA-14 (statt des vorgeschlagenen SA-11) · ändert E-39, ergänzt E-11, E-41, E-47, E-48

## 1. Ziel und Abgrenzung

FamilyNexus erhält **Kontakte**: andere Matrix-Konten, die nicht zur Familie gehören. Mit Kontakten kann man direkt
chatten und **Chatgruppen** gründen. Die Familie bleibt davon unberührt.

| Bereich | Familie | Kontakte und Gruppen |
|---|---|---|
| Familienchat, Einzelchats mit Mitgliedern | ✔ wie bisher | – |
| Einzelchat, Gruppenchat, Antworten, Reaktionen, Anhänge | – | ✔ |
| Termine, Zusagen, Einkaufszettel, Aufgabenlisten | ✔ wie bisher | ✘ nicht sichtbar, nicht teilbar |
| Online-Status (E-38) | ✔ wie bisher | ✘ weder senden noch empfangen |
| Mitgliederliste, Rollen, Einladungen | ✔ wie bisher | ✘ Kontakte erfahren nichts über die Familie |

**Nicht in V1.4:** Suche im Benutzerverzeichnis, Telefonbuch-Abgleich, Sprach- und Videoanrufe, öffentliche Räume und
Räume mit Beitritt per Adresse, unverschlüsselte Räume, Übernahme vorhandener Matrix-Räume des Kontos, Push (E-16 gilt
weiter: neue Nachrichten erscheinen nur bei laufender App).

**Annahme:** Das Repo nennt für V1.3 keinen Inhalt. Dieses Konzept baut auf 1.2.1 auf und hängt nicht vom
Familienspeicher (E-74) ab.

## 2. Grundsätze

Für die Umsetzung sind diese Invarianten verbindlich. Jede wird durch mindestens einen Test belegt (Abschnitt 13).

| # | Invariante |
|---|---|
| I1 | **Update ändert nichts:** Ohne ausdrückliches Einschalten verhält sich die App wie 1.2.1; Einladungen Fremder bleiben unbeantwortet und unsichtbar. |
| I2 | **Positivliste:** Ein Raum erscheint nur als Gespräch, wenn er als Familienraum, Einzelchat mit Mitglied oder bestätigter Kontakt-/Gruppenraum eingestuft ist. Alles andere bleibt unsichtbar. |
| I3 | **Einbahnstraße der Daten:** Familiendaten werden nur in den Familienraum, den privaten Raum und an Geräte beigetretener Mitglieder gesendet. Kein Sendeweg für Familiendaten nimmt eine Gesprächskennung entgegen. |
| I4 | **Kein Rückkanal:** Aus Kontakt- und Gruppenräumen entstehen keine Signale für Kalender, Einkauf, Aufgaben oder Online-Status. Ereignisse dieser Typen dort werden verworfen. |
| I5 | **Immer verschlüsselt:** Jeder Raum ist Megolm-verschlüsselt, gesendet wird nur nach Prüfung (E-27). Unverschlüsselte Räume werden nie genutzt. |
| I6 | **Zustimmung:** Niemand landet ohne eigenen Tipp in einem Gespräch mit einem Fremden. Es gibt keine automatische Annahme von Unbekannten. |
| I7 | **Erkennbare Grenze:** Gespräche außerhalb der Familie sind immer als solche gekennzeichnet (Text und Form, nicht nur Farbe). Ein Entwurf gelangt nie in ein anderes Gespräch. |
| I8 | **Familie bleibt unsichtbar:** Kontakte sehen weder Familiennamen noch Mitglieder noch den Status einer Person als Familienmitglied. |

## 3. Was die heutige Implementierung dafür verlangt

Die Analyse des Codes ergab Stellen, die bei einem einfachen Öffnen der Einzelchats die Grundsätze verletzen würden. Sie
sind **Pflichtbestandteil** der Umsetzung.

| # | Stelle | Problem | Maßnahme |
|---|---|---|---|
| B1 | `SdkMatrixGateway.invitations` | Jede Einladung ohne `is_direct` gilt als Familieneinladung. Eine Gruppeneinladung würde einem Konto ohne Familie als „Du wurdest eingeladen“ gezeigt, `acceptInvitation` machte die Gruppe zur Familie. | Familieneinladungen an `join_rules: knock` erkennen (E-12), Abschnitt 6.3. Annahme in Gateway **und** Oberfläche trennen. |
| B2 (umgesetzt mit #451, E-38 Nachtrag) | `_ensureClient` setzt kein `syncPresence` | `/sync` läuft ohne `set_presence`, der Server führt das Konto damit als online. Kontakte in gemeinsamen Räumen könnten diesen **Matrix-eigenen** Status sehen (je nach Server). E-38 verspricht aber: Status nur an die Familie. | `client.syncPresence = PresenceType.offline` setzen. Der Familienstatus läuft über Gerätenachrichten und ist nicht betroffen. |
| B3 | `ChatMapper._map` liest `event_ref` in jedem Raum | Ein Kontakt kann eine Terminkarte erzwingen: `_EventCard` zeigt zur ID den Familientermin samt Zusage-Knöpfen an, `RsvpButtons` senden in den Familienraum. | Mapper erhält `allowEventRefs`; außerhalb der Familie wird das Feld verworfen und `body` normal angezeigt. Pen-Test. |
| B4 | `ChatScreen._select` | `_ctrl` bleibt beim Gesprächswechsel gefüllt. Ein Familien-Entwurf könnte an einen Kontakt gehen, beim Rückfall auf den Familienchat (Zeile 219) ein Kontakt-Entwurf an die Familie. | Entwurf und Antwortbezug je Gespräch führen. Rückfall ohne Übernahme des Entwurfs. |
| B5 | `ShareKeysWith.crossVerified` | Raumschlüssel gehen nur an cross-signierte Geräte (`encryptToDevice`). Hat ein Kontakt kein Cross-Signing, kommen Nachrichten **stillschweigend nicht lesbar** an. | Einstellung bleibt (kein Aufweichen, sie gilt im ganzen Client). Stattdessen Erreichbarkeit prüfen und anzeigen, Abschnitt 8.3. |
| B6 | `_participantsLoaded` | Solange die Mitgliederliste nur teilweise geladen ist, sähe ein Mitglied wie ein Fremder aus; seine Einladung würde zur Kontaktanfrage. | Einstufung erst nach vollständiger Liste (wie `_syncDirectChats`). |
| B7 | `unreadCount`, Heute, Abzeichen | `unreadCount` summiert alle Gespräche, auch ausgeblendete. Ein blockierter Spammer hielte das Abzeichen aktiv; die Karte auf „Heute“ zählte Kontaktnachrichten mit. | Neu `familyUnreadCount` für „Heute“; das Chat-Abzeichen summiert über `visibleThreads`. |
| B8 | `_onIncomingVerification`, `acceptIdentityChange` | Beide lassen nur beigetretene Mitglieder zu. | Auf bestätigte Kontakte erweitern, sonst sind Kontakte nicht prüfbar und ein Identitätswechsel nicht auflösbar. Fremde bleiben abgelehnt. **Umgesetzt in K3b-2b (E-114):** eine Regel `VerificationPolicy` für Start, Eingang und Akzeptieren; Kontakt nur bei Datensatz `outgoing`/`accepted`, nicht blockiert, mit beigetretenem Gegenüber und im gewählten Kontakt-Raum (oder To-Device); `startVerification` verweigert Fremde mit und ohne `deviceId`. |
| B9 | `presence`, `PresenceStatusText`, `_ThreadBar` | Chatkopf und Leiste zeigen für jedes `peerId` einen Status. *Hinweis: Chip-Leiste durch Liste ersetzt (E-100, #423); die Leiste `_ThreadBar` gibt es nicht mehr, den Status zeigen Kopfzeile und Gesprächsliste.* | Für Kontakte keinen Status anzeigen statt „Offline“ (sonst falsche Aussage). |
| B10 | `Client.ignoreUser` | Naheliegend für Blockieren, leert aber den gesamten Zwischenspeicher und filtert den Nutzer in **allen** Räumen. | Nicht verwenden. Blockieren bleibt lokal (E-48), Abschnitt 9.3. |
| B11 | `store/metadata/*/review_notes.txt` (entfällt seit #709 (Dateien und Tests nicht mehr im Repository)), Datenschutz, STORE.md | Sagen aus, dass Nachrichten nur an eingeladene Familienmitglieder gehen. Mit V1.4 unwahr. | Abschnitt 12. |

## 4. Begriffe und Zustände

- **Kontakt:** Datensatz in der App zu einer Matrix-ID außerhalb der Familie.
- **Kontaktanfrage:** Matrix-Einladung in einen verschlüsselten Zweier- oder Gruppenraum. Es gibt kein eigenes Protokoll;
  Kontakte können deshalb jeden Matrix-Client verwenden (Element, FluffyChat …).
- **Gesprächsbereich:** `Familie` (Familienchat, Einzelchats mit Mitgliedern) oder `Außerhalb` (Kontakte, Gruppen).

```
                 ich füge hinzu                  Gegenseite tritt bei
  (kein Kontakt) ───────────────▶  angefragt  ─────────────────────────▶  bestätigt
        │                              │ zurückziehen / abgelehnt             │  entfernen: Raum verlassen,
        │ Einladung eines Fremden      ▼                                      ▼  Datensatz gelöscht
        ├──────────▶ Anfrage ──annehmen──▶ bestätigt                     (kein Kontakt)
        │               │
        │               ├─ ablehnen: Raum verlassen, die Gegenseite sieht das
        │               └─ blockieren: bleibt unbeantwortet, Absender erfährt nichts
        └── Mitglied der Familie: immer Bereich Familie, nie Kontaktanfrage
```

**Nach „abgelehnt“ (#647):** Lehnt die Gegenseite ab (oder verlässt sie den Raum, bevor sie beitritt), bleibt der Datensatz
`outgoing` und die App zeigt „nicht gesendet“. „Erneut senden“ erzeugt dann eine **neue Einladung** in einem neuen Raum; den
alten, belegt toten Raum verlässt die App dabei.

**Vorrang der Familie:** Wird ein Kontakt Mitglied, wird sein Raum zum Einzelchat im Bereich Familie (derselbe Raum, kein
zweiter). Ein **entferntes** Mitglied bleibt wie heute ausgeblendet (E-39). Der Raum erscheint erst wieder, wenn man die
Person ausdrücklich als Kontakt hinzufügt und sie zustimmt.

## 5. Matrix-Modell

| Element | Umsetzung |
|---|---|
| Kontakt-Einzelchat | Privater Raum mit `is_direct`, Megolm, höchstens zwei Mitglieder. Anlage wie E-39 (`client.startDirectChat`, `skipExistingChat: true`, `enableEncryption: true`), Verlauf `shared`. Je Person höchstens ein Einzelchat, bei mehreren gilt die kleinste Raum-ID. |
| Gruppe | Privater Raum nach neuer `ContactGroupSpec`: Raumversion 10, `private_chat`, nicht im Verzeichnis, `join_rules: invite`, Megolm, Verlauf `invited`. Bis 50 Mitglieder. |
| Rechte in Gruppen | Wie `FamilyRoomSpec.powerLevels`: Ersteller 100, Schwellen 50 für `invite`, `kick`, `ban`, `redact`, Zustände; Tombstone und Server-ACL unerreichbar. In der App: **Gruppen-Admin** (ab 50) und Mitglied. |
| Kontaktliste | Datensätze im **privaten Raum** (E-09) als `de.inneso.familynexus.contact`, Megolm, nur eigene Geräte; lokal in SQLCipher. Nie im Familienraum. |
| Familie im Raum | Kontakträume tragen keinerlei Familienbezug (kein Name, keine Familien-ID, keine eigenen Ereignistypen **außer der verschlüsselten Reaktion `de.inneso.familynexus.reaction`**, K4-2b: nur Anzeige, keine Signale; Element zeigt sie nicht). |
| Klartext-Metadaten | Gruppenname (`m.room.name`) ist wie der Familienname für Server lesbar. Die App sagt das beim Anlegen. Im Familienraum ist zusätzlich die Avatar-Wahl sichtbar (E-101); Kontakt- und Gruppenräume tragen sie nicht. |

`invited` als Verlauf: Neu Hinzugefügte sehen nichts aus der Zeit vor ihrer Einladung. Das SDK verteilt neue
Sitzungsschlüssel auch an Eingeladene (`Room.getUserDeviceKeys`, SA-2): Wer in eine Gruppe eingeladen ist, kann ab der
Einladung mitlesen. Deshalb weist der Dialog darauf hin (wie Abschnitt „Einladungen“ der Datenschutzerklärung).

### 5.1 Ereignisformat

```jsonc
// de.inneso.familynexus.contact, nur im privaten Raum, nur eigener Absender
{ "v": 1, "rec": "contact", "id": "@anna:example.org", "state": "accepted",
  "nick": "Anna (Verein)", "room": "!abc:example.org", "ver": 3, "ts": 1793000000000, "del": false }
{ "v": 1, "rec": "group",   "id": "!def:example.org", "ver": 1, "ts": 1793000000000, "del": false }
{ "v": 1, "rec": "prefs",   "id": "prefs", "enabled": true, "ver": 2, "ts": 1793000000000, "del": false }
```

Regeln wie E-40: strikte Prüfung, unbekanntes `v` wird verworfen, Konfliktlösung nach `ver`, dann `ts`. Annahme nur, wenn
verschlüsselt angekommen und Absender das eigene Konto.

Die Sperre durch Moderatoren (K5, §9.4) ist ein eigenes Ereignis im **Familienraum** (Zeitleiste, Megolm, nie Klartext, nie
Raumzustand), kein Kontaktdatensatz:

```jsonc
// de.inneso.familynexus.member_policy, nur im Familienraum, nur von Moderatoren annehmbar
{ "v": 1, "userId": "@kind:example.org", "contacts": "blocked", "ver": 3, "ts": 1793000000000 }
```

Genau diese fünf Felder (fremde Felder ⇒ verworfen), `contacts` ist `blocked` oder `allowed`, Inhalt höchstens 2 KiB, `ts` höchstens
2 Tage neben der Serverzeit. `ver` und `ts` kommen gegenüber dem ursprünglichen Entwurf hinzu (Reihenfolge und Wiederholung);
Konfliktlösung nach `(ver, ts, kanonische Darstellung)` wie bei den Kontaktdatensätzen.

## 6. Einstufung der Räume (Kern der Umsetzung)

### 6.1 Eine Entscheidungsstelle
Heute verteilt sich die Logik auf `_eligibleDirectRooms`, `_acceptDirectInvites`, `invitations` und
`_requireEncryptedRoom`. Sie wandert in eine reine Domänenfunktion; damit endet auch die Lücke aus `OFFEN.md`, dass diese
Regeln nur per Synapse-E2E geprüft sind.

```dart
// lib/domain/conversation_policy.dart
enum RoomClass { family, private, familyDirect, contactDirect, contactGroup, familyInvite, contactRequest, ignored }

class RoomFacts { // aus dem SDK-Raum gelesen, keine SDK-Typen
  final String id; final bool isInvite; final bool isDirect; final String? peerId; final String? inviterId;
  final bool megolm; final int? joinedCount; final int? invitedCount; final String? joinRule;
}

class ConversationPolicy {
  /// Reihenfolge: Familie vor Kontakt, unbekannt ist immer `ignored` (I2).
  static RoomClass classify(RoomFacts r, PolicyContext c);
}
```

`PolicyContext` enthält Familienraum-ID, privaten Raum, beigetretene Mitglieder, ob die Liste vollständig geladen ist,
Kontakte und bestätigte Gruppen, Blockierliste und den Schalter `enabled`.

### 6.2 Entscheidungstabelle

| Raum | Bedingung | Einstufung |
|---|---|---|
| Familienraum, privater Raum | ID aus Kontodaten | `family`, `private` |
| Beigetreten, `is_direct`, Gegenüber beigetretenes Mitglied, Megolm, höchstens zwei Personen | – | `familyDirect` |
| Beigetreten, Gegenüber mit Datensatz `accepted`, Megolm, höchstens zwei Personen | Bereich eingeschaltet, nicht blockiert | `contactDirect` |
| Beigetreten, ID mit Datensatz `group`, Megolm, höchstens 50 Personen | Bereich eingeschaltet | `contactGroup` |
| Einladung `is_direct` von beigetretenem Mitglied | – | automatische Annahme wie E-39 |
| Einladung von Kontakt `accepted` oder `outgoing` | Bereich eingeschaltet | automatische Annahme (gegenseitiges Hinzufügen) |
| Einladung mit `join_rules: knock`, keine eigene Familie | – | `familyInvite` |
| Sonstige Einladung | Liste geladen, Bereich eingeschaltet, nicht blockiert, Obergrenze nicht erreicht | `contactRequest` |
| Alles andere | – | `ignored` |

**Stand K4-1 (Domäne, ohne Wirkung bis zur Freigabe; Anhang A der Planung, Test über alle Zeilen in `conversation_policy_test`):**
`contactGroup` gilt für jeden **beigetretenen** Raum mit aktivem `group`-Datensatz (`PolicyContext.groups`, aus `ContactPolicy.groups`),
bei eingeschaltetem Bereich und geladener Liste, **unabhängig von Größe, Regel, Verlauf und Verschlüsselung** und vor den
Einzelchat-Zeilen (der Datensatz gewinnt gegen `m.direct`). Ob eine Gruppe sendefähig ist, entscheidet nicht die Einstufung,
sondern `GroupHealth` (Megolm, Regel `invite`, Verlauf `invited`, Größe G = beigetreten + eingeladen höchstens 50): eine
unsichere Gruppe bleibt sichtbar, sendegesperrt und verlassbar. Eine **Gruppenanfrage** ist jede nicht direkte Einladung mit
`join_rule == invite` (Einladender bekannt, nicht ich, nicht blockiert, Liste geladen, Bereich an; auch von einem
Familienmitglied); ein vorhandener Datensatz ändert bei Einladungen nichts (Absturzfall: bleibt Anfrage). Gruppen nimmt die App
nie automatisch an.

**Stand K4-2a (Gateway lesen, anfragen, anlegen, beitreten, verlassen; Senden in Gruppen gesperrt, ohne Wirkung bis zur Freigabe):**
Das Gateway stuft Gruppen über `contactGroup` ein und hält sie in einem eigenen Zustand (`_GroupState`), nie in `peers`.
`createGroup(name)` legt den Raum nur über `ContactGroupSpec` an, ohne Mitglieder und ohne Datensatz (§7.2 weicht ab: kein
`members`-Parameter, der Controller schreibt zuerst den Datensatz und lädt dann ein). `acceptGroupInvite(roomId)` nimmt eine
Gruppenanfrage nach Tipp an und prüft nach dem Beitritt vom Server Megolm, Regel `invite`, Verlauf `invited` und G ≤ 50 (§8.4),
sonst verlässt es den Raum; es schreibt nie einen Datensatz und nie die Familienzuordnung. Gruppenanfragen (§8.4) erscheinen
mit Gruppenname, Einladendem und dem Kennzeichen „Einladender ist Familie“ (nur Anzeige), je Raum eine, je Einladendem
höchstens 3, je Server höchstens 5, gesamt 50; sie werden nie automatisch angenommen. `leaveConversation` verlässt auch
überfüllte, sendegesperrte und unverschlüsselte Gruppen. Die Mitgliederliste wird nur abgerufen, wenn die Größe G bekannt und
höchstens 50 ist (nie bei G > 50 oder unbekannter Größe), je Raum höchstens alle 10 Minuten. **Senden in Gruppen ist bis K4-2b
gesperrt** (`notAllowed`); die Reaktionssperre für Kontakt-Räume bleibt.

**Stand K4-2b (Senden in Gruppen, Schlüsselwisch bei Weggang, Reaktionen; ohne Wirkung bis zur Freigabe):** Das Senden in einer
Gruppe (Text, Antwort, Anhang, Reaktion, Wiederholen) läuft durch ein fail-closed Tor (`_requireGroupRoom`): Zeitleiste offen und
kein Wechsel im Gang (`groupBusy`), Verschlüsselung, Einstufung und `GroupHealth` (zu groß ab G > 50, Größe unbekannt, Regel,
Verlauf), eine höchstens 10 Minuten alte Mitgliederliste (das Senden ruft sie selbst ab, nur bei G ≤ 50; läuft für den Raum
schon ein Abruf, etwa der nach dem ersten Sync oder nach dem Öffnen, wartet das Senden auf diesen und auf den Abgleich danach,
statt mit „Server nicht erreichbar“ zu scheitern, #648), niemand außer mir
(`groupNoOtherMembers`), mindestens ein anderes Mitglied erreichbar. Bei einem Weggang eines Mitglieds, auch eines nur
Eingeladenen, wischt die App die Außensitzung (Megolm): erst **laden**, dann wischen, dann **belegen** (der Rückgabewert des SDK
zählt nie); bis zum Beleg ist das Senden gesperrt. §8.5 „Entfernen lässt das SDK die Sitzung rotieren“ gilt damit nicht mehr nur
lazy: die App rotiert eager und sperrt bis zum Beleg. Reaktionen (Abnahme 7) gehen in Kontakt- und Gruppenräumen als eigener
verschlüsselter Typ zwischen App-Nutzern; die Pauschalsperre ist entfallen. Die Bedienung folgt in K4-3/K4-4.

### 6.3 Familieneinladungen sicher erkennen (B1)
- Familienräume haben immer `join_rules: knock` (E-12), Gruppen `invite`. Der Wert gehört zum Zustand, den Server
  Eingeladenen mitliefern.
- **Noch nachzuweisen (K0):** dass Synapse und matrix.org `m.room.join_rules` im Einladungszustand liefern und das SDK ihn
  über `getState` bereitstellt.
- Fehlt der Wert, bleibt das heutige Verhalten mit Warnkarte (E-49), damit der Beitritt nicht bricht. **Geändert in K4
  (Nutzerentscheidung, Stand K4-1):** Auch für Konten **mit** Familie bleibt die Einladung ohne `join_rules` eine
  `familyInvite` (nicht `contactRequest`); die frühere Regel „mit Familie `contactRequest`“ wird bewusst nicht umgesetzt. Sie
  bleibt nie annehmbar, weil `acceptInvitation` den Wert vom Server fail-closed prüft.
- `acceptInvitation` prüft dieselbe Einstufung. Ein Raum ohne `knock` wird nie zur Familie (zusätzlich zur Prüfung auf
  Verschlüsselung nach dem Beitritt).
- Bösartig gesetztes `knock` auf einer Gruppe führt nur zum Zustand von heute: Warnkarte und ausdrückliche Annahme.

## 7. Architektur

```
domain/contacts.dart               Contact, GroupRecord, ContactPrefs, ContactCodec (v1), Konfliktregel, Grenzen,
                                   ContactId (Eingabe @name:server und matrix.to-Link)
domain/conversation_policy.dart    RoomFacts, PolicyContext, RoomClass, ConversationPolicy
domain/contact_service.dart        Regeln, Versionen, Grenzen, Wechselwirkung mit Blockierliste
domain/contact_store.dart          Schnittstelle
domain/chat.dart                   ThreadKind + contact, group; ChatThread.memberCount, unreachableCount, identityChangedCount, sendLock (kein canManage: Rechte aus GroupMember.power)
domain/permissions.dart            canAddContacts(family, me); Gruppenrechte: domain/group_rights.dart (GroupRights aus GroupMember.power, K4-1)
data/db/sql_contact_store.dart     SQLCipher, Migration (nächste freie Version, heute 5)
data/matrix/contact_group_spec.dart  Reine Raumbeschreibung analog FamilyRoomSpec
data/matrix/matrix_gateway.dart    neue Methoden, Abschnitt 7.2
data/sync/contact_sync.dart        ContactSignal ↔ ContactService ↔ Gateway, Warteschlange, Resync
features/contacts/                 ContactsScreen (Anfragekarte, Abschnitt Gruppen), AddContactScreen, CreateGroupScreen, GroupInfoScreen, ContactController (+ contact_controller_groups.dart)
features/chat/chat_screen.dart     Bereichsumschalter, Kennzeichnung, Entwürfe je Gespräch
domain/member_policy.dart          MemberPolicy, MemberPolicyCodec (v1), MemberPolicyRules (decide, canSet, locksContacts), Grenzen (K5)
domain/member_policy_service.dart  Ablage-Logik der Sperre (Fassungen, Wirkung, Wiederholung); kein Gateway-Zugriff (K5)
domain/member_policy_buffer.dart   Puffer nicht entscheidbarer Ereignisse, Drosselung der Wiederholung; rein (K5)
domain/member_policy_store.dart    Schnittstelle der Ablage (K5)
data/db/sql_member_policy_store.dart  SQLCipher, Tabelle member_policies, Migration 10 (K5)
features/contacts/contact_controller_members.dart  Sperre im Controller (part, nur Methoden), ContactsLockedView (K5)
features/family/member_contacts_lock.dart  Menüeintrag und Kennzeichen der Moderatoren in der Mitgliederkarte (part, K5)
```
Schichtenregeln gelten unverändert (Architekturtest). Damit die 3 192 Zeilen von `sdk_matrix_gateway.dart` nicht weiter
wachsen, kommt die Raumlogik in `data/matrix/contact_rooms.dart` (intern vom Gateway gehalten).

### 7.1 Änderungen am Gateway

- `_dmTimelines`/`_dmPeers` bleiben für `familyDirect`. Neu: `_contactTimelines`, `_contactPeers`. `_timelineFor` und
  `_roomForThread` schauen in beiden nach; `threads` liefert: Familienchat, Mitglieder, Kontakte, Gruppen.
- **Zeitleisten bei Bedarf:** Kontakt-Zeitleisten entstehen erst beim Öffnen des Gesprächs. `_syncDirectChats` bildet bei
  jedem `_refresh` alle Nachrichten neu ab; das skaliert nicht auf 500 Kontakte. Ungelesen kommt ohne Zeitleiste aus
  `room.notificationCount` (`unreadIn` kann das schon), in diesen Räumen gibt es keine App-Ereignisse, die den Zähler
  verfälschen (#65).
- `_requireEncryptedRoom(threadId)`: statt „Gegenüber ist Mitglied“ prüft es die Einstufung: `familyDirect`,
  `contactDirect`, `contactGroup`. Alles andere `notAllowed`.
- Bestehende Prüfungen bleiben unverändert: `startDirectChat` nur für Mitglieder, `announcePresence` und `_onToDevice`
  nur für `f.joined`, `_scanForSignals` nur auf Familien- und privater Zeitleiste, `shareEventInChat` nur Familienraum.
  Das sichert I3 und I4 ohne neuen Code; Tests halten es fest.
- **K3c-1:** `_resetDirectChats` ist geteilt: `_resetFamilyChats()` räumt nur Familien-Einzelchats,
  `_resetContacts(full:)` den Kontaktzustand (`full: false` beim Familienwechsel: nur Räume, Zeitleisten, Anfragen und die
  Zwischenspeicher der Prüfung, `failed` und `creating` bleiben; `full: true` beim Abmelden). Der Kontaktpfad (Räume,
  Anfragen, Auto-Annahme, privater Raum, Probe, Anlegen, Akzeptieren) läuft bei eingeschaltetem Bereich **auch ohne Familie**;
  `me` kommt vom Client. „Keine Familie“ gilt erst als gesichert (`ContactScope.familyResolved`, `_accountDataFresh`, Rückfall
  für ein Zeiger-Relikt nach 60 s und 3 zählenden Syncs), sonst keine Kontakt-Threads und keine Anfragen (fail-closed).
  Die Kontakt-Epoche (`_contactEpoch`) steigt nur beim Abmelden, die Nachprüfung entscheidet nach jedem `await`.
- **K3c-3:** Die App-Hülle ohne Familie ist die schlanke `ContactsHome` (`lib/features/contacts/contacts_home.dart`), nicht
  `HomeShell` mit ausgeblendeten Tabs. `AppRoot` zeigt sie nur nach dem **ausdrücklichen Knopf** „Ohne Familie fortfahren (nur
  Kontakte)“ im Familienschritt der Einrichtung (`AppSettings.contactsOnly`, lokal, nur bei freigeschalteten Kontakten
  `services.contacts != null` und ohne Familie), nie automatisch; eine **Familie gewinnt immer** (`HomeShell`) und hebt die Wahl
  auf. Die Hülle zeigt Gespräche mit Kontakten (`ChatScreen(contactsOnly: true)`), Anfragen, „Kontakt hinzufügen“, Einstellungen
  (mit Abmelden) und Karten für Familieneinladung, Beitrittsanfrage und „Familie gründen oder beitreten“. **Sie nimmt keine
  Einladung und keine Beitrittsanfrage an**, sie führt nur in die Einrichtung (E-49). Abmelden und lokale Löschung beenden die
  Wahl. Siehe ENTSCHEIDUNGEN K3c-3.
- **K3c-2:** Die Kontakt-Dienste (`ContactSync`, `ContactController`) hängen nicht mehr am Kalender: `AppServices.contacts`
  (`openContacts`/`closeContacts`), Bündel `ContactServices` in `lib/app/contact_factory.dart`. Sie überleben den Familienwechsel,
  schließen beim Abmelden vor dem Löschen der lokalen Daten und stellen die Blockierliste nach dem Anspruch der Familiendaten aus
  den `blocked`-Datensätzen wieder her, auch ohne Familie. Verhalten unverändert, `ContactFlags.enabled` bleibt `false`.
- `dataInventory`: `InventoryRoomKind` + `contact`, `group`.

### 7.2 Neue Schnittstelle

```dart
// MatrixGateway
void setContactPolicy(ContactPolicy policy);          // gesetzt von ContactSync
int get familyUnreadCount;                            // nur Bereich Familie
List<ContactRequest> get contactRequests;             // eingehende Einladungen, nur Namen und IDs
Future<ContactProbe> probeContact(String userId);     // Name, hat Schlüssel, Erreichbarkeit
Future<String> startContactChat(String userId);       // verweigert für Mitglieder und Blockierte
Future<void> acceptContactRequest(String roomId);     // prüft nach Beitritt Megolm und Größe, sonst Austritt
Future<void> declineContactRequest(String roomId);
Future<String> createGroup({required String name, required List<String> members});
Future<void> renameGroup(String threadId, String name);
Future<void> inviteToGroup(String threadId, String userId);
Future<void> removeFromGroup(String threadId, String userId);
Future<void> leaveConversation(String threadId);      // nie für Familienchat und Mitglieder-Einzelchats
List<GroupMember> groupMembers(String threadId);
Future<void> publishContactRecord(ContactRecord r);   // nur privater Raum
```

`ContactSignal` läuft über denselben Signalstrom wie `ShoppingSignal`, entsteht aber nur aus `_scanForSignals(…, shared:
false)` und nur mit eigenem Absender. `FakeMatrixGateway` bildet alles nach, inklusive Fremdeinladungen und
Kontakten ohne Cross-Signing.

## 8. Abläufe

### 8.1 Kontakte einschalten
Menü → **Kontakte**. Beim ersten Öffnen erklärt eine Seite, was sich ändert, und bietet „Kontakte einschalten“ an.
Standard ist **aus** (I1). Der Zustand gilt fürs Konto (`rec: prefs`). Ausschalten verbirgt die Bereiche und ignoriert neue
Anfragen; Räume und Datensätze bleiben, nichts wird gelöscht.

**Ohne Familie (K3c-3):** Wer kein Mitglied einer Familie ist, erreicht die Kontakte über den ausdrücklichen Knopf „Ohne Familie
fortfahren (nur Kontakte)“ am Ende der Einrichtung (nur bei freigeschalteten Kontakten). Die Wahl ist lokal (`contactsOnly`) und
endet mit Abmelden oder lokaler Löschung. Die Hülle (`ContactsHome`) zeigt als erstes die Erklärseite, solange der Bereich aus ist;
„Familie gründen oder beitreten“ führt jederzeit zurück in die Einrichtung.

### 8.2 Kontakt hinzufügen
1. Eingabe `@name:server` oder `matrix.to`-Link (`ContactId`); zusätzlich „Meine Benutzer-ID“ zum Kopieren.
2. `probeContact`: Konto vorhanden, Schlüssel vorhanden. Ist die ID ein Familienmitglied: Hinweis, Weg über „Nachricht
   schreiben“.
3. Bestätigung mit Name **und** voller ID, dann `startContactChat`. Datensatz `outgoing`, Raum wird angelegt. Ein
   vorhandener Raum mit der Person wird wiederverwendet, **außer** die Person hat ihn belegt verlassen (#647): Dann entsteht
   ein neuer Raum mit neuer Einladung. Den alten Raum verlässt die App nur, wenn er belegt tot ist (ich allein laut Zählung,
   niemand eingeladen, keine Familie, keine Gruppe, kein Kassenbuch); sonst bleibt er unsichtbar bestehen. Solange der
   Mitgliedszustand nicht geladen ist (z. B. nach einem Neustart), gilt der Raum als wiederverwendbar.
4. Sobald die Gegenseite beitritt: `accepted`. Bis dahin Zustand „wartet auf Annahme“.

### 8.3 Erreichbarkeit (B5)
`probeContact` und die Gesprächsanzeige prüfen `userDeviceKeys[id]`:

| Zustand | Bedingung | Verhalten |
|---|---|---|
| erreichbar | mindestens ein Gerät mit `encryptToDevice` | normal |
| nicht erreichbar | keine Schlüssel oder kein cross-signiertes Gerät | Senden gesperrt (neuer Fehler `peerNotReachable`), Hinweis „Diese Person muss in ihrer App die Sicherheitsprüfung einrichten“ |
| Identität geändert | `_identityChanged` | Geräte gesperrt wie bei Mitgliedern, Warnung, Auflösung über Emoji-Vergleich; **K3b-2b:** hat Vorrang vor „nicht erreichbar“, Senden (Text und Anhänge) mit `notAllowed` gesperrt, Banner und Eingabeleiste nennen den Grund, Menü „Person prüfen“ und „Änderung akzeptieren“ (mit Bestätigung) |

**Pin-Sackgasse (K3c-1, Gateway-Seite, Revision der K3b-1-Regel „kein Raum bei geändertem Schlüssel“):** Ein Raum zum Kontakt
darf auch bei `identityChanged` oder von der App gesperrten Geräten **angelegt** (A: Wiederhinzufügen nach Entfernen; C: Neustart,
Sperre bleibt in der SDK-Datenbank, Sitzungsvermerk leer) oder **beigetreten** werden (B: Einladung der Gegenseite). Er entsteht
`pending` mit Banner `changed`; **Senden bleibt gesperrt**, solange `changed` oder gesperrt (`_requireContactRoom`), Akzeptieren
nach dem Beitritt des Gegenübers über das Banner. Beim bloßen Prüfen einer Person ohne Sperre und ohne Pin entsteht kein Pin.
**Gelöst in K3c-3 (Oberfläche):** „Kontakt hinzufügen“ zeigt bei einer Prüfung mit dem Ergebnis `identityChanged` (Schlüssel geändert
**oder** von der App gesperrte Geräte) die Taste **„Trotzdem hinzufügen“** mit Name, voller Kennung, Bestätigung bei Namensgleichheit
und einem Dialog mit eigenem Hinweistext. Der Controller erlaubt diesen Weg nur für eine so geprüfte Kennung (`addAnyway`); bei nicht
erreichbar, nicht gefunden, Familienmitglied oder ungeprüft nie, und der normale Weg „Hinzufügen“ bleibt für sie gesperrt.
**Restrisiko B:** Das Gegenüber kann nach der automatischen Annahme Nachrichten in den Thread schreiben (sichtbar, Senden gesperrt).

**Pinning von Kontakten (K3b-2b):** Der erste gesehene Hauptschlüssel gilt lokal (verschlüsselte Ablage dieses Geräts) und als Sitzungs-Pin im Speicher. Kontakt-Pins schreibt die App nicht in den Konto-Spiegel `identity_pins`, solange die Person kein beigetretenes Familienmitglied ist (#703). Tritt sie bei, geht ihr lokaler Pin mit jedem Schreiben über `_memberPins` mit (`_memberPins` liest keine Sitzungs-Pins; ein nur gesehener oder übernommener Sitzungs-Pin überschreibt im Spiegel keinen Kontodaten-Eintrag, #711; ein akzeptierter Schlüssel geht über das Akzeptieren und die Korrektur sehr wohl in die Kontodaten); fehlt ihr Eintrag in frischen Kontodaten, wird er einmal je Sitzung eigens gespiegelt (#703); Korrektur- und Abschluss-Schreiben (#711) können ihn erneut schreiben. Einträge bleiben dort auch nach dem Verlassen (`IdentityPinBook.merged`); ältere Einträge zu Eingeladenen und Personen mit Beitrittsanfrage bleiben stehen. Akzeptieren schreibt Kontodaten nur für beigetretene Familienmitglieder; nach einem Austritt wird nur ein eigener, noch anstehender Wert aus der Mitgliedszeit weiter geschrieben oder berichtigt. Für Mitglieder berichtigt #711 zusätzlich eigene ersetzte Werte; nach einem Beitritt oder Wiederbeitritt kann die Korrektur oder das Abschluss-Schreiben auch einen zuvor im Fremden-Zweig akzeptierten Wert schreiben (`reaccept`). Akzeptieren setzt in beiden Zweigen denselben Vorrang-Eintrag im Speicher (höchster Rang, beide Zweige lesen ihn) und ersetzt den lokalen Pin. Ein in der Sitzung akzeptierter Schlüssel wird auch bei inaktiver Ablage nie von einem älteren Wert überstimmt; bei inaktiver Ablage steht ein in der Sitzung gesehener, übernommener oder akzeptierter Schlüssel (Sitzungs-Pin) vor den Kontodaten (#711); zeigt schon die erste Auswertung einer Sitzung `changed`, entsteht kein Sitzungs-Pin, und Grundlinie bleibt der Kontodaten-Eintrag; nach einem Neustart ohne Ablage gilt der Kontodaten-Eintrag als Grundlinie. Waren eigene Schreibvorgänge der Pin-Map gleichzeitig unterwegs, folgt nach der letzten Antwort ein Abschluss-Schreiben, und ein auf diesem Gerät ersetzter eigener Wert in den Kontodaten wird nach dem Echo korrigiert (höchstens dreimal je Entscheidung); gegen einen bösartigen Server schützen die Kontodaten weiter nicht (E-37, Nachtrag #711). Wartende Räume werden nicht gepinnt. **Restrisiken:** Fenster, bis die Schlüssel erstmals bekannt sind (TOFU); auf einem zweiten Gerät beginnt TOFU neu; Kontakt-Pins bleiben nach dem Entfernen des Kontakts bis zum Abmelden lokal; das Sendefenster zwischen Schlüsselwechsel und nächster Auswertung (nicht Code-testbar); bei falschem Raum sendet der Abbruch `m.user` ein Ereignis in diesen Raum; der Familienpfad von `startVerification` ohne `deviceId` nutzt weiter die SDK-Raumwahl; die Sackgasse bei entferntem Kontakt im Zustand „geändert“ ist gelöst (K3c-1 Gateway, K3c-3 Taste).

In Gruppen zeigt die Mitgliederliste die nicht erreichbaren Personen; Senden bleibt möglich, sobald mindestens eine Person
erreichbar ist, und der Sendebereich nennt die Zahl der Ausgelassenen.

### 8.4 Anfrage erhalten
Im Bereich **Anfragen** stehen Name, volle ID, Server, „Gruppe: <Name>“ und bei Gruppen der Einladende. Vor der Annahme ist
kein Nachrichteninhalt verfügbar. Aktionen: **Annehmen**, **Ablehnen**, **Blockieren**. Nach dem Beitritt prüft die App
Megolm und Größe; sonst verlässt sie den Raum sofort (wie `_joinDirect`). **Geändert in K4-1 (`ContactGroupSpec.verifyJoined`):**
Größe ist G = beigetreten + eingeladen; bei G > 50 mit bekannter Beitrittszahl verlässt sie den Raum, bei **unbekannter**
Beitrittszahl bleibt die Gruppe sichtbar und sendegesperrt (Nutzerentscheidung 7); verlassen wird außerdem bei Regel ≠ `invite`
und Verlauf ≠ `invited`. Höchstens 50 offene Anfragen werden angezeigt,
ältere bleiben unbeantwortet liegen. **Wechselt der Absender** (eine andere Person lädt in denselben Raum ein), zeigt die Karte die neue
Person. Eine Bestätigung gilt nur der Person im Dialog: Annehmen bricht dann mit einem Hinweis ab, Blockieren trifft die genannte
Person, auch wenn ihre Einladung weg oder der Bereich inzwischen aus ist (#794). **Offene Anfragen überstehen einen Neustart der
App.** Einladungen eigener Kontakte nimmt die App nach dem Start erst an, wenn der Server geantwortet hat (#796).

**Stand K4-4 (Anfragekarte einer Gruppe):** Eine Gruppenanfrage hat eine eigene Karte: „Gruppe: <Name>“, „Eingeladen von <Name · Server>“,
die Kennung und ein **vierstufiges Kennzeichen** mit Symbol und Text: *Familie* (Einladender ist beigetretenes Familienmitglied, seit #653; Hinweis: die Gruppe
ist nicht Teil der Familie), *Dein Kontakt* (bestätigt), *Dieser Kontakt ist noch nicht bestätigt* (wartend, gesucht, nicht gesendet),
*Du hast mit dieser Person noch keinen Kontakt* (sonst; bewusst nicht „Fremder“: ohne geladene Familie wäre „nicht in deiner Familie“
falsch). Das Kennzeichen kommt nur aus dem Zustand, nie aus einem Namen; Gruppen- und Anzeigename stehen isoliert in eigenen Zeilen. Aktionen:
**Annehmen** (Dialog: alle Mitglieder, bis zu 50, sehen Anzeigenamen und Benutzer-ID; Nachrichten in der Gruppe sind Ende-zu-Ende-verschlüsselt;
Nachrichten aus der Zeit vor der Einladung nicht lesbar, spätere schon (#729); ruft `acceptGroup`, nie `accept`), **Ablehnen**, **Blockieren** (bei einem Familienmitglied nennt der Dialog die
app-weite Wirkung, §9.3). Gruppenanfragen zählen im gemeinsamen Zähler der Kontaktanfragen.

**Stand #653 (Kennzeichen „Familie“):** *Familie* bedeutet: der Einladende ist ein **beigetretenes** Familienmitglied. Wer an der Familie nur
angeklopft hat oder nur eingeladen ist, bekommt das Kennzeichen nicht; die Karte stuft ihn nach dem Kontaktstatus ein (meist „Du hast mit dieser
Person noch keinen Kontakt“). Tritt er der Familie bei, zieht das Kennzeichen nach. Der Blockier-Dialog nennt „gehört zu deiner Familie“ nur für
beigetretene Mitglieder, aus derselben Quelle wie das Kennzeichen der Karte; für eine Kennung im Familienraum, die nicht beigetreten ist, nennt er
nur die app-weite Wirkung (§9.3). Beim **Kontakt hinzufügen** lautet das Ergebnis für eine solche Kennung „Diese Person ist in deine Familie
eingeladen oder möchte beitreten, gehört aber noch nicht dazu. Als Kontakt kannst du sie nicht hinzufügen.“ (`familyPending`), nicht „Das ist ein
Mitglied deiner Familie“; hinzufügen lässt sie sich wie bisher nicht.

### 8.5 Gruppe gründen und verwalten
Kontakte → **Neue Gruppe**: Name (1–60, Hinweis „für Server sichtbar“), Mitglieder aus den bestätigten Kontakten. Auch
Familienmitglieder sind wählbar, der Raum bleibt im Bereich Außerhalb; sie entscheiden wie jeder andere selbst über die
Einladung. Ältere App-Versionen ignorieren solche Einladungen. `GroupInfoScreen`: Mitglieder, Hinzufügen, Entfernen,
Admin ernennen und entziehen, Änderung akzeptieren, Verlassen. Es gibt in K4 **kein Umbenennen**, und einzelne Personen werden nicht in
der Gruppeninfo blockiert (Blockieren geschieht je Nachricht, §9.3). Entfernen lässt das SDK die Sitzung rotieren. Verlässt der
letzte Admin die Gruppe, warnt die App vorher (nur Text, keine Sperre).

**Stand K4-3 (Verwaltung im Gateway und Controller; ohne Oberfläche, ohne Wirkung bis zur Freigabe):**
- **Einladen** nur bestätigte Kontakte und beigetretene Familienmitglieder (Nutzerentscheidung; wer im Familienraum nur angeklopft hat oder eingeladen ist, ist kein Ziel, auch nicht mit bestätigtem Kontakt-Datensatz, #675), nur mit dem Recht aus dem Raumzustand (Schwelle
  `invite`), nur in eine gesunde Gruppe (Megolm, Regel `invite`, Verlauf `invited`); Größe G + 1 ≤ 50 (beigetreten und eingeladen
  zusammen), sonst `groupFull`, bei unbekannter Größe `serverUnreachable`, beides ohne Abruf der Mitgliederliste; die
  Erreichbarkeit wird frisch geprüft (`peerNotReachable`, geänderter Schlüssel ⇒ `notAllowed`). Es entsteht weder ein Datensatz
  noch ein Pin (der Pin erst beim Beitritt).
- **Entfernen** (kick) nur für Personen, die im lokalen Raumzustand beigetreten oder eingeladen sind, nie ich selbst, nie Stufe ≥
  meiner. Danach ist das Senden in der Gruppe gesperrt („Die Gruppe wird gerade aktualisiert“), bis der Weggang im Zustand belegt
  ist und die Außensitzung gewischt wurde (K4-2b); kam der `kick` nicht an, fällt die Sperre spätestens nach 10 Minuten. Die
  entfernte Person wird nicht blockiert.
- **Admin ernennen und abstufen:** Stufe 50 (nie 100) oder 0, die Stufen kommen frisch vom Server; der **einzige Admin kann sich nicht
  abstufen**. Verlassen bleibt für den letzten Admin eine Warnung der Oberfläche (K4-4), keine Sperre.
- **Gruppenanfragen** macht der Controller nie zu Kontakten: Annehmen legt den Gruppen-Datensatz an (nie `addAccepted`), der
  Einladende bleibt ein Fremder.
- **Aufräumen:** Der Datensatz einer verlassenen oder entfernten Gruppe wird erst nach 3 Läufen und 10 Minuten gelöscht
  (Entprellung im Controller). Auch ein Entfernen durch andere bereinigt den Datensatz damit erst nach etwa 10 Minuten; das
  Löschen gilt für alle Geräte.
- **Identität:** Fremde in Gruppen werden wie Kontakte gepinnt (nur lokal, nie in den Kontodaten, nie beigetretene Familienmitglieder; Kennungen im Familienraum ohne Beitritt zählen als Fremde, #703), bis zu
  500 Pins; darüber bleiben **neue** Fremde ungepinnt, bestehende Pins gelten weiter. Pins werden beim Verlassen oder Entfernen
  **nicht** gelöscht (sonst ließe ein Wiederbeitritt mit neuem Schlüssel den Wechsel unbemerkt). Eine Schlüsseländerung eines
  Gruppenmitglieds lässt sich akzeptieren, auch ohne Kontakt-Datensatz.

**Stand K4-4 (Oberfläche der Gruppen; `ContactFlags.enabled` bleibt `false`):**
- **Neue Gruppe** (`CreateGroupScreen`): Name 1 bis 60 Zeichen (Zähler, Hinweis „für Server sichtbar“), der Datenschutzhinweis (alle
  Mitglieder sehen gegenseitig Anzeigenamen und Benutzer-ID, auch Familienmitglieder und Personen außerhalb der Familie voneinander) steht
  dauerhaft über der Auswahl; Mehrfachauswahl aus bestätigten Kontakten und beigetretenen Familienmitgliedern (mit Kennzeichen und Zusatzzeile), höchstens
  49 Einladungen, lokal blockierte Personen fehlen. Teilfehler bleiben sichtbar („x von y eingeladen“ mit Grund je Person), die Gruppe bleibt.
  Ab 50 Gruppen ist „Neue Gruppe“ gesperrt (Text der Höchstzahl).
- **Gruppeninfo** (`GroupInfoScreen`): Mitglieder mit Name, Kennung, Zustand, Admin, Familie, Ich, Erreichbarkeit und Schlüsselwechsel, alles als
  Text. Die **Rechte** kommen aus `GroupMember.power` (Standard-Schwellen 50; das Gateway prüft mit den echten Raumschwellen): Einladen (bei 50
  Mitgliedern gesperrt), Entfernen (Dialog nennt die Folgen, die Person wird nicht blockiert), Admin ernennen oder entziehen (der einzige Admin
  kann sich nicht abstufen), **Änderung akzeptieren** (bei einem beigetretenen Familienmitglied zusätzlich der Hinweis, die Änderung auf
  anderen eigenen Geräten ebenfalls zu bestätigen, wenn sie dort angezeigt wird (#779): Der Konto-Pin entsperrt kein anderes Gerät; bei allen
  anderen, auch Angeklopften und Eingeladenen, nur lokal und ohne Zusatz), **Verlassen** (immer möglich, auch bei Sperrgrund; Warnung „letzter Admin“ nur bei weiteren
  Mitgliedern). `groupBusy` und andere Fehler sind Fehler, nie ein Erfolgshinweis.
- **Rückfallregel:** ist die Liste unvollständig (Größe unbekannt oder über 50, oder der Eintrag „Ich“ fehlt), gibt es nur die Liste, den Hinweis
  „Liste möglicherweise unvollständig“ und Verlassen, keine Verwaltung und keine „Änderung akzeptieren“.
- **Schlüsselwechsel in Gruppen:** Der Familienzweig von `acceptIdentityChange` (nur beigetretene Familienmitglieder) schreibt den Konto-Pin und prüft die Gruppenliste nicht; der
  Fremden-Zweig verlangt eine eingestufte Gruppe mit geladener Liste (G ≤ 50), nicht blockiert, Bereich an. Bei G ≤ 50 mit vollständiger Liste
  bleibt die Aktion angeboten, auch wenn das Gateway ablehnt (dann „Die Änderung konnte nicht akzeptiert werden“).
- **Stand #653 (Familie in der Gruppeninfo):** Das Kennzeichen „Familie“ in der Mitgliederzeile und der Familienhinweis bei „Änderung
  akzeptieren“ gelten nur für **beigetretene** Familienmitglieder (`GroupMember.isFamily`). **Stand #703 (Identität nicht Beigetretener):** Eine Kennung, die im Familienraum nur
  angeklopft hat oder eingeladen ist (`GroupMember.inFamilyRoom`, nicht beigetreten), wird in Gruppen wie ein Fremder ausgewertet: Gruppen-Pin lokal
  und als Sitzungs-Pin, ein Schlüsselwechsel sperrt ihre Geräte, `acceptIdentityChange` nimmt den Fremden-Zweig (nur dieses Gerät, keine Kontodaten)
  und der Dialog hat keinen Zusatz (der Text „Deine Bestätigung gilt auf allen deinen Geräten.“ entfällt). Beim Beitritt bleibt der lokale Pin die
  Grundlinie des Familienzweigs; bei inaktiver Ablage steht der Sitzungs-Pin in beiden Zweigen an der Stelle des lokalen Vermerks, vor den Kontodaten (#711). Zählt zur Obergrenze 500.
  `inviteToGroup` lässt sie seit #675 nicht mehr einladen (`notAllowed`, auch mit bestätigtem Kontakt-Datensatz),
  wie die Auswahl beim Einladen, die nur Beigetretene anbietet.
- **Öffnen und Verlassen:** Öffnen eines Gruppengesprächs setzt `chatRequest` und schließt alle Routen bis zur ersten (Shell oder `ContactsHome`);
  Verlassen schließt genau die Info-Route. Ist die Gruppe nicht mehr in der Liste, zeigt die Info „Gruppe nicht mehr verfügbar“; ein
  Ladefehler (auch `notAllowed`) ist ein Ladefehler mit „Erneut versuchen“, nie „verschwunden“.

### 8.6 Chat-Oberfläche
- *Hinweis: Chip-Leiste durch Liste ersetzt (E-100, #423); der Umschalter wäre jetzt über der Gesprächsliste anzuordnen.* Der Chat-Tab zeigt über der Gesprächsliste den Umschalter **Familie | Kontakte** mit getrennten Abzeichen, nur wenn
  Kontakte eingeschaltet sind. Sonst ist der Tab pixelgleich zu 1.2.1. Die fünf Tabs bleiben.
- Kopfzeile außerhalb der Familie, dauerhaft: „Außerhalb der Familie. Termine, Listen und Online-Status werden hier nicht
  geteilt.“ Eigenes Symbol, abweichender Glasrand; Text und Form tragen die Aussage (WCAG, Concept).
- Name stets mit Server, z. B. „Anna · example.org“. Gleicht ein Name einem Familienmitglied, erscheint „Nicht deine
  Familie: <ID>“ (Schutz vor Namensgleichheit).
- „Heute“ und die Familienansicht zeigen keine Kontakte. Dort bleibt alles wie bisher.
- **Gruppen (K4-4):** In der Chatliste mit Symbol `groups_2_outlined`, Beschriftung „Gruppe außerhalb der Familie: <Name>“ und der Mitgliederzahl
  (nur wenn bekannt, sonst „Noch keine Nachrichten“), ohne Vorschau und **ohne Sperrangabe** (bewusst: die Sperre erklärt das Gespräch). Im
  Gespräch steht statt des Personen-Banners ein Gruppen-Banner (Symbol, Rand und Text, Menü nur „Gruppeninfo“; nie Blockieren der Gruppe, nie
  „Person prüfen“), dazu Zeilen zu Ausgelassenen und Schlüsselwechseln. Ist das Senden gesperrt, steht der Grund in Worten statt der
  Eingabe (zu groß, Größe unbekannt, unverschlüsselt, Regel geändert, Verlauf geöffnet, noch niemand in der Gruppe, Gruppe wird gerade
  aktualisiert); Text, Antwort und Anhang sind dann gesperrt.

Die IDs der Form `@name:server` sind hier gewollt und nötig. Die Vorgabe aus Phase 8 (keine IDs auf dem normalen Weg) gilt
weiter für die Einrichtung; TP-L10N-01 bleibt unverändert.

## 9. Sicherheit

### 9.1 Bedrohungen

| Risiko | Gegenmaßnahme | Restrisiko |
|---|---|---|
| Spam, Belästigung über Einladungen | Standard aus, Anfragen nur mit Tipp, Blockieren, Melden, Obergrenzen | Lästige Anfragen bleiben möglich, solange der Bereich an ist |
| Fremder gibt sich als Familienmitglied aus | Immer volle ID oder Server, Warnung bei gleichem Namen (nie für beigetretene Mitglieder, nie gegen den eigenen Eintrag, #675), Bereich klar getrennt, Identitätsvermerke | Person achtet nicht auf den Hinweis |
| Abfluss von Familiendaten | I3, I4, kein Teilen von Terminen in Kontakte, Entwürfe getrennt | Nutzer kopiert Inhalte bewusst von Hand |
| Gefälschte Terminkarte, fremde App-Ereignisse | `allowEventRefs`, Signale nur aus Familienraum | – |
| Gruppe wird zur Familie gemacht | B1, Prüfung in `acceptInvitation` | Fremde Matrix-Apps sind außerhalb der App |
| Schädliche Anhänge von Fremden | E-19/E-28 unverändert, kein automatisches Laden, keine Linkvorschau, Text wird nicht als Link dargestellt | Lücke im Bilddecoder nach Tipp |
| Server-Metadaten | Transparenz in Datenschutz | Server sehen, wer mit wem in welchem Raum ist und den Gruppennamen; `m.direct` und `identity_pins` nennen Partner dem eigenen Server (SA-11); `identity_pins` ist nur noch Spiegel, maßgeblich ist die lokale Kopie je Gerät (#142) |
| Föderation | Inhalte E2EE | Fremde Server sehen Metadaten und Klartext-Gruppennamen (im Familienraum auch die Avatar-Wahl, E-101) |
| Großräume als Ressourcenangriff | Obergrenze 50, Prüfung nach Beitritt, Zeitleisten bei Bedarf | Beitritt kurzzeitig nötig, um die Größe sicher zu kennen |

### 9.2 Abweichung SA-14 (eingetragen in `docs/ENTSCHEIDUNGEN.md`, ersetzt den vorgeschlagenen SA-11)
Kontaktbeziehungen sind dem eigenen und dem fremden Homeserver als Raummitgliedschaft bekannt und lassen sich anders als
die Liste selbst nicht verschlüsseln. Das Concept-Versprechen „nur die Familie“ gilt für diese Gespräche nicht. Inhalt
bleibt Ende-zu-Ende-verschlüsselt, die Familie selbst bleibt unsichtbar.

### 9.3 Melden, Blockieren, Entfernen

| Aktion | Wirkung |
|---|---|
| Melden | Wie E-48 an den Betreiber des **eigenen** Homeservers. |
| Blockieren | Wie E-48: lokal, der Blockierte erfährt nichts. Zusätzlich Datensatz `blocked`, damit alle eigenen Geräte es übernehmen. Einzelchat ausgeblendet, in Gruppen Nachrichten ausgeblendet, neue Einladungen unsichtbar. |
| Entfernen | Raum verlassen, Datensatz löschen. Nachrichten bleiben bei der Gegenseite. |

Mitglieder der Familie blockiert man weiter nur auf dem jeweiligen Gerät wie bisher (Ausnahme: Wurde die Person schon vor dem Eintritt als Kontakt
blockiert, stellt `reconcileBlocked` die lokale Blockierung auf allen Geräten mit dem Datensatz wieder her, siehe Stand #653 und #728).

**Stand #728:** Blockierungen aus Familienchat, Familien-Einzelchats und Familienansicht (`ModerationActions.block`) sind unabhängig
vom Status der Person nur lokal. Im Bereich Kontakte entscheidet der Stand im Moment des Blockierens. Wer dort blockiert wurde
und später in den Familienraum kommt, behält den Datensatz im privaten Raum, bis er in der Kontaktliste entsperrt wird; die
lokale Blockierung bleibt dann bestehen und wird je Gerät unter „Blockierte Mitglieder“ aufgehoben.

**Stand K4-4 (Blockieren in Gruppen):** Gemeint ist der **Absender** (je Nachricht, Meldedialog oder Anfragekarte), nicht die Gruppe: man bleibt in der
Gruppe, Nachrichten der Person werden ausgeblendet, sie erfährt nichts. Ein **Familienmitglied** bekommt dabei nie einen Kontakt-Datensatz, es steht
nur in der lokalen Blockierliste; sie gilt **app-weit** (auch im Familienchat und in Einzelchats) und wird unter Einstellungen → Blockierte
Mitglieder aufgehoben (Aufheben siehe Stand #653). Jeder Dialog, der Familie blockiert, sagt das.

**Stand #653 (Kennungen im Familienraum, nicht beigetreten):** Die Weiche gilt für jede Kennung im Familienraum, auch für Anklopfende und
Eingeladene: kein Kontakt-Datensatz, nur die lokale Blockierliste. Wer im Familienraum steht (beigetreten, eingeladen oder Beitrittsanfrage),
wird beim Blockieren nur lokal blockiert (app-weit, auch im Familienchat). Aufgehoben wird das unter Einstellungen → Blockierte Mitglieder, für
beigetretene Mitglieder auch in der Familienansicht, je Gerät; im Bereich Kontakte hebt nichts die lokale Blockierung auf. Wurde die Person schon
vor dem Eintritt als Kontakt blockiert, bleibt ihr Datensatz blockiert und stellt die lokale Blockierung bei jedem Start und Abgleich wieder her
(`reconcileBlocked`); dann zuerst „Entsperren“ in der Kontaktliste (Löschmarke; Bereich Kontakte eingeschaltet und nicht von Moderatoren gesperrt),
danach je Gerät unter Einstellungen bzw. in der Familienansicht (beigetretene Mitglieder) aufheben (#728). Ein gesperrtes Mitglied kann eine
solche Blockierung erst nach Aufheben der Sperre dauerhaft lösen (Folgepunkt zu #728: Bereinigung des Blockier-Datensatzes). Der Dialog nennt „gehört zu deiner
Familie“ aber nur für beigetretene Mitglieder. Für eine Kennung, die nur angeklopft hat oder eingeladen ist, sagt er nur: „Die Blockierung gilt in
der ganzen App und wird unter Einstellungen → Blockierte Mitglieder aufgehoben.“ Für alle anderen kommt kein Zusatz. Dieselbe Weiche und dieselben Hinweise gelten
seit #675 auch im Blockier-Dialog der **Kontaktkarte** (wie im Gruppenchat und an der Anfragekarte); der Kartenzustand bleibt dabei unverändert.

### 9.4 Minderjährige
E-11 kennt keine technische Einschränkung, das war vertretbar, solange nur Eingeladene der Familie schreiben konnten. Mit
Kontakten erreicht ein Kind Fremde. Deshalb neu: **Moderatoren können Kontakte je Mitglied sperren.**
- Verschlüsseltes Raumereignis `de.inneso.familynexus.member_policy` (`{ v: 1, userId, contacts: "blocked"|"allowed" }`) im
  Familienraum, angenommen nur von Moderatoren (`Permissions.isModeratorId`).
- Die App des Mitglieds schaltet den Bereich ab, solange die Sperre gilt. Das Mitglied sieht den Grund als Text.
- **Grenze:** Das setzt nur die App durch. Mit einem anderen Matrix-Client lässt sich das Konto weiter nutzen.
- Hinweis beim Einschalten für alle: Die App prüft kein Alter. Beides ist Teil der Abstimmung (Abschnitt 15).

**Stand K5 (umgesetzt, E-114):** Die Sperre wirkt **nur** über `ContactPolicy.moderatorLocked` (der Bereich ist dann aus, die
Einstellung der Person bleibt, Aufheben stellt alles her; nichts wird gelöscht, kein Raum verlassen). Angenommen wird nur von
Moderatoren, die Rolle des Absenders kommt aus dem Raumzustand, nie aus dem Inhalt; Moderatoren sind nie gesperrt und nie
sperrbar. Die Moderatoren setzen die Sperre in der Mitgliederkarte (Bestätigung mit Folgen); das Mitglied sieht eine Sperransicht
mit dem Grund als Text, ohne Namen des Moderators. Grenzen: nur App-Durchsetzung; die Sperre gilt nur, solange das Mitglied in
dieser Familie ist (Austritt und eigene Familie machen frei); ein neues Gerät des Kindes ist bis zur Wiederholung durch den
sperrenden Moderator (bei dessen App-Start oder beim Beitritt neuer Mitglieder) ungeschützt; ein herabgestufter Moderator
wirkt nur auf Geräten mit gespeicherter Zeile weiter. Einzelheiten: `docs/ENTSCHEIDUNGEN.md` E-114, Eintrag K5.

## 10. Datenhaltung

- Migration: Tabelle `contact_records` (`id`, `rec`, `state`, `nick`, `room`, `version`, `updated_ms`, `deleted`, `published_version`, `data`). Limits: 500
  Kontakte, 50 Gruppen.
- Anzeigenamen stehen nicht in `contact_records` und nicht im privaten Raum; sie liegen als Mitgliedszustand der Kontakt-
  und Gruppenräume in der Datenbank des Matrix-SDK. Frühere Fassungen der Liste können dort als Ereignisse des privaten
  Raums liegen (#727).
- Anzeigenamen stammen auch aus dem Einladungszustand offener Anfragen; das SDK entfernt sie bei `leave` (Verlassen,
  Ablehnen, Zurückziehen durch die Gegenseite) und beim Abmelden (#728).
- `AppSettings.blockedUsers` bleibt Quelle für die Anzeige; `ContactSync` trägt `blocked`-Datensätze dort ein. Die Grenze von
  200 Einträgen wird geprüft (E-48). Reicht sie nicht, wird sie angehoben.
- Abmelden und „Alle lokalen Daten löschen“: `SqlContactStore.wipe` in `wipeAccountDataIn` und `bootstrap.dart`.
- Familienwechsel löscht Kontakte **nicht**: Sie gehören zum Konto, nicht zur Familie (anders als E-37 für Termine).
- Nach Neuanmeldung kommt die Liste über den privaten Raum zurück (Backup-Schlüssel, E-57). Das Nachladen ist wie bei
  privaten Terminen begrenzt (20 Seiten); bei Verlust zeigt die App bestätigte Räume nicht mehr an, sie bleiben auf dem
  Server. Über „Erneut hinzufügen“ wird der vorhandene Raum wiederverwendet, solange die Gegenseite ihn nicht belegt
  verlassen hat; sonst entsteht ein neuer Raum, und ein belegt toter alter Raum wird verlassen (#647, sein Verlauf ist dann
  endgültig weg).

## 11. Kompatibilität

- **Ältere App-Versionen in der Familie:** nicht betroffen; keine Familienformate ändern sich. `member_policy` ignorieren
  sie, ohne Schutzwirkung auf diesen Geräten.
- **Eigene zweite Installation mit 1.2.1:** sieht keine Kontakte und ignoriert die Einladungen.
- **Konten mit vorhandenen Matrix-Räumen:** Vorhandene Räume bleiben unsichtbar (I2).
  Ältere offene Einladungen erscheinen beim Einschalten als Anfragen, gedeckelt auf 50.
- **Alle Plattformen:** gleiche Codebasis. Web: Einschränkungen aus `OFFEN.md` gelten unverändert.

## 12. Store, Datenschutz, Dokumentation

Diese Punkte sind Voraussetzung für das Release, nicht Nacharbeit.

| Datei | Änderung | Stand (K6) |
|---|---|---|
| `store/metadata/{ios,macos}/review_notes.txt` | „messages only go to invited family members“ ersetzen; Prüfweg für Anfrage, Melden, Blockieren ergänzen. `test/store/review_notes_test.dart` beachten (entfällt seit #709 (Dateien und Tests nicht mehr im Repository)). | Entwurf `store/drafts/1.3.0-kontakte/review_notes.{ios,macos}.txt`, **wirkt erst im Freigabe-PR**; die Zeile `review_notes.txt` selbst ist unverändert; entfällt seit #709 (Dateien und Tests nicht mehr im Repository) |
| `Apple-Feedback/`, `docs/STORE.md` | Aussagen zu nutzergenerierten Inhalten, Altersfreigabe und Zielgruppe neu bewerten. **Vom Herausgeber zu entscheiden:** Kontakt mit Fremden kann eine andere Altersfreigabe, sichtbare Kontaktstelle für Beschwerden und Auflagen zu Inhalten nach Apple-Richtlinie 1.2 nach sich ziehen. „Kontakte: nein“ in der Datensicherheit prüfen; das Adressbuch wird weiter nicht gelesen. | Entwurf `STORE.md.contacts.md` und Abschnitt „Kontakte (V1.4, vor Veröffentlichung zu entscheiden)“ in `docs/STORE.md`; **Entscheidung beim Herausgeber**, bestehende Aussagen unverändert; `Apple-Feedback/` gibt es nicht |
| `store/privacy/privacy-policy.{de,en}.md` | Kontakte und Gruppen, Empfänger außerhalb der Familie, fremde Homeserver, Daten Dritter, Hinweis für Kinder. Die Datei hat gerade lokale Änderungen, also darauf aufsetzen. | Entwurf der Einfügungen E1 bis E5 (`privacy-policy.{de,en}.contacts.md`), **wirkt erst im Freigabe-PR**; die In-App-Erklärung hat die Sektion schon, nur bei eingeschaltetem Bereich (K6-2); entfällt seit #709 (Dateien und Tests nicht mehr im Repository) |
| `Concept.md`, `docs/ARCHITEKTUR.md`, `docs/ENTSCHEIDUNGEN.md`, `docs/OFFEN.md`, `README.md` | E-75 und SA-11 eintragen, E-39 als geändert markieren, „Gruppenchats außer dem Familienchat“ aus `OFFEN.md` entfernen, neue Grenzen aufnehmen. | erledigt in K6-5: E-114 (ohne E-75), SA-14 statt SA-11, E-39-Nachtrag, `OFFEN.md` (Zeile „umgesetzt, ausgeschaltet“, **Streichung erst mit der Freigabe**), `README.md`, `Concept.md`, `ARCHITEKTUR.md` |
| `pubspec.yaml`, `lib/app/app_version.dart` | Version 1.3.0, Test `app_version_test.dart`. | **Release-Handlung, nicht K6** (Freigabe-PR) |

## 13. Tests

| Ebene | Inhalt |
|---|---|
| Domäne | `ConversationPolicy`: vollständige Entscheidungstabelle inkl. teilweise geladener Liste; `ContactCodec`, Konfliktregel, `ContactId`, Grenzen |
| Daten | `SqlContactStore`, Migration von Version 4, `ContactSync`, Löschung bei Abmelden |
| Widget | Kontakte aus: Chat-Tab unverändert (I1); Umschalter, Kennzeichnung, Anfragen, Entwurf je Gespräch (B4), kein Status für Kontakte, Abzeichen ohne Blockierte |
| Sicherheit (`test/security/contact_penetration_test.dart`, `test/security/contact_log_test.dart`, `test/architecture_i3_test.dart`; Familie weiter `penetration_test.dart`) | `event_ref` im Kontaktraum, Kalender-, Einkaufs-, Aufgaben- und Presence-Ereignisse von Kontakten, gefälschter `contact`-Datensatz, unverschlüsselter Raum, nachträglich vergrößerter Zweierraum, Gruppeneinladung ohne Familie, ungültige Benutzer-IDs |
| Bestand | Vorhandene Tests zur Isolation bleiben unverändert grün, insbesondere „Einzelchat-Einladung von Fremden wird weder angenommen noch als Familieneinladung gezeigt“ bei ausgeschaltetem Bereich |
| E2E (`gateway_contacts_e2e_test.dart`) | Synapse: Kontakt ohne Familie auf zweitem Konto; Einzelchat und Gruppe verschlüsselt, Server sieht keinen Klartext; Status und Termine kommen nicht an; Kontakt ohne Cross-Signing; Entfernen rotiert die Sitzung; zwei Homeserver für Föderation, falls `tool/synapse` erweiterbar |
| Interop | Manuell mit Element gegenüber: Anfrage, Antwort, Gruppe, Emoji-Vergleich |
| Testplan | `docs/TESTPLAN_KONTAKTE.md` nach dem Muster von `TESTPLAN_ONBOARDING.md`, zusätzlich Pen-Test des neuen Einfallstors |

Gate-Regeln aus `docs/PLAN.md` gelten je Phase.

## 14. Umsetzung in Phasen

| Phase | Inhalt | Umfang | Abnahme |
|---|---|---|---|
| **K0** | Vorprüfung gegen Synapse und matrix.org: `join_rules` im Einladungszustand, `syncPresence`, Cross-Signing-Prüfung, Verhalten beim Austritt. Danach Abstimmung Abschnitt 15 | S | Ergebnisse dokumentiert, Entscheidungen E-75 und SA-11 eingetragen |
| **K1** | **Härtung ohne neue Funktion:** B1, B2, B3, B4, B7. Kann als Zwischenversion ausgeliefert werden | M | Alle Bestandstests grün, neue Pen-Tests grün, keine sichtbare Änderung außer behobenen Fehlern |
| **K2** | Domäne, `ConversationPolicy`, Überführung der Bestandsregeln, Store, Migration, `ContactSync`, Fake | L | Einzelchats mit Mitgliedern unverändert, Lücke aus `OFFEN.md` geschlossen, Liste synchron über zwei Geräte |
| **K3** | Einzelchats: Hinzufügen, Anfragen, Erreichbarkeit, Verifizierung, Melden/Blockieren, Oberfläche | L | Kontakt auf fremdem Konto chattet verschlüsselt; Abnahme 1–6 unten |
| **K4** | Gruppen: `ContactGroupSpec`, Anlage, Verwaltung, Mitgliederwechsel | M | Abnahme 7–9 unten. **Stand:** K4-1 bis K4-4 umgesetzt (Domäne, Gateway, Controller, Oberfläche), `ContactFlags.enabled` bleibt `false`; Abnahme 7 bis 9 stehen im Release-Gate aus |
| **K5** | Sperre durch Moderatoren (`member_policy`), Datenauskunft, Grenzen, Barrierefreiheit | M | Abnahme 10–12 unten. **Stand:** K5-1 bis K5-5 umgesetzt (Domäne und Ablage, Puffer, Gateway, Synchronisation, Controller, Oberfläche, Datenauskunft, Log-Wächter, Marke `K5 abgeschlossen`), `ContactFlags.enabled` bleibt `false`; das echte Zusammenspiel zweier Geräte steht im Release-Gate aus |
| **K6** | Store-Texte, Datenschutz, Doku, Testplan, Pen-Test, Review durch separaten Agenten, Interop | M | Abschnitt 12 erledigt, Gates grün, Release 1.3.0. **Stand:** Entwürfe und Übernahmetest, Pen-Tests, In-App-Datenschutz, E2E-Datei (nicht ausgeführt), Testplan `docs/TESTPLAN_KONTAKTE.md` und Doku umgesetzt; §12 wirkt **erst im Freigabe-PR**; Interop, E2E-Lauf, Release 1.3.0 und die Freigabe stehen aus (`ContactFlags.enabled` bleibt `false`) |

### Abnahmekriterien V1.4
1. Nach dem Update ohne Einschalten: Oberfläche, Einladungsverhalten und gesendete Ereignisse wie 1.2.1 (bis auf die
   Härtungen aus K1).
2. Eine Person ohne Familie auf anderem Konto kann als Kontakt hinzugefügt werden und mit jedem Matrix-Client antworten.
3. Einladungen Fremder wirken erst nach Einschalten und Tipp; blockierte Absender bleiben unsichtbar.
4. Ein Kontakt erhält nachweislich keine Termine, Zusagen, Einkaufs- und Aufgabenereignisse, keinen Online-Status und keine
   Angaben zur Familie (E2E am Empfängerkonto).
5. Ereignisse von Kontakten erzeugen keine Änderung an Kalender, Einkaufszettel, Aufgaben oder Status (Pen-Test).
6. Unverschlüsselte Räume werden nie genutzt, Kontakte ohne Cross-Signing werden als nicht erreichbar gemeldet.
7. Eine Gruppe mit mindestens drei Konten auf zwei Servern funktioniert mit Text, Antworten, Reaktionen und Anhängen. *(Stand K4-4:
   Oberfläche und Harness-Tests da; das echte Zusammenspiel mit drei Konten auf zwei Servern ist Plattform-Pflichtschritt im Release-Gate.)*
8. Eine entfernte Person kann danach gesendete Nachrichten nicht entschlüsseln; neu Eingeladene lesen nichts aus der Zeit
   vor der Einladung. *(Stand K4-4: Plattform-Pflichtschritt im Release-Gate, nicht Code-testbar.)*
9. Eine Gruppeneinladung wird nie als Familieneinladung gezeigt und kann nie zur Familie werden. **Präzisiert (K4-1):** „nie
   gezeigt“ gilt, wenn der Server `join_rules` im Einladungszustand liefert (Beleg im E2E, Plattform-Pflichtschritt); liefert er
   ihn nicht, wird die Einladung wie bisher angezeigt, bleibt aber nie annehmbar. *(Stand K4-4: Gruppeneinladungen zeigt die Oberfläche als eigene Gruppenkarte, nie als Familieneinladung; der Beleg gegen echte Server bleibt im Release-Gate.)*
10. Eine Sperre durch Moderatoren schaltet den Bereich beim Mitglied ab und ist nur von Moderatoren annehmbar. *(Stand K5: Domänen-, Sync-, Gateway-, Controller- und UI-Tests; echte Zustellung zwischen zwei Geräten ist Plattform-Pflichtschritt im Release-Gate.)*
11. Entwürfe bleiben je Gespräch getrennt, Kennzeichnung ist in beiden Sprachen und für Screenreader vorhanden. *(Stand K5: Matrix-Test de und en mit Semantik und Symbol, Alters-Hinweis gepinnt; TalkBack und VoiceOver auf Geräten im Release-Gate.)*
12. Keine Matrix-IDs von Kontakten oder Inhalte im Log (`AppLog`), Datenauskunft nennt die neuen Räume. *(Stand K5: Quelltextwächter über alle Kontaktpfade, Laufzeittest für Inhalte, Datenauskunft mit Ereignisarten und Tabelle `member_policies`.)*

## 15. Entscheidungen zur Abstimmung

Vorschläge des Konzepts. Abweichungen ändern nur die genannten Abschnitte.

| Frage | Vorschlag | Betrifft |
|---|---|---|
| Kontakte standardmäßig an oder aus? | **Aus**, ausdrückliches Einschalten je Konto | 8.1, I1 |
| Dürfen Moderatoren Kontakte für Mitglieder sperren? | **Ja**, ohne Altersprüfung, nur in der App durchgesetzt | 9.4 |
| Dürfen Fremde Anfragen stellen, oder nur Personen, die ich hinzugefügt habe? | **Fremde dürfen**, mit Tipp zur Annahme; sonst müssten beide Seiten FamilyNexus nutzen und sich gleichzeitig hinzufügen | 6.2, 8.4 |
| Dürfen Familienmitglieder in Gruppen mit Kontakten? | **Ja**, die Gruppe bleibt außerhalb der Familie | 8.5 |
| Bleibt die Pflicht zu Cross-Signing für Kontakte? | **Ja**, auch wenn manche Kontakte damit nicht erreichbar sind | 8.3, B5 |
| Gruppengröße | **50** | 5, 9.1 |
| Reihenfolge | **K1 vorab** als eigene Härtung ausliefern, B2 und B3 sind auch ohne Kontakte sinnvoll | 14 |
| Altersfreigabe und Store-Einstufung | **Offen**, Entscheidung des Herausgebers vor K6; kann das Release verzögern | 12 |

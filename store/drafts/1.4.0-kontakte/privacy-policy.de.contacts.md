# Entwurf der Einfügungen für die Datenschutzerklärung: Kontakte und Gruppen (1.4.0)

**Entwurf, nicht veröffentlicht.** Der Text kommt erst mit der Freigabe des Kontaktbereichs in `store/privacy/privacy-policy.de.md` (Checkliste in `docs/TESTPLAN_KONTAKTE.md`). Die deutsche Fassung ist maßgeblich; die englische Übersetzung steht in `privacy-policy.en.contacts.md`. Bei der Übernahme auch das Datum am Anfang der Erklärung anpassen.

### E1
Ziel: Abschnitt 2 (Datenarten), neuer Absatz am Ende.

**Kontakte und Gruppen (nur wenn du sie einschaltest).** Die App speichert dann Kennungen anderer Konten, deren Anzeigenamen, wie der Anbieter sie zeigt, einen Spitznamen, den du vergeben kannst, den Zustand je Kontakt (angefragt, bestätigt, blockiert) und die Gruppen, in denen du bist. Diese Liste liegt verschlüsselt im privaten Raum deines Kontos bei deinem Anbieter und verschlüsselt in der Datenbank auf deinen Geräten. Moderatoren deiner Familie können Kontakte außerhalb der Familie für ein Mitglied sperren; diese Einstellung ist ein Datensatz im Familienraum, verschlüsselt wie andere Familiendaten.

### E2
Ziel: Abschnitt 4 (Verschlüsselung, Empfänger und sichtbare Metadaten), neuer Absatz am Ende.

**Kontakte und Gruppen.** Der Inhalt von Nachrichten mit Kontakten und in Gruppen ist Ende-zu-Ende-verschlüsselt. Dein Anbieter und die Anbieter deiner Kontakte sehen aber, wer mit wem in welchem Raum und wann schreibt und wie groß ein Raum ist. Gruppennamen sind für die beteiligten Server im Klartext sichtbar. In einer Gruppe sieht jedes Mitglied Anzeigenamen und Kennung aller anderen Mitglieder. Termine, Listen und der Online-Status werden nie an Kontakte gesendet. Die Funktion „Prüfen“ fragt deinen Anbieter und den Anbieter der gesuchten Person; beide erfahren so, wen du suchst; höchstens 20 Prüfungen je Stunde sind möglich. Dein Adressbuch liest die App nicht.

### E3
Ziel: Abschnitt 5 (Online-Status, Blockieren und Meldungen), ersetzt den Absatz „Blockierungen werden lokal in der verschlüsselten Datenbank gespeichert.“

**Blockierungen.** Blockierte Konten werden lokal in der verschlüsselten Datenbank gespeichert. Mit eingeschalteten Kontakten wird zusätzlich ein Vermerk der Blockierung im privaten Raum deines Kontos gespeichert, damit sie auf allen deinen Geräten gilt. Das Blockieren verbirgt Inhalte auf deinem Gerät; es entfernt die betroffene Person nicht automatisch aus der Familie und nimmt bereits empfangene Inhalte nicht zurück. Entfernst du einen Kontakt oder verlässt du eine Gruppe, verlässt du den Raum; bereits gesendete Nachrichten bleiben bei der Gegenseite.

### E4
Ziel: Abschnitt 11 (Speicherdauer und Löschung), neuer Absatz nach dem Absatz zum Abmelden.

**Kontakte.** Unter **Einstellungen → Datenschutz → Alle lokalen Daten löschen** entfernt die App auch die Kontaktliste und die Gruppen vom Gerät; der Datensatz im privaten Raum deines Kontos beim Anbieter wird dadurch nicht entfernt. Ein Familienwechsel löscht Kontakte nicht. Ausschalten löscht nichts.

### E5
Ziel: Abschnitt 12 (Kinder und Jugendliche), neuer Absatz am Ende.

**Kontakte außerhalb der Familie.** Die App prüft kein Alter. Moderatoren einer Familie können Kontakte außerhalb der Familie für jedes Mitglied sperren. Die Sperre setzt nur diese App durch; eine andere Matrix-App kann das Konto weiter nutzen.

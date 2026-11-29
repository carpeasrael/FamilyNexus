# Draft insertions for the privacy policy: contacts and groups (1.4.0)

**Draft, not published.** The text is added to `store/privacy/privacy-policy.en.md` only together with the release of the contacts area (checklist in `docs/TESTPLAN_KONTAKTE.md`). The German original is `privacy-policy.de.contacts.md`; if the two versions differ, the German version prevails. On adoption, also adjust the date at the top of the policy.

### E1
Target: Section 2 (types of data), new paragraph at the end.

**Contacts and groups (only if you turn them on).** The app then stores contact IDs of other accounts, their display names as the provider shows them, a nickname you may assign, the state of each contact (requested, confirmed, blocked) and the groups you belong to. This list is stored encrypted in the private room of your account at your provider and, encrypted, in the database on your devices. Moderators of your family can block contacts outside the family for a member; this setting is a record in the family room, encrypted like other family data.

### E2
Target: Section 4 (encryption, recipients and visible metadata), new paragraph at the end.

**Contacts and groups.** The content of messages with contacts and in groups is end-to-end encrypted. Your provider and the providers of your contacts can still see who talks to whom, in which room, when, and how large a room is. Group names are visible in plain text to the servers involved. In a group, every member sees the display name and ID of all other members. Events, lists and the online status are never sent to contacts. The “Check” function asks your provider and the provider of the person you look up, so both learn whom you are looking for; at most 20 checks are possible per hour. The app does not read your phone book.

### E3
Target: Section 5 (online status, blocks and reports), replaces the paragraph “Blocks are stored locally in the encrypted database.”

**Blocks.** Blocked accounts are stored locally in the encrypted database. With contacts turned on, a record of the block is additionally stored in the private room of your account, so that it applies on all your devices. Blocking hides content on your device; it does not automatically remove the person concerned from the family and does not withdraw content they have already received. If you remove a contact or leave a group, you leave the room; messages already sent remain with the other side.

### E4
Target: Section 11 (retention period and deletion), new paragraph after the paragraph on signing out.

**Contacts.** Under **Settings → Privacy → Delete all local data**, the app also removes the contact list and groups from the device; the record in the private room of your account at your provider is not removed by this. Switching families does not delete contacts. Turning contacts off deletes nothing.

### E5
Target: Section 12 (children and young people), new paragraph at the end.

**Contacts outside the family.** The app does not check age. Moderators of a family can block contacts outside the family for each member. The block is enforced only by this app; another Matrix app can still use the account.

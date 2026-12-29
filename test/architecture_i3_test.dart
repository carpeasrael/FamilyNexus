import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// #119, K6 (E-114, Invariante I3): Kein Sendeweg für Familiendaten nimmt eine Gesprächskennung. Wer Termine, Einkauf, Aufgaben,
/// Themen, Geburtstage, Avatar, Online-Status oder Sperren sendet, adressiert ausschließlich den Familienraum oder den privaten
/// Raum, nie ein Gespräch (`threadId`) oder einen beliebigen Raum (`roomId`). Der Wächter liest die Schnittstelle `MatrixGateway`:
/// Jede Methode mit einem Parameter `threadId` oder `roomId` steht in der festen Liste unten; eine neue Methode macht ihn rot und
/// verlangt eine bewusste Einordnung (Gespräch, Buch, Gruppe) statt eines stillen Sendewegs.
///
/// Grenze: Der Wächter prüft Namen von Parametern der Schnittstelle, nicht die Implementierung; ein Sendeweg mit anderer
/// Parameterbezeichnung (z. B. `target`) würde nicht erkannt. Die Implementierung der Familienwege stützen
/// `architecture_contacts_test.dart` (Signal-Scan) und `contact_penetration_test.dart`.
void main() {
  /// Methoden der Schnittstelle mit `threadId` oder `roomId`, je Gruppe begründet.
  const conversation = <String>{
    // Gespräche (Familienchat, Einzelchats, Kontakt-Einzelchats, Gruppen): Nachrichten, Reaktionen, Anhänge, Lesestand.
    'messagesIn', 'unreadIn', 'firstUnreadIdIn', 'markChatRead', 'loadOlderMessages', 'sendMessage', 'sendReaction', 'sendAttachment',
    'retryMessage', 'loadAttachment', 'isThreadOpen', 'openThread', 'leaveConversation',
  };
  const invitations = <String>{
    // Einladungen und Anfragen (Raumkennung der Einladung).
    'acceptInvitation', 'declineInvitation', 'declineContactRequest', 'acceptGroupInvite',
  };
  const books = <String>{
    // Kassenbuch (eigene Räume, E-113), nie Kalender-/Einkaufs-/Aufgabendaten.
    'inviteToBook', 'removeFromBook', 'leaveBook', 'acceptBookInvitation', 'declineBookInvitation', 'verifyBookRecipients',
    'reconcileBook', 'bookHistory', 'bookHistoryComplete', 'bookUndecryptableCount', 'bookRoomGone', 'bookKnownMembers', 'bookMembers',
    'publishBookEvents', 'sendBookReceipt', 'loadBookReceipt', 'redactBookReceipt',
  };
  const groups = <String>{
    // Gruppen (K4): Mitgliederverwaltung, kein Sendeweg für Familiendaten.
    'groupMembers', 'inviteToGroup', 'removeFromGroup', 'setGroupAdmin',
  };
  final allowed = <String>{...conversation, ...invitations, ...books, ...groups};

  /// Sendewege für Familiendaten: ohne Raum- oder Gesprächsparameter.
  const familyData = <String>{
    'publishSharedEvent', 'publishPrivateEvent', 'publishRsvp', 'shareEventInChat', 'announcePresence', 'publishShoppingItem',
    'publishTaskList', 'publishTaskLog', 'publishEventTheme', 'publishAvatarPhoto', 'publishAvatarReset', 'publishMemberPolicy',
    'publishAnniversary', 'publishTimeOff', 'publishContactRecord',
  };

  String code(String t) => t.split('\n').where((l) => !l.trimLeft().startsWith('//')).join('\n');

  /// Methodendeklarationen im Rumpf von `abstract class MatrixGateway` (Name, Parametertext); Klammern werden bilanziert.
  Map<String, String> methods(String source) {
    final text = code(source);
    final start = text.indexOf('abstract class MatrixGateway');
    expect(start, greaterThanOrEqualTo(0));
    final open = text.indexOf('{', start);
    final result = <String, String>{};
    var depth = 0;
    var parens = 0;
    final buf = StringBuffer();
    for (var i = open + 1; i < text.length; i++) {
      final c = text[i];
      if (c == '(') parens++;
      if (c == ')') parens--;
      if (c == '{') depth++;
      if (c == '}') {
        if (depth == 0) break;
        depth--;
      }
      if (c == ';' && parens == 0 && depth == 0) {
        final stmt = buf.toString();
        buf.clear();
        final p = stmt.indexOf('(');
        if (p > 0) {
          final m = RegExp(r'(\w+)\s*$').firstMatch(stmt.substring(0, p));
          // Parameter bis zur passenden Klammer.
          var d = 0;
          var end = p;
          for (; end < stmt.length; end++) {
            if (stmt[end] == '(') d++;
            if (stmt[end] == ')' && --d == 0) break;
          }
          if (m != null) result[m.group(1)!] = stmt.substring(p + 1, end);
        }
        continue;
      }
      buf.write(c);
    }
    return result;
  }

  Set<String> withScope(Map<String, String> m) => <String>{
        for (final e in m.entries)
          if (RegExp(r'\b(threadId|roomId)\b').hasMatch(e.value)) e.key,
      };

  final source = File('lib/data/matrix/matrix_gateway.dart').readAsStringSync();

  test('I3: jede Methode der Schnittstelle mit threadId oder roomId steht in der festen Liste (und die Liste enthält nichts Überzähliges)', () {
    final m = methods(source);
    expect(m.length, greaterThan(100), reason: 'der Wächter erfasst die Schnittstelle (Ist-Stand über 100 Methoden)');
    final scoped = withScope(m);
    expect(scoped.difference(allowed), isEmpty, reason: 'neue Methode mit Gesprächs- oder Raumkennung: bewusst einordnen (I3)');
    expect(allowed.difference(scoped), isEmpty, reason: 'veraltete Allowlist: Methode gibt es nicht mehr oder ohne Kennung');
  });

  test('I3: kein Sendeweg für Familiendaten hat threadId oder roomId, alle existieren', () {
    final m = methods(source);
    for (final name in familyData) {
      expect(m.containsKey(name), isTrue, reason: '$name fehlt in der Schnittstelle (Liste aktualisieren)');
      expect(RegExp(r'\b(threadId|roomId|peerId|conversationId)\b').hasMatch(m[name]!), isFalse, reason: name);
    }
    expect(familyData.intersection(allowed), isEmpty);
  });

  test('Gegenprobe: eine erfundene Methode mit threadId würde erkannt, eine ohne nicht', () {
    final fake = '''
abstract class MatrixGateway {
  Future<void> publishSharedEvent(CalendarEvent event);
  Future<void> publishToChat(CalendarEvent event, {String threadId = 'x'});
  Future<void> leaveThing(
    String roomId,
  );
}
''';
    final m = methods(fake);
    expect(m.keys, <String>['publishSharedEvent', 'publishToChat', 'leaveThing']);
    expect(withScope(m), <String>{'publishToChat', 'leaveThing'});
  });
}

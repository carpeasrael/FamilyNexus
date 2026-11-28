import 'package:family_nexus/data/matrix/matrix_gateway.dart' show GatewayError, GatewayException;
import 'package:family_nexus/features/common/error_text.dart';
import 'package:family_nexus/l10n/gen/app_localizations.dart';
import 'package:family_nexus/l10n/gen/app_localizations_de.dart';
import 'package:family_nexus/l10n/gen/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// #119, K4-4: Zähltexte der Gruppen brauchen einen Plural (0, 1, 2), in de und en; jeder Gateway-Fehler hat einen Text.
void main() {
  test('de: Mitglieder und Ungelesenes im Singular und Plural', () {
    final l = AppLocalizationsDe();
    expect(l.chatGroupMembers(0), '0 Mitglieder');
    expect(l.chatGroupMembers(1), '1 Mitglied');
    expect(l.chatGroupMembers(2), '2 Mitglieder');
    expect(l.contactsGroupUnread(1), '1 ungelesen');
    expect(l.contactsGroupUnread(2), '2 ungelesen');
  });

  test('en: members and unread in singular and plural', () {
    final l = AppLocalizationsEn();
    expect(l.chatGroupMembers(0), '0 members');
    expect(l.chatGroupMembers(1), '1 member');
    expect(l.chatGroupMembers(2), '2 members');
    expect(l.contactsGroupUnread(1), '1 unread');
    expect(l.contactsGroupUnread(2), '2 unread');
  });

  test('jeder GatewayError hat in de und en einen nicht leeren Text (insbesondere groupFull und groupBusy)', () {
    for (final l in <AppLocalizations>[AppLocalizationsDe(), AppLocalizationsEn()]) {
      for (final e in GatewayError.values) {
        expect(errorText(l, GatewayException(e)).trim(), isNotEmpty, reason: '${l.localeName}/${e.name}');
      }
      expect(errorText(l, const GatewayException(GatewayError.groupFull)), contains('50'));
    }
  });
}

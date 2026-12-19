import 'package:family_nexus/domain/family.dart';
import 'package:family_nexus/domain/permissions.dart';
import 'package:family_nexus/domain/storage/privacy_rule.dart';
import 'package:family_nexus/domain/storage/storage_area.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/storage/storage_vectors.dart';

// #715 PR 2a (S1-AC3, Lösung 5.4, FS §7): Rechte des Familienspeichers in `lib/domain/permissions.dart`, deny by
// default (STD-SEC-02). Browserfähig: ohne `dart:io`, ohne Isolate, ohne `@TestOn`.

const String _mod = '@mod:x';
const String _mem = '@mem:x';
const String _kid = '@kid:x';
const String _inv = '@inv:x';
const String _mod2 = '@mod2:x';

FamilyMember _m(String id, Role r, [MemberStatus s = MemberStatus.joined]) =>
    FamilyMember(userId: id, displayName: id, role: r, status: s);

Family _family(String me) => Family(
      roomId: '!r:x',
      name: 'F',
      myUserId: me,
      members: <FamilyMember>[
        _m(_mod, Role.moderator),
        _m(_mem, Role.member),
        _m(_kid, Role.member),
        _m(_inv, Role.member, MemberStatus.invited),
        _m(_mod2, Role.moderator, MemberStatus.invited),
      ],
    );

PrivateFrom _d(String iso) => PrivateFrom.tryParse(iso)!;

void main() {
  const shared = SharedArea();
  final private = PrivateArea(vPerson);
  final attachments = AttachmentArea(vPerson);
  final personal = <String, StorageArea>{'PrivateArea': private, 'AttachmentArea': attachments};

  group('AC-052 S1-AC3: canConfigureStorage und canWriteArea', () {
    test('AC-052 S1-AC3: canConfigureStorage genau bei isModerator', () {
      expect(Permissions.canConfigureStorage(_family(_mod)), isTrue);
      expect(Permissions.canConfigureStorage(_family(_mem)), isFalse);
      expect(Permissions.canConfigureStorage(_family(_kid)), isFalse);
      for (final me in <String>[_mod, _mem, _kid, _inv, _mod2]) {
        final f = _family(me);
        expect(Permissions.canConfigureStorage(f), Permissions.isModerator(f), reason: me);
      }
    });

    test('AC-052 S1-AC3: SharedArea wahr genau bei actorIsJoined, auch ein nicht beigetretener Moderator falsch', () {
      expect(Permissions.canWriteArea(area: shared, actor: _mem, actorIsJoined: true), isTrue);
      expect(Permissions.canWriteArea(area: shared, actor: _mod, actorIsJoined: true), isTrue);
      expect(Permissions.canWriteArea(area: shared, actor: _mod2, actorIsJoined: false), isFalse);
      expect(Permissions.canWriteArea(area: shared, actor: _inv, actorIsJoined: false), isFalse);
    });

    personal.forEach((label, area) {
      test('AC-052 S1-AC3: $label wahr genau bei actor == areaOwner, areaOwner null falsch, Moderator falsch', () {
        expect(Permissions.canWriteArea(area: area, actor: _kid, actorIsJoined: true, areaOwner: _kid), isTrue);
        expect(Permissions.canWriteArea(area: area, actor: _kid, actorIsJoined: true), isFalse);
        expect(Permissions.canWriteArea(area: area, actor: _kid, actorIsJoined: true, areaOwner: null), isFalse);
        expect(Permissions.canWriteArea(area: area, actor: _mod, actorIsJoined: true, areaOwner: _kid), isFalse,
            reason: 'Moderator schreibt nie in fremde private Bereiche, auch unter 14 nicht (Kriterium 4)');
        expect(Permissions.canWriteArea(area: area, actor: _mem, actorIsJoined: true, areaOwner: _kid), isFalse);
      });
    });
  });

  group('AC-053 S1-AC3: canDeleteStorageItem und canRenameStorageItem', () {
    final rules = <String, bool Function({
      required StorageArea area,
      required String ownerId,
      required String actor,
      required bool actorIsModerator,
      String? areaOwner,
    })>{
      'canDeleteStorageItem': Permissions.canDeleteStorageItem,
      'canRenameStorageItem': Permissions.canRenameStorageItem,
    };

    rules.forEach((name, rule) {
      test('AC-053 S1-AC3: $name im gemeinsamen Bereich: eigener wahr, Moderator fremd wahr, Mitglied fremd falsch', () {
        expect(rule(area: shared, ownerId: _mem, actor: _mem, actorIsModerator: false), isTrue);
        expect(rule(area: shared, ownerId: _mem, actor: _mod, actorIsModerator: true), isTrue);
        expect(rule(area: shared, ownerId: _mod, actor: _mem, actorIsModerator: false), isFalse);
        expect(rule(area: shared, ownerId: _kid, actor: _mem, actorIsModerator: false), isFalse);
      });

      personal.forEach((label, area) {
        test('AC-053 S1-AC3: $name in $label: Person wahr (auch bei fremdem owner), Moderator falsch, ohne areaOwner falsch', () {
          expect(rule(area: area, ownerId: _kid, actor: _kid, actorIsModerator: false, areaOwner: _kid), isTrue);
          expect(rule(area: area, ownerId: _mod, actor: _kid, actorIsModerator: false, areaOwner: _kid), isTrue,
              reason: 'fremder owner („nicht nutzbar“): die Person darf trotzdem');
          expect(rule(area: area, ownerId: _kid, actor: _mod, actorIsModerator: true, areaOwner: _kid), isFalse,
              reason: 'Moderator ≠ areaOwner, auch unter 14 (Kriterium 4)');
          expect(rule(area: area, ownerId: _mod, actor: _mod, actorIsModerator: true, areaOwner: _kid), isFalse,
              reason: 'im privaten Bereich zählt actor == areaOwner, nicht owner');
          expect(rule(area: area, ownerId: _kid, actor: _kid, actorIsModerator: false), isFalse);
          expect(rule(area: area, ownerId: _kid, actor: _kid, actorIsModerator: false, areaOwner: null), isFalse);
        });
      });
    });
  });

  group('AC-054 S1-AC3: canReplaceStorageItem', () {
    test('AC-054 S1-AC3: gemeinsam: eigener wahr, Moderator fremd falsch, Mitglied fremd falsch', () {
      expect(Permissions.canReplaceStorageItem(area: shared, ownerId: _mem, actor: _mem), isTrue);
      expect(Permissions.canReplaceStorageItem(area: shared, ownerId: _mem, actor: _mod), isFalse);
      expect(Permissions.canReplaceStorageItem(area: shared, ownerId: _mod, actor: _mem), isFalse);
    });

    personal.forEach((label, area) {
      test('AC-054 S1-AC3: $label wahr genau bei actor == areaOwner, auch bei owner @mod:x', () {
        expect(Permissions.canReplaceStorageItem(area: area, ownerId: _kid, actor: _kid, areaOwner: _kid), isTrue);
        expect(Permissions.canReplaceStorageItem(area: area, ownerId: _mod, actor: _kid, areaOwner: _kid), isTrue);
        expect(Permissions.canReplaceStorageItem(area: area, ownerId: _mod, actor: _mod, areaOwner: _kid), isFalse);
        expect(Permissions.canReplaceStorageItem(area: area, ownerId: _kid, actor: _kid), isFalse);
      });
    });
  });

  group('AC-055 S1-AC3: canReadPrivateArea (deny by default), heute = 2026-12-14', () {
    final today = _d('2026-12-14');
    bool read(String me, String target, String? pf, {bool withFamily = true}) => Permissions.canReadPrivateArea(
          targetUserId: target,
          me: me,
          family: withFamily ? _family(me) : null,
          privateFrom: pf == null ? null : _d(pf),
          today: today,
        );

    test('AC-055 S1-AC3: eigene Person liest immer, privateFrom beliebig, auch null', () {
      for (final pf in <String?>[null, '2026-12-13', '2026-12-14', '2027-01-01']) {
        expect(read(_kid, _kid, pf), isTrue, reason: 'privateFrom $pf');
      }
      expect(read(_kid, _kid, null, withFamily: false), isTrue);
    });

    test('AC-055 S1-AC3: beigetretener Moderator liest vor dem Stichtag (2027-01-01)', () {
      expect(read(_mod, _kid, '2027-01-01'), isTrue);
    });

    test('AC-055 S1-AC3: Moderator am Stichtag 2026-12-14 falsch', () {
      expect(read(_mod, _kid, '2026-12-14'), isFalse);
    });

    test('AC-055 S1-AC3: Moderator nach dem Stichtag (2026-12-13) falsch', () {
      expect(read(_mod, _kid, '2026-12-13'), isFalse);
    });

    test('AC-055 S1-AC3: Moderator ohne Angabe (privateFrom null) falsch', () {
      expect(read(_mod, _kid, null), isFalse);
    });

    test('AC-055 S1-AC3: Mitglied falsch, auch vor dem Stichtag', () {
      expect(read(_mem, _kid, '2027-01-01'), isFalse);
    });

    test('AC-055 S1-AC3: nicht beigetretener Moderator @mod2:x falsch', () {
      expect(read(_mod2, _kid, '2027-01-01'), isFalse);
    });

    test('AC-055 S1-AC3: Ziel nicht beigetreten (@inv:x) falsch', () {
      expect(read(_mod, _inv, '2027-01-01'), isFalse);
    });

    test('AC-055 S1-AC3: Familie null falsch', () {
      expect(read(_mod, _kid, '2027-01-01', withFamily: false), isFalse);
    });
  });
}

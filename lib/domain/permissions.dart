import 'family.dart';
import 'storage/privacy_rule.dart';
import 'storage/storage_area.dart';

/// Rechte nach Concept (Tabelle „Rollen und Rechte“) und E-10. Reine Logik;
/// zusätzlich zur UI prüfen auch das Gateway und letztlich der Matrix-Server.
class Permissions {
  const Permissions._();

  static bool isModerator(Family f) => f.myRole == Role.moderator;

  /// Neue Mitglieder einladen und Beitrittsanfragen entscheiden.
  static bool canInvite(Family f) => isModerator(f);

  static bool canConfigure(Family f) => isModerator(f);

  /// Zum Moderator ernennen: nur Moderatoren, nur gegenüber beigetretenen Mitgliedern.
  static bool canPromote(Family f, FamilyMember target) =>
      isModerator(f) &&
      target.status == MemberStatus.joined &&
      target.role == Role.member &&
      target.userId != f.myUserId;

  /// Entfernen: nur Moderatoren, nur Mitglieder (Moderatoren sind gleichrangig und
  /// können einander nicht entfernen, E-10), nicht sich selbst.
  static bool canRemove(Family f, FamilyMember target) =>
      isModerator(f) && target.userId != f.myUserId && target.role == Role.member;

  /// Beitrittsanfragen bestätigen oder ablehnen.
  static bool canDecideRequest(Family f, FamilyMember target) =>
      isModerator(f) && target.status == MemberStatus.requested;

  /// Ist [userId] aktuell ein beigetretener Moderator der Familie? (Prüfung fremder Aufgabenlisten, E-51.)
  static bool isModeratorId(Family? f, String userId) {
    final m = f?.member(userId);
    return m != null && m.status == MemberStatus.joined && m.role == Role.moderator;
  }

  /// Rolle eines beigetretenen Mitglieds; `null`, wenn die Familie oder das Mitglied (noch) unbekannt oder nicht
  /// beigetreten ist (#431, E-112).
  static Role? roleOf(Family? f, String userId) {
    final m = f?.member(userId);
    return m != null && m.status == MemberStatus.joined ? m.role : null;
  }

  /// Aufgabenlisten anlegen, ändern, zuweisen und löschen: nur Moderatoren (E-51).
  static bool canManageTasks(Family f) => isModerator(f);

  /// Aufgaben abhaken: nur die zugewiesene Person (E-51).
  static bool canCompleteTask({required String assignee, required String me, required bool deleted}) =>
      !deleted && assignee == me;

  /// Geteilte Termine ändern: der Besitzer und Moderatoren (E-112, kehrt E-10 für Bearbeiten um). Löschen und
  /// Sichtbarkeit wechseln bleiben beim Besitzer ([canDeleteEvent]).
  static bool canEditEvent({
    required String ownerId,
    required String me,
    required bool deleted,
    bool moderator = false,
    bool shared = false,
  }) =>
      !deleted && (ownerId == me || (moderator && shared));

  static bool canDeleteEvent({required String ownerId, required String me, required bool deleted}) =>
      !deleted && ownerId == me;

  // Familienspeicher (#715 S1, Lösung #715, 5.4; deny by default).

  /// Familienspeicher einrichten (Server, Zugang, Kontingent): genau bei [isModerator].
  static bool canConfigureStorage(Family f) => isModerator(f);

  /// In den Bereich [area] schreiben: im gemeinsamen Bereich genau bei [actorIsJoined] (auch ein nicht
  /// beigetretener Moderator nicht); im privaten Bereich und bei Anhängen genau bei `actor == areaOwner`. Ohne
  /// [areaOwner] falsch; Moderatoren schreiben fremde private Bereiche nie, auch unter 14 nicht. O(1).
  ///
  /// Vorbedingung: Bei `PrivateArea(p)`/`AttachmentArea(p)` ist [areaOwner] die Matrix-ID der Person p aus dem
  /// bestätigten Mitgliedszustand, nie standardmäßig die eigene ID; [actor] (eigene Matrix-ID) und [actorIsJoined]
  /// stammen aus dem bestätigten Zustand beigetretener Mitglieder. Die Domäne kann diese Zuordnung nicht prüfen.
  static bool canWriteArea({
    required StorageArea area,
    required String actor,
    required bool actorIsJoined,
    String? areaOwner,
  }) =>
      switch (area) {
        SharedArea() => actorIsJoined,
        PrivateArea() || AttachmentArea() => _isAreaOwner(actor, areaOwner),
      };

  /// Eintrag löschen: im gemeinsamen Bereich der Besitzer ([ownerId] = [actor]) und Moderatoren; im privaten Bereich
  /// und bei Anhängen genau die Person des Bereichs (`actor == areaOwner`, auch bei fremdem [ownerId]).
  ///
  /// Prüft kein Schreibrecht im Bereich und gilt nur nach [canWriteArea] (wie in `ManifestOps.apply`). O(1).
  ///
  /// Vorbedingung: Bei `PrivateArea(p)`/`AttachmentArea(p)` ist [areaOwner] die Matrix-ID der Person p aus dem
  /// bestätigten Mitgliedszustand, nie standardmäßig die eigene ID; [actor] (eigene Matrix-ID) und
  /// [actorIsModerator] stammen aus dem bestätigten Zustand beigetretener Mitglieder. Die Domäne kann diese
  /// Zuordnung nicht prüfen.
  static bool canDeleteStorageItem({
    required StorageArea area,
    required String ownerId,
    required String actor,
    required bool actorIsModerator,
    String? areaOwner,
  }) =>
      _canManageItem(
        area: area,
        ownerId: ownerId,
        actor: actor,
        actorIsModerator: actorIsModerator,
        areaOwner: areaOwner,
      );

  /// Eintrag umbenennen: dieselbe Regel wie [canDeleteStorageItem]. Prüft kein Schreibrecht im Bereich und gilt nur
  /// nach [canWriteArea]. O(1).
  ///
  /// Vorbedingung: Bei `PrivateArea(p)`/`AttachmentArea(p)` ist [areaOwner] die Matrix-ID der Person p aus dem
  /// bestätigten Mitgliedszustand, nie standardmäßig die eigene ID; [actor] (eigene Matrix-ID) und
  /// [actorIsModerator] stammen aus dem bestätigten Zustand beigetretener Mitglieder. Die Domäne kann diese
  /// Zuordnung nicht prüfen.
  static bool canRenameStorageItem({
    required StorageArea area,
    required String ownerId,
    required String actor,
    required bool actorIsModerator,
    String? areaOwner,
  }) =>
      _canManageItem(
        area: area,
        ownerId: ownerId,
        actor: actor,
        actorIsModerator: actorIsModerator,
        areaOwner: areaOwner,
      );

  /// Inhalt eines Eintrags ersetzen: im gemeinsamen Bereich nur der Besitzer ([ownerId] = [actor]), auch kein
  /// Moderator; im privaten Bereich und bei Anhängen genau die Person des Bereichs (`actor == areaOwner`).
  ///
  /// Prüft kein Schreibrecht im Bereich und gilt nur nach [canWriteArea]. O(1).
  ///
  /// Vorbedingung: Bei `PrivateArea(p)`/`AttachmentArea(p)` ist [areaOwner] die Matrix-ID der Person p aus dem
  /// bestätigten Mitgliedszustand, nie standardmäßig die eigene ID; [actor] (eigene Matrix-ID) stammt aus dem
  /// bestätigten Zustand beigetretener Mitglieder. Die Domäne kann diese Zuordnung nicht prüfen.
  static bool canReplaceStorageItem({
    required StorageArea area,
    required String ownerId,
    required String actor,
    String? areaOwner,
  }) =>
      switch (area) {
        SharedArea() => ownerId == actor,
        PrivateArea() || AttachmentArea() => _isAreaOwner(actor, areaOwner),
      };

  /// Den privaten Bereich der Person [targetUserId] lesen: die Person selbst immer; sonst nur ein beigetretener
  /// Moderator ([me]) bei beigetretener Person, solange der Stichtag [privateFrom] gesetzt ist und [today] davor
  /// liegt (`PrivacyRule.readableByModerators`). Ohne [family] und in jedem anderen Fall falsch.
  ///
  /// Vorbedingung: [targetUserId] ist die Matrix-ID der Person des Bereichs aus dem bestätigten Mitgliedszustand, nie
  /// standardmäßig die eigene ID; [me] (eigene Matrix-ID) und [family] stammen aus dem bestätigten Zustand
  /// beigetretener Mitglieder; [privateFrom] ist der gespeicherte Stichtag der Person [targetUserId]. Die Domäne kann
  /// diese Zuordnung nicht prüfen. O(Zahl der Mitglieder).
  static bool canReadPrivateArea({
    required String targetUserId,
    required String me,
    required Family? family,
    required PrivateFrom? privateFrom,
    required PrivateFrom today,
  }) =>
      targetUserId == me ||
      (isModeratorId(family, me) &&
          roleOf(family, targetUserId) != null &&
          PrivacyRule.readableByModerators(privateFrom, today));

  static bool _canManageItem({
    required StorageArea area,
    required String ownerId,
    required String actor,
    required bool actorIsModerator,
    String? areaOwner,
  }) =>
      switch (area) {
        SharedArea() => ownerId == actor || actorIsModerator,
        PrivateArea() || AttachmentArea() => _isAreaOwner(actor, areaOwner),
      };

  /// Person des Bereichs bekannt und gleich dem Handelnden (deny by default ohne [areaOwner]).
  static bool _isAreaOwner(String actor, String? areaOwner) => areaOwner != null && actor == areaOwner;
}

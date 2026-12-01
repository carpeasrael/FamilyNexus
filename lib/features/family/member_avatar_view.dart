import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../domain/family.dart';
import '../../ui/theme/tokens.dart';
import '../presence/presence_view.dart';
import 'avatar_presets_ui.dart';

/// Avatar eines Familienmitglieds (#422, E-101): der gewählte eingebaute Avatar, sonst ein Kreis in der Personenfarbe
/// mit dem Anfangsbuchstaben des Anzeigenamens. Gezeigt wird die Wahl nur für beigetretene Mitglieder.
///
/// * [colorIndex]: Personenfarbe (Palettenindex); die Aufrufer reichen `colorIndexFor` oder
///   `AuroraTokens.personColorFallback` durch.
/// * [ring]: setzt die Personenfarbe als Rand (Kalender: Termine bleiben unterscheidbar).
/// * [online]: optionaler Online-Punkt am Avatar (ersetzt den eigenen Punkt; der Text steht daneben).
///
/// Der Avatar ist dekorativ ([ExcludeSemantics]): der Name steht an jeder Stelle daneben, nie nur das Bild. Ohne
/// `AppScope` (Widget-Tests) erscheint der Rückfall in der übergebenen Farbe mit `?`.
class MemberAvatarView extends StatelessWidget {
  MemberAvatarView({
    required this.userId,
    required this.size,
    required this.colorIndex,
    this.online,
    this.ring = false,
    this.fallbackName,
  }) : super(key: ValueKey<String>('avatar-$userId'));

  final String userId;
  final double size;
  final int colorIndex;
  final bool? online;
  final bool ring;

  /// Name, den die Oberfläche neben dem Avatar zeigt, für Personen, die nicht mehr in der Familie stehen (Konto gelöscht,
  /// entfernt; #551): Er liefert dann den Buchstaben. Ohne Namen bleibt „?“.
  final String? fallbackName;

  /// Ab dieser Größe (einschließlich) zeichnet der Rückfall den Buchstaben; kleinere bleiben ein einfarbiger Kreis.
  static const double letterMinSize = 20;

  /// Kontrast, den Buchstabe und Symbol auf der Farbfläche mindestens erreichen (WCAG: Text 4,5, Symbol 3).
  static const double letterContrast = 4.5;
  static const double iconContrast = 3;

  @override
  Widget build(BuildContext context) {
    final gateway = AppScope.maybeOf(context)?.gateway;
    if (gateway == null) return AvatarFace(preset: null, letter: _letterOf(fallbackName), size: size, colorIndex: colorIndex, online: online, ring: ring);
    // Fotos (#434, E-111): der Zwischenspeicher gehört zum Kalender-Controller; ohne ihn bleibt es bei Avatar und Buchstabe.
    final images = AppScope.maybeOf(context)?.calendar?.avatarPhotoImages;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable?>[gateway.avatarRevision, images]),
      builder: (context, _) {
        final family = gateway.family;
        final member = family?.member(userId);
        // Ohne Familie (noch nicht aufgebaut) ist der Beitrittsstatus unbekannt und gilt als beigetreten.
        final joined = family == null || member?.status == MemberStatus.joined;
        final preset = joined ? gateway.avatarOf(userId) : null;
        final photo = joined ? images?.imageOf(userId) : null;
        final name = member?.displayName ?? '';
        return AvatarFace(
          preset: preset,
          photo: photo,
          letter: name.isEmpty ? _letterOf(fallbackName) : _initial(name),
          size: size,
          colorIndex: colorIndex,
          online: online,
          ring: ring,
        );
      },
    );
  }

  static String _initial(String name) => name.characters.first.toUpperCase();

  static String _letterOf(String? name) {
    final n = name?.trim() ?? '';
    return n.isEmpty ? '?' : _initial(n);
  }
}

/// Personenfarbe (Palettenindex): lokal gespeicherte Farbe des Kalenders, sonst aus der Kennung abgeleitet.
int personColorOf(AppServices? services, String userId) =>
    services?.calendar?.colorIndexFor(userId) ?? AuroraTokens.personColorFallback(userId);

/// Gezeichneter Avatar ohne Datenzugriff: der eingebaute Avatar [preset], sonst der Rückfall (Personenfarbe mit
/// [letter] ab [MemberAvatarView.letterMinSize]). Dekorativ, siehe [MemberAvatarView].
class AvatarFace extends StatelessWidget {
  const AvatarFace({
    super.key,
    required this.preset,
    required this.letter,
    required this.size,
    required this.colorIndex,
    this.photo,
    this.online,
    this.ring = false,
  });

  /// Eigenes Foto (#434): hat Vorrang vor [preset]; ohne Foto gilt der Rückfall Avatar, dann Buchstabe.
  final ui.Image? photo;
  final String? preset;
  final String letter;
  final double size;
  final int colorIndex;
  final bool? online;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final person = AuroraTokens.personColors[colorIndex % AuroraTokens.personColors.length];
    final style = preset == null ? null : AvatarPresetsUi.styles[preset];
    final bg = style == null ? person : AvatarPresetsUi.background(style);
    final fg = AvatarPresetsUi.foregroundOn(bg);
    final borderWidth = size >= MemberAvatarView.letterMinSize ? 2.0 : 1.5;
    Widget face = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: ring ? Border.all(color: person, width: borderWidth) : null,
      ),
      child: Center(
        child: photo != null
            ? ClipOval(
                child: RawImage(
                  image: photo,
                  width: ring ? size - 2 * borderWidth : size,
                  height: ring ? size - 2 * borderWidth : size,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                ),
              )
            : style != null
            ? Icon(style.icon, size: size * 0.6, color: fg)
            : (size >= MemberAvatarView.letterMinSize
                ? Text(letter, style: TextStyle(color: fg, fontSize: size * 0.5, fontWeight: FontWeight.w600, height: 1))
                : null),
      ),
    );
    face = ExcludeSemantics(child: SizedBox(width: size, height: size, child: face));
    final dot = online;
    if (dot == null) return face;
    final dotSize = size >= 40 ? 12.0 : 10.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: <Widget>[
        face,
        Positioned(right: -2, bottom: -2, child: PresenceDot(online: dot, size: dotSize)),
      ]),
    );
  }
}

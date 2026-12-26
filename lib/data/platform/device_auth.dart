import 'package:local_auth/local_auth.dart';

import '../../core/app_log.dart';
import '../../core/platform_info.dart';

/// Authentifizierung mit den Geräteanmeldedaten des Betriebssystems (PIN, Muster,
/// Passwort oder Biometrie). Die App speichert selbst keine PIN (E-17).
abstract class DeviceAuth {
  /// `false`, wenn die Plattform gar keine Geräteanmeldung für Apps bietet (Linux, Browser). Dann
  /// blendet die App den Schalter „App-Sperre“ aus, statt eine fehlende Bildschirmsperre zu melden (#67).
  bool get supported;

  /// Die Gerätesperre läuft über Windows Hello. `isAvailable() == false` heißt dann nur „gerade nicht verfügbar oder nicht
  /// eingerichtet“, nicht „keine Bildschirmsperre“ (#780).
  bool get usesWindowsHello;

  /// `true`, wenn das Gerät jetzt nach seiner Sperre fragen kann. `false` heißt auf Android, iOS und macOS: keine gesicherte
  /// Sperre eingerichtet oder Prüfung fehlgeschlagen; unter Windows auch belegt, abgeschaltet oder nicht vorhanden (#576).
  Future<bool> isAvailable();

  /// `true` nur, wenn die Plattform **sicher** meldet, dass keine gesicherte Gerätesperre eingerichtet ist (#549).
  /// Eine Ausnahme der Prüfung zählt nicht als abwesend, damit ein Plugin-Fehler die App-Sperre nicht aufhebt.
  /// Unter Windows zählt nur „für diesen Benutzer nicht eingerichtet“ (#576). Belegte, per Richtlinie abgeschaltete oder
  /// fehlende Geräte halten gesperrt. [reason] erscheint nur, falls Windows Hello zwischen Prüfung und Unterscheidung
  /// wieder verfügbar wird und deshalb ein Dialog erscheint.
  Future<bool> lockAbsent(String reason);

  /// Fragt die Geräteanmeldedaten ab. Liefert `false` bei Abbruch/Fehler.
  Future<bool> authenticate(String reason);
}

class LocalDeviceAuth implements DeviceAuth {
  LocalDeviceAuth({LocalAuthentication? auth, bool? windows})
      : _auth = auth ?? LocalAuthentication(),
        _windows = windows ?? PlatformInfo.isWindows;
  final LocalAuthentication _auth;
  final bool _windows;

  @override
  bool get supported => true;

  @override
  bool get usesWindowsHello => _windows;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      AppLog.e('lock', 'Geräteprüfung fehlgeschlagen', e);
      return false;
    }
  }

  @override
  Future<bool> lockAbsent(String reason) async {
    try {
      if (await _auth.isDeviceSupported()) return false;
    } catch (e) {
      AppLog.e('lock', 'Geräteprüfung fehlgeschlagen', e);
      return false;
    }
    // Android, iOS, macOS: `false` ohne Ausnahme ist die sichere Meldung (#549).
    if (!_windows) return true;
    // Windows meldet `false` auch für belegt, abgeschaltet oder nicht vorhanden. Den Grund nennt nur `authenticate`,
    // das ohne verfügbaren Verifier ohne Dialog abbricht. Die Zuordnung `NotConfiguredForUser` →
    // `noBiometricsEnrolled` stammt aus `local_auth_windows` 2.0.2.
    try {
      await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
      return false;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.noBiometricsEnrolled) return true;
      AppLog.w('lock', 'Gerätesperre nicht sicher abwesend (${e.code.name})');
      return false;
    } catch (e) {
      AppLog.e('lock', 'Geräteprüfung fehlgeschlagen', e);
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
    } on LocalAuthException catch (e) {
      AppLog.w('lock', 'Authentifizierung nicht erfolgreich (${e.code.name})');
      return false;
    } catch (e) {
      AppLog.e('lock', 'Authentifizierung fehlgeschlagen', e);
      return false;
    }
  }
}

/// Plattform ohne Geräteanmeldung für Apps (Linux, SA-6): Die App-Sperre lässt sich nicht einschalten.
class UnavailableDeviceAuth implements DeviceAuth {
  const UnavailableDeviceAuth();

  @override
  bool get supported => false;

  @override
  bool get usesWindowsHello => false;

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> lockAbsent(String reason) async => true;

  @override
  Future<bool> authenticate(String reason) async => false;
}

import 'package:family_nexus/data/platform/device_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

/// Attrappe für das Plugin: steuerbare Verfügbarkeit und Antwort der Abfrage.
class _FakeAuth implements LocalAuthentication {
  _FakeAuth({this.deviceSupported = false, this.checkThrows = false, this.code, this.thrown, this.result = false});

  final bool deviceSupported;
  final bool checkThrows;

  /// Fehlercode, mit dem die Abfrage abbricht; `null`: keine [LocalAuthException].
  final LocalAuthExceptionCode? code;
  final Object? thrown;
  final bool result;
  final List<String> prompts = <String>[];

  @override
  Future<bool> isDeviceSupported() async => checkThrows ? throw StateError('Plugin') : deviceSupported;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const <Object>[],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    prompts.add(localizedReason);
    final c = code;
    if (c != null) throw LocalAuthException(code: c);
    final t = thrown;
    if (t != null) throw t;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<bool> _absent(_FakeAuth fake, {bool windows = true}) => LocalDeviceAuth(auth: fake, windows: windows).lockAbsent('Grund');

void main() {
  test('usesWindowsHello folgt der Plattform (#780)', () {
    expect(LocalDeviceAuth(auth: _FakeAuth(), windows: true).usesWindowsHello, isTrue);
    expect(LocalDeviceAuth(auth: _FakeAuth(), windows: false).usesWindowsHello, isFalse);
    expect(const UnavailableDeviceAuth().usesWindowsHello, isFalse);
  });

  group('LocalDeviceAuth.lockAbsent unter Windows (#576)', () {
    for (final (state, code) in <(String, LocalAuthExceptionCode)>[
      ('DeviceBusy', LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable),
      ('DisabledByPolicy', LocalAuthExceptionCode.unknownError),
      ('DeviceNotPresent', LocalAuthExceptionCode.noBiometricHardware),
    ]) {
      test('$state: nicht sicher abwesend, die App bleibt gesperrt', () async {
        expect(await _absent(_FakeAuth(code: code)), isFalse);
      });
    }

    test('NotConfiguredForUser: keine Gerätesperre eingerichtet (#549)', () async {
      final fake = _FakeAuth(code: LocalAuthExceptionCode.noBiometricsEnrolled);
      expect(await _absent(fake), isTrue);
      expect(fake.prompts, <String>['Grund']);
    });

    test('jeder andere Fehlercode hält gesperrt', () async {
      for (final code in LocalAuthExceptionCode.values) {
        if (code == LocalAuthExceptionCode.noBiometricsEnrolled) continue;
        expect(await _absent(_FakeAuth(code: code)), isFalse, reason: code.name);
      }
    });

    test('andere Ausnahme der Abfrage hält gesperrt', () async {
      expect(await _absent(_FakeAuth(thrown: StateError('x'))), isFalse);
    });

    test('Abfrage ohne Ausnahme (Verifier inzwischen verfügbar): nicht abwesend', () async {
      expect(await _absent(_FakeAuth(result: true)), isFalse);
      expect(await _absent(_FakeAuth()), isFalse);
    });

    test('Sperre verfügbar: nicht abwesend, keine Abfrage', () async {
      final fake = _FakeAuth(deviceSupported: true);
      expect(await _absent(fake), isFalse);
      expect(fake.prompts, isEmpty);
    });

    test('Geräteprüfung wirft: nicht abwesend, keine Abfrage', () async {
      final fake = _FakeAuth(checkThrows: true);
      expect(await _absent(fake), isFalse);
      expect(fake.prompts, isEmpty);
    });
  });

  test('Ohne Windows bleibt die Meldung der Plattform maßgeblich, ohne Abfrage (#549)', () async {
    final fake = _FakeAuth();
    expect(await _absent(fake, windows: false), isTrue);
    expect(await _absent(_FakeAuth(deviceSupported: true), windows: false), isFalse);
    expect(await _absent(_FakeAuth(checkThrows: true), windows: false), isFalse);
    expect(fake.prompts, isEmpty);
  });
}

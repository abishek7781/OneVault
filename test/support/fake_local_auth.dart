import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';

/// Stand-in for the real biometric platform channel, which hangs under
/// `flutter test` rather than throwing. Reports biometrics as unsupported
/// unless [supported] is set, so tests don't depend on real hardware.
/// Install with: LocalAuthPlatform.instance = FakeLocalAuth();
class FakeLocalAuth extends LocalAuthPlatform {
  FakeLocalAuth({this.supported = false, this.authenticateResult = false});

  final bool supported;
  final bool authenticateResult;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async => authenticateResult;

  @override
  Future<bool> deviceSupportsBiometrics() async => supported;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async => const [];

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> stopAuthentication() async => true;
}

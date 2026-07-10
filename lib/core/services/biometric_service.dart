import 'package:local_auth/local_auth.dart';

class BiometricService {
  BiometricService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> get canUseBiometrics async {
    return await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
  }

  Future<bool> authenticate() async {
    if (!await canUseBiometrics) return false;
    return _auth.authenticate(
      localizedReason: 'Unlock Election Contributor',
      options: const AuthenticationOptions(biometricOnly: false),
    );
  }
}

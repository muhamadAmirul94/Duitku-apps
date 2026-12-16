import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

import '../../../core/security/away_guard.dart';

/// Fingerprint (or other strong biometric) unlock.
abstract class BiometricAuth {
  /// True when the phone has a biometric sensor with at least one enrolled
  /// fingerprint or face.
  Future<bool> isAvailable();

  /// Shows the system prompt. Returns false if the user cancels or fails.
  Future<bool> authenticate({required String reason, required String title, required String cancel});
}

final biometricAuthProvider = Provider<BiometricAuth>(
  (ref) => DeviceBiometricAuth(ref.read(awayGuardProvider)),
);

class DeviceBiometricAuth implements BiometricAuth {
  DeviceBiometricAuth(this._guard);

  final AwayGuard _guard;
  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.canCheckBiometrics && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason, required String title, required String cancel}) async {
    try {
      return await _guard.run(
        () => _auth.authenticate(
          localizedReason: reason,
          // The PIN is the fallback; the phone's own screen lock is not
          // accepted, so the MyBudgetly PIN cannot be bypassed with it.
          biometricOnly: true,
          authMessages: [AndroidAuthMessages(signInTitle: title, cancelButton: cancel)],
        ),
      );
    } catch (_) {
      // Locked out of biometrics, no sensor, cancelled by the system...
      return false;
    }
  }
}

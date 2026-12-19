import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// Wraps `local_auth` to protect sensitive actions such as the Organizer QR
/// door scanner with Fingerprint / Face ID.
class BiometricGuardService {
  BiometricGuardService([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  static bool get isPlatformSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<bool> isAvailable() async {
    if (!isPlatformSupported) return false;
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final canCheck = await _auth.canCheckBiometrics;
      return canCheck || supported;
    } on PlatformException {
      return false;
    }
  }

  /// Prompts Fingerprint / Face ID (or device credential fallback).
  /// Returns `true` automatically on Web or devices with no screen lock /
  /// biometric hardware configured so dev/test environments stay usable.
  Future<bool> authenticate({required String reason}) async {
    if (!isPlatformSupported) return true;

    try {
      final available = await isAvailable();
      if (!available) return true;

      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException catch (err) {
      // Allow fallback only when hardware/enrollment is completely absent.
      if (err.code == LocalAuthExceptionCode.noBiometricsEnrolled ||
          err.code == LocalAuthExceptionCode.noCredentialsSet ||
          err.code == LocalAuthExceptionCode.noBiometricHardware) {
        return true;
      }
      return false;
    } on PlatformException {
      return false;
    }
  }
}

final biometricGuardProvider = Provider<BiometricGuardService>((ref) {
  return BiometricGuardService();
});

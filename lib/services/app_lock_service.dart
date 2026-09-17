import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// PIN-based app lock, available on every target platform, with biometric
/// unlock offered as a shortcut where the device supports it. The PIN is
/// never stored in plaintext — only a salted SHA-256 hash.
class AppLockService {
  AppLockService._();
  static final AppLockService instance = AppLockService._();

  static const _pinStorageKey = 'veyra.pin_hash';
  static const _secureStorage = FlutterSecureStorage();
  static final _localAuth = LocalAuthentication();
  static final _hashAlgorithm = Sha256();

  Future<bool> hasPin() async {
    return await _secureStorage.read(key: _pinStorageKey) != null;
  }

  Future<void> setPin(String pin) async {
    final salt = _randomSalt();
    final hash = await _hash(pin, salt);
    await _secureStorage.write(key: _pinStorageKey, value: '$salt:$hash');
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _secureStorage.read(key: _pinStorageKey);
    if (stored == null) return false;
    final parts = stored.split(':');
    if (parts.length != 2) return false;
    final expectedHash = await _hash(pin, parts[0]);
    return expectedHash == parts[1];
  }

  Future<bool> canUseBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics &&
          await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock OneVault',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  String _randomSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  Future<String> _hash(String pin, String salt) async {
    final hash = await _hashAlgorithm.hash(utf8.encode('$salt:$pin'));
    return base64Encode(hash.bytes);
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../core/services/encryption_service.dart';

/// High-level authentication state for the app's PIN + biometric lock.
enum AuthStatus { unknown, needsSetup, locked, unlocked }

/// Manages PIN setup/verification, lockout after repeated failures, and
/// biometric authentication via `local_auth`.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    FlutterSecureStorage? storage,
    LocalAuthentication? localAuth,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication();

  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuth;

  static const _pinHashKey = 'pin_hash';
  static const _maxAttempts = 5;
  static const _lockoutSeconds = 30;

  AuthStatus _status = AuthStatus.unknown;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  bool _biometricEnabled = false;

  AuthStatus get status => _status;
  int get failedAttempts => _failedAttempts;
  bool get biometricEnabled => _biometricEnabled;

  /// Remaining lockout seconds, or 0 when not locked out.
  int get lockoutRemaining {
    if (_lockedUntil == null) return 0;
    final diff = _lockedUntil!.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  /// Whether the app is currently in a temporary lockout window.
  bool get isLockedOut => lockoutRemaining > 0;

  /// Determines whether a PIN has been set and sets the initial status.
  Future<void> bootstrap({bool biometricEnabled = false}) async {
    _biometricEnabled = biometricEnabled;
    final hash = await _storage.read(key: _pinHashKey);
    _status = hash == null ? AuthStatus.needsSetup : AuthStatus.locked;
    notifyListeners();
  }

  /// Stores a new 6-digit PIN as a SHA-256 hash and unlocks the app.
  Future<void> setupPin(String pin) async {
    await _storage.write(
        key: _pinHashKey, value: EncryptionService.sha256Hash(pin));
    _status = AuthStatus.unlocked;
    notifyListeners();
  }

  /// Verifies [pin]; on success unlocks, otherwise tracks failed attempts and
  /// triggers a 30-second lockout after [_maxAttempts] consecutive failures.
  Future<bool> verifyPin(String pin) async {
    if (isLockedOut) return false;
    final stored = await _storage.read(key: _pinHashKey);
    if (stored != null && stored == EncryptionService.sha256Hash(pin)) {
      _failedAttempts = 0;
      _lockedUntil = null;
      _status = AuthStatus.unlocked;
      notifyListeners();
      return true;
    }
    _failedAttempts++;
    if (_failedAttempts >= _maxAttempts) {
      _lockedUntil =
          DateTime.now().add(const Duration(seconds: _lockoutSeconds));
      _failedAttempts = 0;
    }
    notifyListeners();
    return false;
  }

  /// Changes the PIN after verifying the current one. Returns false if the
  /// current PIN is wrong.
  Future<bool> changePin(String currentPin, String newPin) async {
    final stored = await _storage.read(key: _pinHashKey);
    if (stored == null ||
        stored != EncryptionService.sha256Hash(currentPin)) {
      return false;
    }
    await _storage.write(
        key: _pinHashKey, value: EncryptionService.sha256Hash(newPin));
    return true;
  }

  /// Returns true when biometric hardware is available and enrolled.
  Future<bool> canUseBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  /// Prompts for biometric authentication. Returns true on success.
  Future<bool> authenticateBiometric() async {
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access your NFC Token App',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (ok) {
        _status = AuthStatus.unlocked;
        notifyListeners();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  /// Updates whether biometrics should be offered on app open.
  void setBiometricEnabled(bool enabled) {
    _biometricEnabled = enabled;
    notifyListeners();
  }

  /// Locks the app (e.g. on resume from background).
  void lock() {
    if (_status == AuthStatus.unlocked) {
      _status = AuthStatus.locked;
      notifyListeners();
    }
  }

  /// Clears the PIN — used by "Forgot PIN?" and "Reset App".
  Future<void> clearPin() async {
    await _storage.delete(key: _pinHashKey);
    _failedAttempts = 0;
    _lockedUntil = null;
    _status = AuthStatus.needsSetup;
    notifyListeners();
  }
}

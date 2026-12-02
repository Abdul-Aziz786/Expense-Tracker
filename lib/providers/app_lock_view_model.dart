import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';

/// App lock backed by the device's own screen lock, just like a payment app.
///
/// [LocalAuthentication.authenticate] with `biometricOnly: false` lets Android
/// BiometricPrompt accept an enrolled biometric *or* the device PIN, pattern or
/// password. No app-specific PIN is stored or compared.
class AppLockViewModel extends ChangeNotifier {
  AppLockViewModel(
    this.settings,
    this.localAuth, {
    this.authTimeout = _authTimeout,
  });

  final SettingsRepository settings;
  final LocalAuthentication localAuth;

  /// Injectable so widget tests can cover the timeout without waiting 30s.
  final Duration authTimeout;

  static const _unlockReason = 'Unlock Expense Manager';
  static const _enableReason = 'Confirm to turn on App Lock';
  static const _authTimeout = Duration(seconds: 30);
  static const _supportCheckTimeout = Duration(seconds: 2);

  bool unlocked = false;
  bool enabled = false;
  bool deviceAuthAvailable = false;
  String? error;

  Future<void> initialize() async {
    enabled = await settings.boolean(SettingsKeys.appLockEnabled);
    unlocked = !enabled;
    error = null;
    deviceAuthAvailable = false;

    // Avoid platform-channel calls on first launch when the lock is off; on
    // some devices those calls can stall long enough to trigger an ANR.
    if (enabled) {
      deviceAuthAvailable = await _checkDeviceSupport();
    }
    notifyListeners();
  }

  /// Returns false when the user cancels or device authentication fails, so
  /// callers must not enable the lock or unlock the app.
  Future<bool> setEnabled(bool value) async {
    if (value) {
      final confirmed = await verifyDeviceCredential(reason: _enableReason);
      if (!confirmed) return false;
    }

    enabled = value;
    // Stay usable after opting in; the lock re-engages on launch/resume.
    unlocked = true;
    error = null;
    await settings.setBool(SettingsKeys.appLockEnabled, value);
    if (value) {
      deviceAuthAvailable = await _checkDeviceSupport();
    }
    notifyListeners();
    return true;
  }

  /// Authenticates without changing the lock state (used to opt in).
  Future<bool> verifyDeviceCredential({String reason = _unlockReason}) =>
      _authenticate(reason, unlockOnSuccess: false);

  /// Authenticates and unlocks the app.
  Future<bool> unlockWithDeviceCredential() =>
      _authenticate(_unlockReason, unlockOnSuccess: true);

  Future<bool> _checkDeviceSupport() async {
    try {
      return await localAuth.isDeviceSupported().timeout(
        _supportCheckTimeout,
        onTimeout: () => false,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> _authenticate(
    String reason, {
    required bool unlockOnSuccess,
  }) async {
    error = null;
    try {
      final ok = await localAuth
          .authenticate(
            localizedReason: reason,
            // Critical: allow the device PIN/pattern/password as well as any
            // enrolled biometric. This is the GPay-style behaviour.
            biometricOnly: false,
            persistAcrossBackgrounding: true,
          )
          .timeout(
            authTimeout,
            onTimeout: () => throw TimeoutException(
              'Device authentication timed out. Try again.',
            ),
          );

      if (ok) {
        error = null;
        if (unlockOnSuccess) unlocked = true;
      } else {
        error = 'Device authentication was cancelled.';
      }
      notifyListeners();
      return ok;
    } on TimeoutException catch (e) {
      _fail(e.message ?? 'Device authentication timed out. Try again.');
      return false;
    } catch (e) {
      _fail(_friendlyError(e));
      return false;
    }
  }

  void _fail(String message) {
    error = message;
    notifyListeners();
  }

  String _friendlyError(Object exception) {
    final text = exception.toString().toLowerCase();
    if (text.contains('usercancel') || text.contains('systemcancel')) {
      return 'Device authentication was cancelled.';
    }
    if (text.contains('passcode') ||
        text.contains('nocredential') ||
        text.contains('notenrolled')) {
      return 'Set a device PIN, pattern, password or biometric in Android '
          'Settings first.';
    }
    if (text.contains('lockout') || text.contains('too_many')) {
      return 'Too many attempts. Try again later.';
    }
    if (text.contains('timeout')) {
      return 'Device authentication timed out. Try again.';
    }
    return 'Device authentication failed. Please try again.';
  }

  void lock() {
    if (!enabled) return;
    unlocked = false;
    error = null;
    notifyListeners();
  }
}

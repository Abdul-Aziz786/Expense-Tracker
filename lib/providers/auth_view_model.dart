import 'package:flutter/foundation.dart';

import 'package:expense_manager/core/config.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/models/guest_handoff.dart';

enum AuthState { guest, signedIn, unknown }

/// Supabase exception strings are noisy and often leave users stuck. Map the
/// common cases to something actionable while keeping the raw text as a
/// fallback so unexpected failures remain diagnosable.
String friendlyAuthError(Object error) {
  final message = error.toString().toLowerCase();
  if (message.contains('invalid login credentials') ||
      message.contains('invalid_credentials') ||
      message.contains('user not found')) {
    return 'Email or password is incorrect. Check both and try again.';
  }
  if (message.contains('email not confirmed') ||
      message.contains('email_not_confirmed')) {
    return 'Your email is not confirmed yet. Open the confirmation link '
        'sent to your inbox, then try again.';
  }
  if (message.contains('email_address_invalid') ||
      (message.contains('email address') && message.contains('invalid'))) {
    return 'That email address is not accepted. Try a different address.';
  }
  if (message.contains('user already registered') ||
      message.contains('already_registered')) {
    return 'An account with this email already exists. Try signing in instead.';
  }
  if (message.contains('signup') && message.contains('disabled')) {
    return 'New registrations are disabled for this project. '
        'Ask the app owner to enable email signups.';
  }
  if (message.contains('network') ||
      message.contains('socket') ||
      message.contains('timeout') ||
      message.contains('failed host lookup')) {
    return 'Could not reach the cloud. Check your internet connection and '
        'try again.';
  }
  return error.toString();
}

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this.remote, this.settings, this.onUserChanged);

  final SupabaseDataSource? remote;
  final SettingsRepository settings;
  final Future<void> Function(String? userId) onUserChanged;

  AuthState state = AuthState.unknown;
  String? email;
  String? error;
  bool busy = false;

  /// True only before the user has made an explicit first-run choice.
  bool needsAuthChoice = false;

  bool get cloudAvailable => AppConfig.cloudConfigured && remote != null;
  String get userIdLabel => state == AuthState.signedIn
      ? (email ?? 'Signed In')
      : 'Guest (Local Only)';

  /// Credential rules live here so the form only forwards field values and
  /// displays the returned message.
  String? validateEmail(String? value) {
    if (value == null || !value.contains('@')) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.length < 6) {
      return 'Use at least 6 characters';
    }
    return null;
  }

  Future<void> restore() async {
    final choiceMade = await settings.boolean(SettingsKeys.authChoiceMade);
    if (remote != null && remote!.currentUser != null) {
      final user = remote!.currentUser!;
      state = AuthState.signedIn;
      email = user.email;
      needsAuthChoice = false;
      await settings.setUserId(user.id);
      await settings.setAuthMode('email');
      // A live session is already an explicit cloud choice. Keep the flag set
      // so a later sign-out returns to the app, not to the first-run chooser.
      await settings.setBool(SettingsKeys.authChoiceMade, true);
      await onUserChanged(user.id);
    } else {
      state = AuthState.guest;
      needsAuthChoice = !choiceMade;
      await settings.setUserId(null);
      await settings.setAuthMode('guest');
      await onUserChanged(null);
    }
    notifyListeners();
  }

  /// Completes the first-run guest choice without touching cloud state.
  Future<void> chooseGuest() async {
    state = AuthState.guest;
    email = null;
    needsAuthChoice = false;
    await settings.setUserId(null);
    await settings.setAuthMode('guest');
    await settings.setBool(SettingsKeys.authChoiceMade, true);
    notifyListeners();
  }

  Future<bool> signIn(String loginEmail, String password) async {
    if (remote == null) {
      error = 'Cloud is not configured. Use guest mode.';
      notifyListeners();
      return false;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      final user = await remote!.signIn(loginEmail, password);
      if (user == null) throw StateError('Sign In Returned No User');
      state = AuthState.signedIn;
      email = user.email;
      needsAuthChoice = false;
      await settings.setUserId(user.id);
      await settings.setAuthMode('email');
      await settings.setBool(SettingsKeys.authChoiceMade, true);
      await onUserChanged(user.id);
      return true;
    } catch (e) {
      error = friendlyAuthError(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> signUp(String loginEmail, String password) async {
    if (remote == null) {
      error = 'Cloud is not configured. Use guest mode.';
      notifyListeners();
      return false;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      final user = await remote!.signUp(loginEmail, password);
      if (user == null) throw StateError('Sign Up Returned No User');
      state = AuthState.signedIn;
      email = user.email;
      needsAuthChoice = false;
      await settings.setUserId(user.id);
      await settings.setAuthMode('email');
      await settings.setBool(SettingsKeys.authChoiceMade, true);
      await onUserChanged(user.id);
      return true;
    } catch (e) {
      error = friendlyAuthError(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Single sign-in command. The credential call and the guest-data handoff
  /// ordering live here; the form only validates fields, supplies the dialog
  /// port and navigates on the returned outcome.
  Future<AuthHandoffOutcome> signInWithGuestHandoff({
    required bool isSignUp,
    required String loginEmail,
    required String password,
    required GuestHandoffPort port,
  }) async {
    final hasGuestData = await port.captureGuestData();
    final signedIn = isSignUp
        ? await signUp(loginEmail, password)
        : await signIn(loginEmail, password);
    if (!signedIn) {
      await port.discardCapturedGuestData();
      return const AuthHandoffOutcome(signedIn: false);
    }
    if (!hasGuestData) {
      return const AuthHandoffOutcome(signedIn: true);
    }
    final syncNow = await port.confirmSync();
    final completed = await port.completeHandoff(syncNow: syncNow ?? false);
    return AuthHandoffOutcome(
      signedIn: true,
      disposition: !completed || syncNow != true
          ? GuestHandoffDisposition.keptLocal
          : GuestHandoffDisposition.queuedForSync,
    );
  }

  Future<void> signOut() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      // GoTrue clears the local session before it tries to revoke it remotely.
      // A failed/offline revoke must not leave this app half-signed-in: the
      // local guest state still has to be committed and listeners notified.
      try {
        await remote?.signOut();
      } catch (_) {
        // Local sign-out is authoritative; the cached Supabase session was
        // already removed by the client before the network call.
      }
      state = AuthState.guest;
      email = null;
      needsAuthChoice = false;
      await settings.setUserId(null);
      await settings.setAuthMode('guest');
      await settings.setBool(SettingsKeys.authChoiceMade, true);
      await onUserChanged(null);
    } catch (e) {
      error = friendlyAuthError(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}

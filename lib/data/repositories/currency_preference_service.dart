import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';

/// Mirrors the Settings display currency to the signed-in cloud account.
///
/// Local storage is always authoritative for the current UI. Cloud failures
/// leave a locally chosen currency in place and queue it, with its owner id,
/// for the next successful sync.
class CurrencyPreferenceService {
  CurrencyPreferenceService(this.remote, this.settings);

  final CurrencyPreferenceRemote? remote;
  final SettingsRepository settings;

  /// Serializes mirror/pull calls so a stale write cannot overwrite a newer
  /// selection when connectivity changes mid-session.
  Future<void> _lastOperation = Future<void>.value();

  bool get canSync => remote != null && remote!.isSignedIn;

  /// Called after the local value has been saved. Guest choices stay local.
  Future<void> mirror(String code) {
    if (!supportedCurrencies.containsKey(code)) return Future<void>.value();
    final result = _lastOperation.then((_) => _mirror(code));
    _lastOperation = result.catchError((_) {});
    return result;
  }

  Future<void> _mirror(String code) async {
    if (!canSync) return;
    try {
      await remote!.upsertCurrencyPreference(code);
      await _clearPending();
    } catch (_) {
      await settings.set(SettingsKeys.pendingCurrencyCode, code);
      await settings.set(
        SettingsKeys.pendingCurrencyOwner,
        remote!.currentUserId ?? '',
      );
    }
  }

  /// Applies the account's cloud currency locally, returning it when changed.
  /// A queued offline choice is uploaded first so it is never silently lost.
  Future<String?> pull() {
    final result = _lastOperation.then<String?>((_) => _pull());
    _lastOperation = result.then((_) {}).catchError((_) {});
    return result;
  }

  Future<String?> _pull() async {
    if (!canSync) return null;

    final pending = await settings.raw(SettingsKeys.pendingCurrencyCode);
    if (pending != null) {
      final owner = await settings.raw(SettingsKeys.pendingCurrencyOwner);
      if (owner != remote!.currentUserId ||
          !supportedCurrencies.containsKey(pending)) {
        // Legacy or another account's queued choice must not be uploaded here.
        await _clearPending();
      } else {
        try {
          await remote!.upsertCurrencyPreference(pending);
          // An identity change may have reset the local value while the queued
          // choice waited for connectivity; restore it before clearing the
          // pending key.
          await settings.setCurrency(pending);
          await _clearPending();
          return pending;
        } catch (_) {
          return null;
        }
      }
    }

    try {
      final code = await remote!.fetchCurrencyPreference();
      if (code == null || !supportedCurrencies.containsKey(code)) return null;
      if (code == await settings.currency()) return null;
      await settings.setCurrency(code);
      return code;
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearPending() async {
    await settings.remove(SettingsKeys.pendingCurrencyCode);
    await settings.remove(SettingsKeys.pendingCurrencyOwner);
  }
}

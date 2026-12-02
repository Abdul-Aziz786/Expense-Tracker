import 'dart:async';

import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/theme.dart';

import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/currency_preference_service.dart';
import 'package:expense_manager/data/repositories/exchange_rate_service.dart';

/// State for display preferences and cached exchange rates.
class PreferencesViewModel extends ChangeNotifier {
  PreferencesViewModel(
    this._settings,
    this._rates, {
    CurrencyPreferenceService? currencyPreferences,
    this.onChanged,
  }) : _cloudCurrency = currencyPreferences;

  final SettingsRepository _settings;
  final ExchangeRateService _rates;

  /// Cloud mirror of the currency choice; null when cloud sync is off.
  final CurrencyPreferenceService? _cloudCurrency;
  Future<void> Function()? onChanged;

  ThemeModePreference _themeMode = ThemeModePreference.system;
  String _currencyCode = defaultCurrency;
  bool _notificationsEnabled = true;
  final Map<String, double> _exchangeRates = <String, double>{};

  ThemeModePreference get themeMode => _themeMode;
  String get currencyCode => _currencyCode;
  String get baseCurrency => _currencyCode;
  bool get notificationsEnabled => _notificationsEnabled;
  Map<String, double> get exchangeRates => _exchangeRates;

  List<String> get supportedCurrencyCodes => supportedCurrencies.keys.toList();

  /// Falls back to the default currency for codes the app cannot convert.
  String normalizeCurrencyCode(String? code) =>
      AppPolicies.normalizeCurrencyCode(code);

  set themeMode(ThemeModePreference value) {
    _themeMode = value;
    notifyListeners();
  }

  set currencyCode(String value) {
    _currencyCode = value;
    notifyListeners();
  }

  set notificationsEnabled(bool value) {
    _notificationsEnabled = value;
    notifyListeners();
  }

  Future<void> load() async {
    _themeMode = await _settings.themeMode();
    _currencyCode = await _settings.currency();
    _notificationsEnabled = await _settings.boolean(
      SettingsKeys.notificationsEnabled,
      true,
    );
    await loadCachedRates();
    notifyListeners();
  }

  Future<void> loadCachedRates() async {
    final rates = await _rates.cachedRates();
    _exchangeRates
      ..clear()
      ..addAll(rates);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeModePreference mode) async {
    _themeMode = mode;
    await _settings.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setCurrency(String code) async {
    if (!supportedCurrencies.containsKey(code)) return;
    await _settings.setCurrency(code);
    _currencyCode = code;
    await _changed();
    final mirror = _cloudCurrency?.mirror(code);
    if (mirror != null) unawaited(mirror);
  }

  Future<void> syncCurrencyPreference() async {
    final code = await _cloudCurrency?.pull();
    if (code == null || code == _currencyCode) return;
    _currencyCode = code;
    await _changed();
  }

  Future<void> setNotifications(bool enabled) async {
    _notificationsEnabled = enabled;
    await _settings.setBool(SettingsKeys.notificationsEnabled, enabled);
    notifyListeners();
  }

  Future<void> refreshExchangeRates() async {
    await _rates.refresh();
    await loadCachedRates();
    await onChanged?.call();
  }

  Future<void> _changed() async {
    notifyListeners();
    await onChanged?.call();
  }
}

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/data/local/app_database.dart';

/// Exchange rates are fetched when online and cached locally. Offline the
/// last-known rate is always used, so multi-currency accounts never block the UI.
///
/// Rates are quoted as "units of currency per 1 [rateBase]". The static map is
/// only a first-run fallback; once a cached row exists it wins, even when the
/// app is offline.
class ExchangeRateService {
  ExchangeRateService(this.db);

  final AppDatabase db;
  static const rateBase = 'USD';
  static const _endpoint = 'https://api.frankfurter.app/latest?from=$rateBase';

  /// Synchronous conversion from cached rates (or static fallbacks). Keeping
  /// this pure lets dashboards convert thousands of grouped rows without an
  /// await per row.
  static int convertWith(
    int cents,
    String from,
    String to,
    Map<String, double> rates,
  ) {
    if (cents == 0 || from == to) return cents;
    final fromRate = rates[from] ?? supportedCurrencies[from] ?? 1.0;
    final toRate = rates[to] ?? supportedCurrencies[to] ?? 1.0;
    if (fromRate <= 0 || toRate <= 0) return cents;
    return (cents / fromRate * toRate).round();
  }

  /// Snapshot of cached rates merged over the built-in fallbacks.
  Future<Map<String, double>> cachedRates() async {
    final rates = <String, double>{...supportedCurrencies};
    for (final row in await db.exchangeRatesDao.all()) {
      if (row.rateToBase > 0) rates[row.currencyCode] = row.rateToBase;
    }
    return rates;
  }

  Future<void> refresh() async {
    try {
      final response = await http
          .get(Uri.parse(_endpoint))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final rates = decoded['rates'] as Map<String, dynamic>? ?? {};
      await db.transaction(() async {
        for (final code in supportedCurrencies.keys) {
          final rate = code == rateBase ? 1.0 : rates[code]?.toDouble();
          if (rate == null || rate <= 0) continue;
          await db.exchangeRatesDao.upsert(
            ExchangeRatesCompanion(
              currencyCode: Value(code),
              rateToBase: Value(rate),
              fetchedAt: Value(DateTime.now()),
            ),
          );
        }
      });
    } catch (_) {
      // Keep the last cached rate: offline-first means a network failure is
      // never an error state for the user.
    }
  }

  /// Converts from `source` into [rateBase], in minor units.
  Future<int> toBase(int cents, String source) async =>
      convertWith(cents, source, rateBase, await cachedRates());

  Future<int> convert(int cents, String from, String to) async =>
      convertWith(cents, from, to, await cachedRates());
}

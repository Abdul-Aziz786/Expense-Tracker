import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/local/exchange_rates_table.dart';

part 'exchange_rates_dao.g.dart';

@DriftAccessor(tables: [ExchangeRates])
class ExchangeRatesDao extends DatabaseAccessor<AppDatabase>
    with _$ExchangeRatesDaoMixin {
  ExchangeRatesDao(super.db);

  Future<ExchangeRate?> rate(String code) => (select(
    exchangeRates,
  )..where((r) => r.currencyCode.equals(code))).getSingleOrNull();

  Future<List<ExchangeRate>> all() => select(exchangeRates).get();

  Future<void> upsert(ExchangeRatesCompanion value) =>
      into(exchangeRates).insert(value, mode: InsertMode.insertOrReplace);
}

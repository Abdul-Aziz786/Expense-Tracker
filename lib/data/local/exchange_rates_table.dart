import 'package:drift/drift.dart';

class ExchangeRates extends Table {
  TextColumn get currencyCode => text()();
  RealColumn get rateToBase => real()();
  DateTimeColumn get fetchedAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {currencyCode};
}

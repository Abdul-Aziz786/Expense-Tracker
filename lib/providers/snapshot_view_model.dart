import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/data/local/app_database.dart' show Category;
import 'package:expense_manager/data/models/transaction_query.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:expense_manager/core/services/insights_service.dart';

import 'package:expense_manager/data/repositories/snapshot_service.dart';

/// Dashboard totals and insights that combine several features.
class SnapshotViewModel extends ChangeNotifier {
  SnapshotViewModel(this._service);

  final AppSnapshotService _service;

  final DateTime _currentMonth = AppUtils.startOfMonth(DateTime.now());
  Map<TransactionType, int> _monthTotals = const {
    TransactionType.income: 0,
    TransactionType.expense: 0,
  };
  Map<TransactionType, int> _allTotals = const {
    TransactionType.income: 0,
    TransactionType.expense: 0,
  };
  List<Insight> _insights = const [];
  int _dataRevision = 0;

  DateTime get currentMonth => _currentMonth;
  Map<TransactionType, int> get monthTotals => _monthTotals;
  Map<TransactionType, int> get allTotals => _allTotals;
  List<Insight> get insights => _insights;
  int get dataRevision => _dataRevision;

  int get balanceCents => AnalyticsService.balance(_allTotals);
  int get monthIncome => _monthTotals[TransactionType.income] ?? 0;
  int get monthExpense => _monthTotals[TransactionType.expense] ?? 0;

  Future<AppSnapshotResult> build({
    required TransactionFilter filter,
    required List<Category> categories,
    required String currencyCode,
    required Map<String, double> exchangeRates,
    required Map<String, String> accountCurrencies,
  }) => _service.build(
    month: _currentMonth,
    filter: filter,
    categories: categories,
    currencyCode: currencyCode,
    exchangeRates: exchangeRates,
    accountCurrencies: accountCurrencies,
  );

  void apply(AppSnapshotResult result) {
    _allTotals = result.allTotals;
    _monthTotals = result.monthTotals;
    _insights = result.insights;
    _dataRevision++;
    notifyListeners();
  }
}

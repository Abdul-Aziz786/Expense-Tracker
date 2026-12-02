import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/core/money_input.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:expense_manager/data/models/analytics_snapshot.dart';
import 'package:expense_manager/data/models/budget_progress.dart';
import 'package:expense_manager/core/services/budget_service.dart';
import 'package:expense_manager/data/repositories/exchange_rate_service.dart';

/// Pure rules shared by providers and screens.
///
/// These functions never touch repositories, widgets or async work, so they can
/// be tested directly and reused without duplicating policy in a widget tree.
class AppPolicies {
  const AppPolicies._();

  static String normalizeCurrencyCode(String? code) =>
      supportedCurrencies.containsKey(code) ? code! : defaultCurrency;

  static DateTime defaultRecurringNextRunDate() =>
      AppUtils.addMonths(DateTime.now(), 1);

  static String? validateAmountText(String text) => MoneyInput.validate(text);

  static String optionalAmountText(int? cents) =>
      cents == null ? '' : MoneyInput.displayText(cents);

  static TransactionFilter filterFromInputs({
    TransactionType? type,
    String? categoryId,
    String? accountId,
    DateTime? from,
    DateTime? to,
    required String minText,
    required String maxText,
    TransactionSort sort = TransactionSort.newestFirst,
  }) => TransactionFilter(
    type: type,
    categoryId: categoryId,
    accountId: accountId,
    from: from,
    to: to,
    minAmountCents: MoneyInput.optionalCents(minText),
    maxAmountCents: MoneyInput.optionalCents(maxText),
    sort: sort,
  );

  static bool isRecurringInputValid({
    required String name,
    required String amountText,
    required String? categoryId,
    required String? accountId,
  }) =>
      name.trim().isNotEmpty &&
      (MoneyInput.tryParseCents(amountText) ?? 0) > 0 &&
      categoryId != null &&
      accountId != null;

  static String budgetAmountText(int cents) =>
      cents > 0 ? MoneyInput.displayText(cents) : '';

  static String? budgetWarning(
    int budgetCents,
    int monthExpense,
    String currencyCode,
  ) =>
      BudgetService.snapshot(
        budgetCents: budgetCents,
        spentCents: monthExpense,
      ).warningMessage(
        AppFormatters.month(DateTime.now()),
        currencyCode: currencyCode,
      );

  static String categoryBudgetAmountText(
    Map<String, int> limits,
    String categoryId,
  ) {
    final cents = limits[categoryId];
    return cents == null || cents <= 0 ? '' : MoneyInput.displayText(cents);
  }

  static List<CategoryBudgetProgress> categoryBudgetProgress({
    required List<Category> categories,
    required Map<String, int> spend,
    required Map<String, int> limits,
  }) => [
    for (final category in categories)
      CategoryBudgetProgress(
        category: category,
        spentCents: spend[category.id] ?? 0,
        limitCents: limits[category.id],
      ),
  ];

  static List<Category> categoriesOfType(
    List<Category> categories,
    TransactionType type,
  ) => categories
      .where((c) => c.type == type.name && !c.archived)
      .toList(growable: false);

  static String categoryName(List<Category> categories, String id) => categories
      .where((c) => c.id == id)
      .map((c) => c.name)
      .firstWhere((_) => true, orElse: () => 'Other');

  static String accountName(List<Account> accounts, String id) => accounts
      .where((a) => a.id == id)
      .map((a) => a.name)
      .firstWhere((_) => true, orElse: () => 'Unknown account');

  static int inBase(
    int cents,
    String source,
    String base,
    Map<String, double> rates,
  ) {
    // A missing account id means synthetic rows or a gifting transfer; treat
    // the amount as already expressed in the reporting currency.
    if (source.isEmpty) return cents;
    return ExchangeRateService.convertWith(cents, source, base, rates);
  }

  /// Copy rows with amounts expressed in [baseCurrency]. Falls back to the
  /// display currency when an account id is absent (e.g. synthetic demo rows).
  static List<Transaction> inBaseTransactions(
    Iterable<Transaction> rows, {
    required String baseCurrency,
    required Map<String, String> accountCurrencies,
    required Map<String, double> rates,
  }) => rows
      .map(
        (tx) => tx.copyWith(
          amountCents: inBase(
            tx.amountCents,
            accountCurrencies[tx.accountId] ?? baseCurrency,
            baseCurrency,
            rates,
          ),
        ),
      )
      .toList(growable: false);

  static AnalyticsSnapshot analytics({
    required List<Transaction> rows,
    required AnalyticsRange range,
    required DateTime now,
    required String baseCurrency,
    required Map<String, String> accountCurrencies,
    required Map<String, double> rates,
  }) => AnalyticsSnapshot.fromTransactions(
    transactions: inBaseTransactions(
      rows,
      baseCurrency: baseCurrency,
      accountCurrencies: accountCurrencies,
      rates: rates,
    ),
    range: range,
    now: now,
  );
}

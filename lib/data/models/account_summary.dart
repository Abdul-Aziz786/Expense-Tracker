import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/services/analytics_service.dart';

/// Read model for one account tile. The provider computes balances from the
/// repository totals; the view only formats and renders them.
class AccountSummary {
  const AccountSummary({required this.account, required this.balanceCents});

  factory AccountSummary.fromTotals(
    Account account,
    Map<TransactionType, int> totals,
  ) => AccountSummary(
    account: account,
    balanceCents: AnalyticsService.balance(totals),
  );

  final Account account;
  final int balanceCents;
}

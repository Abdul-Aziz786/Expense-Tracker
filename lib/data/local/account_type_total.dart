/// SQL-grouped rows. Grouping by account/currency in SQL and converting only
/// the small result set in Dart keeps mixed-currency dashboards fast.
class AccountTypeTotal {
  const AccountTypeTotal(this.accountId, this.type, this.amountCents);

  final String accountId;
  final String type;
  final int amountCents;
}

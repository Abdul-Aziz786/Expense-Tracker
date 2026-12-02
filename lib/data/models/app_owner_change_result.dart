import 'package:expense_manager/data/local/app_database.dart';

/// Result of applying an account-owner change to the local database.
class OwnerChangeResult {
  const OwnerChangeResult({
    required this.accounts,
    required this.categories,
    required this.resetCurrencyCode,
    required this.pendingGuestBackup,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final String? resetCurrencyCode;
  final String? pendingGuestBackup;
}

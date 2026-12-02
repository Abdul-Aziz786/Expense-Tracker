import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/enums.dart';

/// Validates an imported backup completely before any local DB mutation.
class BackupValidator {
  const BackupValidator();

  List<String> validate(Map<String, dynamic> backup) {
    final errors = <String>[];
    final version = backup['version'];
    if (version != backupVersion) {
      errors.add('Unsupported backup version: $version');
    }
    for (final key in const [
      'transactions',
      'categories',
      'accounts',
      'budgets',
      'goals',
      'settings',
    ]) {
      if (backup[key] is! List && key != 'settings') {
        errors.add('Missing or invalid "$key" list');
      }
    }
    if (backup['settings'] is! Map) {
      errors.add('Missing or invalid "settings" map');
    }
    final transactions = backup['transactions'];
    if (transactions is List) {
      for (var i = 0; i < transactions.length; i++) {
        final row = transactions[i];
        if (row is! Map) {
          errors.add('Transaction $i is not an object');
          continue;
        }
        if ((row['id'] as String?)?.isEmpty ?? true) {
          errors.add('Transaction $i has no id');
        }
        final amount = row['amountCents'];
        if (amount is! num || amount <= 0) {
          errors.add('Transaction $i has an invalid amount');
        }
        final type = row['type']?.toString();
        if (type != TransactionType.income.name &&
            type != TransactionType.expense.name) {
          errors.add('Transaction $i has an invalid type');
        }
        if ((row['accountId'] as String?)?.isEmpty ?? true) {
          errors.add('Transaction $i has no account');
        }
        if ((row['occurredAt'] as String?)?.isEmpty ?? true) {
          errors.add('Transaction $i has no date');
        } else if (DateTime.tryParse(row['occurredAt'] as String) == null) {
          errors.add('Transaction $i has an invalid date');
        }
      }
    }
    return errors;
  }
}

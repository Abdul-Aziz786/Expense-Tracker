import 'dart:convert';

import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/data/repositories/backup_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validator = BackupValidator();

  Map<String, dynamic> validBackup() => {
    'version': backupVersion,
    'transactions': [
      {
        'id': 'tx-1',
        'amountCents': 1250,
        'type': 'expense',
        'accountId': 'account-1',
        'occurredAt': '2026-01-15T10:00:00.000Z',
      },
    ],
    'categories': [],
    'accounts': [],
    'budgets': [],
    'goals': [],
    'settings': {'currency': 'USD'},
  };

  test('accepts a valid backup', () {
    expect(validator.validate(validBackup()), isEmpty);
  });

  test('rejects an unsupported version', () {
    final backup = validBackup()..['version'] = 99;
    expect(
      validator.validate(backup).first,
      contains('Unsupported backup version'),
    );
  });

  test('rejects invalid transaction amounts and types', () {
    final backup = validBackup();
    final tx = Map<String, dynamic>.from(backup['transactions'][0] as Map);
    tx['amountCents'] = -1;
    tx['type'] = 'bogus';
    backup['transactions'] = [tx];

    final errors = validator.validate(backup);
    expect(errors.any((e) => e.contains('invalid amount')), isTrue);
    expect(errors.any((e) => e.contains('invalid type')), isTrue);
  });

  test('rejects missing required collections', () {
    final backup = validBackup();
    backup.remove('goals');
    expect(validator.validate(backup).any((e) => e.contains('goals')), isTrue);
  });

  test('a JSON round-trip is a valid backup envelope', () {
    final decoded =
        jsonDecode(jsonEncode(validBackup())) as Map<String, dynamic>;
    expect(validator.validate(decoded), isEmpty);
  });
}

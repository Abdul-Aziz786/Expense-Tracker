import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/theme.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/budget_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/data/repositories/recurring_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/repositories/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Spec §13: a backup must contain the complete application data, must be
/// validated before anything local is changed, and restore must leave the
/// restored rows ready for cloud sync (§16).
void main() {
  // These tests intentionally open two independent in-memory databases at
  // once: the source and the restored target.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late AccountRepository accounts;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late BudgetRepository budgets;
  late GoalRepository goals;
  late RecurringRepository recurring;
  late SettingsRepository settings;
  late BackupService backup;
  late String accountId;
  late String categoryId;
  late String monthKey;

  setUp(() async {
    db = AppDatabase.memory();
    accounts = AccountRepository(db, 'device-A');
    categories = CategoryRepository(db, 'device-A');
    transactions = TransactionRepository(db, 'device-A');
    budgets = BudgetRepository(db, 'device-A');
    goals = GoalRepository(db, 'device-A');
    recurring = RecurringRepository(db, 'device-A');
    settings = SettingsRepository(db);
    backup = BackupService(db, 'device-A');

    accountId = await accounts.add(
      name: 'Cash',
      type: AccountType.cash,
      isDefault: true,
    );
    categoryId = await categories.add(
      name: 'Food',
      type: TransactionType.expense,
    );
    monthKey = AppUtils.monthKey(DateTime.now());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedEverything() async {
    await settings.setCurrency('EUR');
    await settings.setThemeMode(ThemeModePreference.dark);
    await transactions.add(
      TransactionInput(
        amountCents: 2500,
        type: TransactionType.expense,
        accountId: accountId,
        categoryId: categoryId,
        note: 'Lunch',
        occurredAt: DateTime.utc(2026, 7, 1, 10, 30),
      ),
    );
    await transactions.add(
      TransactionInput(
        amountCents: 250000,
        type: TransactionType.income,
        accountId: accountId,
        categoryId: categoryId,
        note: 'Salary',
        occurredAt: DateTime.utc(2026, 7, 2, 9),
      ),
    );
    await budgets.setMonth(monthKey, 150000);
    await budgets.setCategoryBudget(monthKey, categoryId, 40000);
    await goals.add(
      name: 'Laptop',
      targetCents: 150000,
      savedCents: 85000,
      targetDate: DateTime.utc(2027, 1, 1),
      iconName: 'savings',
    );
    await recurring.add(
      RecurringInput(
        name: 'Netflix',
        amountCents: 1500,
        type: TransactionType.expense,
        categoryId: categoryId,
        accountId: accountId,
        frequency: Recurrence.monthly,
        nextRunDate: DateTime.now().toUtc().add(const Duration(days: 10)),
        note: 'Streaming',
      ),
    );
  }

  /// A complete picture of local state, used to prove an invalid import is a
  /// no-op. Includes settings and the outbox, not just business tables.
  Future<Map<String, Object?>> snapshot(AppDatabase database) async => {
    'transactions': (await database.transactionsDao.allActive())
        .map(
          (t) => {
            'id': t.id,
            'amountCents': t.amountCents,
            'type': t.type,
            'note': t.note,
            'occurredAt': t.occurredAt.toUtc().toIso8601String(),
            'syncStatus': t.syncStatus,
          },
        )
        .toList(),
    'accounts': (await database.accountsDao.all())
        .map(
          (a) => {
            'id': a.id,
            'name': a.name,
            'type': a.type,
            'currencyCode': a.currencyCode,
            'isDefault': a.isDefault,
          },
        )
        .toList(),
    'categories': (await database.categoriesDao.all())
        .map(
          (c) => {
            'id': c.id,
            'name': c.name,
            'type': c.type,
            'sortOrder': c.sortOrder,
          },
        )
        .toList(),
    'budgets': (await database.budgetsDao.month(monthKey))?.amountCents,
    'categoryBudgets': (await database.budgetsDao.allCategoryBudgetRows())
        .map((b) => {'monthKey': b.monthKey, 'amountCents': b.amountCents})
        .toList(),
    'goals': (await database.goalsDao.all())
        .map(
          (g) => {
            'id': g.id,
            'name': g.name,
            'targetCents': g.targetCents,
            'savedCents': g.savedCents,
          },
        )
        .toList(),
    'recurringRules': (await database.recurringDao.all())
        .map((r) => {'id': r.id, 'name': r.name, 'amountCents': r.amountCents})
        .toList(),
    'settings': await database.settingsDao.allValues(),
    'outbox': (await database.syncQueueDao.all())
        .map(
          (q) => {
            'entity': q.entity,
            'entityId': q.entityId,
            'operation': q.operation,
          },
        )
        .toList(),
  };

  Future<AppDatabase> restoredDatabase(String raw) async {
    final fresh = AppDatabase.memory();
    await BackupService(fresh, 'device-B').importJson(raw);
    return fresh;
  }

  test('export -> import preserves transactions, categories, accounts, '
      'budgets, goals and settings', () async {
    await seedEverything();
    final raw = await backup.exportJsonString();

    final fresh = await restoredDatabase(raw);
    addTearDown(() async => fresh.close());

    final restoredTransactions = await fresh.transactionsDao.allActive();
    expect(restoredTransactions, hasLength(2));
    final lunch = restoredTransactions.firstWhere((t) => t.note == 'Lunch');
    expect(lunch.amountCents, 2500);
    expect(lunch.type, TransactionType.expense.name);
    expect(
      lunch.occurredAt.toUtc().toIso8601String(),
      '2026-07-01T10:30:00.000Z',
    );
    final salary = restoredTransactions.firstWhere((t) => t.note == 'Salary');
    expect(salary.amountCents, 250000);
    expect(salary.type, TransactionType.income.name);

    final restoredAccounts = await fresh.accountsDao.all();
    expect(restoredAccounts, hasLength(1));
    expect(restoredAccounts.single.name, 'Cash');
    expect(restoredAccounts.single.isDefault, isTrue);

    final restoredCategories = await fresh.categoriesDao.all();
    expect(restoredCategories, hasLength(1));
    expect(restoredCategories.single.name, 'Food');
    expect(restoredCategories.single.type, TransactionType.expense.name);

    final restoredBudget = await fresh.budgetsDao.month(monthKey);
    expect(restoredBudget, isNotNull);
    expect(restoredBudget!.amountCents, 150000);

    final restoredGoals = await fresh.goalsDao.all();
    expect(restoredGoals, hasLength(1));
    expect(restoredGoals.single.name, 'Laptop');
    expect(restoredGoals.single.targetCents, 150000);
    expect(restoredGoals.single.savedCents, 85000);

    expect(await SettingsRepository(fresh).currency(), 'EUR');
  });

  test('exported JSON includes category budgets and recurring rules (§13 '
      'complete application data)', () async {
    await seedEverything();
    final data =
        jsonDecode(await backup.exportJsonString()) as Map<String, dynamic>;

    expect(data['categoryBudgets'], isA<List>());
    expect(
      (data['categoryBudgets'] as List).first['amountCents'],
      40000,
      reason: 'per-category budgets are part of the application data',
    );
    expect(data['recurringRules'], isA<List>());
    expect(
      (data['recurringRules'] as List).first['name'],
      'Netflix',
      reason: 'recurring rules are part of the application data',
    );
  });

  test(
    'restoring a backup preserves category budgets and recurring rules',
    () async {
      await seedEverything();
      final raw = await backup.exportJsonString();

      final fresh = await restoredDatabase(raw);
      addTearDown(() async => fresh.close());

      final categoryBudgets = await fresh.budgetsDao.allCategoryBudgetRows();
      expect(categoryBudgets, hasLength(1));
      expect(categoryBudgets.single.monthKey, monthKey);
      expect(categoryBudgets.single.categoryId, categoryId);
      expect(categoryBudgets.single.amountCents, 40000);

      final rules = await fresh.recurringDao.all();
      expect(rules, hasLength(1));
      expect(rules.single.name, 'Netflix');
      expect(rules.single.amountCents, 1500);
      expect(rules.single.frequency, Recurrence.monthly.name);
      expect(rules.single.isActive, isTrue);
    },
  );

  test('exported themeMode is restored', () async {
    await seedEverything();
    final data =
        jsonDecode(await backup.exportJsonString()) as Map<String, dynamic>;
    expect(
      (data['settings'] as Map)['themeMode'],
      ThemeModePreference.dark.wireValue,
    );

    final fresh = await restoredDatabase(await backup.exportJsonString());
    addTearDown(() async => fresh.close());
    expect(
      await SettingsRepository(fresh).themeMode(),
      ThemeModePreference.dark,
    );
  });

  test('an invalid backup leaves local data completely unchanged', () async {
    await seedEverything();
    final before = await snapshot(db);

    final invalid =
        jsonDecode(await backup.exportJsonString()) as Map<String, dynamic>;
    final brokenTx = Map<String, dynamic>.from(
      (invalid['transactions'] as List).first as Map,
    );
    brokenTx['amountCents'] = -5;
    invalid['transactions'] = [brokenTx];

    await expectLater(
      backup.importJson(jsonEncode(invalid)),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('invalid amount'),
        ),
      ),
    );

    expect(await snapshot(db), before);
  });

  test(
    'restored rows are queued in the outbox so they sync to cloud',
    () async {
      await seedEverything();
      final raw = await backup.exportJsonString();

      final fresh = await restoredDatabase(raw);
      addTearDown(() async => fresh.close());

      final queue = await fresh.syncQueueDao.all();
      expect(
        queue.map((q) => q.entity).toSet(),
        containsAll(<String>[
          'accounts',
          'categories',
          'transactions',
          'budgets',
          'categoryBudgets',
          'goals',
          'recurringRules',
        ]),
      );
      final restoredTx = (await fresh.transactionsDao.allActive()).firstWhere(
        (t) => t.note == 'Lunch',
      );
      expect(restoredTx.syncStatus, SyncStatus.pendingCreate.name);
      expect(
        queue.any(
          (q) => q.entity == 'transactions' && q.entityId == restoredTx.id,
        ),
        isTrue,
        reason: 'every restored record must be uploaded on the next sync',
      );
    },
  );

  test(
    'a backup that violates the validator is rejected with useful errors',
    () async {
      final invalid = <String, dynamic>{
        'version': 99,
        'transactions': [
          {
            'id': '',
            'amountCents': 0,
            'type': 'bogus',
            'accountId': '',
            'occurredAt': 'not-a-date',
          },
        ],
        'categories': [],
        'accounts': [],
        'budgets': [],
        'goals': [],
        'settings': {},
      };

      var message = '';
      try {
        await backup.importJson(jsonEncode(invalid));
        fail('an invalid backup must be rejected');
      } on FormatException catch (e) {
        message = e.message;
      }

      expect(message, contains('Unsupported backup version'));
      expect(message, contains('no id'));
      expect(message, contains('invalid amount'));
      expect(message, contains('invalid type'));
      expect(message, contains('no account'));
      expect(message, contains('invalid date'));
    },
  );
}

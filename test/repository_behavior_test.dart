import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:expense_manager/core/constants/accounts.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/data/repositories/recurring_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/repositories/backup_service.dart';
import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late AccountRepository accounts;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late GoalRepository goals;
  late RecurringRepository recurring;

  setUp(() async {
    db = AppDatabase.memory();
    accounts = AccountRepository(db, 'test-device');
    categories = CategoryRepository(db, 'test-device');
    transactions = TransactionRepository(db, 'test-device');
    goals = GoalRepository(db, 'test-device');
    recurring = RecurringRepository(db, 'test-device');
    await accounts.seedDefaults();
    await categories.seedDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  Future<Account> account(String name) async =>
      (await accounts.all()).firstWhere((account) => account.name == name);

  Future<Category> category(
    String name, {
    TransactionType type = TransactionType.expense,
  }) async => (await categories.all()).firstWhere(
    (category) => category.name == name && category.type == type.name,
  );

  Future<String> addTransaction({
    required Account account,
    required Category category,
    required TransactionType type,
    required int amountCents,
    required DateTime occurredAt,
    required String note,
  }) => transactions.add(
    TransactionInput(
      amountCents: amountCents,
      type: type,
      categoryId: category.id,
      accountId: account.id,
      note: note,
      occurredAt: occurredAt,
    ),
  );

  Future<List<SyncQueueData>> outboxFor(String entityId) async =>
      (await db.syncQueueDao.all())
          .where((row) => row.entityId == entityId)
          .toList();

  Future<void> waitFor<T extends ChangeNotifier>(
    T notifier,
    bool Function(T) ready,
  ) async {
    if (ready(notifier)) return;
    final completer = Completer<void>();
    void listener() {
      if (!completer.isCompleted && ready(notifier)) completer.complete();
    }

    notifier.addListener(listener);
    try {
      await completer.future.timeout(const Duration(seconds: 2));
    } finally {
      notifier.removeListener(listener);
    }
  }

  group('update() sync metadata (sections 16, 18)', () {
    test(
      'updating a synced row marks it pendingUpdate with an update op',
      () async {
        final cash = await account('Cash');
        final food = await category('Food');
        final original = TransactionInput(
          amountCents: 2500,
          type: TransactionType.expense,
          categoryId: food.id,
          accountId: cash.id,
          note: 'Lunch',
          occurredAt: DateTime(2026, 7, 10, 12),
        );
        final id = await transactions.add(original);

        // Simulate a completed upload by giving the row a real base snapshot.
        await db.transactionsDao.updateRow(
          id,
          TransactionsCompanion(
            syncStatus: Value(SyncStatus.synced.name),
            baseSnapshot: Value(jsonEncode(original.toMap())),
            fieldRevisions: Value(
              ConflictResolver.encodeRevisions({
                for (final field in ['note', 'amountCents', 'categoryId'])
                  field: FieldRevision(DateTime(2020), 'old-device'),
              }),
            ),
          ),
        );
        final syncedRow = (await transactions.find(id))!;
        expect(syncedRow.syncStatus, SyncStatus.synced.name);

        await transactions.update(
          syncedRow,
          TransactionInput(
            amountCents: 2500,
            type: TransactionType.expense,
            categoryId: food.id,
            accountId: cash.id,
            note: 'Dinner',
            occurredAt: DateTime(2026, 7, 10, 12),
          ),
        );

        final updated = (await transactions.find(id))!;
        expect(updated.note, 'Dinner');
        expect(updated.syncStatus, SyncStatus.pendingUpdate.name);

        final revisions = ConflictResolver.parseRevisions(
          updated.fieldRevisions,
        );
        expect(revisions['note']!.changedAt.isAfter(DateTime(2020)), isTrue);
        expect(revisions['note']!.deviceId, 'test-device');
        expect(revisions['amountCents']!.changedAt, DateTime(2020).toUtc());
        expect(revisions['categoryId']!.changedAt, DateTime(2020).toUtc());

        final queued = await outboxFor(id);
        expect(queued, hasLength(1));
        expect(queued.single.entity, 'transactions');
        expect(queued.single.operation, 'update');
      },
    );

    test(
      'updating a pendingCreate row stays pendingCreate with a create op',
      () async {
        final cash = await account('Cash');
        final food = await category('Food');
        final id = await transactions.add(
          TransactionInput(
            amountCents: 2500,
            type: TransactionType.expense,
            categoryId: food.id,
            accountId: cash.id,
            note: 'Lunch',
            occurredAt: DateTime(2026, 7, 10, 12),
          ),
        );
        final pending = (await transactions.find(id))!;
        expect(pending.syncStatus, SyncStatus.pendingCreate.name);

        await transactions.update(
          pending,
          TransactionInput(
            amountCents: 3000,
            type: TransactionType.expense,
            categoryId: food.id,
            accountId: cash.id,
            note: 'Lunch and coffee',
            occurredAt: DateTime(2026, 7, 10, 12),
          ),
        );

        final updated = (await transactions.find(id))!;
        expect(updated.amountCents, 3000);
        expect(updated.syncStatus, SyncStatus.pendingCreate.name);
        final queued = await outboxFor(id);
        expect(queued, hasLength(1));
        expect(queued.single.operation, 'create');
      },
    );
  });

  group('restore() (sections 4, 19)', () {
    test(
      'restores a tombstone with pendingUpdate status and update outbox op',
      () async {
        final cash = await account('Cash');
        final food = await category('Food');
        final id = await transactions.add(
          TransactionInput(
            amountCents: 1800,
            type: TransactionType.expense,
            categoryId: food.id,
            accountId: cash.id,
            note: 'Coffee',
            occurredAt: DateTime(2026, 7, 10, 9),
          ),
        );
        await db.transactionsDao.markSynced(id);

        await transactions.softDelete(id);
        final tombstone = (await transactions.find(id))!;
        expect(tombstone.deletedAt, isNotNull);
        expect(tombstone.syncStatus, SyncStatus.pendingDelete.name);
        expect((await outboxFor(id)).single.operation, 'delete');

        await transactions.restore(id);
        final restored = (await transactions.find(id))!;
        expect(restored.deletedAt, isNull);
        expect(restored.syncStatus, SyncStatus.pendingUpdate.name);
        expect(
          (await transactions.allActive()).map((row) => row.id),
          contains(id),
        );
        expect((await outboxFor(id)), hasLength(1));
        expect((await outboxFor(id)).single.operation, 'update');
      },
    );
  });

  group('combined transaction filters (section 3)', () {
    Future<void> seedFilterRows() async {
      final cash = await account('Cash');
      final bank = await account('Bank Account');
      final food = await category('Food');
      final travel = await category('Travel');

      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: DateTime(2026, 7, 10, 10),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 3000,
        occurredAt: DateTime(2026, 7, 11, 10),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 2000,
        occurredAt: DateTime(2026, 7, 10, 11),
        note: 'Quiet dinner',
      );
      // Near misses: type, category, account, date, and amount respectively.
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.income,
        amountCents: 2500,
        occurredAt: DateTime(2026, 7, 10, 12),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: cash,
        category: travel,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: DateTime(2026, 7, 10, 13),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: bank,
        category: food,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: DateTime(2026, 7, 10, 14),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: DateTime(2026, 7, 1),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: DateTime(2026, 7, 20),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 1000,
        occurredAt: DateTime(2026, 7, 10, 15),
        note: 'Lunch with Sam',
      );
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 9000,
        occurredAt: DateTime(2026, 7, 10, 16),
        note: 'Lunch with Sam',
      );
    }

    test(
      'type, category, account, range, amounts, search and limit combine',
      () async {
        await seedFilterRows();
        final cash = await account('Cash');
        final food = await category('Food');
        final filter = TransactionFilter(
          type: TransactionType.expense,
          categoryId: food.id,
          accountId: cash.id,
          from: DateTime(2026, 7, 2),
          to: DateTime(2026, 7, 15, 23, 59, 59, 999),
          minAmountCents: 2000,
          maxAmountCents: 5000,
          search: 'Food',
          limit: 10,
        );

        final rows = await transactions.watch(filter).first;
        expect(
          rows.map((row) => row.note),
          unorderedEquals(['Lunch with Sam', 'Lunch with Sam', 'Quiet dinner']),
        );
        expect(
          rows.every((row) => row.type == TransactionType.expense.name),
          isTrue,
        );
        expect(rows.every((row) => row.categoryId == food.id), isTrue);
        expect(rows.every((row) => row.accountId == cash.id), isTrue);
        expect(
          rows.every(
            (row) => row.amountCents >= 2000 && row.amountCents <= 5000,
          ),
          isTrue,
        );

        final limited = await transactions
            .watch(filter.copyWith(limit: 1))
            .first;
        expect(limited, hasLength(1));
        expect(limited.single.note, 'Lunch with Sam');
        expect(limited.single.occurredAt, DateTime(2026, 7, 11, 10));
      },
    );

    test('search matches transaction notes', () async {
      await seedFilterRows();
      final cash = await account('Cash');
      final food = await category('Food');

      final rows = await transactions
          .watch(
            TransactionFilter(
              type: TransactionType.expense,
              categoryId: food.id,
              accountId: cash.id,
              from: DateTime(2026, 7, 2),
              to: DateTime(2026, 7, 15, 23, 59, 59, 999),
              minAmountCents: 2000,
              maxAmountCents: 5000,
              search: 'Lunch with Sam',
              limit: 10,
            ),
          )
          .first;

      expect(rows, hasLength(2));
      expect(rows.every((row) => row.note.contains('Lunch with Sam')), isTrue);
    });
  });

  group('accounts and balances (sections 1, 9)', () {
    test(
      'every transaction has an account; balances are per-account and combined',
      () async {
        final cash = await account('Cash');
        final bank = await account('Bank Account');
        final card = await account('Credit Card');
        final salary = await category('Salary', type: TransactionType.income);
        final food = await category('Food');
        final travel = await category('Travel');

        await addTransaction(
          account: cash,
          category: salary,
          type: TransactionType.income,
          amountCents: 100000,
          occurredAt: DateTime(2026, 7, 1),
          note: 'Salary',
        );
        await addTransaction(
          account: cash,
          category: food,
          type: TransactionType.expense,
          amountCents: 30000,
          occurredAt: DateTime(2026, 7, 2),
          note: 'Groceries',
        );
        await addTransaction(
          account: bank,
          category: salary,
          type: TransactionType.income,
          amountCents: 500000,
          occurredAt: DateTime(2026, 7, 3),
          note: 'Freelance',
        );
        await addTransaction(
          account: bank,
          category: travel,
          type: TransactionType.expense,
          amountCents: 100000,
          occurredAt: DateTime(2026, 7, 4),
          note: 'Flight',
        );
        final deleted = await addTransaction(
          account: card,
          category: food,
          type: TransactionType.expense,
          amountCents: 77000,
          occurredAt: DateTime(2026, 7, 5),
          note: 'Deleted dinner',
        );
        await transactions.softDelete(deleted);

        final accountIds = (await accounts.all()).map((row) => row.id).toSet();
        final active = await transactions.allActive();
        expect(active, isNotEmpty);
        expect(
          active.every((row) => accountIds.contains(row.accountId)),
          isTrue,
        );
        expect(active.every((row) => row.accountId.isNotEmpty), isTrue);

        final cashTotals = await transactions.totals(accountId: cash.id);
        final bankTotals = await transactions.totals(accountId: bank.id);
        final cardTotals = await transactions.totals(accountId: card.id);
        expect(AnalyticsService.balance(cashTotals), 70000);
        expect(AnalyticsService.balance(bankTotals), 400000);
        expect(AnalyticsService.balance(cardTotals), 0);

        final combined = await transactions.totals();
        expect(combined[TransactionType.income], 600000);
        expect(combined[TransactionType.expense], 130000);
        expect(AnalyticsService.balance(combined), 470000);
      },
    );
  });

  group('recurring rules (section 10)', () {
    test(
      'Daily, Weekly, Monthly and Yearly rules generate without duplicates',
      () async {
        final cash = await account('Cash');
        final food = await category('Food');
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        Future<String> addRule(Recurrence frequency, DateTime nextRunDate) =>
            recurring.add(
              RecurringInput(
                name: frequency.name,
                amountCents: 1000,
                type: TransactionType.expense,
                categoryId: food.id,
                accountId: cash.id,
                frequency: frequency,
                nextRunDate: nextRunDate,
              ),
            );

        final dailyId = await addRule(
          Recurrence.daily,
          today.subtract(const Duration(days: 3)),
        );
        final weeklyId = await addRule(
          Recurrence.weekly,
          today.subtract(const Duration(days: 21)),
        );
        final monthlyId = await addRule(
          Recurrence.monthly,
          DateTime(now.year, now.month - 2, 1),
        );
        final yearlyId = await addRule(
          Recurrence.yearly,
          DateTime(now.year - 2, 1, 1),
        );

        final expected = {dailyId: 4, weeklyId: 4, monthlyId: 3, yearlyId: 3};
        expect(
          await recurring.generateDue(transactions),
          expected.values.fold<int>(0, (a, b) => a + b),
        );
        expect(
          await recurring.generateDue(transactions),
          0,
          reason: 'generateDue must be idempotent',
        );

        final generated = (await transactions.allActive())
            .where((row) => row.isRecurring)
            .toList();
        expect(
          generated,
          hasLength(expected.values.fold<int>(0, (a, b) => a + b)),
        );
        for (final entry in expected.entries) {
          final rows = generated
              .where((row) => row.recurringRuleId == entry.key)
              .toList();
          expect(rows, hasLength(entry.value));
          expect(
            rows.map((row) => row.occurredAt).toSet(),
            hasLength(entry.value),
            reason: '${entry.key} must not create the same date twice',
          );
          expect(rows.every((row) => row.amountCents == 1000), isTrue);
          expect(rows.every((row) => row.note.isNotEmpty), isTrue);
        }
        for (final rule in await recurring.all()) {
          expect(rule.nextRunDate.isAfter(now), isTrue);
          expect(rule.lastCreatedAt, isNotNull);
        }
        final queuedRuleIds = (await db.syncQueueDao.all())
            .where((item) => item.entity == 'recurringRules')
            .map((item) => item.entityId)
            .toSet();
        expect(
          queuedRuleIds,
          containsAll(expected.keys),
          reason: 'schedule advances must reach other devices',
        );
      },
    );

    test(
      'an occurrence is created once even if the schedule did not advance',
      () async {
        // Covers a crash before the rule saved its new date, and a second
        // device that generated the same occurrence before syncing.
        final cash = await account('Cash');
        final food = await category('Food');
        final now = DateTime.now();
        final due = DateTime(now.year, now.month, now.day);
        final ruleId = await recurring.add(
          RecurringInput(
            name: 'Rent',
            amountCents: 50000,
            type: TransactionType.expense,
            categoryId: food.id,
            accountId: cash.id,
            frequency: Recurrence.monthly,
            nextRunDate: due,
          ),
        );

        expect(await recurring.generateDue(transactions), 1);
        // Roll the schedule back as if the advance had never been saved.
        await (db.update(db.recurringRules)..where((r) => r.id.equals(ruleId)))
            .write(RecurringRulesCompanion(nextRunDate: Value(due)));
        expect(await recurring.generateDue(transactions), 0);

        final rent = (await transactions.allActive())
            .where((row) => row.recurringRuleId == ruleId)
            .toList();
        expect(rent, hasLength(1));
        expect(rent.single.id, RecurringRepository.occurrenceId(ruleId, due));
      },
    );

    test('a generated occurrence the user deleted is not recreated', () async {
      final cash = await account('Cash');
      final food = await category('Food');
      final now = DateTime.now();
      final due = DateTime(now.year, now.month, now.day);
      final ruleId = await recurring.add(
        RecurringInput(
          name: 'Gym',
          amountCents: 2000,
          type: TransactionType.expense,
          categoryId: food.id,
          accountId: cash.id,
          frequency: Recurrence.monthly,
          nextRunDate: due,
        ),
      );
      await recurring.generateDue(transactions);
      await transactions.softDelete(
        RecurringRepository.occurrenceId(ruleId, due),
      );
      await (db.update(db.recurringRules)..where((r) => r.id.equals(ruleId)))
          .write(RecurringRulesCompanion(nextRunDate: Value(due)));

      expect(await recurring.generateDue(transactions), 0);
      expect(
        (await transactions.allActive()).where(
          (row) => row.recurringRuleId == ruleId,
        ),
        isEmpty,
      );
    });

    test('advance implements each recurrence', () {
      final base = DateTime(2026, 3, 10);
      expect(
        RecurringRepository.advance(base, Recurrence.daily),
        DateTime(2026, 3, 11),
      );
      expect(
        RecurringRepository.advance(base, Recurrence.weekly),
        DateTime(2026, 3, 17),
      );
      expect(
        RecurringRepository.advance(base, Recurrence.monthly),
        DateTime(2026, 4, 10),
      );
      expect(
        RecurringRepository.advance(base, Recurrence.yearly),
        DateTime(2027, 3, 10),
      );
      expect(
        RecurringRepository.advance(DateTime(2026, 1, 31), Recurrence.monthly),
        DateTime(2026, 2, 28),
        reason: 'month-end rules must clamp to the target month',
      );
      expect(
        RecurringRepository.advance(DateTime(2028, 1, 31), Recurrence.monthly),
        DateTime(2028, 2, 29),
      );
    });
  });

  group('savings goals (section 11)', () {
    test('goals can be saved, renamed and have contributions added', () async {
      final id = await goals.add(
        name: 'New Laptop',
        targetCents: 150000,
        savedCents: 85000,
        targetDate: DateTime(2026, 12, 31),
        iconName: 'devices',
      );
      var goal = (await goals.all()).single;
      expect(goal.name, 'New Laptop');
      expect(goal.targetCents, 150000);
      expect(goal.savedCents, 85000);
      expect(goal.iconName, 'devices');
      expect(goal.syncStatus, SyncStatus.pendingCreate.name);
      expect(goal.savedCents * 100 / goal.targetCents, closeTo(56.7, 0.1));

      await goals.update(
        goal,
        name: 'New Laptop Pro',
        targetCents: 150000,
        savedCents: 85000,
        targetDate: goal.targetDate,
        iconName: 'devices',
      );
      goal = (await goals.all()).single;
      expect(goal.name, 'New Laptop Pro');
      expect(goal.targetCents, 150000);

      await goals.addContribution(goal, 15000);
      goal = (await goals.all()).single;
      expect(goal.savedCents, 100000);
      expect(goal.name, 'New Laptop Pro');
      expect(goal.targetDate, DateTime(2026, 12, 31));
      expect(goal.fieldRevisions, isNot('{}'));

      final queued = await db.syncQueueDao.all();
      expect(queued.where((row) => row.entityId == id), hasLength(1));
      expect(
        queued.firstWhere((row) => row.entityId == id).operation,
        'update',
      );
    });
  });

  group('custom categories (section 22)', () {
    test('custom categories can be created, edited and archived', () async {
      final app = AppProvider(db, 'test-device');
      await app.initialize();
      addTearDown(app.dispose);

      await app.categories.saveCategory(
        name: 'Gym',
        type: TransactionType.expense,
        iconName: 'fitness_center',
        colorValue: 0xFF123456,
      );
      await waitFor(
        app.categories,
        (provider) =>
            provider.expenseCategories.any((item) => item.name == 'Gym'),
      );
      var custom = app.categories.expenseCategories.firstWhere(
        (item) => item.name == 'Gym',
      );
      expect(custom.isCustom, isTrue);
      expect(custom.iconName, 'fitness_center');
      expect(custom.archived, isFalse);

      await app.categories.saveCategory(
        id: custom.id,
        name: 'Gym membership',
        type: TransactionType.expense,
        iconName: 'fitness_center',
        colorValue: 0xFF654321,
      );
      await waitFor(
        app.categories,
        (provider) => provider.expenseCategories.any(
          (item) => item.name == 'Gym membership',
        ),
      );
      custom = app.categories.expenseCategories.firstWhere(
        (item) => item.name == 'Gym membership',
      );
      expect(custom.colorValue, 0xFF654321);

      await app.categories.saveCategory(
        id: custom.id,
        name: 'Gym membership',
        type: TransactionType.expense,
        iconName: 'fitness_center',
        colorValue: 0xFF654321,
        archived: true,
      );
      await waitFor(
        app.categories,
        (provider) =>
            !provider.expenseCategories.any((item) => item.id == custom.id) &&
            !provider.incomeCategories.any((item) => item.id == custom.id),
      );

      final stored = await categories.find(custom.id);
      expect(stored, isNotNull);
      expect(stored!.archived, isTrue);
      expect(stored.isCustom, isTrue);
      expect(
        app.categories.expenseCategories.map((item) => item.id),
        isNot(contains(custom.id)),
      );
      expect(
        app.categories.incomeCategories.map((item) => item.id),
        isNot(contains(custom.id)),
      );
    });
  });

  Future<void> expectNoGuestRows() async {
    const syncedTables = [
      'transactions',
      'accounts',
      'categories',
      'budgets',
      'category_budgets',
      'goals',
      'recurring_rules',
    ];
    for (final table in syncedTables) {
      final rows = await db.customSelect('SELECT user_id FROM $table').get();
      expect(
        rows.map((row) => row.data['user_id']),
        isNot(contains('local')),
        reason: '$table still contains a guest-owned row',
      );
    }
  }

  group('cloud owner isolation (section 20)', () {
    test(
      'a guest with only default rows is wiped before first cloud sign-in',
      () async {
        final settings = SettingsRepository(db);
        await settings.setUserId(null);
        final app = AppProvider(db, 'test-device');
        await app.initialize();
        addTearDown(app.dispose);

        final guestOnly = await accounts.add(
          name: 'Guest-only account',
          type: AccountType.wallet,
        );
        expect((await accounts.find(guestOnly))!.userId, 'local');

        // AuthViewModel writes the user id before notifying AppProvider.
        await settings.setUserId('cloud-user-one');
        await app.assignCloudOwner('cloud-user-one');
        // The first sync pass seeds defaults after clearing the old owner.
        await app.refreshAfterRemoteData();

        expect(await accounts.find(guestOnly), isNull);
        final cash = (await accounts.all()).firstWhere((a) => a.name == 'Cash');
        expect(cash.id, defaultAccountIdFor('cloud-user-one', 'Cash'));
        expect(cash.userId, 'cloud-user-one');
        expect(
          await settings.raw(SettingsKeys.localDataOwner),
          'cloud-user-one',
        );
        await expectNoGuestRows();
      },
    );

    test(
      'a brand-new cloud owner queues its seeded defaults for upload',
      () async {
        final settings = SettingsRepository(db);
        await settings.setUserId(null);
        final app = AppProvider(db, 'test-device');
        await app.initialize();
        addTearDown(app.dispose);

        await settings.setUserId('brand-new-cloud-user');
        await app.assignCloudOwner('brand-new-cloud-user');
        await db.syncQueueDao.clear();
        await app.refreshAfterRemoteData();

        final queuedIds = (await db.syncQueueDao.all())
            .where((item) => item.entity == 'accounts')
            .map((item) => item.entityId)
            .toSet();
        expect(
          queuedIds,
          contains(defaultAccountIdFor('brand-new-cloud-user', 'Cash')),
          reason: 'new owner defaults must reach the cloud after first pull',
        );
        final cash = (await accounts.all()).firstWhere((a) => a.name == 'Cash');
        expect(cash.syncStatus, SyncStatus.pendingCreate.name);
      },
    );

    test('switching cloud accounts wipes the old owner and re-seeds', () async {
      final settings = SettingsRepository(db);
      await settings.setUserId('cloud-user-one');
      final app = AppProvider(db, 'test-device');
      await app.initialize();
      addTearDown(app.dispose);
      await app.assignCloudOwner('cloud-user-one');
      await app.refreshAfterRemoteData();

      final cash = await account('Cash');
      final food = await category('Food');
      final oldTransaction = await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 4200,
        occurredAt: DateTime(2026, 8, 1),
        note: 'Old account data',
      );
      await db.settingsDao.setValue(
        SettingsKeys.lastSyncAt,
        DateTime.utc(2026, 8, 2).toIso8601String(),
      );

      await settings.setUserId('cloud-user-two');
      await app.assignCloudOwner('cloud-user-two');
      await app.refreshAfterRemoteData();

      expect(await transactions.find(oldTransaction), isNull);
      expect(await db.settingsDao.value(SettingsKeys.lastSyncAt), isNull);
      final reseeded = await accounts.all();
      expect(
        reseeded.map((row) => row.id),
        contains(defaultAccountIdFor('cloud-user-two', 'Cash')),
      );
      expect(reseeded.map((row) => row.userId).toSet(), {'cloud-user-two'});
      await expectNoGuestRows();
    });

    test(
      'signing out to guest then into another account still wipes',
      () async {
        final settings = SettingsRepository(db);
        await settings.setUserId('cloud-user-one');
        final app = AppProvider(db, 'test-device');
        await app.initialize();
        addTearDown(app.dispose);
        await app.assignCloudOwner('cloud-user-one');
        await app.refreshAfterRemoteData();

        final cash = await account('Cash');
        final food = await category('Food');
        final oldTransaction = await addTransaction(
          account: cash,
          category: food,
          type: TransactionType.expense,
          amountCents: 9900,
          occurredAt: DateTime(2026, 8, 3),
          note: 'Old owner data',
        );

        await app.assignCloudOwner(null);
        await settings.setUserId('cloud-user-two');
        await app.assignCloudOwner('cloud-user-two');
        await app.refreshAfterRemoteData();

        expect(await transactions.find(oldTransaction), isNull);
        expect((await accounts.all()).map((row) => row.userId).toSet(), {
          'cloud-user-two',
        });
        await expectNoGuestRows();
      },
    );
  });

  group('CSV export (section 14)', () {
    test('exports filtered rows with the documented columns', () async {
      final cash = await account('Cash');
      final food = await category('Food');
      final salary = await category('Salary', type: TransactionType.income);
      await addTransaction(
        account: cash,
        category: food,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: DateTime(2026, 7, 1),
        note: 'Lunch',
      );
      await addTransaction(
        account: cash,
        category: salary,
        type: TransactionType.income,
        amountCents: 250000,
        occurredAt: DateTime(2026, 7, 2),
        note: 'Monthly Salary',
      );

      final backup = BackupService(db, 'test-device');
      final expenses = await transactions
          .watch(const TransactionFilter(type: TransactionType.expense))
          .first;
      final csv = await backup.exportCsv(expenses);
      expect(csv, contains('Date,Type,Category,Account,Amount,Note'));
      expect(csv, contains('2026-07-01,Expense,Food,Cash,25.00,Lunch'));
      expect(csv, isNot(contains('Monthly Salary')));

      final allCsv = await backup.exportTransactionsCsv();
      expect(
        allCsv,
        contains('2026-07-02,Income,Salary,Cash,2500.00,Monthly Salary'),
      );
    });
  });
}

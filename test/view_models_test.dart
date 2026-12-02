import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/theme.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/budget_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/exchange_rate_service.dart';
import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/budgets_view_model.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/goals_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/sync/sync_record.dart';
import 'package:flutter_test/flutter_test.dart';

const _device = 'view-model-test-device';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.memory());
  tearDown(() async => db.close());

  group('BudgetsViewModel', () {
    test('negative amounts are saved as zero and queued', () async {
      final repository = BudgetRepository(db, _device);
      final month = DateTime(2026, 7, 15);
      final vm = BudgetsViewModel(repository);

      await vm.setBudgetFromText('-50', month);
      expect(await repository.amountFor(AppUtils.monthKey(month)), 0);

      await vm.setBudget(200000, month);
      expect(await repository.amountFor(AppUtils.monthKey(month)), 200000);
      expect(await db.syncQueueDao.all(), isNotEmpty);
    });

    test('category limits are created then updated in place', () async {
      final repository = BudgetRepository(db, _device);
      final month = DateTime(2026, 7, 1);
      final vm = BudgetsViewModel(repository);

      await vm.setCategoryBudgetFromText('food', '40', month);
      await vm.setCategoryBudget('food', 6000, month);

      final rows = await repository.allCategoryBudgets();
      expect(rows, hasLength(1));
      expect(rows.single.amountCents, 6000);
    });
  });

  group('GoalsViewModel', () {
    test('text input, contributions and delete reach the repository', () async {
      final repository = GoalRepository(db, _device);
      var changes = 0;
      final vm = GoalsViewModel(repository, onChanged: () async => changes++);

      await vm.saveGoalFromText(
        name: 'Laptop',
        targetText: '1500',
        savedText: '850',
        iconName: 'laptop',
      );
      final goal = (await repository.all()).single;
      expect(goal.targetCents, 150000);
      expect(goal.savedCents, 85000);
      expect(goal.syncStatus, SyncStatus.pendingCreate.name);

      await vm.contributeToGoalFromText(goal.id, '50');
      expect((await repository.all()).single.savedCents, 90000);

      await vm.saveGoal(id: goal.id, name: 'New Laptop', targetCents: 160000);
      expect((await repository.all()).single.name, 'New Laptop');

      await vm.deleteGoal(goal.id);
      expect(await repository.all(), isEmpty);
      expect(changes, 4);
    });
  });

  group('CategoriesViewModel', () {
    test('save creates a category, then edits and archives it', () async {
      final repository = CategoryRepository(db, _device);
      final vm = CategoriesViewModel(repository);

      await vm.saveCategory(
        name: 'Pets',
        type: TransactionType.expense,
        iconName: 'pets',
      );
      final created = (await repository.all()).single;
      expect(created.syncStatus, SyncStatus.pendingCreate.name);

      await vm.saveCategory(
        id: created.id,
        name: 'Pet Care',
        type: TransactionType.expense,
        iconName: 'pets',
        archived: true,
      );
      final edited = await repository.find(created.id);
      expect(edited!.name, 'Pet Care');
      expect(edited.archived, isTrue);
    });
  });

  group('PreferencesViewModel', () {
    test('loads defaults and persists theme, currency and alerts', () async {
      final settings = SettingsRepository(db);
      final vm = PreferencesViewModel(settings, ExchangeRateService(db));

      await vm.load();
      expect(vm.themeMode, ThemeModePreference.system);
      expect(vm.notificationsEnabled, isTrue);

      await vm.setThemeMode(ThemeModePreference.dark);
      await vm.setCurrency('USD');
      await vm.setCurrency('NOT-A-CODE'); // ignored
      await vm.setNotifications(false);

      final reloaded = PreferencesViewModel(settings, ExchangeRateService(db));
      await reloaded.load();
      expect(reloaded.themeMode, ThemeModePreference.dark);
      expect(reloaded.currencyCode, 'USD');
      expect(reloaded.notificationsEnabled, isFalse);
    });
  });

  test('an upload-only sync pass does not reload the history list', () async {
    final app = AppProvider(db, _device);
    await app.initialize();
    final revision = app.snapshot.dataRevision;

    // A pass that only pushed: seeding already ran, nothing new to show.
    await app.refreshAfterRemoteData(rowsChanged: false);
    expect(app.snapshot.dataRevision, revision);

    // A pass that pulled rows refreshes every screen.
    await app.refreshAfterRemoteData(rowsChanged: true);
    expect(app.snapshot.dataRevision, greaterThan(revision));
    app.dispose();
  });

  test('Local pending statuses never reach Supabase', () {
    final spec = entitySpecs.firstWhere((s) => s.entity == 'transactions');
    for (final status in SyncStatus.values) {
      final wire = SyncRecord(
        entity: spec.entity,
        id: 'tx-id',
        userId: 'user-id',
        createdAt: DateTime.utc(2026, 11, 30, 12),
        updatedAt: DateTime.utc(2026, 11, 30, 12, 30),
        deletedAt: null,
        syncStatus: status,
        baseSnapshot: '{}',
        fieldRevisions: '{}',
        data: {
          'amountCents': 1250,
          'type': 'expense',
          'categoryId': 'category-id',
          'accountId': 'account-id',
          'note': 'Wire Note',
          'occurredAt': DateTime.utc(2026, 11, 30, 12),
          'attachmentPath': null,
          'isRecurring': false,
          'recurringRuleId': null,
        },
      ).toWire();
      expect(wire['sync_status'], SyncStatus.synced.name, reason: '$status');
    }
  });
}

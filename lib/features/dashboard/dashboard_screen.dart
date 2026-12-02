import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/providers/budgets_view_model.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';
import 'package:expense_manager/providers/snapshot_view_model.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/features/auth/auth_dialogs.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:expense_manager/features/budgets/budget_screen.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_budget_card.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_cloud_prompt_card.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_income_expense_chart.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_insights_section.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_recent_transactions.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_summary_cards.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_sync_chip.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.onOpenBudgets});

  final VoidCallback? onOpenBudgets;

  Future<void> _openType(BuildContext context, TransactionType type) async {
    final navigator = Navigator.of(context);
    final transactions = context.read<TransactionsViewModel>();
    await transactions.setFilter(transactions.filter.copyWith(type: type));
    navigator.pushNamed('/transactions');
  }

  @override
  Widget build(BuildContext context) {
    final initialized = context.select<AppProvider, bool>((a) => a.initialized);
    final sync = context.watch<SyncViewModel>();
    final auth = context.watch<AuthViewModel>();
    final theme = Theme.of(context);

    if (!initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final currency = context.select<PreferencesViewModel, String>(
      (preferences) => preferences.currencyCode,
    );
    final snapshot = context.watch<SnapshotViewModel>();
    final monthIncome = snapshot.monthIncome;
    final monthExpense = snapshot.monthExpense;
    final balance = snapshot.balanceCents;
    final allIncome = snapshot.allTotals[TransactionType.income] ?? 0;
    final allExpense = snapshot.allTotals[TransactionType.expense] ?? 0;
    final budget = context.watch<BudgetsViewModel>().snapshot(monthExpense);
    final recent = context.select<TransactionsViewModel, List<Transaction>>(
      (transactions) => transactions.recent,
    );
    final categories = context.select<CategoriesViewModel, List<Category>>(
      (controller) => controller.categories,
    );
    final accounts = context.select<AccountsViewModel, List<Account>>(
      (controller) => controller.accounts,
    );
    final categoryById = {for (final c in categories) c.id: c};
    final accountById = {for (final a in accounts) a.id: a.name};
    final recentRows = context.read<AppProvider>().inBaseTransactions(
      recent.take(6),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          DashboardSyncChip(
            statusLabel: sync.statusLabel,
            synced: sync.state.name == 'synced',
            onSync: () => sync.scheduleSync(delay: Duration.zero),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<AppProvider>().refreshAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            Text(
              AppFormatters.month(DateTime.now()),
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (auth.state != AuthState.signedIn)
              DashboardCloudPromptCard(
                cloudAvailable: auth.cloudAvailable,
                onOpen: () => openAuthScreen(context),
              ),
            if (auth.state != AuthState.signedIn) const SizedBox(height: 12),
            DashboardSummaryCards(
              balanceCents: balance,
              allIncome: allIncome,
              allExpense: allExpense,
              currency: currency,
              onOpenType: (type) => _openType(context, type),
            ),
            const SizedBox(height: 20),
            DashboardBudgetCard(
              budget: budget,
              currency: currency,
              onOpenBudgets:
                  onOpenBudgets ??
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BudgetScreen(),
                    ),
                  ),
            ),
            const SizedBox(height: 20),
            DashboardIncomeExpenseChart(
              currency: currency,
              monthIncome: monthIncome,
              monthExpense: monthExpense,
              onOpenType: (type) => _openType(context, type),
            ),
            const SizedBox(height: 20),
            DashboardRecentTransactions(
              recentRows: recentRows,
              categoryById: categoryById,
              accountById: accountById,
              currency: currency,
              onSeeAll: () => Navigator.of(context).pushNamed('/transactions'),
            ),
            const SizedBox(height: 20),
            const DashboardInsightsSection(),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/data/models/transaction_query.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';

import 'package:expense_manager/features/analytics/analytics_screen.dart';
import 'package:expense_manager/features/budgets/budget_screen.dart';
import 'package:expense_manager/features/dashboard/dashboard_screen.dart';
import 'package:expense_manager/features/settings/settings_screen.dart';
import 'package:expense_manager/features/transactions/transaction_form_screen.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/features/shell/widgets/app_bottom_bar.dart';
import 'package:expense_manager/core/focus_utils.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  // Dashboard | Analytics | (+) | Transactions | Settings. The centre button
  // is an action, not a destination, so the four tabs stay evenly spaced.
  static const _destinations = <BottomNavDestination>[
    BottomNavDestination(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      label: 'Dashboard',
    ),
    BottomNavDestination(
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
      label: 'Analytics',
    ),
    BottomNavDestination(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: 'Transactions',
    ),
    BottomNavDestination(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: 'Settings',
    ),
  ];

  late final List<Widget> _screens = [
    DashboardScreen(onOpenBudgets: () => setState(() => _index = 4)),
    const AnalyticsScreen(),
    const TransactionListScreen(),
    const SettingsScreen(),
    const BudgetScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && _index != 0) {
            setState(() => _index = 0);
          }
        },
        child: IndexedStack(index: _index, children: _screens),
      ),
      bottomNavigationBar: AppBottomBar(
        destinations: _destinations,
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        onAdd: () async {
          final transactions = context.read<TransactionsViewModel>();
          final saved = await pushWithoutFocus<bool>(
            context,
            MaterialPageRoute<bool>(
              builder: (_) => const TransactionFormScreen(),
            ),
          );
          if (saved != true || !mounted) return;
          // A leftover filter (e.g. from a dashboard total) could hide the new row.
          await transactions.setFilter(const TransactionFilter());
          if (mounted) setState(() => _index = 2);
        },
      ),
    );
  }
}

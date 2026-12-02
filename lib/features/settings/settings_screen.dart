import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/core/theme.dart';
import 'package:expense_manager/providers/backup_view_model.dart';
import 'package:expense_manager/providers/budgets_view_model.dart';
import 'package:expense_manager/providers/snapshot_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/features/auth/auth_dialogs.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:expense_manager/features/common/widgets/app_dialog.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/accounts/accounts_screen.dart';
import 'package:expense_manager/features/backup/backup_screen.dart';
import 'package:expense_manager/features/budgets/budget_screen.dart';
import 'package:expense_manager/features/categories/categories_screen.dart';
import 'package:expense_manager/features/goals/goals_screen.dart';
import 'package:expense_manager/features/recurring/recurring_screen.dart';

part 'widgets/about_card.dart';
part 'widgets/account_card.dart';
part 'widgets/appearance_card.dart';
part 'widgets/clear_data_dialog.dart';
part 'widgets/navigation_card.dart';
part 'widgets/preferences_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesViewModel>();
    final budgets = context.watch<BudgetsViewModel>();
    final monthExpense = context.select<SnapshotViewModel, int>(
      (snapshot) => snapshot.monthExpense,
    );
    final currencyCode = preferences.currencyCode;
    final budget = budgets.snapshot(monthExpense);
    final auth = context.watch<AuthViewModel>();
    final sync = context.watch<SyncViewModel>();
    final lock = context.watch<AppLockViewModel>();

    final signedIn = auth.state == AuthState.signedIn;
    final syncSubtitle =
        '${sync.statusLabel}'
        '${sync.lastSyncAt == null ? '' : ' • Last: ${AppFormatters.dateAndTime(sync.lastSyncAt!)}'}';
    final budgetSubtitle = budget.hasBudget
        ? '${AppFormatters.money(budget.spentCents, currencyCode: currencyCode)} of '
              '${AppFormatters.money(budget.limitCents, currencyCode: currencyCode)} used'
        : 'Set a spending limit for this month';
    final budgetLabel = AppFormatters.money(
      budgets.budgetCents,
      currencyCode: currencyCode,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          _SettingsAccountCard(
            cloudAvailable: auth.cloudAvailable,
            signedIn: signedIn,
            userIdLabel: auth.userIdLabel,
            onSignIn: () => openAuthScreen(context),
            onSignOut: () => auth.signOut(),
            onOpenAccount: auth.cloudAvailable && !signedIn
                ? () => openAuthScreen(context)
                : null,
            syncSubtitle: syncSubtitle,
            onSyncNow: () => sync.syncNow(),
            budgetSubtitle: budgetSubtitle,
            budgetLabel: budgetLabel,
            onOpenBudget: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BudgetScreen()),
            ),
          ),
          const SizedBox(height: 16),
          _SettingsAppearanceCard(
            themeMode: preferences.themeMode,
            currencyCode: currencyCode,
            currencyCodes: supportedCurrencies.keys,
            onThemeModeChanged: (mode) => preferences.setThemeMode(mode),
            onCurrencyChanged: (code) => preferences.setCurrency(code),
          ),
          const SizedBox(height: 16),
          _SettingsPreferencesCard(
            notificationsEnabled: preferences.notificationsEnabled,
            onNotificationsChanged: (value) =>
                preferences.setNotifications(value),
            appLockEnabled: lock.enabled,
            appLockSubtitle: lock.enabled
                ? 'Device PIN, pattern, password or biometric on launch'
                : 'Use your Android screen lock or biometric',
            onAppLockChanged: (value) async {
              final ok = await lock.setEnabled(value);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      lock.error ?? 'Device authentication failed.',
                    ),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 16),
          _SettingsNavigationCard(
            onOpenAccounts: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AccountsScreen())),
            onOpenGoals: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GoalsScreen())),
            onOpenCategories: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
            onOpenRecurring: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const RecurringScreen())),
            onOpenBackup: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const BackupScreen())),
          ),
          const SizedBox(height: 16),
          _SettingsAboutCard(
            onClearLocalData: () =>
                _confirmReset(context, context.read<BackupViewModel>()),
          ),
        ],
      ),
    );
  }

  static Future<void> _confirmReset(
    BuildContext context,
    BackupViewModel backup,
  ) async {
    final ok = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => _SettingsClearDataDialog(
        onCancel: () => Navigator.pop(dialogContext, false),
        onConfirm: () => Navigator.pop(dialogContext, true),
      ),
    );
    if (ok != true) return;
    await backup.clearLocalData();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Local Data Cleared')));
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/providers/snapshot_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/accounts/widgets/account_balance_card.dart';
import 'package:expense_manager/features/accounts/widgets/account_editor_form.dart';
import 'package:expense_manager/features/accounts/widgets/account_tile.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountsViewModel>();
    final preferences = context.watch<PreferencesViewModel>();
    final balanceCents = context.select<SnapshotViewModel, int>(
      (snapshot) => snapshot.balanceCents,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Accounts & Wallets')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          AccountBalanceCard(
            balanceCents: balanceCents,
            currencyCode: preferences.currencyCode,
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Your Accounts'),
          const SizedBox(height: 8),
          Column(
            children: [
              for (final summary in accounts.accountSummaries)
                AccountTile(
                  summary: summary,
                  typeLabel: AccountTypeX.fromWire(summary.account.type).label,
                  onTap: () => _showEditor(
                    context,
                    accounts,
                    preferences,
                    summary.account,
                  ),
                ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Add Account',
        onPressed: () => _showEditor(context, accounts, preferences, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  static Future<void> _showEditor(
    BuildContext context,
    AccountsViewModel accounts,
    PreferencesViewModel preferences,
    Account? account,
  ) async {
    final name = TextEditingController(text: account?.name ?? '');
    final note = TextEditingController(text: account?.note ?? '');
    var currency = preferences.normalizeCurrencyCode(
      account?.currencyCode ?? preferences.currencyCode,
    );
    var type = account == null
        ? AccountType.cash
        : AccountTypeX.fromWire(account.type);
    var isDefault = account?.isDefault ?? false;

    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 8,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (context, setState) => AccountEditorForm(
            title: account == null ? 'Add Account' : 'Edit Account',
            nameController: name,
            noteController: note,
            type: type,
            currency: currency,
            supportedCurrencyCodes: preferences.supportedCurrencyCodes,
            isDefault: isDefault,
            onTypeChanged: (value) =>
                setState(() => type = value ?? AccountType.cash),
            onCurrencyChanged: (value) => setState(
              () => currency = preferences.normalizeCurrencyCode(value),
            ),
            onDefaultChanged: (value) => setState(() => isDefault = value),
            onSave: () async {
              if (name.text.trim().isEmpty) return;
              await accounts.saveAccount(
                id: account?.id,
                name: name.text.trim(),
                type: type,
                currencyCode: currency,
                note: note.text.trim(),
                isDefault: isDefault,
              );
              if (sheetContext.mounted) Navigator.pop(sheetContext, true);
            },
            onDelete: account == null
                ? null
                : () async {
                    await accounts.deleteAccount(account.id);
                    if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                  },
          ),
        ),
      ),
    );
  }
}

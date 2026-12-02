import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/features/auth/auth_dialogs.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';

/// First-launch chooser. The user explicitly decides between a cloud account
/// and local-only guest mode before any financial data is entered.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _openCloudForm(
    BuildContext context, {
    required bool signUp,
  }) async {
    final confirmed = await showFirstRunCloudDialog(context, signUp: signUp);
    if (confirmed != true || !context.mounted) return;
    await Navigator.of(context).pushNamed(
      '/auth',
      arguments: AuthScreenArgs(signUp: signUp, fromWelcome: true),
    );
  }

  Future<void> _continueAsGuest(BuildContext context) async {
    final confirmed = await showFirstRunGuestDialog(context);
    if (confirmed != true || !context.mounted) return;
    await context.read<AuthViewModel>().chooseGuest();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cloudAvailable = context.watch<AuthViewModel>().cloudAvailable;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 72,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'Choose How to Start',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Expense Manager works offline first. Pick cloud sync or keep '
                'everything on this device — you can decide now, and change '
                'later from Settings.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () => _openCloudForm(context, signUp: false),
                icon: const Icon(Icons.login),
                label: const Text('Sign In'),
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => _openCloudForm(context, signUp: true),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Create Account'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _continueAsGuest(context),
                icon: const Icon(Icons.smartphone),
                label: const Text('Continue as Guest (Local Only)'),
              ),
              if (!cloudAvailable) ...[
                const SizedBox(height: 16),
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Cloud is not configured in this build. Guest Mode is '
                      'fully available; the sign-in form will explain this.',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

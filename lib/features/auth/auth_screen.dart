import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/app_provider.dart';

import 'package:expense_manager/data/models/guest_handoff.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/features/auth/auth_dialogs.dart';
import 'package:expense_manager/features/auth/widgets/auth_actions.dart';
import 'package:expense_manager/features/auth/widgets/auth_form_fields.dart';
import 'package:expense_manager/features/auth/widgets/auth_intro.dart';
import 'package:expense_manager/features/auth/widgets/auth_notice_card.dart';

/// Arguments used by the first-run chooser. Other entry points can omit them.
class AuthScreenArgs {
  const AuthScreenArgs({this.signUp = false, this.fromWelcome = false});

  final bool signUp;
  final bool fromWelcome;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.args});

  final AuthScreenArgs? args;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _signUp;
  late bool _fromWelcome;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _signUp = widget.args?.signUp ?? false;
    _fromWelcome = widget.args?.fromWelcome ?? false;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthViewModel>();
    final app = context.read<AppProvider>();
    final outcome = await auth.signInWithGuestHandoff(
      isSignUp: _signUp,
      loginEmail: _email.text,
      password: _password.text,
      port: GuestHandoffPort(
        captureGuestData: app.captureGuestBackupForSignIn,
        discardCapturedGuestData: app.discardCapturedGuestBackup,
        completeHandoff: app.completeGuestHandoff,
        confirmSync: () => mounted
            ? showPostSignInSyncDialog(context)
            : Future<bool?>.value(null),
      ),
    );
    if (!mounted || !outcome.signedIn) return;
    final messenger = ScaffoldMessenger.of(context);
    if (_fromWelcome) {
      // The welcome route was the first route; replacing the stack keeps the
      // chooser from reappearing behind the app after a successful sign-in.
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    } else {
      Navigator.of(context).pop();
    }
    // Show after navigation so the snackbar lands on the destination route.
    final disposition = outcome.disposition;
    if (disposition != null) {
      final message = disposition == GuestHandoffDisposition.queuedForSync
          ? 'Guest Data Queued For Sync'
          : 'Guest Data Kept On This Device';
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cloud Sign In')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthIntro(signUp: _signUp),
                if (auth.state == AuthState.guest && !_fromWelcome) ...[
                  const SizedBox(height: 16),
                  const AuthNoticeCard(
                    message:
                        'Guest data on this device is not uploaded '
                        'automatically. After sign-in you can sync it to this '
                        'account or keep it local only until you sign out.',
                  ),
                ],
                const SizedBox(height: 28),
                if (!auth.cloudAvailable)
                  const AuthNoticeCard(
                    padding: EdgeInsets.all(16),
                    message:
                        'Cloud is not configured in this build. You can '
                        'still use the app as a guest; everything is saved '
                        'locally.',
                  ),
                if (auth.error != null) ...[
                  AuthNoticeCard(message: auth.error!),
                  const SizedBox(height: 12),
                ],
                AuthEmailField(
                  controller: _email,
                  validator: auth.validateEmail,
                ),
                const SizedBox(height: 16),
                AuthPasswordField(
                  controller: _password,
                  obscure: _obscure,
                  onToggleObscure: () => setState(() => _obscure = !_obscure),
                  validator: auth.validatePassword,
                ),
                const SizedBox(height: 24),
                AuthSubmitButton(
                  busy: auth.busy,
                  enabled: !auth.busy && auth.cloudAvailable,
                  signUp: _signUp,
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
                AuthModeToggle(
                  signUp: _signUp,
                  onToggle: () => setState(() => _signUp = !_signUp),
                ),
                const SizedBox(height: 24),
                AuthGuestButton(onPressed: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

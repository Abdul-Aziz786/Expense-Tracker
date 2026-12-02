import 'package:flutter/material.dart';

class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.busy,
    required this.enabled,
    required this.signUp,
    required this.onPressed,
  });

  final bool busy;
  final bool enabled;
  final bool signUp;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: enabled ? onPressed : null,
      child: busy
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(signUp ? 'Create Account' : 'Sign In'),
    );
  }
}

class AuthModeToggle extends StatelessWidget {
  const AuthModeToggle({
    super.key,
    required this.signUp,
    required this.onToggle,
  });

  final bool signUp;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onToggle,
      child: Text(
        signUp
            ? 'Already Have an Account? Sign In'
            : 'New Here? Create an Account',
      ),
    );
  }
}

class AuthGuestButton extends StatelessWidget {
  const AuthGuestButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.smartphone),
      label: const Text('Continue as Guest (Local Only)'),
    );
  }
}

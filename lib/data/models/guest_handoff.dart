/// Ports used by [AuthViewModel] to coordinate guest-data handoff without
/// importing the app facade or any widget code.
class GuestHandoffPort {
  const GuestHandoffPort({
    required this.captureGuestData,
    required this.discardCapturedGuestData,
    required this.completeHandoff,
    required this.confirmSync,
  });

  /// True when local guest rows exist and need a post sign-in decision.
  final Future<bool> Function() captureGuestData;

  /// Called when sign-in fails so no pending snapshot is left behind.
  final Future<void> Function() discardCapturedGuestData;

  /// Applies the user's explicit choice to the captured snapshot.
  final Future<bool> Function({required bool syncNow}) completeHandoff;

  /// UI prompt. Returns null when the user dismissed or the screen closed.
  final Future<bool?> Function() confirmSync;
}

enum GuestHandoffDisposition { keptLocal, queuedForSync }

class AuthHandoffOutcome {
  const AuthHandoffOutcome({required this.signedIn, this.disposition});

  final bool signedIn;
  final GuestHandoffDisposition? disposition;
}

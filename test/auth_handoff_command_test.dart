import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/models/guest_handoff.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _SuccessfulSignInAuth extends AuthViewModel {
  _SuccessfulSignInAuth(SettingsRepository settings)
    : super(null, settings, (_) async {});

  @override
  Future<bool> signIn(String loginEmail, String password) async => true;
}

class _PortLog {
  _PortLog({this.hasGuestData = true, this.confirmSync = true});

  final bool hasGuestData;
  final bool? confirmSync;
  final calls = <String>[];
  bool? completedSyncNow;

  GuestHandoffPort port() => GuestHandoffPort(
    captureGuestData: () async {
      calls.add('capture');
      return hasGuestData;
    },
    discardCapturedGuestData: () async => calls.add('discard'),
    completeHandoff: ({required bool syncNow}) async {
      calls.add('complete');
      completedSyncNow = syncNow;
      return true;
    },
    confirmSync: () async {
      calls.add('confirm');
      return confirmSync;
    },
  );
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('sign-in command keeps explicit guest sync choice ordering', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final auth = _SuccessfulSignInAuth(SettingsRepository(db));
    final log = _PortLog(confirmSync: true);

    final outcome = await auth.signInWithGuestHandoff(
      isSignUp: false,
      loginEmail: 'test@email.com',
      password: '123456',
      port: log.port(),
    );

    expect(outcome.signedIn, isTrue);
    expect(outcome.disposition, GuestHandoffDisposition.queuedForSync);
    expect(log.calls, ['capture', 'confirm', 'complete']);
    expect(log.completedSyncNow, isTrue);
  });

  test('declining sync keeps guest data local only', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final auth = _SuccessfulSignInAuth(SettingsRepository(db));
    final log = _PortLog(confirmSync: false);

    final outcome = await auth.signInWithGuestHandoff(
      isSignUp: false,
      loginEmail: 'test@email.com',
      password: '123456',
      port: log.port(),
    );

    expect(outcome.disposition, GuestHandoffDisposition.keptLocal);
    expect(log.completedSyncNow, isFalse);
  });

  test('failed sign-in discards the captured guest snapshot', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final auth = AuthViewModel(null, SettingsRepository(db), (_) async {});
    final log = _PortLog();

    final outcome = await auth.signInWithGuestHandoff(
      isSignUp: false,
      loginEmail: 'test@email.com',
      password: '123456',
      port: log.port(),
    );

    expect(outcome.signedIn, isFalse);
    expect(outcome.disposition, isNull);
    expect(log.calls, ['capture', 'discard']);
  });

  test('sign-in without guest data skips the handoff prompt', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final auth = _SuccessfulSignInAuth(SettingsRepository(db));
    final log = _PortLog(hasGuestData: false);

    final outcome = await auth.signInWithGuestHandoff(
      isSignUp: false,
      loginEmail: 'test@email.com',
      password: '123456',
      port: log.port(),
    );

    expect(outcome.signedIn, isTrue);
    expect(outcome.disposition, isNull);
    expect(log.calls, ['capture']);
  });
}

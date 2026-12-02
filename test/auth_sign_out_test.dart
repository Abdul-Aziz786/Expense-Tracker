import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

class _OfflineRevokeRemote extends SupabaseDataSource {
  _OfflineRevokeRemote()
    : super(SupabaseClient('https://example.supabase.co', 'test-anon-key'));

  @override
  Future<void> signOut() async {
    throw Exception(
      'AuthRetryableFetchException: Failed host lookup: example.supabase.co',
    );
  }
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
    'sign out completes locally when the remote revoke fails offline',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final settings = SettingsRepository(db);
      await settings.setUserId('user-a');
      await settings.setAuthMode('email');

      final observed = <String?>[];
      final auth = AuthViewModel(
        _OfflineRevokeRemote(),
        settings,
        (userId) async => observed.add(userId),
      );
      auth.state = AuthState.signedIn;
      auth.email = 'test@email.com';

      await auth.signOut();

      expect(auth.state, AuthState.guest);
      expect(auth.email, isNull);
      expect(auth.error, isNull);
      expect(auth.busy, isFalse);
      expect(await settings.userId(), isNull);
      expect(await settings.authMode(), 'guest');
      expect(observed, [null]);
    },
  );

  test('credential validation lives in the provider', () {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final auth = AuthViewModel(null, SettingsRepository(db), (_) async {});

    expect(auth.validateEmail('not-an-email'), 'Enter a valid email');
    expect(auth.validateEmail('test@email.com'), isNull);
    expect(auth.validatePassword('12345'), 'Use at least 6 characters');
    expect(auth.validatePassword('123456'), isNull);
  });

  test(
    'sign out still commits guest state when a local cleanup fails',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final settings = SettingsRepository(db);
      final auth = AuthViewModel(null, settings, (userId) async {
        throw StateError('cleanup failed');
      });
      auth.state = AuthState.signedIn;

      await auth.signOut();

      expect(auth.state, AuthState.guest);
      expect(auth.busy, isFalse);
      expect(auth.error, contains('cleanup failed'));
    },
  );
}

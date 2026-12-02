import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/features/shell/app_shell.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/features/auth/auth_dialogs.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';
import 'package:expense_manager/features/auth/welcome_screen.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/main.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<
    ({
      AppDatabase db,
      AppProvider app,
      SyncViewModel sync,
      AuthViewModel auth,
      AppLockViewModel lock,
    })
  >
  setup() async {
    final db = AppDatabase.memory();
    final app = AppProvider(db, 'test-device');
    await app.initialize();
    final sync = SyncViewModel(db, null);
    await sync.initialize();
    final auth = AuthViewModel(null, SettingsRepository(db), (_) async {});
    await auth.restore();
    final lock = AppLockViewModel(
      SettingsRepository(db),
      LocalAuthentication(),
    );
    return (db: db, app: app, sync: sync, auth: auth, lock: lock);
  }

  Widget wrap(
    ({
      AppDatabase db,
      AppProvider app,
      SyncViewModel sync,
      AuthViewModel auth,
      AppLockViewModel lock,
    })
    s,
    Widget child,
  ) => MultiProvider(
    providers: [
      ...appStateProviders(s.app),
      ChangeNotifierProvider<SyncViewModel>.value(value: s.sync),
      ChangeNotifierProvider<AuthViewModel>.value(value: s.auth),
      ChangeNotifierProvider<AppLockViewModel>.value(value: s.lock),
    ],
    child: MaterialApp(
      home: child,
      routes: {
        '/welcome': (_) => const WelcomeScreen(),
        '/auth': (context) => AuthScreen(
          args: ModalRoute.of(context)?.settings.arguments as AuthScreenArgs?,
        ),
      },
    ),
  );

  testWidgets('first launch shows the auth chooser', (tester) async {
    final s = await setup();
    addTearDown(s.db.close);
    await tester.pumpWidget(wrap(s, const ExpenseApp()));
    await tester.pumpAndSettle();

    expect(s.auth.needsAuthChoice, isTrue);
    expect(find.text('Choose How to Start'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Continue as Guest (Local Only)'), findsOneWidget);
  });

  testWidgets('guest choice asks for confirmation then opens the app', (
    tester,
  ) async {
    final s = await setup();
    addTearDown(s.db.close);
    await tester.pumpWidget(wrap(s, const ExpenseApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Guest (Local Only)'));
    await tester.pumpAndSettle();
    expect(find.text('Continue as Guest?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Choose How to Start'), findsOneWidget);
    expect(s.auth.needsAuthChoice, isTrue);

    await tester.tap(find.text('Continue as Guest (Local Only)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, Continue as Guest'));
    await tester.pumpAndSettle();

    expect(s.auth.needsAuthChoice, isFalse);
    expect(await s.db.settingsDao.value(SettingsKeys.authChoiceMade), 'true');
    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets('cloud choice explains the missing guest merge before sign-in', (
    tester,
  ) async {
    final s = await setup();
    addTearDown(s.db.close);
    await tester.pumpWidget(wrap(s, const ExpenseApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Sign In to Your Cloud Account?'), findsOneWidget);
    expect(
      find.textContaining('Guest data on this device is local only'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Cloud Sign In'), findsOneWidget);
    // The first-run chooser already explained the account switch.
    expect(
      find.textContaining('Guest data on this device is not uploaded'),
      findsNothing,
    );
  });

  testWidgets('a guest opening sign-in gets a data-loss warning', (
    tester,
  ) async {
    final s = await setup();
    addTearDown(s.db.close);
    await tester.pumpWidget(
      wrap(
        s,
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => openAuthScreen(context),
              child: const Text('Open sign in'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign In With Guest Data'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsNothing);

    await tester.tap(find.text('Open sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(
      find.textContaining('Guest data on this device is not uploaded'),
      findsOneWidget,
    );
  });

  testWidgets('a guest opening create account gets a sign-up warning', (
    tester,
  ) async {
    final s = await setup();
    addTearDown(s.db.close);
    await tester.pumpWidget(
      wrap(
        s,
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => openAuthScreen(context, signUp: true),
              child: const Text('Open sign up'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Sign Up With Guest Data'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsNothing);
  });

  test('the auth choice is remembered after a restart', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final settings = SettingsRepository(db);

    final first = AuthViewModel(null, settings, (_) async {});
    await first.restore();
    expect(first.needsAuthChoice, isTrue);

    await first.chooseGuest();
    expect(first.needsAuthChoice, isFalse);

    final restored = AuthViewModel(null, settings, (_) async {});
    await restored.restore();
    expect(restored.needsAuthChoice, isFalse);
  });
}

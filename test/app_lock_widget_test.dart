import 'dart:async';

import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/features/security/lock_screen.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

const _localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');

/// Queues device-authentication results and records the platform arguments so
/// the tests can prove biometric-only mode is never used.
List<Map<dynamic, dynamic>> mockDeviceAuth(List<bool> results) {
  final calls = <Map<dynamic, dynamic>>[];
  final remaining = List<bool>.from(results);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_localAuthChannel, (call) async {
        switch (call.method) {
          case 'authenticate':
            calls.add(Map<dynamic, dynamic>.from(call.arguments as Map));
            if (remaining.isEmpty) return false;
            return remaining.removeAt(0);
          case 'isDeviceSupported':
            return true;
          default:
            return null;
        }
      });
  return calls;
}

void main() {
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_localAuthChannel, null);
  });

  testWidgets('device credential failure then success unlocks in place', (
    tester,
  ) async {
    final calls = mockDeviceAuth([false, true]);
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final settings = SettingsRepository(db);
    final lock = AppLockViewModel(settings, LocalAuthentication());
    lock.enabled = true;
    lock.unlocked = false;

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<AppLockViewModel>.value(
          value: lock,
          child: Consumer<AppLockViewModel>(
            builder: (context, value, child) =>
                value.unlocked ? const Text('Dashboard') : const LockScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Device authentication was cancelled.'), findsOneWidget);
    expect(lock.unlocked, isFalse);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(lock.unlocked, isTrue);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(calls, hasLength(2));
    for (final call in calls) {
      expect(call['biometricOnly'], isFalse);
      expect(call['stickyAuth'], isTrue);
    }
  });

  test('enabling app lock requires device credential confirmation', () async {
    final calls = mockDeviceAuth([false, true]);
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final settings = SettingsRepository(db);
    final lock = AppLockViewModel(settings, LocalAuthentication());

    final rejected = await lock.setEnabled(true);
    expect(rejected, isFalse);
    expect(lock.enabled, isFalse);
    expect(await settings.boolean(SettingsKeys.appLockEnabled), isFalse);
    expect(lock.error, contains('cancelled'));

    final accepted = await lock.setEnabled(true);
    expect(accepted, isTrue);
    expect(lock.enabled, isTrue);
    expect(lock.unlocked, isTrue);
    expect(lock.error, isNull);
    expect(await settings.boolean(SettingsKeys.appLockEnabled), isTrue);
    expect(calls, hasLength(2));
    expect(calls.first['localizedReason'], contains('Confirm to turn on'));
    expect(calls.first['biometricOnly'], isFalse);
  });

  test('lock() clears the unlocked state but keeps lock enabled', () async {
    mockDeviceAuth([]);
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final lock = AppLockViewModel(
      SettingsRepository(db),
      LocalAuthentication(),
    );
    lock.enabled = true;
    lock.unlocked = true;

    lock.lock();

    expect(lock.enabled, isTrue);
    expect(lock.unlocked, isFalse);
    expect(lock.error, isNull);
  });

  test('device auth timeout keeps the app locked and offers retry', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_localAuthChannel, (call) async {
          if (call.method == 'authenticate') return Completer<bool>().future;
          if (call.method == 'isDeviceSupported') return true;
          return null;
        });
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final lock = AppLockViewModel(
      SettingsRepository(db),
      LocalAuthentication(),
      authTimeout: const Duration(milliseconds: 20),
    );
    lock.enabled = true;
    lock.unlocked = false;

    final ok = await lock.unlockWithDeviceCredential();

    expect(ok, isFalse);
    expect(lock.unlocked, isFalse);
    expect(lock.error, contains('timed out'));
  });
}

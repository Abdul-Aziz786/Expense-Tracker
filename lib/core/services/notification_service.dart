import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/services/budget_service.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';

/// Local-only notifications. Nothing is sent to a remote service.
class NotificationService {
  NotificationService(this.settings);

  final SettingsRepository settings;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _channel = AndroidNotificationDetails(
    'expense_alerts',
    'Expense alerts',
    channelDescription: 'Budget and recurring payment reminders',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );
  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(),
  );

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    // Android 13+ requires runtime permission before any notification shows.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    _initialized = true;
  }

  Future<void> checkBudget(BudgetSnapshot snapshot, String monthLabel) async {
    if (!await settings.boolean(SettingsKeys.notificationsEnabled, true)) {
      return;
    }
    final threshold = snapshot.crossedThreshold;
    if (threshold == null) return;
    final marker = '$monthLabel:$threshold';
    final last = await settings.raw(SettingsKeys.lastBudgetNotification);
    if (last == marker) return;
    final message = snapshot.warningMessage(
      monthLabel,
      currencyCode: await settings.currency(),
    );
    if (message == null) return;
    await settings.set(SettingsKeys.lastBudgetNotification, marker);
    await _show(
      id: 100 + threshold,
      title: snapshot.isOverBudget ? 'Budget exceeded' : 'Budget alert',
      body: message,
    );
  }

  Future<void> scheduleRecurringReminder({
    required String name,
    required DateTime dueDate,
    required int id,
  }) async {
    if (!await settings.boolean(SettingsKeys.notificationsEnabled, true)) {
      return;
    }
    if (!dueDate.isAfter(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: 'Payment due tomorrow',
        body:
            '$name is scheduled for ${dueDate.toIso8601String().substring(0, 10)}',
        scheduledDate: tz.TZDateTime.from(
          dueDate.subtract(const Duration(days: 1)),
          tz.local,
        ),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      // Exact alarms may be unavailable; silently skip the reminder.
    }
  }

  Future<void> _show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }
}

import 'dart:convert';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

class AppUtils {
  static final _uuid = const Uuid();

  static String newId() => _uuid.v4();

  /// Deterministic id for records that must stay identical across devices
  /// (e.g. built-in accounts/categories re-seeded under a new cloud user).
  static String stableId(String key) => _uuid.v5(Namespace.url.value, key);

  static String monthKey(DateTime date) => DateFormat('yyyy-MM').format(date);

  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month);

  static DateTime endOfMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0, 23, 59, 59, 999);

  static DateTime addMonths(DateTime date, int months) =>
      DateTime(date.year, date.month + months, 1);

  static DateTime startOfWeek(DateTime date) {
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return startOfDay(monday);
  }

  static int daysInMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0).day;

  static Map<String, dynamic> decodeMap(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Fall through to empty metadata: a corrupt metadata blob must never
      // prevent the app from opening the local database.
    }
    return <String, dynamic>{};
  }

  static int clampInt(int value, int lower, int upper) =>
      min(max(value, lower), upper);
}

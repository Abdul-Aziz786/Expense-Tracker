import 'package:intl/intl.dart';

import 'package:expense_manager/core/constants.dart';

class AppFormatters {
  /// Amounts are stored in integer minor units (cents) everywhere.
  static String money(int cents, {String currencyCode = defaultCurrency}) =>
      NumberFormat.currency(
        locale: 'en_US',
        name: currencyCode,
        symbol: _symbol(currencyCode),
      ).format(cents / 100);

  static String compactMoney(
    int cents, {
    String currencyCode = defaultCurrency,
  }) {
    final format = NumberFormat.compactCurrency(
      locale: 'en_US',
      name: currencyCode,
      symbol: _symbol(currencyCode),
    );
    return format.format(cents / 100);
  }

  static String percent(double value) => '${value.toStringAsFixed(1)}%';

  static String date(DateTime value) => DateFormat.yMMMd().format(value);

  static String dateShort(DateTime value) => DateFormat.MMMd().format(value);

  static String dateAndTime(DateTime value) =>
      '${DateFormat.yMMMd().format(value)} • ${DateFormat.Hm().format(value)}';

  static String time(DateTime value) => DateFormat.Hm().format(value);

  static String month(DateTime value) => DateFormat.yMMMM().format(value);

  static String _symbol(String code) => switch (code) {
    'EUR' => '€',
    'GBP' => '£',
    'INR' => '₹',
    'JPY' => '¥',
    'AED' => 'د.إ',
    'SAR' => '﷼',
    'AUD' => 'A\$',
    'CAD' => 'C\$',
    // An unknown code from a restored backup is shown as-is; never imply USD.
    _ => code,
  };
}

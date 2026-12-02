import 'package:flutter/material.dart';

/// Stable icon keys so categories remain portable in backups and across cloud
/// devices without serializing Flutter `IconData` objects.
const categoryIcons = <String, IconData>{
  'restaurant': Icons.restaurant,
  'flight': Icons.flight_takeoff,
  'shopping_bag': Icons.shopping_bag,
  'receipt_long': Icons.receipt_long,
  'home': Icons.home,
  'movie': Icons.movie,
  'health_and_safety': Icons.health_and_safety,
  'school': Icons.school,
  'subscriptions': Icons.subscriptions,
  'category': Icons.category,
  'payments': Icons.payments,
  'work': Icons.work,
  'storefront': Icons.storefront,
  'trending_up': Icons.trending_up,
  'card_giftcard': Icons.card_giftcard,
  'savings': Icons.savings,
  'account_balance': Icons.account_balance,
  'credit_card': Icons.credit_card,
  'wallet': Icons.wallet,
  'local_cash': Icons.local_shipping,
};

IconData iconForName(String name) => categoryIcons[name] ?? Icons.category;

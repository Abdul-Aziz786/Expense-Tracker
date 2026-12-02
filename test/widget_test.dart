import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expense_manager/features/common/widgets/empty_state.dart';
import 'package:expense_manager/features/common/widgets/summary_card.dart';

void main() {
  testWidgets('summary card shows formatted balance', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SummaryCard(
            title: 'Total Balance',
            value: '\$1,234.56',
            icon: Icons.account_balance_wallet,
            color: Colors.blue,
            subtitle: 'All accounts',
          ),
        ),
      ),
    );

    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.text('\$1,234.56'), findsOneWidget);
    expect(find.text('All accounts'), findsOneWidget);
  });

  testWidgets('empty state shows title and message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.receipt_long,
            title: 'Nothing here',
            message: 'Add a transaction.',
          ),
        ),
      ),
    );

    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Add a transaction.'), findsOneWidget);
  });
}

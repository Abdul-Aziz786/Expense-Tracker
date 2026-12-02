import 'package:expense_manager/core/focus_utils.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_search_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression: clearing the search and then returning from a pushed route
/// (the edit form) refocused search, reopening the keyboard over the
/// bottom navigation bar. Found by the Appium CRUD spec.
void main() {
  Future<void> pumpHistory(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TransactionSearchField(value: null, onChanged: (_) {}),
                TextButton(
                  onPressed: () => pushWithoutFocus<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const Scaffold(body: Text('Edit Form')),
                    ),
                  ),
                  child: const Text('Open Editor'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool searchFocused(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  Future<void> openAndCloseEditor(WidgetTester tester) async {
    await tester.tap(find.text('Open Editor'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Form'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
  }

  testWidgets(
    'clearing search does not let it regain focus after a route pop',
    (tester) async {
      await pumpHistory(tester);
      await tester.enterText(find.byType(TextField), 'lunch');
      await tester.pump();
      expect(searchFocused(tester), isTrue);

      await tester.tap(find.byTooltip('Clear Search'));
      await tester.pump();
      expect(searchFocused(tester), isFalse);

      await openAndCloseEditor(tester);
      expect(searchFocused(tester), isFalse);
    },
  );

  testWidgets('a focused search is not refocused after opening the editor', (
    tester,
  ) async {
    await pumpHistory(tester);
    await tester.enterText(find.byType(TextField), 'lunch');
    await tester.pump();
    expect(searchFocused(tester), isTrue);

    await openAndCloseEditor(tester);
    expect(searchFocused(tester), isFalse);
  });
}

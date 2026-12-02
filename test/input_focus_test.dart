import 'package:expense_manager/core/focus_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tapping outside a text field removes focus', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TextField(onTapOutside: unfocusOnTapOutside),
              SizedBox(height: 200),
              Text('Outside'),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    final fieldFocus = FocusManager.instance.primaryFocus;
    expect(fieldFocus, isNotNull);

    await tester.tap(find.text('Outside'));
    await tester.pumpAndSettle();
    expect(
      FocusManager.instance.primaryFocus,
      isNot(same(fieldFocus)),
      reason: 'the text field should no longer own primary focus',
    );
  });
}

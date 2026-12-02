import 'package:expense_manager/features/splash/lottie_splash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Lottie splash is centred and reveals the app when complete', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LottieSplash(
          duration: Duration(milliseconds: 600),
          child: Text('Dashboard'),
        ),
      ),
    );
    await tester.pump();

    final animation = find.byKey(const Key('splash-animation'));
    expect(animation, findsOneWidget);
    final viewSize = tester.view.physicalSize / tester.view.devicePixelRatio;
    final center = tester.getCenter(animation);
    expect(center.dx, closeTo(viewSize.width / 2, 1.0));
    expect(center.dy, closeTo(viewSize.height / 2, 1.0));

    await tester.pump(const Duration(milliseconds: 700));

    expect(animation, findsNothing);
    expect(find.text('Dashboard'), findsOneWidget);
  });
}

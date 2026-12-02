import 'package:expense_manager/features/auth/auth_dialogs.dart';
import 'package:expense_manager/features/common/widgets/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host({required Future<void> Function() onOpen, ThemeData? theme}) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: onOpen,
          child: const Text('Open dialog'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('primary and secondary actions share one aligned row', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      _host(
        onOpen: () async {
          result = await showAppDialog<bool>(
            context: tester.element(find.byType(ElevatedButton)),
            builder: (context) => AppAlertDialog(
              icon: Icons.edit_outlined,
              title: 'Food Monthly Budget',
              content: const Text('Enter an amount for this category.'),
              cancelLabel: 'Cancel',
              confirmLabel: 'Save',
              onCancel: () => Navigator.of(context).pop(false),
              onConfirm: () => Navigator.of(context).pop(true),
            ),
          );
        },
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Food Monthly Budget'), findsOneWidget);
    final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
    final save = find.widgetWithText(FilledButton, 'Save');
    expect(cancel, findsOneWidget);
    expect(save, findsOneWidget);

    final cancelCenter = tester.getCenter(cancel);
    final saveCenter = tester.getCenter(save);
    expect(saveCenter.dx, greaterThan(cancelCenter.dx));
    expect((saveCenter.dy - cancelCenter.dy).abs(), lessThan(2));
    expect(tester.getSize(cancel).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(save).height, greaterThanOrEqualTo(48));

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('long labels wrap without overflow at large text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(() => tester.platformDispatcher.textScaleFactorTestValue = 0.0);

    bool? result;
    await tester.pumpWidget(
      _host(
        onOpen: () async {
          result = await showAppDialog<bool>(
            context: tester.element(find.byType(ElevatedButton)),
            builder: (context) => AppAlertDialog(
              icon: Icons.smartphone_outlined,
              title: 'Continue as Guest?',
              content: const Text(
                'Everything is saved only on this device and works offline.',
              ),
              cancelLabel: 'Cancel',
              confirmLabel: 'Yes, Continue as Guest',
              onCancel: () => Navigator.of(context).pop(false),
              onConfirm: () => Navigator.of(context).pop(true),
            ),
          );
        },
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, 'Yes, Continue as Guest');
    expect(confirm, findsOneWidget);

    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('danger tone uses the error action colour in dark theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
        onOpen: () => showAppDialog<bool>(
          context: tester.element(find.byType(ElevatedButton)),
          builder: (context) => AppAlertDialog(
            icon: Icons.delete_outline,
            tone: AppDialogTone.danger,
            destructive: true,
            title: 'Delete Transaction?',
            content: const Text('This cannot be undone.'),
            cancelLabel: 'Cancel',
            confirmLabel: 'Delete',
            onCancel: () => Navigator.of(context).pop(false),
            onConfirm: () => Navigator.of(context).pop(true),
          ),
        ),
      ),
    );

    expect(find.byType(Dialog), findsNothing);
    // The tap pushes a modal route, so the post-tap hit test sees the dialog.
    await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final colors = Theme.of(tester.element(find.byType(Dialog))).colorScheme;
    final delete = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Delete'),
    );
    expect(
      delete.style?.backgroundColor?.resolve(<WidgetState>{}),
      colors.error,
    );
  });

  testWidgets('long content scrolls while actions stay visible in landscape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(() => tester.platformDispatcher.textScaleFactorTestValue = 0.0);

    await tester.pumpWidget(
      _host(
        onOpen: () => showAppDialog<bool>(
          context: tester.element(find.byType(ElevatedButton)),
          builder: (context) => AppAlertDialog(
            icon: Icons.warning_amber_rounded,
            tone: AppDialogTone.danger,
            destructive: true,
            title: 'Sign In With Guest Data',
            content: const Text(
              'Guest transactions are local only and are never uploaded '
              'automatically. After sign-in you can sync them to this account '
              'or keep them on this device until you sign out.',
            ),
            cancelLabel: 'Cancel',
            confirmLabel: 'Sign In',
            onCancel: () => Navigator.of(context).pop(false),
            onConfirm: () => Navigator.of(context).pop(true),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
    final confirm = find.widgetWithText(FilledButton, 'Sign In');
    expect(cancel, findsOneWidget);
    expect(confirm, findsOneWidget);
    expect(tester.getRect(cancel).bottom, lessThanOrEqualTo(360));
    expect(tester.getRect(confirm).bottom, lessThanOrEqualTo(360));

    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('post sign-in sync prompt reports the explicit choice', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      _host(
        onOpen: () async {
          result = await showPostSignInSyncDialog(
            tester.element(find.byType(ElevatedButton)),
          );
        },
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Sync Guest Data?'), findsOneWidget);
    expect(find.text('Not Now'), findsOneWidget);
    expect(find.text('Sync Now'), findsOneWidget);

    await tester.tap(find.text('Not Now'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(find.byType(Dialog), findsNothing);

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync Now'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });
}

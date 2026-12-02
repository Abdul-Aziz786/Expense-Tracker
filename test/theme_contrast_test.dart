import 'package:expense_manager/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme contrast', () {
    test('light theme gives every text style an explicit dark colour', () {
      final light = AppTheme.light();
      final styles = <TextStyle?>[
        light.textTheme.displayLarge,
        light.textTheme.headlineLarge,
        light.textTheme.titleLarge,
        light.textTheme.titleMedium,
        light.textTheme.bodyLarge,
        light.textTheme.bodyMedium,
        light.textTheme.labelLarge,
        light.textTheme.labelSmall,
        light.appBarTheme.titleTextStyle,
        light.chipTheme.labelStyle,
        light.listTileTheme.titleTextStyle,
        light.listTileTheme.subtitleTextStyle,
        light.dialogTheme.titleTextStyle,
        light.dialogTheme.contentTextStyle,
        light.primaryTextTheme.bodyMedium,
      ];
      for (final style in styles) {
        expect(style?.color, isNotNull, reason: 'style must not inherit white');
        expect(
          style!.color!.computeLuminance(),
          lessThan(0.45),
          reason: 'light theme text must stay dark: ${style.color}',
        );
      }
    });

    test('dark theme gives every text style an explicit light colour', () {
      final dark = AppTheme.dark();
      final styles = <TextStyle?>[
        dark.textTheme.titleLarge,
        dark.textTheme.bodyLarge,
        dark.textTheme.bodyMedium,
        dark.textTheme.labelLarge,
        dark.appBarTheme.titleTextStyle,
        dark.chipTheme.labelStyle,
        dark.listTileTheme.titleTextStyle,
        dark.listTileTheme.subtitleTextStyle,
      ];
      for (final style in styles) {
        expect(style?.color, isNotNull);
        expect(
          style!.color!.computeLuminance(),
          greaterThan(0.35),
          reason: 'dark theme text must stay light: ${style.color}',
        );
      }
    });
  });
}

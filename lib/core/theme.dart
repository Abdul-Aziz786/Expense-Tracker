import 'package:flutter/material.dart';

/// 0 = system, 1 = light, 2 = dark. Stored as an integer in local settings.
enum ThemeModePreference { system, light, dark }

extension ThemeModePreferenceX on ThemeModePreference {
  int get wireValue => index;
  String get label => switch (this) {
    ThemeModePreference.system => 'System Default',
    ThemeModePreference.light => 'Light',
    ThemeModePreference.dark => 'Dark',
  };
  IconData get icon => switch (this) {
    ThemeModePreference.system => Icons.brightness_auto,
    ThemeModePreference.light => Icons.light_mode_outlined,
    ThemeModePreference.dark => Icons.dark_mode_outlined,
  };

  static ThemeModePreference fromWire(int value) =>
      ThemeModePreference.values[value.clamp(0, 2)];

  ThemeMode get themeMode => switch (this) {
    ThemeModePreference.system => ThemeMode.system,
    ThemeModePreference.light => ThemeMode.light,
    ThemeModePreference.dark => ThemeMode.dark,
  };
}

class AppTheme {
  static const seed = Color(0xFF4F46E5);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surfaceTint: seed,
    );
    final isDark = brightness == Brightness.dark;
    final onSurface = colors.onSurface;
    final onSurfaceVariant = colors.onSurfaceVariant;
    final typography = isDark
        ? Typography.material2021().white
        : Typography.material2021().black;
    // Give every style an explicit, brightness-correct colour. Styles with a
    // null colour can otherwise inherit white from a button/tooltip text theme
    // and disappear on Light surfaces.
    final textTheme = typography
        .copyWith(
          titleLarge: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
          titleMedium: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
          labelLarge: const TextStyle(fontWeight: FontWeight.w700),
        )
        .apply(bodyColor: onSurface, displayColor: onSurface);
    final softOutline = colors.outlineVariant.withValues(alpha: 0.4);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surfaceContainerLow,
      canvasColor: colors.surfaceContainerLowest,
      textTheme: textTheme,
      primaryTextTheme: textTheme.apply(bodyColor: onSurface),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        // Raised header card with rounded bottom corners over the tinted page.
        elevation: 4,
        scrolledUnderElevation: 4,
        shadowColor: colors.shadow.withValues(alpha: isDark ? 0.6 : 0.14),
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        iconTheme: IconThemeData(color: colors.primary),
        actionsIconTheme: IconThemeData(color: colors.primary),
        foregroundColor: colors.onSurface,
        toolbarHeight: 64,
        titleSpacing: 20,
        actionsPadding: const EdgeInsets.only(right: 8),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colors.onSurface,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        elevation: 0,
        backgroundColor: colors.surfaceContainerLow,
        indicatorColor: colors.primaryContainer,
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        color: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shadowColor: colors.shadow.withValues(alpha: isDark ? 0.5 : 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: softOutline),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        iconColor: colors.primary,
        titleTextStyle: textTheme.titleSmall?.copyWith(
          color: colors.onSurface,
          fontWeight: FontWeight.w700,
        ),
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: softOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        filled: true,
        fillColor: colors.surfaceContainerLowest,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: softOutline),
        labelStyle: textTheme.labelLarge?.copyWith(
          color: onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: colors.onPrimary,
          backgroundColor: colors.primary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: colors.primary),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colors.primary),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: onSurfaceVariant),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dividerTheme: DividerThemeData(
        color: softOutline,
        space: 1,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerHigh,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: onSurface),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainerLow,
        modalBackgroundColor: colors.surfaceContainerLow,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.inverseSurface,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: colors.onInverseSurface,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.primaryContainer,
        selectionHandleColor: colors.primary,
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Builds the light and dark Material 3 themes from Kingside tokens.
abstract final class AppTheme {
  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        background: KColors.graphite,
        surface: KColors.charcoal,
        surfaceRaised: KColors.charcoalRaised,
        border: KColors.charcoalBorder,
        ink: KColors.inkLight,
        inkMuted: KColors.inkMutedLight,
      );

  static ThemeData light() => _build(
        brightness: Brightness.light,
        background: KColors.paper,
        surface: KColors.paperRaised,
        surfaceRaised: KColors.paperSunken,
        border: KColors.paperBorder,
        ink: KColors.inkDark,
        inkMuted: KColors.inkMutedDark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color surfaceRaised,
    required Color border,
    required Color ink,
    required Color inkMuted,
  }) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? KColors.gold : KColors.goldDeep,
      onPrimary: isDark ? KColors.onGold : Colors.white,
      primaryContainer: isDark ? const Color(0xFF2A241A) : const Color(0xFFF1E6D2),
      onPrimaryContainer: isDark ? KColors.goldLight : const Color(0xFF5A4322),
      secondary: KColors.emerald,
      onSecondary: Colors.white,
      error: KColors.danger,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: inkMuted,
      surfaceContainerLowest: background,
      surfaceContainerLow: background,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceRaised,
      surfaceContainerHighest: surfaceRaised,
      outline: border,
      outlineVariant: border,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness, fontFamily: 'Outfit');
    final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.1),
        bodySmall: text.bodySmall?.copyWith(color: inkMuted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KRadius.lg),
          side: BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KRadius.md)),
          textStyle: text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          foregroundColor: ink,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KRadius.md)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KRadius.md)),
          side: BorderSide(color: border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KRadius.xl)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(KRadius.xl)),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF101114) : surface,
        indicatorColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 26,
            color: s.contains(WidgetState.selected) ? (isDark ? KColors.goldLight : KColors.goldInk) : inkMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: s.contains(WidgetState.selected) ? (isDark ? KColors.goldLight : KColors.goldInk) : inkMuted,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: inkMuted,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KRadius.md)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(KRadius.md)),
      ),
    );
  }
}

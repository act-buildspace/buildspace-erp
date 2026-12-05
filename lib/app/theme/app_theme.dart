import 'package:flutter/material.dart';

import 'brand_colors.dart';

/// Soft, flat, professional theme. No gradients.
/// The Inter font is picked up once the font files are bundled
/// (see pubspec). Until then the platform default font is used.
class AppTheme {
  const AppTheme._();

  static const _fontFamily = 'Inter';
  static const _radius = 8.0;
  static const cardRadius = 12.0;

  static ThemeData light() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: BrandColors.amber,
          brightness: Brightness.light,
        ).copyWith(
          primary: BrandColors.amber,
          onPrimary: BrandColors.ink,
          secondary: BrandColors.inkSoft,
          onSecondary: Colors.white,
          surface: BrandColors.surface,
          onSurface: BrandColors.inkSoft,
          outline: BrandColors.border,
          outlineVariant: BrandColors.border,
          onSurfaceVariant: BrandColors.textSecondary,
          surfaceTint: Colors.transparent,
          // Neutral surfaces. The amber seed otherwise tints sheets, menus
          // and dialogs peach.
          surfaceContainerLowest: BrandColors.surface,
          surfaceContainerLow: BrandColors.surface,
          surfaceContainer: BrandColors.paperDeep,
          surfaceContainerHigh: BrandColors.paperDeep,
          surfaceContainerHighest: BrandColors.border,
          error: BrandColors.dangerText,
        );
    return _build(scheme, BrandColors.paper);
  }

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: BrandColors.amber,
          brightness: Brightness.dark,
        ).copyWith(
          primary: BrandColors.amber,
          onPrimary: BrandColors.ink,
          surface: const Color(0xFF1B1F29),
          onSurface: const Color(0xFFE8E9EC),
          outline: const Color(0xFF2A2F3B),
          outlineVariant: const Color(0xFF2A2F3B),
          onSurfaceVariant: const Color(0xFFA3A8B3),
          surfaceTint: Colors.transparent,
        );
    return _build(scheme, BrandColors.inkPanel);
  }

  static ThemeData _build(ColorScheme scheme, Color background) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_radius),
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: _fontFamily,
      scaffoldBackgroundColor: background,
    );
    const tabular = [FontFeature.tabularFigures()];
    return base.copyWith(
      visualDensity: VisualDensity.standard,
      hintColor: scheme.onSurfaceVariant,
      textTheme: base.textTheme
          .copyWith(
            headlineSmall: const TextStyle(
              fontSize: 28,
              height: 34 / 28,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.28,
            ),
            titleLarge: const TextStyle(
              fontSize: 20,
              height: 26 / 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
            titleMedium: const TextStyle(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w600,
            ),
            bodyMedium: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              fontFeatures: tabular,
            ),
            labelLarge: const TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w500,
            ),
            labelSmall: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w500,
            ),
          )
          .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
      focusColor: BrandColors.amber.withValues(alpha: 0.35),
      hoverColor: scheme.onSurface.withValues(alpha: 0.05),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: BrandColors.amber,
          foregroundColor: BrandColors.ink,
          elevation: 0,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: shape,
          // Amber on white fails contrast; use the dark amber in light mode.
          foregroundColor: scheme.brightness == Brightness.dark
              ? BrandColors.amber
              : BrandColors.amberText,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: const BorderSide(color: BrandColors.amber, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: BrandColors.amber,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(
          base.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w500),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? BrandColors.ink
                : scheme.onSurface,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: scheme.onSurface,
      ),
    );
  }
}

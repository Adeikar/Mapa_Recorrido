import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF1E2538);
  static const Color staffAccent = Color(0xFF34D399);
  static const Color staffCanvasLight = Color(0xFFF3F6FA);
  static const Color staffCanvasDark = Color(0xFF111827);
  static const Color staffSurfaceDark = Color(0xFF1F2937);
  static const Color staffBorderLight = Color(0xFFE2E8F0);
  static const Color backgroundLight = Color.fromARGB(255, 63, 63, 63);
  static const Color surfaceLight = Colors.white;

  static const Color backgroundDark = Color(0xFF0F1B15);
  static const Color surfaceDark = Color(0xFF182828);
  static const Color cardDark = Color(0xFF1E3228);
  static const Color accentLime = Color(0xFF1E2538);
}

class AppTheme {
  static ThemeData staffTheme(ThemeData base) {
    final isLight = base.brightness == Brightness.light;
    final surface = isLight ? Colors.white : AppColors.staffSurfaceDark;
    final border = isLight
        ? AppColors.staffBorderLight
        : const Color(0xFF374151);
    final foreground = isLight
        ? const Color(0xFF172033)
        : const Color(0xFFE5E7EB);
    final selectedNavigationColor = isLight
        ? AppColors.primary
        : AppColors.staffAccent;

    return base.copyWith(
      scaffoldBackgroundColor: isLight
          ? AppColors.staffCanvasLight
          : AppColors.staffCanvasDark,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.staffAccent,
        onPrimary: AppColors.primary,
        secondary: AppColors.staffAccent,
        surface: surface,
        onSurface: foreground,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: isLight ? 1 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        indicatorColor: AppColors.staffAccent.withValues(alpha: 0.18),
        selectedIconTheme: IconThemeData(color: selectedNavigationColor),
        selectedLabelTextStyle: const TextStyle(
          fontWeight: FontWeight.w600,
        ).copyWith(color: selectedNavigationColor),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: surface,
        indicatorColor: AppColors.staffAccent.withValues(alpha: 0.18),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.staffAccent,
            width: 1.5,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.staffAccent,
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.backgroundLight,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        brightness: Brightness.light,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color.fromARGB(255, 15, 22, 27),
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
        surface: AppColors.surfaceDark,
      ),
      cardTheme: CardThemeData(
        color: const Color.fromARGB(255, 30, 37, 56),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

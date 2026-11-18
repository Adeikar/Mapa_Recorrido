import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF123629);
  static const Color staffAccent = Color(0xFF34D399);
  static const Color publicGreen = Color(0xFF059669);
  static const Color publicAccent = Color(0xFF34D399);
  static const Color publicCanvasLight = Color(0xFFF1F5F2);
  static const Color publicSurfaceLight = Colors.white;
  static const Color publicTextLight = Color(0xFF17251D);
  static const Color publicMutedLight = Color(0xFF6B7A70);
  static const Color publicBorderLight = Color(0xFFE2E8E4);
  static const Color publicCanvasDark = Color(0xFF101713);
  static const Color publicSurfaceDark = Color(0xFF17231D);
  static const Color publicTextDark = Color(0xFFE7F0EA);
  static const Color publicMutedDark = Color(0xFFA5B5AA);
  static const Color staffCanvasLight = Color(0xFFF3F6FA);
  static const Color staffCanvasDark = publicCanvasDark;
  static const Color staffSurfaceDark = Color(0xFF1E3228);
  static const Color staffBorderLight = Color(0xFFE2E8F0);
  static const Color backgroundLight = publicCanvasLight;
  static const Color surfaceLight = Colors.white;

  static const Color backgroundDark = publicCanvasDark;
  static const Color surfaceDark = publicSurfaceDark;
  static const Color cardDark = Color(0xFF1E3228);
  static const Color accentLime = publicAccent;
}

class AppTheme {
  static ThemeData staffTheme(ThemeData base) {
    final isLight = base.brightness == Brightness.light;
    final surface = isLight ? Colors.white : AppColors.staffSurfaceDark;
    final border = isLight
        ? AppColors.staffBorderLight
        : const Color(0xFF31513D);
    final foreground = isLight
        ? const Color(0xFF172033)
        : const Color(0xFFE5E7EB);
    final selectedNavigationColor = isLight
        ? AppColors.publicGreen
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
        seedColor: AppColors.publicGreen,
        primary: AppColors.publicGreen,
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
      scaffoldBackgroundColor: AppColors.publicCanvasDark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.publicGreen,
        brightness: Brightness.dark,
        surface: AppColors.publicSurfaceDark,
      ),
      cardTheme: CardThemeData(
        color: AppColors.publicSurfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

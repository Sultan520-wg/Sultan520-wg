import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF121214);
  static const surface = Color(0xFF1E1E22);
  static const surfaceRaised = Color(0xFF28282D);
  static const line = Color(0xFF36363C);
  static const muted = Color(0xFFA5A5AE);
  static const gold = Color(0xFFE5A93C);
  static const softTeal = Color(0xFF4DB6AC);
  static const success = Color(0xFF3C674D);
  static const coral = Color(0xFFE88D7A);

  // Kept for the existing screens and widgets while they use the shared theme.
  static const lime = gold;
  static const teal = Color(0xFFC6AE7A);
}

enum AppAccent { gold, teal }

extension AppAccentColor on AppAccent {
  Color get color =>
      this == AppAccent.gold ? AppColors.gold : AppColors.softTeal;
  Color get alternate =>
      this == AppAccent.gold ? AppColors.softTeal : AppColors.gold;
}

abstract final class AppTheme {
  static ThemeData dark({AppAccent accent = AppAccent.gold}) {
    final base = ThemeData.dark(useMaterial3: true);
    final primary = accent.color;
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.dark(
        primary: primary,
        onPrimary: AppColors.background,
        secondary: accent.alternate,
        surface: AppColors.surface,
        onSurface: Colors.white,
        error: AppColors.coral,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: const TextStyle(color: AppColors.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.surfaceRaised,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.background,
        indicatorColor: AppColors.surfaceRaised,
        selectedIconTheme: IconThemeData(color: primary),
        selectedLabelTextStyle: TextStyle(
          color: primary,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: const TextStyle(color: AppColors.muted),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.success
                : AppColors.surfaceRaised),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: const BorderSide(color: AppColors.muted),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceRaised,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

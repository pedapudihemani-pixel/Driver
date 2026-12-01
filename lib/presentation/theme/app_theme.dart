import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color appBarBg = Color(0xFF0F766E);
  static const Color navyDark = Color(0xFF0B2530);
  static const Color navySurface = Color(0xFF103A46);
  static const Color tealPrimary = Color(0xFF0D9488);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color cyan = Color(0xFF06B6D4);

  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color slateMuted = Color(0xFF64748B);
  static const Color borderLight = Color(0xFFE5ECF2);
  static const Color scaffoldBg = Color(0xFFF6F8FA);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardShadow = Color(0x0A0F172A);

  static const Color amber = Color(0xFFD97706);
  static const Color rose = Color(0xFFDC2626);
}

class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'PlusJakartaSans';

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.tealPrimary,
        primary: AppColors.tealPrimary,
        secondary: AppColors.emerald,
        surface: AppColors.cardBg,
        error: AppColors.rose,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.scaffoldBg,
    );

    final textTheme = base.textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: AppColors.inkPrimary,
      displayColor: AppColors.inkPrimary,
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.appBarBg,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.borderLight),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderLight,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navyDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}

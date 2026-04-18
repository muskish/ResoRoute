import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF0B0C10);
  static const surface    = Color(0xFF1F2833);
  static const primary    = Color(0xFF00FF41); // Available / CTA
  static const secondary  = Color(0xFF64FFDA); // Info
  static const critical   = Color(0xFFFF2A2A); // Alert
  static const warning    = Color(0xFFFFD700); // En route
  static const textPrimary   = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF8899A6);
}

class AppTheme {
  static ThemeData get dark => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      background: AppColors.background,
      surface:    AppColors.surface,
      primary:    AppColors.primary,
      secondary:  AppColors.secondary,
      error:      AppColors.critical,
    ),
    fontFamily: 'Inter',
    useMaterial3: true,
    cardTheme: const CardTheme(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
    ),
  );
}

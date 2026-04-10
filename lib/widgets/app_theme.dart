import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppColors {
  static const Color background   = Color(0xFFF9F6F1);
  static const Color surface      = Color(0xFFFFFFFF);
  static const Color surfaceWarm  = Color(0xFFF2EDE4);
  static const Color surfaceDim   = Color(0xFFEDE8DE);
  static const Color ink          = Color(0xFF16100A);
  static const Color inkMid       = Color(0xFF2E2118);
  static const Color inkLight     = Color(0xFF5C4A36);
  static const Color accent       = Color(0xFFBF5B2E);
  static const Color accentLight  = Color(0xFFF3E4D8);
  static const Color accentGlow   = Color(0xFFFFEDE3);
  static const Color primary      = Color(0xFFBF5B2E);
  static const Color primaryDark  = Color(0xFF9A4420);
  static const Color success      = Color(0xFF3D7A52);
  static const Color warning      = Color(0xFF9E7B1A);
  static const Color danger       = Color(0xFFB83232);
  static const Color textPrimary  = Color(0xFF16100A);
  static const Color textSecondary= Color(0xFF6B5040);
  static const Color textMuted    = Color(0xFF9E876E);
  static const Color border       = Color(0xFFE5DDD3);
  static const Color borderDark   = Color(0xFFCFC2B0);
  static const Color lavender     = Color(0xFFECE8F4);
  static const Color mint         = Color(0xFFE2EFE8);
  static const Color butter       = Color(0xFFFAF2DA);
  static const Color peach        = Color(0xFFFAEBE0);
  static const Color rose         = Color(0xFFF5E6E6);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.light,
      surface: AppColors.surface,
    ),
    fontFamily: 'Georgia',
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'Georgia',
        color: AppColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      iconTheme: IconThemeData(color: AppColors.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(
        fontFamily: 'Georgia',
        color: AppColors.textMuted,
        fontSize: 14,
        fontStyle: FontStyle.italic,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.background,
        elevation: 0,
        textStyle: const TextStyle(
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w700,
          fontSize: 14,
          letterSpacing: 0.3,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        textStyle: const TextStyle(fontFamily: 'Georgia', fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(fontFamily: 'Georgia', color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.ink,
      unselectedLabelColor: AppColors.textMuted,
      indicatorColor: AppColors.accent,
      dividerColor: AppColors.border,
      labelStyle: TextStyle(fontFamily: 'Georgia', fontWeight: FontWeight.w700, fontSize: 13),
      unselectedLabelStyle: TextStyle(fontFamily: 'Georgia', fontSize: 13),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 0.5, space: 0),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceWarm,
      labelStyle: const TextStyle(fontFamily: 'Georgia', color: AppColors.inkLight, fontSize: 12),
      side: const BorderSide(color: AppColors.border, width: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
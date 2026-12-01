import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  static TextStyle monoAmount({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.monzoTextPrimary,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabularNums,
      letterSpacing: -0.3,
    );
  }

  static ThemeData get lightTheme {
    const colorScheme = ColorScheme.light(
      primary: AppColors.copilotBlue,
      onPrimary: Colors.white,
      primaryContainer: AppColors.copilotBlueSoft,
      onPrimaryContainer: AppColors.copilotBlueTop,
      secondary: AppColors.copilotBlueTop,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.monzoCoralPillLight,
      onSecondaryContainer: AppColors.monzoExpenseRed,
      tertiary: AppColors.monzoNavy,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.monzoElevated,
      onTertiaryContainer: AppColors.monzoTextPrimary,
      surface: AppColors.monzoSurface,
      onSurface: AppColors.monzoTextPrimary,
      surfaceVariant: AppColors.monzoElevated,
      onSurfaceVariant: AppColors.monzoTextSecondary,
      background: AppColors.monzoBackground,
      onBackground: AppColors.monzoTextPrimary,
      outline: AppColors.monzoBorder,
      outlineVariant: AppColors.monzoCardBorder,
      error: AppColors.monzoExpenseRed,
    );

    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: AppColors.monzoTextPrimary,
      displayColor: AppColors.monzoTextPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.monzoBackground,
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.monzoBackground,
        foregroundColor: AppColors.monzoTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.monzoTextPrimary,
        ),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: AppColors.monzoBackground,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
      ),
      cardTheme: CardTheme(
        color: AppColors.monzoSurface,
        elevation: 0,
        shape: AppColors.squircle(
          24,
          side: const BorderSide(color: AppColors.monzoBorder, width: 0.7),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.monzoBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.monzoBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.monzoBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.copilotBlue, width: 1.4),
        ),
      ),
    );
  }
}

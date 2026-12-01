import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    const colorScheme = ColorScheme.light(
      primary: AppColors.monzoTeal,
      onPrimary: Colors.white,
      primaryContainer: AppColors.monzoTealLight,
      onPrimaryContainer: AppColors.monzoTealDark,
      secondary: AppColors.monzoCoral,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.monzoCoralPillLight,
      onSecondaryContainer: AppColors.monzoCoralDark,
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

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.monzoBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.monzoBackground,
        foregroundColor: AppColors.monzoTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: AppColors.monzoBackground,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
      ),
      cardTheme: CardTheme(
        color: AppColors.monzoSurface,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.monzoBorder, width: 1),
        ),
      ),
    );
  }
}

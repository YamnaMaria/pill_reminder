import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';
import 'theme/index.dart';

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.canvas,
        colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary, brightness: Brightness.light),
        fontFamily: 'sans-serif',
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.canvas,
          foregroundColor: AppColors.ink,
          elevation: 0,
          surfaceTintColor: AppColors.transparent,
        ),
        cardTheme: const CardThemeData(
            color: AppColors.surface,
            elevation: 0,
            surfaceTintColor: AppColors.transparent),
        textTheme: const TextTheme(
          headlineLarge: AppTypography.display,
          headlineMedium: AppTypography.headline,
          titleLarge: AppTypography.title,
          titleMedium: AppTypography.subtitle,
          bodyLarge: AppTypography.body,
          bodyMedium: AppTypography.bodySmall,
        ),
      );
}

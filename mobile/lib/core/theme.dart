import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF10141D);
  static const surface = Color(0xFF1B2230);
  static const surfaceHigh = Color(0xFF242D3F);
  static const accent = Color(0xFFFF8A32);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFB4BCCB);
  static const star = Color(0xFFFFC83D);
  static const ensino = Color(0xFF4FC3F7);
  static const pesquisa = Color(0xFF9CCC65);
  static const extensao = Color(0xFFBA68C8);
  static const warning = Color(0xFFFFB74D);
  static const error = Color(0xFFEF5350);

  static Color forDimension(String d) => switch (d) {
        'ensino' => ensino,
        'pesquisa' => pesquisa,
        'extensao' => extensao,
        _ => accent,
      };
}

const dimensionLabels = {
  'geral': 'Geral',
  'ensino': 'Ensino',
  'pesquisa': 'Pesquisa',
  'extensao': 'Extensão',
};

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.accent,
    onPrimary: const Color(0xFF1A0E00),
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    surfaceContainerHighest: AppColors.surfaceHigh,
    error: AppColors.error,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.accent.withValues(alpha: 0.2),
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.accent.withValues(alpha: 0.25),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
    dividerColor: AppColors.surfaceHigh,
  );
}

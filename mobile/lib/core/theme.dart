import 'package:flutter/material.dart';

/// Paleta baseada no Manual de Identidade Visual da UFRN (Azul 01 #164194, Azul 02 #0095DB;
/// verde e terracota do brasão). Projeto acadêmico, sem vínculo oficial com a universidade.
class AppColors {
  static const blue1 = Color(0xFF164194); // Azul 01
  static const blue2 = Color(0xFF0095DB); // Azul 02
  static const background = Color(0xFFF4F6FA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceHigh = Color(0xFFE9EEF5); // trilhas, fundos discretos
  static const border = Color(0xFFDDE3EC);
  static const accent = blue1;
  static const textPrimary = Color(0xFF101828);
  static const textSecondary = Color(0xFF5B6577);
  static const star = Color(0xFFF5B301);
  static const ensino = blue2;
  static const pesquisa = Color(0xFF118938); // Verde 03 do brasão
  static const extensao = Color(0xFFA8563C); // Vermelho 01 do brasão
  static const warning = Color(0xFFB26A00);
  static const error = Color(0xFFC62828);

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
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.blue1, brightness: Brightness.light).copyWith(
    primary: AppColors.blue1,
    onPrimary: Colors.white,
    secondary: AppColors.blue2,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    surfaceContainerHighest: AppColors.surfaceHigh,
    outline: AppColors.border,
    error: AppColors.error,
  );
  const radius = 14.0;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkSparkle.splashFactory,
    textTheme: Typography.material2021().black.apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: AppColors.blue1.withValues(alpha: 0.10),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? AppColors.blue1 : AppColors.textSecondary)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? AppColors.blue1 : AppColors.textSecondary)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.blue1,
      checkmarkColor: Colors.white,
      showCheckmark: false,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      secondaryLabelStyle: const TextStyle(fontSize: 13, color: Colors.white),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.blue1, width: 1.5)),
      hintStyle: const TextStyle(color: AppColors.textSecondary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue1,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.blue1.withValues(alpha: 0.10),
        selectedForegroundColor: AppColors.blue1,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.blue1),
    dividerColor: AppColors.border,
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
  );
}

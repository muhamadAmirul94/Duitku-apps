import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Extra colours that are not part of Material's [ColorScheme].
@immutable
class FinancePalette extends ThemeExtension<FinancePalette> {
  const FinancePalette({
    required this.income,
    required this.expense,
    required this.warning,
    required this.cardGradient,
    required this.subtleText,
    required this.chartGrid,
  });

  final Color income;
  final Color expense;
  final Color warning;
  final Gradient cardGradient;
  final Color subtleText;
  final Color chartGrid;

  @override
  FinancePalette copyWith({
    Color? income,
    Color? expense,
    Color? warning,
    Gradient? cardGradient,
    Color? subtleText,
    Color? chartGrid,
  }) => FinancePalette(
    income: income ?? this.income,
    expense: expense ?? this.expense,
    warning: warning ?? this.warning,
    cardGradient: cardGradient ?? this.cardGradient,
    subtleText: subtleText ?? this.subtleText,
    chartGrid: chartGrid ?? this.chartGrid,
  );

  @override
  FinancePalette lerp(FinancePalette? other, double t) {
    if (other == null) return this;
    return FinancePalette(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      cardGradient: Gradient.lerp(cardGradient, other.cardGradient, t)!,
      subtleText: Color.lerp(subtleText, other.subtleText, t)!,
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
    );
  }
}

extension FinancePaletteX on BuildContext {
  FinancePalette get finance => Theme.of(this).extension<FinancePalette>()!;
}

abstract final class AppTheme {
  static const fontFamily = 'PlusJakartaSans';

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.emerald500, brightness: Brightness.light)
        .copyWith(
          primary: AppColors.emerald600,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFD1FAE5),
          onPrimaryContainer: AppColors.emerald700,
          secondary: AppColors.navy700,
          onSecondary: Colors.white,
          surface: AppColors.lightSurface,
          onSurface: AppColors.navy900,
          onSurfaceVariant: const Color(0xFF52627A),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFF8FAFC),
          surfaceContainer: const Color(0xFFF1F5F9),
          surfaceContainerHigh: const Color(0xFFE9EEF5),
          outline: const Color(0xFFCBD5E1),
          outlineVariant: AppColors.lightOutline,
          error: AppColors.expenseLight,
        );
    return _build(
      scheme,
      background: AppColors.lightBackground,
      palette: const FinancePalette(
        income: AppColors.emerald600,
        expense: AppColors.expenseLight,
        warning: Color(0xFFD97706),
        cardGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy700, AppColors.navy900],
        ),
        subtleText: Color(0xFF64748B),
        chartGrid: Color(0xFFE2E8F0),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.emerald500, brightness: Brightness.dark)
        .copyWith(
          primary: AppColors.emerald400,
          onPrimary: AppColors.navy950,
          primaryContainer: const Color(0xFF064E3B),
          onPrimaryContainer: AppColors.emerald300,
          secondary: AppColors.navy200,
          onSecondary: AppColors.navy900,
          surface: AppColors.darkSurface,
          onSurface: const Color(0xFFE8EEF7),
          onSurfaceVariant: const Color(0xFF9AA9C0),
          surfaceContainerLowest: AppColors.darkBackground,
          surfaceContainerLow: const Color(0xFF0B1829),
          surfaceContainer: AppColors.darkSurfaceHigh,
          surfaceContainerHigh: const Color(0xFF1A2F4E),
          outline: const Color(0xFF2C4569),
          outlineVariant: AppColors.darkOutline,
          error: AppColors.expense,
        );
    return _build(
      scheme,
      background: AppColors.darkBackground,
      palette: const FinancePalette(
        income: AppColors.emerald400,
        expense: Color(0xFFFB7185),
        warning: AppColors.warning,
        cardGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F766E), AppColors.navy800],
        ),
        subtleText: Color(0xFF8193AD),
        chartGrid: Color(0xFF1C3150),
      ),
    );
  }

  static ThemeData _build(ColorScheme scheme, {required Color background, required FinancePalette palette}) {
    final isDark = scheme.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
    );
    final text = base.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    final rounded16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

    return base.copyWith(
      extensions: [palette],
      textTheme: text.copyWith(
        displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1),
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: rounded16,
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: rounded16,
          side: BorderSide(color: scheme.outline),
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurfaceHigh : const Color(0xFFF1F5F9),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600),
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded16,
        backgroundColor: isDark ? AppColors.darkSurfaceHigh : AppColors.navy900,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}

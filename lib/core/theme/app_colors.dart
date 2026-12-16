import 'package:material_ui/material_ui.dart';

/// MyBudgetly brand palette: dark navy and emerald green.
abstract final class AppColors {
  // Navy
  static const navy950 = Color(0xFF060E1A);
  static const navy900 = Color(0xFF0A1628);
  static const navy800 = Color(0xFF0F1F38);
  static const navy700 = Color(0xFF162B4A);
  static const navy600 = Color(0xFF1E3A5F);
  static const navy400 = Color(0xFF5B7194);
  static const navy200 = Color(0xFFB7C3D6);

  // Emerald
  static const emerald300 = Color(0xFF6EE7B7);
  static const emerald400 = Color(0xFF34D399);
  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);

  // Semantic
  static const income = Color(0xFF10B981);
  static const expense = Color(0xFFF43F5E);
  static const expenseLight = Color(0xFFE11D48);
  static const warning = Color(0xFFF59E0B);

  // Light surfaces
  static const lightBackground = Color(0xFFF3F6FA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightOutline = Color(0xFFE2E8F0);

  // Dark surfaces
  static const darkBackground = Color(0xFF07111F);
  static const darkSurface = Color(0xFF0E1C31);
  static const darkSurfaceHigh = Color(0xFF142640);
  static const darkOutline = Color(0xFF1F3555);

  /// Avatar colours offered during profile setup.
  static const avatarChoices = <Color>[
    Color(0xFF10B981),
    Color(0xFF0EA5E9),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFFF43F5E),
    Color(0xFF14B8A6),
  ];

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy700, navy900],
  );

  static const emeraldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [emerald400, emerald600],
  );
}

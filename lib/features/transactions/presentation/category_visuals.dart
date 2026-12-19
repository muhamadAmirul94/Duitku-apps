import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/category.dart';

/// Icons are stored by key in the database and resolved here, so icon data
/// is never persisted as raw code points.
const Map<String, IconData> categoryIcons = {
  'salary': Icons.payments_rounded,
  'business': Icons.storefront_rounded,
  'investment': Icons.trending_up_rounded,
  'gift': Icons.card_giftcard_rounded,
  'food': Icons.restaurant_rounded,
  'transport': Icons.directions_car_rounded,
  'bills': Icons.receipt_long_rounded,
  'shopping': Icons.shopping_bag_rounded,
  'groceries': Icons.local_grocery_store_rounded,
  'health': Icons.favorite_rounded,
  'entertainment': Icons.movie_rounded,
  'education': Icons.school_rounded,
  'family': Icons.family_restroom_rounded,
  'other': Icons.more_horiz_rounded,
  // Additional icons for custom categories (Phase 2). Keys are stored in the
  // database: never rename or remove one.
  'home': Icons.home_rounded,
  'rent': Icons.apartment_rounded,
  'phone': Icons.smartphone_rounded,
  'internet': Icons.wifi_rounded,
  'coffee': Icons.local_cafe_rounded,
  'fuel': Icons.local_gas_station_rounded,
  'parking': Icons.local_parking_rounded,
  'travel': Icons.flight_rounded,
  'fitness': Icons.fitness_center_rounded,
  'beauty': Icons.spa_rounded,
  'clothing': Icons.checkroom_rounded,
  'pets': Icons.pets_rounded,
  'baby': Icons.child_friendly_rounded,
  'charity': Icons.volunteer_activism_rounded,
  'insurance': Icons.health_and_safety_rounded,
  'savings': Icons.savings_rounded,
  'tax': Icons.account_balance_rounded,
  'gadget': Icons.devices_rounded,
  'subscription': Icons.subscriptions_rounded,
  'repair': Icons.build_rounded,
  'sports': Icons.sports_soccer_rounded,
  'books': Icons.menu_book_rounded,
  'freelance': Icons.work_rounded,
  'rental_income': Icons.key_rounded,
  // Built-in debt categories (Phase 5).
  'debt_out': Icons.credit_score_rounded,
  'debt_in': Icons.handshake_rounded,
};

/// Colours offered for categories.
const List<Color> categoryColorChoices = [
  Color(0xFF10B981),
  Color(0xFF22C55E),
  Color(0xFF14B8A6),
  Color(0xFF0EA5E9),
  Color(0xFF3B82F6),
  Color(0xFF6366F1),
  Color(0xFF8B5CF6),
  Color(0xFFA855F7),
  Color(0xFFEC4899),
  Color(0xFFF43F5E),
  Color(0xFFEF4444),
  Color(0xFFF97316),
  Color(0xFFF59E0B),
  Color(0xFF84CC16),
  Color(0xFF64748B),
  Color(0xFF78716C),
];

extension CategoryVisuals on Category {
  IconData get icon => categoryIcons[iconKey] ?? Icons.label_rounded;

  String label(AppLocalizations l10n) {
    if (customName != null) return customName!;
    return switch (systemKey) {
      'salary' => l10n.catSalary,
      'business' => l10n.catBusiness,
      'investment' => l10n.catInvestment,
      'gift' => l10n.catGift,
      'other_income' => l10n.catOtherIncome,
      'food' => l10n.catFood,
      'transport' => l10n.catTransport,
      'bills' => l10n.catBills,
      'shopping' => l10n.catShopping,
      'groceries' => l10n.catGroceries,
      'health' => l10n.catHealth,
      'entertainment' => l10n.catEntertainment,
      'education' => l10n.catEducation,
      'family' => l10n.catFamily,
      'other_expense' => l10n.catOtherExpense,
      'debt_out' || 'debt_in' => l10n.catDebts,
      'zakat' => l10n.catZakat,
      _ => systemKey ?? '',
    };
  }
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.category, this.size = 44});

  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(category.icon, color: category.color, size: size * 0.5),
    );
  }
}

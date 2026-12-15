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
};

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

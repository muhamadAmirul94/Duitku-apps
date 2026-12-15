import 'package:material_ui/material_ui.dart';

import 'category.dart';

@immutable
class PeriodTotals {
  const PeriodTotals({required this.incomeSen, required this.expenseSen});

  static const zero = PeriodTotals(incomeSen: 0, expenseSen: 0);

  final int incomeSen;
  final int expenseSen;

  int get netSen => incomeSen - expenseSen;
}

@immutable
class DailyTotal {
  const DailyTotal({required this.day, required this.expenseSen});

  final DateTime day;
  final int expenseSen;
}

@immutable
class CategoryTotal {
  const CategoryTotal({required this.category, required this.totalSen});

  final Category category;
  final int totalSen;
}

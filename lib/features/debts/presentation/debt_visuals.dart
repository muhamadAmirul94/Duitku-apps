import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/debt.dart';

extension DebtKindVisuals on DebtKind {
  IconData get icon => switch (this) {
    DebtKind.ptptn => Icons.school_rounded,
    DebtKind.car => Icons.directions_car_rounded,
    DebtKind.home => Icons.home_rounded,
    DebtKind.personal => Icons.account_balance_rounded,
    DebtKind.creditCard => Icons.credit_card_rounded,
    DebtKind.bnpl => Icons.shopping_bag_rounded,
    DebtKind.person => Icons.people_alt_rounded,
    DebtKind.other => Icons.receipt_long_rounded,
  };

  Color get color => switch (this) {
    DebtKind.ptptn => const Color(0xFF6366F1),
    DebtKind.car => const Color(0xFF3B82F6),
    DebtKind.home => const Color(0xFF14B8A6),
    DebtKind.personal => const Color(0xFF0EA5E9),
    DebtKind.creditCard => const Color(0xFFF43F5E),
    DebtKind.bnpl => const Color(0xFFF97316),
    DebtKind.person => const Color(0xFF10B981),
    DebtKind.other => const Color(0xFF64748B),
  };

  String label(AppLocalizations l10n) => switch (this) {
    DebtKind.ptptn => l10n.debtKindPtptn,
    DebtKind.car => l10n.debtKindCar,
    DebtKind.home => l10n.debtKindHome,
    DebtKind.personal => l10n.debtKindPersonal,
    DebtKind.creditCard => l10n.debtKindCard,
    DebtKind.bnpl => l10n.debtKindBnpl,
    DebtKind.person => l10n.debtKindPerson,
    DebtKind.other => l10n.debtKindOther,
  };
}

extension DebtPlanVisuals on DebtPlan {
  String label(AppLocalizations l10n) => switch (this) {
    DebtPlan.instalment => l10n.debtPlanInstalment,
    DebtPlan.reducing => l10n.debtPlanReducing,
    DebtPlan.flexible => l10n.debtPlanFlexible,
  };
}

/// A rate in basis points as a percentage, e.g. 350 -> "3.5%".
String formatRate(int bp) {
  var text = Money.toInputText(bp);
  if (text.contains('.')) text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  return '$text%';
}

extension DebtVisuals on Debt {
  String interestLabel(AppLocalizations l10n) {
    if (rateBp == 0 || plan == DebtPlan.flexible) return l10n.interestFree;
    return plan == DebtPlan.instalment
        ? l10n.interestFlat(formatRate(rateBp))
        : l10n.interestReducing(formatRate(rateBp));
  }
}

/// "Mar 2029" in the app language.
String monthLabel(BuildContext context, MonthKey month) =>
    DateFormat.yMMM(Localizations.localeOf(context).toString()).format(AppDates.startOfMonth(month));

/// "2 years 3 months", "5 months", "1 year".
String durationLabel(AppLocalizations l10n, int months) {
  final years = months ~/ 12;
  final rest = months % 12;
  if (years == 0) return l10n.durationMonths(rest);
  if (rest == 0) return l10n.durationYears(years);
  return l10n.durationYearsMonths(l10n.durationYears(years), l10n.durationMonths(rest));
}

/// The due date in [month] for a debt due on [day] (short months use their
/// last day).
DateTime dueDateIn(MonthKey month, int day) {
  final last = DateTime(month.year, month.month + 1, 0).day;
  return DateTime(month.year, month.month, day > last ? last : day);
}

class DebtAvatar extends StatelessWidget {
  const DebtAvatar({super.key, required this.kind, this.size = 44});

  final DebtKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: kind.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(kind.icon, color: kind.color, size: size * 0.5),
    );
  }
}

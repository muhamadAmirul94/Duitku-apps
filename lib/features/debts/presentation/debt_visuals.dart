import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/rate.dart';
import '../../../core/region/country.dart';
import '../../../core/theme/app_theme.dart';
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
    DebtKind.business => Icons.storefront_rounded,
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
    DebtKind.business => const Color(0xFF8B5CF6),
    DebtKind.other => const Color(0xFF64748B),
  };

  String label(AppLocalizations l10n) => switch (this) {
    DebtKind.ptptn => Region.isMalaysia ? l10n.debtKindPtptn : l10n.debtKindStudentLoan,
    DebtKind.car => l10n.debtKindCar,
    DebtKind.home => l10n.debtKindHome,
    DebtKind.personal => l10n.debtKindPersonal,
    DebtKind.creditCard => l10n.debtKindCard,
    DebtKind.bnpl => l10n.debtKindBnpl,
    DebtKind.person => l10n.debtKindPerson,
    DebtKind.business => l10n.debtKindBusiness,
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
String formatRate(int bp) => Rate.format(bp);

extension DebtVisuals on Debt {
  /// The kind's name, or the user's own type name for "Other".
  String kindLabel(AppLocalizations l10n) =>
      kind == DebtKind.other && typeLabel != null ? typeLabel! : kind.label(l10n);

  String interestLabel(AppLocalizations l10n) {
    if (rateBp == 0 || plan == DebtPlan.flexible) return isIslamic ? l10n.profitFree : l10n.interestFree;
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

extension DebtStateVisuals on DebtState {
  String label(AppLocalizations l10n) => switch (this) {
    DebtState.active => l10n.debtStateActive,
    DebtState.dueToday => l10n.debtStateDueToday,
    DebtState.overdue => l10n.debtStateOverdue,
    DebtState.settled => l10n.debtSettled,
    DebtState.archived => l10n.debtStateArchived,
  };

  IconData get icon => switch (this) {
    DebtState.active => Icons.timelapse_rounded,
    DebtState.dueToday => Icons.today_rounded,
    DebtState.overdue => Icons.error_outline_rounded,
    DebtState.settled => Icons.check_circle_rounded,
    DebtState.archived => Icons.archive_outlined,
  };

  Color color(BuildContext context) => switch (this) {
    DebtState.active => Theme.of(context).colorScheme.primary,
    DebtState.dueToday => context.finance.warning,
    DebtState.overdue => context.finance.expense,
    DebtState.settled => context.finance.income,
    DebtState.archived => context.finance.subtleText,
  };
}

/// A small label for a debt's state (overdue, due today, settled, archived).
class DebtStateChip extends StatelessWidget {
  const DebtStateChip({super.key, required this.state});

  final DebtState state;

  @override
  Widget build(BuildContext context) {
    final color = state.color(context);
    return Chip(
      key: Key('debtState_${state.name}'),
      label: Text(state.label(AppLocalizations.of(context))),
      avatar: Icon(state.icon, color: color, size: 18),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// "Due today", "Due tomorrow", "Due in 5 days" or a date.
String dueWhenLabel(BuildContext context, DueState due) {
  if (due.daysUntilNext > 14) return shortDate(context, due.nextDue);
  return dueWhenLabelL10n(AppLocalizations.of(context), due);
}

/// "Due today", "Due tomorrow" or "Due in 5 days" (any number of days).
String dueWhenLabelL10n(AppLocalizations l10n, DueState due) => switch (due.daysUntilNext) {
  0 => l10n.dueToday,
  1 => l10n.dueTomorrow,
  final days => l10n.dueInDays(days),
};

/// A date in the app language, e.g. "16 Dec 2026".
String shortDate(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date);

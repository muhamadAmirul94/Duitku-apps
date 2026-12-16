import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/bill.dart';
import '../domain/recurrence.dart';

extension BillVisuals on Bill {
  /// "Every month", "Every 3 months", "Every week"...
  String repeatLabel(AppLocalizations l10n) => frequencyLabel(l10n, frequency, interval);

  /// "Due tomorrow", "3 days overdue", "Expected 25 Dec"...
  String dueLabel(BuildContext context, DateTime today) {
    final l10n = AppLocalizations.of(context);
    final days = daysUntilDue(today);
    final date = DateFormat.MMMd(Localizations.localeOf(context).toString()).format(nextDue);
    if (isIncome) {
      if (days < 0) return l10n.lateDays(-days);
      if (days == 0) return l10n.expectedToday;
      if (days == 1) return l10n.expectedTomorrow;
      if (days <= BillTiming.soonDays) return l10n.expectedInDays(days);
      return l10n.expectedOn(date);
    }
    if (days < 0) return l10n.overdueDays(-days);
    if (days == 0) return l10n.dueToday;
    if (days == 1) return l10n.dueTomorrow;
    if (days <= BillTiming.soonDays) return l10n.dueInDays(days);
    return l10n.dueOn(date);
  }

  /// Overdue is red; due soon is amber for bills and green for income.
  Color dueColor(BuildContext context, DateTime today) => switch (timing(today)) {
    BillTiming.overdue => context.finance.expense,
    BillTiming.today || BillTiming.soon => isIncome ? context.finance.income : context.finance.warning,
    BillTiming.later => context.finance.subtleText,
  };
}

String frequencyLabel(AppLocalizations l10n, Frequency frequency, int interval) => switch (frequency) {
  Frequency.weekly => l10n.everyWeeks(interval),
  Frequency.monthly => l10n.everyMonths(interval),
  Frequency.yearly => l10n.everyYears(interval),
};

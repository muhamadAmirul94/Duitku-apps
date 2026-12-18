import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../utils/budget_cycle.dart';
import '../utils/date_utils.dart';

/// Previous / next month header shared by the transactions and budget tabs.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.canGoNext,
    required this.onChanged,
    this.cycle = BudgetCycle.calendar,
  });

  final MonthKey month;

  /// When the budget month does not start on the 1st, its dates are shown under the name.
  final BudgetCycle cycle;
  final bool canGoNext;
  final ValueChanged<MonthKey> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.previousMonth,
            onPressed: () => onChanged(AppDates.addMonths(month, -1)),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Column(
                key: ValueKey(month),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DateFormat.yMMMM(locale).format(AppDates.startOfMonth(month)),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (!cycle.isCalendar)
                    Text(
                      l10n.dateRange(
                        DateFormat.MMMd(locale).format(cycle.start(month)),
                        DateFormat.MMMd(locale).format(cycle.end(month).subtract(const Duration(hours: 12))),
                      ),
                      key: const Key('budgetCycleRange'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.nextMonth,
            onPressed: canGoNext ? () => onChanged(AppDates.addMonths(month, 1)) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

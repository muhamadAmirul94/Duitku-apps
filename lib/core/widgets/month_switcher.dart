import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../utils/date_utils.dart';

/// Previous / next month header shared by the transactions and budget tabs.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({super.key, required this.month, required this.canGoNext, required this.onChanged});

  final MonthKey month;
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
              child: Text(
                DateFormat.yMMMM(locale).format(AppDates.startOfMonth(month)),
                key: ValueKey(month),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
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

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../utils/date_utils.dart';

/// Tappable date row used by record forms. Dates in the future can be
/// picked only with [allowFuture] (for due dates).
class DateField extends StatelessWidget {
  const DateField({super.key, required this.value, required this.onChanged, this.allowFuture = false});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool allowFuture;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value.isAfter(now) && !allowFuture ? now : value,
      firstDate: DateTime(2000),
      lastDate: allowFuture ? DateTime(now.year + 5, 12, 31) : now,
    );
    if (picked == null || AppDates.isSameDay(picked, value)) return;
    // Keep the real time for today; use midday for other days so the record
    // stays on the chosen calendar day.
    onChanged(AppDates.isSameDay(picked, now) ? now : DateTime(picked.year, picked.month, picked.day, 12));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Material(
      color: theme.inputDecorationTheme.fillColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _pick(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(Icons.calendar_today_rounded, size: 20, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppDates.isSameDay(value, DateTime.now())
                      ? '${l10n.today}, ${DateFormat.yMMMd(locale).format(value)}'
                      : DateFormat.yMMMEd(locale).format(value),
                  style: theme.textTheme.bodyLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.expand_more_rounded, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/report.dart';

extension ReportPresetLabel on ReportPreset {
  String label(AppLocalizations l10n) => switch (this) {
    ReportPreset.thisMonth => l10n.thisMonth,
    ReportPreset.lastMonth => l10n.reportLastMonth,
    ReportPreset.last3Months => l10n.reportLast3Months,
    ReportPreset.last6Months => l10n.reportLast6Months,
    ReportPreset.thisYear => l10n.reportThisYear,
    ReportPreset.lastYear => l10n.reportLastYear,
    ReportPreset.custom => l10n.reportCustom,
  };
}

extension DateRangeLabel on DateRange {
  /// "December 2026", "2026", "Oct – Dec 2026" or "3 – 17 Dec 2026".
  String label(String locale) {
    if (isWholeMonths) {
      if (months == 1) return DateFormat.yMMMM(locale).format(start);
      if (months == 12 && start.month == 1) return DateFormat.y(locale).format(start);
      final last = DateTime(end.year, end.month - 1);
      if (start.year == last.year) {
        return '${DateFormat.MMM(locale).format(start)} – ${DateFormat.yMMM(locale).format(last)}';
      }
      return '${DateFormat.yMMM(locale).format(start)} – ${DateFormat.yMMM(locale).format(last)}';
    }
    if (days == 1) return DateFormat.yMMMd(locale).format(start);
    if (start.year == lastDay.year) {
      return '${DateFormat.MMMd(locale).format(start)} – ${DateFormat.yMMMd(locale).format(lastDay)}';
    }
    return '${DateFormat.yMMMd(locale).format(start)} – ${DateFormat.yMMMd(locale).format(lastDay)}';
  }
}

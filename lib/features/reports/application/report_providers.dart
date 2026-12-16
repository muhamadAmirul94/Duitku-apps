import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../transactions/application/transaction_providers.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/finance_summary.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../transactions/domain/transaction_query.dart';
import '../../transactions/domain/transaction_type.dart';
import '../domain/report.dart';

/// The period and filters chosen on the Reports tab. Kept while the app runs
/// so switching tabs or opening a category does not reset them.
@immutable
class ReportSelection {
  const ReportSelection({this.preset = ReportPreset.thisMonth, this.custom, this.filter = ReportFilter.none});

  final ReportPreset preset;

  /// Used when [preset] is [ReportPreset.custom].
  final DateRange? custom;
  final ReportFilter filter;

  DateRange rangeAt(DateTime now) =>
      preset == ReportPreset.custom && custom != null ? custom! : DateRange.forPreset(preset, now);

  @override
  bool operator ==(Object other) =>
      other is ReportSelection && other.preset == preset && other.custom == custom && other.filter == filter;

  @override
  int get hashCode => Object.hash(preset, custom, filter);
}

final reportSelectionProvider = NotifierProvider<ReportSelectionController, ReportSelection>(
  ReportSelectionController.new,
);

class ReportSelectionController extends Notifier<ReportSelection> {
  @override
  ReportSelection build() => const ReportSelection();

  void setPreset(ReportPreset preset) {
    if (preset == ReportPreset.custom) return;
    state = ReportSelection(preset: preset, custom: state.custom, filter: state.filter);
  }

  void setCustom(DateRange range) {
    state = ReportSelection(preset: ReportPreset.custom, custom: range, filter: state.filter);
  }

  void setWallet(int? walletId) {
    state = ReportSelection(
      preset: state.preset,
      custom: state.custom,
      filter: ReportFilter(walletId: walletId, type: state.filter.type),
    );
  }

  void setType(TransactionType? type) {
    state = ReportSelection(
      preset: state.preset,
      custom: state.custom,
      filter: ReportFilter(walletId: state.filter.walletId, type: type),
    );
  }
}

/// The report for the current selection.
final reportProvider = FutureProvider.autoDispose<Report>((ref) {
  ref.watch(dataRevisionProvider);
  final selection = ref.watch(reportSelectionProvider);
  final now = ref.watch(clockProvider)();
  return _loadReport(ref, selection.rangeAt(now), selection.filter, now: now);
});

/// The current selection narrowed to one category, for the drill-down.
final categoryReportProvider = FutureProvider.autoDispose.family<Report, int>((ref, categoryId) {
  ref.watch(dataRevisionProvider);
  final selection = ref.watch(reportSelectionProvider);
  final now = ref.watch(clockProvider)();
  return _loadReport(ref, selection.rangeAt(now), selection.filter, now: now, categoryId: categoryId);
});

Future<Report> _loadReport(
  Ref ref,
  DateRange range,
  ReportFilter filter, {
  required DateTime now,
  int? categoryId,
}) async {
  final repo = ref.watch(transactionRepositoryProvider);
  TransactionQuery query(DateRange r) => TransactionQuery(
    start: r.start,
    end: r.end,
    walletId: filter.walletId,
    type: filter.type,
    categoryId: categoryId,
  );
  final previousRange = range.previous;
  final (current, before) = await (repo.search(query(range)), repo.search(query(previousRange))).wait;
  return Report(range: range, transactions: current, today: now, previous: totalsOf(before), filter: filter);
}

PeriodTotals totalsOf(Iterable<MoneyTransaction> transactions) {
  var income = 0;
  var expense = 0;
  for (final t in transactions) {
    if (t.type == TransactionType.income) {
      income += t.amountSen;
    } else {
      expense += t.amountSen;
    }
  }
  return PeriodTotals(incomeSen: income, expenseSen: expense);
}

/// Most results the search screen lists at once.
const kSearchLimit = 300;

final transactionSearchProvider = FutureProvider.autoDispose.family<List<MoneyTransaction>, TransactionQuery>(
  (ref, query) {
    ref.watch(dataRevisionProvider);
    return ref.watch(transactionRepositoryProvider).search(query);
  },
);

/// Every category, archived ones included.
final allCategoriesProvider = FutureProvider.autoDispose<List<Category>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(transactionRepositoryProvider).allCategories();
});

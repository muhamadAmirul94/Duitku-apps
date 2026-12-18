import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../bills/application/bill_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../debts/application/debt_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../data/forecast_repository.dart';
import '../domain/forecast.dart';
import '../domain/health.dart';

final forecastRepositoryProvider = Provider<ForecastRepository>(
  (ref) => ForecastRepository(ref.watch(databaseProvider)),
);

/// The expected spendable balance for the next [Forecast.maxDays] days.
final forecastProvider = FutureProvider.autoDispose<Forecast>((ref) async {
  ref.watch(dataRevisionProvider);
  final now = ref.watch(clockProvider)();
  final repo = ref.watch(forecastRepositoryProvider);
  final overview = await ref.watch(debtOverviewProvider.future);
  final data = await (repo.spendableSen(), ref.watch(billRepositoryProvider).all(), repo.baseline(now)).wait;
  return ForecastEngine.compute(
    now: now,
    startSen: data.$1,
    bills: data.$2,
    debts: overview.owing,
    baseline: data.$3,
  );
});

/// The financial health score from the last complete budget months.
final healthScoreProvider = FutureProvider.autoDispose<HealthScore>((ref) async {
  ref.watch(dataRevisionProvider);
  final now = ref.watch(clockProvider)();
  final cycle = ref.watch(budgetCycleProvider);
  final repo = ref.watch(forecastRepositoryProvider);
  final overview = await ref.watch(debtOverviewProvider.future);
  final months = await repo.healthMonths(now, cycle);
  final data = await (
    repo.monthFlows(months, cycle),
    repo.spendableSen(),
    repo.budgetRecord(months, cycle),
  ).wait;
  final owing = overview.owing.where((s) => s.outstandingSen > 0);
  return HealthEngine.compute(
    history: data.$1,
    spendableSen: data.$2,
    hasDebts: owing.isNotEmpty,
    monthlyDebtPaymentsSen: overview.monthlyPaymentsSen,
    budgetsChecked: data.$3.checked,
    budgetsKept: data.$3.kept,
  );
});

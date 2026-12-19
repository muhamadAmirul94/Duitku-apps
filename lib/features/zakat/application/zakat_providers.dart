import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../data/zakat_repository.dart';
import '../domain/zakat.dart';

final zakatRepositoryProvider = Provider<ZakatRepository>(
  (ref) => ZakatRepository(ref.watch(databaseProvider)),
);

/// Everything the Zakat screen shows.
class ZakatOverview {
  const ZakatOverview({
    required this.settings,
    required this.sources,
    required this.result,
    required this.payments,
    required this.today,
  });

  final ZakatSettings settings;
  final ZakatSources sources;
  final ZakatResult result;
  final List<ZakatPayment> payments;
  final DateTime today;

  /// Days until the zakat date (negative once it has passed), or null when no date is set.
  int? get daysToHaul => settings.haul == null ? null : AppDates.daysBetween(today, settings.haul!);
}

final zakatProvider = FutureProvider.autoDispose<ZakatOverview>((ref) async {
  ref.watch(dataRevisionProvider);
  final now = ref.watch(clockProvider)();
  final repo = ref.watch(zakatRepositoryProvider);
  final settings = await repo.settings();
  final sources = await repo.sources(now);
  return ZakatOverview(
    settings: settings,
    sources: sources,
    result: ZakatEngine.calculate(sources, settings),
    payments: await repo.payments(),
    today: AppDates.startOfDay(now),
  );
});

final zakatActionsProvider = Provider<ZakatActions>((ref) => ZakatActions(ref));

/// Writes zakat settings and payments, then refreshes every screen.
class ZakatActions {
  ZakatActions(this._ref);

  final Ref _ref;

  ZakatRepository get _repo => _ref.read(zakatRepositoryProvider);

  Future<void> update(ZakatSettings Function(ZakatSettings current) change) async {
    final current = await _repo.settings();
    await _repo.saveSettings(change(current));
    _ref.read(dataRevisionProvider.notifier).bump();
  }

  Future<int> pay({
    required int amountSen,
    required int walletId,
    required DateTime at,
    String? note,
    DateTime? nextHaul,
  }) async {
    final id = await _repo.pay(
      amountSen: amountSen,
      walletId: walletId,
      at: at,
      note: note,
      nextHaul: nextHaul,
    );
    _ref.read(dataRevisionProvider.notifier).bump();
    return id;
  }
}

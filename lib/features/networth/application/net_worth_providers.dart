import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../data/asset_repository.dart';
import '../data/net_worth_repository.dart';
import '../domain/asset.dart';
import '../domain/net_worth.dart';

final assetRepositoryProvider = Provider<AssetRepository>(
  (ref) => AssetRepository(ref.watch(databaseProvider)),
);

final netWorthRepositoryProvider = Provider<NetWorthRepository>(
  (ref) => NetWorthRepository(ref.watch(databaseProvider)),
);

/// Net worth today, at the end of last month and over the last year.
class NetWorthOverview {
  const NetWorthOverview({
    required this.now,
    required this.lastMonth,
    required this.history,
    required this.assets,
  });

  final NetWorth now;

  /// Null when nothing was recorded before this month.
  final NetWorth? lastMonth;
  final List<NetWorthPoint> history;

  /// Every asset and liability, archived ones included.
  final List<AssetStatus> assets;

  int? get changeSinceLastMonthSen => lastMonth == null ? null : now.netSen - lastMonth!.netSen;

  List<AssetStatus> get activeAssets => [
    for (final a in assets)
      if (!a.asset.isArchived && !a.asset.isLiability) a,
  ];

  List<AssetStatus> get activeLiabilities => [
    for (final a in assets)
      if (!a.asset.isArchived && a.asset.isLiability) a,
  ];

  List<AssetStatus> get archived => [
    for (final a in assets)
      if (a.asset.isArchived) a,
  ];
}

final netWorthProvider = FutureProvider.autoDispose<NetWorthOverview>((ref) async {
  ref.watch(dataRevisionProvider);
  final now = ref.watch(clockProvider)();
  final inputs = await ref.watch(netWorthRepositoryProvider).inputs(now);
  final assets = await ref.watch(assetRepositoryProvider).statuses();
  return NetWorthOverview(
    now: NetWorthEngine.now(inputs),
    lastMonth: NetWorthEngine.endOfLastMonth(inputs, now),
    history: NetWorthEngine.history(inputs, now),
    assets: assets,
  );
});

final assetStatusProvider = FutureProvider.autoDispose.family<AssetStatus?, int>((ref, id) {
  ref.watch(dataRevisionProvider);
  return ref.watch(assetRepositoryProvider).statusById(id);
});

/// Read once when the edit form opens; not refreshed on writes.
final assetByIdProvider = FutureProvider.autoDispose.family<Asset?, int>((ref, id) async {
  return (await ref.watch(assetRepositoryProvider).statusById(id))?.asset;
});

final assetActionsProvider = Provider<AssetActions>((ref) => AssetActions(ref));

/// Asset and liability writes. Each one bumps [dataRevisionProvider].
class AssetActions {
  AssetActions(this._ref);

  final Ref _ref;

  AssetRepository get _repo => _ref.read(assetRepositoryProvider);

  Future<T> _write<T>(Future<T> Function() op) async {
    final result = await op();
    _ref.read(dataRevisionProvider.notifier).bump();
    return result;
  }

  Future<int> create(
    AssetKind kind, {
    required String name,
    String? note,
    required int valueSen,
    required int recordedOn,
  }) => _write(() => _repo.create(kind, name: name, note: note, valueSen: valueSen, recordedOn: recordedOn));

  Future<void> update(int id, AssetKind kind, {required String name, String? note}) =>
      _write(() => _repo.update(id, kind, name: name, note: note));

  Future<void> close(int id) =>
      _write(() => _repo.close(id, on: AppDates.dateKey(_ref.read(clockProvider)())));

  Future<void> reopen(int id) => _write(() => _repo.reopen(id));

  Future<void> recordValue(int id, {required int valueSen, required int recordedOn}) =>
      _write(() => _repo.recordValue(id, valueSen: valueSen, recordedOn: recordedOn));

  Future<void> deleteRecord(int recordId) => _write(() => _repo.deleteRecord(recordId));

  Future<void> delete(int id) => _write(() => _repo.delete(id));
}

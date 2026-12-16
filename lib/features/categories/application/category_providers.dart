import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';
import '../data/category_repository.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);

/// Active categories of a type, in the user's order.
final categoriesProvider = FutureProvider.autoDispose.family<List<Category>, TransactionType>((ref, type) {
  ref.watch(dataRevisionProvider);
  return ref.watch(categoryRepositoryProvider).active(type);
});

final archivedCategoriesProvider = FutureProvider.autoDispose.family<List<Category>, TransactionType>((
  ref,
  type,
) {
  ref.watch(dataRevisionProvider);
  return ref.watch(categoryRepositoryProvider).archived(type);
});

/// Read once when a form opens; not refreshed on writes so a delete does
/// not swap the closing form for an error state.
final categoryByIdProvider = FutureProvider.autoDispose.family<Category?, int>((ref, id) {
  return ref.watch(categoryRepositoryProvider).byId(id);
});

final categoryActionsProvider = Provider<CategoryActions>((ref) => CategoryActions(ref));

/// Category writes. Each one bumps [dataRevisionProvider] so lists,
/// budgets and the dashboard refresh.
class CategoryActions {
  CategoryActions(this._ref);

  final Ref _ref;

  CategoryRepository get _repo => _ref.read(categoryRepositoryProvider);

  Future<T> _write<T>(Future<T> Function() op) async {
    final result = await op();
    _ref.read(dataRevisionProvider.notifier).bump();
    return result;
  }

  Future<int> create(TransactionType type, CategoryDraft draft) => _write(() => _repo.create(type, draft));

  Future<void> update(int id, CategoryDraft draft) => _write(() => _repo.update(id, draft));

  Future<void> resetName(int id) => _write(() => _repo.resetName(id));

  Future<void> reorder(List<int> orderedIds) => _write(() => _repo.reorder(orderedIds));

  Future<void> setArchived(int id, {required bool archived}) =>
      _write(() => _repo.setArchived(id, archived: archived));

  Future<void> delete(int id) => _write(() => _repo.delete(id));
}

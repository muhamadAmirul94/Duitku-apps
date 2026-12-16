import 'package:sqflite/sqflite.dart';

import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';

/// Thrown when a category cannot be deleted because transactions, bills or debts
/// use it.
class CategoryInUseException implements Exception {
  const CategoryInUseException(this.usageCount);

  final int usageCount;

  @override
  String toString() => 'CategoryInUseException($usageCount records)';
}

/// Values for creating or editing a category.
class CategoryDraft {
  const CategoryDraft({required this.name, required this.iconKey, required this.colorValue});

  /// Null keeps a built-in category's translated name. Required for custom
  /// categories.
  final String? name;
  final String iconKey;
  final int colorValue;
}

/// Category management: create, edit, reorder, archive and delete.
class CategoryRepository {
  CategoryRepository(this._db);

  final Database _db;

  /// Active categories of [type] in display order.
  Future<List<Category>> active(TransactionType type) => _query(type, archived: false);

  /// Archived categories of [type].
  Future<List<Category>> archived(TransactionType type) => _query(type, archived: true);

  Future<Category?> byId(int id) async {
    final rows = await _db.query('categories', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Category.fromRow(rows.first);
  }

  Future<List<Category>> _query(TransactionType type, {required bool archived}) async {
    final rows = await _db.query(
      'categories',
      where: 'type = ? AND is_archived = ?',
      whereArgs: [type.dbValue, archived ? 1 : 0],
      orderBy: 'sort_order, id',
    );
    return rows.map(Category.fromRow).toList();
  }

  /// Creates a custom category at the end of the list.
  Future<int> create(TransactionType type, CategoryDraft draft) async {
    final name = _validName(draft.name ?? '');
    return _db.transaction((txn) async {
      final rows = await txn.rawQuery('SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM categories');
      return txn.insert('categories', {
        'type': type.dbValue,
        'name': name,
        'icon': draft.iconKey,
        'color': draft.colorValue,
        'sort_order': rows.first['next'] as int,
      });
    });
  }

  /// Updates name, icon and colour. For a built-in category the name is
  /// stored as an override of the translated name.
  Future<void> update(int id, CategoryDraft draft) async {
    final category = await byId(id);
    if (category == null) throw StateError('Category $id not found');
    if (draft.name == null && !category.isSystem) {
      throw ArgumentError('Custom categories need a name');
    }
    await _db.update(
      'categories',
      {
        'name': draft.name == null ? null : _validName(draft.name!),
        'icon': draft.iconKey,
        'color': draft.colorValue,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Restores the translated name of a built-in category.
  Future<void> resetName(int id) =>
      _db.update('categories', {'name': null}, where: 'id = ? AND system_key IS NOT NULL', whereArgs: [id]);

  /// Saves a new order. [orderedIds] lists the categories in their new order.
  Future<void> reorder(List<int> orderedIds) async {
    final batch = _db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update('categories', {'sort_order': i}, where: 'id = ?', whereArgs: [orderedIds[i]]);
    }
    await batch.commit(noResult: true);
  }

  /// Archived categories are hidden when adding transactions but remain on
  /// existing transactions and reports.
  Future<void> setArchived(int id, {required bool archived}) =>
      _db.update('categories', {'is_archived': archived ? 1 : 0}, where: 'id = ?', whereArgs: [id]);

  Future<int> transactionCount(int id) async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS n FROM transactions WHERE category_id = ?', [id]);
    return rows.first['n'] as int;
  }

  /// Transactions, bills and debts that use the category.
  Future<int> usageCount(int id) async {
    final rows = await _db.rawQuery(
      'SELECT (SELECT COUNT(*) FROM transactions WHERE category_id = ?) '
      '+ (SELECT COUNT(*) FROM bills WHERE category_id = ?) '
      '+ (SELECT COUNT(*) FROM debts WHERE category_id = ?) AS n',
      [id, id, id],
    );
    return rows.first['n'] as int;
  }

  /// Deletes a custom category that no transaction or bill uses. Built-in
  /// categories can only be archived. Its budget, if any, is removed too.
  Future<void> delete(int id) async {
    final category = await byId(id);
    if (category == null) return;
    if (category.isSystem) throw StateError('Built-in categories cannot be deleted');
    final count = await usageCount(id);
    if (count > 0) throw CategoryInUseException(count);
    await _db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  static String _validName(String raw) {
    final name = raw.trim();
    if (name.isEmpty || name.length > Category.maxNameLength) {
      throw ArgumentError.value(raw, 'name', 'must be 1-${Category.maxNameLength} characters');
    }
    return name;
  }
}

import 'package:mybudgetly/features/budgets/data/budget_repository.dart';
import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:mybudgetly/features/categories/data/category_repository.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late CategoryRepository repo;

  setUp(() async {
    db = await openTestDatabase();
    repo = CategoryRepository(db);
  });
  tearDown(() => db.close());

  const kopi = CategoryDraft(name: '  Kopi  ', iconKey: 'coffee', colorValue: 0xFF78716C);

  test('creates a custom category at the end of the list', () async {
    final id = await repo.create(TransactionType.expense, kopi);
    final active = await repo.active(TransactionType.expense);
    expect(active.last.id, id);
    expect(active.last.customName, 'Kopi');
    expect(active.last.isSystem, isFalse);
    expect(active.last.iconKey, 'coffee');
    expect((await repo.active(TransactionType.income)).any((c) => c.id == id), isFalse);
  });

  test('validates names', () async {
    expect(
      () => repo.create(
        TransactionType.expense,
        const CategoryDraft(name: '  ', iconKey: 'other', colorValue: 0),
      ),
      throwsArgumentError,
    );
    expect(
      () => repo.create(
        TransactionType.expense,
        CategoryDraft(name: 'x' * 31, iconKey: 'other', colorValue: 0),
      ),
      throwsArgumentError,
    );
  });

  test('renames a built-in category and resets it', () async {
    final food = (await repo.active(TransactionType.expense)).firstWhere((c) => c.systemKey == 'food');
    await repo.update(food.id, const CategoryDraft(name: 'Makan', iconKey: 'coffee', colorValue: 1));
    var updated = (await repo.byId(food.id))!;
    expect(updated.customName, 'Makan');
    expect(updated.isRenamed, isTrue);
    expect(updated.iconKey, 'coffee');

    await repo.resetName(food.id);
    updated = (await repo.byId(food.id))!;
    expect(updated.customName, isNull);
    expect(updated.systemKey, 'food');

    // A null name keeps the translated name; custom categories need one.
    await repo.update(food.id, const CategoryDraft(name: null, iconKey: 'food', colorValue: 2));
    expect((await repo.byId(food.id))!.customName, isNull);
    final custom = await repo.create(TransactionType.expense, kopi);
    expect(
      () => repo.update(custom, const CategoryDraft(name: null, iconKey: 'coffee', colorValue: 0)),
      throwsArgumentError,
    );
  });

  test('reorders categories', () async {
    final before = await repo.active(TransactionType.income);
    final reversed = before.reversed.map((c) => c.id).toList();
    await repo.reorder(reversed);
    expect((await repo.active(TransactionType.income)).map((c) => c.id), reversed);
  });

  test('archive hides a category from active lists but keeps transactions', () async {
    final tx = TransactionRepository(db);
    final food = (await repo.active(TransactionType.expense)).firstWhere((c) => c.systemKey == 'food');
    final txId = await tx.insert(
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: 500,
        categoryId: food.id,
        walletId: kCashWalletId,
        occurredAt: DateTime(2026, 12, 1),
      ),
    );
    await repo.setArchived(food.id, archived: true);
    expect((await repo.active(TransactionType.expense)).any((c) => c.id == food.id), isFalse);
    expect((await repo.archived(TransactionType.expense)).single.id, food.id);
    expect((await tx.categories(TransactionType.expense)).any((c) => c.id == food.id), isFalse);
    final saved = await tx.byId(txId);
    expect(saved!.category.isArchived, isTrue);

    await repo.setArchived(food.id, archived: false);
    expect(await repo.archived(TransactionType.expense), isEmpty);
  });

  test('deletes only unused custom categories, with their budget', () async {
    final budgets = BudgetRepository(db);
    final id = await repo.create(TransactionType.expense, kopi);
    await budgets.create(
      BudgetDraft(categoryId: id, amountSen: 1000, rollover: false),
      startMonth: (year: 2026, month: 12),
    );

    final tx = TransactionRepository(db);
    final txId = await tx.insert(
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: 500,
        categoryId: id,
        walletId: kCashWalletId,
        occurredAt: DateTime(2026, 12, 1),
      ),
    );
    await expectLater(repo.delete(id), throwsA(isA<CategoryInUseException>()));

    await tx.delete(txId);
    await repo.delete(id);
    expect(await repo.byId(id), isNull);
    expect(await budgets.all(), isEmpty);

    final food = (await repo.active(TransactionType.expense)).first;
    await expectLater(repo.delete(food.id), throwsStateError);
  });
}

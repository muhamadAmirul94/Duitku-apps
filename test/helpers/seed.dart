import 'package:mybudgetly/features/savings/data/goal_repository.dart';
import 'package:mybudgetly/features/savings/domain/goal.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/transfer_repository.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/transfer.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_app.dart';

/// A small but connected data set: profile, settings, a bank wallet, a
/// custom category, transactions, a transfer, a goal and a receipt row.
Future<void> seedFinances(Database db, {String name = 'Aisyah', int salarySen = 450000}) async {
  await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
  await db.insert('settings', {'key': 'language', 'value': 'en'});
  await db.insert('profile', {
    'id': 1,
    'name': name,
    'avatar_color': 0xFF10B981,
    'created_at': 0,
    'updated_at': 0,
  });
  final bank = await WalletRepository(db).create(
    const WalletDraft(
      kind: WalletKind.bank,
      name: 'Maybank',
      colorValue: 0xFFF59E0B,
      openingBalanceSen: 120000,
    ),
  );
  final custom = await db.insert('categories', {
    'type': 'expense',
    'name': 'Kucing',
    'icon': 'pets',
    'color': 0xFF10B981,
    'sort_order': 99,
  });
  final tx = TransactionRepository(db);
  final salary = (await tx.categories(TransactionType.income)).firstWhere((c) => c.systemKey == 'salary').id;
  await tx.insert(
    TransactionDraft(
      type: TransactionType.income,
      amountSen: salarySen,
      categoryId: salary,
      walletId: bank,
      occurredAt: DateTime(2026, 12, 1, 9),
      note: 'Gaji',
    ),
  );
  final catFood = await tx.insert(
    TransactionDraft(
      type: TransactionType.expense,
      amountSen: 2350,
      categoryId: custom,
      walletId: kCashWalletId,
      occurredAt: DateTime(2026, 12, 3, 13),
      note: 'Makanan kucing',
    ),
  );
  await db.insert('receipts', {
    'transaction_id': catFood,
    'file_name': 'receipt_1_aaaa.jpg',
    'size_bytes': kTinyPng.length,
    'created_at': 0,
  });
  await TransferRepository(db).insert(
    TransferDraft(
      fromWalletId: bank,
      toWalletId: kCashWalletId,
      amountSen: 20000,
      occurredAt: DateTime(2026, 12, 2),
    ),
  );
  await GoalRepository(db).create(
    const GoalDraft(kind: GoalKind.emergency, name: 'Tabung kecemasan', targetSen: 1000000),
    alreadySavedSen: 50000,
    now: DateTime(2026, 12, 1),
  );
}

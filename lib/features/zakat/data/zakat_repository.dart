import 'package:sqflite/sqflite.dart';

import '../../../core/utils/date_utils.dart';
import '../../debts/data/debt_repository.dart';
import '../../networth/data/asset_repository.dart';
import '../../networth/domain/asset.dart';
import '../../savings/data/savings_account_repository.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../wallets/data/wallet_repository.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/zakat.dart';

/// A zakat payment: an expense in the built-in Zakat category.
class ZakatPayment {
  const ZakatPayment({required this.transactionId, required this.amountSen, required this.at, this.note});

  final int transactionId;
  final int amountSen;
  final DateTime at;
  final String? note;
}

/// Zakat settings, the figures the calculator starts from, and zakat payments. All on the phone.
class ZakatRepository {
  ZakatRepository(this._db);

  final Database _db;

  static const _kSettings = 'zakat_v1';
  static const categoryKey = 'zakat';

  Future<ZakatSettings> settings() async {
    final rows = await _db.query('settings', columns: ['value'], where: 'key = ?', whereArgs: [_kSettings]);
    return ZakatSettings.fromJson(rows.isEmpty ? null : rows.first['value'] as String?);
  }

  Future<void> saveSettings(ZakatSettings s) => _save(_db, s);

  static Future<void> _save(DatabaseExecutor db, ZakatSettings s) => db.insert('settings', {
    'key': _kSettings,
    'value': s.toJson(),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  /// Today's figures: positive balances of non-card wallets, latest savings-account balances,
  /// current values of active gold and investment assets, and money still owed to the user.
  Future<ZakatSources> sources(DateTime now) async {
    var wallets = 0;
    for (final b in await WalletRepository(_db).balances()) {
      if (b.wallet.kind != WalletKind.creditCard && b.balanceSen > 0) wallets += b.balanceSen;
    }
    var savings = 0;
    for (final s in await SavingsAccountRepository(_db).statuses(now)) {
      if (s.balanceSen > 0) savings += s.balanceSen;
    }
    var gold = 0;
    var investments = 0;
    for (final a in await AssetRepository(_db).statuses()) {
      if (a.asset.isArchived) continue;
      if (a.asset.kind == AssetKind.gold) gold += a.valueSen;
      if (a.asset.kind == AssetKind.investment) investments += a.valueSen;
    }
    var owed = 0;
    for (final d in await DebtRepository(_db).statuses(now)) {
      if (d.debt.isLent && !d.debt.isArchived && d.outstandingSen > 0) owed += d.outstandingSen;
    }
    return ZakatSources(
      walletsSen: wallets,
      savingsAccountsSen: savings,
      goldSen: gold,
      investmentsSen: investments,
      owedToYouSen: owed,
    );
  }

  Future<int> categoryId() async {
    final rows = await _db.query(
      'categories',
      columns: ['id'],
      where: 'system_key = ?',
      whereArgs: [categoryKey],
    );
    if (rows.isEmpty) throw StateError('Zakat category missing');
    return rows.first['id']! as int;
  }

  /// Zakat payments, newest first.
  Future<List<ZakatPayment>> payments({int limit = 20}) async {
    final rows = await _db.rawQuery(
      '''
      SELECT t.id, t.amount_sen, t.occurred_at, t.note
      FROM transactions t JOIN categories c ON c.id = t.category_id
      WHERE c.system_key = ? AND t.type = 'expense'
      ORDER BY t.occurred_at DESC, t.id DESC
      LIMIT ?''',
      [categoryKey, limit],
    );
    return [
      for (final r in rows)
        ZakatPayment(
          transactionId: r['id']! as int,
          amountSen: r['amount_sen']! as int,
          at: DateTime.fromMillisecondsSinceEpoch(r['occurred_at']! as int),
          note: r['note'] as String?,
        ),
    ];
  }

  /// Records a zakat payment as an expense from [walletId] and, when [nextHaul] is given, moves
  /// the zakat date to it. One database transaction.
  Future<int> pay({
    required int amountSen,
    required int walletId,
    required DateTime at,
    String? note,
    DateTime? nextHaul,
  }) async {
    final category = await categoryId();
    final current = await settings();
    return _db.transaction((txn) async {
      final id = await TransactionRepository(txn).insert(
        TransactionDraft(
          type: TransactionType.expense,
          amountSen: amountSen,
          categoryId: category,
          walletId: walletId,
          occurredAt: at,
          note: note,
        ),
      );
      if (nextHaul != null) {
        await _save(txn, current.copyWith(haulDate: () => AppDates.dateKey(nextHaul)));
      }
      return id;
    });
  }
}

import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';
import '../domain/savings_account.dart';

/// All SQL for manually tracked savings (ASB, Tabung Haji, EPF...).
class SavingsAccountRepository {
  SavingsAccountRepository(this._db);

  final Database _db;

  Future<List<SavingsAccountStatus>> statuses(DateTime now) async {
    final accounts = await _db.query('savings_accounts', orderBy: 'id');
    final records = await _db.query('savings_balances', orderBy: 'recorded_on DESC, id DESC');
    final byAccount = <int, List<BalanceRecord>>{};
    for (final r in records) {
      (byAccount[r['account_id']! as int] ??= []).add(BalanceRecord.fromRow(r));
    }
    final today = AppDates.startOfDay(now);
    return [
      for (final a in accounts)
        SavingsAccountStatus(
          account: SavingsAccount.fromRow(a),
          records: byAccount[a['id']! as int] ?? const [],
          today: today,
        ),
    ];
  }

  Future<SavingsAccountStatus?> statusById(int id, DateTime now) async {
    final accounts = await _db.query('savings_accounts', where: 'id = ?', whereArgs: [id]);
    if (accounts.isEmpty) return null;
    final records = await _db.query(
      'savings_balances',
      where: 'account_id = ?',
      whereArgs: [id],
      orderBy: 'recorded_on DESC, id DESC',
    );
    return SavingsAccountStatus(
      account: SavingsAccount.fromRow(accounts.first),
      records: records.map(BalanceRecord.fromRow).toList(),
      today: AppDates.startOfDay(now),
    );
  }

  /// Creates an account with its first balance.
  Future<int> create(
    SavingsAccountKind kind, {
    String? name,
    required int balanceSen,
    required int recordedOn,
  }) {
    final columns = _columns(kind, name);
    _checkBalance(balanceSen, recordedOn);
    return _db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final id = await txn.insert('savings_accounts', {...columns, 'created_at': now, 'updated_at': now});
      await txn.insert('savings_balances', {
        'account_id': id,
        'balance_sen': balanceSen,
        'recorded_on': recordedOn,
        'created_at': now,
      });
      return id;
    });
  }

  Future<void> update(int id, SavingsAccountKind kind, {String? name}) async {
    final count = await _db.update(
      'savings_accounts',
      {..._columns(kind, name), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw StateError('Savings account $id not found');
  }

  /// Records the balance on [recordedOn], replacing one already recorded
  /// that day.
  Future<void> recordBalance(int accountId, {required int balanceSen, required int recordedOn}) async {
    _checkBalance(balanceSen, recordedOn);
    await _db.rawInsert(
      '''
      INSERT INTO savings_balances (account_id, balance_sen, recorded_on, created_at) VALUES (?, ?, ?, ?)
      ON CONFLICT (account_id, recorded_on) DO UPDATE SET balance_sen = excluded.balance_sen''',
      [accountId, balanceSen, recordedOn, DateTime.now().millisecondsSinceEpoch],
    );
  }

  /// Deletes a recorded balance. An account keeps at least one.
  Future<void> deleteRecord(int recordId) {
    return _db.transaction((txn) async {
      final rows = await txn.rawQuery(
        'SELECT (SELECT COUNT(*) FROM savings_balances b WHERE b.account_id = s.account_id) AS n '
        'FROM savings_balances s WHERE s.id = ?',
        [recordId],
      );
      if (rows.isEmpty) return;
      if ((rows.first['n']! as int) < 2) throw StateError('An account keeps at least one balance');
      await txn.delete('savings_balances', where: 'id = ?', whereArgs: [recordId]);
    });
  }

  Future<void> delete(int id) => _db.delete('savings_accounts', where: 'id = ?', whereArgs: [id]);

  static Map<String, Object?> _columns(SavingsAccountKind kind, String? rawName) {
    final name = rawName?.trim();
    final cleaned = (name == null || name.isEmpty) ? null : name;
    if (cleaned != null && cleaned.length > SavingsAccount.maxNameLength) {
      throw ArgumentError.value(
        rawName,
        'name',
        'must be at most ${SavingsAccount.maxNameLength} characters',
      );
    }
    if (kind == SavingsAccountKind.other && cleaned == null) {
      throw ArgumentError('Other savings need a name');
    }
    return {'kind': kind.dbValue, 'name': cleaned};
  }

  static void _checkBalance(int sen, int recordedOn) {
    if (sen < 0 || sen > Money.maxSen) {
      throw ArgumentError.value(sen, 'balanceSen', 'must be between 0 and ${Money.maxSen}');
    }
    if (recordedOn < 19000101 || recordedOn > 99991231) throw ArgumentError.value(recordedOn, 'recordedOn');
  }
}

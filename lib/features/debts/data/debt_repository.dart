import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';
import '../../bills/data/bill_repository.dart';
import '../../bills/domain/recurrence.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../wallets/data/transfer_repository.dart';
import '../../wallets/domain/transfer.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/debt.dart';
import '../domain/debt_reminders.dart';
import '../domain/payoff.dart';

/// Thrown when a repayment is larger than the amount still owed.
class DebtOverpaymentException implements Exception {
  const DebtOverpaymentException(this.outstandingSen);

  final int outstandingSen;

  @override
  String toString() => 'DebtOverpaymentException(outstanding: $outstandingSen)';
}

/// All SQL for debts and loans.
///
/// What is still owed on a standalone debt is its balance as last set
/// minus repayments (transactions with `debt_id` of the repayment type)
/// recorded since then. A credit card that follows a wallet owes the
/// negative of that wallet's balance; it is paid with a transfer into the
/// card wallet, so card spending is never counted twice.
class DebtRepository {
  DebtRepository(this._db);

  final Database _db;

  static const _kStrategy = 'payoff_strategy';
  static const _kExtra = 'payoff_extra_sen';

  static const _repaymentType = "CASE d.direction WHEN 'borrowed' THEN 'expense' ELSE 'income' END";

  static const _select =
      '''
    SELECT d.*,
      c.id AS c_id, c.type AS c_type, c.system_key AS c_system_key, c.name AS c_name,
      c.icon AS c_icon, c.color AS c_color, c.sort_order AS c_sort_order, c.is_archived AS c_is_archived,
      w.id AS w_id, w.kind AS w_kind, w.system_key AS w_system_key, w.name AS w_name,
      w.color AS w_color, w.opening_balance_sen AS w_opening_balance_sen,
      w.sort_order AS w_sort_order, w.is_archived AS w_is_archived,
      cw.id AS cw_id, cw.kind AS cw_kind, cw.system_key AS cw_system_key, cw.name AS cw_name,
      cw.color AS cw_color, cw.opening_balance_sen AS cw_opening_balance_sen,
      cw.sort_order AS cw_sort_order, cw.is_archived AS cw_is_archived,
      CASE WHEN d.card_wallet_id IS NULL THEN
        d.balance_sen - COALESCE((SELECT SUM(t.amount_sen) FROM transactions t
          WHERE t.debt_id = d.id AND t.id > d.balance_after_id AND t.type = $_repaymentType), 0)
      ELSE
        -(cw.opening_balance_sen
          + COALESCE((SELECT SUM(CASE WHEN t.type = 'income' THEN t.amount_sen ELSE -t.amount_sen END)
                      FROM transactions t WHERE t.wallet_id = cw.id), 0)
          + COALESCE((SELECT SUM(x.amount_sen) FROM transfers x WHERE x.to_wallet_id = cw.id), 0)
          - COALESCE((SELECT SUM(x.amount_sen) FROM transfers x WHERE x.from_wallet_id = cw.id), 0))
      END AS outstanding,
      CASE WHEN d.card_wallet_id IS NULL THEN
        EXISTS (SELECT 1 FROM transactions t WHERE t.debt_id = d.id AND t.type = $_repaymentType
                AND t.occurred_at >= ?1 AND t.occurred_at < ?2)
      ELSE
        EXISTS (SELECT 1 FROM transfers x WHERE x.to_wallet_id = d.card_wallet_id
                AND x.occurred_at >= ?1 AND x.occurred_at < ?2)
      END AS paid_this_month,
      (SELECT b.id FROM bills b WHERE b.debt_id = d.id AND b.is_active = 1 ORDER BY b.id LIMIT 1)
        AS reminder_bill_id
    FROM debts d
    JOIN categories c ON c.id = d.category_id
    JOIN wallets w ON w.id = d.wallet_id
    LEFT JOIN wallets cw ON cw.id = d.card_wallet_id''';

  // ------------------------------------------------------------------- reads

  /// Every debt with what is still owed, oldest first. [now] decides which
  /// month counts as "this month".
  Future<List<DebtStatus>> statuses(DateTime now) => _statuses(_db, now);

  Future<DebtStatus?> statusById(int id, DateTime now) async {
    final list = await _statuses(_db, now, id: id);
    return list.firstOrNull;
  }

  Future<Debt?> byId(int id) async => (await statusById(id, DateTime.now()))?.debt;

  /// Loans and repayments recorded as transactions, newest first.
  Future<List<MoneyTransaction>> payments(int id, {int limit = 12}) =>
      TransactionRepository(_db).forDebt(id, limit: limit);

  /// Payments into a card wallet, newest first.
  Future<List<Transfer>> cardPayments(int cardWalletId, {int limit = 12}) =>
      TransferRepository(_db).into(cardWalletId, limit: limit);

  static Future<List<DebtStatus>> _statuses(DatabaseExecutor db, DateTime now, {int? id}) async {
    final month = AppDates.monthOf(now);
    final rows = await db.rawQuery('$_select ${id == null ? '' : 'WHERE d.id = ?3 '}ORDER BY d.id', [
      AppDates.startOfMonth(month).millisecondsSinceEpoch,
      AppDates.endOfMonth(month).millisecondsSinceEpoch,
      ?id,
    ]);
    final payments = await _repaymentsSince(db, rows, now);
    return [for (final r in rows) _statusFromRow(r, now, payments[r['id']! as int] ?? const [])];
  }

  /// Repayments of every debt in [rows] in the due-tracking window, in two queries.
  static Future<Map<int, List<RepaymentEvent>>> _repaymentsSince(
    DatabaseExecutor db,
    List<Map<String, Object?>> rows,
    DateTime now,
  ) async {
    final result = <int, List<RepaymentEvent>>{};
    if (rows.isEmpty) return result;
    // A little more than the lookback, so the period before the first due date checked is covered.
    final since = DateTime(
      now.year,
      now.month,
      now.day - DueTracker.lookbackDays - 400,
    ).millisecondsSinceEpoch;
    final tx = await db.rawQuery(
      '''SELECT t.debt_id AS debt_id, t.occurred_at AS at, t.amount_sen AS amount
         FROM transactions t JOIN debts d ON d.id = t.debt_id
         WHERE t.occurred_at >= ? AND t.type = $_repaymentType AND d.card_wallet_id IS NULL''',
      [since],
    );
    for (final r in tx) {
      (result[r['debt_id']! as int] ??= []).add(
        RepaymentEvent(DateTime.fromMillisecondsSinceEpoch(r['at']! as int), r['amount']! as int),
      );
    }
    final cards = await db.rawQuery(
      '''SELECT d.id AS debt_id, x.occurred_at AS at, x.amount_sen AS amount
         FROM transfers x JOIN debts d ON d.card_wallet_id = x.to_wallet_id
         WHERE x.occurred_at >= ?''',
      [since],
    );
    for (final r in cards) {
      (result[r['debt_id']! as int] ??= []).add(
        RepaymentEvent(DateTime.fromMillisecondsSinceEpoch(r['at']! as int), r['amount']! as int),
      );
    }
    return result;
  }

  /// What was repaid on debts the user owes in each of the last [months] months (oldest first,
  /// this month last, months without repayments as 0). Repayment transactions and payments to
  /// credit cards that are tracked as debts; archived debts included. Bucketed by local month.
  Future<List<(MonthKey, int)>> repaidByMonth(DateTime now, {int months = 6}) async {
    final first = AppDates.addMonths(AppDates.monthOf(now), -(months - 1));
    final from = AppDates.startOfMonth(first).millisecondsSinceEpoch;
    final to = AppDates.endOfMonth(AppDates.monthOf(now)).millisecondsSinceEpoch;
    final rows = [
      ...await _db.rawQuery(
        '''SELECT t.occurred_at AS at, t.amount_sen AS amount
           FROM transactions t JOIN debts d ON d.id = t.debt_id
           WHERE d.direction = 'borrowed' AND t.type = 'expense' AND d.card_wallet_id IS NULL
             AND t.occurred_at >= ? AND t.occurred_at < ?''',
        [from, to],
      ),
      ...await _db.rawQuery(
        '''SELECT x.occurred_at AS at, x.amount_sen AS amount
           FROM transfers x JOIN debts d ON d.card_wallet_id = x.to_wallet_id
           WHERE x.occurred_at >= ? AND x.occurred_at < ?''',
        [from, to],
      ),
    ];
    final totals = <MonthKey, int>{};
    for (final r in rows) {
      final month = AppDates.monthOf(DateTime.fromMillisecondsSinceEpoch(r['at']! as int));
      totals[month] = (totals[month] ?? 0) + (r['amount']! as int);
    }
    return [
      for (var i = 0; i < months; i++)
        if (AppDates.addMonths(first, i) case final m) (m, totals[m] ?? 0),
    ];
  }

  // ------------------------------------------------------------------ writes

  /// Creates a debt. With [record], the money changing hands now is also
  /// recorded in a wallet: borrowed money as income, lent money as an
  /// expense, both in the built-in "Debts & loans" categories.
  Future<int> create(DebtDraft draft, {LoanRecord? record}) {
    return _db.transaction((txn) async {
      final values = await _newDebtColumns(txn, draft);
      final now = DateTime.now().millisecondsSinceEpoch;
      final id = await txn.insert('debts', {
        ...values,
        'balance_at': now,
        'created_at': now,
        'updated_at': now,
      });
      if (record != null) {
        if (draft.cardWalletId != null || draft.paidInstalments > 0) {
          throw ArgumentError('Only a new loan can be recorded in a wallet');
        }
        final type = draft.direction.loanType;
        final amount = draft.plan == DebtPlan.instalment
            ? draft.principalSen!
            : values['balance_sen']! as int;
        final category = await txn.query(
          'categories',
          columns: ['id'],
          where: 'system_key = ?',
          whereArgs: [type == TransactionType.income ? 'debt_in' : 'debt_out'],
        );
        await TransactionRepository(txn).insert(
          TransactionDraft(
            type: type,
            amountSen: amount,
            categoryId: category.first['id']! as int,
            walletId: record.walletId,
            occurredAt: record.occurredAt,
            note: draft.name.trim(),
          ),
          debtId: id,
        );
      }
      return id;
    });
  }

  /// Updates the details of a debt. Its direction, plan, card link and the
  /// amount owed do not change here (see [updateBalance]).
  Future<void> update(int id, DebtDraft draft) async {
    final debt = await byId(id);
    if (debt == null) throw StateError('Debt $id not found');
    if (draft.direction != debt.direction || draft.plan != debt.plan) {
      throw ArgumentError('Direction and plan cannot change');
    }
    if (debt.followsCard && draft.kind != DebtKind.creditCard) {
      throw ArgumentError('A debt that follows a card wallet stays a credit card');
    }
    _checkKind(draft);
    final payment = switch (debt.plan) {
      DebtPlan.instalment => debt.paymentSen,
      _ => debt.isLent ? null : _optionalAmount(draft.paymentSen, 'paymentSen'),
    };
    await _checkCategoryAndWallet(_db, draft);
    await _db.update(
      'debts',
      {
        'kind': draft.kind.dbValue,
        'name': _validName(draft.name),
        if (debt.plan == DebtPlan.reducing) 'rate_bp': _validRate(draft.rateBp),
        'payment_sen': payment,
        'due_day': debt.isLent ? null : _validDueDay(draft.dueDay),
        'category_id': draft.categoryId,
        'wallet_id': draft.walletId,
        'credit_limit_sen': draft.kind == DebtKind.creditCard
            ? _optionalAmount(draft.creditLimitSen, 'creditLimitSen')
            : null,
        ..._detailColumns(draft, debt.plan),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Archives a debt (hidden from lists, plans and reminders; its history stays) or brings it
  /// back. Archiving pauses its reminder bills.
  Future<void> setArchived(int id, bool archived) => _db.transaction((txn) async {
    final n = await txn.update(
      'debts',
      {'is_archived': archived ? 1 : 0, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (n == 0) throw StateError('Debt $id not found');
    if (archived) await _pauseReminders(txn, id);
  });

  /// Whether the planner may put extra money towards a debt (false for early-settlement penalties).
  Future<void> setExtraAllowed(int id, bool allowed) async {
    final n = await _db.update(
      'debts',
      {'extra_allowed': allowed ? 1 : 0, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (n == 0) throw StateError('Debt $id not found');
  }

  /// Saves the manual payoff order: [ids] first to last. Other debts lose their place.
  Future<void> setPriorities(List<int> ids) => _db.transaction((txn) async {
    await txn.update('debts', {'priority': null});
    for (var i = 0; i < ids.length; i++) {
      await txn.update('debts', {'priority': i}, where: 'id = ?', whereArgs: [ids[i]]);
    }
  });

  /// Sets what is owed now, for example from a statement that includes
  /// interest. Repayments recorded before now no longer reduce it.
  Future<void> updateBalance(int id, int balanceSen) {
    if (balanceSen < 0 || balanceSen > Money.maxSen) {
      throw ArgumentError.value(balanceSen, 'balanceSen', 'must be between 0 and ${Money.maxSen}');
    }
    return _db.transaction((txn) async {
      final rows = await txn.query('debts', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) throw StateError('Debt $id not found');
      final original = rows.first['original_sen'] as int?;
      if (original == null) throw StateError('A card debt follows its wallet balance');
      final now = DateTime.now().millisecondsSinceEpoch;
      // Ids only grow (AUTOINCREMENT), so later repayments have larger ids.
      final last = await txn.rawQuery('SELECT COALESCE(MAX(id), 0) AS id FROM transactions');
      await txn.update(
        'debts',
        {
          'balance_sen': balanceSen,
          'original_sen': balanceSen > original ? balanceSen : original,
          'balance_at': now,
          'balance_after_id': last.first['id']! as int,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      if (balanceSen == 0) await _pauseReminders(txn, id);
    });
  }

  /// Deletes a debt and its reminder bills. Recorded loans and repayments
  /// stay as ordinary transactions.
  Future<void> delete(int id) => _db.transaction((txn) async {
    await txn.delete('bills', where: 'debt_id = ?', whereArgs: [id]);
    await txn.delete('debts', where: 'id = ?', whereArgs: [id]);
  });

  /// Records a repayment (or, for money lent, a repayment received) and
  /// returns the id of the transaction, or of the transfer for a card that
  /// follows a wallet. A reminder bill due by the end of the payment's month
  /// moves on to its next date. Reminders stop once nothing is owed.
  Future<int> pay(int id, {required int amountSen, required int walletId, required DateTime paidAt}) {
    if (amountSen <= 0 || amountSen > Money.maxSen) {
      throw ArgumentError.value(amountSen, 'amountSen', 'must be between 1 and ${Money.maxSen}');
    }
    return _db.transaction((txn) async {
      final status = (await _statuses(txn, paidAt, id: id)).firstOrNull;
      if (status == null) throw StateError('Debt $id not found');
      final debt = status.debt;
      if (debt.followsCard) {
        return TransferRepository(txn).insert(
          TransferDraft(
            fromWalletId: walletId,
            toWalletId: debt.cardWallet!.id,
            amountSen: amountSen,
            occurredAt: paidAt,
            note: debt.name,
          ),
        );
      }
      if (amountSen > status.outstandingSen) throw DebtOverpaymentException(status.outstandingSen);
      final billId = await _reminderDueBy(txn, id, AppDates.endOfMonth(AppDates.monthOf(paidAt)));
      final transactionId = await TransactionRepository(txn).insert(
        TransactionDraft(
          type: debt.direction.repaymentType,
          amountSen: amountSen,
          categoryId: debt.category.id,
          walletId: walletId,
          occurredAt: paidAt,
          note: debt.name,
        ),
        billId: billId,
        debtId: id,
      );
      if (billId != null) await BillRepository.advanceOccurrence(txn, billId);
      await afterRepayment(txn, id);
      return transactionId;
    });
  }

  /// Adds a monthly reminder bill for a debt the user owes, due on its due
  /// day from the first unpaid month (this month unless it is paid, so it can
  /// start overdue), reminding a day before. Returns the bill's id.
  Future<int> createReminder(int id, {required DateTime now}) async {
    final status = await statusById(id, now);
    if (status == null) throw StateError('Debt $id not found');
    final debt = status.debt;
    final payment = debt.paymentSen;
    final dueDay = debt.dueDay;
    if (debt.isLent || debt.followsCard || payment == null || dueDay == null || status.isSettled) {
      throw ArgumentError('This debt cannot have a reminder bill');
    }
    var month = AppDates.monthOf(now);
    if (status.paidThisMonth) month = AppDates.addMonths(month, 1);
    // Start the schedule in a month that has the due day, so a debt due on
    // the 31st keeps its day after short months.
    var nextIndex = 0;
    var start = month;
    if (dueDay > Recurrence.daysInMonth(month.year, month.month)) {
      start = AppDates.addMonths(month, -1);
      nextIndex = 1;
    }
    final at = DateTime.now().millisecondsSinceEpoch;
    return _db.insert('bills', {
      'type': TransactionType.expense.dbValue,
      'name': debt.name,
      'amount_sen': payment,
      'category_id': debt.category.id,
      'wallet_id': debt.wallet.id,
      'frequency': Frequency.monthly.dbValue,
      'interval_count': 1,
      'start_date': start.year * 10000 + start.month * 100 + dueDay,
      'next_index': nextIndex,
      'remind_days': 1,
      'is_active': 1,
      'debt_id': id,
      'created_at': at,
      'updated_at': at,
    });
  }

  /// The payoff planner's saved strategy and extra monthly amount.
  Future<(PayoffStrategy, int)> planSettings() async {
    final rows = await _db.query('settings', where: 'key IN (?, ?)', whereArgs: [_kStrategy, _kExtra]);
    final map = {for (final r in rows) r['key']! as String: r['value']! as String};
    final extra = int.tryParse(map[_kExtra] ?? '') ?? 0;
    return (PayoffStrategy.fromDb(map[_kStrategy]), extra.clamp(0, Money.maxSen));
  }

  Future<void> savePlanSettings(PayoffStrategy strategy, int extraSen) async {
    if (extraSen < 0 || extraSen > Money.maxSen) throw ArgumentError.value(extraSen, 'extraSen');
    final batch = _db.batch();
    batch.insert('settings', {
      'key': _kStrategy,
      'value': strategy.dbValue,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    batch.insert('settings', {
      'key': _kExtra,
      'value': '$extraSen',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await batch.commit(noResult: true);
  }

  static const _kReminders = 'debt_reminders_v1';
  static const _kLastTarget = 'debt_last_target';
  static const _kSettledSeen = 'debt_settled_seen';

  /// The user's debt notification choices.
  Future<DebtReminderSettings> reminderSettings() async =>
      DebtReminderSettings.fromJson(await _setting(_kReminders));

  Future<void> saveReminderSettings(DebtReminderSettings settings) => _put(_kReminders, settings.toJson());

  /// The plan's focus debt when notifications were last planned (for "new focus debt").
  Future<int?> lastTarget() async => int.tryParse(await _setting(_kLastTarget) ?? '');

  Future<void> saveLastTarget(int? id) => _put(_kLastTarget, id?.toString() ?? '');

  /// Settled debts already celebrated; null before the first check.
  Future<Set<int>?> settledSeen() async {
    final raw = await _setting(_kSettledSeen);
    if (raw == null) return null;
    return {for (final part in raw.split(',')) ?int.tryParse(part)};
  }

  Future<void> saveSettledSeen(Set<int> ids) => _put(_kSettledSeen, (ids.toList()..sort()).join(','));

  Future<String?> _setting(String key) async {
    final rows = await _db.query('settings', columns: ['value'], where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> _put(String key, String value) =>
      _db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);

  // ------------------------------------------------- shared with bill payments

  /// Throws [DebtOverpaymentException] if [amountSen] is more than what is
  /// still owed on debt [debtId].
  static Future<void> checkRepayment(DatabaseExecutor txn, int debtId, int amountSen) async {
    final status = (await _statuses(txn, DateTime.now(), id: debtId)).firstOrNull;
    if (status == null || status.debt.followsCard) return;
    if (amountSen > status.outstandingSen) throw DebtOverpaymentException(status.outstandingSen);
  }

  /// Stops the reminders of a debt that has been repaid in full.
  static Future<void> afterRepayment(DatabaseExecutor txn, int debtId) async {
    final status = (await _statuses(txn, DateTime.now(), id: debtId)).firstOrNull;
    if (status != null && status.isSettled) await _pauseReminders(txn, debtId);
  }

  // ----------------------------------------------------------------- helpers

  static Future<void> _pauseReminders(DatabaseExecutor txn, int debtId) => txn.update(
    'bills',
    {'is_active': 0, 'updated_at': DateTime.now().millisecondsSinceEpoch},
    where: 'debt_id = ? AND is_active = 1',
    whereArgs: [debtId],
  );

  /// An active reminder bill of the debt whose next due date is before [end].
  static Future<int?> _reminderDueBy(DatabaseExecutor txn, int debtId, DateTime end) async {
    final rows = await txn.query(
      'bills',
      where: 'debt_id = ? AND is_active = 1',
      whereArgs: [debtId],
      orderBy: 'id',
    );
    for (final r in rows) {
      final due = Recurrence.occurrence(
        AppDates.fromDateKey(r['start_date']! as int),
        Frequency.fromDb(r['frequency']! as String),
        r['interval_count']! as int,
        r['next_index']! as int,
      );
      if (due.isBefore(end)) return r['id']! as int;
    }
    return null;
  }

  static DateTime _dueIn(MonthKey month, int day) {
    final last = Recurrence.daysInMonth(month.year, month.month);
    return DateTime(month.year, month.month, day > last ? last : day);
  }

  Future<Map<String, Object?>> _newDebtColumns(Transaction txn, DebtDraft d) async {
    _checkKind(d);
    await _checkCategoryAndWallet(txn, d);
    final lent = d.direction == DebtDirection.lent;
    if (lent && d.plan != DebtPlan.flexible) throw ArgumentError('Money lent uses the flexible plan');

    int? balance;
    int? original;
    int? payment;
    int? principal;
    int? term;
    var rate = 0;
    final cardWalletId = d.cardWalletId;
    if (cardWalletId != null) {
      if (d.kind != DebtKind.creditCard || lent || d.plan != DebtPlan.reducing) {
        throw ArgumentError('Only a credit card debt can follow a wallet');
      }
      final card = await txn.query('wallets', columns: ['kind'], where: 'id = ?', whereArgs: [cardWalletId]);
      if (card.isEmpty || card.first['kind'] != WalletKind.creditCard.dbValue) {
        throw ArgumentError('Wallet $cardWalletId is not a credit card');
      }
      final taken = await txn.query('debts', where: 'card_wallet_id = ?', whereArgs: [cardWalletId]);
      if (taken.isNotEmpty) throw ArgumentError('Wallet $cardWalletId already has a debt');
      rate = _validRate(d.rateBp);
      payment = _optionalAmount(d.paymentSen, 'paymentSen');
    } else {
      switch (d.plan) {
        case DebtPlan.instalment:
          principal = _requiredAmount(d.principalSen, 'principalSen');
          term = d.termMonths;
          if (term == null || term < 1 || term > Debt.maxTermMonths) {
            throw ArgumentError.value(term, 'termMonths', 'must be between 1 and ${Debt.maxTermMonths}');
          }
          if (d.paidInstalments < 0 || d.paidInstalments >= term) {
            throw ArgumentError.value(d.paidInstalments, 'paidInstalments', 'must be below the term');
          }
          rate = _validRate(d.rateBp);
          original = FlatLoan.totalPayable(principalSen: principal, rateBp: rate, months: term);
          if (original > Money.maxSen) throw ArgumentError.value(original, 'total', 'is too large');
          balance = FlatLoan.remaining(
            principalSen: principal,
            rateBp: rate,
            months: term,
            paid: d.paidInstalments,
          );
          payment = FlatLoan.instalment(principalSen: principal, rateBp: rate, months: term);
        case DebtPlan.reducing:
          balance = _requiredAmount(d.balanceSen, 'balanceSen');
          original = _original(d.originalSen, balance);
          rate = _validRate(d.rateBp);
          payment = _optionalAmount(d.paymentSen, 'paymentSen');
        case DebtPlan.flexible:
          balance = _requiredAmount(d.balanceSen, 'balanceSen');
          original = _original(d.originalSen, balance);
          payment = lent ? null : _optionalAmount(d.paymentSen, 'paymentSen');
      }
    }
    return {
      'direction': d.direction.dbValue,
      'kind': d.kind.dbValue,
      'name': _validName(d.name),
      'plan': d.plan.dbValue,
      'balance_sen': balance,
      'original_sen': original,
      'rate_bp': rate,
      'principal_sen': principal,
      'term_months': term,
      'payment_sen': payment,
      'due_day': lent ? null : _validDueDay(d.dueDay),
      'category_id': d.categoryId,
      'wallet_id': d.walletId,
      'card_wallet_id': cardWalletId,
      'credit_limit_sen': d.kind == DebtKind.creditCard
          ? _optionalAmount(d.creditLimitSen, 'creditLimitSen')
          : null,
      ..._detailColumns(d, d.plan),
    };
  }

  static int _original(int? original, int balance) {
    if (original == null) return balance;
    if (original < balance || original > Money.maxSen) {
      throw ArgumentError.value(original, 'originalSen', 'must be at least the balance');
    }
    return original;
  }

  /// Creditor, type label, note, schedule and the extra-payment flag, validated.
  static Map<String, Object?> _detailColumns(DebtDraft d, DebtPlan plan) {
    final lent = d.direction == DebtDirection.lent;
    final monthlyByDay = d.frequency == Frequency.monthly && d.interval == 1;
    if (d.interval < 1 || d.interval > 12) throw ArgumentError.value(d.interval, 'interval', 'must be 1-12');
    if (plan == DebtPlan.instalment && !monthlyByDay) {
      throw ArgumentError('Instalment loans are paid monthly');
    }
    final first = lent || monthlyByDay ? null : d.firstDue;
    if (!lent && !monthlyByDay && first == null) throw ArgumentError('A first due date is needed');
    return {
      'creditor': _optionalText(d.creditor, Debt.maxCreditorLength, 'creditor'),
      'type_label': d.kind == DebtKind.other
          ? _optionalText(d.typeLabel, Debt.maxTypeLabelLength, 'typeLabel')
          : null,
      'note': _optionalText(d.note, Debt.maxNoteLength, 'note'),
      'frequency': lent ? Frequency.monthly.dbValue : d.frequency.dbValue,
      'interval_count': lent ? 1 : d.interval,
      'first_due': first == null ? null : AppDates.dateKey(first),
      // A schedule with a first date keeps its own day; the due day follows it for monthly ones.
      if (first != null && d.frequency == Frequency.monthly) 'due_day': first.day,
      'extra_allowed': d.extraAllowed ? 1 : 0,
      'is_islamic': d.islamic && !lent ? 1 : 0,
    };
  }

  static String? _optionalText(String? raw, int max, String name) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) return null;
    if (text.length > max) throw ArgumentError.value(raw, name, 'must be at most $max characters');
    return text;
  }

  static void _checkKind(DebtDraft d) {
    if (d.direction == DebtDirection.lent && !DebtKind.lentKinds.contains(d.kind)) {
      throw ArgumentError('Money lent is to a person or other');
    }
  }

  static Future<void> _checkCategoryAndWallet(DatabaseExecutor db, DebtDraft d) async {
    final category = await db.query(
      'categories',
      columns: ['type'],
      where: 'id = ?',
      whereArgs: [d.categoryId],
    );
    if (category.isEmpty || category.first['type'] != d.direction.repaymentType.dbValue) {
      throw ArgumentError('Category ${d.categoryId} does not fit this debt');
    }
    final wallet = await db.query('wallets', columns: ['id'], where: 'id = ?', whereArgs: [d.walletId]);
    if (wallet.isEmpty) throw ArgumentError('Unknown wallet ${d.walletId}');
  }

  static String _validName(String raw) {
    final name = raw.trim();
    if (name.isEmpty || name.length > Debt.maxNameLength) {
      throw ArgumentError.value(raw, 'name', 'must be 1-${Debt.maxNameLength} characters');
    }
    return name;
  }

  static int _validRate(int bp) {
    if (bp < 0 || bp > Debt.maxRateBp) throw ArgumentError.value(bp, 'rateBp', 'must be 0-${Debt.maxRateBp}');
    return bp;
  }

  static int? _validDueDay(int? day) {
    if (day != null && (day < 1 || day > 31)) throw ArgumentError.value(day, 'dueDay', 'must be 1-31');
    return day;
  }

  static int _requiredAmount(int? sen, String name) {
    if (sen == null || sen <= 0 || sen > Money.maxSen) {
      throw ArgumentError.value(sen, name, 'must be between 1 and ${Money.maxSen}');
    }
    return sen;
  }

  static int? _optionalAmount(int? sen, String name) => sen == null ? null : _requiredAmount(sen, name);

  static Wallet _wallet(Map<String, Object?> r, String p) => Wallet.fromRow({
    'id': r['${p}_id'],
    'kind': r['${p}_kind'],
    'system_key': r['${p}_system_key'],
    'name': r['${p}_name'],
    'color': r['${p}_color'],
    'opening_balance_sen': r['${p}_opening_balance_sen'],
    'sort_order': r['${p}_sort_order'],
    'is_archived': r['${p}_is_archived'],
  });

  static DebtStatus _statusFromRow(Map<String, Object?> r, DateTime now, List<RepaymentEvent> repayments) {
    final debt = Debt(
      id: r['id']! as int,
      direction: DebtDirection.fromDb(r['direction']! as String),
      kind: DebtKind.fromDb(r['kind']! as String),
      name: r['name']! as String,
      plan: DebtPlan.fromDb(r['plan']! as String),
      balanceSen: r['balance_sen'] as int?,
      originalSen: r['original_sen'] as int?,
      balanceAt: DateTime.fromMillisecondsSinceEpoch(r['balance_at']! as int),
      rateBp: r['rate_bp']! as int,
      principalSen: r['principal_sen'] as int?,
      termMonths: r['term_months'] as int?,
      paymentSen: r['payment_sen'] as int?,
      dueDay: r['due_day'] as int?,
      category: Category.fromRow({
        'id': r['c_id'],
        'type': r['c_type'],
        'system_key': r['c_system_key'],
        'name': r['c_name'],
        'icon': r['c_icon'],
        'color': r['c_color'],
        'sort_order': r['c_sort_order'],
        'is_archived': r['c_is_archived'],
      }),
      wallet: _wallet(r, 'w'),
      cardWallet: r['cw_id'] == null ? null : _wallet(r, 'cw'),
      creditLimitSen: r['credit_limit_sen'] as int?,
      creditor: r['creditor'] as String?,
      typeLabel: r['type_label'] as String?,
      note: r['note'] as String?,
      frequency: Frequency.fromDb(r['frequency'] as String? ?? 'monthly'),
      interval: r['interval_count'] as int? ?? 1,
      firstDue: r['first_due'] == null ? null : AppDates.fromDateKey(r['first_due']! as int),
      extraAllowed: (r['extra_allowed'] as int? ?? 1) == 1,
      priority: r['priority'] as int?,
      isArchived: (r['is_archived'] as int? ?? 0) == 1,
      isIslamic: (r['is_islamic'] as int? ?? 0) == 1,
    );
    final outstanding = r['outstanding'] as int? ?? 0;
    // A balance entered this month after the due day already reflects this
    // month's payment.
    final day = debt.dueDay;
    final month = AppDates.monthOf(now);
    final coveredByBalance =
        !debt.followsCard &&
        day != null &&
        AppDates.monthOf(debt.balanceAt) == month &&
        debt.balanceAt.day >= _dueIn(month, day).day;
    final owed = outstanding < 0 ? 0 : outstanding;
    final schedule = debt.schedule;
    final due = schedule == null || debt.isArchived
        ? null
        : DueTracker.evaluate(
            schedule: schedule,
            requiredSen: debt.paymentSen,
            outstandingSen: owed,
            // A card's balance is never "set": its history starts when it was added.
            trackedFrom: debt.followsCard
                ? DateTime.fromMillisecondsSinceEpoch(r['created_at']! as int)
                : debt.balanceAt,
            repayments: repayments,
            today: now,
          );
    return DebtStatus(
      debt: debt,
      outstandingSen: owed,
      paidThisMonth: r['paid_this_month'] == 1 || coveredByBalance,
      reminderBillId: r['reminder_bill_id'] as int?,
      due: due,
    );
  }
}

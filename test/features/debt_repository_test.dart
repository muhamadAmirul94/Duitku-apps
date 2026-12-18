import 'package:mybudgetly/features/bills/data/bill_repository.dart';
import 'package:mybudgetly/features/bills/domain/recurrence.dart';
import 'package:mybudgetly/features/categories/data/category_repository.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/debts/domain/payoff.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late DebtRepository debts;
  late WalletRepository wallets;
  late TransactionRepository tx;
  late Category debtOut;
  late Category debtIn;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() async {
    db = await openTestDatabase();
    debts = DebtRepository(db);
    wallets = WalletRepository(db);
    tx = TransactionRepository(db);
    debtOut = (await tx.categories(TransactionType.expense)).firstWhere((c) => c.systemKey == 'debt_out');
    debtIn = (await tx.categories(TransactionType.income)).firstWhere((c) => c.systemKey == 'debt_in');
  });
  tearDown(() => db.close());

  DebtDraft carLoan({int paid = 0, int? dueDay = 5}) => DebtDraft(
    direction: DebtDirection.borrowed,
    kind: DebtKind.car,
    name: ' Car loan ',
    plan: DebtPlan.instalment,
    categoryId: debtOut.id,
    walletId: kCashWalletId,
    principalSen: 5000000,
    rateBp: 350,
    termMonths: 60,
    paidInstalments: paid,
    dueDay: dueDay,
  );

  DebtDraft flexible({
    DebtDirection direction = DebtDirection.borrowed,
    int sen = 50000,
    int? payment,
    int? dueDay,
  }) => DebtDraft(
    direction: direction,
    kind: DebtKind.person,
    name: 'Ali',
    plan: DebtPlan.flexible,
    categoryId: direction == DebtDirection.borrowed ? debtOut.id : debtIn.id,
    walletId: kCashWalletId,
    balanceSen: sen,
    paymentSen: payment,
    dueDay: dueDay,
  );

  Future<DebtStatus> status(int id, {DateTime? at}) async => (await debts.statusById(id, at ?? now))!;

  Future<int> cashBalance() async =>
      (await wallets.balances()).firstWhere((b) => b.wallet.id == kCashWalletId).balanceSen;

  test('a flat-rate loan computes its instalment and what is left', () async {
    final id = await debts.create(carLoan(paid: 12));
    final s = await status(id);
    expect(s.debt.name, 'Car loan');
    expect(s.debt.paymentSen, 97917);
    expect(s.debt.originalSen, 5875000);
    expect(s.outstandingSen, 5875000 - 12 * 97917);
    expect(s.repaidSen, 12 * 97917);
    expect(s.paidThisMonth, isFalse);
    expect(s.isSettled, isFalse);
  });

  test('a repayment is an expense in the debt category and reduces the balance', () async {
    final id = await debts.create(carLoan());
    await debts.pay(id, amountSen: 97917, walletId: kCashWalletId, paidAt: DateTime(2027, 3, 5, 9));
    final s = await status(id);
    expect(s.outstandingSen, 5875000 - 97917);
    expect(s.paidThisMonth, isTrue);
    expect((await status(id, at: DateTime(2027, 4, 1))).paidThisMonth, isFalse);
    final payments = await debts.payments(id);
    expect(payments.single.type, TransactionType.expense);
    expect(payments.single.category.id, debtOut.id);
    expect(payments.single.note, 'Car loan');
    expect(await cashBalance(), -97917);
    final totals = await tx.monthTotals((year: 2027, month: 3));
    expect(totals.expenseSen, 97917);
  });

  test('a repayment cannot exceed what is owed, and nothing is recorded', () async {
    final id = await debts.create(flexible(sen: 50000));
    await expectLater(
      debts.pay(id, amountSen: 50001, walletId: kCashWalletId, paidAt: now),
      throwsA(isA<DebtOverpaymentException>().having((e) => e.outstandingSen, 'outstanding', 50000)),
    );
    expect(await debts.payments(id), isEmpty);
  });

  test('repaying in full settles the debt and stops its reminders', () async {
    final id = await debts.create(flexible(sen: 30000, payment: 10000, dueDay: 20));
    final billId = await debts.createReminder(id, now: now);
    expect((await status(id)).reminderBillId, billId);
    await debts.pay(id, amountSen: 30000, walletId: kCashWalletId, paidAt: now);
    final s = await status(id);
    expect(s.isSettled, isTrue);
    expect(s.reminderBillId, isNull);
    expect((await BillRepository(db).byId(billId))!.isActive, isFalse);
  });

  test('money lent: lending is spending, repayments received are income', () async {
    final id = await debts.create(
      flexible(direction: DebtDirection.lent, sen: 20000),
      record: LoanRecord(walletId: kCashWalletId, occurredAt: now),
    );
    expect(await cashBalance(), -20000);
    expect((await status(id)).outstandingSen, 20000);
    await debts.pay(id, amountSen: 5000, walletId: kCashWalletId, paidAt: now);
    expect((await status(id)).outstandingSen, 15000);
    expect(await cashBalance(), -15000);
    final payments = await debts.payments(id);
    expect(payments.map((t) => t.type), [TransactionType.income, TransactionType.expense]);
    expect(payments.first.category.id, debtIn.id);
    expect(payments.last.category.id, debtOut.id);
  });

  test('borrowed money can be recorded as money in without counting as a repayment', () async {
    final id = await debts.create(
      flexible(sen: 40000),
      record: LoanRecord(walletId: kCashWalletId, occurredAt: now),
    );
    expect(await cashBalance(), 40000);
    expect((await status(id)).outstandingSen, 40000);
    final loan = (await debts.payments(id)).single;
    expect(loan.type, TransactionType.income);
    expect(loan.category.id, debtIn.id);
  });

  test('only a new loan can be recorded in a wallet', () async {
    await expectLater(
      debts.create(
        carLoan(paid: 3),
        record: LoanRecord(walletId: kCashWalletId, occurredAt: now),
      ),
      throwsArgumentError,
    );
    expect(await debts.statuses(now), isEmpty);
  });

  test('updating the balance replaces earlier repayments', () async {
    final id = await debts.create(flexible(sen: 100000));
    await debts.pay(id, amountSen: 10000, walletId: kCashWalletId, paidAt: now);
    await debts.updateBalance(id, 95000);
    expect((await status(id)).outstandingSen, 95000);
    await debts.pay(id, amountSen: 5000, walletId: kCashWalletId, paidAt: now);
    final s = await status(id);
    expect(s.outstandingSen, 90000);
    expect(s.debt.originalSen, 100000);
    await debts.updateBalance(id, 120000);
    expect((await status(id)).debt.originalSen, 120000);
    expect(() => debts.updateBalance(id, -1), throwsArgumentError);
  });

  test('deleting a repayment transaction restores the balance', () async {
    final id = await debts.create(flexible());
    final paymentId = await debts.pay(id, amountSen: 20000, walletId: kCashWalletId, paidAt: now);
    await tx.delete(paymentId);
    expect((await status(id)).outstandingSen, 50000);
  });

  group('reminder bills', () {
    test('start at the next unpaid due date', () async {
      final id = await debts.create(carLoan(dueDay: 25));
      final bills = BillRepository(db);
      final bill = (await bills.byId(await debts.createReminder(id, now: now)))!;
      expect(bill.nextDue, DateTime(2027, 3, 25));
      expect(bill.amountSen, 97917);
      expect(bill.debtId, id);
      expect(bill.remindDaysBefore, 1);
      expect(bill.category.id, debtOut.id);

      // This month's payment is still owed, so the reminder starts overdue.
      final early = await debts.create(carLoan(dueDay: 5));
      expect((await bills.byId(await debts.createReminder(early, now: now)))!.nextDue, DateTime(2027, 3, 5));

      // Once this month is paid, it starts next month.
      final paid = await debts.create(carLoan(dueDay: 5));
      await debts.pay(paid, amountSen: 100, walletId: kCashWalletId, paidAt: now);
      expect((await bills.byId(await debts.createReminder(paid, now: now)))!.nextDue, DateTime(2027, 4, 5));
    });

    test('a balance entered after this month\'s due day counts as paid for the month', () async {
      final today = DateTime.now();
      final id = await debts.create(carLoan(dueDay: 1));
      final s = await status(id, at: today);
      expect(s.paidThisMonth, today.day >= 1);
      final bill = (await BillRepository(db).byId(await debts.createReminder(id, now: today)))!;
      expect(bill.nextDue, DateTime(today.year, today.month + 1, 1));
      // Next month, nothing has been paid yet.
      expect((await status(id, at: DateTime(today.year, today.month + 1, 15))).paidThisMonth, isFalse);
    });

    test('keep the 31st after short months', () async {
      final id = await debts.create(carLoan(dueDay: 31));
      final bill = (await BillRepository(db)
          .byId(await debts.createReminder(id, now: DateTime(2027, 2, 3))))!;
      expect(bill.nextDue, DateTime(2027, 2, 28));
      expect(bill.followingDue, DateTime(2027, 3, 31));
    });

    test('paying the debt moves the reminder on, once a month', () async {
      final id = await debts.create(carLoan(dueDay: 25));
      final bills = BillRepository(db);
      final billId = await debts.createReminder(id, now: now);
      await debts.pay(id, amountSen: 97917, walletId: kCashWalletId, paidAt: now);
      expect((await bills.byId(billId))!.nextDue, DateTime(2027, 4, 25));
      expect((await debts.payments(id)).single.id, (await bills.payments(billId)).single.id);
      // An extra payment in March does not skip April's reminder.
      await debts.pay(id, amountSen: 1000, walletId: kCashWalletId, paidAt: now);
      expect((await bills.byId(billId))!.nextDue, DateTime(2027, 4, 25));
    });

    test('paying the reminder bill repays the debt', () async {
      final id = await debts.create(flexible(sen: 30000, payment: 10000, dueDay: 20));
      final bills = BillRepository(db);
      final billId = await debts.createReminder(id, now: now);
      await bills.pay(billId, amountSen: 10000, walletId: kCashWalletId, paidAt: now);
      expect((await status(id)).outstandingSen, 20000);
      await expectLater(
        bills.pay(billId, amountSen: 25000, walletId: kCashWalletId, paidAt: now),
        throwsA(isA<DebtOverpaymentException>()),
      );
      await bills.pay(billId, amountSen: 20000, walletId: kCashWalletId, paidAt: now);
      expect((await status(id)).isSettled, isTrue);
      expect((await bills.byId(billId))!.isActive, isFalse);
    });

    test('need a payment and due day, and are not for money lent', () async {
      final noDay = await debts.create(flexible(payment: 1000));
      expect(() => debts.createReminder(noDay, now: now), throwsArgumentError);
      final lent = await debts.create(flexible(direction: DebtDirection.lent));
      expect(() => debts.createReminder(lent, now: now), throwsArgumentError);
    });
  });

  group('credit card that follows a wallet', () {
    late int cardId;
    late int bankId;

    setUp(() async {
      cardId = await wallets.create(
        const WalletDraft(
          kind: WalletKind.creditCard,
          name: 'Visa',
          colorValue: 0,
          openingBalanceSen: -300000,
        ),
      );
      bankId = await wallets.create(
        const WalletDraft(kind: WalletKind.bank, name: 'Bank', colorValue: 0, openingBalanceSen: 500000),
      );
    });

    DebtDraft card({int? walletId}) => DebtDraft(
      direction: DebtDirection.borrowed,
      kind: DebtKind.creditCard,
      name: 'Visa',
      plan: DebtPlan.reducing,
      categoryId: debtOut.id,
      walletId: bankId,
      cardWalletId: walletId ?? cardId,
      rateBp: 1800,
      paymentSen: 20000,
      creditLimitSen: 1000000,
    );

    test('owes the negative card balance and is paid by transfer', () async {
      final id = await debts.create(card());
      expect((await status(id)).outstandingSen, 300000);
      await tx.insert(
        TransactionDraft(
          type: TransactionType.expense,
          amountSen: 5000,
          categoryId: (await tx.categories(TransactionType.expense)).first.id,
          walletId: cardId,
          occurredAt: now,
        ),
      );
      expect((await status(id)).outstandingSen, 305000);
      await debts.pay(id, amountSen: 305000, walletId: bankId, paidAt: now);
      final s = await status(id);
      expect(s.outstandingSen, 0);
      expect(s.paidThisMonth, isTrue);
      expect(s.isSettled, isFalse);
      expect((await debts.cardPayments(cardId)).single.amountSen, 305000);
      // The payment is a transfer: only the card purchase is an expense.
      expect((await tx.monthTotals((year: 2027, month: 3))).expenseSen, 5000);
      expect(await debts.payments(id), isEmpty);
    });

    test('a card wallet can have only one debt and must be a card', () async {
      await debts.create(card());
      expect(() => debts.create(card()), throwsArgumentError);
      expect(() => debts.create(card(walletId: bankId)), throwsArgumentError);
    });
  });

  test('validation', () async {
    expect(
      () => debts.create(
        DebtDraft(
          direction: DebtDirection.lent,
          kind: DebtKind.car,
          name: 'x',
          plan: DebtPlan.flexible,
          categoryId: debtIn.id,
          walletId: kCashWalletId,
          balanceSen: 100,
        ),
      ),
      throwsArgumentError,
    );
    // Repayments of money lent are income, so an expense category is refused.
    expect(
      () => debts.create(
        DebtDraft(
          direction: DebtDirection.lent,
          kind: DebtKind.person,
          name: 'x',
          plan: DebtPlan.flexible,
          categoryId: debtOut.id,
          walletId: kCashWalletId,
          balanceSen: 100,
        ),
      ),
      throwsArgumentError,
    );
    expect(() => debts.create(carLoan(paid: 60)), throwsArgumentError);
    expect(() => debts.create(flexible(sen: 0)), throwsArgumentError);
    expect(() => debts.create(flexible(dueDay: 32)), throwsArgumentError);
    expect(await debts.statuses(now), isEmpty);
  });

  test('editing keeps the balance; plan and direction are fixed', () async {
    final id = await debts.create(carLoan(paid: 2));
    await debts.update(
      id,
      DebtDraft(
        direction: DebtDirection.borrowed,
        kind: DebtKind.personal,
        name: 'Proton',
        plan: DebtPlan.instalment,
        categoryId: debtOut.id,
        walletId: kCashWalletId,
        dueDay: 28,
        paymentSen: 1,
      ),
    );
    final s = await status(id);
    expect(s.debt.name, 'Proton');
    expect(s.debt.kind, DebtKind.personal);
    expect(s.debt.dueDay, 28);
    expect(s.debt.paymentSen, 97917);
    expect(s.outstandingSen, 5875000 - 2 * 97917);
    expect(() => debts.update(id, flexible()), throwsArgumentError);
  });

  test('deleting a debt removes its reminder and keeps the transactions', () async {
    final id = await debts.create(flexible(payment: 1000, dueDay: 20));
    final billId = await debts.createReminder(id, now: now);
    final paymentId = await debts.pay(id, amountSen: 1000, walletId: kCashWalletId, paidAt: now);
    await debts.delete(id);
    expect(await debts.statuses(now), isEmpty);
    expect(await BillRepository(db).byId(billId), isNull);
    expect(await tx.byId(paymentId), isNotNull);
  });

  test('wallets and categories used by a debt cannot be deleted', () async {
    final bankId = await wallets.create(
      const WalletDraft(kind: WalletKind.bank, name: 'Bank', colorValue: 0, openingBalanceSen: 0),
    );
    final categories = CategoryRepository(db);
    final customId = await categories.create(
      TransactionType.expense,
      const CategoryDraft(name: 'Loans', iconKey: 'other', colorValue: 0),
    );
    await debts.create(
      DebtDraft(
        direction: DebtDirection.borrowed,
        kind: DebtKind.other,
        name: 'x',
        plan: DebtPlan.flexible,
        categoryId: customId,
        walletId: bankId,
        balanceSen: 100,
      ),
    );
    expect(await wallets.usageCount(bankId), 1);
    expect(() => wallets.delete(bankId), throwsA(isA<WalletInUseException>()));
    expect(() => categories.delete(customId), throwsA(isA<CategoryInUseException>()));
  });

  test('payoff plan settings are saved', () async {
    expect(await debts.planSettings(), (PayoffStrategy.avalanche, 0));
    await debts.savePlanSettings(PayoffStrategy.snowball, 25000);
    expect(await debts.planSettings(), (PayoffStrategy.snowball, 25000));
  });

  group('Phase 11 details', () {
    DebtDraft business({
      Frequency frequency = Frequency.monthly,
      int interval = 1,
      DateTime? firstDue,
      int? dueDay = 5,
      int? original,
      bool extraAllowed = true,
      DebtKind kind = DebtKind.business,
      String? typeLabel,
    }) => DebtDraft(
      direction: DebtDirection.borrowed,
      kind: kind,
      name: 'Stock loan',
      plan: DebtPlan.reducing,
      categoryId: debtOut.id,
      walletId: kCashWalletId,
      balanceSen: 1000000,
      originalSen: original,
      rateBp: 800,
      paymentSen: 100000,
      dueDay: dueDay,
      creditor: '  Bank Rakyat ',
      typeLabel: typeLabel,
      note: 'Shop renovation',
      frequency: frequency,
      interval: interval,
      firstDue: firstDue,
      extraAllowed: extraAllowed,
    );

    test('creditor, note, original amount and the extra-payment flag are saved', () async {
      final id = await debts.create(business(original: 1500000, extraAllowed: false));
      final d = (await status(id)).debt;
      expect(d.kind, DebtKind.business);
      expect(d.creditor, 'Bank Rakyat');
      expect(d.note, 'Shop renovation');
      expect(d.originalSen, 1500000);
      expect(d.extraAllowed, isFalse);
      expect((await status(id)).repaidSen, 500000);
      // The type label is only kept for "Other".
      expect(d.typeLabel, isNull);
      final other = await debts.create(business(kind: DebtKind.other, typeLabel: 'Tax instalment'));
      expect((await status(other)).debt.typeLabel, 'Tax instalment');
    });

    test('an original amount below the balance, or a missing first date, is refused', () async {
      expect(() => debts.create(business(original: 999999)), throwsArgumentError);
      expect(() => debts.create(business(frequency: Frequency.weekly, interval: 2)), throwsArgumentError);
      expect(
        () => debts.create(
          DebtDraft(
            direction: DebtDirection.borrowed,
            kind: DebtKind.car,
            name: 'Car',
            plan: DebtPlan.instalment,
            categoryId: debtOut.id,
            walletId: kCashWalletId,
            principalSen: 100000,
            termMonths: 12,
            frequency: Frequency.weekly,
            firstDue: DateTime(2027, 1, 1),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('a fortnightly debt: monthly commitment and due dates follow its schedule', () async {
      final id = await debts.create(
        business(frequency: Frequency.weekly, interval: 2, firstDue: DateTime(2027, 2, 26), dueDay: null),
      );
      final s = await status(id);
      expect(s.debt.monthlyPaymentSen, 216667);
      // 26 Feb was missed (tracking started before it); next is 12 March.
      expect(s.due!.overdueSince, DateTime(2027, 2, 26));
      expect(s.due!.nextDue, DateTime(2027, 3, 12));
      expect(s.state, DebtState.overdue);
      await debts.pay(id, amountSen: 100000, walletId: kCashWalletId, paidAt: DateTime(2027, 3, 1));
      final after = await status(id);
      expect(after.due!.isOverdue, isFalse);
      expect(after.state, DebtState.active);
      expect(after.outstandingSen, 900000);
      // One payment, one transaction: the repayment is never counted twice.
      expect(await db.query('transactions', where: 'debt_id = ?', whereArgs: [id]), hasLength(1));
    });

    test('a quarterly due date keeps the day of the first date as the due day', () async {
      final id = await debts.create(
        business(frequency: Frequency.monthly, interval: 3, firstDue: DateTime(2027, 4, 20)),
      );
      final d = (await status(id)).debt;
      expect(d.dueDay, 20);
      expect(d.monthlyPaymentSen, 33334);
      expect((await status(id)).due!.nextDue, DateTime(2027, 4, 20));
    });

    test('edits change the schedule and details', () async {
      final id = await debts.create(business());
      await debts.update(
        id,
        business(
          frequency: Frequency.yearly,
          firstDue: DateTime(2027, 12, 1),
        ).copyForTest(creditor: 'Agrobank'),
      );
      final d = (await status(id)).debt;
      expect(d.frequency, Frequency.yearly);
      expect(d.firstDue, DateTime(2027, 12, 1));
      expect(d.creditor, 'Agrobank');
    });

    test('archiving hides the due state, pauses reminders and can be undone', () async {
      final id = await debts.create(business());
      final bill = await debts.createReminder(id, now: now);
      await debts.setArchived(id, true);
      final s = await status(id);
      expect(s.state, DebtState.archived);
      expect(s.due, isNull);
      expect(s.isOpen, isFalse);
      expect((await db.query('bills', where: 'id = ?', whereArgs: [bill])).single['is_active'], 0);
      await debts.setArchived(id, false);
      expect((await status(id)).state, isNot(DebtState.archived));
      // Archived debts keep their payments.
      expect(await db.query('debts'), hasLength(1));
    });

    test('settled debts are not due', () async {
      final id = await debts.create(flexible(payment: 10000, dueDay: 1));
      await debts.pay(id, amountSen: 50000, walletId: kCashWalletId, paidAt: now);
      final s = await status(id);
      expect(s.state, DebtState.settled);
      expect(s.due, isNull);
    });

    test('manual priorities and the extra-payment flag', () async {
      final a = await debts.create(business());
      final b = await debts.create(business());
      await debts.setPriorities([b, a]);
      expect((await status(a)).debt.priority, 1);
      expect((await status(b)).debt.priority, 0);
      await debts.setPriorities([a]);
      expect((await status(b)).debt.priority, isNull);
      await debts.setExtraAllowed(a, false);
      expect((await status(a)).debt.extraAllowed, isFalse);
    });

    test('remaining instalments round up', () async {
      final id = await debts.create(flexible(sen: 25000, payment: 10000));
      expect((await status(id)).remainingInstalments, 3);
    });
  });
}

extension on DebtDraft {
  DebtDraft copyForTest({String? creditor}) => DebtDraft(
    direction: direction,
    kind: kind,
    name: name,
    plan: plan,
    categoryId: categoryId,
    walletId: walletId,
    balanceSen: balanceSen,
    rateBp: rateBp,
    paymentSen: paymentSen,
    dueDay: dueDay,
    creditor: creditor ?? this.creditor,
    note: note,
    frequency: frequency,
    interval: interval,
    firstDue: firstDue,
    extraAllowed: extraAllowed,
  );
}

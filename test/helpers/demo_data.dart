import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mybudgetly/core/utils/date_utils.dart';
import 'package:mybudgetly/features/bills/data/bill_repository.dart';
import 'package:mybudgetly/features/bills/domain/bill.dart';
import 'package:mybudgetly/features/bills/domain/recurrence.dart';
import 'package:mybudgetly/features/budgets/data/budget_repository.dart';
import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/debts/domain/payoff.dart';
import 'package:mybudgetly/features/networth/data/asset_repository.dart';
import 'package:mybudgetly/features/networth/domain/asset.dart';
import 'package:mybudgetly/features/savings/data/goal_repository.dart';
import 'package:mybudgetly/features/savings/data/savings_account_repository.dart';
import 'package:mybudgetly/features/savings/domain/goal.dart';
import 'package:mybudgetly/features/savings/domain/savings_account.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/transfer_repository.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/transfer.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';

import 'test_app.dart';

/// "Now" for [seedDemo] data.
final demoNow = DateTime(2026, 12, 16, 10);

/// A realistic household (wallets, six months of history, budgets, bills, goals and debts) for
/// layout, accessibility and screenshot tests.
Future<void> seedDemo(Database db, {String lang = 'en', String theme = 'light'}) async {
  await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
  await db.insert('settings', {'key': 'language', 'value': lang});
  await db.insert('settings', {'key': 'theme_mode', 'value': theme});
  // The demo is a Malaysian household.
  await db.insert('settings', {'key': 'country', 'value': 'MY'});
  // Islamic finance on, so zakat and profit-rate wording are laid out too.
  await db.insert('settings', {'key': 'islamic_options', 'value': 'true'});
  await db.insert('settings', {
    'key': 'zakat_v1',
    'value': '{"nisab":2400000,"haul":20270110,"business":0,"other":0,"deduct":0}',
  });
  await db.insert('profile', {
    'id': 1,
    'name': 'Nur Aisyah',
    'avatar_color': 0xFF10B981,
    'created_at': 0,
    'updated_at': 0,
  });
  final w = WalletRepository(db);
  final maybank = await w.create(
    const WalletDraft(
      kind: WalletKind.bank,
      name: 'Maybank',
      colorValue: 0xFFF59E0B,
      openingBalanceSen: 845000,
    ),
  );
  final tng = await w.create(
    const WalletDraft(
      kind: WalletKind.ewallet,
      name: "Touch 'n Go",
      colorValue: 0xFF3B82F6,
      openingBalanceSen: 262000,
    ),
  );
  final card = await w.create(
    const WalletDraft(
      kind: WalletKind.creditCard,
      name: 'CIMB Visa',
      colorValue: 0xFFF43F5E,
      openingBalanceSen: -52230,
    ),
  );
  final tx = TransactionRepository(db);
  final exp = await tx.categories(TransactionType.expense);
  final inc = await tx.categories(TransactionType.income);
  int cat(List<Category> l, String key) => l.firstWhere((c) => c.systemKey == key).id;
  Future<void> add(TransactionType t, int sen, int c, int wallet, DateTime at, [String? note]) => tx.insert(
    TransactionDraft(type: t, amountSen: sen, categoryId: c, walletId: wallet, occurredAt: at, note: note),
  );
  const e = TransactionType.expense;
  // Six months of history for the charts.
  final monthly = [(7, 330000), (8, 362000), (9, 298000), (10, 341000), (11, 317000)];
  for (final (m, spend) in monthly) {
    await add(TransactionType.income, 520000, cat(inc, 'salary'), maybank, DateTime(2026, m, 1, 9), 'Gaji');
    await add(e, spend * 40 ~/ 100, cat(exp, 'bills'), maybank, DateTime(2026, m, 5, 9));
    await add(e, spend * 25 ~/ 100, cat(exp, 'food'), maybank, DateTime(2026, m, 12, 13));
    await add(e, spend * 20 ~/ 100, cat(exp, 'groceries'), maybank, DateTime(2026, m, 15, 18));
    await add(e, spend * 15 ~/ 100, cat(exp, 'transport'), tng, DateTime(2026, m, 20, 8));
  }
  await add(TransactionType.income, 520000, cat(inc, 'salary'), maybank, DateTime(2026, 12, 1, 9), 'Gaji');
  await add(
    TransactionType.income,
    45000,
    cat(inc, 'other_income'),
    maybank,
    DateTime(2026, 12, 9, 9),
    'Freelance',
  );
  await add(e, 2350, cat(exp, 'food'), kCashWalletId, DateTime(2026, 12, 16, 8, 30), 'Nasi lemak');
  await add(e, 1590, cat(exp, 'food'), tng, DateTime(2026, 12, 15, 13), 'Kopi');
  await add(e, 18640, cat(exp, 'groceries'), maybank, DateTime(2026, 12, 14, 18), 'Mydin');
  await add(e, 6000, cat(exp, 'transport'), tng, DateTime(2026, 12, 13, 8), 'Petrol');
  await add(e, 15840, cat(exp, 'bills'), maybank, DateTime(2026, 12, 6, 9), 'TNB');
  await add(e, 12900, cat(exp, 'bills'), maybank, DateTime(2026, 12, 7, 9), 'Unifi');
  await add(e, 18990, cat(exp, 'shopping'), card, DateTime(2026, 12, 11, 20), 'Shopee');
  await add(e, 42750, cat(exp, 'food'), maybank, DateTime(2026, 12, 10, 20));
  await TransferRepository(db).insert(
    TransferDraft(
      fromWalletId: maybank,
      toWalletId: kCashWalletId,
      amountSen: 30000,
      occurredAt: DateTime(2026, 12, 2),
    ),
  );
  final b = BudgetRepository(db);
  const start = (year: 2026, month: 12);
  await b.create(const BudgetDraft(categoryId: null, amountSen: 450000, rollover: false), startMonth: start);
  await b.create(
    BudgetDraft(categoryId: cat(exp, 'food'), amountSen: 60000, rollover: false),
    startMonth: start,
  );
  await b.create(
    BudgetDraft(categoryId: cat(exp, 'transport'), amountSen: 40000, rollover: false),
    startMonth: start,
  );
  await b.create(
    BudgetDraft(categoryId: cat(exp, 'shopping'), amountSen: 15000, rollover: false),
    startMonth: start,
  );
  final bills = BillRepository(db);
  Future<void> bill(
    String name,
    int sen,
    String key,
    DateTime due, {
    TransactionType type = TransactionType.expense,
  }) => bills.create(
    BillDraft(
      type: type,
      name: name,
      amountSen: sen,
      categoryId: cat(type == TransactionType.expense ? exp : inc, key),
      walletId: maybank,
      frequency: Frequency.monthly,
      interval: 1,
      nextDue: due,
      remindDaysBefore: 1,
    ),
  );
  await bill('Air Selangor', 3250, 'bills', DateTime(2026, 12, 17));
  await bill('Unifi', 12900, 'bills', DateTime(2027, 1, 7));
  await bill('Netflix', 5500, 'entertainment', DateTime(2026, 12, 28));
  await bill('Sewa rumah', 120000, 'bills', DateTime(2027, 1, 3));
  await bill('Gaji', 520000, 'salary', DateTime(2027, 1, 1), type: TransactionType.income);
  final g = GoalRepository(db);
  await g.create(
    GoalDraft(
      kind: GoalKind.hariRaya,
      name: 'Raya 2027',
      targetSen: 250000,
      targetDate: AppDates.dateKey(DateTime(2027, 3, 10)),
    ),
    alreadySavedSen: 80000,
    now: demoNow,
  );
  await g.create(
    GoalDraft(
      kind: GoalKind.emergency,
      name: 'Emergency fund',
      targetSen: 1500000,
      targetDate: AppDates.dateKey(DateTime(2027, 12, 31)),
    ),
    alreadySavedSen: 580000,
    now: demoNow,
  );
  final d = DebtRepository(db);
  await d.create(
    DebtDraft(
      direction: DebtDirection.borrowed,
      kind: DebtKind.car,
      name: 'Proton Saga',
      plan: DebtPlan.instalment,
      categoryId: cat(exp, 'debt_out'),
      walletId: maybank,
      principalSen: 3500000,
      rateBp: 330,
      termMonths: 84,
      paidInstalments: 26,
      dueDay: 7,
      islamic: true,
    ),
  );
  await d.create(
    DebtDraft(
      direction: DebtDirection.borrowed,
      kind: DebtKind.ptptn,
      name: 'PTPTN',
      plan: DebtPlan.instalment,
      categoryId: cat(exp, 'debt_out'),
      walletId: maybank,
      principalSen: 2800000,
      rateBp: 100,
      termMonths: 180,
      paidInstalments: 40,
      dueDay: 25,
    ),
  );
  final personal = await d.create(
    DebtDraft(
      direction: DebtDirection.borrowed,
      kind: DebtKind.personal,
      name: lang == 'ms' ? 'Pinjaman peribadi' : 'Personal loan',
      creditor: 'Bank Rakyat',
      plan: DebtPlan.reducing,
      categoryId: cat(exp, 'debt_out'),
      walletId: maybank,
      balanceSen: 1200000,
      originalSen: 2000000,
      rateBp: 650,
      paymentSen: 45000,
      dueDay: 10,
    ),
  );
  final bnpl = await d.create(
    DebtDraft(
      direction: DebtDirection.borrowed,
      kind: DebtKind.bnpl,
      name: 'Atome',
      plan: DebtPlan.flexible,
      categoryId: cat(exp, 'debt_out'),
      walletId: maybank,
      balanceSen: 60000,
      paymentSen: 20000,
      dueDay: 20,
    ),
  );
  // Tracking dates fixed to the demo calendar: the personal loan missed 10 December.
  await db.update('debts', {
    'balance_at': DateTime(2026, 12, 8).millisecondsSinceEpoch,
    'created_at': DateTime(2026, 12, 8).millisecondsSinceEpoch,
  });
  for (final id in [personal, bnpl]) {
    await db.update(
      'debts',
      {'balance_at': DateTime(2026, 11, 15).millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  // November's Atome payment, so only the personal loan is overdue.
  await d.pay(bnpl, amountSen: 20000, walletId: maybank, paidAt: DateTime(2026, 11, 20, 12));
  await d.savePlanSettings(PayoffStrategy.avalanche, 30000);

  // Long-term savings and hand-valued assets, for net worth.
  final ms = lang == 'ms';
  final sa = SavingsAccountRepository(db);
  final epf = await sa.create(SavingsAccountKind.epf, balanceSen: 4210000, recordedOn: 20260701);
  await sa.recordBalance(epf, balanceSen: 4485000, recordedOn: 20261001);
  final a = AssetRepository(db);
  final house = await a.create(
    AssetKind.property,
    name: ms ? 'Rumah teres Shah Alam' : 'Terrace house, Shah Alam',
    valueSen: 42000000,
    recordedOn: 20260115,
  );
  await a.recordValue(house, valueSen: 43500000, recordedOn: 20261101);
  final car = await a.create(AssetKind.vehicle, name: 'Proton Saga', valueSen: 3300000, recordedOn: 20260115);
  await a.recordValue(car, valueSen: 3050000, recordedOn: 20261101);
  final gold = await a.create(
    AssetKind.gold,
    name: ms ? 'Syiling emas 20 g' : 'Gold coins 20 g',
    valueSen: 820000,
    recordedOn: 20260601,
  );
  await a.recordValue(gold, valueSen: 910000, recordedOn: 20261201);
  await a.create(
    AssetKind.otherLiability,
    name: ms ? 'Pinjaman daripada ibu' : 'Loan from Mum',
    valueSen: 300000,
    recordedOn: 20260901,
  );
}

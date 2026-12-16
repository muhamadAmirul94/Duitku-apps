import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_utils.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../wallets/domain/wallet.dart';
import 'recurrence.dart';

/// A repeating bill or subscription (expense) or repeating income such as a
/// salary. Paying it records an ordinary transaction and moves it to the
/// next due date.
@immutable
class Bill {
  const Bill({
    required this.id,
    required this.type,
    required this.name,
    required this.amountSen,
    required this.category,
    required this.wallet,
    required this.frequency,
    required this.interval,
    required this.startDate,
    required this.nextIndex,
    required this.remindDaysBefore,
    required this.isActive,
    this.debtId,
  });

  static const int maxNameLength = 40;
  static const int maxInterval = 12;

  final int id;
  final TransactionType type;
  final String name;

  /// Usual amount; the actual amount can differ each time it is paid.
  final int amountSen;
  final Category category;
  final Wallet wallet;
  final Frequency frequency;
  final int interval;

  /// First due date of the schedule.
  final DateTime startDate;

  /// Number of occurrences already paid or skipped.
  final int nextIndex;

  /// Null means no reminder; 0 means on the due date.
  final int? remindDaysBefore;

  /// Paused bills are listed separately and get no reminders.
  final bool isActive;

  /// Set when the bill is the monthly reminder for a debt: paying it also
  /// records a repayment of that debt.
  final int? debtId;

  bool get isIncome => type == TransactionType.income;

  DateTime get nextDue => Recurrence.occurrence(startDate, frequency, interval, nextIndex);

  /// The due date after [nextDue].
  DateTime get followingDue => Recurrence.occurrence(startDate, frequency, interval, nextIndex + 1);

  /// Calendar days from [today] to the next due date; negative when overdue.
  int daysUntilDue(DateTime today) => AppDates.daysBetween(today, nextDue);

  BillTiming timing(DateTime today) {
    final days = daysUntilDue(today);
    if (days < 0) return BillTiming.overdue;
    if (days == 0) return BillTiming.today;
    if (days <= BillTiming.soonDays) return BillTiming.soon;
    return BillTiming.later;
  }

  @override
  bool operator ==(Object other) => other is Bill && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

enum BillTiming {
  overdue,
  today,
  soon,
  later;

  /// "Due soon" means within this many days.
  static const int soonDays = 7;

  bool get needsAttention => this != BillTiming.later;
}

/// Values for creating or editing a bill.
@immutable
class BillDraft {
  const BillDraft({
    required this.type,
    required this.name,
    required this.amountSen,
    required this.categoryId,
    required this.walletId,
    required this.frequency,
    required this.interval,
    required this.nextDue,
    required this.remindDaysBefore,
    this.isActive = true,
  });

  final TransactionType type;
  final String name;
  final int amountSen;
  final int categoryId;
  final int walletId;
  final Frequency frequency;
  final int interval;

  /// The next date the bill is due. For a new bill, its first due date.
  final DateTime nextDue;
  final int? remindDaysBefore;
  final bool isActive;
}

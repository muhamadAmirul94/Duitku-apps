import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';

enum GoalKind {
  emergency('emergency'),
  hariRaya('hari_raya'),
  wedding('wedding'),
  hajj('hajj'),
  house('house'),
  education('education'),
  travel('travel'),
  vehicle('vehicle'),
  gadget('gadget'),
  other('other');

  const GoalKind(this.dbValue);

  final String dbValue;

  static GoalKind fromDb(String value) => values.firstWhere((k) => k.dbValue == value, orElse: () => other);

  /// The kinds to offer: Hajj / Umrah only with Islamic options on, plus [keep] (an existing goal's
  /// kind) so editing never hides what the user already has.
  static List<GoalKind> offered({required bool islamic, GoalKind? keep}) => [
    for (final k in values)
      if (k != hajj || islamic || k == keep) k,
  ];
}

/// Something the user is saving for.
@immutable
class Goal {
  const Goal({
    required this.id,
    required this.kind,
    required this.name,
    required this.targetSen,
    required this.targetDate,
    required this.walletId,
    required this.archivedAt,
    required this.createdAt,
  });

  static const maxNameLength = 40;

  final int id;
  final GoalKind kind;
  final String name;
  final int targetSen;

  /// The day the user wants to reach the target by, as `yyyymmdd`, or null.
  final int? targetDate;

  /// Where the savings are kept. Money added to the goal can be moved here
  /// from another wallet.
  final int? walletId;

  /// Set when the user closes the goal ("Mark as done").
  final DateTime? archivedAt;
  final DateTime createdAt;

  bool get isArchived => archivedAt != null;

  factory Goal.fromRow(Map<String, Object?> r) => Goal(
    id: r['id']! as int,
    kind: GoalKind.fromDb(r['kind']! as String),
    name: r['name']! as String,
    targetSen: r['target_sen']! as int,
    targetDate: r['target_date'] as int?,
    walletId: r['wallet_id'] as int?,
    archivedAt: r['archived_at'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(r['archived_at']! as int),
    createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at']! as int),
  );
}

@immutable
class GoalDraft {
  const GoalDraft({
    required this.kind,
    required this.name,
    required this.targetSen,
    this.targetDate,
    this.walletId,
  });

  final GoalKind kind;
  final String name;
  final int targetSen;
  final int? targetDate;
  final int? walletId;
}

/// Money added to (positive) or taken out of (negative) a goal.
@immutable
class GoalEntry {
  const GoalEntry({
    required this.id,
    required this.amountSen,
    required this.occurredAt,
    this.transferId,
    this.otherWalletId,
  });

  final int id;

  /// Signed; for a moved entry this follows its transfer's amount.
  final int amountSen;
  final DateTime occurredAt;

  /// The transfer that moved the money, if any.
  final int? transferId;

  /// For a moved entry: the wallet the money came from, or went to.
  final int? otherWalletId;

  bool get isDeposit => amountSen > 0;
}

/// A goal with its saved amount, as of [today].
@immutable
class GoalStatus {
  const GoalStatus({
    required this.goal,
    required this.savedSen,
    required this.savedBeforeMonthSen,
    required this.today,
  });

  final Goal goal;

  /// Total saved. Never negative.
  final int savedSen;

  /// Saved before the start of [today]'s month.
  final int savedBeforeMonthSen;
  final DateTime today;

  int get targetSen => goal.targetSen;

  int get remainingSen => savedSen >= targetSen ? 0 : targetSen - savedSen;

  bool get isReached => savedSen >= targetSen;

  /// Saved this month (net of money taken out).
  int get savedThisMonthSen => savedSen - savedBeforeMonthSen;

  /// Whole percent saved, at most 100.
  int get percent => isReached ? 100 : savedSen * 100 ~/ targetSen;

  /// For progress bars only.
  double get fraction => isReached ? 1 : savedSen / targetSen;

  /// The target date passed before the target was reached.
  bool get isOverdue {
    final date = goal.targetDate;
    return date != null && !isReached && date < AppDates.dateKey(today);
  }

  /// Calendar months from this month to the target month, both included: 1
  /// when the target is this month. Null without a target date or when it
  /// has passed.
  int? get monthsLeft {
    final date = goal.targetDate;
    if (date == null || isOverdue) return null;
    final target = AppDates.fromDateKey(date);
    final months = (target.year * 12 + target.month) - (today.year * 12 + today.month) + 1;
    return months < 1 ? 1 : months;
  }

  /// What to save each month from this month on to reach the target in time,
  /// counted from the balance at the start of the month so saving this month
  /// does not move the goalpost. Rounded up to an amount that can be entered.
  int? get monthlyNeedSen {
    final months = monthsLeft;
    if (months == null || isReached) return null;
    final left = targetSen - savedBeforeMonthSen;
    if (left <= 0) return 0;
    return Money.roundUpToUnit((left + months - 1) ~/ months);
  }

  /// Still to save this month to stay on track; 0 when on track.
  int? get leftThisMonthSen {
    final need = monthlyNeedSen;
    if (need == null) return null;
    final left = need - savedThisMonthSen;
    final capped = left > remainingSen ? remainingSen : left;
    return capped < 0 ? 0 : capped;
  }
}

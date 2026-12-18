import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'debt.dart';

/// What debt notifications the user wants. Stored as JSON under one settings key.
@immutable
class DebtReminderSettings {
  const DebtReminderSettings({
    this.daysBefore = const {3, 1},
    this.onDueDay = true,
    this.overdue = true,
    this.weeklySummary = false,
    this.weekday = DateTime.sunday,
    this.monthlyPlan = true,
    this.newTarget = true,
    this.settled = true,
    this.salaryDay,
    this.hour = 9,
    this.showNames = false,
  });

  /// Offered "days before" choices.
  static const dayChoices = [7, 3, 1];

  final Set<int> daysBefore;
  final bool onDueDay;

  /// Reminders 1, 3 and 7 days after a missed due date.
  final bool overdue;
  final bool weeklySummary;

  /// [DateTime.monday] (1) to [DateTime.sunday] (7).
  final int weekday;

  /// Premium: on the 1st, "your plan for this month is ready".
  final bool monthlyPlan;

  /// Premium: when the snowball / avalanche / manual target changes.
  final bool newTarget;
  final bool settled;

  /// Day of the month salary arrives (1-31; short months use their last day), or null for none.
  final int? salaryDay;

  /// Local hour reminders appear (6-21).
  final int hour;

  /// Put debt names in notifications. Off by default: a debt's name can be private, and Android
  /// may show notification text on the lock screen.
  final bool showNames;

  DebtReminderSettings copyWith({
    Set<int>? daysBefore,
    bool? onDueDay,
    bool? overdue,
    bool? weeklySummary,
    int? weekday,
    bool? monthlyPlan,
    bool? newTarget,
    bool? settled,
    int? Function()? salaryDay,
    int? hour,
    bool? showNames,
  }) => DebtReminderSettings(
    daysBefore: daysBefore ?? this.daysBefore,
    onDueDay: onDueDay ?? this.onDueDay,
    overdue: overdue ?? this.overdue,
    weeklySummary: weeklySummary ?? this.weeklySummary,
    weekday: weekday ?? this.weekday,
    monthlyPlan: monthlyPlan ?? this.monthlyPlan,
    newTarget: newTarget ?? this.newTarget,
    settled: settled ?? this.settled,
    salaryDay: salaryDay == null ? this.salaryDay : salaryDay(),
    hour: hour ?? this.hour,
    showNames: showNames ?? this.showNames,
  );

  String toJson() => jsonEncode({
    'daysBefore': (daysBefore.toList()..sort()),
    'onDueDay': onDueDay,
    'overdue': overdue,
    'weeklySummary': weeklySummary,
    'weekday': weekday,
    'monthlyPlan': monthlyPlan,
    'newTarget': newTarget,
    'settled': settled,
    'salaryDay': salaryDay,
    'hour': hour,
    'showNames': showNames,
  });

  /// Reads stored settings; anything missing or invalid falls back to the default.
  static DebtReminderSettings fromJson(String? raw) {
    const d = DebtReminderSettings();
    if (raw == null) return d;
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return d;
    }
    if (decoded is! Map<String, Object?>) return d;
    bool flag(String key, bool fallback) =>
        decoded is Map && decoded[key] is bool ? decoded[key]! as bool : fallback;
    int? number(String key, int min, int max) {
      final v = (decoded as Map)[key];
      return v is int && v >= min && v <= max ? v : null;
    }

    final days = decoded['daysBefore'];
    return DebtReminderSettings(
      daysBefore: days is List
          ? {
              for (final v in days)
                if (dayChoices.contains(v)) v as int,
            }
          : d.daysBefore,
      onDueDay: flag('onDueDay', d.onDueDay),
      overdue: flag('overdue', d.overdue),
      weeklySummary: flag('weeklySummary', d.weeklySummary),
      weekday: number('weekday', 1, 7) ?? d.weekday,
      monthlyPlan: flag('monthlyPlan', d.monthlyPlan),
      newTarget: flag('newTarget', d.newTarget),
      settled: flag('settled', d.settled),
      salaryDay: number('salaryDay', 1, 31),
      hour: number('hour', 6, 21) ?? d.hour,
      showNames: flag('showNames', d.showNames),
    );
  }

  @override
  bool operator ==(Object other) => other is DebtReminderSettings && other.toJson() == toJson();

  @override
  int get hashCode => toJson().hashCode;
}

enum DebtNoticeKind { before, dueToday, overdue, weekly, monthly, salary }

/// One debt notification to schedule. Text is chosen by the caller, without amounts.
@immutable
class DebtNotice {
  const DebtNotice({required this.id, required this.at, required this.kind, this.debt, this.days = 0});

  final int id;
  final DateTime at;
  final DebtNoticeKind kind;
  final Debt? debt;

  /// Days before the due date ([DebtNoticeKind.before]) or after it ([DebtNoticeKind.overdue]).
  final int days;
}

/// Decides debt notifications. Pure Dart; tested without the plugin.
///
/// For each open debt the user owes with a due date: reminders [DebtReminderSettings.daysBefore]
/// days before its next due date and on the day, and (if wanted) 1, 3 and 7 days after a missed
/// or upcoming due date (a payment recorded before then re-plans and drops them). Settled and
/// archived debts, money lent and times already past get nothing. At most one of each summary.
abstract final class DebtReminderPlanner {
  /// Debt notification ids start here, far above bill ids.
  static const int idBase = 100000000;
  static const int weeklyId = 99000001;
  static const int monthlyId = 99000002;
  static const int salaryId = 99000003;
  static const int targetId = 99000004;
  static const int settledIdBase = 99100000;

  static const overdueDays = [1, 3, 7];

  static List<DebtNotice> plan({
    required List<DebtStatus> debts,
    required DebtReminderSettings settings,
    required DateTime now,
    required bool premium,
  }) {
    final result = <DebtNotice>[];
    DateTime at(DateTime day) => DateTime(day.year, day.month, day.day, settings.hour);
    void add(DebtNotice n) {
      if (n.at.isAfter(now)) result.add(n);
    }

    final open = debts.where((s) => s.isOpen && !s.debt.isLent && s.outstandingSen > 0).toList();
    for (final s in open) {
      final due = s.due;
      if (due == null) continue;
      final base = idBase + s.debt.id * 16;
      final next = due.nextDue;
      for (final (slot, days) in DebtReminderSettings.dayChoices.indexed) {
        if (!settings.daysBefore.contains(days)) continue;
        add(
          DebtNotice(
            id: base + slot,
            at: at(DateTime(next.year, next.month, next.day - days)),
            kind: DebtNoticeKind.before,
            debt: s.debt,
            days: days,
          ),
        );
      }
      if (settings.onDueDay) {
        add(DebtNotice(id: base + 3, at: at(next), kind: DebtNoticeKind.dueToday, debt: s.debt));
      }
      if (settings.overdue) {
        // After a missed due date, or after the next one in case it is missed too.
        final missed = due.overdueSince ?? next;
        for (final (slot, days) in overdueDays.indexed) {
          add(
            DebtNotice(
              id: base + 4 + slot,
              at: at(DateTime(missed.year, missed.month, missed.day + days)),
              kind: DebtNoticeKind.overdue,
              debt: s.debt,
              days: days,
            ),
          );
        }
      }
    }
    if (open.isEmpty) return _sorted(result);

    final today = DateTime(now.year, now.month, now.day);
    if (premium && settings.weeklySummary) {
      var day = today;
      while (day.weekday != settings.weekday || !at(day).isAfter(now)) {
        day = DateTime(day.year, day.month, day.day + 1);
      }
      add(DebtNotice(id: weeklyId, at: at(day), kind: DebtNoticeKind.weekly));
    }
    if (premium && settings.monthlyPlan) {
      final first = at(DateTime(today.year, today.month));
      add(
        DebtNotice(
          id: monthlyId,
          at: first.isAfter(now) ? first : at(DateTime(today.year, today.month + 1)),
          kind: DebtNoticeKind.monthly,
        ),
      );
    }
    final salary = settings.salaryDay;
    if (salary != null) {
      DateTime inMonth(int year, int month) {
        final last = DateTime(year, month + 1, 0).day;
        return at(DateTime(year, month, salary > last ? last : salary));
      }

      final thisMonth = inMonth(today.year, today.month);
      add(
        DebtNotice(
          id: salaryId,
          at: thisMonth.isAfter(now) ? thisMonth : inMonth(today.year, today.month + 1),
          kind: DebtNoticeKind.salary,
        ),
      );
    }
    return _sorted(result);
  }

  static List<DebtNotice> _sorted(List<DebtNotice> list) => list..sort((a, b) => a.at.compareTo(b.at));
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/database/database_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../debts/application/debt_providers.dart';
import '../../debts/domain/debt.dart';
import '../../debts/domain/debt_reminders.dart';
import '../../debts/domain/payoff.dart';
import '../../premium/application/premium_controller.dart';
import '../../settings/application/settings_controller.dart';
import '../../zakat/application/zakat_providers.dart';
import '../../zakat/domain/zakat.dart';
import '../domain/bill.dart';
import '../domain/reminder_plan.dart';
import 'bill_providers.dart';
import 'reminder_scheduler.dart';

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => LocalNotificationScheduler());

/// What was last handed to the scheduler in this process. Data changes that do not change any
/// reminder (most transactions) then cost no alarm work. A new process starts empty, so every
/// start-up schedules again (Android drops alarms when an app is force-stopped).
class _LastSchedule {
  String? signature;
}

final _lastScheduleProvider = Provider<_LastSchedule>((ref) => _LastSchedule());

/// Keeps scheduled reminders in step with bills and debts. Re-runs after every data change, when
/// settings or Premium change, and when the app returns to the foreground (see `MyBudgetlyApp`),
/// which also catches time zone changes. Returns the number of reminders scheduled.
///
/// Bills linked to a debt get no bill reminder: the debt's own reminders cover them, so nothing
/// is announced twice. Notification text never contains amounts, and debt names only when the user
/// turned that on.
final reminderSyncProvider = FutureProvider<int>((ref) async {
  ref.watch(dataRevisionProvider);
  final settings = await ref.watch(settingsControllerProvider.future);
  final premium = ref.watch(isPremiumProvider);
  final scheduler = ref.watch(reminderSchedulerProvider);
  final l10n = lookupAppLocalizations(settings.language.locale);
  final now = ref.read(clockProvider)();

  final enabled = settings.billReminders && settings.onboardingComplete;
  final bills = enabled ? await ref.watch(billRepositoryProvider).all() : const <Bill>[];
  final plan = ReminderPlanner.plan([
    for (final b in bills)
      if (b.debtId == null) b,
  ], now);
  final debtRepo = ref.watch(debtRepositoryProvider);
  final debts = enabled ? await debtRepo.statuses(now) : const <DebtStatus>[];
  final debtSettings = await debtRepo.reminderSettings();
  final notices = enabled
      ? DebtReminderPlanner.plan(debts: debts, settings: debtSettings, now: now, premium: premium)
      : const <DebtNotice>[];
  // Zakat date reminders, only while the optional Islamic finance module is on.
  final zakat = enabled && settings.islamicOptions
      ? await ref.watch(zakatRepositoryProvider).settings()
      : null;
  final zakatPlan = zakat != null && zakat.remind && zakat.haul != null
      ? ZakatReminderPlanner.plan(zakat.haul!, now)
      : const <(int, DateTime, int)>[];

  final reminders = [
    for (final r in plan)
      ScheduledReminder(
        id: r.bill.id,
        at: r.at,
        title: r.bill.name,
        body: r.bill.isIncome ? l10n.incomeReminderBody(r.daysBefore) : l10n.billReminderBody(r.daysBefore),
        route: Routes.bills,
      ),
    for (final n in notices) _debtReminder(n, l10n, debtSettings.showNames),
    for (final (id, at, days) in zakatPlan)
      ScheduledReminder(
        id: id,
        at: at,
        title: l10n.zakatTitle,
        body: l10n.zakatReminderBody(days),
        route: Routes.zakat,
      ),
  ]..sort((a, b) => a.at.compareTo(b.at));
  final channel = ReminderChannel(
    name: l10n.billRemindersChannel,
    description: l10n.billRemindersChannelDescription,
  );

  if (enabled) await _announceChanges(ref, debts, debtSettings, premium, l10n, channel);

  final last = ref.read(_lastScheduleProvider);
  final signature = [
    channel.name,
    for (final r in reminders) '${r.id}|${r.at.millisecondsSinceEpoch}|${r.title}|${r.body}|${r.route}',
  ].join('\n');
  if (signature == last.signature) return reminders.length;
  try {
    await scheduler.replaceAll(reminders, channel);
    last.signature = signature;
  } catch (_) {
    // Reminders are best effort: without notification support the app still
    // shows due and overdue bills. Tried again at the next change or resume.
    last.signature = null;
    return 0;
  }
  return reminders.length;
});

ScheduledReminder _debtReminder(DebtNotice n, AppLocalizations l10n, bool showNames) {
  final debt = n.debt;
  final title = debt != null && showNames ? debt.name : l10n.debtReminderTitle;
  final route = debt == null ? Routes.debts : Routes.debt(debt.id);
  return switch (n.kind) {
    DebtNoticeKind.before => ScheduledReminder(
      id: n.id,
      at: n.at,
      title: title,
      body: l10n.debtDueBody(n.days),
      route: route,
    ),
    DebtNoticeKind.dueToday => ScheduledReminder(
      id: n.id,
      at: n.at,
      title: title,
      body: l10n.debtDueBody(0),
      route: route,
    ),
    DebtNoticeKind.overdue => ScheduledReminder(
      id: n.id,
      at: n.at,
      title: title,
      body: l10n.debtOverdueBody,
      route: route,
    ),
    DebtNoticeKind.weekly => ScheduledReminder(
      id: n.id,
      at: n.at,
      title: l10n.debtWeeklyTitle,
      body: l10n.debtWeeklyBody,
      route: Routes.debts,
    ),
    DebtNoticeKind.monthly => ScheduledReminder(
      id: n.id,
      at: n.at,
      title: l10n.debtMonthlyTitle,
      body: l10n.debtMonthlyBody,
      route: Routes.payoffPlanner,
    ),
    DebtNoticeKind.salary => ScheduledReminder(
      id: n.id,
      at: n.at,
      title: l10n.debtSalaryTitle,
      body: l10n.debtSalaryBody,
      route: Routes.debts,
    ),
  };
}

/// Shows "debt settled" for debts settled since the last check, and "new focus debt" when the
/// saved plan's target changes. The first check only records the current state.
Future<void> _announceChanges(
  Ref ref,
  List<DebtStatus> debts,
  DebtReminderSettings settings,
  bool premium,
  AppLocalizations l10n,
  ReminderChannel channel,
) async {
  final repo = ref.read(debtRepositoryProvider);
  final scheduler = ref.read(reminderSchedulerProvider);
  final now = ref.read(clockProvider)();
  final soon = now.add(const Duration(seconds: 1));
  try {
    final settledNow = {
      for (final s in debts)
        if (s.isSettled && !s.debt.isLent && !s.debt.isArchived) s.debt.id,
    };
    final seen = await repo.settledSeen();
    if (seen == null || !seen.containsAll(settledNow) || !settledNow.containsAll(seen)) {
      if (seen != null && settings.settled) {
        for (final s in debts.where((s) => settledNow.contains(s.debt.id) && !seen.contains(s.debt.id))) {
          await scheduler.showNow(
            ScheduledReminder(
              id: DebtReminderPlanner.settledIdBase + s.debt.id,
              at: soon,
              title: l10n.debtSettledTitle,
              body: settings.showNames ? l10n.debtSettledBodyNamed(s.debt.name) : l10n.debtSettledBody,
              route: Routes.debt(s.debt.id),
            ),
            channel,
          );
        }
      }
      await repo.saveSettledSeen(settledNow);
    }

    if (!premium) return;
    final (strategy, _) = await repo.planSettings();
    final candidates = [
      for (final s in debts)
        if (s.debt.extraAllowed) ?PlanDebt.fromStatus(s),
    ];
    final target = candidates.isEmpty ? null : PayoffPlanner.order(candidates, strategy).first.id;
    final previous = await repo.lastTarget();
    if (target == previous) return;
    if (previous != null && target != null && settings.newTarget) {
      final debt = debts.firstWhere((s) => s.debt.id == target).debt;
      await scheduler.showNow(
        ScheduledReminder(
          id: DebtReminderPlanner.targetId,
          at: soon,
          title: l10n.debtTargetTitle,
          body: settings.showNames ? l10n.debtTargetBodyNamed(debt.name) : l10n.debtTargetBody,
          route: Routes.payoffPlanner,
        ),
        channel,
      );
    }
    await repo.saveLastTarget(target);
  } catch (_) {
    // Announcements are best effort, like reminders.
  }
}

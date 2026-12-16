import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../domain/bill.dart';
import '../domain/reminder_plan.dart';
import 'bill_providers.dart';
import 'reminder_scheduler.dart';

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => LocalNotificationScheduler());

/// Keeps scheduled reminders in step with the bills. Re-runs after every
/// data change, when settings change and when the app returns to the
/// foreground (see `MyBudgetlyApp`). Returns the number of reminders scheduled.
final reminderSyncProvider = FutureProvider<int>((ref) async {
  ref.watch(dataRevisionProvider);
  final settings = await ref.watch(settingsControllerProvider.future);
  final scheduler = ref.watch(reminderSchedulerProvider);
  final l10n = lookupAppLocalizations(settings.language.locale);

  final enabled = settings.billReminders && settings.onboardingComplete;
  final bills = enabled ? await ref.watch(billRepositoryProvider).all() : const <Bill>[];
  final plan = ReminderPlanner.plan(bills, ref.read(clockProvider)());
  try {
    await scheduler.replaceAll([
      for (final r in plan)
        ScheduledReminder(
          id: r.bill.id,
          at: r.at,
          title: r.bill.name,
          body: r.bill.isIncome ? l10n.incomeReminderBody(r.daysBefore) : l10n.billReminderBody(r.daysBefore),
        ),
    ], ReminderChannel(name: l10n.billRemindersChannel, description: l10n.billRemindersChannelDescription));
  } catch (_) {
    // Reminders are best effort: without notification support the app still
    // shows due and overdue bills.
    return 0;
  }
  return plan.length;
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../bills/application/reminder_sync.dart';
import '../../premium/application/premium_controller.dart';
import '../../premium/presentation/premium_sheets.dart';
import '../../settings/application/settings_controller.dart';
import '../application/debt_providers.dart';
import '../domain/debt_reminders.dart';

/// When debt reminders appear: before and after due dates, progress summaries, the salary-day
/// nudge, and whether names may show in notifications.
class DebtReminderSettingsScreen extends ConsumerWidget {
  const DebtReminderSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(debtReminderSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.debtReminderSettings)),
      body: settings.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(debtReminderSettingsProvider)),
        data: (s) => _Settings(settings: s),
      ),
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings({required this.settings});

  final DebtReminderSettings settings;

  Future<void> _save(BuildContext context, WidgetRef ref, DebtReminderSettings next) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(debtActionsProvider).saveReminderSettings(next);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _turnOnReminders(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(settingsControllerProvider.notifier).setBillReminders(true);
    try {
      final allowed = await ref.read(reminderSchedulerProvider).requestPermission();
      if (!allowed) messenger.showMessage(l10n.notificationsDenied);
    } catch (_) {
      // No notification support on this platform.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final premium = ref.watch(isPremiumProvider);
    final remindersOn = ref.watch(settingsControllerProvider).value?.billReminders ?? true;
    final s = settings;
    final locale = Localizations.localeOf(context).toString();

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(6, 20, 6, 8),
      child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: context.finance.subtleText)),
    );

    /// A Premium switch: free users see it off with a badge, and tapping it explains Premium.
    Widget premiumSwitch({
      required Key key,
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) => SwitchListTile(
      key: key,
      value: premium && value,
      title: premium
          ? Text(title)
          : Row(
              children: [
                Flexible(child: Text(title)),
                const SizedBox(width: 8),
                const PremiumBadge(),
              ],
            ),
      subtitle: Text(premium ? subtitle : '$subtitle ${l10n.debtReminderPremiumNote}'),
      onChanged: premium ? onChanged : (_) => context.push(Routes.premium),
    );

    final weekdays = [
      for (var d = 1; d <= 7; d++)
        // 2024-01-01 was a Monday.
        (d, DateFormat.EEEE(locale).format(DateTime(2024, 1, d))),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (!remindersOn)
          Card(
            color: theme.colorScheme.errorContainer,
            child: ListTile(
              key: const Key('debtRemindersOffBanner'),
              leading: Icon(Icons.notifications_off_outlined, color: theme.colorScheme.onErrorContainer),
              title: Text(
                l10n.debtRemindersAllOff,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
              trailing: TextButton(onPressed: () => _turnOnReminders(context, ref), child: Text(l10n.turnOn)),
            ),
          ),
        header(l10n.debtRemindersDueHeader),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(l10n.debtRemindersBefore, style: theme.textTheme.bodyLarge),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final days in DebtReminderSettings.dayChoices)
                      FilterChip(
                        key: Key('daysBefore_$days'),
                        label: Text(l10n.daysBeforeChoice(days)),
                        selected: s.daysBefore.contains(days),
                        onSelected: (on) => _save(
                          context,
                          ref,
                          s.copyWith(
                            daysBefore: on ? {...s.daysBefore, days} : ({...s.daysBefore}..remove(days)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SwitchListTile(
                key: const Key('onDueDaySwitch'),
                value: s.onDueDay,
                title: Text(l10n.debtRemindersOnDueDay),
                onChanged: (v) => _save(context, ref, s.copyWith(onDueDay: v)),
              ),
              SwitchListTile(
                key: const Key('overdueSwitch'),
                value: s.overdue,
                title: Text(l10n.debtRemindersOverdue),
                subtitle: Text(l10n.debtRemindersOverdueHelp),
                onChanged: (v) => _save(context, ref, s.copyWith(overdue: v)),
              ),
            ],
          ),
        ),
        header(l10n.debtRemindersProgressHeader),
        Card(
          child: Column(
            children: [
              premiumSwitch(
                key: const Key('weeklySwitch'),
                title: l10n.debtRemindersWeekly,
                subtitle: l10n.debtRemindersWeeklyHelp,
                value: s.weeklySummary,
                onChanged: (v) => _save(context, ref, s.copyWith(weeklySummary: v)),
              ),
              if (premium && s.weeklySummary)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: DropdownButtonFormField<int>(
                    key: const Key('weekdayField'),
                    isExpanded: true,
                    initialValue: s.weekday,
                    decoration: InputDecoration(labelText: l10n.debtRemindersWeekday),
                    items: [for (final (d, name) in weekdays) DropdownMenuItem(value: d, child: Text(name))],
                    onChanged: (v) => _save(context, ref, s.copyWith(weekday: v)),
                  ),
                ),
              premiumSwitch(
                key: const Key('monthlySwitch'),
                title: l10n.debtRemindersMonthly,
                subtitle: l10n.debtRemindersMonthlyHelp,
                value: s.monthlyPlan,
                onChanged: (v) => _save(context, ref, s.copyWith(monthlyPlan: v)),
              ),
              premiumSwitch(
                key: const Key('targetSwitch'),
                title: l10n.debtRemindersTarget,
                subtitle: l10n.debtRemindersTargetHelp,
                value: s.newTarget,
                onChanged: (v) => _save(context, ref, s.copyWith(newTarget: v)),
              ),
              SwitchListTile(
                key: const Key('settledSwitch'),
                value: s.settled,
                title: Text(l10n.debtRemindersSettled),
                subtitle: Text(l10n.debtRemindersSettledHelp),
                onChanged: (v) => _save(context, ref, s.copyWith(settled: v)),
              ),
            ],
          ),
        ),
        header(l10n.debtRemindersSalaryHeader),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                key: const Key('salarySwitch'),
                value: s.salaryDay != null,
                title: Text(l10n.debtRemindersSalary),
                subtitle: Text(l10n.debtRemindersSalaryHelp),
                onChanged: (v) => _save(context, ref, s.copyWith(salaryDay: () => v ? 25 : null)),
              ),
              if (s.salaryDay != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: DropdownButtonFormField<int>(
                    key: const Key('salaryDayField'),
                    isExpanded: true,
                    initialValue: s.salaryDay,
                    decoration: InputDecoration(labelText: l10n.debtRemindersSalaryDay),
                    items: [
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text(l10n.dueDayEveryMonth(d))),
                    ],
                    onChanged: (v) => _save(context, ref, s.copyWith(salaryDay: () => v)),
                  ),
                ),
            ],
          ),
        ),
        header(l10n.debtRemindersTimeHeader),
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: DropdownButtonFormField<int>(
                  key: const Key('reminderHourField'),
                  isExpanded: true,
                  initialValue: s.hour,
                  decoration: InputDecoration(labelText: l10n.debtRemindersHour),
                  items: [
                    for (var h = 6; h <= 21; h++)
                      DropdownMenuItem(
                        value: h,
                        child: Text(DateFormat.jm(locale).format(DateTime(2024, 1, 1, h))),
                      ),
                  ],
                  onChanged: (v) => _save(context, ref, s.copyWith(hour: v)),
                ),
              ),
              SwitchListTile(
                key: const Key('showNamesSwitch'),
                value: s.showNames,
                title: Text(l10n.debtRemindersShowNames),
                subtitle: Text(l10n.debtRemindersShowNamesHelp),
                onChanged: (v) => _save(context, ref, s.copyWith(showNames: v)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 16, 6, 0),
          child: Text(
            l10n.debtRemindersFooter,
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
        ),
      ],
    );
  }
}

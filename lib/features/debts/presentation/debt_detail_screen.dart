import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../bills/application/reminder_sync.dart';
import '../../bills/domain/recurrence.dart';
import '../../bills/presentation/bill_visuals.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../../wallets/presentation/widgets/transfer_tile.dart';
import '../application/debt_providers.dart';
import '../domain/debt.dart';
import '../domain/payoff.dart';
import 'debt_visuals.dart';
import 'pay_debt_sheet.dart';
import 'widgets/debt_due_card.dart';

/// One debt: what is left, its terms, the payment plan and history.
class DebtDetailScreen extends ConsumerWidget {
  const DebtDetailScreen({super.key, required this.debtId});

  final int debtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(debtStatusProvider(debtId));
    return status.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(debtStatusProvider(debtId))),
      ),
      // A deleted debt shows an empty page while the screen closes.
      data: (s) => s == null ? Scaffold(appBar: AppBar()) : _DebtDetail(status: s),
    );
  }
}

class _DebtDetail extends ConsumerWidget {
  const _DebtDetail({required this.status});

  final DebtStatus status;

  Debt get debt => status.debt;

  Future<void> _updateBalance(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sen = await showDialog<int>(
      context: context,
      builder: (_) => _BalanceDialog(initialSen: status.outstandingSen),
    );
    if (sen == null) return;
    try {
      await ref.read(debtActionsProvider).updateBalance(debt.id, sen);
      messenger.showMessage(l10n.balanceUpdated);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteDebtTitle),
        content: Text(l10n.deleteDebtBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      context.pop();
      await ref.read(debtActionsProvider).delete(debt.id);
      messenger.showMessage(l10n.debtDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _setArchived(BuildContext context, WidgetRef ref, bool archived) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(debtActionsProvider).setArchived(debt.id, archived);
      messenger.showMessage(archived ? l10n.debtArchived : l10n.debtRestored);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _setExtraAllowed(BuildContext context, WidgetRef ref, bool allowed) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(debtActionsProvider).setExtraAllowed(debt.id, allowed);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _addReminder(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(debtActionsProvider).createReminder(debt.id);
      messenger.showMessage(l10n.debtReminderAdded);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
      return;
    }
    final settings = ref.read(settingsControllerProvider).value;
    if (settings == null || !settings.billReminders) return;
    try {
      final allowed = await ref.read(reminderSchedulerProvider).requestPermission();
      if (!allowed) messenger.showMessage(l10n.notificationsDenied);
    } catch (_) {
      // No notification support on this platform; the reminder bill exists anyway.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = ref.watch(clockProvider)();
    final projection = PayoffPlanner.forDebt(status);
    final archived = debt.isArchived;
    final canPay = !archived && (debt.followsCard || !status.isSettled);
    final eligibleForReminder = !archived && !debt.isLent && !debt.followsCard && !status.isSettled;
    final due = status.due;

    return Scaffold(
      appBar: AppBar(
        title: Text(debt.name),
        actions: [
          IconButton(
            tooltip: l10n.editDebt,
            onPressed: () => context.push(Routes.editDebt(debt.id)),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'balance' => _updateBalance(context, ref),
              'delete' => _delete(context, ref),
              'archive' => _setArchived(context, ref, true),
              'restore' => _setArchived(context, ref, false),
              _ => null,
            },
            itemBuilder: (context) => [
              if (!debt.followsCard) PopupMenuItem(value: 'balance', child: Text(l10n.updateBalance)),
              PopupMenuItem(
                value: archived ? 'restore' : 'archive',
                child: Text(archived ? l10n.unarchive : l10n.archive),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(l10n.delete, style: TextStyle(color: theme.colorScheme.error)),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (archived) ...[
            Card(
              color: theme.colorScheme.surfaceContainerHighest,
              child: ListTile(
                leading: const Icon(Icons.archive_outlined),
                title: Text(l10n.debtArchivedBanner),
                subtitle: Text(l10n.debtArchivedBannerHelp),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _HeroCard(status: status),
          if (due != null && !debt.isLent) ...[const SizedBox(height: 16), DebtDueCard(status: status)],
          if (canPay) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('recordDebtPaymentButton'),
              onPressed: () => showPayDebtSheet(context, status),
              icon: Icon(debt.isLent ? Icons.south_west_rounded : Icons.north_east_rounded),
              label: Text(debt.isLent ? l10n.recordRepaymentReceived : l10n.recordDebtPayment),
            ),
          ],
          const SizedBox(height: 16),
          _Facts(status: status, projection: projection, today: today),
          if (eligibleForReminder) ...[
            const SizedBox(height: 16),
            if (status.reminderBillId != null)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: Icon(Icons.notifications_active_outlined, color: theme.colorScheme.primary),
                  title: Text(l10n.debtReminderOn),
                  subtitle: Text(l10n.debtReminderOnHelp),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.editBill(status.reminderBillId!)),
                ),
              )
            else if (debt.paymentSen != null && debt.dueDay != null)
              OutlinedButton.icon(
                key: const Key('addDebtReminder'),
                onPressed: () => _addReminder(context, ref),
                icon: const Icon(Icons.notifications_none_rounded),
                label: Text(l10n.debtRemindMe),
              )
            else
              Text(
                l10n.debtReminderNeedsDetails,
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                key: const Key('debtReminderSettingsTile'),
                leading: Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
                title: Text(l10n.debtReminderSettings),
                subtitle: Text(l10n.debtReminderSettingsHelp),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.debtReminders),
              ),
            ),
          ],
          if (!debt.isLent && !archived && !status.isSettled) ...[
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                key: const Key('detailExtraAllowedSwitch'),
                value: debt.extraAllowed,
                title: Text(l10n.debtExtraAllowedTitle),
                subtitle: Text(l10n.debtExtraAllowedHelp),
                onChanged: (v) => _setExtraAllowed(context, ref, v),
              ),
            ),
          ],
          if (projection != null && projection.rows.isNotEmpty)
            _Schedule(status: status, projection: projection, startMonth: AppDates.monthOf(today)),
          _History(debt: debt),
          if (debt.plan == DebtPlan.reducing && !debt.followsCard && debt.rateBp > 0)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                debt.isIslamic ? l10n.profitNotAddedNote : l10n.interestNotAddedNote,
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.status});

  final DebtStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final debt = status.debt;
    final original = debt.originalSen;
    final limit = debt.creditLimitSen;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DebtAvatar(kind: debt.kind, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    [
                      debt.followsCard
                          ? l10n.followsWallet(debt.cardWallet!.label(l10n))
                          : debt.kindLabel(l10n),
                      if (debt.creditor != null) debt.creditor!,
                    ].join(' · '),
                    style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                  ),
                ),
                if (status.state != DebtState.active) DebtStateChip(state: status.state),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              debt.isLent ? l10n.stillOwedToYou : l10n.leftToPay,
              style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Money.format(status.outstandingSen),
                key: const Key('debtOutstanding'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: debt.isLent ? context.finance.income : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (original != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: status.repaidSen / original,
                  minHeight: 8,
                  color: debt.isLent ? context.finance.income : theme.colorScheme.primary,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                (debt.isLent ? l10n.debtReceivedOf : l10n.debtRepaidOf)(
                  Money.format(status.repaidSen),
                  Money.format(original),
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
            if (limit != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.creditAvailable(
                  Money.format(limit - status.outstandingSen < 0 ? 0 : limit - status.outstandingSen),
                  Money.format(limit),
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.status, required this.projection, required this.today});

  final DebtStatus status;
  final PayoffResult? projection;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final debt = status.debt;
    final payment = debt.paymentSen;
    final p = projection;
    final month = AppDates.monthOf(today);

    final facts = <(String, String)>[
      if (!debt.isLent) (l10n.debtPaymentLabel, payment == null ? l10n.notSet : Money.format(payment)),
      if (debt.frequency == Frequency.monthly && debt.interval == 1 && debt.dueDay != null)
        (l10n.factDue, l10n.dueDayEveryMonth(debt.dueDay!))
      else if (debt.schedule != null && !debt.isLent)
        (l10n.debtFrequencyLabel, frequencyLabel(l10n, debt.frequency, debt.interval)),
      if (status.remainingInstalments != null && status.outstandingSen > 0 && !debt.isLent)
        (l10n.remainingInstalments, '${status.remainingInstalments}'),
      if (!debt.isLent) (debt.isIslamic ? l10n.profitLabel : l10n.interestLabel, debt.interestLabel(l10n)),
      if (debt.plan == DebtPlan.instalment && debt.termMonths != null && debt.principalSen != null) ...[
        (l10n.debtPrincipalLabel, Money.format(debt.principalSen!)),
        (l10n.factTerm, durationLabel(l10n, debt.termMonths!)),
      ],
      if (p != null && p.finished) ...[
        (l10n.paidOffBy, monthLabel(context, AppDates.addMonths(month, p.months - 1))),
        (l10n.timeLeft, durationLabel(l10n, p.months)),
        if (debt.accruesInterest)
          (
            debt.isIslamic ? l10n.profitStillToPay : l10n.interestStillToPay,
            Money.format(p.totalInterestSen),
          ),
      ],
    ];

    final userNote = debt.note;
    String? note;
    if (!debt.isLent && status.outstandingSen > 0) {
      if (p == null) {
        note = l10n.debtNeedsPayment;
      } else if (!p.finished) {
        note = l10n.paymentBelowInterest;
      }
    }

    if (facts.isEmpty && note == null && userNote == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, value) in facts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        label,
                        style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            if (userNote != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.notes_rounded, size: 18, color: context.finance.subtleText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        userNote,
                        key: const Key('debtNoteText'),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: context.finance.warning),
                    const SizedBox(width: 8),
                    Expanded(child: Text(note, style: theme.textTheme.bodySmall)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Schedule extends StatelessWidget {
  const _Schedule({required this.status, required this.projection, required this.startMonth});

  static const _preview = 6;

  final DebtStatus status;
  final PayoffResult projection;
  final MonthKey startMonth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final rows = projection.rows.where((r) => r.paymentSen > 0).toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 24, 6, 8),
          child: Text(l10n.paymentPlan, style: theme.textTheme.titleSmall),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                for (final r in rows.take(_preview))
                  _ScheduleRowView(status: status, row: r, startMonth: startMonth),
                if (rows.length > _preview)
                  TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => DraggableScrollableSheet(
                        expand: false,
                        initialChildSize: 0.7,
                        maxChildSize: 0.95,
                        builder: (context, controller) => ListView(
                          controller: controller,
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          children: [
                            Text(l10n.paymentPlan, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 8),
                            for (final r in rows)
                              _ScheduleRowView(status: status, row: r, startMonth: startMonth),
                          ],
                        ),
                      ),
                    ),
                    child: Text(l10n.seeAllPayments(rows.length)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ScheduleRowView extends StatelessWidget {
  const _ScheduleRowView({required this.status, required this.row, required this.startMonth});

  final DebtStatus status;
  final ScheduleRow row;
  final MonthKey startMonth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final month = AppDates.addMonths(startMonth, row.index);
    final day = status.debt.dueDay;
    final when = day == null
        ? monthLabel(context, month)
        : DateFormat.yMMMd(locale).format(dueDateIn(month, day));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(when, style: theme.textTheme.bodyMedium)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Money.format(row.paymentSen),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                l10n.balanceAfter(Money.format(row.balanceAfterSen)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.finance.subtleText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final card = debt.cardWallet;
    final List<Widget>? tiles = card != null
        ? ref
              .watch(cardPaymentsProvider(card.id))
              .value
              ?.map<Widget>(
                (t) => TransferTile(transfer: t, onTap: () => context.push(Routes.editTransfer(t.id))),
              )
              .toList()
        : ref
              .watch(debtPaymentsProvider(debt.id))
              .value
              ?.map<Widget>(
                (t) => TransactionTile(
                  transaction: t,
                  showWallet: true,
                  onTap: () => context.push(Routes.editTransaction(t.id)),
                ),
              )
              .toList();
    if (tiles == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 24, 6, 8),
          child: Text(l10n.paymentHistory, style: theme.textTheme.titleSmall),
        ),
        if (tiles.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              l10n.noPaymentsYet,
              style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(children: tiles),
            ),
          ),
      ],
    );
  }
}

class _BalanceDialog extends StatefulWidget {
  const _BalanceDialog({required this.initialSen});

  final int initialSen;

  @override
  State<_BalanceDialog> createState() => _BalanceDialogState();
}

class _BalanceDialogState extends State<_BalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
    text: Money.toInputText(widget.initialSen),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.updateBalance),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.updateBalanceBody),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('debtNewBalanceField'),
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [AmountInputFormatter()],
              decoration: InputDecoration(labelText: l10n.debtBalanceLabel, prefixText: '${Money.symbol} '),
              validator: (v) => Money.parseToSen(v ?? '') == null ? l10n.amountInvalid : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        TextButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) Navigator.pop(context, Money.parseToSen(_amount.text));
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

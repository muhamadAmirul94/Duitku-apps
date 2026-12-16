import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/savings_providers.dart';
import '../domain/savings_account.dart';
import 'savings_visuals.dart';

/// One tracked savings account: its balance and the balances recorded over time.
class SavingsAccountDetailScreen extends ConsumerWidget {
  const SavingsAccountDetailScreen({super.key, required this.accountId});

  final int accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(savingsAccountStatusProvider(accountId));
    return status.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(savingsAccountStatusProvider(accountId))),
      ),
      data: (s) => s == null ? Scaffold(appBar: AppBar()) : _AccountDetail(status: s),
    );
  }
}

class _AccountDetail extends ConsumerWidget {
  const _AccountDetail({required this.status});

  final SavingsAccountStatus status;

  SavingsAccount get account => status.account;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteSavingsAccountTitle(account.title(l10n))),
        content: Text(l10n.deleteSavingsAccountBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmDeleteAccount'),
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
      await ref.read(savingsActionsProvider).deleteAccount(account.id);
      messenger.showMessage(l10n.savingsAccountDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _deleteRecord(BuildContext context, WidgetRef ref, BalanceRecord record) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteBalanceRecordTitle),
        content: Text('${dayLabel(context, record.recordedOn)} · ${Money.format(record.balanceSen)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmDeleteRecord'),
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
      await ref.read(savingsActionsProvider).deleteBalanceRecord(record.id);
      messenger.showMessage(l10n.balanceRecordDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final latest = status.latest;
    final previous = status.records.length > 1 ? status.records[1] : null;
    final sincePrevious = status.changeSincePreviousSen;
    final thisYear = status.changeThisYearSen;
    final color = account.kind.color;

    Widget change(String label, int sen) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(
            sen >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            size: 18,
            color: sen >= 0 ? context.finance.income : context.finance.expense,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${Money.format(sen, showPlusSign: true)} $label', style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(account.title(l10n)),
        actions: [
          IconButton(
            tooltip: l10n.editSavingsAccount,
            onPressed: () => context.push(Routes.editSavingsAccount(account.id)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: l10n.delete,
            onPressed: () => _delete(context, ref),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SavingsAvatar(icon: account.kind.icon, color: color, size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              account.subtitle(l10n) ?? l10n.balanceLabel,
                              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                Money.format(status.balanceSen),
                                key: const Key('accountBalance'),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            if (latest != null)
                              Text(
                                l10n.balanceUpdatedOn(dayLabel(context, latest.recordedOn)),
                                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (sincePrevious != null || thisYear != null) const Divider(height: 24),
                  if (sincePrevious != null && previous != null)
                    change(l10n.changeSince(dayLabel(context, previous.recordedOn)), sincePrevious),
                  if (thisYear != null) change(l10n.changeThisYear, thisYear),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('updateAccountBalanceButton'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => _BalanceSheet(status: status),
            ),
            icon: const Icon(Icons.edit_note_rounded),
            label: Text(l10n.updateBalance),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.longTermSavingsNote,
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.balanceHistory),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < status.records.length; i++)
                    ListTile(
                      key: Key('balanceRecord_${status.records[i].id}'),
                      title: Text(
                        Money.format(status.records[i].balanceSen),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      subtitle: Text(
                        [
                          dayLabel(context, status.records[i].recordedOn),
                          if (i + 1 < status.records.length)
                            Money.format(
                              status.records[i].balanceSen - status.records[i + 1].balanceSen,
                              showPlusSign: true,
                            ),
                        ].join(' · '),
                      ),
                      trailing: status.records.length < 2
                          ? null
                          : IconButton(
                              tooltip: l10n.delete,
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => _deleteRecord(context, ref, status.records[i]),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceSheet extends ConsumerStatefulWidget {
  const _BalanceSheet({required this.status});

  final SavingsAccountStatus status;

  @override
  ConsumerState<_BalanceSheet> createState() => _BalanceSheetState();
}

class _BalanceSheetState extends ConsumerState<_BalanceSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
    text: Money.toInputText(widget.status.balanceSen),
  );
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(savingsActionsProvider)
          .recordBalance(
            widget.status.account.id,
            balanceSen: Money.parseToSen(_amount.text)!,
            recordedOn: AppDates.dateKey(_date),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showMessage(l10n.balanceUpdated);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.updateBalance, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  widget.status.account.title(l10n),
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('accountNewBalanceField'),
                  controller: _amount,
                  autofocus: true,
                  keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                  inputFormatters: [AmountInputFormatter()],
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(labelText: l10n.balanceLabel, prefixText: '${Money.symbol} '),
                  validator: (v) => Money.parseToSen(v ?? '') == null ? l10n.balanceInvalid : null,
                ),
                const SizedBox(height: 20),
                Text(l10n.accountBalanceDate, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
                const SizedBox(height: 8),
                Text(
                  l10n.balanceSameDayHelp,
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('confirmAccountBalance'),
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

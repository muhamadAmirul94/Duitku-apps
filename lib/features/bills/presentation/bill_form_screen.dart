import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../categories/application/category_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/widgets/wallet_picker.dart';
import '../application/bill_providers.dart';
import '../application/reminder_sync.dart';
import '../domain/bill.dart';
import '../domain/recurrence.dart';
import 'bill_visuals.dart';

/// Create a bill or recurring income, or edit one when [billId] is set.
class BillFormScreen extends ConsumerWidget {
  const BillFormScreen({super.key, this.initialType = TransactionType.expense, this.billId});

  final TransactionType initialType;
  final int? billId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (billId == null) return _BillForm(initialType: initialType);
    final bill = ref.watch(billByIdProvider(billId!));
    return bill.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(billByIdProvider(billId!))),
      ),
      data: (b) => b == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _BillForm(initialType: b.type, existing: b),
    );
  }
}

class _BillForm extends ConsumerStatefulWidget {
  const _BillForm({required this.initialType, this.existing});

  final TransactionType initialType;
  final Bill? existing;

  @override
  ConsumerState<_BillForm> createState() => _BillFormState();
}

class _BillFormState extends ConsumerState<_BillForm> {
  static const _reminderChoices = <int?>[null, 0, 1, 3, 7];

  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late TransactionType _type = widget.initialType;
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _amount = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.amountSen),
  );
  late Category? _category = widget.existing?.category;
  late Wallet? _wallet = widget.existing?.wallet;
  late Frequency _frequency = widget.existing?.frequency ?? Frequency.monthly;
  late int _interval = widget.existing?.interval ?? 1;
  late DateTime _nextDue = widget.existing?.nextDue ?? DateTime.now();
  late int? _remind = widget.existing == null ? 1 : widget.existing!.remindDaysBefore;
  late bool _active = widget.existing?.isActive ?? true;
  bool _categoryError = false;
  bool _saving = false;

  Bill? get _existing => widget.existing;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Built-in category suggested for a new item until the user picks one.
  Category? _defaultCategory(List<Category> active) {
    final key = _type == TransactionType.income ? 'salary' : 'bills';
    return active.where((c) => c.systemKey == key).firstOrNull ?? active.firstOrNull;
  }

  void _setType(TransactionType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      if (_category?.type != type) _category = null;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final category = _category ?? _defaultCategory(ref.read(categoriesProvider(_type)).value ?? const []);
    final wallets = ref.read(walletsProvider).value ?? const <Wallet>[];
    final wallet = _wallet ?? wallets.firstOrNull;
    final valid = _formKey.currentState!.validate();
    setState(() => _categoryError = category == null);
    if (!valid || category == null || wallet == null) {
      await _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      return;
    }
    final draft = BillDraft(
      type: _type,
      name: _name.text,
      amountSen: Money.parseToSen(_amount.text)!,
      categoryId: category.id,
      walletId: wallet.id,
      frequency: _frequency,
      interval: _interval,
      nextDue: _nextDue,
      remindDaysBefore: _remind,
      isActive: _active,
    );
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final actions = ref.read(billActionsProvider);
      if (_existing == null) {
        await actions.create(draft);
      } else {
        await actions.update(_existing!.id, draft);
      }
      if (!mounted) return;
      context.pop();
      messenger.showMessage(l10n.billSaved);
      await _ensurePermission(messenger, l10n);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  /// Asks for notification permission once a reminder is wanted.
  Future<void> _ensurePermission(ScaffoldMessengerState messenger, AppLocalizations l10n) async {
    final settings = ref.read(settingsControllerProvider).value;
    if (_remind == null || !_active || settings == null || !settings.billReminders) return;
    try {
      final allowed = await ref.read(reminderSchedulerProvider).requestPermission();
      if (!allowed) messenger.showMessage(l10n.notificationsDenied);
    } catch (_) {
      // No notification support on this platform; the bill is saved anyway.
    }
  }

  Future<void> _toggleActive() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final resume = !_existing!.isActive;
    try {
      await ref.read(billActionsProvider).setActive(_existing!.id, active: resume);
      if (!mounted) return;
      context.pop();
      messenger.showMessage(resume ? l10n.billResumedMessage : l10n.billPausedMessage);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteBillTitle),
        content: Text(l10n.deleteBillBody),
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
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(billActionsProvider).delete(_existing!.id);
      if (!mounted) return;
      context.pop();
      messenger.showMessage(l10n.billDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final b = _existing;
    final isIncome = _type == TransactionType.income;
    final accent = isIncome ? context.finance.income : context.finance.expense;
    final categories = ref.watch(categoriesProvider(_type));
    final wallets = ref.watch(walletsProvider);
    final title = b == null
        ? (isIncome ? l10n.newRecurringIncome : l10n.newBill)
        : (isIncome ? l10n.editRecurringIncome : l10n.editBill);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (b != null)
            PopupMenuButton<String>(
              enabled: !_saving,
              onSelected: (v) => switch (v) {
                'active' => _toggleActive(),
                'delete' => _delete(),
                _ => null,
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'active', child: Text(b.isActive ? l10n.pauseBill : l10n.resumeBill)),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(l10n.delete, style: TextStyle(color: theme.colorScheme.error)),
                ),
              ],
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            SegmentedButton<TransactionType>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text(l10n.billKindBill),
                  icon: const Icon(Icons.receipt_long_rounded),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text(l10n.billKindIncome),
                  icon: const Icon(Icons.south_west_rounded),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => _setType(s.first),
            ),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('billNameField'),
              controller: _name,
              maxLength: Bill.maxNameLength,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.billNameLabel, hintText: l10n.billNameHint),
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.billNameRequired : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('billAmountField'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [AmountInputFormatter()],
              style: theme.textTheme.titleLarge?.copyWith(
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                labelText: l10n.billAmountLabel,
                helperText: l10n.billAmountHelp,
                helperMaxLines: 2,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 18, right: 8),
                  child: Text(Money.symbol, style: theme.textTheme.titleLarge?.copyWith(color: accent)),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
              ),
              validator: (v) {
                final sen = Money.parseToSen(v ?? '');
                return (sen == null || sen <= 0) ? l10n.amountInvalid : null;
              },
            ),
            label(l10n.repeatsLabel),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<Frequency>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: Frequency.weekly, label: Text(l10n.frequencyWeekly)),
                  ButtonSegment(value: Frequency.monthly, label: Text(l10n.frequencyMonthly)),
                  ButtonSegment(value: Frequency.yearly, label: Text(l10n.frequencyYearly)),
                ],
                selected: {_frequency},
                onSelectionChanged: (s) => setState(() => _frequency = s.first),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: l10n.intervalMore,
                  onPressed: _interval > 1 ? () => setState(() => _interval--) : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Expanded(
                  child: Text(
                    frequencyLabel(l10n, _frequency, _interval),
                    key: const Key('billInterval'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: l10n.intervalLess,
                  onPressed: _interval < Bill.maxInterval ? () => setState(() => _interval++) : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
            label(b == null ? l10n.firstDateLabel : l10n.nextDateLabel),
            DateField(value: _nextDue, allowFuture: true, onChanged: (d) => setState(() => _nextDue = d)),
            label(l10n.reminderLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final days in _reminderChoices)
                  ChoiceChip(
                    label: Text(
                      days == null
                          ? l10n.reminderNone
                          : days == 0
                          ? l10n.reminderOnDay
                          : l10n.reminderDaysBefore(days),
                    ),
                    selected: _remind == days,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _remind = days),
                  ),
              ],
            ),
            label(l10n.categoryLabel),
            categories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(categoriesProvider(_type))),
              data: (active) {
                final selected = _category ?? _defaultCategory(active);
                final items = [...active, if (selected != null && !active.contains(selected)) selected];
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in items)
                      ChoiceChip(
                        avatar: Icon(c.icon, size: 18, color: c == selected ? Colors.white : c.color),
                        label: Text(c.label(l10n)),
                        selected: c == selected,
                        showCheckmark: false,
                        selectedColor: c.color,
                        labelStyle: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontWeight: FontWeight.w600,
                          color: c == selected ? Colors.white : theme.colorScheme.onSurface,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onSelected: (_) => setState(() {
                          _category = c;
                          _categoryError = false;
                        }),
                      ),
                  ],
                );
              },
            ),
            if (_categoryError)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  l10n.categoryRequired,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
            label(l10n.walletLabel),
            wallets.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(walletsProvider)),
              data: (active) => WalletPicker(
                wallets: [...active, if (_wallet != null && !active.contains(_wallet)) _wallet!],
                selected: _wallet ?? active.firstOrNull,
                onSelected: (w) => setState(() => _wallet = w),
              ),
            ),
            if (b != null) ...[
              if (b.debtId != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.handshake_outlined, size: 18, color: context.finance.subtleText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.billLinkedToDebt,
                          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                title: Text(l10n.billActiveLabel),
                subtitle: Text(l10n.billActiveHelp),
                onChanged: (v) => setState(() => _active = v),
              ),
              _PaymentHistory(billId: b.id),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
        ),
      ),
    );
  }
}

class _PaymentHistory extends ConsumerWidget {
  const _PaymentHistory({required this.billId});

  final int billId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final payments = ref.watch(billPaymentsProvider(billId)).value;
    if (payments == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 10),
          child: Text(l10n.paymentHistory, style: theme.textTheme.titleSmall),
        ),
        if (payments.isEmpty)
          Text(
            l10n.noPaymentsYet,
            style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [for (final t in payments) TransactionTile(transaction: t, showWallet: true)],
              ),
            ),
          ),
      ],
    );
  }
}

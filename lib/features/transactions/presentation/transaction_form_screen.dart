import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../budgets/application/budget_providers.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/presentation/widgets/budget_summary_card.dart';
import '../../budgets/presentation/widgets/budget_visuals.dart';
import '../../categories/application/category_providers.dart';
import '../application/transaction_providers.dart';
import '../domain/category.dart';
import '../domain/money_transaction.dart';
import '../domain/transaction_type.dart';
import 'category_visuals.dart';
import '../../../core/widgets/feedback.dart';

/// Create a new transaction, or edit one when [transactionId] is given.
class TransactionFormScreen extends ConsumerWidget {
  const TransactionFormScreen({super.key, this.initialType = TransactionType.expense, this.transactionId})
    : _isEdit = transactionId != null;

  final TransactionType initialType;
  final int? transactionId;
  final bool _isEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_isEdit) return _TransactionForm(initialType: initialType);

    final existing = ref.watch(transactionByIdProvider(transactionId!));
    return existing.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(transactionByIdProvider(transactionId!))),
      ),
      data: (tx) => tx == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _TransactionForm(initialType: tx.type, existing: tx),
    );
  }
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm({required this.initialType, this.existing});

  final TransactionType initialType;
  final MoneyTransaction? existing;

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  late TransactionType _type = widget.initialType;
  late final TextEditingController _amount = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.amountSen),
  );
  late final TextEditingController _note = TextEditingController(text: widget.existing?.note ?? '');
  late DateTime _date = widget.existing?.occurredAt ?? DateTime.now();
  late Category? _category = widget.existing?.category;
  bool _categoryError = false;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _setType(TransactionType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      if (_category?.type != type) _category = null;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (AppDates.isSameDay(picked, _date)) return;
      // Keep the real time for today; use midday for other days so the
      // record stays on the chosen calendar day.
      _date = AppDates.isSameDay(picked, now) ? now : DateTime(picked.year, picked.month, picked.day, 12);
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final validForm = _formKey.currentState!.validate();
    setState(() => _categoryError = _category == null);
    if (!validForm || _category == null) return;

    final draft = TransactionDraft(
      type: _type,
      amountSen: Money.parseToSen(_amount.text)!,
      categoryId: _category!.id,
      occurredAt: _date,
      note: _note.text,
    );
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final actions = ref.read(transactionActionsProvider);
      if (_isEdit) {
        await actions.update(widget.existing!.id, draft);
      } else {
        await actions.create(draft);
      }
      final alert = await _budgetAlert(draft);
      if (!mounted) return;
      context.pop();
      messenger.showMessage(alert ?? l10n.transactionSaved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  /// After saving an expense, a warning if its budgets are at 80% or over.
  Future<String?> _budgetAlert(TransactionDraft draft) async {
    if (draft.type != TransactionType.expense) return null;
    try {
      final statuses = await ref.read(budgetRepositoryProvider).statuses(AppDates.monthOf(draft.occurredAt));
      final alert = budgetAlertFor(statuses, draft.categoryId);
      if (alert == null || !mounted) return null;
      final l10n = AppLocalizations.of(context);
      final name = alert.budget.title(l10n);
      return alert.level == BudgetLevel.over
          ? l10n.budgetOverAlert(name, Money.format(-alert.remainingSen))
          : l10n.budgetWarningAlert(name, alert.percentUsed);
    } catch (_) {
      return null; // The transaction is saved; the alert is best effort.
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteTransactionTitle),
        content: Text(l10n.deleteTransactionBody),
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
      await ref.read(transactionActionsProvider).delete(widget.existing!.id);
      if (!mounted) return;
      context.pop();
      messenger.showMessage(l10n.transactionDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final accent = _type == TransactionType.income ? context.finance.income : context.finance.expense;
    final categories = ref.watch(categoriesProvider(_type));

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.editTransaction : l10n.newTransaction),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: l10n.delete,
              onPressed: _saving ? null : _delete,
              icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            SegmentedButton<TransactionType>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text(l10n.expense),
                  icon: const Icon(Icons.north_east_rounded),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text(l10n.income),
                  icon: const Icon(Icons.south_west_rounded),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => _setType(s.first),
            ),
            const SizedBox(height: 28),
            Text(l10n.amountLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('amountField'),
              controller: _amount,
              autofocus: !_isEdit,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [AmountInputFormatter()],
              style: theme.textTheme.headlineMedium?.copyWith(
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: '0.00',
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 18, right: 8),
                  child: Text(Money.symbol, style: theme.textTheme.headlineSmall?.copyWith(color: accent)),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
              ),
              validator: (v) {
                final sen = Money.parseToSen(v ?? '');
                return (sen == null || sen <= 0) ? l10n.amountInvalid : null;
              },
            ),
            const SizedBox(height: 24),
            Text(l10n.categoryLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            categories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(categoriesProvider(_type))),
              data: (active) {
                // Keep an archived category selectable on the transaction that uses it.
                final items = [
                  ...active,
                  if (_category != null && _category!.type == _type && !active.contains(_category))
                    _category!,
                ];
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in items)
                      ChoiceChip(
                        avatar: Icon(c.icon, size: 18, color: c == _category ? Colors.white : c.color),
                        label: Text(c.label(l10n)),
                        selected: c == _category,
                        showCheckmark: false,
                        selectedColor: c.color,
                        labelStyle: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontWeight: FontWeight.w600,
                          color: c == _category ? Colors.white : theme.colorScheme.onSurface,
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
            const SizedBox(height: 24),
            Text(l10n.dateLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Material(
              color: theme.inputDecorationTheme.fillColor,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _pickDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_rounded, size: 20, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppDates.isSameDay(_date, DateTime.now())
                              ? '${l10n.today}, ${DateFormat.yMMMd(locale).format(_date)}'
                              : DateFormat.yMMMEd(locale).format(_date),
                          style: theme.textTheme.bodyLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(Icons.expand_more_rounded, color: theme.colorScheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _note,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.noteLabel,
                hintText: l10n.noteHint,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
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

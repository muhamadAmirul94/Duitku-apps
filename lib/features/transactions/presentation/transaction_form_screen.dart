import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../budgets/application/budget_providers.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/presentation/widgets/budget_summary_card.dart';
import '../../budgets/presentation/widgets/budget_visuals.dart';
import '../../categories/application/category_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../premium/application/premium_controller.dart';
import '../../premium/domain/premium.dart';
import '../../premium/presentation/premium_sheets.dart';
import '../../receipts/application/receipt_providers.dart';
import '../../receipts/domain/receipt.dart';
import '../../receipts/presentation/receipt_widgets.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/widgets/wallet_picker.dart';
import '../application/transaction_providers.dart';
import '../domain/category.dart';
import '../domain/money_transaction.dart';
import '../domain/transaction_type.dart';
import 'category_visuals.dart';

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
  final _amountFocus = FocusNode();
  late DateTime _date = widget.existing?.occurredAt ?? DateTime.now();
  late Category? _category = widget.existing?.category;
  late Wallet? _wallet = widget.existing?.wallet;
  bool _categoryError = false;
  bool _walletError = false;
  bool _saving = false;

  /// Receipts already saved with this transaction.
  List<Receipt> _savedReceipts = const [];

  /// Saved receipts the user removed; deleted when the form is saved.
  final Set<int> _removedReceipts = {};

  /// Photos taken in this form; attached when it is saved, discarded if not.
  final List<String> _newReceipts = [];
  bool _scanning = false;
  late final ReceiptActions _receiptActions;

  bool get _isEdit => widget.existing != null;

  int get _receiptCount =>
      _savedReceipts.where((r) => !_removedReceipts.contains(r.id)).length + _newReceipts.length;

  @override
  void initState() {
    super.initState();
    // Read now: ref cannot be used in dispose.
    _receiptActions = ref.read(receiptActionsProvider);
    if (_isEdit) {
      ref.read(receiptsForTransactionProvider(widget.existing!.id).future).then((receipts) {
        if (mounted) setState(() => _savedReceipts = receipts);
      }, onError: (_) {});
    }
  }

  /// First active wallet, used until the user picks one.
  Wallet? get _defaultWallet {
    final wallets = ref.read(walletsProvider).value;
    return (wallets == null || wallets.isEmpty) ? null : wallets.first;
  }

  @override
  void dispose() {
    // Photos taken here but never saved.
    _receiptActions.discard(_newReceipts);
    _amount.dispose();
    _note.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  void _setType(TransactionType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      if (_category?.type != type) _category = null;
    });
  }

  /// Saves the transaction. With [another], the form stays open for the next one: type, category,
  /// wallet and date are kept, amount, note and receipts start empty.
  Future<void> _save({bool another = false}) async {
    final l10n = AppLocalizations.of(context);
    final validForm = _formKey.currentState!.validate();
    final wallet = _wallet ?? _defaultWallet;
    setState(() {
      _categoryError = _category == null;
      _walletError = wallet == null;
    });
    if (!validForm || _category == null || wallet == null) return;

    final draft = TransactionDraft(
      type: _type,
      amountSen: Money.parseToSen(_amount.text)!,
      categoryId: _category!.id,
      walletId: wallet.id,
      occurredAt: _date,
      note: _note.text,
    );
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final actions = ref.read(transactionActionsProvider);
      final int id;
      if (_isEdit) {
        id = widget.existing!.id;
        await actions.update(id, draft);
      } else {
        id = await actions.create(draft);
      }
      await _receiptActions.change(id, add: _newReceipts, remove: _removedReceipts);
      _newReceipts.clear();
      final alert = await _budgetAlert(draft);
      if (!mounted) return;
      if (another) {
        setState(() {
          _saving = false;
          _amount.clear();
          _note.clear();
        });
        _amountFocus.requestFocus();
      } else {
        context.pop();
      }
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

  Future<void> _addReceipt(ReceiptSource source) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (_receiptCount >= kMaxReceiptsPerTransaction) {
      messenger.showMessage(l10n.receiptLimit(kMaxReceiptsPerTransaction));
      return;
    }
    final String? name;
    try {
      name = await _receiptActions.capture(source);
    } catch (_) {
      messenger.showMessage(l10n.receiptPickFailed);
      return;
    }
    if (name == null) return;
    if (!mounted) {
      _receiptActions.discard([name]);
      return;
    }
    setState(() => _newReceipts.add(name!));
    // Free users have a monthly number of scans; the photo is kept either way.
    final premium = ref.read(isPremiumProvider);
    if (!premium && await ref.read(usageProvider.notifier).scansLeft() <= 0) {
      if (!mounted) return;
      final allowed = await showScanLimitSheet(context, ref);
      if (!mounted) return;
      if (!allowed) {
        messenger.showMessage(l10n.receiptNotScanned);
        return;
      }
    }
    setState(() => _scanning = true);
    final suggestion = await _receiptActions.scan(name);
    if (!mounted) return;
    setState(() => _scanning = false);
    // Only a scan that found something uses up a free scan.
    if (!ref.read(isPremiumProvider) && !suggestion.isEmpty) {
      await ref.read(usageProvider.notifier).recordScan();
    }
    if (suggestion.isEmpty) {
      messenger.showMessage(l10n.receiptNotRead);
      return;
    }
    if (!mounted) return;
    final applied = await showReceiptSuggestionSheet(
      context,
      suggestion,
      noteIsEmpty: _note.text.trim().isEmpty,
    );
    if (applied == null || !mounted) return;
    setState(() {
      if (applied.amountSen != null) _amount.text = Money.toInputText(applied.amountSen!);
      final d = applied.date;
      if (d != null && !AppDates.isSameDay(d, _date)) {
        // Today keeps the current time; other days use midday, as the date field does.
        final now = DateTime.now();
        _date = AppDates.isSameDay(d, now) ? now : DateTime(d.year, d.month, d.day, 12);
      }
      if (applied.merchant != null) _note.text = applied.merchant!;
    });
    _formKey.currentState?.validate();
  }

  void _openReceipt(ReceiptThumb thumb) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => ReceiptViewerScreen(fileName: thumb.fileName)));
  }

  void _removeReceipt(ReceiptThumb thumb) {
    setState(() {
      if (thumb.key.startsWith('new:')) {
        final name = thumb.key.substring(4);
        _newReceipts.remove(name);
        _receiptActions.discard([name]);
      } else {
        _removedReceipts.add(int.parse(thumb.key.substring(6)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final thumbs = [
      for (final r in _savedReceipts)
        if (!_removedReceipts.contains(r.id)) ReceiptThumb(key: 'saved:${r.id}', fileName: r.fileName),
      for (final name in _newReceipts) ReceiptThumb(key: 'new:$name', fileName: name),
    ];
    final accent = _type == TransactionType.income ? context.finance.income : context.finance.expense;
    final categories = ref.watch(categoriesProvider(_type));
    final wallets = ref.watch(walletsProvider);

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
            Row(
              children: [
                Expanded(child: Text(l10n.amountLabel, style: theme.textTheme.titleSmall)),
                if (thumbs.isEmpty)
                  TextButton.icon(
                    key: const Key('scanReceiptButton'),
                    onPressed: _scanning ? null : () => _addReceipt(ReceiptSource.camera),
                    icon: const Icon(Icons.document_scanner_outlined, size: 18),
                    label: Text(l10n.receiptScan),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('amountField'),
              controller: _amount,
              focusNode: _amountFocus,
              autofocus: !_isEdit,
              textInputAction: TextInputAction.done,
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
            Text(l10n.walletLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            wallets.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(walletsProvider)),
              data: (active) => WalletPicker(
                // Keep an archived wallet selectable on the transaction that uses it.
                wallets: [...active, if (_wallet != null && !active.contains(_wallet)) _wallet!],
                selected: _wallet ?? (active.isEmpty ? null : active.first),
                onSelected: (w) => setState(() {
                  _wallet = w;
                  _walletError = false;
                }),
              ),
            ),
            if (_walletError)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  l10n.walletRequired,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 24),
            Text(l10n.dateLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('noteField'),
              controller: _note,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.noteLabel,
                hintText: l10n.noteHint,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 16),
            const _ScansLeft(),
            ReceiptSection(
              thumbs: thumbs,
              canAdd: _receiptCount < kMaxReceiptsPerTransaction,
              busy: _scanning,
              onCamera: () => _addReceipt(ReceiptSource.camera),
              onGallery: () => _addReceipt(ReceiptSource.gallery),
              onOpen: _openReceipt,
              onRemove: _removeReceipt,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: _isEdit
              ? FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save))
              : Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('saveAndAddAnother'),
                        onPressed: _saving ? null : () => _save(another: true),
                        child: Text(l10n.saveAndAddAnother, textAlign: TextAlign.center),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// "3 of 5 free scans left this month", for free users.
class _ScansLeft extends ConsumerWidget {
  const _ScansLeft();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(usageProvider).value;
    if (ref.watch(isPremiumProvider) || usage == null) return const SizedBox.shrink();
    final scans = usage.scans.inMonth(scanMonthOf(ref.watch(clockProvider)()));
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        AppLocalizations.of(context).scansLeft(scans.left, scans.limit),
        key: const Key('scansLeft'),
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

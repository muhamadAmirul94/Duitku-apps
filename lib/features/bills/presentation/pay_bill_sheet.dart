import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/widgets/wallet_picker.dart';
import '../application/bill_providers.dart';
import '../domain/bill.dart';
import 'bill_visuals.dart';

/// Records the current occurrence of [bill] as paid (or received), or skips
/// it. Shows the outcome in a snackbar.
Future<void> showPayBillSheet(BuildContext context, Bill bill) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PayBillSheet(bill: bill),
  );
}

class _PayBillSheet extends ConsumerStatefulWidget {
  const _PayBillSheet({required this.bill});

  final Bill bill;

  @override
  ConsumerState<_PayBillSheet> createState() => _PayBillSheetState();
}

class _PayBillSheetState extends ConsumerState<_PayBillSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
    text: Money.toInputText(widget.bill.amountSen),
  );
  late Wallet _wallet = widget.bill.wallet;
  DateTime _date = DateTime.now();
  bool _saving = false;

  Bill get _bill => widget.bill;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  String _nextDate(BuildContext context) =>
      DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(_bill.followingDue);

  Future<void> _run(Future<void> Function() op, String message) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await op();
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showMessage(message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _pay() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final next = _nextDate(context);
    await _run(
      () => ref
          .read(billActionsProvider)
          .pay(_bill.id, amountSen: Money.parseToSen(_amount.text)!, walletId: _wallet.id, paidAt: _date),
      _bill.isIncome ? l10n.incomeRecorded(next) : l10n.paymentRecorded(next),
    );
  }

  Future<void> _skip() async {
    final l10n = AppLocalizations.of(context);
    await _run(() => ref.read(billActionsProvider).skip(_bill.id), l10n.skippedTo(_nextDate(context)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final wallets = ref.watch(walletsProvider).value ?? const <Wallet>[];
    final today = DateTime.now();
    final accent = _bill.isIncome ? context.finance.income : context.finance.expense;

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
                Text(
                  _bill.isIncome ? l10n.billReceiveTitle : l10n.billPayTitle,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_bill.name} · ${_bill.dueLabel(context, today)}',
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('payAmountField'),
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [AmountInputFormatter()],
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.amountLabel,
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
                const SizedBox(height: 20),
                Text(l10n.walletLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                WalletPicker(
                  // Keep the bill's wallet even if it has been archived.
                  wallets: [...wallets, if (!wallets.contains(_wallet)) _wallet],
                  selected: _wallet,
                  onSelected: (w) => setState(() => _wallet = w),
                ),
                const SizedBox(height: 20),
                Text(l10n.dateLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _pay,
                    child: Text(_bill.isIncome ? l10n.markReceived : l10n.markPaid),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(onPressed: _saving ? null : _skip, child: Text(l10n.skipOccurrence)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

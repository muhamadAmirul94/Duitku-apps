import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/wallet_providers.dart';
import '../domain/transfer.dart';
import '../domain/wallet.dart';
import 'widgets/wallet_picker.dart';

/// Record money moved between two wallets, or edit a transfer when
/// [transferId] is set.
class TransferFormScreen extends ConsumerWidget {
  const TransferFormScreen({super.key, this.transferId});

  final int? transferId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (transferId == null) return const _TransferForm();
    final transfer = ref.watch(transferByIdProvider(transferId!));
    return transfer.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(transferByIdProvider(transferId!))),
      ),
      data: (t) => t == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _TransferForm(existing: t),
    );
  }
}

class _TransferForm extends ConsumerStatefulWidget {
  const _TransferForm({this.existing});

  final Transfer? existing;

  @override
  ConsumerState<_TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends ConsumerState<_TransferForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.amountSen),
  );
  late final TextEditingController _note = TextEditingController(text: widget.existing?.note ?? '');
  late DateTime _date = widget.existing?.occurredAt ?? DateTime.now();
  late Wallet? _from = widget.existing?.from;
  late Wallet? _to = widget.existing?.to;
  bool _walletError = false;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final validForm = _formKey.currentState!.validate();
    final walletsOk = _from != null && _to != null && _from != _to;
    setState(() => _walletError = !walletsOk);
    if (!validForm || !walletsOk) return;

    final draft = TransferDraft(
      fromWalletId: _from!.id,
      toWalletId: _to!.id,
      amountSen: Money.parseToSen(_amount.text)!,
      occurredAt: _date,
      note: _note.text,
    );
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final actions = ref.read(walletActionsProvider);
      if (_isEdit) {
        await actions.updateTransfer(widget.existing!.id, draft);
      } else {
        await actions.createTransfer(draft);
      }
      if (!mounted) return;
      context.pop();
      messenger.showMessage(l10n.transferSaved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteTransferTitle),
        content: Text(l10n.deleteTransferBody),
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
      await ref.read(walletActionsProvider).deleteTransfer(widget.existing!.id);
      if (!mounted) return;
      context.pop();
      messenger.showMessage(l10n.transferDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final wallets = ref.watch(walletsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.editTransfer : l10n.newTransfer),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: l10n.delete,
              onPressed: _saving ? null : _delete,
              icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
            ),
        ],
      ),
      body: wallets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(walletsProvider)),
        data: (active) {
          // Keep archived wallets selectable on the transfer that uses them.
          final items = [
            ...active,
            for (final w in [_from, _to])
              if (w != null && !active.contains(w)) w,
          ];
          if (items.length < 2) return _NeedsTwoWallets(l10n: l10n);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: theme.colorScheme.primary, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.transferExplainer,
                            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(l10n.amountLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('transferAmountField'),
                  controller: _amount,
                  autofocus: !_isEdit,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [AmountInputFormatter()],
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 18, right: 8),
                      child: Text(Money.symbol, style: theme.textTheme.headlineSmall),
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  ),
                  validator: (v) {
                    final sen = Money.parseToSen(v ?? '');
                    return (sen == null || sen <= 0) ? l10n.amountInvalid : null;
                  },
                ),
                const SizedBox(height: 24),
                Text(l10n.transferFrom, style: theme.textTheme.titleSmall),
                const SizedBox(height: 12),
                WalletPicker(
                  key: const Key('transferFrom'),
                  wallets: items,
                  selected: _from,
                  disabled: _to,
                  onSelected: (w) => setState(() {
                    _from = w;
                    _walletError = false;
                  }),
                ),
                const SizedBox(height: 16),
                Center(child: Icon(Icons.south_rounded, color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 4),
                Text(l10n.transferTo, style: theme.textTheme.titleSmall),
                const SizedBox(height: 12),
                WalletPicker(
                  key: const Key('transferTo'),
                  wallets: items,
                  selected: _to,
                  disabled: _from,
                  onSelected: (w) => setState(() {
                    _to = w;
                    _walletError = false;
                  }),
                ),
                if (_walletError)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Text(
                      l10n.transferSameWallet,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 24),
                Text(l10n.dateLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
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
          );
        },
      ),
      bottomNavigationBar: (wallets.value?.length ?? 0) < 2 && !_isEdit
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
                child: FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
              ),
            ),
    );
  }
}

class _NeedsTwoWallets extends StatelessWidget {
  const _NeedsTwoWallets({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(
        icon: Icons.swap_horiz_rounded,
        title: l10n.transferNeedsTwoWallets,
        action: FilledButton.icon(
          onPressed: () => context.pushReplacement(Routes.newWallet),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.addWallet),
        ),
      ),
    );
  }
}

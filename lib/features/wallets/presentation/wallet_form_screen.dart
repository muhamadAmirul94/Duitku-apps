import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../application/wallet_providers.dart';
import '../data/wallet_repository.dart';
import '../domain/wallet.dart';
import 'wallet_visuals.dart';

/// Create a wallet, or edit one when [walletId] is set.
class WalletFormScreen extends ConsumerWidget {
  const WalletFormScreen({super.key, this.walletId});

  final int? walletId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (walletId == null) return const _WalletForm();
    final wallet = ref.watch(walletByIdProvider(walletId!));
    return wallet.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(walletByIdProvider(walletId!))),
      ),
      data: (w) => w == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _WalletForm(existing: w),
    );
  }
}

class _WalletForm extends ConsumerStatefulWidget {
  const _WalletForm({this.existing});

  final Wallet? existing;

  @override
  ConsumerState<_WalletForm> createState() => _WalletFormState();
}

class _WalletFormState extends ConsumerState<_WalletForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final TextEditingController _opening = TextEditingController(
    text: (widget.existing?.openingBalanceSen ?? 0) == 0
        ? ''
        : Money.toInputText(widget.existing!.openingBalanceSen.abs()),
  );
  late WalletKind _kind = widget.existing?.kind ?? WalletKind.bank;
  late Color _color = widget.existing?.color ?? categoryColorChoices[3];
  late bool _owed = (widget.existing?.openingBalanceSen ?? 0) < 0;
  late bool _owedTouched = widget.existing != null;
  bool _saving = false;
  bool _initialised = false;

  Wallet? get _existing => widget.existing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialised) {
      _name.text = _existing?.label(AppLocalizations.of(context)) ?? '';
      _initialised = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  void _setKind(WalletKind kind) => setState(() {
    _kind = kind;
    // Credit cards normally start with money owed, unless the user chose.
    if (!_owedTouched) _owed = kind.isLiability;
  });

  /// Null keeps the built-in Cash wallet's translated name.
  String? _nameToSave(AppLocalizations l10n) {
    final name = _name.text.trim();
    final w = _existing;
    if (w != null && w.isSystem && !w.isRenamed && name == w.label(l10n)) return null;
    return name;
  }

  Future<void> _run(Future<void> Function() op, String successMessage) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await op();
      if (!mounted) return;
      context.pop();
      messenger.showMessage(successMessage);
    } on WalletInUseException catch (e) {
      messenger.showMessage(l10n.walletInUse(e.recordCount));
    } on LastWalletException {
      messenger.showMessage(l10n.lastWalletError);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    final sen = _opening.text.trim().isEmpty ? 0 : Money.parseToSen(_opening.text)!;
    final draft = WalletDraft(
      kind: _kind,
      name: _nameToSave(l10n),
      colorValue: _color.toARGB32(),
      openingBalanceSen: _owed ? -sen : sen,
    );
    final actions = ref.read(walletActionsProvider);
    await _run(
      () async =>
          _existing == null ? await actions.create(draft) : await actions.update(_existing!.id, draft),
      l10n.walletSaved,
    );
  }

  Future<void> _resetName() async {
    final l10n = AppLocalizations.of(context);
    await _run(() => ref.read(walletActionsProvider).resetName(_existing!.id), l10n.walletSaved);
  }

  Future<void> _toggleArchive() async {
    final l10n = AppLocalizations.of(context);
    final archive = !_existing!.isArchived;
    await _run(
      () => ref.read(walletActionsProvider).setArchived(_existing!.id, archived: archive),
      archive ? l10n.walletArchived : l10n.walletRestored,
    );
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteWalletTitle),
        content: Text(l10n.deleteWalletBody),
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
    await _run(() => ref.read(walletActionsProvider).delete(_existing!.id), l10n.walletDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final w = _existing;
    final preview = Wallet(
      id: w?.id ?? 0,
      kind: _kind,
      systemKey: null,
      customName: _name.text,
      color: _color,
      openingBalanceSen: 0,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(w == null ? l10n.newWallet : l10n.editWallet),
        actions: [
          if (w != null)
            PopupMenuButton<String>(
              enabled: !_saving,
              onSelected: (v) => switch (v) {
                'archive' => _toggleArchive(),
                'delete' => _delete(),
                _ => null,
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'archive',
                  child: Text(w.isArchived ? l10n.restoreCategory : l10n.archiveCategory),
                ),
                if (!w.isSystem)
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(child: WalletAvatar(wallet: preview, size: 72)),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('walletNameField'),
              controller: _name,
              maxLength: Wallet.maxNameLength,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.walletNameLabel, hintText: l10n.walletNameHint),
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.walletNameRequired : null,
            ),
            if (w != null && w.isRenamed)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _saving ? null : _resetName,
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: Text(l10n.resetName),
                ),
              ),
            const SizedBox(height: 12),
            Text(l10n.walletTypeLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final kind in WalletKind.values)
                  ChoiceChip(
                    avatar: Icon(kind.icon, size: 18, color: kind == _kind ? Colors.white : _color),
                    label: Text(kind.label(l10n)),
                    selected: kind == _kind,
                    showCheckmark: false,
                    selectedColor: _color,
                    labelStyle: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontWeight: FontWeight.w600,
                      color: kind == _kind ? Colors.white : theme.colorScheme.onSurface,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (_) => _setKind(kind),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(l10n.openingBalanceLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('openingBalanceField'),
              controller: _opening,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [AmountInputFormatter()],
              style: theme.textTheme.titleLarge?.copyWith(
                color: _owed ? context.finance.expense : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: '0.00',
                helperText: l10n.openingBalanceHelp,
                helperMaxLines: 2,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 18, right: 8),
                  child: Text(
                    _owed ? '-${Money.symbol}' : Money.symbol,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: _owed ? context.finance.expense : null,
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                return Money.parseToSen(v) == null ? l10n.openingBalanceInvalid : null;
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _owed,
              title: Text(l10n.openingOwedLabel),
              subtitle: Text(l10n.openingOwedHelp),
              onChanged: (v) => setState(() {
                _owed = v;
                _owedTouched = true;
              }),
            ),
            const SizedBox(height: 16),
            Text(l10n.categoryColorLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final color in categoryColorChoices)
                  Semantics(
                    button: true,
                    selected: color.toARGB32() == _color.toARGB32(),
                    child: GestureDetector(
                      onTap: () => setState(() => _color = color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color.toARGB32() == _color.toARGB32()
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: color.toARGB32() == _color.toARGB32()
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                            : null,
                      ),
                    ),
                  ),
              ],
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

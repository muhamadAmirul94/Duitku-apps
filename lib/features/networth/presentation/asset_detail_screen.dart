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
import '../../dashboard/application/dashboard_providers.dart';
import '../../savings/presentation/savings_visuals.dart';
import '../../settings/application/settings_controller.dart';
import '../application/net_worth_providers.dart';
import '../domain/asset.dart';
import 'asset_visuals.dart';

/// One asset or liability: its value and the values recorded over time.
class AssetDetailScreen extends ConsumerWidget {
  const AssetDetailScreen({super.key, required this.assetId});

  final int assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(assetStatusProvider(assetId));
    return status.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(assetStatusProvider(assetId))),
      ),
      data: (s) => s == null ? Scaffold(appBar: AppBar()) : _AssetDetail(status: s),
    );
  }
}

class _AssetDetail extends ConsumerWidget {
  const _AssetDetail({required this.status});

  final AssetStatus status;

  Asset get asset => status.asset;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String action,
    required Key key,
    bool destructive = false,
  }) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: key,
            onPressed: () => Navigator.pop(context, true),
            style: destructive
                ? TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error)
                : null,
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed == true && context.mounted;
  }

  Future<void> _run(BuildContext context, Future<void> Function() action, String done) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showMessage(done);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      context,
      title: l10n.deleteAssetTitle(asset.name),
      body: l10n.deleteAssetBody,
      action: l10n.delete,
      key: const Key('confirmDeleteAsset'),
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final actions = ref.read(assetActionsProvider);
    context.pop();
    await _run(context, () => actions.delete(asset.id), l10n.assetDeleted);
  }

  Future<void> _close(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      context,
      title: l10n.markClosed,
      body: l10n.markClosedBody,
      action: l10n.markClosed,
      key: const Key('confirmCloseAsset'),
    );
    if (!ok || !context.mounted) return;
    await _run(context, () => ref.read(assetActionsProvider).close(asset.id), l10n.markClosedDone);
  }

  Future<void> _deleteRecord(BuildContext context, WidgetRef ref, ValueRecord record) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      context,
      title: l10n.deleteValueTitle,
      body: '${dayLabel(context, record.recordedOn)} · ${Money.format(record.valueSen)}',
      action: l10n.delete,
      key: const Key('confirmDeleteValue'),
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await _run(context, () => ref.read(assetActionsProvider).deleteRecord(record.id), l10n.valueDeleted);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    String money(int sen, {bool sign = false}) =>
        hidden ? Money.hidden : Money.format(sen, showPlusSign: sign);
    final latest = status.latest;
    final change = status.changeSincePreviousSen;
    final kind = asset.kind;

    return Scaffold(
      appBar: AppBar(
        title: Text(asset.name),
        actions: [
          IconButton(
            tooltip: asset.isLiability ? l10n.editLiability : l10n.editAsset,
            onPressed: () => context.push(Routes.editAsset(asset.id)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            key: const Key('deleteAssetButton'),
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
              child: Row(
                children: [
                  SavingsAvatar(icon: kind.icon, color: kind.color, size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asset.isArchived
                              ? '${kind.label(l10n)} · ${l10n.netWorthClosed}'
                              : kind.label(l10n),
                          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            money(status.valueSen),
                            key: const Key('assetValue'),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: asset.isLiability ? context.finance.expense : null,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        if (latest != null)
                          Text(
                            l10n.netWorthUpdated(dayLabel(context, latest.recordedOn)),
                            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                          ),
                        if (change != null && change != 0)
                          Text(
                            money(change, sign: true),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: (change > 0) != asset.isLiability
                                  ? context.finance.income
                                  : context.finance.expense,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (asset.note != null) ...[
            const SizedBox(height: 12),
            Text(asset.note!, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: 16),
          if (asset.isArchived)
            OutlinedButton.icon(
              key: const Key('reopenAssetButton'),
              onPressed: () =>
                  _run(context, () => ref.read(assetActionsProvider).reopen(asset.id), l10n.reopenAssetDone),
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l10n.reopenAsset),
            )
          else ...[
            FilledButton.icon(
              key: const Key('updateAssetValueButton'),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => _ValueSheet(status: status),
              ),
              icon: const Icon(Icons.edit_note_rounded),
              label: Text(l10n.updateValue),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('closeAssetButton'),
              onPressed: () => _close(context, ref),
              icon: const Icon(Icons.sell_outlined),
              label: Text(l10n.markClosed),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            l10n.assetValueNote,
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.valueHistory),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < status.records.length; i++)
                    ListTile(
                      key: Key('valueRecord_${status.records[i].id}'),
                      title: Text(
                        money(status.records[i].valueSen),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      subtitle: Text(
                        [
                          dayLabel(context, status.records[i].recordedOn),
                          if (i + 1 < status.records.length)
                            money(status.records[i].valueSen - status.records[i + 1].valueSen, sign: true),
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

class _ValueSheet extends ConsumerStatefulWidget {
  const _ValueSheet({required this.status});

  final AssetStatus status;

  @override
  ConsumerState<_ValueSheet> createState() => _ValueSheetState();
}

class _ValueSheetState extends ConsumerState<_ValueSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
    text: Money.toInputText(widget.status.valueSen),
  );
  late DateTime _date = AppDates.startOfDay(ref.read(clockProvider)());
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
          .read(assetActionsProvider)
          .recordValue(
            widget.status.asset.id,
            valueSen: Money.parseToSen(_amount.text)!,
            recordedOn: AppDates.dateKey(_date),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showMessage(l10n.valueUpdated);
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
    final asset = widget.status.asset;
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
                Text(l10n.updateValue, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  asset.name,
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('assetNewValueField'),
                  controller: _amount,
                  autofocus: true,
                  keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                  inputFormatters: [AmountInputFormatter()],
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    labelText: asset.isLiability ? l10n.liabilityValueLabel : l10n.assetValueLabel,
                    prefixText: '${Money.symbol} ',
                  ),
                  validator: (v) => Money.parseToSen(v ?? '') == null ? l10n.assetValueInvalid : null,
                ),
                const SizedBox(height: 20),
                Text(l10n.assetValueDate, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
                const SizedBox(height: 8),
                Text(
                  l10n.valueSameDayHelp,
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('confirmAssetValue'),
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

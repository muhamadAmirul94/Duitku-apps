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
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../application/net_worth_providers.dart';
import '../domain/asset.dart';
import 'asset_visuals.dart';

/// Adds an asset or liability with its first value, or edits one when [assetId] is set.
class AssetFormScreen extends ConsumerWidget {
  const AssetFormScreen({super.key, this.assetId, this.liability = false});

  final int? assetId;

  /// For a new item: a liability instead of an asset.
  final bool liability;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (assetId == null) return _AssetForm(liability: liability);
    final asset = ref.watch(assetByIdProvider(assetId!));
    return asset.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(assetByIdProvider(assetId!))),
      ),
      data: (a) => a == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _AssetForm(existing: a, liability: a.isLiability),
    );
  }
}

class _AssetForm extends ConsumerStatefulWidget {
  const _AssetForm({this.existing, required this.liability});

  final Asset? existing;
  final bool liability;

  @override
  ConsumerState<_AssetForm> createState() => _AssetFormState();
}

class _AssetFormState extends ConsumerState<_AssetForm> {
  final _formKey = GlobalKey<FormState>();
  late AssetKind _kind = widget.existing?.kind ?? (widget.liability ? AssetKind.loan : AssetKind.property);
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _note = TextEditingController(text: widget.existing?.note ?? '');
  final _value = TextEditingController();
  late DateTime _date = AppDates.startOfDay(ref.read(clockProvider)());
  bool _saving = false;

  Asset? get _existing => widget.existing;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _value.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final actions = ref.read(assetActionsProvider);
      if (_existing == null) {
        final id = await actions.create(
          _kind,
          name: _name.text,
          note: _note.text,
          valueSen: Money.parseToSen(_value.text)!,
          recordedOn: AppDates.dateKey(_date),
        );
        if (!mounted) return;
        context.pushReplacement(Routes.asset(id));
      } else {
        await actions.update(_existing!.id, _kind, name: _name.text, note: _note.text);
        if (!mounted) return;
        context.pop();
      }
      messenger.showMessage(l10n.assetSaved);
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
    final liability = widget.liability;
    final title = _existing == null
        ? (liability ? l10n.newLiability : l10n.newAsset)
        : (liability ? l10n.editLiability : l10n.editAsset);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 10),
              child: Text(l10n.assetKindLabel, style: theme.textTheme.titleSmall),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in liability ? AssetKind.liabilities : AssetKind.assets)
                  ChoiceChip(
                    key: Key('assetKind_${k.dbValue}'),
                    avatar: Icon(k.icon, size: 18, color: k == _kind ? Colors.white : k.color),
                    label: Text(k.label(l10n)),
                    selected: k == _kind,
                    showCheckmark: false,
                    selectedColor: k.color,
                    labelStyle: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontWeight: FontWeight.w600,
                      color: k == _kind ? Colors.white : theme.colorScheme.onSurface,
                    ),
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('assetNameField'),
              controller: _name,
              maxLength: Asset.maxNameLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.assetNameLabel,
                hintText: liability ? l10n.liabilityNameHint : l10n.assetNameHint,
              ),
              validator: (v) => v == null || v.trim().isEmpty ? l10n.assetNameRequired : null,
            ),
            if (_existing == null) ...[
              const SizedBox(height: 4),
              TextFormField(
                key: const Key('assetValueField'),
                controller: _value,
                keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                inputFormatters: [AmountInputFormatter()],
                style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                decoration: InputDecoration(
                  labelText: liability ? l10n.liabilityValueLabel : l10n.assetValueLabel,
                  prefixText: '${Money.symbol} ',
                ),
                validator: (v) => Money.parseToSen(v ?? '') == null ? l10n.assetValueInvalid : null,
              ),
              const SizedBox(height: 20),
              Text(l10n.assetValueDate, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
            ],
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('assetNoteField'),
              controller: _note,
              maxLength: Asset.maxNoteLength,
              maxLines: 2,
              decoration: InputDecoration(labelText: l10n.assetNoteLabel),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.assetValueNote,
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('saveAssetButton'),
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

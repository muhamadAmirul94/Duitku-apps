import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/presentation/currency_picker.dart';
import '../../settings/presentation/region_settings.dart';
import '../application/profile_controller.dart';
import '../domain/user_profile.dart';
import 'profile_avatar.dart';

/// Used for first-run profile setup and for editing the profile later.
class ProfileFormScreen extends ConsumerStatefulWidget {
  const ProfileFormScreen({super.key, required this.isFirstRun});

  final bool isFirstRun;

  @override
  ConsumerState<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends ConsumerState<ProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late Color _color;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(profileControllerProvider).value;
    _name = TextEditingController(text: existing?.name ?? '');
    _color = existing?.avatarColor ?? AppColors.avatarChoices.first;
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(profileControllerProvider.notifier)
          .save(UserProfile(name: _name.text.trim(), avatarColor: _color));
      if (!mounted) return;
      if (widget.isFirstRun) {
        context.go(Routes.home);
      } else {
        context.pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showMessage(AppLocalizations.of(context).saveFailed);
    }
  }

  // Optional. On first run nothing is recorded yet, so a country also brings its currency, which
  // the user can still change below. Language stays as chosen.
  Future<void> _pickCountry() async {
    final settings = ref.read(settingsControllerProvider).value;
    final picked = await showCountryPicker(context, current: settings?.country);
    if (picked == null || !mounted) return;
    final controller = ref.read(settingsControllerProvider.notifier);
    try {
      await controller.setCountry(picked.country?.code);
      final country = picked.country;
      if (country != null) await controller.setCurrency(Currency.fromCode(country.currencyCode));
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showMessage(AppLocalizations.of(context).saveFailed);
    }
  }

  // Nothing is recorded yet on first run, so the currency changes without a warning.
  Future<void> _pickCurrency() async {
    final picked = await showCurrencyPicker(context, current: Money.currency);
    if (picked == null || !mounted) return;
    try {
      await ref.read(settingsControllerProvider.notifier).setCurrency(picked);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showMessage(AppLocalizations.of(context).saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final preview = UserProfile(name: _name.text.trim().isEmpty ? '?' : _name.text, avatarColor: _color);

    return Scaffold(
      appBar: widget.isFirstRun ? null : AppBar(title: Text(l10n.profileEditTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            children: [
              if (widget.isFirstRun) ...[
                const SizedBox(height: 24),
                Text(l10n.profileSetupTitle, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 10),
                Text(
                  l10n.profileSetupSubtitle,
                  style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 36),
              Center(child: ProfileAvatar(profile: preview, size: 96)),
              const SizedBox(height: 36),
              TextFormField(
                controller: _name,
                autofocus: widget.isFirstRun,
                maxLength: UserProfile.maxNameLength,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: l10n.profileNameLabel,
                  hintText: l10n.profileNameHint,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.profileNameRequired : null,
              ),
              const SizedBox(height: 16),
              Text(l10n.profileAvatarColor, style: theme.textTheme.titleSmall),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final c in AppColors.avatarChoices)
                    Semantics(
                      button: true,
                      selected: c == _color,
                      child: GestureDetector(
                        onTap: () => setState(() => _color = c),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: c == _color ? theme.colorScheme.onSurface : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: c == _color
                              ? const Icon(Icons.check_rounded, color: Colors.white, size: 22)
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              if (widget.isFirstRun) ...[
                const SizedBox(height: 24),
                Text(l10n.profileCountryLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    key: const Key('setupCountryTile'),
                    leading: const Icon(Icons.public_rounded),
                    title: Text(countryName(l10n, ref.watch(settingsControllerProvider).value?.country)),
                    subtitle: Text(l10n.countrySettingHelp),
                    trailing: const Icon(Icons.expand_more_rounded),
                    onTap: _pickCountry,
                  ),
                ),
                const SizedBox(height: 16),
                Text(l10n.currency, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    key: const Key('setupCurrencyTile'),
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(currencyLabel(l10n, Money.currency)),
                    subtitle: Text(l10n.currencySetupHint),
                    trailing: const Icon(Icons.expand_more_rounded),
                    onTap: _pickCurrency,
                  ),
                ),
              ],
              const SizedBox(height: 40),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(widget.isFirstRun ? l10n.profileContinue : l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/region/country.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../ads/application/ads_controller.dart';
import '../../backup/application/backup_service.dart';
import '../../backup/presentation/backup_screen.dart';
import '../../bills/application/reminder_sync.dart';
import '../../insights/application/insight_providers.dart';
import '../../premium/application/premium_controller.dart';
import '../../profile/application/profile_controller.dart';
import '../../profile/presentation/profile_avatar.dart';
import '../../receipts/application/receipt_providers.dart';
import '../../receipts/domain/receipt.dart';
import '../../security/application/app_lock.dart';
import '../application/data_reset_service.dart';
import '../application/settings_controller.dart';
import '../domain/app_settings.dart';
import 'currency_picker.dart';
import 'region_settings.dart';

final packageInfoProvider = FutureProvider<PackageInfo>((ref) => PackageInfo.fromPlatform());

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(settingsControllerProvider).value;
    final profile = ref.watch(profileControllerProvider).value;
    final controller = ref.read(settingsControllerProvider.notifier);
    final version = ref.watch(packageInfoProvider).value;
    final receiptUsage = ref.watch(receiptUsageProvider).value;
    final lockOn = ref.watch(appLockProvider.select((s) => s.enabled));
    final lastBackup = ref.watch(lastBackupProvider).value;
    final premium = ref.watch(isPremiumProvider);
    final adPrivacy = ref.watch(adsProvider.select((s) => s.privacyOptions)) && !premium;
    final insightsOn = ref.watch(insightPrefsProvider).value?.enabled ?? true;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (profile != null)
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: ProfileAvatar(profile: profile, size: 48),
                title: Text(profile.name, style: theme.textTheme.titleMedium),
                subtitle: Text(l10n.profileEditTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.profileEdit),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: const Key('premiumTile'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Icon(Icons.workspace_premium_rounded, color: theme.colorScheme.primary, size: 30),
              title: Text(l10n.premiumTitle, style: theme.textTheme.titleMedium),
              subtitle: Text(premium ? l10n.premiumTileOwned : l10n.premiumTileFree),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.premium),
            ),
          ),
          _SectionTitle(l10n.sectionAppearance),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Label(icon: Icons.palette_outlined, text: l10n.theme),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: ThemeMode.system, label: Text(l10n.themeSystem)),
                        ButtonSegment(value: ThemeMode.light, label: Text(l10n.themeLight)),
                        ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
                      ],
                      selected: {settings?.themeMode ?? ThemeMode.system},
                      onSelectionChanged: (s) => controller.setThemeMode(s.first),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _Label(icon: Icons.translate_rounded, text: l10n.language),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppLanguage>(
                      showSelectedIcon: false,
                      segments: [
                        for (final language in AppLanguage.values)
                          ButtonSegment(value: language, label: Text(language.nativeName)),
                      ],
                      selected: {settings?.language ?? AppLanguage.malay},
                      onSelectionChanged: (s) => controller.setLanguage(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _SectionTitle(l10n.sectionRegion),
          RegionSettingsCard(settings: settings, onChangeCurrency: () => _changeCurrency(context, ref)),
          _SectionTitle(l10n.sectionGeneral),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  key: const Key('settingsInsights'),
                  leading: const Icon(Icons.lightbulb_outline_rounded),
                  title: Text(l10n.insightsSetting),
                  subtitle: Text(l10n.insightsSettingHelp),
                  trailing: Switch(
                    key: const Key('insightsSwitch'),
                    value: insightsOn,
                    onChanged: (v) => ref.read(insightActionsProvider).setEnabled(v),
                  ),
                  onTap: () => context.push(Routes.insights),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.event_repeat_outlined),
                  title: Text(l10n.billsTitle),
                  subtitle: Text(l10n.billsSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.bills),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: Text(l10n.billRemindersSetting),
                  subtitle: Text(l10n.billRemindersSubtitle),
                  value: settings?.billReminders ?? true,
                  onChanged: settings == null ? null : (v) => _setReminders(context, ref, v),
                ),
                const Divider(),
                ListTile(
                  key: const Key('settingsDebtReminders'),
                  leading: const Icon(Icons.notification_important_outlined),
                  title: Text(l10n.debtReminderSettings),
                  subtitle: Text(l10n.debtReminderSettingsHelp),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.debtReminders),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.handshake_outlined),
                  title: Text(l10n.debtsTitle),
                  subtitle: Text(l10n.debtsSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.debts),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.savings_outlined),
                  title: Text(l10n.savingsTitle),
                  subtitle: Text(Region.isMalaysia ? l10n.savingsSubtitle : l10n.savingsSubtitleUniversal),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.savings),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: Text(l10n.walletsTitle),
                  subtitle: Text(l10n.walletsSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.wallets),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: Text(l10n.manageCategories),
                  subtitle: Text(l10n.manageCategoriesSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.categories),
                ),
              ],
            ),
          ),
          _SectionTitle(l10n.sectionPrivacy),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.verified_user_outlined, color: theme.colorScheme.primary),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          l10n.privacyNote,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: context.finance.subtleText,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                ListTile(
                  key: const Key('securityTile'),
                  leading: const Icon(Icons.shield_outlined),
                  title: Text(l10n.securityTitle),
                  subtitle: Text(lockOn ? l10n.securityLockOn : l10n.securityLockOff),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.security),
                ),
                ListTile(
                  key: const Key('backupTile'),
                  leading: const Icon(Icons.backup_outlined),
                  title: Text(l10n.backupTitle),
                  subtitle: Text(
                    lastBackup == null
                        ? l10n.backupNever
                        : l10n.backupLast(formatBackupTime(context, lastBackup)),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.backup),
                ),
                ListTile(
                  key: const Key('receiptStorageTile'),
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(l10n.receiptStorageTitle),
                  subtitle: Text(
                    receiptUsage == null
                        ? ''
                        : '${l10n.receiptCount(receiptUsage.count)} · ${formatBytes(receiptUsage.totalBytes)}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.receiptStorage),
                ),
                if (adPrivacy)
                  ListTile(
                    key: const Key('adPrivacyTile'),
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(l10n.adPrivacyChoices),
                    subtitle: Text(l10n.adPrivacyChoicesSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => ref.read(adsProvider.notifier).showPrivacyOptions(),
                  ),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined, color: theme.colorScheme.error),
                  title: Text(l10n.deleteAllData, style: TextStyle(color: theme.colorScheme.error)),
                  subtitle: Text(l10n.deleteAllDataSubtitle),
                  onTap: () => _confirmDeleteAll(context, ref),
                ),
              ],
            ),
          ),
          _SectionTitle(l10n.sectionAbout),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(l10n.version),
                  subtitle: Text(version == null ? '' : '${version.version} (${version.buildNumber})'),
                ),
                ListTile(
                  leading: const Icon(Icons.brush_outlined),
                  title: Text(l10n.developer),
                  subtitle: const Text('Owns Creative Studio'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _setReminders(BuildContext context, WidgetRef ref, bool enabled) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(settingsControllerProvider.notifier).setBillReminders(enabled);
    if (!enabled) return;
    try {
      final allowed = await ref.read(reminderSchedulerProvider).requestPermission();
      if (!allowed) messenger.showMessage(l10n.notificationsDenied);
    } catch (_) {
      // No notification support on this platform.
    }
  }

  Future<void> _changeCurrency(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final current = Money.currency;
    final picked = await showCurrencyPicker(context, current: current);
    if (picked == null || picked == current || !context.mounted) return;
    // Show what an existing amount will look like, so it is clear nothing is converted.
    const sample = 125000;
    final before = Money.format(sample);
    Money.currency = picked;
    final after = Money.format(sample);
    Money.currency = current;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.currency_exchange_rounded),
        title: Text(l10n.currencyChangeTitle(currencyName(l10n, picked))),
        content: Text(l10n.currencyChangeBody(before, after)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmCurrencyChange'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.currencyChange),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(settingsControllerProvider.notifier).setCurrency(picked);
      messenger.showMessage(l10n.currencyChanged(picked.code));
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: Theme.of(context).colorScheme.error),
        title: Text(l10n.deleteAllDataTitle),
        content: Text(l10n.deleteAllDataBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.deleteAllDataConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(dataResetServiceProvider).deleteAllData();
      if (context.mounted) context.go(Routes.splash);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showMessage(l10n.saveFailed);
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: context.finance.subtleText, letterSpacing: 1.1, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Text(text, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}

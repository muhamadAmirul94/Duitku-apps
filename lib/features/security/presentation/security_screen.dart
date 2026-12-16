import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_controller.dart';
import '../application/app_lock.dart';
import '../domain/pin.dart';
import 'pin_setup_screen.dart';

/// Whether the database is encrypted; set in `main()`. Null when unknown
/// (tests), and then nothing is said about it.
final databaseEncryptedProvider = Provider<bool?>((ref) => null);

String autoLockLabel(AppLocalizations l10n, AutoLock a) => switch (a) {
  AutoLock.immediately => l10n.autoLockImmediately,
  AutoLock.after30Seconds => l10n.autoLock30s,
  AutoLock.after1Minute => l10n.autoLock1m,
  AutoLock.after5Minutes => l10n.autoLock5m,
};

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  @override
  void initState() {
    super.initState();
    // A fingerprint may have been added in the phone's settings since.
    ref.read(appLockProvider.notifier).refreshBiometrics();
  }

  Future<void> _toggleLock(bool on) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final flow = on ? PinFlow.create : PinFlow.verify;
    final done = await context.push<bool>(Routes.pin(flow));
    if (done != true) return;
    if (!on) await ref.read(appLockProvider.notifier).disable();
    messenger.showMessage(on ? l10n.appLockTurnedOn : l10n.appLockTurnedOff);
  }

  Future<void> _changePin() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final done = await context.push<bool>(Routes.pin(PinFlow.change));
    if (done == true) messenger.showMessage(l10n.pinChanged);
  }

  Future<void> _toggleFingerprint(bool on) async {
    final l10n = AppLocalizations.of(context);
    final ok = await ref
        .read(appLockProvider.notifier)
        .setBiometrics(on, reason: l10n.fingerprintConfirmReason, title: 'MyBudgetly', cancel: l10n.cancel);
    if (!ok && mounted) ScaffoldMessenger.of(context).showMessage(l10n.fingerprintNotConfirmed);
  }

  Future<void> _pickAutoLock(AutoLock current) async {
    final l10n = AppLocalizations.of(context);
    final chosen = await showDialog<AutoLock>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.lockAfter),
        children: [
          for (final a in AutoLock.values)
            ListTile(
              key: Key('autoLock_${a.name}'),
              title: Text(autoLockLabel(l10n, a)),
              trailing: a == current
                  ? Icon(Icons.check_rounded, color: Theme.of(context).colorScheme.primary)
                  : null,
              onTap: () => Navigator.pop(context, a),
            ),
        ],
      ),
    );
    if (chosen != null) await ref.read(appLockProvider.notifier).setAutoLock(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = ref.watch(appLockProvider);
    final settings = ref.watch(settingsControllerProvider).value;
    final encrypted = ref.watch(databaseEncryptedProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.securityTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Title(l10n.appLock),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  key: const Key('appLockSwitch'),
                  secondary: const Icon(Icons.lock_outline_rounded),
                  title: Text(l10n.appLock),
                  subtitle: Text(l10n.appLockSubtitle),
                  value: lock.enabled,
                  onChanged: lock.loaded ? _toggleLock : null,
                ),
                if (lock.enabled) ...[
                  ListTile(
                    key: const Key('changePin'),
                    leading: const Icon(Icons.pin_outlined),
                    title: Text(l10n.changePin),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _changePin,
                  ),
                  if (lock.biometricsAvailable)
                    SwitchListTile(
                      key: const Key('fingerprintSwitch'),
                      secondary: const Icon(Icons.fingerprint),
                      title: Text(l10n.unlockWithFingerprint),
                      subtitle: Text(l10n.unlockWithFingerprintSubtitle),
                      value: lock.config.biometrics,
                      onChanged: _toggleFingerprint,
                    ),
                  ListTile(
                    key: const Key('autoLockTile'),
                    leading: const Icon(Icons.timer_outlined),
                    title: Text(l10n.lockAfter),
                    subtitle: Text(autoLockLabel(l10n, lock.config.autoLock)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pickAutoLock(lock.config.autoLock),
                  ),
                ],
              ],
            ),
          ),
          _Title(l10n.sectionPrivacyScreen),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  key: const Key('hideBalancesSwitch'),
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: Text(l10n.hideBalances),
                  subtitle: Text(l10n.hideBalancesSubtitle),
                  value: settings?.hideBalances ?? false,
                  onChanged: settings == null
                      ? null
                      : (v) => ref.read(settingsControllerProvider.notifier).setHideBalances(v),
                ),
                SwitchListTile(
                  key: const Key('blockScreenshotsSwitch'),
                  secondary: const Icon(Icons.screenshot_monitor_outlined),
                  title: Text(l10n.blockScreenshots),
                  subtitle: Text(l10n.blockScreenshotsSubtitle),
                  value: settings?.blockScreenshots ?? false,
                  onChanged: settings == null
                      ? null
                      : (v) => ref.read(settingsControllerProvider.notifier).setBlockScreenshots(v),
                ),
              ],
            ),
          ),
          if (encrypted != null) ...[
            _Title(l10n.sectionEncryption),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      encrypted ? Icons.enhanced_encryption_outlined : Icons.no_encryption_outlined,
                      color: encrypted ? theme.colorScheme.primary : theme.colorScheme.error,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            encrypted ? l10n.encryptionOn : l10n.encryptionOff,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            encrypted ? l10n.encryptionOnBody : l10n.encryptionOffBody,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: context.finance.subtleText,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: context.finance.subtleText, fontWeight: FontWeight.w700),
      ),
    );
  }
}

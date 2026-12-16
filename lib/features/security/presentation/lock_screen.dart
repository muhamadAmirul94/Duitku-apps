import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/routes.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/data_reset_service.dart';
import '../application/app_lock.dart';
import 'pin_pad.dart';

/// Covers the app while it is locked. The app underneath keeps its place but
/// is not drawn and is hidden from accessibility services. Until the lock
/// settings are read only the splash screen can show: it waits for
/// [AppLockController.ready] before moving on.
class AppLockGate extends ConsumerWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(appLockProvider);
    final covered = lock.locked;
    return Stack(
      children: [
        ExcludeSemantics(
          excluding: covered,
          child: TickerMode(
            enabled: !covered,
            child: Offstage(offstage: covered, child: child),
          ),
        ),
        if (covered) const Positioned.fill(child: LockScreen()),
      ],
    );
  }
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String? _message;
  bool _error = false;
  bool _forgot = false;
  bool _erasing = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _startWaitTicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(appLockProvider.notifier).waitLeft() == null) _fingerprint();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startWaitTicker() {
    _ticker?.cancel();
    if (ref.read(appLockProvider.notifier).waitLeft() == null) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (ref.read(appLockProvider.notifier).waitLeft() == null) {
        _ticker?.cancel();
        setState(() {
          _message = null;
          _error = false;
        });
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _fingerprint() async {
    final lock = ref.read(appLockProvider);
    if (!lock.canUseBiometrics) return;
    final l10n = AppLocalizations.of(context);
    await ref
        .read(appLockProvider.notifier)
        .unlockWithBiometrics(
          reason: l10n.fingerprintReason,
          title: 'MyBudgetly',
          cancel: l10n.fingerprintUsePin,
        );
  }

  Future<void> _pin(String pin) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref.read(appLockProvider.notifier).unlockWithPin(pin);
    if (!mounted || result == PinCheck.ok) return;
    setState(() {
      _error = true;
      _message = result == PinCheck.wrong ? l10n.pinWrong : null;
    });
    _startWaitTicker();
  }

  Future<void> _erase() async {
    setState(() => _erasing = true);
    try {
      await ref.read(dataResetServiceProvider).deleteAllData();
      ref.read(routerProvider).go(Routes.splash);
    } finally {
      if (mounted) setState(() => _erasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = ref.watch(appLockProvider);
    final wait = ref.read(appLockProvider.notifier).waitLeft();
    final message = wait != null ? l10n.pinWait(formatWait(wait)) : _message;

    return Material(
      key: const Key('lockScreen'),
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: _forgot ? _forgotPanel(l10n, theme) : _pinPanel(l10n, lock, message, wait),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pinPanel(AppLocalizations l10n, AppLockState lock, String? message, Duration? wait) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const SizedBox(height: 36),
        const BrandMark(size: 56),
        const SizedBox(height: 24),
        PinEntry(
          title: l10n.lockTitle,
          message: message,
          error: _error || wait != null,
          enabled: wait == null,
          onCompleted: _pin,
          extraKey: lock.canUseBiometrics
              ? Semantics(
                  button: true,
                  label: l10n.lockUseFingerprint,
                  child: InkResponse(
                    key: const Key('pinFingerprint'),
                    radius: 32,
                    onTap: wait == null ? _fingerprint : null,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(Icons.fingerprint, size: 32),
                    ),
                  ),
                )
              : null,
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('forgotPin'),
          onPressed: () => setState(() => _forgot = true),
          child: Text(l10n.lockForgot),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _forgotPanel(AppLocalizations l10n, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 48, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_reset_rounded, size: 40, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text(
            l10n.forgotPinTitle,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(l10n.forgotPinBody, style: theme.textTheme.bodyLarge?.copyWith(height: 1.45)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('forgotPinErase'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              onPressed: _erasing ? null : _erase,
              child: _erasing
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(l10n.forgotPinErase),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _erasing ? null : () => setState(() => _forgot = false),
              child: Text(l10n.cancel),
            ),
          ),
        ],
      ),
    );
  }
}

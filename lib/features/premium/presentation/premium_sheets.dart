import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../ads/application/ads_controller.dart';
import '../../ads/application/ads_platform.dart';
import '../application/premium_controller.dart';
import '../domain/premium.dart';

/// A small "Premium" label for features free users do not have.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: scheme.tertiaryContainer, borderRadius: BorderRadius.circular(6)),
      child: Text(
        AppLocalizations.of(context).premiumBadge,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: scheme.onTertiaryContainer, fontWeight: FontWeight.w700),
      ),
    );
  }
}

enum _Choice { ad, premium }

/// Asks a free user who has run out of something: watch a rewarded ad, get
/// Premium, or leave it. Returns true when the user may go ahead (the ad's
/// reward was earned, or Premium is now owned).
Future<bool> _offer(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String body,
  required String adLabel,
  required IconData icon,
  required Key key,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        key: key,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('offerPremium'),
                onPressed: () => Navigator.pop(context, _Choice.premium),
                icon: const Icon(Icons.workspace_premium_rounded),
                label: Text(l10n.getPremium),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('offerWatchAd'),
                onPressed: () => Navigator.pop(context, _Choice.ad),
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: Text(adLabel),
              ),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.notNow)),
            ],
          ),
        ),
      );
    },
  );
  if (choice == null || !context.mounted) return false;
  if (choice == _Choice.premium) {
    await context.push(Routes.premium);
    return ref.read(isPremiumProvider);
  }
  final outcome = await ref.read(adsProvider.notifier).showRewarded();
  switch (outcome) {
    case RewardOutcome.earned:
      return true;
    case RewardOutcome.notEarned:
      messenger.showMessage(l10n.adNotFinished);
    case RewardOutcome.unavailable:
      messenger.showMessage(l10n.adUnavailable);
  }
  return false;
}

/// The user has no free receipt scans left. Returns true if a scan may run
/// now (scans were added by an ad, or Premium was bought).
Future<bool> showScanLimitSheet(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await _offer(
    context,
    ref,
    key: const Key('scanLimitSheet'),
    icon: Icons.document_scanner_outlined,
    title: l10n.scanLimitTitle,
    body: l10n.scanLimitBody,
    adLabel: l10n.watchAdForScans(kScansPerRewardedAd),
  );
  if (ok && !ref.read(isPremiumProvider)) {
    await ref.read(usageProvider.notifier).addScans(kScansPerRewardedAd);
    messenger.showMessage(l10n.scansAdded(kScansPerRewardedAd));
  }
  return ok;
}

/// A free user asked for a PDF. Returns true if this PDF may be exported (a
/// credit was earned with an ad, or Premium was bought). The credit is used
/// when the export succeeds.
Future<bool> showPdfLockedSheet(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final ok = await _offer(
    context,
    ref,
    key: const Key('pdfLockedSheet'),
    icon: Icons.picture_as_pdf_outlined,
    title: l10n.pdfLockedTitle,
    body: l10n.pdfLockedBody,
    adLabel: l10n.watchAdForPdf,
  );
  if (ok && !ref.read(isPremiumProvider)) await ref.read(usageProvider.notifier).addPdfCredit();
  return ok;
}

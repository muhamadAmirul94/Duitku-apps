import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/region/country.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/premium_controller.dart';
import '../domain/premium.dart';

/// MyBudgetly Premium: one lifetime purchase. The price comes from Google
/// Play in the user's own currency; nothing here is hard-coded.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(premiumProvider.notifier).loadProduct());
  }

  Future<void> _buy() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref.read(premiumProvider.notifier).buy();
    switch (result) {
      case BuyResult.purchased:
        messenger.showMessage(l10n.premiumThanks);
      case BuyResult.pending:
        messenger.showMessage(l10n.premiumPending);
      case BuyResult.unavailable:
        messenger.showMessage(l10n.premiumStoreUnavailable);
      case BuyResult.failed:
        messenger.showMessage(l10n.premiumFailed);
      case BuyResult.cancelled:
        break;
    }
  }

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final found = await ref.read(premiumProvider.notifier).restore();
    messenger.showMessage(switch (found) {
      true => l10n.premiumRestored,
      false => l10n.premiumNotFound,
      null => l10n.premiumStoreUnavailable,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final premium = ref.watch(premiumProvider);
    final product = premium.product;

    final features = [
      (Icons.block_rounded, l10n.premiumNoAds, l10n.premiumNoAdsBody),
      (Icons.document_scanner_outlined, l10n.premiumScans, l10n.premiumScansBody(kFreeScansPerMonth)),
      (Icons.picture_as_pdf_outlined, l10n.premiumPdf, l10n.premiumPdfBody),
      (Icons.insights_rounded, l10n.premiumPlanner, l10n.premiumPlannerBody),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.premiumTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                const Icon(Icons.workspace_premium_rounded, size: 48, color: AppColors.emerald300),
                const SizedBox(height: 12),
                Text(
                  premium.owned ? l10n.premiumOwnedTitle : l10n.premiumTagline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  premium.owned ? l10n.premiumOwnedBody : l10n.premiumIntro,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy200, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                for (final (icon, title, body) in features)
                  ListTile(
                    leading: Icon(icon, color: theme.colorScheme.primary),
                    title: Text(title),
                    subtitle: Text(body),
                    trailing: premium.owned
                        ? Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary)
                        : null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            Region.isMalaysia ? l10n.premiumFreeNote : l10n.premiumFreeNoteUniversal,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (premium.pending && !premium.owned) ...[
            const SizedBox(height: 12),
            Text(l10n.premiumPending, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
      bottomNavigationBar: premium.owned
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: const Key('buyPremium'),
                      onPressed: premium.busy ? null : _buy,
                      child: premium.busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(product == null ? l10n.getPremium : l10n.premiumBuy(product.price)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      premium.productChecked && product == null
                          ? l10n.premiumStoreUnavailable
                          : l10n.premiumOneTime,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    TextButton(
                      key: const Key('restorePremium'),
                      onPressed: premium.busy ? null : _restore,
                      child: Text(l10n.premiumRestore),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

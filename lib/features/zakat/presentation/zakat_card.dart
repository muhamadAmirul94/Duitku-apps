import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_controller.dart';
import '../application/zakat_providers.dart';
import 'zakat_screen.dart';

/// Home card, only while Islamic finance is on: zakat on today's figures and the zakat date.
class ZakatCard extends ConsumerWidget {
  const ZakatCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(settingsControllerProvider.select((s) => s.value?.islamicOptions ?? false));
    if (!on) return const SizedBox.shrink();
    final z = ref.watch(zakatProvider).value;
    if (z == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    final r = z.result;
    final days = z.daysToHaul;
    final headline = !r.hasNisab
        ? l10n.zakatSetNisab
        : r.meetsNisab
        ? '${l10n.zakatDue}: ${hidden ? Money.hidden : Money.format(zakatToPay(r.dueSen))}'
        : l10n.zakatBelowNisab;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        key: const Key('zakatCard'),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(Routes.zakat),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: SectionHeader(
                    title: l10n.zakatTitle,
                    action: l10n.seeAll,
                    onAction: () => context.push(Routes.zakat),
                  ),
                ),
                Text(headline, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  days == null ? l10n.zakatSetDate : '${l10n.zakatDate}: ${zakatDaysText(l10n, days)}',
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

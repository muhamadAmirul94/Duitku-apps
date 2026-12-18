import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/insight_providers.dart';
import 'insight_tile.dart';

/// Home card with the most useful insights. Hidden when there are none or insights are off.
class InsightsCard extends ConsumerWidget {
  const InsightsCard({super.key});

  static const _shown = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(insightsProvider).value;
    if (insights == null || insights.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        key: const Key('insightsCard'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: SectionHeader(
                  title: l10n.insightsTitle,
                  action: insights.length > _shown ? l10n.insightsMore(insights.length) : l10n.seeAll,
                  onAction: () => context.push(Routes.insights),
                ),
              ),
              for (final insight in insights.take(_shown)) InsightTile(insight: insight),
            ],
          ),
        ),
      ),
    );
  }
}

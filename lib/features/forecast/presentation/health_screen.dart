import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/forecast_providers.dart';
import '../domain/health.dart';
import 'health_text.dart';

/// The health score with every part, what it measured and how it is scored.
class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final health = ref.watch(healthScoreProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTitle)),
      body: health.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(healthScoreProvider)),
        data: (h) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            _ScoreCard(score: h),
            const SizedBox(height: 16),
            for (final c in h.components) ...[_PartCard(component: c), const SizedBox(height: 12)],
            const SizedBox(height: 4),
            _Footnote(text: l10n.healthScaledNote, icon: Icons.balance_rounded),
            _Footnote(text: l10n.healthDisclaimer, icon: Icons.lock_outline_rounded),
          ],
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.score});

  final HealthScore score;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final total = score.total;
    final color = total == null ? context.finance.subtleText : healthColor(context, total);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Semantics(
              label: total == null
                  ? l10n.healthUnavailable
                  : '${l10n.healthScoreOf(total)}, ${l10n.band(score.band!)}',
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 132,
                  height: 132,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: (total ?? 0) / 100,
                          strokeWidth: 10,
                          color: color,
                          backgroundColor: color.withValues(alpha: 0.15),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            total?.toString() ?? '–',
                            key: const Key('healthTotal'),
                            style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '/ 100',
                            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (total != null)
              Text(
                l10n.band(score.band!),
                style: theme.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w800),
              ),
            const SizedBox(height: 8),
            Text(
              total == null ? l10n.healthNotEnough : l10n.healthBasedOn(score.months),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartCard extends StatelessWidget {
  const _PartCard({required this.component});

  final HealthComponent component;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final points = component.points;
    final color = points == null
        ? context.finance.subtleText
        : healthColor(context, points * 100 ~/ HealthScore.partMax);
    return Card(
      key: Key('healthPart_${component.part.name}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l10n.partTitle(component.part), style: theme.textTheme.titleMedium)),
                const SizedBox(width: 8),
                Text(
                  points == null ? l10n.healthUnavailable : l10n.healthPoints(points, HealthScore.partMax),
                  style: theme.textTheme.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (points ?? 0) / HealthScore.partMax,
                minHeight: 6,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 10),
            Text(l10n.partValue(component, locale), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
              l10n.partHelp(component.part),
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
          ],
        ),
      ),
    );
  }
}

class _Footnote extends StatelessWidget {
  const _Footnote({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: context.finance.subtleText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
          ),
        ],
      ),
    );
  }
}

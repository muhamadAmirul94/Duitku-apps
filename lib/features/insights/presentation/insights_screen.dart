import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/insight_providers.dart';
import 'insight_tile.dart';

/// Every current insight, with a note on how they are made and a way to bring back dismissed ones.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prefs = ref.watch(insightPrefsProvider).value;
    final insights = ref.watch(insightsProvider);

    Future<void> run(Future<void> Function() action, String done) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await action();
        if (done.isNotEmpty) messenger.showMessage(done);
      } catch (_) {
        messenger.showMessage(l10n.saveFailed);
      }
    }

    final note = Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: context.finance.subtleText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.insightsPrivacyNote,
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.insightsTitle)),
      body: insights.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(insightsProvider)),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            note,
            if (prefs != null && !prefs.enabled)
              Card(
                child: EmptyState(
                  icon: Icons.lightbulb_outline_rounded,
                  title: l10n.insightsOffTitle,
                  message: l10n.insightsSettingHelp,
                  action: FilledButton(
                    key: const Key('insightsTurnOn'),
                    onPressed: () => run(() => ref.read(insightActionsProvider).setEnabled(true), ''),
                    child: Text(l10n.insightsTurnOn),
                  ),
                ),
              )
            else if (items.isEmpty)
              Card(
                child: EmptyState(
                  icon: Icons.lightbulb_outline_rounded,
                  title: l10n.insightsEmptyTitle,
                  message: l10n.insightsEmptyBody,
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                  child: Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const Divider(),
                        InsightTile(insight: items[i]),
                      ],
                    ],
                  ),
                ),
              ),
            if (prefs != null && prefs.enabled && prefs.dismissed.isNotEmpty) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  key: const Key('insightsRestore'),
                  onPressed: () =>
                      run(() => ref.read(insightActionsProvider).restoreDismissed(), l10n.insightsRestored),
                  icon: const Icon(Icons.restore_rounded),
                  label: Text(l10n.insightsRestore),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

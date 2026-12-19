import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../ads/application/ads_controller.dart';
import '../../bills/application/reminder_sync.dart';

/// Hosts the bottom navigation and the add-transaction button. Ads (consent,
/// then AdMob) start here, once the user is past the splash and the lock.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

/// Screens a notification may open. Anything else in a payload is ignored.
bool isNotificationRoute(String route) =>
    route == Routes.bills ||
    route == Routes.debts ||
    route == Routes.payoffPlanner ||
    route == Routes.zakat ||
    RegExp(r'^/debt/\d+$').hasMatch(route);

class _HomeShellState extends ConsumerState<HomeShell> {
  StreamSubscription<String>? _taps;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      unawaited(ref.read(adsProvider.notifier).start());
      // A notification tap opens its screen. The app lock covers everything until the user
      // unlocks, so the screen is only seen after authentication.
      final scheduler = ref.read(reminderSchedulerProvider);
      _taps = scheduler.taps.listen(_open);
      try {
        final launch = await scheduler.takeLaunchRoute();
        if (launch != null) _open(launch);
      } catch (_) {
        // No notification support: nothing to open.
      }
    });
  }

  void _open(String route) {
    if (!mounted || !isNotificationRoute(route)) return;
    GoRouter.of(context).push(route);
  }

  @override
  void dispose() {
    _taps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final l10n = AppLocalizations.of(context);
    // The dashboard has its own add buttons, so the FAB is shown only on the
    // Transactions tab where it does not cover the charts.
    final showFab = navigationShell.currentIndex == 1;

    return Scaffold(
      body: navigationShell,
      floatingActionButton: showFab
          ? FloatingActionButton(
              heroTag: 'add-transaction',
              tooltip: l10n.addTransaction,
              onPressed: () => context.push(Routes.newTransaction),
              child: const Icon(Icons.add_rounded, size: 30),
            )
          : null,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (i) =>
              navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.space_dashboard_outlined),
              selectedIcon: const Icon(Icons.space_dashboard_rounded),
              label: l10n.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long_rounded),
              label: l10n.navHistory,
            ),
            NavigationDestination(
              icon: const Icon(Icons.pie_chart_outline_rounded),
              selectedIcon: const Icon(Icons.pie_chart_rounded),
              label: l10n.navBudget,
            ),
            NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: const Icon(Icons.insights_rounded),
              label: l10n.navReports,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: l10n.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}

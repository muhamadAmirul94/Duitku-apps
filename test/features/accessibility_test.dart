import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/app/routes.dart';

import '../helpers/demo_data.dart';
import '../helpers/test_app.dart';

/// Every main screen, with realistic data, at the largest common Android font size (200%), in
/// English and Bahasa Melayu (the longer language). Each screen is scrolled to the end, so every
/// row of a lazy list is built and laid out. Any overflow or layout error fails the test.
void main() {
  const tabs = [Routes.home, Routes.transactions, Routes.budgets, Routes.reports, Routes.settings];
  final pushed = [
    Routes.newTransaction,
    Routes.editTransaction(1),
    Routes.newTransfer,
    Routes.wallets,
    Routes.editWallet(2),
    Routes.categories,
    Routes.newBudget,
    Routes.bills,
    Routes.editBill(1),
    Routes.debts,
    Routes.debt(1),
    Routes.payoffPlanner,
    Routes.debtReminders,
    Routes.editDebt(3),
    Routes.debt(3),
    Routes.savings,
    Routes.goal(1),
    Routes.newGoal,
    Routes.newSavingsAccount,
    Routes.search,
    Routes.receiptStorage,
    Routes.security,
    Routes.backup,
    Routes.premium,
    Routes.insights,
    Routes.forecast,
    Routes.health,
    Routes.netWorth,
    Routes.asset(1),
    Routes.zakat,
    Routes.profileEdit,
  ];

  for (final lang in ['en', 'ms']) {
    testWidgets('large text (200%) lays out every screen without overflow: $lang', (tester) async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      await seedDemo(db, lang: lang);
      await pumpApp(tester, db, now: demoNow, textScale: 2);
      await passSplash(tester);

      final problems = <String>[];
      Future<void> check(String where) async {
        await tester.pumpAndSettle();
        for (Object? e = tester.takeException(); e != null; e = tester.takeException()) {
          problems.add('$where: ${e.toString().split('\n').first}');
        }
      }

      Future<void> scrollToEnd(String where) async {
        await check(where);
        for (var i = 0; i < 12; i++) {
          await tester.dragFrom(const Offset(180, 420), const Offset(0, -500));
          await check(where);
        }
      }

      GoRouter router() => GoRouter.of(tester.element(find.byType(Scaffold).last));

      for (final tab in tabs) {
        router().go(tab);
        await scrollToEnd(tab);
      }
      router().go(Routes.home);
      await check(Routes.home);
      for (final route in pushed) {
        unawaited(router().push(route));
        await tester.pumpAndSettle();
        final top = router().routerDelegate.currentConfiguration.last;
        expect(top is ImperativeRouteMatch ? top.matches.uri.toString() : null, route);
        await scrollToEnd(route);
        router().pop();
        await check('$route (closing)');
      }

      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  for (final reduce in [false, true]) {
    testWidgets(
      'Home cards ${reduce ? 'appear at once' : 'fade in'} when reduced motion is ${reduce ? 'on' : 'off'}',
      (tester) async {
        final db = await openTestDatabase();
        addTearDown(db.close);
        await seedDemo(db);
        if (reduce) {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            disableAnimations: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        }
        await pumpApp(tester, db, now: demoNow);
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        final home = find.byKey(const Key('balanceAmount'));
        expect(home, findsOneWidget);
        final faded = tester
            .widgetList<Opacity>(find.ancestor(of: home, matching: find.byType(Opacity)))
            .where((o) => o.opacity < 1);
        expect(faded, reduce ? isEmpty : isNotEmpty);
        await tester.pumpAndSettle();
      },
    );
  }
}

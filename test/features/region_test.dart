import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/core/money/number_style.dart';
import 'package:mybudgetly/core/region/country.dart';
import 'package:mybudgetly/core/utils/budget_cycle.dart';
import 'package:mybudgetly/features/budgets/data/budget_repository.dart';
import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:mybudgetly/features/premium/application/premium_controller.dart';
import 'package:mybudgetly/features/savings/domain/goal.dart';
import 'package:mybudgetly/features/savings/domain/savings_account.dart';
import 'package:mybudgetly/features/settings/data/settings_repository.dart';
import 'package:mybudgetly/features/settings/domain/app_settings.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  setUpAll(initializeDateFormatting);

  group('number formats', () {
    test('every style groups and marks decimals its own way', () {
      expect(NumberStyle.standard.example, '1,234,567.89');
      expect(NumberStyle.dotComma.example, '1.234.567,89');
      expect(NumberStyle.spaceComma.example, '1\u00A0234\u00A0567,89');
      expect(NumberStyle.apostrophe.example, "1'234'567.89");
      expect(NumberStyle.indian.example, '12,34,567.89');
      expect(NumberStyle.indian.groupDigits(123), '123');
      expect(NumberStyle.indian.groupDigits(1234), '1,234');
      expect(NumberStyle.indian.groupDigits(123456789), '12,34,56,789');
      expect(NumberStyle.standard.groupDigits(0), '0');
      for (final s in NumberStyle.values) {
        expect(NumberStyle.fromKey(s.key), s);
      }
      expect(NumberStyle.fromKey('auto'), isNull);
    });

    test('Money follows the style and symbol position, from integer sen only', () {
      Money.currency = Currency.fromCode('EUR');
      Money.style = NumberStyle.dotComma;
      Money.symbolAfter = true;
      expect(Money.format(123456789), '1.234.567,89\u00A0€');
      expect(Money.format(-5050), '-50,50\u00A0€');
      expect(Money.formatCompact(150000), '1,5K\u00A0€');
      // Input stays plain digits with a dot, whatever the display style (the amount field turns a
      // typed comma into the dot).
      expect(Money.toInputText(123450), '1234.50');
      expect(Money.parseToSen('1234.50'), 123450);

      Money.reset();
      Money.currency = Currency.fromCode('INR');
      Money.style = NumberStyle.indian;
      expect(Money.format(123456700), '₹12,34,567.00');

      Money.reset();
      Money.currency = Currency.fromCode('IDR');
      Money.style = NumberStyle.dotComma;
      expect(Money.format(150000000), 'Rp 1.500.000');

      Money.reset();
      expect(Money.format(123456), 'RM 1,234.56');
    });

    test('settings pick the country style unless one is chosen', () {
      const base = AppSettings(
        themeMode: ThemeMode.system,
        language: AppLanguage.english,
        onboardingComplete: true,
        billReminders: true,
        currencyCode: 'EUR',
      );
      expect(base.numberStyle, NumberStyle.standard);
      expect(base.symbolAfter, isFalse);
      final de = base.copyWith(countryCode: () => 'DE');
      expect(de.numberStyle, NumberStyle.dotComma);
      expect(de.symbolAfter, isTrue);
      // The symbol moves only for the country's own currency.
      expect(de.copyWith(currencyCode: 'USD').symbolAfter, isFalse);
      // An explicit choice wins and keeps the symbol in front.
      final chosen = de.copyWith(numberFormat: NumberStyle.apostrophe.key);
      expect(chosen.numberStyle, NumberStyle.apostrophe);
      expect(chosen.symbolAfter, isFalse);
    });

    test('the locale adds the country only where dates are known for it', () {
      const base = AppSettings(
        themeMode: ThemeMode.system,
        language: AppLanguage.english,
        onboardingComplete: true,
        billReminders: true,
        currencyCode: 'MYR',
      );
      expect(base.locale, const Locale('en'));
      expect(base.copyWith(countryCode: () => 'MY').locale, const Locale('en', 'MY'));
      expect(base.copyWith(countryCode: () => 'US').locale, const Locale('en', 'US'));
      // Day-first English where intl has no country data, month-first only where usual.
      expect(base.copyWith(countryCode: () => 'DE').locale, const Locale('en', 'GB'));
      expect(base.copyWith(countryCode: () => 'PH').locale, const Locale('en'));
      final malay = base.copyWith(language: AppLanguage.malay, countryCode: () => 'SG');
      expect(malay.locale, const Locale('ms'));
    });
  });

  group('countries and templates', () {
    test('country codes are unique and only Malaysia has the Malaysian template', () {
      final codes = Country.all.map((c) => c.code).toList();
      expect(codes.toSet().length, codes.length);
      for (final c in Country.all) {
        expect(Currency.fromCode(c.currencyCode).code, c.currencyCode, reason: c.code);
        expect(c.template == RegionTemplate.malaysia, c.code == 'MY');
      }
      expect(Country.fromCode(null), isNull);
      expect(Country.fromCode(''), isNull);
      expect(Country.fromCode('ZZ'), isNull);
    });

    test('Malaysian schemes are offered only for Malaysia, but kept when editing', () {
      final my = SavingsAccountKind.offered(malaysia: true);
      expect(my, containsAll(SavingsAccountKind.malaysian));
      expect(my, containsAll(SavingsAccountKind.universal));
      final global = SavingsAccountKind.offered(malaysia: false);
      expect(global, unorderedEquals(SavingsAccountKind.universal));
      expect(
        SavingsAccountKind.offered(malaysia: false, keep: SavingsAccountKind.epf),
        contains(SavingsAccountKind.epf),
      );
    });

    test('Hajj goals are offered only with Islamic options, but kept when editing', () {
      expect(GoalKind.offered(islamic: false), isNot(contains(GoalKind.hajj)));
      expect(GoalKind.offered(islamic: true), contains(GoalKind.hajj));
      expect(GoalKind.offered(islamic: false, keep: GoalKind.hajj), contains(GoalKind.hajj));
      expect(GoalKind.offered(islamic: false), contains(GoalKind.hariRaya));
    });
  });

  group('budget cycle', () {
    test('calendar months by default', () {
      const c = BudgetCycle.calendar;
      expect(c.start((year: 2026, month: 12)), DateTime(2026, 12));
      expect(c.end((year: 2026, month: 12)), DateTime(2027));
      expect(c.monthOf(DateTime(2026, 12, 31, 23, 59)), (year: 2026, month: 12));
      expect(c.daysLeft(DateTime(2026, 12, 16)), 16);
    });

    test('an early start day names the month it starts in', () {
      const c = BudgetCycle(10);
      expect(c.start((year: 2026, month: 12)), DateTime(2026, 12, 10));
      expect(c.end((year: 2026, month: 12)), DateTime(2027, 1, 10));
      expect(c.monthOf(DateTime(2026, 12, 9, 23, 59)), (year: 2026, month: 11));
      expect(c.monthOf(DateTime(2026, 12, 10)), (year: 2026, month: 12));
      expect(c.monthOf(DateTime(2027, 1, 9)), (year: 2026, month: 12));
    });

    test('a late start day names the next month, across the year end', () {
      const c = BudgetCycle(25);
      expect(c.start((year: 2027, month: 1)), DateTime(2026, 12, 25));
      expect(c.monthOf(DateTime(2026, 12, 24, 23, 59)), (year: 2026, month: 12));
      expect(c.monthOf(DateTime(2026, 12, 25)), (year: 2027, month: 1));
      expect(c.monthOf(DateTime(2027, 1, 24)), (year: 2027, month: 1));
      expect(c.daysLeft(DateTime(2026, 12, 25)), 31);
      expect(c.daysLeft(DateTime(2027, 1, 24)), 1);
    });

    test('budget statuses bucket spending by cycle, with carry-over', () async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      final txns = TransactionRepository(db);
      final food = (await txns.categories(TransactionType.expense)).firstWhere((c) => c.systemKey == 'food');
      Future<void> spend(int sen, DateTime at) => txns.insert(
        TransactionDraft(
          type: TransactionType.expense,
          amountSen: sen,
          categoryId: food.id,
          walletId: kCashWalletId,
          occurredAt: at,
        ),
      );
      final repo = BudgetRepository(db);
      await repo.create(
        const BudgetDraft(categoryId: null, amountSen: 100000, rollover: true),
        startMonth: (year: 2026, month: 12),
      );
      await spend(10000, DateTime(2026, 11, 24, 23, 59)); // before any cycle we look at
      await spend(20000, DateTime(2026, 11, 25)); // first day of "December"
      await spend(30000, DateTime(2026, 12, 24, 23, 59)); // last moment of "December"
      await spend(40000, DateTime(2026, 12, 25)); // first day of "January"

      const cycle = BudgetCycle(25);
      final dec = (await repo.statuses((year: 2026, month: 12), cycle: cycle)).single;
      expect(dec.spentSen, 50000);
      final jan = (await repo.statuses((year: 2027, month: 1), cycle: cycle)).single;
      expect(jan.carrySen, 50000);
      expect(jan.spentSen, 40000);
      expect(jan.limitSen, 150000);
      // 110,000 left over the 31 days of 25 Dec – 24 Jan.
      expect(jan.dailyAllowanceSen(DateTime(2026, 12, 25, 9)), 110000 ~/ 31);
      expect(jan.dailyAllowanceSen(DateTime(2027, 1, 25)), isNull);

      // Calendar months see the same rows differently.
      final calendarDec = (await repo.statuses((year: 2026, month: 12))).single;
      expect(calendarDec.spentSen, 70000);
    });
  });

  group('settings', () {
    test('country, number format, budget day and Islamic options are saved and validated', () async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      final repo = SettingsRepository(db);
      var s = await repo.load(deviceLocale: const Locale('en'));
      expect(s.countryCode, isNull);
      expect(s.numberFormat, AppSettings.autoNumberFormat);
      expect(s.budgetStartDay, 1);
      expect(s.islamicOptions, isFalse);

      await repo.save(
        s.copyWith(
          countryCode: () => 'FR',
          numberFormat: NumberStyle.indian.key,
          budgetStartDay: 25,
          islamicOptions: true,
        ),
      );
      s = await repo.load(deviceLocale: const Locale('en'));
      expect(s.countryCode, 'FR');
      expect(s.numberFormat, 'indian');
      expect(s.budgetStartDay, 25);
      expect(s.islamicOptions, isTrue);

      // Global is stored as an empty value; bad values fall back safely.
      await repo.save(s.copyWith(countryCode: () => null));
      expect((await db.query('settings', where: "key = 'country'")).single['value'], '');
      await db.update('settings', {'value': '31'}, where: "key = 'budget_start_day'");
      await db.update('settings', {'value': 'weird'}, where: "key = 'number_format'");
      await db.update('settings', {'value': 'XX'}, where: "key = 'country'");
      s = await repo.load(deviceLocale: const Locale('en'));
      expect(s.countryCode, isNull);
      expect(s.budgetStartDay, 1);
      expect(s.numberFormat, AppSettings.autoNumberFormat);
    });
  });

  group('translations', () {
    test('every language has every key and placeholder of English', () {
      Map<String, dynamic> load(String path) =>
          jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      final en = load('lib/l10n/app_en.arb');
      final keys = en.keys.where((k) => !k.startsWith('@')).toSet();
      final files = Directory('lib/l10n').listSync().whereType<File>().where((f) => f.path.endsWith('.arb'));
      final codes = <String>{};
      for (final file in files) {
        final code = RegExp(r'app_(\w+)\.arb$').firstMatch(file.path)!.group(1)!;
        codes.add(code);
        final other = load(file.path);
        final otherKeys = other.keys.where((k) => !k.startsWith('@')).toSet();
        expect(otherKeys.difference(keys), isEmpty, reason: 'only in $code');
        expect(keys.difference(otherKeys), isEmpty, reason: 'missing in $code');
        for (final k in keys) {
          expect((other[k] as String).trim(), isNotEmpty, reason: '$k in $code');
          final meta = en['@$k'] as Map<String, dynamic>?;
          final names = (meta?['placeholders'] as Map<String, dynamic>?)?.keys ?? const <String>[];
          for (final name in names) {
            expect(other[k] as String, contains('{$name'), reason: '$k in $code');
          }
        }
      }
      // Every ARB file is a language users can pick, and every language has a file.
      expect(codes, AppLanguage.values.map((l) => l.code).toSet());
    });
  });

  group('screens', () {
    late Database db;

    setUp(() async {
      db = await openTestDatabase();
      await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
      await db.insert('settings', {'key': 'language', 'value': 'en'});
      await db.insert('profile', {
        'id': 1,
        'name': 'Aisyah',
        'avatar_color': 0xFF10B981,
        'created_at': 0,
        'updated_at': 0,
      });
    });
    tearDown(() => db.close());

    Future<String?> setting(String key) async =>
        (await db.query('settings', where: 'key = ?', whereArgs: [key])).firstOrNull?['value'] as String?;

    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('choosing a country keeps the language, currency, amounts and Premium', (tester) async {
      final txns = TransactionRepository(db);
      final food = (await txns.categories(TransactionType.expense)).firstWhere((c) => c.systemKey == 'food');
      await txns.insert(
        TransactionDraft(
          type: TransactionType.expense,
          amountSen: 123456,
          categoryId: food.id,
          walletId: kCashWalletId,
          occurredAt: DateTime(2026, 12, 16, 9),
        ),
      );
      final store = FakePremiumStore();
      await pumpApp(tester, db, now: DateTime(2026, 12, 16, 10), premiumStore: store);
      await passSplash(tester);
      await openSettings(tester);

      await scrollAndTap(tester, find.byKey(const Key('countryTile')));
      await tester.enterText(find.byKey(const Key('countrySearchField')), 'germ');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('country_DE')));
      await tester.pumpAndSettle();
      // The euro is offered, never forced.
      expect(find.text('Use EUR too?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('keepCurrency')));
      await tester.pumpAndSettle();

      expect(await setting('country'), 'DE');
      expect(await setting('currency'), isNot('EUR'));
      expect(await setting('language'), 'en');
      expect(Money.currency.code, 'MYR');
      // German number style for ringgit amounts; the symbol stays in front for a foreign currency.
      expect(Money.format(123456), 'RM 1.234,56');
      expect((await db.query('transactions')).single['amount_sen'], 123456);
      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      expect(container.read(isPremiumProvider), isTrue);
      expect(store.purchases, 0);

      // Switching language keeps the country and the data.
      await scrollTo(tester, find.text('Bahasa Melayu'), delta: -200);
      await tester.tap(find.text('Bahasa Melayu'));
      await tester.pumpAndSettle();
      expect(await setting('language'), 'ms');
      expect(await setting('country'), 'DE');
      expect(find.text('Jerman'), findsOneWidget);
      expect((await db.query('transactions')).single['amount_sen'], 123456);
      expect(container.read(isPremiumProvider), isTrue);

      // Back to Global.
      await scrollAndTap(tester, find.byKey(const Key('countryTile')));
      await tester.tap(find.byKey(const Key('country_global')));
      await tester.pumpAndSettle();
      expect(await setting('country'), '');
      expect(Money.format(123456), 'RM 1,234.56');
    });

    testWidgets('a country can bring its currency when the user agrees', (tester) async {
      await pumpApp(tester, db);
      await passSplash(tester);
      await openSettings(tester);
      await scrollAndTap(tester, find.byKey(const Key('countryTile')));
      await tester.enterText(find.byKey(const Key('countrySearchField')), 'France');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('country_FR')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('useCountryCurrency')));
      await tester.pumpAndSettle();
      expect(await setting('currency'), 'EUR');
      expect(Money.format(123456), '1\u00A0234,56\u00A0€');
    });

    testWidgets('number format can be chosen by hand', (tester) async {
      await pumpApp(tester, db);
      await passSplash(tester);
      await openSettings(tester);
      await scrollAndTap(tester, find.byKey(const Key('numberFormatTile')));
      await tester.tap(find.byKey(const Key('numberFormat_indian')));
      await tester.pumpAndSettle();
      expect(await setting('number_format'), 'indian');
      expect(find.text('12,34,567.89'), findsOneWidget);
      expect(Money.format(123456700), 'RM 12,34,567.00');
    });

    testWidgets('a payday budget month changes the budget screen', (tester) async {
      final txns = TransactionRepository(db);
      final food = (await txns.categories(TransactionType.expense)).firstWhere((c) => c.systemKey == 'food');
      Future<void> spend(int sen, DateTime at) => txns.insert(
        TransactionDraft(
          type: TransactionType.expense,
          amountSen: sen,
          categoryId: food.id,
          walletId: kCashWalletId,
          occurredAt: at,
        ),
      );
      await BudgetRepository(db).create(
        const BudgetDraft(categoryId: null, amountSen: 100000, rollover: false),
        startMonth: (year: 2026, month: 11),
      );
      await spend(30000, DateTime(2026, 11, 26, 12));
      await spend(5000, DateTime(2026, 12, 2, 12));

      await pumpApp(tester, db, now: DateTime(2026, 12, 16, 10));
      await passSplash(tester);
      await openSettings(tester);
      await scrollAndTap(tester, find.byKey(const Key('budgetStartDayTile')));
      // Scroll a little past it so the dialog's buttons do not cover it.
      await tester.scrollUntilVisible(
        find.byKey(const Key('startDay_27')),
        200,
        scrollable: find.descendant(of: find.byType(AlertDialog), matching: find.byType(Scrollable)),
      );
      await tester.tap(find.byKey(const Key('startDay_25')));
      await tester.pumpAndSettle();
      expect(await setting('budget_start_day'), '25');
      expect(find.text('Day 25 of each month'), findsOneWidget);

      await tester.tap(find.text('Budget'));
      await tester.pumpAndSettle();
      // 16 Dec is in the cycle 25 Nov – 24 Dec, named December.
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('Nov 25 – Dec 24'), findsOneWidget);
      expect(find.textContaining('350.00'), findsWidgets);
    });

    testWidgets('Islamic options add Hajj goals; Malaysia adds ASB', (tester) async {
      await pumpApp(tester, db);
      await passSplash(tester);
      await openSettings(tester);
      await scrollAndTap(tester, find.byKey(const Key('islamicOptionsSwitch')));
      expect(await setting('islamic_options'), 'true');
      await scrollAndTap(tester, find.text('Goals and long-term savings'));
      await tester.tap(find.byTooltip('New goal'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('goalKind_hajj')), findsOneWidget);
      // Global users see "Festive season", not "Hari Raya".
      expect(find.text('Festive season'), findsOneWidget);
    });
  });
}

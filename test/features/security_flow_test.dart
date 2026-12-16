import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/security/domain/pin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/seed.dart';
import '../helpers/test_app.dart';

void main() {
  late Database db;
  late MemorySecureStore store;
  late FakeWindowSecurity window;

  setUp(() async {
    db = await openTestDatabase();
    await seedFinances(db);
    store = MemorySecureStore();
    window = FakeWindowSecurity();
  });
  tearDown(() => db.close());

  Finder lockScreen() => find.byKey(const Key('lockScreen'));

  Future<void> withPin(String pin, {bool biometrics = false}) async {
    store.values['lock_pin'] = await PinHash.create(pin, iterations: kTestKdfIterations);
    if (biometrics) store.values['lock_biometrics'] = 'true';
  }

  Future<void> openSecurity(WidgetTester tester) async {
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.byKey(const Key('securityTile')));
  }

  testWidgets('turn on the app lock; leaving the app locks it until the PIN is entered', (tester) async {
    await pumpApp(tester, db, secureStore: store, window: window);
    await passSplash(tester);
    expect(lockScreen(), findsNothing);
    expect(window.recentsHidden, isFalse);
    await openSecurity(tester);

    await tester.tap(find.byKey(const Key('appLockSwitch')));
    await tester.pumpAndSettle();
    expect(find.text('Create a 6-digit PIN'), findsOneWidget);
    await enterPin(tester, '123456');
    expect(find.text('Too easy to guess. Choose another PIN.'), findsOneWidget);
    await enterPin(tester, '482915');
    expect(find.text('Enter the PIN again'), findsOneWidget);
    await enterPin(tester, '482916');
    expect(find.text('The PINs did not match. Try again.'), findsOneWidget);
    await enterPin(tester, '482915');
    await enterPin(tester, '482915');
    expect(find.text('App lock turned on'), findsOneWidget);
    expect(store.values['lock_pin'], startsWith('pbkdf2-sha256'));
    expect(store.values.values.any((v) => v.contains('482915')), isFalse);
    // The recent-apps preview is hidden while the lock is on.
    expect(window.recentsHidden, isTrue);

    await leaveAndReturn(tester);
    expect(lockScreen(), findsOneWidget);
    await enterPin(tester, '111112');
    expect(find.text('Wrong PIN'), findsOneWidget);
    expect(lockScreen(), findsOneWidget);
    await enterPin(tester, '482915');
    expect(lockScreen(), findsNothing);
    expect(find.text('Security'), findsWidgets);
  });

  testWidgets('starts locked; fingerprint unlocks; turning the lock off needs the PIN', (tester) async {
    await withPin('482915', biometrics: true);
    final bio = FakeBiometricAuth(available: true, succeed: false);
    await pumpApp(tester, db, secureStore: store, biometrics: bio, window: window);
    await passSplash(tester);
    expect(lockScreen(), findsOneWidget);
    // The fingerprint prompt opened by itself; the user cancelled it.
    expect(bio.prompts, 1);
    expect(find.text('Total balance'), findsNothing);

    bio.succeed = true;
    await tester.tap(find.byKey(const Key('pinFingerprint')));
    await tester.pumpAndSettle();
    expect(lockScreen(), findsNothing);
    expect(find.text('Total balance'), findsOneWidget);

    await openSecurity(tester);
    expect(find.byKey(const Key('fingerprintSwitch')), findsOneWidget);
    await tester.tap(find.byKey(const Key('appLockSwitch')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your current PIN'), findsOneWidget);
    await enterPin(tester, '482915');
    expect(find.text('App lock turned off'), findsOneWidget);
    expect(store.values.keys.where((k) => k.startsWith('lock_')), isEmpty);
    expect(window.recentsHidden, isFalse);
  });

  testWidgets('five wrong PINs make the user wait', (tester) async {
    await withPin('482915');
    await pumpApp(tester, db, secureStore: store, now: DateTime(2026, 12, 16, 10));
    await passSplash(tester);
    for (var i = 0; i < 5; i++) {
      await enterPin(tester, '000001');
    }
    expect(find.text('Too many tries. Try again in 0:30.'), findsOneWidget);
    // The pad does nothing while waiting.
    await enterPin(tester, '482915');
    expect(lockScreen(), findsOneWidget);
    expect(store.values['lock_failures'], '5');
  });

  testWidgets('forgot PIN: erase everything and start again', (tester) async {
    await withPin('482915');
    await pumpApp(tester, db, secureStore: store);
    await passSplash(tester);
    await tester.tap(find.byKey(const Key('forgotPin')));
    await tester.pumpAndSettle();
    expect(find.text('Forgot your PIN?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('forgotPinErase')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(lockScreen(), findsNothing);
    expect(find.text('Track every ringgit'), findsOneWidget);
    expect(await db.query('transactions'), isEmpty);
    expect(await db.query('profile'), isEmpty);
    expect(store.values.keys.where((k) => k.startsWith('lock_')), isEmpty);
    // A Premium purchase is not data: it stays after erasing.
    expect(store.values['premium_v1'], '1');
  });

  testWidgets('hide balances on Home and in Wallets; block screenshots', (tester) async {
    await pumpApp(tester, db, secureStore: store, window: window);
    await passSplash(tester);
    final card = find.byKey(const Key('balanceAmount'));
    expect(find.descendant(of: card, matching: find.text(Money.hidden)), findsNothing);
    // The Maybank wallet on Home: 1,200 opening + 4,500 salary - 200 moved to Cash.
    final maybank = find.text(Money.format(550000), skipOffstage: false);
    expect(maybank, findsWidgets);

    await tester.tap(find.byKey(const Key('toggleBalances')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: card, matching: find.text(Money.hidden)), findsOneWidget);
    // Wallet balances on Home are hidden too.
    expect(maybank, findsNothing);
    expect(
      (await db.query('settings', where: 'key = ?', whereArgs: ['hide_balances'])).single['value'],
      'true',
    );

    await openSecurity(tester);
    expect(tester.widget<SwitchListTile>(find.byKey(const Key('hideBalancesSwitch'))).value, isTrue);
    await tester.tap(find.byKey(const Key('blockScreenshotsSwitch')));
    await tester.pumpAndSettle();
    expect(window.secure, isTrue);
    expect(window.recentsHidden, isTrue);
    await tester.tap(find.byKey(const Key('blockScreenshotsSwitch')));
    await tester.pumpAndSettle();
    expect(window.secure, isFalse);
  });
}

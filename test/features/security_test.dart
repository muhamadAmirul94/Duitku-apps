import 'dart:convert';

import 'package:mybudgetly/core/security/away_guard.dart';
import 'package:mybudgetly/core/security/secure_store.dart';
import 'package:mybudgetly/features/dashboard/application/dashboard_providers.dart';
import 'package:mybudgetly/features/security/application/app_lock.dart';
import 'package:mybudgetly/features/security/application/biometrics.dart';
import 'package:mybudgetly/features/security/data/lock_store.dart';
import 'package:mybudgetly/features/security/domain/lock_config.dart';
import 'package:mybudgetly/features/security/domain/pin.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  group('PIN rules', () {
    test('six digits, not repeated or in sequence', () {
      expect(isAcceptablePin('482915'), isTrue);
      expect(isAcceptablePin('120599'), isTrue);
      expect(isAcceptablePin('12345'), isFalse);
      expect(isAcceptablePin('1234567'), isFalse);
      expect(isAcceptablePin('12a456'), isFalse);
      expect(isAcceptablePin('000000'), isFalse);
      expect(isAcceptablePin('123456'), isFalse);
      expect(isAcceptablePin('890123'), isFalse);
      expect(isAcceptablePin('654321'), isFalse);
    });

    test('waiting time grows after five wrong PINs', () {
      expect(lockoutAfter(0), Duration.zero);
      expect(lockoutAfter(4), Duration.zero);
      expect(lockoutAfter(5), const Duration(seconds: 30));
      expect(lockoutAfter(6), const Duration(minutes: 1));
      expect(lockoutAfter(8), const Duration(minutes: 5));
      expect(lockoutAfter(9), const Duration(minutes: 15));
      expect(lockoutAfter(40), const Duration(minutes: 15));
    });
  });

  group('PinHash', () {
    test('verifies the right PIN only, with a fresh salt each time', () async {
      final a = await PinHash.create('482915', iterations: kTestKdfIterations);
      final b = await PinHash.create('482915', iterations: kTestKdfIterations);
      expect(a, startsWith('pbkdf2-sha256\$$kTestKdfIterations\$'));
      expect(a, isNot(b));
      expect(a.contains('482915'), isFalse);
      expect(await PinHash.verify('482915', a), isTrue);
      expect(await PinHash.verify('482916', a), isFalse);
    });

    test('rejects malformed hashes', () async {
      expect(await PinHash.verify('482915', ''), isFalse);
      expect(await PinHash.verify('482915', 'md5\$1\$AA==\$AA=='), isFalse);
      expect(await PinHash.verify('482915', 'pbkdf2-sha256\$0\$AA==\$AA=='), isFalse);
    });

    test('matches the RFC 7914 PBKDF2-HMAC-SHA256 test vector', () async {
      // P = "passwd", S = "salt", c = 1, dkLen = 32 (first 32 bytes).
      final stored = await PinHash.create('passwd', iterations: 1, salt: 'salt'.codeUnits);
      final hex = base64Decode(stored.split(r'$')[3]).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      expect(hex, '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc');
    });

    test('constantTimeEquals', () {
      expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
      expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
      expect(constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
    });
  });

  test('LockStore saves, loads and clears', () async {
    final store = MemorySecureStore();
    final lock = LockStore(store);
    expect((await lock.load()).enabled, isFalse);
    await lock.save(
      LockConfig(
        pinHash: 'h',
        biometrics: true,
        autoLock: AutoLock.after1Minute,
        failures: 3,
        retryAt: DateTime(2026, 12, 16, 10),
      ),
    );
    final c = await lock.load();
    expect(c.pinHash, 'h');
    expect(c.biometrics, isTrue);
    expect(c.autoLock, AutoLock.after1Minute);
    expect(c.failures, 3);
    expect(c.retryAt, DateTime(2026, 12, 16, 10));
    await lock.clear();
    expect(store.values, isEmpty);
  });

  group('AppLockController', () {
    late MemorySecureStore store;
    late FakeBiometricAuth bio;
    late DateTime now;
    late ProviderContainer container;

    Future<AppLockController> start() async {
      container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(store),
          biometricAuthProvider.overrideWithValue(bio),
          clockProvider.overrideWithValue(() => now),
          pinIterationsProvider.overrideWithValue(kTestKdfIterations),
        ],
      );
      addTearDown(container.dispose);
      container.read(appLockProvider);
      final lock = container.read(appLockProvider.notifier);
      await lock.ready;
      return lock;
    }

    AppLockState state() => container.read(appLockProvider);

    setUp(() {
      store = MemorySecureStore();
      bio = FakeBiometricAuth(available: true);
      now = DateTime(2026, 12, 16, 9);
    });

    test('off by default; setting a PIN turns it on without locking', () async {
      final lock = await start();
      expect(state().loaded, isTrue);
      expect(state().enabled, isFalse);
      expect(state().locked, isFalse);
      await lock.setPin('482915');
      expect(state().enabled, isTrue);
      expect(state().locked, isFalse);
      expect(store.values['lock_pin'], startsWith('pbkdf2-sha256'));
    });

    test('starts locked when a PIN is set, and unlocks with it', () async {
      store.values['lock_pin'] = await PinHash.create('482915', iterations: kTestKdfIterations);
      final lock = await start();
      expect(state().locked, isTrue);
      expect(await lock.unlockWithPin('111112'), PinCheck.wrong);
      expect(state().locked, isTrue);
      expect(state().config.failures, 1);
      expect(await lock.unlockWithPin('482915'), PinCheck.ok);
      expect(state().locked, isFalse);
      expect(state().config.failures, 0);
      expect(store.values.containsKey('lock_failures'), isFalse);
    });

    test('five wrong PINs make the user wait, kept across restarts', () async {
      store.values['lock_pin'] = await PinHash.create('482915', iterations: kTestKdfIterations);
      var lock = await start();
      for (var i = 0; i < 5; i++) {
        expect(await lock.unlockWithPin('000001'), PinCheck.wrong);
      }
      expect(lock.waitLeft(), const Duration(seconds: 30));
      // Even the right PIN is refused while waiting.
      expect(await lock.unlockWithPin('482915'), PinCheck.wait);
      expect(state().locked, isTrue);

      // Restarting the app does not reset the wait.
      container.dispose();
      now = now.add(const Duration(seconds: 10));
      lock = await start();
      expect(lock.waitLeft(), const Duration(seconds: 20));

      now = now.add(const Duration(seconds: 20));
      expect(lock.waitLeft(), isNull);
      expect(await lock.unlockWithPin('000001'), PinCheck.wrong);
      expect(lock.waitLeft(), const Duration(minutes: 1));
      now = now.add(const Duration(minutes: 1));
      expect(await lock.unlockWithPin('482915'), PinCheck.ok);
      expect(state().locked, isFalse);
    });

    test('locks after the chosen delay away, not for trips through the camera', () async {
      final lock = await start();
      await lock.setPin('482915');
      await lock.setAutoLock(AutoLock.after30Seconds);

      lock.appHidden();
      now = now.add(const Duration(seconds: 29));
      lock.appShown();
      expect(state().locked, isFalse);

      lock.appHidden();
      now = now.add(const Duration(seconds: 30));
      lock.appShown();
      expect(state().locked, isTrue);
      await lock.unlockWithPin('482915');

      // Away on purpose (camera, share sheet): no lock on return.
      final guard = container.read(awayGuardProvider);
      await guard.run(() async {
        lock.appHidden();
        now = now.add(const Duration(minutes: 10));
      });
      lock.appShown();
      expect(state().locked, isFalse);
    });

    test('"Immediately" locks on any return', () async {
      final lock = await start();
      await lock.setPin('482915');
      lock.appHidden();
      lock.appShown();
      expect(state().locked, isTrue);
    });

    test('fingerprint: turned on only after a successful scan, then unlocks', () async {
      final lock = await start();
      await lock.setPin('482915');
      bio.succeed = false;
      expect(await lock.setBiometrics(true, reason: 'r', title: 't', cancel: 'c'), isFalse);
      expect(state().config.biometrics, isFalse);
      bio.succeed = true;
      expect(await lock.setBiometrics(true, reason: 'r', title: 't', cancel: 'c'), isTrue);
      expect(state().canUseBiometrics, isTrue);

      lock.appHidden();
      lock.appShown();
      expect(state().locked, isTrue);
      expect(await lock.unlockWithBiometrics(reason: 'r', title: 't', cancel: 'c'), isTrue);
      expect(state().locked, isFalse);
    });

    test('disable clears everything from the secure store', () async {
      final lock = await start();
      await lock.setPin('482915');
      await lock.setAutoLock(AutoLock.after5Minutes);
      await lock.disable();
      expect(state().enabled, isFalse);
      expect(store.values, isEmpty);
    });
  });
}

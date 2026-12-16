import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/security/away_guard.dart';
import '../../../core/security/secure_store.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../data/lock_store.dart';
import '../domain/lock_config.dart';
import '../domain/pin.dart';
import 'biometrics.dart';

@immutable
class AppLockState {
  const AppLockState({
    this.loaded = false,
    this.config = const LockConfig(),
    this.locked = false,
    this.biometricsAvailable = false,
  });

  /// False until the lock settings have been read; nothing is shown before.
  final bool loaded;
  final LockConfig config;
  final bool locked;

  /// The phone has a fingerprint (or face) enrolled.
  final bool biometricsAvailable;

  bool get enabled => config.enabled;
  bool get canUseBiometrics => enabled && config.biometrics && biometricsAvailable;

  AppLockState copyWith({bool? loaded, LockConfig? config, bool? locked, bool? biometricsAvailable}) =>
      AppLockState(
        loaded: loaded ?? this.loaded,
        config: config ?? this.config,
        locked: locked ?? this.locked,
        biometricsAvailable: biometricsAvailable ?? this.biometricsAvailable,
      );
}

enum PinCheck { ok, wrong, wait }

/// PBKDF2 rounds for new PIN hashes. Tests use fewer.
final pinIterationsProvider = Provider<int>((ref) => PinHash.defaultIterations);

final appLockProvider = NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

/// The app lock: a 6-digit PIN with optional fingerprint unlock. Locks on
/// start and after the app has been away for longer than the chosen delay.
class AppLockController extends Notifier<AppLockState> {
  DateTime? _leftAt;
  final _ready = Completer<void>();

  /// Completes once the lock settings have been read. The splash screen waits
  /// for it, so no other screen can show before the app is locked.
  Future<void> get ready => _ready.future;

  LockStore get _store => LockStore(ref.read(secureStoreProvider));
  DateTime get _now => ref.read(clockProvider)();

  @override
  AppLockState build() {
    _load();
    return const AppLockState();
  }

  Future<void> _load() async {
    LockConfig config;
    try {
      config = await _store.load();
    } catch (_) {
      config = const LockConfig();
    }
    final bio = await ref.read(biometricAuthProvider).isAvailable();
    state = AppLockState(loaded: true, config: config, locked: config.enabled, biometricsAvailable: bio);
    if (!_ready.isCompleted) _ready.complete();
  }

  /// Time left before another PIN may be tried, or null.
  Duration? waitLeft() {
    final at = state.config.retryAt;
    if (at == null) return null;
    final left = at.difference(_now);
    return left > Duration.zero ? left : null;
  }

  /// Checks [pin], counting wrong tries towards the waiting time.
  Future<PinCheck> checkPin(String pin) async {
    final hash = state.config.pinHash;
    if (hash == null) return PinCheck.ok;
    if (waitLeft() != null) return PinCheck.wait;
    if (await PinHash.verify(pin, hash)) {
      await _save(state.config.copyWith(failures: 0, retryAt: () => null));
      return PinCheck.ok;
    }
    final failures = state.config.failures + 1;
    final wait = lockoutAfter(failures);
    await _save(
      state.config.copyWith(failures: failures, retryAt: () => wait == Duration.zero ? null : _now.add(wait)),
    );
    return PinCheck.wrong;
  }

  Future<PinCheck> unlockWithPin(String pin) async {
    final result = await checkPin(pin);
    if (result == PinCheck.ok) state = state.copyWith(locked: false);
    return result;
  }

  Future<bool> unlockWithBiometrics({
    required String reason,
    required String title,
    required String cancel,
  }) async {
    if (!state.canUseBiometrics) return false;
    final ok = await ref
        .read(biometricAuthProvider)
        .authenticate(reason: reason, title: title, cancel: cancel);
    if (ok) {
      await _save(state.config.copyWith(failures: 0, retryAt: () => null));
      state = state.copyWith(locked: false);
    }
    return ok;
  }

  /// Turns the lock on, or changes the PIN.
  Future<void> setPin(String pin) async {
    final hash = await PinHash.create(pin, iterations: ref.read(pinIterationsProvider));
    await _save(state.config.copyWith(pinHash: hash, failures: 0, retryAt: () => null));
    state = state.copyWith(locked: false);
  }

  Future<void> disable() async {
    await _save(const LockConfig());
    state = state.copyWith(locked: false);
  }

  /// Turns fingerprint unlock on after a successful fingerprint check.
  Future<bool> setBiometrics(
    bool on, {
    required String reason,
    required String title,
    required String cancel,
  }) async {
    if (on) {
      final ok = await ref
          .read(biometricAuthProvider)
          .authenticate(reason: reason, title: title, cancel: cancel);
      if (!ok) return false;
    }
    await _save(state.config.copyWith(biometrics: on));
    return true;
  }

  Future<void> setAutoLock(AutoLock autoLock) => _save(state.config.copyWith(autoLock: autoLock));

  Future<void> refreshBiometrics() async {
    final bio = await ref.read(biometricAuthProvider).isAvailable();
    state = state.copyWith(biometricsAvailable: bio);
  }

  /// The app went to the background.
  void appHidden() {
    if (!state.enabled || state.locked || ref.read(awayGuardProvider).isAway) return;
    _leftAt ??= _now;
  }

  /// The app came back.
  void appShown() {
    final left = _leftAt;
    _leftAt = null;
    if (left == null || !state.enabled || state.locked) return;
    if (_now.difference(left) >= state.config.autoLock.delay) {
      FocusManager.instance.primaryFocus?.unfocus();
      state = state.copyWith(locked: true);
    }
  }

  Future<void> _save(LockConfig config) async {
    await _store.save(config);
    state = state.copyWith(config: config);
  }
}

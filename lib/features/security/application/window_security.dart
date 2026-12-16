import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_controller.dart';
import 'app_lock.dart';

/// Android window protections.
abstract class WindowSecurity {
  /// FLAG_SECURE: blocks screenshots and screen recording, and blanks the
  /// app in the recent-apps screen.
  Future<void> setSecure(bool on);

  /// Hides the app's content in the recent-apps screen without blocking
  /// screenshots (Android 13 and later).
  Future<void> setRecentsHidden(bool hidden);
}

final windowSecurityProvider = Provider<WindowSecurity>((ref) => const DeviceWindowSecurity());

class DeviceWindowSecurity implements WindowSecurity {
  const DeviceWindowSecurity();

  static const _channel = MethodChannel('com.ownscreative.mybudgetly/window');

  @override
  Future<void> setSecure(bool on) => _channel.invokeMethod<void>('setSecure', on);

  @override
  Future<void> setRecentsHidden(bool hidden) => _channel.invokeMethod<void>('setRecentsHidden', hidden);
}

/// Applies the screenshot setting, and hides the recent-apps preview while
/// the app lock is on (a locked app should not show balances there).
final windowSecuritySyncProvider = Provider<void>((ref) {
  final block = ref.watch(settingsControllerProvider.select((s) => s.value?.blockScreenshots ?? false));
  final lockOn = ref.watch(appLockProvider.select((s) => s.enabled));
  final window = ref.read(windowSecurityProvider);
  window.setSecure(block).ignore();
  window.setRecentsHidden(lockOn || block).ignore();
});

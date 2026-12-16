import 'package:material_ui/material_ui.dart';

import 'pin.dart';

/// The app lock settings, kept in the secure store (not in the database, so a
/// restored backup never changes them).
@immutable
class LockConfig {
  const LockConfig({
    this.pinHash,
    this.biometrics = false,
    this.autoLock = AutoLock.immediately,
    this.failures = 0,
    this.retryAt,
  });

  final String? pinHash;
  final bool biometrics;
  final AutoLock autoLock;

  /// Wrong PINs in a row, and when the next try is allowed.
  final int failures;
  final DateTime? retryAt;

  bool get enabled => pinHash != null;

  LockConfig copyWith({
    String? pinHash,
    bool? biometrics,
    AutoLock? autoLock,
    int? failures,
    DateTime? Function()? retryAt,
  }) => LockConfig(
    pinHash: pinHash ?? this.pinHash,
    biometrics: biometrics ?? this.biometrics,
    autoLock: autoLock ?? this.autoLock,
    failures: failures ?? this.failures,
    retryAt: retryAt != null ? retryAt() : this.retryAt,
  );
}

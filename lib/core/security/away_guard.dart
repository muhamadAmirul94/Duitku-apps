import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Marks the times MyBudgetly sends the user to another screen on purpose (the
/// camera, the photo picker, the share sheet, the save dialog, the fingerprint
/// prompt), so the app lock does not lock them out when they come back.
class AwayGuard {
  int _depth = 0;

  bool get isAway => _depth > 0;

  Future<T> run<T>(Future<T> Function() action) async {
    _depth++;
    try {
      return await action();
    } finally {
      _depth--;
    }
  }
}

final awayGuardProvider = Provider<AwayGuard>((ref) => AwayGuard());

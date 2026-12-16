import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// App lock PINs are always 6 digits.
const kPinLength = 6;

/// How long after leaving MyBudgetly the app locks.
enum AutoLock {
  immediately(Duration.zero),
  after30Seconds(Duration(seconds: 30)),
  after1Minute(Duration(minutes: 1)),
  after5Minutes(Duration(minutes: 5));

  const AutoLock(this.delay);
  final Duration delay;

  static AutoLock fromSeconds(int? seconds) =>
      values.firstWhere((a) => a.delay.inSeconds == seconds, orElse: () => AutoLock.immediately);
}

/// How long to wait before the next PIN attempt, after [failures] wrong PINs
/// in a row. Five tries are free; then the wait grows to 15 minutes.
Duration lockoutAfter(int failures) {
  if (failures < 5) return Duration.zero;
  const steps = [Duration(seconds: 30), Duration(minutes: 1), Duration(minutes: 2), Duration(minutes: 5)];
  final i = failures - 5;
  return i < steps.length ? steps[i] : const Duration(minutes: 15);
}

/// A PIN is exactly [kPinLength] digits and not trivially guessable.
bool isAcceptablePin(String pin) {
  if (pin.length != kPinLength || !RegExp(r'^\d+$').hasMatch(pin)) return false;
  if (pin.split('').toSet().length == 1) return false; // 000000, 111111
  const ascending = '0123456789012345';
  const descending = '9876543210987654';
  return !ascending.contains(pin) && !descending.contains(pin);
}

/// PINs are stored only as a salted PBKDF2-HMAC-SHA256 hash:
/// `pbkdf2-sha256$<iterations>$<salt>$<hash>` (base64).
abstract final class PinHash {
  static const defaultIterations = 120000;

  static Future<String> create(String pin, {int iterations = defaultIterations, List<int>? salt}) async {
    final s = salt ?? List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final hash = await _derive(pin, s, iterations);
    return 'pbkdf2-sha256\$$iterations\$${base64Encode(s)}\$${base64Encode(hash)}';
  }

  static Future<bool> verify(String pin, String stored) async {
    final parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2-sha256') return false;
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < 1 || iterations > 10000000) return false;
    final expected = base64Decode(parts[3]);
    final actual = await _derive(pin, base64Decode(parts[2]), iterations);
    return constantTimeEquals(actual, expected);
  }

  static Future<List<int>> _derive(String pin, List<int> salt, int iterations) async {
    final kdf = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256);
    final key = await kdf.deriveKeyFromPassword(password: pin, nonce: salt);
    return key.extractBytes();
  }
}

/// Compares without stopping at the first difference, so the time taken does
/// not reveal how much of a secret matched.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

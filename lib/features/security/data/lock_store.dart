import '../../../core/security/secure_store.dart';
import '../domain/lock_config.dart';
import '../domain/pin.dart';

/// Reads and writes [LockConfig] in the [SecureStore].
class LockStore {
  LockStore(this._store);

  final SecureStore _store;

  static const _pin = 'lock_pin';
  static const _biometrics = 'lock_biometrics';
  static const _autoLock = 'lock_auto_seconds';
  static const _failures = 'lock_failures';
  static const _retryAt = 'lock_retry_at';

  Future<LockConfig> load() async {
    final (pin, bio, auto, failures, retry) = await (
      _store.read(_pin),
      _store.read(_biometrics),
      _store.read(_autoLock),
      _store.read(_failures),
      _store.read(_retryAt),
    ).wait;
    final retryMs = int.tryParse(retry ?? '');
    return LockConfig(
      pinHash: pin,
      biometrics: bio == 'true',
      autoLock: AutoLock.fromSeconds(int.tryParse(auto ?? '')),
      failures: int.tryParse(failures ?? '') ?? 0,
      retryAt: retryMs == null ? null : DateTime.fromMillisecondsSinceEpoch(retryMs),
    );
  }

  Future<void> save(LockConfig c) async {
    Future<void> put(String key, String? value) =>
        value == null ? _store.delete(key) : _store.write(key, value);
    await put(_pin, c.pinHash);
    await put(_biometrics, c.biometrics ? 'true' : null);
    await put(_autoLock, c.autoLock == AutoLock.immediately ? null : '${c.autoLock.delay.inSeconds}');
    await put(_failures, c.failures == 0 ? null : '${c.failures}');
    await put(_retryAt, c.retryAt?.millisecondsSinceEpoch.toString());
  }

  Future<void> clear() => save(const LockConfig());
}

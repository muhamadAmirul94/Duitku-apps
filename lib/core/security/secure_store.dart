import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small secrets kept outside the database: the database key and the app lock
/// settings. On Android they are encrypted with a key held in the Android
/// Keystore, so they cannot be read from a copy of the app's files.
abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

final secureStoreProvider = Provider<SecureStore>((ref) => const DeviceSecureStore());

class DeviceSecureStore implements SecureStore {
  const DeviceSecureStore();

  static const _storage = FlutterSecureStorage(
    // Never silently wipe the store on a Keystore error: it holds the database
    // key, and losing it would lose every record. The app reports the error
    // instead. (The store is kept out of Android backup by allowBackup=false;
    // a copy would be useless anyway, as the Keystore key never leaves the
    // phone.)
    aOptions: AndroidOptions(resetOnError: false),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

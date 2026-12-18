import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../../core/security/secure_store.dart';

/// Encrypts receipt images with AES-256-GCM under a random key of their own, kept in
/// [SecureStore] (Android Keystore) next to the database key.
///
/// File layout: `MBRC` magic, format version (1), 12-byte nonce, ciphertext, 16-byte tag. The
/// magic and version are authenticated as associated data. Files without the magic are
/// images saved before receipts were encrypted (1.0.0 builds before this change); they are
/// read as they are and encrypted at the next start-up.
class ReceiptCipher {
  ReceiptCipher(this._store);

  static const keyName = 'receipt_key_v1';
  static const formatVersion = 1;
  static const _magic = [0x4D, 0x42, 0x52, 0x43]; // "MBRC"
  static const _nonceLength = 12;
  static const _tagLength = 16;
  static const _headerLength = 5;

  final SecureStore _store;
  final _algorithm = AesGcm.with256bits();
  Future<SecretKey>? _key;

  /// The key, created on first use. A store error is passed on (and retried next time): a
  /// key that exists is never replaced, or every saved receipt would become unreadable.
  Future<SecretKey> _secretKey() => _key ??= _loadKey().catchError((Object e) {
    _key = null;
    throw e;
  });

  Future<SecretKey> _loadKey() async {
    final stored = await _store.read(keyName);
    if (stored != null) return SecretKey(base64Decode(stored));
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    await _store.write(keyName, base64Encode(bytes));
    return SecretKey(bytes);
  }

  static bool isSealed(List<int> bytes) => isSealedHeader(bytes, bytes.length);

  /// Bytes to read from the start of a file for [isSealedHeader].
  static const magicLength = 4;

  /// Whether a file of [length] bytes that starts with [head] is encrypted, without reading
  /// the rest of it.
  static bool isSealedHeader(List<int> head, int length) {
    if (length < _headerLength + _nonceLength + _tagLength || head.length < _magic.length) return false;
    for (var i = 0; i < _magic.length; i++) {
      if (head[i] != _magic[i]) return false;
    }
    return true;
  }

  Future<Uint8List> seal(List<int> plain) async {
    final random = Random.secure();
    final nonce = List<int>.generate(_nonceLength, (_) => random.nextInt(256));
    final header = [..._magic, formatVersion];
    final box = await _algorithm.encrypt(plain, secretKey: await _secretKey(), nonce: nonce, aad: header);
    return (BytesBuilder(copy: false)
          ..add(header)
          ..add(nonce)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .toBytes();
  }

  /// The image bytes of [bytes]: decrypted, or as they are for a file saved before
  /// encryption. Throws [SecretBoxAuthenticationError] if the file was changed or the key is
  /// not the one it was sealed with.
  Future<Uint8List> open(Uint8List bytes) async {
    if (!isSealed(bytes)) return bytes;
    if (bytes[4] != formatVersion) throw const FormatException('Unknown receipt format');
    final nonce = bytes.sublist(_headerLength, _headerLength + _nonceLength);
    final cipherText = Uint8List.sublistView(bytes, _headerLength + _nonceLength, bytes.length - _tagLength);
    final mac = Mac(bytes.sublist(bytes.length - _tagLength));
    final plain = await _algorithm.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: mac),
      secretKey: await _secretKey(),
      aad: bytes.sublist(0, _headerLength),
    );
    return plain is Uint8List ? plain : Uint8List.fromList(plain);
  }
}

import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// One table's rows, in column order.
class BackupTable {
  const BackupTable({required this.columns, required this.rows});

  final List<String> columns;
  final List<List<Object?>> rows;
}

/// Everything in a backup: every table of the database and, optionally, the
/// receipt photos.
class BackupContents {
  const BackupContents({
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
    required this.tables,
    this.receipts = const {},
  });

  final DateTime createdAt;
  final String appVersion;

  /// The database version the rows belong to (`Migrations.latestVersion` of
  /// the app that made the backup).
  final int schemaVersion;
  final Map<String, BackupTable> tables;

  /// Receipt photo file name → bytes.
  final Map<String, Uint8List> receipts;

  int count(String table) => tables[table]?.rows.length ?? 0;
}

/// The file is not a MyBudgetly backup, or it is damaged beyond the header.
class BackupNotRecognised implements Exception {
  const BackupNotRecognised();
}

/// The password is wrong, or the file was changed or damaged (AES-GCM cannot
/// tell these apart, and neither should the message).
class BackupWrongPassword implements Exception {
  const BackupWrongPassword();
}

/// Made by a newer MyBudgetly, with a database this version does not know.
class BackupTooNew implements Exception {
  const BackupTooNew();
}

/// Encrypted backup file format, version 1:
///
/// ```
/// "DUITKUBK" | version u8 | PBKDF2 iterations u32 | salt[16] | nonce[12]
/// | AES-256-GCM ciphertext | tag[16]
/// ```
///
/// The key is PBKDF2-HMAC-SHA256 of the password. The header is authenticated
/// as associated data, so no field can be changed unnoticed. The plaintext is
/// `u32 length | gzip(JSON of the tables)` followed by the receipt photos,
/// each `u16 name length | name | u32 size | bytes`.
abstract final class BackupCodec {
  // "DUITKUBK": the app's code name before it became MyBudgetly. Never change it: backups made by
  // earlier builds must still open.
  static const _magic = [0x44, 0x55, 0x49, 0x54, 0x4B, 0x55, 0x42, 0x4B];
  static const formatVersion = 1;
  static const defaultIterations = 310000;
  static const _headerLength = 8 + 1 + 4 + 16 + 12;
  static const _tagLength = 16;
  static const fileExtension = 'mybudgetly';
  static const mimeType = 'application/octet-stream';

  static bool looksLikeBackup(List<int> bytes) {
    if (bytes.length < _headerLength + _tagLength) return false;
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  static Future<Uint8List> encode(
    BackupContents contents,
    String password, {
    int iterations = defaultIterations,
    Random? random,
  }) async {
    final rnd = random ?? Random.secure();
    final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
    final nonce = List<int>.generate(12, (_) => rnd.nextInt(256));
    final header = BytesBuilder(copy: false)
      ..add(_magic)
      ..addByte(formatVersion)
      ..add(_u32(iterations))
      ..add(salt)
      ..add(nonce);
    final headerBytes = header.toBytes();

    final key = await _key(password, salt, iterations);
    final box = await AesGcm.with256bits().encrypt(
      _pack(contents),
      secretKey: key,
      nonce: nonce,
      aad: headerBytes,
    );
    return (BytesBuilder(copy: false)
          ..add(headerBytes)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .toBytes();
  }

  static Future<BackupContents> decode(Uint8List bytes, String password) async {
    if (!looksLikeBackup(bytes)) throw const BackupNotRecognised();
    if (bytes[8] != formatVersion) throw const BackupTooNew();
    final iterations = ByteData.sublistView(bytes, 9, 13).getUint32(0);
    if (iterations < 1000 || iterations > 10000000) throw const BackupNotRecognised();
    final salt = bytes.sublist(13, 29);
    final nonce = bytes.sublist(29, 41);
    final header = bytes.sublist(0, _headerLength);
    final cipherText = Uint8List.sublistView(bytes, _headerLength, bytes.length - _tagLength);
    final mac = Mac(bytes.sublist(bytes.length - _tagLength));

    final key = await _key(password, salt, iterations);
    final List<int> plain;
    try {
      plain = await AesGcm.with256bits().decrypt(
        SecretBox(cipherText, nonce: nonce, mac: mac),
        secretKey: key,
        aad: header,
      );
    } on SecretBoxAuthenticationError {
      throw const BackupWrongPassword();
    }
    try {
      return _unpack(plain is Uint8List ? plain : Uint8List.fromList(plain));
    } on BackupTooNew {
      rethrow;
    } catch (_) {
      throw const BackupNotRecognised();
    }
  }

  static Future<SecretKey> _key(String password, List<int> salt, int iterations) => Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  ).deriveKeyFromPassword(password: password, nonce: salt);

  static Uint8List _u32(int v) => Uint8List(4)..buffer.asByteData().setUint32(0, v);

  static Uint8List _pack(BackupContents c) {
    final json = <String, Object?>{
      'format': formatVersion,
      'app_version': c.appVersion,
      'schema_version': c.schemaVersion,
      'created_at': c.createdAt.millisecondsSinceEpoch,
      'tables': {
        for (final e in c.tables.entries) e.key: {'columns': e.value.columns, 'rows': e.value.rows},
      },
    };
    final data = gzip.encode(utf8.encode(jsonEncode(json)));
    final out = BytesBuilder(copy: false)
      ..add(_u32(data.length))
      ..add(data);
    for (final e in c.receipts.entries) {
      final name = utf8.encode(e.key);
      out
        ..add((Uint8List(2)..buffer.asByteData().setUint16(0, name.length)))
        ..add(name)
        ..add(_u32(e.value.length))
        ..add(e.value);
    }
    return out.toBytes();
  }

  static BackupContents _unpack(Uint8List plain) {
    final view = ByteData.sublistView(plain);
    var offset = 0;
    final dataLength = view.getUint32(offset);
    offset += 4;
    final json = jsonDecode(
      utf8.decode(gzip.decode(Uint8List.sublistView(plain, offset, offset + dataLength))),
    ) as Map<String, Object?>;
    offset += dataLength;
    final schema = json['schema_version']! as int;

    final receipts = <String, Uint8List>{};
    while (offset < plain.length) {
      final nameLength = view.getUint16(offset);
      offset += 2;
      final name = utf8.decode(Uint8List.sublistView(plain, offset, offset + nameLength));
      offset += nameLength;
      final size = view.getUint32(offset);
      offset += 4;
      if (offset + size > plain.length) throw const FormatException('truncated');
      receipts[name] = Uint8List.fromList(Uint8List.sublistView(plain, offset, offset + size));
      offset += size;
    }

    final tables = <String, BackupTable>{};
    for (final e in (json['tables']! as Map<String, Object?>).entries) {
      final t = e.value! as Map<String, Object?>;
      tables[e.key] = BackupTable(
        columns: [for (final c in t['columns']! as List) c as String],
        rows: [for (final r in t['rows']! as List) List<Object?>.from(r as List)],
      );
    }
    return BackupContents(
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['created_at']! as int),
      appVersion: json['app_version']! as String,
      schemaVersion: schema,
      tables: tables,
      receipts: receipts,
    );
  }
}

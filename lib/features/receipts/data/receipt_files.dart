import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'receipt_cipher.dart';

/// Receipt images in the app's private storage (one folder, flat), each encrypted with
/// [ReceiptCipher]. File work is synchronous: images are small and this keeps every step in
/// order.
class ReceiptFiles {
  ReceiptFiles(this.root, this._cipher);

  final Directory root;
  final ReceiptCipher _cipher;
  final _random = Random.secure();

  /// Decrypted copies for on-device text recognition, which needs a file. Each is deleted
  /// as soon as it has been read; the folder is removed at every start-up.
  Directory get _scratch => Directory('${root.path}/.scan');

  File _file(String fileName) => File('${root.path}/$fileName');

  /// Encrypts [sourcePath] into the receipts folder and returns the new file name. The
  /// source is deleted when [move] is true.
  Future<String> import(String sourcePath, {bool move = false}) async {
    final source = File(sourcePath);
    final ext = sourcePath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final name =
        'receipt_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(1 << 32).toRadixString(36)}.$ext';
    await write(name, source.readAsBytesSync());
    if (move) {
      try {
        source.deleteSync();
      } on FileSystemException {
        // The picker's copy is in the cache; the system clears it later.
      }
    }
    return name;
  }

  /// Saves [image] (plain image bytes) encrypted as [fileName].
  Future<void> write(String fileName, List<int> image) async {
    final sealed = await _cipher.seal(image);
    root.createSync(recursive: true);
    // Write next to the final name and rename, so a file is never left half written.
    final partial = File('${root.path}/.$fileName.part')..writeAsBytesSync(sealed, flush: true);
    partial.renameSync(_file(fileName).path);
  }

  /// The image bytes of [fileName].
  Future<Uint8List> read(String fileName) => _cipher.open(_file(fileName).readAsBytesSync());

  /// A decrypted copy of [fileName] for text recognition. Delete it with [deleteScratch].
  Future<File> decryptToScratch(String fileName) async {
    final bytes = await read(fileName);
    _scratch.createSync(recursive: true);
    return File('${_scratch.path}/$fileName')..writeAsBytesSync(bytes, flush: true);
  }

  void deleteScratch(File? file) {
    try {
      if (file != null && file.existsSync()) file.deleteSync();
      if (_scratch.existsSync() && _scratch.listSync().isEmpty) _scratch.deleteSync();
    } on FileSystemException {
      // Removed with the folder at the next start.
    }
  }

  /// Encrypts images saved before receipts were encrypted. Returns how many were changed.
  ///
  /// Runs at every start-up, so it reads only the first bytes of each file: an encrypted file
  /// (all of them, after the first run) is never read in full.
  Future<int> encryptLegacy() async {
    var changed = 0;
    for (final name in names()) {
      if (_isSealedFile(name)) continue;
      await write(name, _file(name).readAsBytesSync());
      changed++;
    }
    return changed;
  }

  bool _isSealedFile(String fileName) {
    final file = _file(fileName).openSync();
    try {
      return ReceiptCipher.isSealedHeader(file.readSync(ReceiptCipher.magicLength), file.lengthSync());
    } finally {
      file.closeSync();
    }
  }

  int sizeOf(String fileName) {
    final f = _file(fileName);
    return f.existsSync() ? f.lengthSync() : 0;
  }

  bool exists(String fileName) => _file(fileName).existsSync();

  void delete(String fileName) {
    final f = _file(fileName);
    if (f.existsSync()) f.deleteSync();
  }

  void deleteAll(Iterable<String> fileNames) => fileNames.forEach(delete);

  /// Names of every receipt image in the folder (not scratch or partial files).
  List<String> names() {
    if (!root.existsSync()) return const [];
    return [
      for (final e in root.listSync())
        if (e is File && !e.uri.pathSegments.last.startsWith('.')) e.uri.pathSegments.last,
    ];
  }

  /// Deletes files that no receipt row refers to (left by a form that was closed without
  /// saving, or by a transaction deleted elsewhere), plus decrypted scratch copies and
  /// partial writes. Returns how many images were removed.
  int sweep(Set<String> keep) {
    if (_scratch.existsSync()) _scratch.deleteSync(recursive: true);
    if (root.existsSync()) {
      for (final e in root.listSync()) {
        if (e is File && e.uri.pathSegments.last.startsWith('.')) e.deleteSync();
      }
    }
    var removed = 0;
    for (final name in names()) {
      if (!keep.contains(name)) {
        delete(name);
        removed++;
      }
    }
    return removed;
  }

  /// Removes every receipt image.
  void clear() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  }
}

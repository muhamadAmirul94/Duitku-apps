import 'dart:io';
import 'dart:math';

/// Receipt images in the app's private storage (one folder, flat). File
/// work is synchronous: images are small and this keeps every step in order.
class ReceiptFiles {
  ReceiptFiles(this.root);

  final Directory root;
  final _random = Random.secure();

  File file(String fileName) => File('${root.path}/$fileName');

  /// Copies [sourcePath] into the receipts folder and returns the new file
  /// name. The source is deleted when [move] is true.
  String import(String sourcePath, {bool move = false}) {
    root.createSync(recursive: true);
    final source = File(sourcePath);
    final ext = sourcePath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final name =
        'receipt_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(1 << 32).toRadixString(36)}.$ext';
    source.copySync(file(name).path);
    if (move) {
      try {
        source.deleteSync();
      } on FileSystemException {
        // The picker's copy is in the cache; the system clears it later.
      }
    }
    return name;
  }

  int sizeOf(String fileName) {
    final f = file(fileName);
    return f.existsSync() ? f.lengthSync() : 0;
  }

  bool exists(String fileName) => file(fileName).existsSync();

  void delete(String fileName) {
    final f = file(fileName);
    if (f.existsSync()) f.deleteSync();
  }

  void deleteAll(Iterable<String> fileNames) => fileNames.forEach(delete);

  /// Names of every file in the folder.
  List<String> names() {
    if (!root.existsSync()) return const [];
    return [
      for (final e in root.listSync())
        if (e is File) e.uri.pathSegments.last,
    ];
  }

  /// Deletes files that no receipt row refers to (left by a form that was
  /// closed without saving, or by a transaction deleted elsewhere). Returns
  /// how many were removed.
  int sweep(Set<String> keep) {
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

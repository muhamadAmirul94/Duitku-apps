import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/money/money.dart';
import '../../../core/security/away_guard.dart';
import '../../../core/security/secure_store.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../data/receipt_cipher.dart';
import '../data/receipt_files.dart';
import '../data/receipt_repository.dart';
import '../domain/receipt.dart';
import '../domain/receipt_parser.dart';

/// The private folder that holds receipt images. Overridden in `main()`
/// and in tests.
final receiptDirectoryProvider = Provider<Directory>(
  (ref) => throw UnimplementedError('receiptDirectoryProvider must be overridden'),
);

final receiptCipherProvider = Provider<ReceiptCipher>((ref) => ReceiptCipher(ref.watch(secureStoreProvider)));

final receiptFilesProvider = Provider<ReceiptFiles>(
  (ref) => ReceiptFiles(ref.watch(receiptDirectoryProvider), ref.watch(receiptCipherProvider)),
);

/// The decrypted image of one receipt file. A file's content never changes, so this is not
/// refreshed on writes.
final receiptBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, fileName) => ref.watch(receiptFilesProvider).read(fileName),
);

final receiptRepositoryProvider = Provider<ReceiptRepository>(
  (ref) => ReceiptRepository(ref.watch(databaseProvider)),
);

enum ReceiptSource { camera, gallery }

/// Takes or picks a photo. Returns the path of a temporary image, or null if
/// the user cancelled.
abstract class ReceiptPicker {
  Future<String?> pick(ReceiptSource source);
}

/// Reads the text in a receipt image, on the device.
abstract class ReceiptScanner {
  Future<List<OcrLine>> read(String imagePath);
}

final receiptPickerProvider = Provider<ReceiptPicker>((ref) => const DeviceReceiptPicker());

final receiptScannerProvider = Provider<ReceiptScanner>((ref) => const MlKitReceiptScanner());

/// The system camera or photo picker. Photos are scaled to at most 2000 px
/// and recompressed, which keeps text readable at a few hundred KB.
class DeviceReceiptPicker implements ReceiptPicker {
  const DeviceReceiptPicker();

  @override
  Future<String?> pick(ReceiptSource source) async {
    final file = await ImagePicker().pickImage(
      source: source == ReceiptSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 80,
      requestFullMetadata: false,
    );
    return file?.path;
  }
}

/// Google ML Kit text recognition with the Latin model bundled in the app:
/// it runs offline and the image never leaves the device.
class MlKitReceiptScanner implements ReceiptScanner {
  const MlKitReceiptScanner();

  @override
  Future<List<OcrLine>> read(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(imagePath));
      return [
        for (final block in result.blocks)
          for (final line in block.lines)
            OcrLine(
              line.text,
              left: line.boundingBox.left,
              top: line.boundingBox.top,
              right: line.boundingBox.right,
              bottom: line.boundingBox.bottom,
            ),
      ];
    } finally {
      await recognizer.close();
    }
  }
}

/// Receipts of one transaction. Read when a form opens; not refreshed on
/// writes (like other "by id" form providers).
final receiptsForTransactionProvider = FutureProvider.autoDispose.family<List<Receipt>, int>(
  (ref, transactionId) => ref.watch(receiptRepositoryProvider).forTransaction(transactionId),
);

final receiptUsageProvider = FutureProvider.autoDispose<ReceiptUsage>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(receiptRepositoryProvider).usage();
});

final receiptActionsProvider = Provider<ReceiptActions>((ref) => ReceiptActions(ref));

class ReceiptActions {
  ReceiptActions(this._ref);

  final Ref _ref;

  ReceiptRepository get _repo => _ref.read(receiptRepositoryProvider);
  ReceiptFiles get _files => _ref.read(receiptFilesProvider);

  /// Takes or picks a photo and keeps a private copy. Returns the new file
  /// name (not yet attached to anything), or null if cancelled.
  Future<String?> capture(ReceiptSource source) async {
    // The camera and photo picker leave the app; do not lock on return.
    final path = await _ref.read(awayGuardProvider).run(() => _ref.read(receiptPickerProvider).pick(source));
    if (path == null) return null;
    return await _files.import(path, move: true);
  }

  /// Reads [fileName] and suggests the total, date and shop. Never throws:
  /// a receipt that cannot be read gives an empty suggestion.
  Future<ReceiptSuggestion> scan(String fileName) async {
    File? copy;
    try {
      // ML Kit reads a file: give it a decrypted copy and delete it straight after.
      copy = await _files.decryptToScratch(fileName);
      final lines = await _ref.read(receiptScannerProvider).read(copy.path);
      return ReceiptParser.parse(lines, currency: Money.currency, today: _ref.read(clockProvider)());
    } catch (_) {
      return ReceiptSuggestion.none;
    } finally {
      _files.deleteScratch(copy);
    }
  }

  /// Attaches [add] (file names already imported) to a transaction and
  /// removes the receipts in [remove], deleting their images.
  Future<void> change(int transactionId, {List<String> add = const [], Set<int> remove = const {}}) async {
    if (add.isEmpty && remove.isEmpty) return;
    final removed = await _repo.change(
      transactionId,
      add: [for (final name in add) (name, _files.sizeOf(name))],
      remove: remove,
    );
    _files.deleteAll(removed);
    _ref.read(dataRevisionProvider.notifier).bump();
  }

  /// Deletes an image that was never attached (the form was closed).
  void discard(Iterable<String> fileNames) => _files.deleteAll(fileNames);

  Future<int> deleteOlderThan(DateTime cutoff) async {
    final names = await _repo.deleteOlderThan(cutoff);
    _files.deleteAll(names);
    _ref.read(dataRevisionProvider.notifier).bump();
    return names.length;
  }

  Future<int> deleteAll() async {
    final names = await _repo.deleteAll();
    _files.clear();
    _ref.read(dataRevisionProvider.notifier).bump();
    return names.length;
  }

  /// Removes images that no receipt refers to. Run when the app starts,
  /// never while a form with unsaved photos is open.
  Future<int> sweep() async => _files.sweep(await _repo.allFileNames());
}

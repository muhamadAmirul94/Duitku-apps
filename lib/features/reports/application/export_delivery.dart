import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'pdf_export.dart';

/// A finished export, ready to hand to the user.
class ExportFile {
  const ExportFile({required this.bytes, required this.fileName, required this.mimeType});

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
}

/// Hands an export to the user. Nothing is uploaded: the file goes only where
/// the user sends it from the system share sheet or the save dialog.
abstract class ExportDelivery {
  Future<void> share(ExportFile file);

  /// Opens the system "save as" dialog. Returns false if the user cancelled.
  Future<bool> save(ExportFile file);
}

final exportDeliveryProvider = Provider<ExportDelivery>((ref) => const DeviceExportDelivery());

/// The app's own fonts for PDF reports, loaded once.
final pdfFontsProvider = FutureProvider<PdfFonts>((ref) async {
  final (regular, bold) = await (
    rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'),
    rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf'),
  ).wait;
  return PdfFonts(regular: regular, bold: bold);
});

class DeviceExportDelivery implements ExportDelivery {
  const DeviceExportDelivery();

  @override
  Future<void> share(ExportFile file) async {
    // Shared files are written to the app's private cache. Earlier exports
    // are removed first so financial data does not pile up there.
    final dir = Directory('${(await getTemporaryDirectory()).path}/exports');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    final path = '${dir.path}/${file.fileName}';
    await File(path).writeAsBytes(file.bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: file.mimeType)],
        fileNameOverrides: [file.fileName],
      ),
    );
  }

  @override
  Future<bool> save(ExportFile file) async {
    final path = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        data: file.bytes,
        fileName: file.fileName,
        mimeTypesFilter: [file.mimeType],
      ),
    );
    return path != null;
  }
}

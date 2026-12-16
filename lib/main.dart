import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/database/database_provider.dart';
import 'features/receipts/application/receipt_providers.dart';
import 'features/receipts/data/receipt_files.dart';
import 'features/receipts/data/receipt_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final database = await AppDatabase.open();
  final receipts = Directory('${(await getApplicationDocumentsDirectory()).path}/receipts');
  // Remove receipt images left behind by a form that was never saved.
  try {
    ReceiptFiles(receipts).sweep(await ReceiptRepository(database).allFileNames());
  } catch (_) {
    // Best effort; the next start tries again.
  }

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        receiptDirectoryProvider.overrideWithValue(receipts),
      ],
      child: const DuitKuApp(),
    ),
  );
}

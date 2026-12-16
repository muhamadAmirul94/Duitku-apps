import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/database_error_app.dart';
import 'core/database/app_database.dart';
import 'core/database/database_provider.dart';
import 'core/database/encrypted_database.dart';
import 'features/receipts/application/receipt_providers.dart';
import 'features/receipts/data/receipt_files.dart';
import 'features/receipts/data/receipt_repository.dart';
import 'features/security/presentation/security_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await _start();
}

Future<void> _start() async {
  final OpenedDatabase opened;
  try {
    opened = await AppDatabase.openEncrypted();
  } catch (e) {
    runApp(DatabaseErrorApp(keyLost: e is DatabaseKeyUnavailable, onRetry: _start));
    return;
  }
  final database = opened.database;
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
        databaseEncryptedProvider.overrideWithValue(opened.encrypted),
        receiptDirectoryProvider.overrideWithValue(receipts),
      ],
      child: const MyBudgetlyApp(),
    ),
  );
}

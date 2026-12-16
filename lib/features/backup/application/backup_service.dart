import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/database/migrations.dart';
import '../../../core/security/away_guard.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../profile/application/profile_controller.dart';
import '../../receipts/application/receipt_providers.dart';
import '../../reports/application/export_delivery.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/presentation/settings_screen.dart';
import '../data/backup_repository.dart';
import '../domain/backup_codec.dart';

/// Opens the in-memory database a restore is prepared in.
final backupScratchFactoryProvider = Provider<DatabaseFactory>((ref) => databaseFactory);

/// PBKDF2 rounds for new backups. Tests use fewer.
final backupIterationsProvider = Provider<int>((ref) => BackupCodec.defaultIterations);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) =>
      BackupRepository(ref.watch(databaseProvider), scratchFactory: ref.watch(backupScratchFactoryProvider)),
);

/// Lets the user choose a backup file. Returns its bytes, or null if they
/// cancelled.
abstract class BackupFilePicker {
  Future<Uint8List?> pick();
}

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => DeviceBackupFilePicker(ref.read(awayGuardProvider)),
);

class DeviceBackupFilePicker implements BackupFilePicker {
  DeviceBackupFilePicker(this._guard);

  final AwayGuard _guard;

  @override
  Future<Uint8List?> pick() async {
    // The system file picker, so the backup can come from the phone, an SD
    // card or Google Drive. No storage permission is needed.
    final path = await _guard.run(
      () => FlutterFileDialog.pickFile(params: const OpenFileDialogParams(copyFileToCacheDir: true)),
    );
    if (path == null) return null;
    final file = File(path);
    try {
      return await file.readAsBytes();
    } finally {
      // The picker copied the file into the app's cache; do not keep it.
      if (file.existsSync()) file.deleteSync();
    }
  }
}

/// When the last backup was saved or shared, or null.
final lastBackupProvider = FutureProvider.autoDispose<DateTime?>((ref) async {
  ref.watch(dataRevisionProvider);
  final rows = await ref
      .watch(databaseProvider)
      .query('settings', where: 'key = ?', whereArgs: [BackupActions.lastBackupKey]);
  final ms = rows.isEmpty ? null : int.tryParse(rows.first['value']! as String);
  return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
});

final backupActionsProvider = Provider<BackupActions>((ref) => BackupActions(ref));

/// Makes and restores encrypted backups. Nothing is uploaded: the file goes
/// only where the user saves or shares it.
class BackupActions {
  BackupActions(this._ref);

  final Ref _ref;

  static const lastBackupKey = 'last_backup_at';

  /// Builds the encrypted backup file.
  Future<ExportFile> create({required String password, required bool includeReceipts}) async {
    final tables = await _ref.read(backupRepositoryProvider).readAll(includeReceipts: includeReceipts);
    final files = _ref.read(receiptFilesProvider);
    final receipts = <String, Uint8List>{};
    if (includeReceipts) {
      final table = tables['receipts'];
      final nameAt = table?.columns.indexOf('file_name') ?? -1;
      for (final row in table?.rows ?? const <List<Object?>>[]) {
        final name = row[nameAt]! as String;
        // Backups hold the images themselves, protected by the backup password, so they
        // restore on any phone (the receipt key never leaves this one).
        if (files.exists(name)) receipts[name] = await files.read(name);
      }
    }
    final now = _ref.read(clockProvider)();
    final info = await _ref.read(packageInfoProvider.future);
    final bytes = await BackupCodec.encode(
      BackupContents(
        createdAt: now,
        appVersion: info.version,
        schemaVersion: Migrations.latestVersion,
        tables: tables,
        receipts: receipts,
      ),
      password,
      iterations: _ref.read(backupIterationsProvider),
    );
    return ExportFile(
      bytes: bytes,
      fileName: 'MyBudgetly-backup-${DateFormat('yyyy-MM-dd').format(now)}.${BackupCodec.fileExtension}',
      mimeType: BackupCodec.mimeType,
    );
  }

  /// Opens the system save dialog. Returns false if the user cancelled.
  Future<bool> save(ExportFile file) async {
    final saved = await _ref.read(awayGuardProvider).run(() => _ref.read(exportDeliveryProvider).save(file));
    if (saved) await _markBackedUp();
    return saved;
  }

  Future<void> share(ExportFile file) async {
    await _ref.read(awayGuardProvider).run(() => _ref.read(exportDeliveryProvider).share(file));
    await _markBackedUp();
  }

  Future<void> _markBackedUp() async {
    await _ref.read(databaseProvider).insert('settings', {
      'key': lastBackupKey,
      'value': '${_ref.read(clockProvider)().millisecondsSinceEpoch}',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _ref.read(dataRevisionProvider.notifier).bump();
  }

  Future<Uint8List?> pick() => _ref.read(backupFilePickerProvider).pick();

  /// Decrypts and reads a backup without changing anything.
  Future<BackupContents> open(Uint8List bytes, String password) async {
    final contents = await BackupCodec.decode(bytes, password);
    if (contents.schemaVersion > Migrations.latestVersion) throw const BackupTooNew();
    return contents;
  }

  /// Replaces all data on this phone with [backup]. The app lock and the
  /// database key are not part of a backup and stay as they are.
  Future<void> restore(BackupContents backup) async {
    await _ref.read(backupRepositoryProvider).replaceAll(backup);
    final files = _ref.read(receiptFilesProvider)..clear();
    final valid = RegExp(r'^[A-Za-z0-9_.-]{5,80}$');
    for (final e in backup.receipts.entries) {
      // Names become file names: never let one point outside the folder.
      if (!valid.hasMatch(e.key) || e.key.contains('..')) continue;
      await files.write(e.key, e.value);
    }
    _ref.invalidate(settingsControllerProvider);
    _ref.invalidate(profileControllerProvider);
    _ref.read(dataRevisionProvider.notifier).bump();
  }
}

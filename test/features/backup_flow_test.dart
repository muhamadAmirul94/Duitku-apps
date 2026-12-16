import 'dart:io';
import 'dart:typed_data';

import 'package:mybudgetly/core/database/migrations.dart';
import 'package:mybudgetly/features/backup/data/backup_repository.dart';
import 'package:mybudgetly/features/backup/domain/backup_codec.dart';
import 'package:mybudgetly/features/receipts/data/receipt_cipher.dart';
import 'package:mybudgetly/features/receipts/data/receipt_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/seed.dart';
import '../helpers/test_app.dart';

void main() {
  late Database db;
  late Directory receipts;

  setUp(() async {
    db = await openTestDatabase();
    await seedFinances(db);
    receipts = tempReceiptDir();
    File('${receipts.path}/receipt_1_aaaa.jpg').writeAsBytesSync(kTinyPng);
  });
  tearDown(() => db.close());

  Future<void> openBackup(WidgetTester tester) async {
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.byKey(const Key('backupTile')));
  }

  testWidgets('back up to an encrypted file that holds everything', (tester) async {
    final exports = FakeExportDelivery();
    await pumpApp(tester, db, exports: exports, receiptDir: receipts, now: DateTime(2026, 12, 16, 10, 30));
    await passSplash(tester);
    await openBackup(tester);
    expect(find.text('No backup yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('backupNow')));
    await tester.pumpAndSettle();
    expect(find.text('1 receipt · 70 B'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('backupPassword')), 'short');
    await tester.tap(find.byKey(const Key('backupSave')));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('backupPassword')), 'kucing-oren-123');
    await tester.enterText(find.byKey(const Key('backupPasswordAgain')), 'kucing-oren-12');
    await tester.tap(find.byKey(const Key('backupSave')));
    await tester.pumpAndSettle();
    expect(find.text('The passwords do not match'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('backupPasswordAgain')), 'kucing-oren-123');
    await tester.tap(find.byKey(const Key('backupSave')));
    await tester.pumpAndSettle();

    expect(find.text('Backup saved'), findsOneWidget);
    expect(find.text('Last backup: Dec 16, 2026, 10:30'), findsOneWidget);
    final file = exports.saved.single;
    expect(file.fileName, 'MyBudgetly-backup-2026-12-16.mybudgetly');
    expect(file.mimeType, 'application/octet-stream');

    final contents = await tester.runAsync(() => BackupCodec.decode(file.bytes, 'kucing-oren-123'));
    expect(contents!.schemaVersion, Migrations.latestVersion);
    expect(contents.appVersion, '0.1.0');
    expect(contents.count('transactions'), 2);
    expect(contents.count('receipts'), 1);
    expect(contents.receipts['receipt_1_aaaa.jpg'], kTinyPng);
    final profile = contents.tables['profile']!;
    expect(profile.rows.single[profile.columns.indexOf('name')], 'Aisyah');
  });

  testWidgets('restore: refuses other files, asks for the password, then replaces everything', (
    tester,
  ) async {
    // A backup made on "another phone".
    final other = await openSeparateDatabase();
    await seedFinances(other, name: 'Hafiz', salarySen: 999900);
    final tables = (await tester.runAsync(
      () =>
          BackupRepository(other, scratchFactory: databaseFactoryFfiNoIsolate).readAll(includeReceipts: true),
    ))!;
    await other.close();
    final photo = Uint8List.fromList([...kTinyPng, 1, 2, 3]);
    final bytes = (await tester.runAsync(
      () => BackupCodec.encode(
        BackupContents(
          createdAt: DateTime(2026, 11, 30, 21, 5),
          appVersion: '0.9.0',
          schemaVersion: Migrations.latestVersion,
          tables: tables,
          receipts: {'receipt_1_aaaa.jpg': photo},
        ),
        'rahsia-hafiz-99',
        iterations: kTestKdfIterations,
      ),
    ))!;

    final picker = FakeBackupFilePicker(Uint8List.fromList(List.filled(200, 7)));
    final store = MemorySecureStore();
    await pumpApp(
      tester,
      db,
      receiptDir: receipts,
      backupPicker: picker,
      secureStore: store,
      now: DateTime(2026, 12, 16, 9),
    );
    await passSplash(tester);
    await openBackup(tester);

    await tester.tap(find.byKey(const Key('restoreBackup')));
    await tester.pumpAndSettle();
    expect(find.text('This is not a MyBudgetly backup file'), findsOneWidget);

    picker.bytes = bytes;
    await tester.tap(find.byKey(const Key('restoreBackup')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('restorePassword')), 'wrong-password');
    await tester.tap(find.byKey(const Key('restoreOpen')));
    await tester.pumpAndSettle();
    expect(find.text('Wrong password, or the file is damaged'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('restorePassword')), 'rahsia-hafiz-99');
    await tester.tap(find.byKey(const Key('restoreOpen')));
    await tester.pumpAndSettle();
    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(find.text('Made on Nov 30, 2026, 21:05'), findsOneWidget);
    expect(find.text('2 transactions · 1 receipt'), findsOneWidget);
    // Nothing has changed yet.
    expect((await db.query('profile')).single['name'], 'Aisyah');

    await tester.tap(find.byKey(const Key('restoreConfirm')));
    await tester.pumpAndSettle();
    expect(find.text('Backup restored'), findsOneWidget);
    expect((await db.query('profile')).single['name'], 'Hafiz');
    final income = await db.query('transactions', where: "type = 'income'");
    expect(income.single['amount_sen'], 999900);
    // Restored images are stored encrypted on this phone, and read back as they were.
    final restored = File('${receipts.path}/receipt_1_aaaa.jpg').readAsBytesSync();
    expect(ReceiptCipher.isSealed(restored), isTrue);
    expect(await ReceiptFiles(receipts, ReceiptCipher(store)).read('receipt_1_aaaa.jpg'), photo);

    // Home shows the restored data.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Hafiz'), findsOneWidget);
    // Cash 176.50 + Maybank 1,200 + 9,999 - 200 = 11,175.50
    expect(find.text('RM 11,175.50'), findsOneWidget);
    expect(find.text('RM 9,999.00'), findsOneWidget);
  });
}

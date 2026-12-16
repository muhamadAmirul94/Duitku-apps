import 'dart:io';

import 'package:mybudgetly/features/receipts/application/receipt_providers.dart';
import 'package:mybudgetly/features/receipts/domain/receipt_parser.dart';
import 'package:mybudgetly/features/receipts/presentation/receipt_widgets.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/transactions/presentation/widgets/transaction_tile.dart';
import 'package:mybudgetly/features/receipts/data/receipt_cipher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late Directory dir;
  late FakeReceiptPicker picker;
  late FakeReceiptScanner scanner;
  final receiptDay = DateTime.now().subtract(const Duration(days: 2));

  setUp(() async {
    db = await openTestDatabase();
    await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
    await db.insert('settings', {'key': 'language', 'value': 'en'});
    await db.insert('profile', {
      'id': 1,
      'name': 'Aisyah',
      'avatar_color': 0xFF10B981,
      'created_at': 0,
      'updated_at': 0,
    });
    dir = tempReceiptDir();
    picker = FakeReceiptPicker();
    scanner = FakeReceiptScanner([
      const OcrLine('MYDIN MOHAMED HOLDINGS BHD'),
      OcrLine('Date: ${DateFormat('dd/MM/yyyy').format(receiptDay)} 18:32'),
      const OcrLine('Subtotal 28.10'),
      const OcrLine('TOTAL RM 28.10'),
      const OcrLine('CASH 50.00'),
    ]);
  });
  tearDown(() => db.close());

  List<String> files() => dir.existsSync() ? dir.listSync().map((e) => e.uri.pathSegments.last).toList() : [];

  Future<void> start(WidgetTester tester) async {
    await pumpApp(tester, db, receiptDir: dir, picker: picker, scanner: scanner);
    await passSplash(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
  }

  Future<void> openNewTransaction(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Add transaction'));
    await tester.pumpAndSettle();
  }

  testWidgets('scans a receipt, uses what was read and saves the photo with the transaction', (tester) async {
    await start(tester);
    await openNewTransaction(tester);
    await tester.tap(find.byKey(const Key('scanReceiptButton')));
    await tester.pumpAndSettle();

    expect(picker.sources, [ReceiptSource.camera]);
    expect(find.text('Found on the receipt'), findsOneWidget);
    expect(find.text('RM 28.10'), findsOneWidget);
    expect(find.text('Mydin Mohamed Holdings'), findsOneWidget);
    await tester.tap(find.byKey(const Key('useSuggestion')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: find.byKey(const Key('amountField')), matching: find.byType(EditableText)),
          )
          .controller
          .text,
      '28.10',
    );
    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final tx = (await db.query('transactions')).single;
    expect(tx['amount_sen'], 2810);
    expect(tx['note'], 'Mydin Mohamed Holdings');
    final at = DateTime.fromMillisecondsSinceEpoch(tx['occurred_at']! as int);
    expect((at.year, at.month, at.day), (receiptDay.year, receiptDay.month, receiptDay.day));
    final receipt = (await db.query('receipts')).single;
    expect(receipt['transaction_id'], tx['id']);
    expect(files(), [receipt['file_name']]);
    // Stored encrypted: the image plus header, nonce and tag (33 bytes), never the plain image.
    expect(receipt['size_bytes'], kTinyPng.length + 33);
    final stored = File('${dir.path}/${receipt['file_name']}').readAsBytesSync();
    expect(stored.length, receipt['size_bytes']);
    expect(ReceiptCipher.isSealed(stored), isTrue);
    // The list marks transactions that have a receipt.
    expect(
      find.descendant(of: find.byType(TransactionTile), matching: find.byIcon(Icons.receipt_long_rounded)),
      findsOneWidget,
    );
  });

  testWidgets('the user can untick suggestions, and a typed note is kept', (tester) async {
    await start(tester);
    await openNewTransaction(tester);
    await tester.enterText(find.byKey(const Key('amountField')), '30');
    await scrollTo(tester, find.byKey(const Key('noteField')));
    await tester.enterText(find.byKey(const Key('noteField')), 'Barang dapur');
    await scrollAndTap(tester, find.byKey(const Key('receiptGallery')));
    expect(picker.sources, [ReceiptSource.gallery]);
    // The shop is not ticked when there is already a note.
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('useMerchant'))).value, isFalse);
    await tester.tap(find.byKey(const Key('useAmount')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('useSuggestion')));
    await tester.pumpAndSettle();
    expect(find.text('30', skipOffstage: false), findsOneWidget);
    expect(find.text('Barang dapur', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a receipt that cannot be read is still attached; closing the form discards it', (
    tester,
  ) async {
    scanner.lines = const [];
    await start(tester);
    await openNewTransaction(tester);
    await tester.tap(find.byKey(const Key('scanReceiptButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining("Couldn't read this receipt"), findsOneWidget);
    expect(files(), hasLength(1));
    await scrollTo(tester, find.byKey(const Key('receiptThumb_0')));

    // Leave without saving.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(files(), isEmpty);
    expect(await db.query('transactions'), isEmpty);

    // Cancelling the camera adds nothing.
    picker.cancel = true;
    await openNewTransaction(tester);
    await tester.tap(find.byKey(const Key('scanReceiptButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receiptThumb_0'), skipOffstage: false), findsNothing);
    expect(scanner.reads, 1);
  });

  testWidgets('editing removes a receipt and deleting the transaction removes its photos', (tester) async {
    final food = (await db.query('categories', where: "system_key = 'food'")).single['id']! as int;
    final txId = await TransactionRepository(db).insert(
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: 1590,
        categoryId: food,
        walletId: kCashWalletId,
        occurredAt: DateTime.now(),
        note: 'Lunch',
      ),
    );
    dir.createSync(recursive: true);
    for (final name in ['receipt_a.jpg', 'receipt_b.jpg']) {
      File('${dir.path}/$name').writeAsBytesSync(kTinyPng);
      await db.insert('receipts', {
        'transaction_id': txId,
        'file_name': name,
        'size_bytes': kTinyPng.length,
        'created_at': 0,
      });
    }
    await start(tester);
    await tester.tap(find.text('Lunch', findRichText: true).first);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('receiptThumb_1')));

    // View one full screen.
    await scrollAndTap(tester, find.byKey(const Key('receiptThumb_0')));
    expect(find.byType(ReceiptViewerScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('removeReceipt_0')));
    await tester.pumpAndSettle();
    // Nothing changes until the form is saved.
    expect(files(), hasLength(2));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await db.query('receipts')).single['file_name'], 'receipt_b.jpg');
    expect(files(), ['receipt_b.jpg']);

    await tester.tap(find.text('Lunch', findRichText: true).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(await db.query('receipts'), isEmpty);
    expect(files(), isEmpty);
  });

  testWidgets('receipt storage shows usage and deletes old or all photos', (tester) async {
    final repo = TransactionRepository(db);
    final food = (await db.query('categories', where: "system_key = 'food'")).single['id']! as int;
    Future<void> withReceipt(DateTime at, String name) async {
      final id = await repo.insert(
        TransactionDraft(
          type: TransactionType.expense,
          amountSen: 1000,
          categoryId: food,
          walletId: kCashWalletId,
          occurredAt: at,
        ),
      );
      dir.createSync(recursive: true);
      File('${dir.path}/$name').writeAsBytesSync(List.filled(300 * 1024, 1));
      await db.insert('receipts', {
        'transaction_id': id,
        'file_name': name,
        'size_bytes': 300 * 1024,
        'created_at': 0,
      });
    }

    final now = DateTime.now();
    await withReceipt(DateTime(now.year - 2, now.month, 1), 'receipt_old.jpg');
    await withReceipt(now, 'receipt_new.jpg');
    await start(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.byKey(const Key('receiptStorageTile')));

    expect(tester.widget<Text>(find.byKey(const Key('receiptUsage'))).data, '600 KB');
    expect(find.text('2 receipts'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deleteOlderReceipts')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('olderThan_12')));
    await tester.pumpAndSettle();
    expect(find.text('1 receipt deleted'), findsOneWidget);
    expect(files(), ['receipt_new.jpg']);
    expect(tester.widget<Text>(find.byKey(const Key('receiptUsage'))).data, '300 KB');

    await tester.tap(find.byKey(const Key('deleteAllReceipts')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmDeleteReceipts')));
    await tester.pumpAndSettle();
    expect(files(), isEmpty);
    expect(await db.query('receipts'), isEmpty);
    expect(await db.query('transactions'), hasLength(2));
  });
}

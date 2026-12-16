import 'package:flutter/foundation.dart';

/// A receipt photo attached to a transaction. The image is a file in the
/// app's private storage named [fileName].
@immutable
class Receipt {
  const Receipt({
    required this.id,
    required this.transactionId,
    required this.fileName,
    required this.sizeBytes,
    required this.createdAt,
  });

  factory Receipt.fromRow(Map<String, Object?> r) => Receipt(
    id: r['id']! as int,
    transactionId: r['transaction_id']! as int,
    fileName: r['file_name']! as String,
    sizeBytes: r['size_bytes']! as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at']! as int),
  );

  final int id;
  final int transactionId;
  final String fileName;
  final int sizeBytes;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) => other is Receipt && other.id == id && other.fileName == fileName;

  @override
  int get hashCode => Object.hash(id, fileName);
}

/// How much space receipts take.
@immutable
class ReceiptUsage {
  const ReceiptUsage({required this.count, required this.totalBytes, this.oldest});

  static const empty = ReceiptUsage(count: 0, totalBytes: 0);

  final int count;
  final int totalBytes;

  /// Date of the oldest transaction with a receipt.
  final DateTime? oldest;
}

/// Most receipt photos on one transaction.
const kMaxReceiptsPerTransaction = 5;

/// "1.2 MB", "350 KB": sizes for the storage screen (1 KB = 1024 bytes).
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  final tenths = (bytes * 10 / (1024 * 1024)).round();
  return '${tenths ~/ 10}.${tenths % 10} MB';
}

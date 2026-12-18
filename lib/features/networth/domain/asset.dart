import 'package:material_ui/material_ui.dart';

/// What an asset or liability is. Values are typed in by the user; nothing is fetched.
enum AssetKind {
  property('property'),
  vehicle('vehicle'),
  investment('investment'),
  gold('gold'),
  business('business'),
  valuables('valuables'),
  otherAsset('other_asset'),
  loan('loan'),
  otherLiability('other_liability');

  const AssetKind(this.dbValue);

  final String dbValue;

  static const assets = [property, vehicle, investment, gold, business, valuables, otherAsset];
  static const liabilities = [loan, otherLiability];

  bool get isLiability => liabilities.contains(this);

  static AssetKind fromDb(String value) =>
      values.firstWhere((k) => k.dbValue == value, orElse: () => otherAsset);
}

@immutable
class Asset {
  const Asset({required this.id, required this.kind, required this.name, this.note, this.isArchived = false});

  static const maxNameLength = 40;
  static const maxNoteLength = 200;

  final int id;
  final AssetKind kind;
  final String name;
  final String? note;

  /// Sold or closed: its value is 0 from that day; its history stays in past net worth.
  final bool isArchived;

  bool get isLiability => kind.isLiability;

  factory Asset.fromRow(Map<String, Object?> r) => Asset(
    id: r['id']! as int,
    kind: AssetKind.fromDb(r['kind']! as String),
    name: r['name']! as String,
    note: r['note'] as String?,
    isArchived: r['is_archived'] == 1,
  );
}

/// A value the user recorded on a day.
@immutable
class ValueRecord {
  const ValueRecord({required this.id, required this.valueSen, required this.recordedOn});

  final int id;
  final int valueSen;

  /// `yyyymmdd`.
  final int recordedOn;

  factory ValueRecord.fromRow(Map<String, Object?> r) => ValueRecord(
    id: r['id']! as int,
    valueSen: r['value_sen']! as int,
    recordedOn: r['recorded_on']! as int,
  );
}

/// An asset with its value history, newest first.
@immutable
class AssetStatus {
  const AssetStatus({required this.asset, required this.records});

  final Asset asset;

  /// Newest first; never empty for a saved asset.
  final List<ValueRecord> records;

  ValueRecord? get latest => records.isEmpty ? null : records.first;

  int get valueSen => latest?.valueSen ?? 0;

  /// Change since the record before the latest one.
  int? get changeSincePreviousSen => records.length < 2 ? null : records[0].valueSen - records[1].valueSen;
}

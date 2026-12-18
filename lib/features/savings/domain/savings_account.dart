import 'package:material_ui/material_ui.dart';

/// Long-term savings the user tracks by hand. MyBudgetly never connects to these
/// schemes; balances are what the user types in from their statement or app.
enum SavingsAccountKind {
  asb('asb'),
  tabungHaji('tabung_haji'),
  epf('epf'),
  sspn('sspn'),
  prs('prs'),
  retirement('retirement'),
  investment('investment'),
  fixedDeposit('fixed_deposit'),
  education('education'),
  other('other');

  const SavingsAccountKind(this.dbValue);

  final String dbValue;

  /// Malaysian schemes, offered with the Malaysia template (and always shown once recorded).
  static const malaysian = [asb, tabungHaji, epf, sspn, prs];

  /// Types anyone can use.
  static const universal = [retirement, investment, fixedDeposit, education, other];

  /// The types to offer: Malaysian schemes only for Malaysia, plus [keep] (an existing account's
  /// type) so editing never hides what the user already has.
  static List<SavingsAccountKind> offered({required bool malaysia, SavingsAccountKind? keep}) => [
    for (final k in values)
      if ((malaysia && malaysian.contains(k)) || universal.contains(k) || k == keep) k,
  ];

  bool get isMalaysian => malaysian.contains(this);

  static SavingsAccountKind fromDb(String value) =>
      values.firstWhere((k) => k.dbValue == value, orElse: () => other);
}

@immutable
class SavingsAccount {
  const SavingsAccount({required this.id, required this.kind, required this.name});

  static const maxNameLength = 40;

  final int id;
  final SavingsAccountKind kind;

  /// Optional for the named schemes (e.g. "Akaun 2"); required for other.
  final String? name;

  factory SavingsAccount.fromRow(Map<String, Object?> r) => SavingsAccount(
    id: r['id']! as int,
    kind: SavingsAccountKind.fromDb(r['kind']! as String),
    name: r['name'] as String?,
  );
}

/// A balance the user recorded on a day.
@immutable
class BalanceRecord {
  const BalanceRecord({required this.id, required this.balanceSen, required this.recordedOn});

  final int id;
  final int balanceSen;

  /// `yyyymmdd`.
  final int recordedOn;

  factory BalanceRecord.fromRow(Map<String, Object?> r) => BalanceRecord(
    id: r['id']! as int,
    balanceSen: r['balance_sen']! as int,
    recordedOn: r['recorded_on']! as int,
  );
}

/// An account with its balance history, newest record first.
@immutable
class SavingsAccountStatus {
  const SavingsAccountStatus({required this.account, required this.records, required this.today});

  final SavingsAccount account;

  /// Newest first; never empty for a saved account.
  final List<BalanceRecord> records;
  final DateTime today;

  BalanceRecord? get latest => records.isEmpty ? null : records.first;

  int get balanceSen => latest?.balanceSen ?? 0;

  /// Change since the record before the latest one.
  int? get changeSincePreviousSen =>
      records.length < 2 ? null : records[0].balanceSen - records[1].balanceSen;

  /// Change since the last record of an earlier year, e.g. dividends and
  /// contributions this year. Null when there is no record from before this
  /// year, or nothing recorded this year.
  int? get changeThisYearSen {
    final yearStart = today.year * 10000 + 101;
    final latest = this.latest;
    if (latest == null || latest.recordedOn < yearStart) return null;
    for (final r in records) {
      if (r.recordedOn < yearStart) return latest.balanceSen - r.balanceSen;
    }
    return null;
  }
}

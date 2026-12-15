enum TransactionType {
  income('income'),
  expense('expense');

  const TransactionType(this.dbValue);
  final String dbValue;

  static TransactionType fromDb(String value) => values.firstWhere((t) => t.dbValue == value);
}

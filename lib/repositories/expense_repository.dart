import '../domain/expense_rules.dart';

class ExpenseLoadResult {
  const ExpenseLoadResult._({
    required this.isCorrupted,
    this.records = const [],
  });

  const ExpenseLoadResult.success(List<ExpenseRecord> records)
    : this._(isCorrupted: false, records: records);

  const ExpenseLoadResult.corrupted() : this._(isCorrupted: true);

  final bool isCorrupted;
  final List<ExpenseRecord> records;
}

abstract class ExpenseRepository {
  Future<ExpenseLoadResult> loadRecords();

  Future<void> saveRecords(List<ExpenseRecord> records);
}

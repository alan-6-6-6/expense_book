import 'dart:convert';

import '../domain/expense_rules.dart';
import '../services/key_value_store.dart';
import 'expense_repository.dart';

const String expenseRecordsStorageKey = 'expense_records_v1';

class LocalExpenseRepository implements ExpenseRepository {
  const LocalExpenseRepository({required this.keyValueStore});

  final KeyValueStore keyValueStore;

  @override
  Future<ExpenseLoadResult> loadRecords() async {
    final raw = await keyValueStore.read(expenseRecordsStorageKey);
    if (raw == null) {
      return const ExpenseLoadResult.success([]);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const ExpenseLoadResult.corrupted();
      }
      final records = <ExpenseRecord>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          return const ExpenseLoadResult.corrupted();
        }
        final id = item['id'];
        final description = item['description'];
        final amountInCents = item['amountInCents'];
        final occurredAtRaw = item['occurredAt'];
        final occurredAt = occurredAtRaw is String
            ? DateTime.tryParse(occurredAtRaw)
            : null;
        if (id is! String ||
            description is! String ||
            amountInCents is! int ||
            occurredAt == null) {
          return const ExpenseLoadResult.corrupted();
        }
        records.add(
          ExpenseRecord(
            id: id,
            description: description,
            amountInCents: amountInCents,
            occurredAt: occurredAt,
          ),
        );
      }
      return ExpenseLoadResult.success(records);
    } catch (_) {
      return const ExpenseLoadResult.corrupted();
    }
  }

  @override
  Future<void> saveRecords(List<ExpenseRecord> records) async {
    final payload = jsonEncode([
      for (final record in records)
        {
          'id': record.id,
          'description': record.description,
          'amountInCents': record.amountInCents,
          'occurredAt': record.occurredAt.toIso8601String(),
        },
    ]);
    await keyValueStore.write(expenseRecordsStorageKey, payload);
  }
}

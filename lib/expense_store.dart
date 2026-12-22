import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'expense_rules.dart';

const String expenseRecordsStorageKey = 'expense_records_v1';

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

abstract class ExpenseStore {
  Future<ExpenseLoadResult> load();

  Future<void> save(List<ExpenseRecord> records);
}

class SharedPreferencesExpenseStore implements ExpenseStore {
  const SharedPreferencesExpenseStore();

  @override
  Future<ExpenseLoadResult> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(expenseRecordsStorageKey);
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
  Future<void> save(List<ExpenseRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode([
      for (final record in records)
        {
          'id': record.id,
          'description': record.description,
          'amountInCents': record.amountInCents,
          'occurredAt': record.occurredAt.toIso8601String(),
        },
    ]);
    await prefs.setString(expenseRecordsStorageKey, payload);
  }
}

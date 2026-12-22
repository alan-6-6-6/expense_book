import 'package:expense_book/domain/expense_rules.dart';
import 'package:expense_book/repositories/local_expense_repository.dart';
import 'package:expense_book/services/key_value_store.dart';
import 'package:expense_book/services/shared_preferences_key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

ExpenseRecord record({
  String id = 'r1',
  String description = '进货',
  int amountInCents = 1250,
  DateTime? occurredAt,
}) {
  return ExpenseRecord(
    id: id,
    description: description,
    amountInCents: amountInCents,
    occurredAt: occurredAt ?? DateTime(2026, 12, 15, 10, 5),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalExpenseRepository', () {
    late InMemoryKeyValueStore store;
    late LocalExpenseRepository repository;

    setUp(() {
      store = InMemoryKeyValueStore();
      repository = LocalExpenseRepository(keyValueStore: store);
    });

    test('首次启动无数据时返回空列表', () async {
      final result = await repository.loadRecords();

      expect(result.isCorrupted, isFalse);
      expect(result.records, isEmpty);
    });

    test('保存后能读回全部字段', () async {
      final records = [
        record(
          id: 'a',
          description: '进货',
          amountInCents: 1250,
          occurredAt: DateTime(2026, 12, 15, 10, 5),
        ),
        record(
          id: 'b',
          description: '水电',
          amountInCents: 30000,
          occurredAt: DateTime(2026, 12, 14, 9, 30),
        ),
      ];

      await repository.saveRecords(records);
      final result = await repository.loadRecords();

      expect(result.isCorrupted, isFalse);
      expect(result.records, hasLength(2));
      expect(result.records.first.id, 'a');
      expect(result.records.first.description, '进货');
      expect(result.records.first.amountInCents, 1250);
      expect(result.records.first.occurredAt, DateTime(2026, 12, 15, 10, 5));
      expect(result.records.last.description, '水电');
    });

    test('正常空数据按空列表处理', () async {
      store.values[expenseRecordsStorageKey] = '[]';

      final result = await repository.loadRecords();

      expect(result.isCorrupted, isFalse);
      expect(result.records, isEmpty);
    });

    test('损坏 JSON 返回损坏状态且不覆盖原始数据', () async {
      const raw = '{broken json';
      store.values[expenseRecordsStorageKey] = raw;

      final result = await repository.loadRecords();

      expect(result.isCorrupted, isTrue);
      expect(store.values[expenseRecordsStorageKey], raw);
    });

    test('结构损坏的记录返回损坏状态且不覆盖原始数据', () async {
      const raw =
          '[{"id":1,"description":"x","amountInCents":100,'
          '"occurredAt":"2026-12-15T10:00:00.000"}]';
      store.values[expenseRecordsStorageKey] = raw;

      final result = await repository.loadRecords();

      expect(result.isCorrupted, isTrue);
      expect(store.values[expenseRecordsStorageKey], raw);
    });
  });

  group('SharedPreferencesKeyValueStore', () {
    test('读写字符串键', () async {
      SharedPreferences.setMockInitialValues({});
      const store = SharedPreferencesKeyValueStore();

      expect(await store.read('k'), isNull);
      await store.write('k', 'v');
      expect(await store.read('k'), 'v');
    });
  });
}

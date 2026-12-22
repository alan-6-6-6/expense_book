import 'package:expense_book/expense_rules.dart';
import 'package:expense_book/expense_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SharedPreferencesExpenseStore', () {
    test('首次启动无数据时返回空列表', () async {
      final result = await const SharedPreferencesExpenseStore().load();

      expect(result.isCorrupted, isFalse);
      expect(result.records, isEmpty);
    });

    test('保存后能读回全部字段', () async {
      const store = SharedPreferencesExpenseStore();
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

      await store.save(records);
      final result = await store.load();

      expect(result.isCorrupted, isFalse);
      expect(result.records, hasLength(2));
      expect(result.records.first.id, 'a');
      expect(result.records.first.description, '进货');
      expect(result.records.first.amountInCents, 1250);
      expect(result.records.first.occurredAt, DateTime(2026, 12, 15, 10, 5));
      expect(result.records.last.description, '水电');
    });

    test('正常空数据按空列表处理', () async {
      SharedPreferences.setMockInitialValues({expenseRecordsStorageKey: '[]'});

      final result = await const SharedPreferencesExpenseStore().load();

      expect(result.isCorrupted, isFalse);
      expect(result.records, isEmpty);
    });

    test('损坏 JSON 返回损坏状态且不覆盖原始数据', () async {
      const raw = '{broken json';
      SharedPreferences.setMockInitialValues({expenseRecordsStorageKey: raw});

      final result = await const SharedPreferencesExpenseStore().load();

      expect(result.isCorrupted, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(expenseRecordsStorageKey), raw);
    });

    test('结构损坏的记录返回损坏状态且不覆盖原始数据', () async {
      const raw =
          '[{"id":1,"description":"x","amountInCents":100,'
          '"occurredAt":"2026-12-15T10:00:00.000"}]';
      SharedPreferences.setMockInitialValues({expenseRecordsStorageKey: raw});

      final result = await const SharedPreferencesExpenseStore().load();

      expect(result.isCorrupted, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(expenseRecordsStorageKey), raw);
    });
  });
}

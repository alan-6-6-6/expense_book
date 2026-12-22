import 'package:expense_book/expense_rules.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseRecord record({
  String id = 'r1',
  String description = '进货',
  required int amountInCents,
  required DateTime occurredAt,
}) {
  return ExpenseRecord(
    id: id,
    description: description,
    amountInCents: amountInCents,
    occurredAt: occurredAt,
  );
}

void main() {
  group('本月总额', () {
    final now = DateTime(2026, 12, 15, 10);

    test('空列表本月总额为 0', () {
      expect(monthlyTotalInCents(const [], now), 0);
    });

    test('只统计当前自然月的费用记录', () {
      final records = [
        record(id: 'a', amountInCents: 1000, occurredAt: DateTime(2026, 12, 1)),
        record(id: 'b', amountInCents: 250, occurredAt: DateTime(2026, 12, 15)),
        record(
          id: 'c',
          amountInCents: 9999,
          occurredAt: DateTime(2026, 11, 30, 23, 59, 59),
        ),
        record(id: 'd', amountInCents: 8888, occurredAt: DateTime(2027, 1, 1)),
      ];

      expect(monthlyTotalInCents(records, now), 1250);
    });

    test('包含当月 1 日 0 点，不包含次月 1 日 0 点', () {
      final records = [
        record(id: 'a', amountInCents: 100, occurredAt: DateTime(2026, 12, 1)),
        record(id: 'b', amountInCents: 200, occurredAt: DateTime(2027, 1, 1)),
      ];

      expect(monthlyTotalInCents(records, now), 100);
    });

    test('跨年月份按自然月计算', () {
      final records = [
        record(id: 'a', amountInCents: 300, occurredAt: DateTime(2027, 1, 5)),
      ];

      expect(monthlyTotalInCents(records, DateTime(2027, 1, 20)), 300);
    });
  });

  group('超支判断', () {
    test('小于、等于备用金不算超支', () {
      expect(isOverBudget(0), isFalse);
      expect(isOverBudget(299999), isFalse);
      expect(isOverBudget(monthlyBudgetInCents), isFalse);
    });

    test('严格大于备用金才超支', () {
      expect(isOverBudget(monthlyBudgetInCents + 1), isTrue);
    });

    test('超出金额为 0 或超出部分', () {
      expect(overageInCents(299999), 0);
      expect(overageInCents(monthlyBudgetInCents), 0);
      expect(overageInCents(monthlyBudgetInCents + 1), 1);
      expect(overageInCents(350000), 50000);
    });
  });

  group('金额格式化', () {
    test('统一为人民币符号加千分位和两位小数', () {
      expect(formatYuan(0), '¥0.00');
      expect(formatYuan(5), '¥0.05');
      expect(formatYuan(50), '¥0.50');
      expect(formatYuan(123450), '¥1,234.50');
      expect(formatYuan(300000), '¥3,000.00');
      expect(formatYuan(99999999), '¥999,999.99');
      expect(formatYuan(100000000), '¥1,000,000.00');
    });
  });
}

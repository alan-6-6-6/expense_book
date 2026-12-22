import 'package:expense_book/domain/expense_rules.dart';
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

  group('费用说明校验', () {
    test('为空或只含空格、换行、制表符时提示', () {
      expect(validateDescription(''), '请输入费用说明');
      expect(validateDescription('   '), '请输入费用说明');
      expect(validateDescription('\n\t'), '请输入费用说明');
      expect(validateDescription(' \n\t '), '请输入费用说明');
    });

    test('100 字通过，101 字提示超长', () {
      expect(validateDescription('a' * 100), isNull);
      expect(validateDescription('a' * 101), '说明不能超过100字');
    });

    test('去掉首尾所有空白后保存并计算长度', () {
      expect(normalizeDescription('  进货\n\t'), '进货');
      expect(validateDescription('  ${'a' * 100}  '), isNull);
      expect(validateDescription('\t${'a' * 100}\n'), isNull);
      expect(validateDescription('  ${'a' * 101}  '), '说明不能超过100字');
    });
  });

  group('金额校验', () {
    test('为空或非法格式提示请输入有效的金额', () {
      expect(validateAmount(''), '请输入有效的金额');
      expect(validateAmount('   '), '请输入有效的金额');
      expect(validateAmount('abc'), '请输入有效的金额');
      expect(validateAmount('12a'), '请输入有效的金额');
      expect(validateAmount('1,000'), '请输入有效的金额');
    });

    test('0 或负数提示金额必须大于 0', () {
      expect(validateAmount('0'), '金额必须大于 0');
      expect(validateAmount('0.00'), '金额必须大于 0');
      expect(validateAmount('-1'), '金额必须大于 0');
      expect(validateAmount('-0.01'), '金额必须大于 0');
    });

    test('超过两位小数提示', () {
      expect(validateAmount('12.345'), '金额最多保留两位小数');
      expect(validateAmount('0.001'), '金额最多保留两位小数');
    });

    test('超过上限提示', () {
      expect(validateAmount('1000000'), '金额不能超过 999999.99 元');
      expect(validateAmount('1000000.00'), '金额不能超过 999999.99 元');
    });

    test('合法金额通过并解析为分', () {
      for (final input in ['1', '12', '12.5', '12.50', '0.01', '999999.99']) {
        expect(validateAmount(input), isNull, reason: input);
      }
      expect(validateAmount(' 12.50 '), isNull);
      expect(parseAmountToCents('12'), 1200);
      expect(parseAmountToCents('12.5'), 1250);
      expect(parseAmountToCents('12.50'), 1250);
      expect(parseAmountToCents('0.01'), 1);
      expect(parseAmountToCents('999999.99'), 99999999);
    });
  });

  group('记录排序', () {
    test('按发生时间倒序，同一时间后保存的排在前', () {
      final older = record(
        id: 'older',
        amountInCents: 100,
        occurredAt: DateTime(2026, 12, 14, 9),
      );
      final sameTimeFirstSaved = record(
        id: 'first',
        amountInCents: 200,
        occurredAt: DateTime(2026, 12, 15, 10),
      );
      final sameTimeLaterSaved = record(
        id: 'second',
        amountInCents: 300,
        occurredAt: DateTime(2026, 12, 15, 10),
      );

      final sorted = sortExpenseRecords([
        older,
        sameTimeFirstSaved,
        sameTimeLaterSaved,
      ]);

      expect(sorted.map((r) => r.id).toList(), ['second', 'first', 'older']);
    });
  });

  group('发生时间展示', () {
    final now = DateTime(2026, 12, 15, 20);

    test('同一天显示 今天 HH:mm', () {
      expect(formatOccurredAt(DateTime(2026, 12, 15, 9, 5), now), '今天 09:05');
    });

    test('其他日期显示 MM-DD HH:mm', () {
      expect(
        formatOccurredAt(DateTime(2026, 12, 14, 18, 30), now),
        '12-14 18:30',
      );
      expect(formatOccurredAt(DateTime(2025, 1, 2, 3, 4), now), '01-02 03:04');
    });
  });

  group('待同步数量', () {
    test('等于本机全部费用记录条数', () {
      expect(pendingSyncCount(const []), 0);
      expect(
        pendingSyncCount([
          record(
            id: 'a',
            amountInCents: 100,
            occurredAt: DateTime(2026, 12, 1),
          ),
          record(
            id: 'b',
            amountInCents: 100,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ]),
        2,
      );
    });
  });

  group('内容宽度约束', () {
    test('宽窗口限制为 480，窄窗口取可用宽度', () {
      expect(contentWidthFor(1200), 480);
      expect(contentWidthFor(480), 480);
      expect(contentWidthFor(320), 320);
      expect(contentWidthFor(0), 0);
    });
  });
}

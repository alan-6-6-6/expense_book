import 'package:expense_book/expense_rules.dart';
import 'package:expense_book/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
  final now = DateTime(2026, 12, 15, 10);

  testWidgets('无记录时显示标题、空状态、本月总额与备用金', (tester) async {
    await tester.pumpWidget(MyApp(now: now));

    expect(find.text('门店费用簿'), findsOneWidget);
    expect(find.text('还没有费用，点下方按钮记一笔'), findsOneWidget);
    expect(find.text('本月总额'), findsOneWidget);
    expect(find.text('¥0.00'), findsOneWidget);
    expect(find.text('备用金'), findsOneWidget);
    expect(find.text('¥3,000.00'), findsOneWidget);
    expect(find.textContaining('已超出备用金'), findsNothing);
  });

  testWidgets('本月总额只统计本月记录，上月记录不计入', (tester) async {
    await tester.pumpWidget(
      MyApp(
        now: now,
        records: [
          record(
            id: 'a',
            amountInCents: 123450,
            occurredAt: DateTime(2026, 12, 2),
          ),
          record(
            id: 'b',
            amountInCents: 99900,
            occurredAt: DateTime(2026, 11, 30, 23, 59),
          ),
        ],
      ),
    );

    expect(find.text('¥1,234.50'), findsOneWidget);
    expect(find.text('¥2,223.50'), findsNothing);
    expect(find.text('还没有费用，点下方按钮记一笔'), findsNothing);
  });

  testWidgets('超支时本月总额标警示色并显示超出金额', (tester) async {
    await tester.pumpWidget(
      MyApp(
        now: now,
        records: [
          record(
            id: 'a',
            amountInCents: 350000,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );

    expect(find.text('¥3,500.00'), findsOneWidget);
    expect(find.text('已超出备用金 ¥500.00'), findsOneWidget);
    final totalText = tester.widget<Text>(find.text('¥3,500.00'));
    expect(totalText.style?.color, Colors.red);
  });

  testWidgets('刚好等于备用金不算超支', (tester) async {
    await tester.pumpWidget(
      MyApp(
        now: now,
        records: [
          record(
            id: 'a',
            amountInCents: monthlyBudgetInCents,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );

    expect(find.text('¥3,000.00'), findsNWidgets(2));
    expect(find.textContaining('已超出备用金'), findsNothing);
  });

  testWidgets('超出 1 分也判定超支', (tester) async {
    await tester.pumpWidget(
      MyApp(
        now: now,
        records: [
          record(
            id: 'a',
            amountInCents: monthlyBudgetInCents + 1,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );

    expect(find.text('¥3,000.01'), findsOneWidget);
    expect(find.text('已超出备用金 ¥0.01'), findsOneWidget);
  });
}

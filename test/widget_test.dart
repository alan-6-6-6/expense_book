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

  testWidgets('首页有唯一的记一笔主按钮，点击弹出底部表单', (tester) async {
    await tester.pumpWidget(MyApp(now: now));

    expect(find.text('记一笔'), findsOneWidget);

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    expect(find.text('费用说明'), findsOneWidget);
    expect(find.text('金额'), findsOneWidget);
    expect(find.text('保存'), findsOneWidget);
    expect(find.byKey(const Key('description-field')), findsOneWidget);
    expect(find.byKey(const Key('amount-field')), findsOneWidget);

    final amountField = tester.widget<TextField>(
      find.byKey(const Key('amount-field')),
    );
    expect(
      amountField.keyboardType,
      TextInputType.numberWithOptions(decimal: true),
    );
  });

  testWidgets('点击遮罩关闭底部表单并丢弃未保存内容', (tester) async {
    await tester.pumpWidget(MyApp(now: now));

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('description-field')), '进货');
    await tester.enterText(find.byKey(const Key('amount-field')), '12.50');
    expect(find.text('进货'), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text('费用说明'), findsNothing);
    expect(find.text('进货'), findsNothing);

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    expect(find.text('费用说明'), findsOneWidget);
    expect(find.text('进货'), findsNothing);
    expect(find.text('12.50'), findsNothing);
  });

  testWidgets('下滑关闭底部表单并丢弃未保存内容', (tester) async {
    await tester.pumpWidget(MyApp(now: now));

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('description-field')), '进货');
    await tester.enterText(find.byKey(const Key('amount-field')), '12.50');

    await tester.fling(find.byType(BottomSheet), const Offset(0, 500), 1000);
    await tester.pumpAndSettle();

    expect(find.text('费用说明'), findsNothing);
    expect(find.text('进货'), findsNothing);

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    expect(find.text('费用说明'), findsOneWidget);
    expect(find.text('进货'), findsNothing);
    expect(find.text('12.50'), findsNothing);
  });

  testWidgets('费用说明为空或仅空白时字段下方提示且不关闭表单', (tester) async {
    await tester.pumpWidget(MyApp(now: now));
    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('description-field')),
      ' \n\t ',
    );
    await tester.enterText(find.byKey(const Key('amount-field')), '12');
    await tester.tap(find.text('保存'));
    await tester.pump();

    expect(find.text('请输入费用说明'), findsOneWidget);
    expect(find.byKey(const Key('description-field')), findsOneWidget);
  });

  testWidgets('费用说明超过 100 字时字段下方提示，修改后立即清除', (tester) async {
    await tester.pumpWidget(MyApp(now: now));
    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('description-field')),
      'a' * 101,
    );
    await tester.enterText(find.byKey(const Key('amount-field')), '12');
    await tester.tap(find.text('保存'));
    await tester.pump();

    expect(find.text('说明不能超过100字'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('description-field')),
      'a' * 100,
    );
    await tester.pump();

    expect(find.text('说明不能超过100字'), findsNothing);
    await tester.tap(find.text('保存'));
    await tester.pump();
    expect(find.text('说明不能超过100字'), findsNothing);
  });

  testWidgets('金额非法时字段下方显示对应错误提示', (tester) async {
    await tester.pumpWidget(MyApp(now: now));
    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('description-field')), '进货');

    final cases = [
      ('0', '金额必须大于 0'),
      ('-5', '金额必须大于 0'),
      ('abc', '请输入有效的金额'),
      ('12.345', '金额最多保留两位小数'),
      ('1000000', '金额不能超过 999999.99 元'),
    ];

    for (final (amount, message) in cases) {
      await tester.enterText(find.byKey(const Key('amount-field')), amount);
      await tester.pump();
      await tester.tap(find.text('保存'));
      await tester.pump();

      expect(find.text(message), findsOneWidget, reason: amount);
      expect(find.byKey(const Key('amount-field')), findsOneWidget);
    }
  });

  testWidgets('修改字段后只清除该字段的错误提示', (tester) async {
    await tester.pumpWidget(MyApp(now: now));
    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('amount-field')), '0');
    await tester.tap(find.text('保存'));
    await tester.pump();

    expect(find.text('请输入费用说明'), findsOneWidget);
    expect(find.text('金额必须大于 0'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('description-field')), '进货');
    await tester.pump();

    expect(find.text('请输入费用说明'), findsNothing);
    expect(find.text('金额必须大于 0'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amount-field')), '12');
    await tester.pump();

    expect(find.text('金额必须大于 0'), findsNothing);
  });
}

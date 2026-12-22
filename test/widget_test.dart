import 'package:expense_book/domain/expense_rules.dart';
import 'package:expense_book/main.dart';
import 'package:expense_book/repositories/expense_repository.dart';
import 'package:expense_book/repositories/local_expense_repository.dart';
import 'package:expense_book/services/shared_preferences_key_value_store.dart';
import 'package:expense_book/viewmodels/home_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class FakeExpenseRepository implements ExpenseRepository {
  FakeExpenseRepository({
    List<ExpenseRecord> records = const [],
    this.corrupted = false,
  }) : records = [...records];

  List<ExpenseRecord> records;
  final bool corrupted;
  int saveCalls = 0;

  @override
  Future<ExpenseLoadResult> loadRecords() async {
    if (corrupted) {
      return const ExpenseLoadResult.corrupted();
    }
    return ExpenseLoadResult.success([...records]);
  }

  @override
  Future<void> saveRecords(List<ExpenseRecord> records) async {
    saveCalls++;
    this.records = [...records];
  }
}

Future<void> pumpHome(
  WidgetTester tester, {
  required ExpenseRepository store,
  DateTime? now,
  DateTime Function()? clock,
}) async {
  final effectiveClock = clock ?? (now == null ? null : () => now);
  await tester.pumpWidget(
    MyApp(
      viewModel: HomeViewModel(repository: store, clock: effectiveClock),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> flushSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

Future<void> openFormAndFill(
  WidgetTester tester, {
  required String description,
  required String amount,
}) async {
  await tester.tap(find.text('记一笔'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('description-field')),
    description,
  );
  await tester.enterText(find.byKey(const Key('amount-field')), amount);
}

void main() {
  final now = DateTime(2026, 12, 15, 10);

  testWidgets('无记录时显示标题、空状态、本月总额与备用金', (tester) async {
    await pumpHome(tester, now: now, store: FakeExpenseRepository());

    expect(find.text('门店费用簿'), findsOneWidget);
    expect(find.text('还没有费用，点下方按钮记一笔'), findsOneWidget);
    expect(find.text('本月总额'), findsOneWidget);
    expect(find.text('¥0.00'), findsOneWidget);
    expect(find.text('备用金'), findsOneWidget);
    expect(find.text('¥3,000.00'), findsOneWidget);
    expect(find.textContaining('已超出备用金'), findsNothing);
  });

  testWidgets('本月总额只统计本月记录，上月记录不计入', (tester) async {
    await pumpHome(
      tester,
      now: now,
      store: FakeExpenseRepository(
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

    expect(
      tester.widget<Text>(find.byKey(const Key('monthly-total'))).data,
      '¥1,234.50',
    );
    expect(find.text('¥2,223.50'), findsNothing);
    expect(find.text('还没有费用，点下方按钮记一笔'), findsNothing);
  });

  testWidgets('超支时本月总额标警示色并显示超出金额', (tester) async {
    await pumpHome(
      tester,
      now: now,
      store: FakeExpenseRepository(
        records: [
          record(
            id: 'a',
            amountInCents: 350000,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );

    final totalText = tester.widget<Text>(
      find.byKey(const Key('monthly-total')),
    );
    expect(totalText.data, '¥3,500.00');
    expect(totalText.style?.color, Colors.red);
    expect(find.text('已超出备用金 ¥500.00'), findsOneWidget);
  });

  testWidgets('刚好等于备用金不算超支', (tester) async {
    await pumpHome(
      tester,
      now: now,
      store: FakeExpenseRepository(
        records: [
          record(
            id: 'a',
            amountInCents: monthlyBudgetInCents,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );

    expect(
      tester.widget<Text>(find.byKey(const Key('monthly-total'))).data,
      '¥3,000.00',
    );
    expect(find.textContaining('已超出备用金'), findsNothing);
  });

  testWidgets('超出 1 分也判定超支', (tester) async {
    await pumpHome(
      tester,
      now: now,
      store: FakeExpenseRepository(
        records: [
          record(
            id: 'a',
            amountInCents: monthlyBudgetInCents + 1,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );

    expect(
      tester.widget<Text>(find.byKey(const Key('monthly-total'))).data,
      '¥3,000.01',
    );
    expect(find.text('已超出备用金 ¥0.01'), findsOneWidget);
  });

  testWidgets('首页有唯一的记一笔主按钮，点击弹出底部表单', (tester) async {
    await pumpHome(tester, now: now, store: FakeExpenseRepository());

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
    await pumpHome(tester, now: now, store: FakeExpenseRepository());

    await openFormAndFill(tester, description: '进货', amount: '12.50');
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
    await pumpHome(tester, now: now, store: FakeExpenseRepository());

    await openFormAndFill(tester, description: '进货', amount: '12.50');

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
    await pumpHome(tester, now: now, store: FakeExpenseRepository());
    await openFormAndFill(tester, description: ' \n\t ', amount: '12');
    await tester.tap(find.text('保存'));
    await tester.pump();

    expect(find.text('请输入费用说明'), findsOneWidget);
    expect(find.byKey(const Key('description-field')), findsOneWidget);
  });

  testWidgets('费用说明超过 100 字时字段下方提示，修改后立即清除', (tester) async {
    await pumpHome(tester, now: now, store: FakeExpenseRepository());
    await openFormAndFill(tester, description: 'a' * 101, amount: '12');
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
    await tester.pumpAndSettle();
    expect(find.text('说明不能超过100字'), findsNothing);

    await flushSnackBar(tester);
  });

  testWidgets('金额非法时字段下方显示对应错误提示', (tester) async {
    await pumpHome(tester, now: now, store: FakeExpenseRepository());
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
    await pumpHome(tester, now: now, store: FakeExpenseRepository());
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

  testWidgets('保存合法费用后表单关闭、置顶并提示已保存在本机', (tester) async {
    final store = FakeExpenseRepository();
    await pumpHome(tester, now: now, store: store);
    expect(find.text('还没有费用，点下方按钮记一笔'), findsOneWidget);

    await openFormAndFill(tester, description: '  进货\n\t', amount: '12.50');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('description-field')), findsNothing);
    expect(find.text('进货'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('monthly-total'))).data,
      '¥12.50',
    );
    expect(find.text('已保存在本机'), findsOneWidget);
    expect(store.records, hasLength(1));
    expect(store.records.single.description, '进货');
    expect(store.records.single.amountInCents, 1250);
    expect(store.records.single.occurredAt, now);

    await flushSnackBar(tester);
  });

  testWidgets('新记录排在列表顶部并展示发生时间', (tester) async {
    final store = FakeExpenseRepository(
      records: [
        record(
          id: 'old',
          description: '早餐',
          amountInCents: 500,
          occurredAt: DateTime(2026, 12, 14, 9, 30),
        ),
      ],
    );
    await pumpHome(tester, now: now, store: store);

    expect(find.text('早餐'), findsOneWidget);
    expect(find.text('12-14 09:30'), findsOneWidget);

    await openFormAndFill(tester, description: '进货', amount: '12.50');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('今天 10:00'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('进货')).dy <
          tester.getTopLeft(find.text('早餐')).dy,
      isTrue,
    );

    await flushSnackBar(tester);
  });

  testWidgets('取消表单不产生费用记录', (tester) async {
    final store = FakeExpenseRepository();
    await pumpHome(tester, now: now, store: store);

    await openFormAndFill(tester, description: '进货', amount: '12.50');
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(store.saveCalls, 0);
    expect(store.records, isEmpty);
    expect(find.text('还没有费用，点下方按钮记一笔'), findsOneWidget);
  });

  testWidgets('发生时间取保存成功时刻而非打开表单时刻', (tester) async {
    var current = DateTime(2026, 12, 15, 10);
    final store = FakeExpenseRepository();
    await pumpHome(tester, store: store, clock: () => current);

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();
    current = DateTime(2026, 12, 15, 10, 7);
    await tester.enterText(find.byKey(const Key('description-field')), '进货');
    await tester.enterText(find.byKey(const Key('amount-field')), '12');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(store.records.single.occurredAt, DateTime(2026, 12, 15, 10, 7));

    await flushSnackBar(tester);
  });

  testWidgets('保存后重启应用记录仍在', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpHome(
      tester,
      now: now,
      store: const LocalExpenseRepository(
        keyValueStore: SharedPreferencesKeyValueStore(),
      ),
    );

    await openFormAndFill(tester, description: '进货', amount: '12.50');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('进货'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MyApp(
        key: UniqueKey(),
        viewModel: HomeViewModel(
          repository: const LocalExpenseRepository(
            keyValueStore: SharedPreferencesKeyValueStore(),
          ),
          clock: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('进货'), findsOneWidget);
    expect(find.text('¥12.50'), findsNWidgets(2));

    await flushSnackBar(tester);
  });

  testWidgets('读取损坏数据时显示错误状态且不覆盖原始数据', (tester) async {
    const raw = '{broken json';
    SharedPreferences.setMockInitialValues({expenseRecordsStorageKey: raw});
    await pumpHome(
      tester,
      now: now,
      store: const LocalExpenseRepository(
        keyValueStore: SharedPreferencesKeyValueStore(),
      ),
    );

    expect(find.textContaining('费用记录读取失败'), findsOneWidget);
    expect(find.text('记一笔'), findsNothing);
    expect(find.text('还没有费用，点下方按钮记一笔'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(expenseRecordsStorageKey), raw);
  });

  testWidgets('空状态显示尚未同步、待同步数量 0 与仅本机保存说明', (tester) async {
    await pumpHome(tester, now: now, store: FakeExpenseRepository());

    expect(find.text('最后同步时间'), findsOneWidget);
    expect(find.text('尚未同步'), findsOneWidget);
    expect(find.text('待同步数量'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('pending-count'))).data,
      '0',
    );
    expect(find.text('数据仅保存在本机，尚未开启云端同步'), findsOneWidget);
    expect(find.textContaining('已同步'), findsNothing);
  });

  testWidgets('保存费用后待同步数量加 1 且费用行显示待同步', (tester) async {
    await pumpHome(tester, now: now, store: FakeExpenseRepository());

    await openFormAndFill(tester, description: '进货', amount: '12.50');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('pending-count'))).data,
      '1',
    );
    expect(find.text('待同步'), findsOneWidget);
    expect(find.textContaining('已同步'), findsNothing);

    await flushSnackBar(tester);
  });

  testWidgets('待同步数量等于本机全部记录数，每条费用行都标记待同步', (tester) async {
    await pumpHome(
      tester,
      now: now,
      store: FakeExpenseRepository(
        records: [
          record(
            id: 'a',
            description: '进货',
            amountInCents: 1250,
            occurredAt: DateTime(2026, 12, 15, 9),
          ),
          record(
            id: 'b',
            description: '水电',
            amountInCents: 30000,
            occurredAt: DateTime(2026, 12, 14, 9),
          ),
        ],
      ),
    );

    expect(
      tester.widget<Text>(find.byKey(const Key('pending-count'))).data,
      '2',
    );
    expect(find.text('待同步'), findsNWidgets(2));
    expect(find.textContaining('已同步'), findsNothing);
  });

  testWidgets('宽窗口内容居中且最大宽度为 480', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpHome(tester, now: now, store: FakeExpenseRepository());

    final rect = tester.getRect(find.byKey(const Key('home-content')));
    expect(rect.width, 480);
    expect(rect.center.dx, 600);
    expect(rect.left, 360);
    expect(rect.right, 840);
  });

  testWidgets('窄窗口无横向溢出且 100 字说明正常布局', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final longDescription = '费用说明' * 25;
    expect(longDescription.length, 100);
    await pumpHome(
      tester,
      now: now,
      store: FakeExpenseRepository(
        records: [
          record(
            id: 'a',
            description: longDescription,
            amountInCents: 99999999,
            occurredAt: DateTime(2026, 12, 15, 9),
          ),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    final rect = tester.getRect(find.byKey(const Key('home-content')));
    expect(rect.width, 320);

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('费用说明'), findsOneWidget);
  });
}

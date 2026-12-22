import 'package:expense_book/expense_form.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('费用表单草稿', () {
    test('初始为空', () {
      final draft = ExpenseFormDraft();

      expect(draft.description, isEmpty);
      expect(draft.amount, isEmpty);
    });

    test('输入更新字段', () {
      final draft = ExpenseFormDraft()
        ..updateDescription('进货')
        ..updateAmount('12.50');

      expect(draft.description, '进货');
      expect(draft.amount, '12.50');
    });

    test('重置后清空', () {
      final draft = ExpenseFormDraft()
        ..updateDescription('进货')
        ..updateAmount('12.50');

      draft.reset();

      expect(draft.description, isEmpty);
      expect(draft.amount, isEmpty);
    });
  });
}

import 'package:expense_book/viewmodels/expense_form_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExpenseFormViewModel', () {
    test('初始为空且无错误', () {
      final viewModel = ExpenseFormViewModel();

      expect(viewModel.description, isEmpty);
      expect(viewModel.amount, isEmpty);
      expect(viewModel.descriptionError, isNull);
      expect(viewModel.amountError, isNull);
    });

    test('输入更新字段', () {
      final viewModel = ExpenseFormViewModel()
        ..updateDescription('进货')
        ..updateAmount('12.50');

      expect(viewModel.description, '进货');
      expect(viewModel.amount, '12.50');
    });

    test('校验失败返回 null 且字段错误正确', () {
      final viewModel = ExpenseFormViewModel()
        ..updateDescription(' \n\t ')
        ..updateAmount('0');

      expect(viewModel.validateAndSubmit(), isNull);
      expect(viewModel.descriptionError, '请输入费用说明');
      expect(viewModel.amountError, '金额必须大于 0');
    });

    test('费用说明超过 100 字提示超长', () {
      final viewModel = ExpenseFormViewModel()
        ..updateDescription('a' * 101)
        ..updateAmount('12');

      expect(viewModel.validateAndSubmit(), isNull);
      expect(viewModel.descriptionError, '说明不能超过100字');
      expect(viewModel.amountError, isNull);
    });

    test('金额各类非法输入返回对应错误', () {
      final cases = [
        ('abc', '请输入有效的金额'),
        ('-5', '金额必须大于 0'),
        ('12.345', '金额最多保留两位小数'),
        ('1000000', '金额不能超过 999999.99 元'),
      ];

      for (final (amount, message) in cases) {
        final viewModel = ExpenseFormViewModel()
          ..updateDescription('进货')
          ..updateAmount(amount);

        expect(viewModel.validateAndSubmit(), isNull, reason: amount);
        expect(viewModel.amountError, message, reason: amount);
        expect(viewModel.descriptionError, isNull, reason: amount);
      }
    });

    test('修改字段后只清除该字段的错误', () {
      final viewModel = ExpenseFormViewModel()..updateAmount('0');
      expect(viewModel.validateAndSubmit(), isNull);
      expect(viewModel.descriptionError, '请输入费用说明');
      expect(viewModel.amountError, '金额必须大于 0');

      viewModel.updateDescription('进货');
      expect(viewModel.descriptionError, isNull);
      expect(viewModel.amountError, '金额必须大于 0');

      viewModel.updateAmount('12');
      expect(viewModel.amountError, isNull);
    });

    test('合法提交返回去首尾空白后的说明与金额分', () {
      final viewModel = ExpenseFormViewModel()
        ..updateDescription('  进货\n\t')
        ..updateAmount('12.50');

      final submission = viewModel.validateAndSubmit();

      expect(submission, isNotNull);
      expect(submission!.description, '进货');
      expect(submission.amountInCents, 1250);
      expect(viewModel.descriptionError, isNull);
      expect(viewModel.amountError, isNull);
    });
  });
}

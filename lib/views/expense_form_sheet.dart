import 'package:material_ui/material_ui.dart';

import '../viewmodels/expense_form_view_model.dart';

class ExpenseFormSheet extends StatefulWidget {
  const ExpenseFormSheet({super.key});

  @override
  State<ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<ExpenseFormSheet> {
  final ExpenseFormViewModel _viewModel = ExpenseFormViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _save() {
    final submission = _viewModel.validateAndSubmit();
    if (submission != null) {
      Navigator.of(context).pop(submission);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('记一笔', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(
                key: const Key('description-field'),
                decoration: InputDecoration(
                  labelText: '费用说明',
                  errorText: _viewModel.descriptionError,
                ),
                onChanged: _viewModel.updateDescription,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('amount-field'),
                decoration: InputDecoration(
                  labelText: '金额',
                  prefixText: '¥',
                  errorText: _viewModel.amountError,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: _viewModel.updateAmount,
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('保存')),
            ],
          ),
        );
      },
    );
  }
}

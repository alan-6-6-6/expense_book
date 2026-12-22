import 'package:material_ui/material_ui.dart';

import 'expense_form.dart';
import 'expense_rules.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.records = const [], this.now});

  final List<ExpenseRecord> records;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '门店费用簿',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: HomePage(records: records, now: now),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.records = const [], this.now});

  final List<ExpenseRecord> records;
  final DateTime? now;

  Future<void> _openExpenseForm(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ExpenseFormSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = now ?? DateTime.now();
    final total = monthlyTotalInCents(records, current);
    final overBudget = isOverBudget(total);

    return Scaffold(
      appBar: AppBar(title: const Text('门店费用簿')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _SummaryItem(
                          label: '本月总额',
                          value: formatYuan(total),
                          valueColor: overBudget ? Colors.red : null,
                        ),
                      ),
                      Expanded(
                        child: _SummaryItem(
                          label: '备用金',
                          value: formatYuan(monthlyBudgetInCents),
                        ),
                      ),
                    ],
                  ),
                  if (overBudget) ...[
                    const SizedBox(height: 8),
                    Text(
                      '已超出备用金 ${formatYuan(overageInCents(total))}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (records.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('还没有费用，点下方按钮记一笔'),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openExpenseForm(context),
                  icon: const Icon(Icons.add),
                  label: const Text('记一笔'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExpenseFormSheet extends StatefulWidget {
  const ExpenseFormSheet({super.key});

  @override
  State<ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<ExpenseFormSheet> {
  final ExpenseFormDraft _draft = ExpenseFormDraft();
  String? _descriptionError;
  String? _amountError;

  void _onDescriptionChanged(String value) {
    _draft.updateDescription(value);
    if (_descriptionError != null) {
      setState(() => _descriptionError = null);
    }
  }

  void _onAmountChanged(String value) {
    _draft.updateAmount(value);
    if (_amountError != null) {
      setState(() => _amountError = null);
    }
  }

  void _save() {
    final descriptionError = validateDescription(_draft.description);
    final amountError = validateAmount(_draft.amount);
    setState(() {
      _descriptionError = descriptionError;
      _amountError = amountError;
    });
    if (descriptionError != null || amountError != null) {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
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
              errorText: _descriptionError,
            ),
            onChanged: _onDescriptionChanged,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('amount-field'),
            decoration: InputDecoration(
              labelText: '金额',
              prefixText: '¥',
              errorText: _amountError,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _onAmountChanged,
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(color: valueColor),
        ),
      ],
    );
  }
}

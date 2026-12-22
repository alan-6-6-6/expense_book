import 'package:material_ui/material_ui.dart';

import 'expense_form.dart';
import 'expense_rules.dart';
import 'expense_store.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.store, this.now, this.clock});

  final ExpenseStore? store;
  final DateTime? now;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '门店费用簿',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: HomePage(store: store, now: now, clock: clock),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.store, this.now, this.clock});

  final ExpenseStore? store;
  final DateTime? now;
  final DateTime Function()? clock;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final ExpenseStore _store;
  List<ExpenseRecord> _records = const [];
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? const SharedPreferencesExpenseStore();
    _loadRecords();
  }

  DateTime get _currentTime =>
      widget.now ?? widget.clock?.call() ?? DateTime.now();

  Future<void> _loadRecords() async {
    final result = await _store.load();
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = false;
      _loadFailed = result.isCorrupted;
      _records = result.isCorrupted
          ? const []
          : sortExpenseRecords(result.records);
    });
  }

  Future<void> _openExpenseForm() async {
    final submission = await showModalBottomSheet<ExpenseFormSubmission>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: maxContentWidth),
      builder: (_) => const ExpenseFormSheet(),
    );
    if (submission == null || !mounted) {
      return;
    }
    final occurredAt = _currentTime;
    final record = ExpenseRecord(
      id: '${occurredAt.microsecondsSinceEpoch}-${_records.length}',
      description: submission.description,
      amountInCents: submission.amountInCents,
      occurredAt: occurredAt,
    );
    final updated = sortExpenseRecords([..._records, record]);
    await _store.save(updated);
    if (!mounted) {
      return;
    }
    setState(() => _records = updated);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已保存在本机')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = _currentTime;
    final total = monthlyTotalInCents(_records, current);
    final overBudget = isOverBudget(total);

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_loadFailed) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('费用记录读取失败，数据可能已损坏。为避免覆盖原始数据，暂不能修改记录。'),
        ),
      );
    } else {
      body = Column(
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
                        valueKey: const Key('monthly-total'),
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
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: _SummaryItem(label: '最后同步时间', value: '尚未同步'),
                    ),
                    Expanded(
                      child: _SummaryItem(
                        label: '待同步数量',
                        value: pendingSyncCount(_records).toString(),
                        valueKey: const Key('pending-count'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('数据仅保存在本机，尚未开启云端同步', style: theme.textTheme.bodySmall),
                const SizedBox(height: 24),
                if (_records.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('还没有费用，点下方按钮记一笔'),
                    ),
                  )
                else ...[
                  Text('最近费用', style: theme.textTheme.titleMedium),
                  for (final record in _records)
                    _ExpenseRow(record: record, now: current),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _openExpenseForm,
                icon: const Icon(Icons.add),
                label: const Text('记一笔'),
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('门店费用簿')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            key: const Key('home-content'),
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: body,
          ),
        ),
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.record, required this.now});

  final ExpenseRecord record;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(record.description),
      subtitle: Wrap(
        spacing: 8,
        children: [
          Text(formatOccurredAt(record.occurredAt, now)),
          const Text(
            '待同步',
            style: TextStyle(fontSize: 12, color: Colors.orange),
          ),
        ],
      ),
      trailing: Text(formatYuan(record.amountInCents)),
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
    final amountInCents = parseAmountToCents(_draft.amount);
    if (amountInCents == null) {
      return;
    }
    Navigator.of(context).pop(
      ExpenseFormSubmission(
        description: normalizeDescription(_draft.description),
        amountInCents: amountInCents,
      ),
    );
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
    this.valueKey,
    this.valueColor,
  });

  final String label;
  final String value;
  final Key? valueKey;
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
          key: valueKey,
          style: theme.textTheme.headlineSmall?.copyWith(color: valueColor),
        ),
      ],
    );
  }
}

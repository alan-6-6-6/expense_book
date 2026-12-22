import 'package:material_ui/material_ui.dart';

import '../domain/expense_rules.dart';
import '../viewmodels/home_view_model.dart';
import 'expense_form_sheet.dart';
import 'widgets/expense_row.dart';
import 'widgets/summary_item.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.load();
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
    await widget.viewModel.addExpense(submission);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已保存在本机')));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final viewModel = widget.viewModel;

        Widget body;
        if (viewModel.isLoading) {
          body = const Center(child: CircularProgressIndicator());
        } else if (viewModel.loadFailed) {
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
                          child: SummaryItem(
                            label: '本月总额',
                            value: viewModel.monthlyTotalText,
                            valueKey: const Key('monthly-total'),
                            valueColor: viewModel.overBudget
                                ? Colors.red
                                : null,
                          ),
                        ),
                        Expanded(
                          child: SummaryItem(
                            label: '备用金',
                            value: viewModel.budgetText,
                          ),
                        ),
                      ],
                    ),
                    if (viewModel.overBudget) ...[
                      const SizedBox(height: 8),
                      Text(
                        '已超出备用金 ${viewModel.overageText}',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: SummaryItem(label: '最后同步时间', value: '尚未同步'),
                        ),
                        Expanded(
                          child: SummaryItem(
                            label: '待同步数量',
                            value: viewModel.pendingCount.toString(),
                            valueKey: const Key('pending-count'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('数据仅保存在本机，尚未开启云端同步', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 24),
                    if (viewModel.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text('还没有费用，点下方按钮记一笔'),
                        ),
                      )
                    else ...[
                      Text('最近费用', style: theme.textTheme.titleMedium),
                      for (final record in viewModel.records)
                        ExpenseRow(record: record, now: viewModel.currentTime),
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
      },
    );
  }
}

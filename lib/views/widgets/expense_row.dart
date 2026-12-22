import 'package:material_ui/material_ui.dart';

import '../../domain/expense_rules.dart';

class ExpenseRow extends StatelessWidget {
  const ExpenseRow({super.key, required this.record, required this.now});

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

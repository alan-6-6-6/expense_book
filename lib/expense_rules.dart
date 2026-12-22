const int monthlyBudgetInCents = 300000;

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.description,
    required this.amountInCents,
    required this.occurredAt,
  });

  final String id;
  final String description;
  final int amountInCents;
  final DateTime occurredAt;
}

int monthlyTotalInCents(Iterable<ExpenseRecord> records, DateTime now) {
  final monthStart = DateTime(now.year, now.month, 1);
  final nextMonthStart = DateTime(now.year, now.month + 1, 1);
  var total = 0;
  for (final record in records) {
    final occurredAt = record.occurredAt;
    if (!occurredAt.isBefore(monthStart) &&
        occurredAt.isBefore(nextMonthStart)) {
      total += record.amountInCents;
    }
  }
  return total;
}

bool isOverBudget(int totalInCents) => totalInCents > monthlyBudgetInCents;

int overageInCents(int totalInCents) {
  final overage = totalInCents - monthlyBudgetInCents;
  return overage > 0 ? overage : 0;
}

String formatYuan(int cents) {
  final negative = cents < 0;
  final absolute = cents.abs();
  final yuan = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final yuanText = yuan.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return '${negative ? '-' : ''}¥$yuanText.$fraction';
}

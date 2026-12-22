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

const int maxDescriptionLength = 100;
const int maxAmountInCents = 99999999;

const String descriptionRequiredMessage = '请输入费用说明';
const String descriptionTooLongMessage = '说明不能超过100字';
const String amountInvalidMessage = '请输入有效的金额';
const String amountMustBePositiveMessage = '金额必须大于 0';
const String amountTooManyDecimalsMessage = '金额最多保留两位小数';
const String amountOverLimitMessage = '金额不能超过 999999.99 元';

String normalizeDescription(String raw) => raw.trim();

String? validateDescription(String raw) {
  final normalized = normalizeDescription(raw);
  if (normalized.isEmpty) {
    return descriptionRequiredMessage;
  }
  if (normalized.runes.length > maxDescriptionLength) {
    return descriptionTooLongMessage;
  }
  return null;
}

int? parseAmountToCents(String raw) {
  final text = raw.trim();
  final match = RegExp(r'^(-?)(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) {
    return null;
  }
  final yuan = int.tryParse(match.group(2)!);
  if (yuan == null) {
    return null;
  }
  final fraction = int.parse((match.group(3) ?? '').padRight(2, '0'));
  final cents = yuan * 100 + fraction;
  return match.group(1) == '-' ? -cents : cents;
}

String? validateAmount(String raw) {
  final text = raw.trim();
  if (text.isEmpty || !RegExp(r'^-?\d+(\.\d+)?$').hasMatch(text)) {
    return amountInvalidMessage;
  }
  final dot = text.indexOf('.');
  if (dot >= 0 && text.length - dot - 1 > 2) {
    return amountTooManyDecimalsMessage;
  }
  final unsigned = text.startsWith('-') ? text.substring(1) : text;
  final integerPart = unsigned.split('.').first;
  if (integerPart.length > 9) {
    return amountOverLimitMessage;
  }
  final cents = parseAmountToCents(text);
  if (cents == null) {
    return amountInvalidMessage;
  }
  if (cents <= 0) {
    return amountMustBePositiveMessage;
  }
  if (cents > maxAmountInCents) {
    return amountOverLimitMessage;
  }
  return null;
}

List<ExpenseRecord> sortExpenseRecords(Iterable<ExpenseRecord> records) {
  final indexed = List.generate(
    records.length,
    (index) => (record: records.elementAt(index), index: index),
  );
  indexed.sort((a, b) {
    final byTime = b.record.occurredAt.compareTo(a.record.occurredAt);
    if (byTime != 0) {
      return byTime;
    }
    return b.index.compareTo(a.index);
  });
  return [for (final item in indexed) item.record];
}

String formatOccurredAt(DateTime occurredAt, DateTime now) {
  final sameDay =
      occurredAt.year == now.year &&
      occurredAt.month == now.month &&
      occurredAt.day == now.day;
  final hour = occurredAt.hour.toString().padLeft(2, '0');
  final minute = occurredAt.minute.toString().padLeft(2, '0');
  if (sameDay) {
    return '今天 $hour:$minute';
  }
  final month = occurredAt.month.toString().padLeft(2, '0');
  final day = occurredAt.day.toString().padLeft(2, '0');
  return '$month-$day $hour:$minute';
}

int pendingSyncCount(Iterable<ExpenseRecord> records) => records.length;

const double maxContentWidth = 480;

double contentWidthFor(double availableWidth) =>
    availableWidth > maxContentWidth ? maxContentWidth : availableWidth;

class ExpenseFormSubmission {
  const ExpenseFormSubmission({
    required this.description,
    required this.amountInCents,
  });

  final String description;
  final int amountInCents;
}

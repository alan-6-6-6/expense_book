import 'package:flutter/foundation.dart';

import '../domain/expense_rules.dart';
import '../repositories/expense_repository.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required this.repository, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ExpenseRepository repository;
  final DateTime Function() _clock;

  List<ExpenseRecord> _records = const [];
  bool _loading = true;
  bool _loadFailed = false;

  List<ExpenseRecord> get records => _records;
  bool get isLoading => _loading;
  bool get loadFailed => _loadFailed;
  bool get isEmpty => _records.isEmpty;
  DateTime get currentTime => _clock();

  int get monthlyTotalCents => monthlyTotalInCents(_records, currentTime);
  bool get overBudget => isOverBudget(monthlyTotalCents);
  String get monthlyTotalText => formatYuan(monthlyTotalCents);
  String get budgetText => formatYuan(monthlyBudgetInCents);
  String get overageText => formatYuan(overageInCents(monthlyTotalCents));
  int get pendingCount => pendingSyncCount(_records);

  Future<void> load() async {
    final result = await repository.loadRecords();
    _loading = false;
    _loadFailed = result.isCorrupted;
    _records = result.isCorrupted
        ? const []
        : sortExpenseRecords(result.records);
    notifyListeners();
  }

  Future<void> addExpense(ExpenseFormSubmission submission) async {
    final occurredAt = currentTime;
    final record = ExpenseRecord(
      id: '${occurredAt.microsecondsSinceEpoch}-${_records.length}',
      description: submission.description,
      amountInCents: submission.amountInCents,
      occurredAt: occurredAt,
    );
    final updated = sortExpenseRecords([..._records, record]);
    await repository.saveRecords(updated);
    _records = updated;
    notifyListeners();
  }
}

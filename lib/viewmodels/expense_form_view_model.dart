import 'package:flutter/foundation.dart';

import '../domain/expense_rules.dart';

class ExpenseFormViewModel extends ChangeNotifier {
  String _description = '';
  String _amount = '';
  String? _descriptionError;
  String? _amountError;

  String get description => _description;
  String get amount => _amount;
  String? get descriptionError => _descriptionError;
  String? get amountError => _amountError;

  void updateDescription(String value) {
    _description = value;
    _descriptionError = null;
    notifyListeners();
  }

  void updateAmount(String value) {
    _amount = value;
    _amountError = null;
    notifyListeners();
  }

  ExpenseFormSubmission? validateAndSubmit() {
    final descriptionError = validateDescription(_description);
    final amountError = validateAmount(_amount);
    _descriptionError = descriptionError;
    _amountError = amountError;
    notifyListeners();
    if (descriptionError != null || amountError != null) {
      return null;
    }
    final amountInCents = parseAmountToCents(_amount);
    if (amountInCents == null) {
      return null;
    }
    return ExpenseFormSubmission(
      description: normalizeDescription(_description),
      amountInCents: amountInCents,
    );
  }
}

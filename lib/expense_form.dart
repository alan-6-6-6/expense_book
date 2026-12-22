class ExpenseFormDraft {
  String description = '';
  String amount = '';

  void updateDescription(String value) {
    description = value;
  }

  void updateAmount(String value) {
    amount = value;
  }

  void reset() {
    description = '';
    amount = '';
  }
}

class ExpenseFormSubmission {
  const ExpenseFormSubmission({
    required this.description,
    required this.amountInCents,
  });

  final String description;
  final int amountInCents;
}

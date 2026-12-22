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

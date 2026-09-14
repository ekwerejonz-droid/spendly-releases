enum ExpenseCategoryId {
  food,
  transport,
  shopping,
  bills,
  health,
  entertainment,
  travel,
  education,
  giving,
  debt,
  other,
}

extension ExpenseCategoryIdX on ExpenseCategoryId {
  String get key => switch (this) {
        ExpenseCategoryId.food => 'food',
        ExpenseCategoryId.transport => 'transport',
        ExpenseCategoryId.shopping => 'shopping',
        ExpenseCategoryId.bills => 'bills',
        ExpenseCategoryId.health => 'health',
        ExpenseCategoryId.entertainment => 'entertainment',
        ExpenseCategoryId.travel => 'travel',
        ExpenseCategoryId.education => 'education',
        ExpenseCategoryId.giving => 'giving',
        ExpenseCategoryId.debt => 'debt',
        ExpenseCategoryId.other => 'other',
      };

  static ExpenseCategoryId fromKey(String value) {
    return switch (value) {
      'food' => ExpenseCategoryId.food,
      'transport' => ExpenseCategoryId.transport,
      'shopping' => ExpenseCategoryId.shopping,
      'bills' => ExpenseCategoryId.bills,
      'health' => ExpenseCategoryId.health,
      'entertainment' => ExpenseCategoryId.entertainment,
      'travel' => ExpenseCategoryId.travel,
      'education' => ExpenseCategoryId.education,
      'giving' => ExpenseCategoryId.giving,
      'debt' => ExpenseCategoryId.debt,
      'other' => ExpenseCategoryId.other,
      _ => ExpenseCategoryId.other,
    };
  }
}

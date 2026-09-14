import '../../models/monthly_budget.dart';

abstract interface class IMonthlyBudgetRepository {
  /// Watches the monthly budget for [year]/[month] in real time.
  ///
  /// Emits `null` when no budget document exists for that month.
  Stream<MonthlyBudget?> watchMonthBudget(
    String userId,
    int year,
    int month,
  );

  /// One-shot fetch of the monthly budget for [year]/[month].
  ///
  /// Returns `null` when no document exists.
  Future<MonthlyBudget?> getMonthBudget(String userId, int year, int month);

  /// Creates or replaces the monthly budget document for its month/year.
  Future<void> setMonthBudget(MonthlyBudget budget);

  /// Removes the budget document for [year]/[month], if present.
  Future<void> deleteMonthBudget(String userId, int year, int month);
}

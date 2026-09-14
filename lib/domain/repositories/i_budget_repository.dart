import '../../models/budget.dart';
import '../../models/expense_category.dart';

abstract class IBudgetRepository {
  Stream<List<Budget>> watchBudgets(String userId);
  Future<List<Budget>> getBudgets(String userId);
  Future<Budget?> getBudget(String userId, ExpenseCategoryId categoryId);
  Future<void> setBudget(Budget budget);
  Future<void> deleteBudget(String userId, ExpenseCategoryId categoryId);
}

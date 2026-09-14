import '../../models/expense.dart';
import '../../models/expense_category.dart';

abstract class IExpenseRepository {
  Stream<List<Expense>> watchExpenses(String userId);
  Future<List<Expense>> getExpenses(String userId);
  Future<List<Expense>> getExpensesByMonth(String userId, int month, int year);
  Future<List<Expense>> getExpensesByCategory(String userId, ExpenseCategoryId categoryId);
  Future<void> addExpense(Expense expense);
  Future<void> updateExpense(Expense expense);
  Future<void> deleteExpense(String userId, String expenseId);
}

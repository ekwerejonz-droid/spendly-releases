import '../../models/recurring_expense.dart';

abstract class IRecurringExpenseRepository {
  Future<List<RecurringExpense>> getRecurringExpenses(String userId);
  Stream<List<RecurringExpense>> watchRecurringExpenses(String userId);
  Future<void> addRecurringExpense(RecurringExpense recurringExpense);
  Future<void> updateRecurringExpense(RecurringExpense recurringExpense);
  Future<void> deleteRecurringExpense(String userId, String id);
}

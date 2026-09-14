import 'package:flutter/material.dart';
import '../../../domain/repositories/i_budget_repository.dart';
import '../../../domain/repositories/i_expense_repository.dart';
import '../../../models/budget.dart';
import '../../../models/expense.dart';
import '../../../models/expense_category.dart';

/// Converts [amount] out of its stored [from] currency into the display
/// currency. Signature matches `CurrencyViewModel.convert`.
typedef BudgetAmountConverter = double Function(
  double amount, {
  required String from,
});

class BudgetViewModel extends ChangeNotifier {
  final IBudgetRepository _budgetRepository;
  final IExpenseRepository _expenseRepository;
  final String _userId;

  BudgetViewModel({
    required IBudgetRepository budgetRepository,
    required IExpenseRepository expenseRepository,
    required String userId,
  })  : _budgetRepository = budgetRepository,
        _expenseRepository = expenseRepository,
        _userId = userId {
    // Only load data if userId is non-empty. The proxy provider's
    // update callback will trigger this when auth state changes and a valid
    // uid becomes available.
    if (_userId.isNotEmpty) {
      _loadData();
    }
  }

  List<Budget> _budgets = [];
  List<Expense> _expenses = [];
  bool _isLoading = false;
  String? _error;

  List<Budget> get budgets => _budgets;
  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void _loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final budgetsFuture = _budgetRepository.watchBudgets(_userId);
      final expensesFuture = _expenseRepository.getExpenses(_userId);

      budgetsFuture.listen((budgets) {
        _budgets = budgets;
        notifyListeners();
      });

      _expenses = await expensesFuture;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load data: $e';
      notifyListeners();
    } finally {
      _isLoading = false;
    }
  }

  double getCategorySpending(ExpenseCategoryId category) {
    final now = DateTime.now();
    return _expenses
        .where((expense) =>
            expense.categoryId == category &&
            expense.date.month == now.month &&
            expense.date.year == now.year)
        .fold(0.0, (sum, expense) => sum + expense.amount);
  }

  /// This month's spending for [category] with each expense converted out of
  /// its own stored currency into the display currency via [convert] before
  /// summing — so amounts in mixed currencies aggregate correctly.
  double getCategorySpendingConverted(
    ExpenseCategoryId category,
    BudgetAmountConverter convert,
  ) {
    final now = DateTime.now();
    return _expenses
        .where((expense) =>
            expense.categoryId == category &&
            expense.date.month == now.month &&
            expense.date.year == now.year)
        .fold(
          0.0,
          (sum, expense) =>
              sum + convert(expense.amount, from: expense.currencyCode),
        );
  }

  double? getCategoryBudget(ExpenseCategoryId category) {
    final budget = _budgets.firstWhere(
      (b) => b.categoryId == category,
      orElse: () => Budget(
        userId: _userId,
        categoryId: category,
        monthlyAmount: 0,
        updatedAt: DateTime.now(),
      ),
    );
    return budget.monthlyAmount > 0 ? budget.monthlyAmount : null;
  }

  double getBudgetProgress(ExpenseCategoryId category) {
    final budget = getCategoryBudget(category);
    if (budget == null || budget == 0) return 0;

    final spent = getCategorySpending(category);
    return (spent / budget * 100).clamp(0, 100).toDouble();
  }

  bool isOverBudget(ExpenseCategoryId category) {
    final budget = getCategoryBudget(category);
    if (budget == null) return false;

    final spent = getCategorySpending(category);
    return spent > budget;
  }

  String getOverBudgetMessage(ExpenseCategoryId category) {
    final budget = getCategoryBudget(category);
    if (budget == null) return '';

    final spent = getCategorySpending(category);
    final remaining = spent - budget;
    return 'You have exceeded your budget by \$${remaining.toStringAsFixed(2)}';
  }

  Future<bool> setBudget(ExpenseCategoryId category, double amount) async {
    try {
      final budget = Budget(
        userId: _userId,
        categoryId: category,
        monthlyAmount: amount,
        updatedAt: DateTime.now(),
      );

      await _budgetRepository.setBudget(budget);
      _loadData();
      return true;
    } catch (e) {
      _error = 'Failed to set budget: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> removeBudget(ExpenseCategoryId category) async {
    try {
      await _budgetRepository.deleteBudget(_userId, category);
      _loadData();
    } catch (e) {
      _error = 'Failed to remove budget: $e';
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

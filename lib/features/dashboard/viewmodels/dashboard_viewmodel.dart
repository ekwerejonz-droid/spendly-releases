import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/repositories/i_budget_repository.dart';
import '../../../domain/repositories/i_expense_repository.dart';
import '../../../models/budget.dart';
import '../../../models/expense.dart';
import '../../../models/expense_category.dart';

/// Converts [amount] in [fromCurrency] to the display currency.
/// Returns the original amount unchanged when conversion is unavailable.
typedef AmountConverter = double Function(double amount, String fromCurrency);

class DashboardViewModel extends ChangeNotifier {
  final IExpenseRepository _expenseRepository;
  final IBudgetRepository _budgetRepository;

  /// Null when no user is signed in. Stream subscriptions are not opened while
  /// null, avoiding an empty-string Firestore path error.
  final String? _userId;

  /// Converts an expense amount from its stored currency into the display
  /// currency. Injected from [CurrencyViewModel] so the dashboard always
  /// reflects the user's chosen currency without depending on the UI layer.
  final AmountConverter _convert;

  StreamSubscription<List<Expense>>? _expenseSubscription;
  StreamSubscription<List<Budget>>? _budgetSubscription;

  List<Expense> _expenses = [];
  List<Budget> _budgets = [];
  double _monthlySpend = 0;
  double _previousMonthSpend = 0;
  bool _isLoading = false;
  String? _error;

  DashboardViewModel({
    required IExpenseRepository expenseRepository,
    required IBudgetRepository budgetRepository,
    required String? userId,
    required AmountConverter convert,
  }) : _expenseRepository = expenseRepository,
       _budgetRepository = budgetRepository,
       _userId = userId,
       _convert = convert {
    // Start listening immediately if we have a userId. On web reload, Firebase
    // auth is restored before ViewModels are created, so userId is available
    // from the start and we must initialize synchronously.
    if (_userId?.isNotEmpty ?? false) {
      _listen();
    }
  }

  List<Expense> get expenses => _expenses;
  List<Budget> get budgets => _budgets;
  double get monthlySpend => _monthlySpend;
  double get previousMonthSpend => _previousMonthSpend;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Whether the user has logged at least one expense dated today.
  ///
  /// Drives the daily reminder banner: when this is false the user is nudged to
  /// log something. Compares calendar day/month/year rather than a duration so
  /// an expense logged at 00:05 still counts as "today".
  bool get hasExpenseToday {
    final now = DateTime.now();
    return _expenses.any(
      (e) =>
          e.date.year == now.year &&
          e.date.month == now.month &&
          e.date.day == now.day,
    );
  }

  /// Total budgeted across all categories minus what has been spent this month,
  /// both in the display currency.
  double get remainingBudget {
    final totalBudget = _budgets.fold(0.0, (sum, b) => sum + b.monthlyAmount);
    return totalBudget - _monthlySpend;
  }

  void _listen() {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    _isLoading = true;
    notifyListeners();

    _expenseSubscription?.cancel();
    _budgetSubscription?.cancel();

    _expenseSubscription = _expenseRepository
        .watchExpenses(uid)
        .listen(
          (expenses) {
            _expenses = expenses;
            _recalculate();
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (Object e) {
            _error = 'Failed to sync expenses: $e';
            _isLoading = false;
            notifyListeners();
          },
        );

    _budgetSubscription = _budgetRepository
        .watchBudgets(uid)
        .listen(
          (budgets) {
            _budgets = budgets;
            _recalculate();
            notifyListeners();
          },
          onError: (_) {
            // Budget errors are non-fatal; the dashboard still shows expenses.
          },
        );
  }

  /// Explicitly trigger data load. Called by the auth gate after confirming
  /// auth state to ensure data loads on every app start, including hard web reloads
  /// where ViewModels might be created before streams are ready.
  Future<void> ensureDataLoaded() async {
    if (!(_userId?.isNotEmpty ?? false)) {
      _expenses = [];
      _budgets = [];
      _recalculate();
      notifyListeners();
      return;
    }
    // If not already listening, start now
    if (_expenseSubscription == null) {
      _listen();
    }
    // Force a recalculation to ensure UI updates with current data
    _recalculate();
    notifyListeners();
  }

  void _recalculate() {
    final now = DateTime.now();
    final prevMonth = now.month == 1 ? 12 : now.month - 1;
    final prevYear = now.month == 1 ? now.year - 1 : now.year;

    // Each expense may be stored in a different currency. Convert every amount
    // into the user's display currency before summing so that mixed-currency
    // expenses produce a coherent total.
    double sumConverted(Iterable<Expense> subset) {
      return subset.fold(0.0, (sum, e) {
        final converted = _convert(e.amount, e.currencyCode);
        return sum + converted;
      });
    }

    final thisMonth = _expenses.where(
      (e) => e.date.month == now.month && e.date.year == now.year,
    );
    final prevMonthExpenses = _expenses.where(
      (e) => e.date.month == prevMonth && e.date.year == prevYear,
    );

    _monthlySpend = sumConverted(thisMonth);
    _previousMonthSpend = sumConverted(prevMonthExpenses);
  }

  /// Spending totals for the last 7 days, oldest first, in display currency.
  List<({DateTime date, String label, double amount})> weeklyTrend() {
    final now = DateTime.now();
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final amount = _expenses
          .where(
            (e) =>
                e.date.year == date.year &&
                e.date.month == date.month &&
                e.date.day == date.day,
          )
          .fold(0.0, (sum, e) => sum + _convert(e.amount, e.currencyCode));

      return (date: date, label: dayLabels[date.weekday - 1], amount: amount);
    });
  }

  /// This month's spend per category, largest first, in display currency.
  List<({ExpenseCategoryId category, double amount, double percentage})>
  categoryBreakdown() {
    final now = DateTime.now();
    final monthExpenses = _expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .toList();

    if (monthExpenses.isEmpty) return const [];

    final total = monthExpenses.fold(
      0.0,
      (sum, e) => sum + _convert(e.amount, e.currencyCode),
    );

    final breakdown =
        <({ExpenseCategoryId category, double amount, double percentage})>[];

    for (final category in ExpenseCategoryId.values) {
      final amount = monthExpenses
          .where((e) => e.categoryId == category)
          .fold(0.0, (sum, e) => sum + _convert(e.amount, e.currencyCode));

      if (amount > 0) {
        breakdown.add((
          category: category,
          amount: amount,
          percentage: total == 0 ? 0 : amount / total * 100,
        ));
      }
    }

    breakdown.sort((a, b) => b.amount.compareTo(a.amount));
    return breakdown;
  }

  /// The [count] most recent expenses (original amounts; [ExpenseItem] renders
  /// each expense in its own stored currency).
  List<Expense> recentExpenses({int count = 5}) {
    final sorted = List<Expense>.from(_expenses)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(count).toList();
  }

  @override
  void dispose() {
    _expenseSubscription?.cancel();
    _budgetSubscription?.cancel();
    super.dispose();
  }
}

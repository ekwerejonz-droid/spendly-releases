import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/budget_suggester.dart';
import '../../../domain/repositories/i_monthly_budget_repository.dart';
import '../../../models/expense.dart';
import '../../../models/expense_category.dart';
import '../../../models/monthly_budget.dart';

/// Converts [amount] in [fromCurrency] into the display currency.
typedef MonthlyBudgetConverter = double Function(
  double amount,
  String fromCurrency,
);

/// Current-month budget totals, live-updated from Firestore and expenses.
///
/// Budget amounts are persisted in the user's [baseCurrency] and converted
/// into the display currency at read time, matching per-category [Budget].
class MonthlyBudgetViewModel extends ChangeNotifier {
  MonthlyBudgetViewModel({
    required IMonthlyBudgetRepository repository,
  }) : _repository = repository;

  final IMonthlyBudgetRepository _repository;

  StreamSubscription<MonthlyBudget?>? _budgetSub;

  String _userId = '';
  String _baseCurrency = 'USD';
  MonthlyBudgetConverter _convert = (amount, _) => amount;
  List<Expense> _expenses = const [];

  MonthlyBudget? _budget;
  bool _isSaving = false;
  bool _isLoading = true;
  String? _error;

  MonthlyBudget? get budget => _budget;
  bool get hasBudget => _budget != null && _budget!.monthlyLimit > 0;
  bool get isSaving => _isSaving;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Monthly limit in the display currency.
  double get monthlyLimit {
    final raw = _budget?.monthlyLimit ?? 0;
    if (raw <= 0) return 0;
    return _convert(raw, _baseCurrency);
  }

  /// This month's spend in the display currency.
  double get totalSpent => _spentFor(_currentYear, _currentMonth);

  double get remaining => monthlyLimit - totalSpent;

  /// 0–100+; can exceed 100 when over budget so the UI can show overflow.
  double get percentageUsed {
    if (monthlyLimit <= 0) return 0;
    return (totalSpent / monthlyLimit) * 100;
  }

  bool get isOverBudget => hasBudget && totalSpent > monthlyLimit;

  int get _currentYear => DateTime.now().year;
  int get _currentMonth => DateTime.now().month;

  /// Called from a ProxyProvider `update` during build — no notifyListeners.
  void sync({
    required String userId,
    required String baseCurrency,
    required MonthlyBudgetConverter convert,
    required List<Expense> expenses,
  }) {
    final userChanged = userId != _userId;
    _userId = userId;
    _baseCurrency = baseCurrency;
    _convert = convert;
    _expenses = expenses;

    if (userChanged) {
      _resubscribe();
    }
  }

  void _resubscribe() {
    _budgetSub?.cancel();
    _budget = null;
    _isLoading = true;
    notifyListeners();
    if (_userId.isEmpty) return;

    _budgetSub = _repository
        .watchMonthBudget(_userId, _currentYear, _currentMonth)
        .listen(
          (budget) {
            _budget = budget;
            _isLoading = false;
            notifyListeners();
          },
          onError: (Object e) {
            AppLogger.error('Monthly budget stream failed', error: e);
            _error = 'Could not load your monthly budget.';
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  BudgetSuggestion? suggestion() {
    return BudgetSuggester(convert: _convert).analyzePastSpending(_expenses);
  }

  double spentFor(int year, int month) => _spentFor(year, month);

  Future<MonthlyBudget?> budgetFor(int year, int month) {
    if (_userId.isEmpty) return Future.value(null);
    if (year == _currentYear && month == _currentMonth) {
      return Future.value(_budget);
    }
    return _repository.getMonthBudget(_userId, year, month);
  }

  List<({ExpenseCategoryId category, double amount})> categorySpend({
    required int year,
    required int month,
  }) {
    final totals = <ExpenseCategoryId, double>{};
    for (final expense in _expenses) {
      if (expense.date.year != year || expense.date.month != month) continue;
      totals.update(
        expense.categoryId,
        (value) => value + _convert(expense.amount, expense.currencyCode),
        ifAbsent: () => _convert(expense.amount, expense.currencyCode),
      );
    }

    final rows = totals.entries
        .where((entry) => entry.value > 0)
        .map((entry) => (category: entry.key, amount: entry.value))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return rows;
  }

  /// Persists [displayAmount] (in the display currency) as a base-currency limit.
  ///
  /// [displayAmount] is normally an amount in the *display* currency and is
  /// converted back to the base currency for storage (see [_toBase]).
  ///
  /// During onboarding the user picks a currency and types a budget in that
  /// same currency in a single step — the chosen currency *becomes* the base
  /// currency, so the typed amount is already in the base unit. Crucially, the
  /// long-lived view model's [_baseCurrency] has not yet been re-synced to that
  /// new choice at save time (the ProxyProvider update runs on the next build
  /// frame), so running [_toBase] here would divide by a stale base→display
  /// rate and massively inflate the amount. Pass [amountIsInBaseCurrency] =
  /// true in that case to store the amount verbatim with no FX conversion.
  Future<bool> setBudget({
    required double displayAmount,
    required int year,
    required int month,
    required bool isAISuggested,
    bool amountIsInBaseCurrency = false,
  }) async {
    if (_userId.isEmpty) {
      AppLogger.error(
        'Refusing to save monthly budget: userId is empty (not signed in yet?)',
      );
      return false;
    }
    if (displayAmount <= 0) return false;

    try {
      _isSaving = true;
      _error = null;
      notifyListeners();

      final budget = MonthlyBudget(
        userId: _userId,
        monthlyLimit:
            amountIsInBaseCurrency ? displayAmount : _toBase(displayAmount),
        month: month,
        year: year,
        isAISuggested: isAISuggested,
        createdAt: DateTime.now(),
      );
      await _repository.setMonthBudget(budget);
      if (year == _currentYear && month == _currentMonth) {
        _budget = budget;
      }
      _isSaving = false;
      notifyListeners();
      return true;
    } on FirebaseException catch (e) {
      // Surface the Firestore error code/message (e.g. "permission-denied"
      // from a missing security rule) instead of a bare Exception toString.
      AppLogger.error(
        'Failed to save monthly budget at users/$_userId/monthly_budgets/'
        '${MonthlyBudget.docIdFor(year, month)} '
        '[${e.code}]: ${e.message}',
        error: e,
      );
      _isSaving = false;
      _error = 'Could not save your budget. Please try again.';
      notifyListeners();
      return false;
    } on Exception catch (e) {
      AppLogger.error('Failed to save monthly budget', error: e);
      _isSaving = false;
      _error = 'Could not save your budget. Please try again.';
      notifyListeners();
      return false;
    }
  }

  double _spentFor(int year, int month) {
    return _expenses
        .where((e) => e.date.year == year && e.date.month == month)
        .fold(0.0, (sum, e) => sum + _convert(e.amount, e.currencyCode));
  }

  /// Inverse of [_convert] from base → display, used when saving a typed amount.
  double _toBase(double displayAmount) {
    final oneBaseInDisplay = _convert(1, _baseCurrency);
    if (oneBaseInDisplay <= 0) return displayAmount;
    return displayAmount / oneBaseInDisplay;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _budgetSub?.cancel();
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/repositories/i_expense_repository.dart';
import '../../../models/expense.dart';
import '../../../models/expense_category.dart';

class ExpenseViewModel extends ChangeNotifier {
  final IExpenseRepository _expenseRepository;
  final String _userId;
  StreamSubscription<List<Expense>>? _subscription;

  ExpenseViewModel({
    required IExpenseRepository expenseRepository,
    required String userId,
  })  : _expenseRepository = expenseRepository,
        _userId = userId {
    // Only start listening if userId is non-empty. The proxy provider's
    // update callback will trigger this when auth state changes and a valid
    // uid becomes available.
    if (_userId.isNotEmpty) {
      _listen();
    }
  }

  List<Expense> _expenses = [];
  bool _isSaving = false;
  String? _error;

  // Draft state for the add/edit form.
  double _amount = 0;
  ExpenseCategoryId _category = ExpenseCategoryId.other;
  String _description = '';
  DateTime _date = DateTime.now();
  String _currencyCode = 'USD';
  String? _mood;
  String? _receiptUrl;
  String? _editingId;

  List<Expense> get expenses => _expenses;
  bool get isSaving => _isSaving;
  String? get error => _error;
  bool get isEditing => _editingId != null;

  double get amount => _amount;
  ExpenseCategoryId get category => _category;
  String get description => _description;
  DateTime get date => _date;
  String get currencyCode => _currencyCode;
  String? get mood => _mood;
  String? get receiptUrl => _receiptUrl;

  void _listen() {
    if (_userId.isEmpty) return;
    _subscription =
        _expenseRepository.watchExpenses(_userId).listen((expenses) {
      _expenses = expenses;
      notifyListeners();
    }, onError: (Object e) {
      _error = 'Failed to sync expenses: $e';
      notifyListeners();
    });
  }

  /// Ensures listener is active. Called after auth restoration to guarantee
  /// data loads on web reload when ViewModels are created with a valid userId.
  void ensureListening() {
    if (_userId.isEmpty) return;
    if (_subscription == null) {
      _listen();
    }
  }

  void setAmount(String value) {
    _amount = double.tryParse(value) ?? 0;
  }

  void setCategory(ExpenseCategoryId value) {
    _category = value;
    notifyListeners();
  }

  void setDescription(String value) => _description = value;

  void setDate(DateTime value) {
    _date = value;
    notifyListeners();
  }

  void setCurrency(String value) {
    _currencyCode = value;
    notifyListeners();
  }

  void setMood(String? value) {
    _mood = value;
    notifyListeners();
  }

  void setReceiptUrl(String? value) {
    _receiptUrl = value;
    notifyListeners();
  }

  /// Populates the draft from an existing expense so the form can edit it.
  void loadForEdit(Expense expense) {
    _editingId = expense.id;
    _amount = expense.amount;
    _category = expense.categoryId;
    _description = expense.description;
    _date = expense.date;
    _currencyCode = expense.currencyCode;
    _mood = expense.mood;
    _receiptUrl = expense.receiptUrl;
    notifyListeners();
  }

  void clearForm() {
    _editingId = null;
    _amount = 0;
    _category = ExpenseCategoryId.other;
    _description = '';
    _date = DateTime.now();
    _currencyCode = 'USD';
    _mood = null;
    _receiptUrl = null;
    _error = null;
    notifyListeners();
  }

  /// Creates or updates depending on whether [loadForEdit] was called.
  Future<bool> save() async {
    if (_amount <= 0) {
      _error = 'Amount must be greater than zero';
      notifyListeners();
      return false;
    }
    if (_description.trim().isEmpty) {
      _error = 'Description is required';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final expense = Expense(
        id: _editingId ?? const Uuid().v4(),
        userId: _userId,
        amount: _amount,
        currencyCode: _currencyCode,
        categoryId: _category,
        description: _description.trim(),
        date: _date,
        mood: _mood, // null when no mood was selected
        receiptUrl: _receiptUrl,
        updatedAt: DateTime.now(),
      );

      if (_editingId != null) {
        await _expenseRepository.updateExpense(expense);
      } else {
        await _expenseRepository.addExpense(expense);
      }

      clearForm();
      return true;
    } catch (e) {
      _error = 'Failed to save expense: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> delete(String expenseId) async {
    try {
      await _expenseRepository.deleteExpense(_userId, expenseId);
      return true;
    } catch (e) {
      _error = 'Failed to delete expense: $e';
      notifyListeners();
      return false;
    }
  }

  /// Expenses filtered by category and/or month. Null filters mean "all".
  List<Expense> filtered({ExpenseCategoryId? category, DateTime? month}) {
    return _expenses.where((e) {
      if (category != null && e.categoryId != category) return false;
      if (month != null &&
          (e.date.month != month.month || e.date.year != month.year)) {
        return false;
      }
      return true;
    }).toList();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

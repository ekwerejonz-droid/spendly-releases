import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/repositories/i_income_repository.dart';
import '../../../models/income_entry.dart';

class IncomeViewModel extends ChangeNotifier {
  final IIncomeRepository _repository;
  StreamSubscription<List<IncomeEntry>>? _subscription;

  String? _userId;
  List<IncomeEntry> _entries = [];
  double _monthlyTotal = 0;
  bool _isLoading = false;
  String? _error;

  IncomeViewModel({
    required IIncomeRepository repository,
  }) : _repository = repository;

  List<IncomeEntry> get entries => _entries;

  /// Raw monthly total in each entry's stored currency — only use where
  /// display currency conversion is not needed (e.g. internal calculations
  /// that already handle FX upstream).
  double get monthlyTotal => _monthlyTotal;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Monthly total converted into the display currency via [convert].
  ///
  /// Each entry is individually converted from its stored [IncomeEntry.currencyCode]
  /// so mixed-currency income (e.g. USD salary + NGN gift) is handled correctly.
  double monthlyTotalConverted(
    double Function(double amount, String fromCurrency) convert,
  ) {
    final now = DateTime.now();
    return _entries
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .fold(0.0, (total, e) => total + convert(e.amount, e.currencyCode));
  }

  void sync({String? userId}) {
    _userId = userId;
    notifyListeners();

    if (_userId?.isNotEmpty ?? false) {
      _listen();
    }
  }

  void _listen() {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    _subscription?.cancel();
    _subscription = _repository.watchIncome(uid).listen(
      (entries) {
        _entries = entries;
        _recalculate();
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _error = 'Failed to sync income: $e';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Ensures listener is active. Called after auth restoration to guarantee
  /// data loads on web reload when ViewModels are created with a valid userId.
  void ensureListening() {
    if (_userId?.isNotEmpty ?? false) {
      if (_subscription == null) {
        _listen();
      }
    }
  }

  Future<void> addIncome(IncomeEntry entry) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.addIncome(entry);
      _isLoading = false;
      _error = null;
      notifyListeners();
    } on Exception catch (e) {
      _isLoading = false;
      _error = 'Could not save income entry: $e';
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Unknown error saving income: $e';
      notifyListeners();
    }
  }

  Future<void> updateIncome(IncomeEntry entry) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.updateIncome(entry);
      _isLoading = false;
      _error = null;
      notifyListeners();
    } on Exception catch (e) {
      _isLoading = false;
      _error = 'Could not update income entry: $e';
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Unknown error updating income: $e';
      notifyListeners();
    }
  }

  Future<void> deleteIncome(String id) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.deleteIncome(_userId!, id);
      _isLoading = false;
      _error = null;
      notifyListeners();
    } on Exception catch (e) {
      _isLoading = false;
      _error = 'Could not delete income entry: $e';
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Unknown error deleting income: $e';
      notifyListeners();
    }
  }

  void _recalculate() {
    final now = DateTime.now();
    _monthlyTotal = _entries
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .fold(0.0, (total, e) => total + e.amount);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

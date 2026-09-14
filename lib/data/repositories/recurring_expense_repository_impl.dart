import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../domain/repositories/i_recurring_expense_repository.dart';
import '../../models/recurring_expense.dart';

class RecurringExpenseRepositoryImpl implements IRecurringExpenseRepository {
  final FirebaseFirestore _firestore;
  final Box<RecurringExpense> _hiveBox;
  final String _userId;

  RecurringExpenseRepositoryImpl({
    required FirebaseFirestore firestore,
    required Box<RecurringExpense> hiveBox,
    required String userId,
  })  : _firestore = firestore,
        _hiveBox = hiveBox,
        _userId = userId;

  @override
  Future<List<RecurringExpense>> getRecurringExpenses(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('recurring_expenses')
          .orderBy('nextDueDateEpochMs')
          .get();

      final expenses = snapshot.docs
          .map((doc) => RecurringExpense.fromMap(doc.data()))
          .where((expense) => expense.userId == _userId)
          .toList();

      await _updateLocalCache(expenses);
      return expenses;
    } catch (e) {
      AppLogger.error('Error fetching recurring expenses', error: e);
      return _getLocalRecurringExpenses();
    }
  }

  @override
  Stream<List<RecurringExpense>> watchRecurringExpenses(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('recurring_expenses')
        .orderBy('nextDueDateEpochMs')
        .snapshots()
        .asyncMap((snapshot) async {
      final expenses = snapshot.docs
          .map((doc) => RecurringExpense.fromMap(doc.data()))
          .where((expense) => expense.userId == _userId)
          .toList();

      await _updateLocalCache(expenses);
      return expenses;
    });
  }

  @override
  Future<void> addRecurringExpense(RecurringExpense recurringExpense) async {
    try {
      await _firestore
          .collection('users')
          .doc(recurringExpense.userId)
          .collection('recurring_expenses')
          .doc(recurringExpense.id)
          .set(recurringExpense.toMap());

      await _hiveBox.put(recurringExpense.id, recurringExpense);
    } catch (e) {
      AppLogger.error('Error adding recurring expense', error: e);
      await _hiveBox.put(recurringExpense.id, recurringExpense);
    }
  }

  @override
  Future<void> updateRecurringExpense(RecurringExpense recurringExpense) async {
    try {
      await _firestore
          .collection('users')
          .doc(recurringExpense.userId)
          .collection('recurring_expenses')
          .doc(recurringExpense.id)
          .update(recurringExpense.toMap());

      await _hiveBox.put(recurringExpense.id, recurringExpense);
    } catch (e) {
      AppLogger.error('Error updating recurring expense', error: e);
      await _hiveBox.put(recurringExpense.id, recurringExpense);
    }
  }

  @override
  Future<void> deleteRecurringExpense(String userId, String id) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('recurring_expenses')
          .doc(id)
          .delete();

      await _hiveBox.delete(id);
    } catch (e) {
      AppLogger.error('Error deleting recurring expense', error: e);
      await _hiveBox.delete(id);
    }
  }

  Future<List<RecurringExpense>> _getLocalRecurringExpenses() async {
    final expenses = _hiveBox.values.toList();
    expenses.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return expenses.where((expense) => expense.userId == _userId).toList();
  }

  Future<void> _updateLocalCache(List<RecurringExpense> expenses) async {
    for (final expense in expenses) {
      await _hiveBox.put(expense.id, expense);
    }
  }
}

import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../domain/repositories/i_expense_repository.dart';
import '../../models/expense.dart';
import '../../models/expense_category.dart';

class ExpenseRepositoryImpl implements IExpenseRepository {
  final FirebaseFirestore _firestore;
  final Box<Expense> _hiveBox;
  final String _userId;

  ExpenseRepositoryImpl({
    required FirebaseFirestore firestore,
    required Box<Expense> hiveBox,
    required String userId,
  })  : _firestore = firestore,
        _hiveBox = hiveBox,
        _userId = userId;

  @override
  Stream<List<Expense>> watchExpenses(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('expenses')
        .orderBy('dateEpochMs', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final expenses = snapshot.docs
          .map((doc) => Expense.fromMap(doc.data()))
          .where((expense) => expense.userId == _userId)
          .toList();

      // Cache expenses in Hive for offline support
      await _updateLocalCache(expenses);

      return expenses;
    });
  }

  @override
  Future<List<Expense>> getExpenses(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('expenses')
          .orderBy('dateEpochMs', descending: true)
          .get();

      final expenses = snapshot.docs
          .map((doc) => Expense.fromMap(doc.data()))
          .where((expense) => expense.userId == _userId)
          .toList();

      await _updateLocalCache(expenses);

      return expenses;
    } catch (e) {
      // Fallback to local storage if network fails
      AppLogger.error('Error fetching expenses from Firestore', error: e);
      return _getLocalExpenses();
    }
  }

  @override
  Future<List<Expense>> getExpensesByMonth(
    String userId,
    int month,
    int year,
  ) async {
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('expenses')
          .where('dateEpochMs',
              isGreaterThanOrEqualTo: startDate.millisecondsSinceEpoch)
          .where('dateEpochMs',
              isLessThanOrEqualTo: endDate.millisecondsSinceEpoch)
          .orderBy('dateEpochMs', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Expense.fromMap(doc.data()))
          .where((expense) => expense.userId == _userId)
          .toList();
    } catch (e) {
      // Fallback to local filtering
      AppLogger.error('Error fetching monthly expenses', error: e);
      final allExpenses = await _getLocalExpenses();
      return allExpenses.where((expense) {
        return expense.date.month == month && expense.date.year == year;
      }).toList();
    }
  }

  @override
  Future<List<Expense>> getExpensesByCategory(
    String userId,
    ExpenseCategoryId categoryId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('expenses')
          .where('categoryId', isEqualTo: categoryId.key)
          .orderBy('dateEpochMs', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Expense.fromMap(doc.data()))
          .where((expense) => expense.userId == _userId)
          .toList();
    } catch (e) {
      // Fallback to local filtering
      AppLogger.error('Error fetching category expenses', error: e);
      final allExpenses = await _getLocalExpenses();
      return allExpenses
          .where((expense) => expense.categoryId == categoryId)
          .toList();
    }
  }

  @override
  Future<void> addExpense(Expense expense) async {
    try {
      // Add to Firestore
      await _firestore
          .collection('users')
          .doc(expense.userId)
          .collection('expenses')
          .doc(expense.id)
          .set(expense.toMap());

      // Add to local cache
      await _hiveBox.put(expense.id, expense);
    } catch (e) {
      // Fallback: store locally and queue for sync
      AppLogger.error('Error adding expense to Firestore', error: e);
      await _hiveBox.put(expense.id, expense);
      await _queueForSync(expense);
    }
  }

  @override
  Future<void> updateExpense(Expense expense) async {
    try {
      // Update Firestore
      await _firestore
          .collection('users')
          .doc(expense.userId)
          .collection('expenses')
          .doc(expense.id)
          .update(expense.toMap());

      // Update local cache
      await _hiveBox.put(expense.id, expense);
    } catch (e) {
      // Fallback: store locally and queue for sync
      AppLogger.error('Error updating expense in Firestore', error: e);
      await _hiveBox.put(expense.id, expense);
      await _queueForSync(expense);
    }
  }

  @override
  Future<void> deleteExpense(String userId, String expenseId) async {
    try {
      // Delete from Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('expenses')
          .doc(expenseId)
          .delete();

      // Delete from local cache
      await _hiveBox.delete(expenseId);
    } catch (e) {
      // Fallback: mark as deleted locally
      AppLogger.error('Error deleting expense from Firestore', error: e);
      final expense = _hiveBox.get(expenseId);
      if (expense != null) {
        await _hiveBox.delete(expenseId);
        await _queueDeletion(expenseId);
      }
    }
  }

  Future<List<Expense>> _getLocalExpenses() async {
    final expenses = _hiveBox.values.toList();
    expenses.sort((a, b) => b.date.compareTo(a.date));
    return expenses.where((expense) => expense.userId == _userId).toList();
  }

  Future<void> _updateLocalCache(List<Expense> expenses) async {
    for (final expense in expenses) {
      await _hiveBox.put(expense.id, expense);
    }
  }

  Future<void> _queueForSync(Expense expense) async {
    final syncBox = await Hive.openBox('sync_queue');
    await syncBox.put(expense.id, {
      'type': 'expense',
      'action': _hiveBox.containsKey(expense.id) ? 'update' : 'add',
      'data': expense.toMap(),
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> _queueDeletion(String expenseId) async {
    final syncBox = await Hive.openBox('sync_queue');
    await syncBox.put('delete_$expenseId', {
      'type': 'expense',
      'action': 'delete',
      'expenseId': expenseId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }
}

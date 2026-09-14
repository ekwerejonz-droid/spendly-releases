import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../domain/repositories/i_budget_repository.dart';
import '../../models/budget.dart';
import '../../models/expense_category.dart';

class BudgetRepositoryImpl implements IBudgetRepository {
  final FirebaseFirestore _firestore;
  final Box<Budget> _hiveBox;
  final String _userId;

  BudgetRepositoryImpl({
    required FirebaseFirestore firestore,
    required Box<Budget> hiveBox,
    required String userId,
  })  : _firestore = firestore,
        _hiveBox = hiveBox,
        _userId = userId;

  @override
  Stream<List<Budget>> watchBudgets(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('budgets')
        .snapshots()
        .asyncMap((snapshot) async {
      final budgets = snapshot.docs
          .map((doc) => Budget.fromMap(doc.data()))
          .where((budget) => budget.userId == _userId)
          .toList();

      await _updateLocalCache(budgets);
      return budgets;
    });
  }

  @override
  Future<List<Budget>> getBudgets(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .get();

      final budgets = snapshot.docs
          .map((doc) => Budget.fromMap(doc.data()))
          .where((budget) => budget.userId == _userId)
          .toList();

      await _updateLocalCache(budgets);
      return budgets;
    } catch (e) {
      AppLogger.error('Error fetching budgets', error: e);
      return _getLocalBudgets();
    }
  }

  @override
  Future<Budget?> getBudget(String userId, ExpenseCategoryId categoryId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .doc(categoryId.key)
          .get();

      if (doc.exists && doc.data() != null) {
        return Budget.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      AppLogger.error('Error fetching budget', error: e);
      return _hiveBox.get('${userId}_${categoryId.key}');
    }
  }

  @override
  Future<void> setBudget(Budget budget) async {
    try {
      await _firestore
          .collection('users')
          .doc(budget.userId)
          .collection('budgets')
          .doc(budget.categoryId.key)
          .set(budget.toMap());

      await _hiveBox.put('${budget.userId}_${budget.categoryId.key}', budget);
    } catch (e) {
      AppLogger.error('Error setting budget', error: e);
      await _hiveBox.put('${budget.userId}_${budget.categoryId.key}', budget);
    }
  }

  @override
  Future<void> deleteBudget(String userId, ExpenseCategoryId categoryId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .doc(categoryId.key)
          .delete();

      await _hiveBox.delete('${userId}_${categoryId.key}');
    } catch (e) {
      AppLogger.error('Error deleting budget', error: e);
      await _hiveBox.delete('${userId}_${categoryId.key}');
    }
  }

  Future<List<Budget>> _getLocalBudgets() async {
    return _hiveBox.values
        .where((budget) => budget.userId == _userId)
        .toList();
  }

  Future<void> _updateLocalCache(List<Budget> budgets) async {
    for (final budget in budgets) {
      await _hiveBox.put('${budget.userId}_${budget.categoryId.key}', budget);
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/app_logger.dart';
import '../../domain/repositories/i_monthly_budget_repository.dart';
import '../../models/monthly_budget.dart';

class MonthlyBudgetRepositoryImpl implements IMonthlyBudgetRepository {
  final FirebaseFirestore _firestore;

  MonthlyBudgetRepositoryImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  CollectionReference<Map<String, dynamic>> _collection(String userId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('monthly_budgets');

  @override
  Stream<MonthlyBudget?> watchMonthBudget(
    String userId,
    int year,
    int month,
  ) {
    return _collection(userId)
        .doc(MonthlyBudget.docIdFor(year, month))
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return MonthlyBudget.fromMap(snap.data()!);
    });
  }

  @override
  Future<MonthlyBudget?> getMonthBudget(
    String userId,
    int year,
    int month,
  ) async {
    try {
      final snap = await _collection(userId)
          .doc(MonthlyBudget.docIdFor(year, month))
          .get();
      if (!snap.exists || snap.data() == null) return null;
      return MonthlyBudget.fromMap(snap.data()!);
    } on Exception catch (e) {
      AppLogger.error('Error fetching monthly budget', error: e);
      return null;
    }
  }

  @override
  Future<void> setMonthBudget(MonthlyBudget budget) async {
    try {
      await _collection(budget.userId)
          .doc(budget.docId)
          .set(budget.toMap());
    } on Exception catch (e) {
      AppLogger.error('Error saving monthly budget', error: e);
      rethrow;
    }
  }

  @override
  Future<void> deleteMonthBudget(
    String userId,
    int year,
    int month,
  ) async {
    try {
      await _collection(userId)
          .doc(MonthlyBudget.docIdFor(year, month))
          .delete();
    } on Exception catch (e) {
      AppLogger.error('Error deleting monthly budget', error: e);
      rethrow;
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/i_income_repository.dart';
import '../../models/income_entry.dart';

class IncomeRepositoryImpl implements IIncomeRepository {
  final FirebaseFirestore _firestore;

  IncomeRepositoryImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  @override
  Future<void> addIncome(IncomeEntry entry) async {
    await _firestore
        .collection('users')
        .doc(entry.userId)
        .collection('income_entries')
        .doc(entry.id)
        .set(entry.toMap());
  }

  @override
  Future<void> updateIncome(IncomeEntry entry) async {
    await _firestore
        .collection('users')
        .doc(entry.userId)
        .collection('income_entries')
        .doc(entry.id)
        .update(entry.toMap());
  }

  @override
  Future<void> deleteIncome(String userId, String entryId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('income_entries')
        .doc(entryId)
        .delete();
  }

  @override
  Stream<List<IncomeEntry>> watchIncome(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('income_entries')
        .orderBy('dateEpochMs', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((d) => IncomeEntry.fromMap(d.data())).toList());
  }
}

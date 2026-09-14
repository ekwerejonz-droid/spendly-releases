import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/i_user_repository.dart';
import '../../models/app_user.dart';

class UserRepositoryImpl implements IUserRepository {
  final FirebaseFirestore _firestore;

  UserRepositoryImpl({
    required this._firestore,
  });

  @override
  Future<AppUser?> getUser(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();

      if (doc.exists && doc.data() != null) {
        return AppUser.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      AppLogger.error('Error fetching user', error: e);
      return null;
    }
  }

  @override
  Future<void> saveUser(AppUser user) async {
    try {
      await _firestore.collection('users').doc(user.uid).set(user.toMap());
    } catch (e) {
      AppLogger.error('Error saving user', error: e);
      rethrow;
    }
  }

  @override
  Future<void> updateUser(AppUser user) async {
    try {
      await _firestore.collection('users').doc(user.uid).update(user.toMap());
    } catch (e) {
      AppLogger.error('Error updating user', error: e);
      rethrow;
    }
  }

  @override
  Stream<AppUser?> watchUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return AppUser.fromMap(doc.data()!);
      }
      return null;
    });
  }

  @override
  Future<void> deleteUserData(String uid) async {
    try {
      final userDoc = _firestore.collection('users').doc(uid);

      // Delete every subcollection before the parent document — Firestore does
      // not cascade deletes automatically. Keep this list in sync with the
      // collections that the repository layer actually writes.
      const subcollections = [
        'expenses',
        'income_entries',
        'budgets',
        'monthly_budgets',
        'recurring_expenses',
        'read_announcements',
      ];
      for (final name in subcollections) {
        await _deleteSubcollection(userDoc.collection(name));
      }

      await userDoc.delete();
    } catch (e) {
      AppLogger.error('Error deleting user data', error: e);
      rethrow;
    }
  }

  /// Deletes all documents in [collection] in batches of 200.
  Future<void> _deleteSubcollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    const batchSize = 200;
    while (true) {
      final snapshot = await collection.limit(batchSize).get();
      if (snapshot.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      // All remaining documents were included in the last batch.
      if (snapshot.docs.length < batchSize) break;
    }
  }
}

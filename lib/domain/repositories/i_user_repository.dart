import '../../models/app_user.dart';

abstract class IUserRepository {
  Future<AppUser?> getUser(String uid);
  Future<void> saveUser(AppUser user);
  Future<void> updateUser(AppUser user);
  Stream<AppUser?> watchUser(String uid);

  /// Permanently removes the user document and every subcollection beneath it
  /// (expenses, budgets, monthly budgets, read notifications). Irreversible.
  Future<void> deleteUserData(String uid);
}

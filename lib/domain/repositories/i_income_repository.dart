import '../../models/income_entry.dart';

abstract interface class IIncomeRepository {
  Future<void> addIncome(IncomeEntry entry);
  Future<void> updateIncome(IncomeEntry entry);
  Future<void> deleteIncome(String userId, String entryId);
  Stream<List<IncomeEntry>> watchIncome(String userId);
}

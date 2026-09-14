/// A single month's overall spending limit.
///
/// Distinct from [Budget] (models/budget.dart), which is a *per-category* cap.
/// This is the one total the user commits to for a given calendar month, and is
/// what the dashboard indicator and breakdown screen track against.
///
/// Persisted at `users/{uid}/monthly_budgets/{docId}` where [docId] is
/// `YYYY_MM` (see [MonthlyBudget.docIdFor]), so each month is one document and
/// re-setting a month's budget overwrites in place.
class MonthlyBudget {
  final String userId;

  /// The total budget for the month, stored in the user's base currency.
  ///
  /// Stored in the base currency for the same reason as [Budget.monthlyAmount]:
  /// the display currency can change at any time, so amounts must be persisted
  /// in a stable unit and converted at render time.
  final double monthlyLimit;

  /// Calendar month this budget applies to, 1–12.
  final int month;

  /// Calendar year this budget applies to.
  final int year;

  /// True when [monthlyLimit] came from [BudgetSuggester] rather than being
  /// typed in by the user. Kept so the UI can show provenance and so a future
  /// re-suggestion can tell whether it would be overwriting a deliberate choice.
  final bool isAISuggested;

  final DateTime createdAt;

  const MonthlyBudget({
    required this.userId,
    required this.monthlyLimit,
    required this.month,
    required this.year,
    required this.isAISuggested,
    required this.createdAt,
  });

  /// Firestore document id for [year]/[month], e.g. `2026_09`.
  ///
  /// Month is zero-padded so ids sort chronologically as strings.
  static String docIdFor(int year, int month) =>
      '${year}_${month.toString().padLeft(2, '0')}';

  /// This budget's Firestore document id.
  String get docId => docIdFor(year, month);

  /// Whether this budget is for the month containing [date].
  bool coversDate(DateTime date) =>
      date.year == year && date.month == month;

  MonthlyBudget copyWith({
    String? userId,
    double? monthlyLimit,
    int? month,
    int? year,
    bool? isAISuggested,
    DateTime? createdAt,
  }) {
    return MonthlyBudget(
      userId: userId ?? this.userId,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      month: month ?? this.month,
      year: year ?? this.year,
      isAISuggested: isAISuggested ?? this.isAISuggested,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'monthlyLimit': monthlyLimit,
      'month': month,
      'year': year,
      'isAISuggested': isAISuggested,
      'createdAtEpochMs': createdAt.millisecondsSinceEpoch,
    };
  }

  static MonthlyBudget fromMap(Map<String, dynamic> map) {
    final createdAtEpochMs = (map['createdAtEpochMs'] as num?)?.toInt() ?? 0;
    final now = DateTime.now();

    return MonthlyBudget(
      userId: (map['userId'] as String?) ?? '',
      monthlyLimit: (map['monthlyLimit'] as num?)?.toDouble() ?? 0,
      // Fall back to the current month rather than 0, so a malformed document
      // can never produce an out-of-range month that breaks date formatting.
      month: (map['month'] as num?)?.toInt() ?? now.month,
      year: (map['year'] as num?)?.toInt() ?? now.year,
      isAISuggested: (map['isAISuggested'] as bool?) ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtEpochMs),
    );
  }
}

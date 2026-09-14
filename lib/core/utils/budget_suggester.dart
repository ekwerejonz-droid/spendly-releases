import '../../models/expense.dart';

/// Converts an expense [amount] in [fromCurrency] into the display currency.
typedef SuggesterConverter = double Function(double amount, String fromCurrency);

/// What [BudgetSuggester.analyzePastSpending] returns.
class BudgetSuggestion {
  /// The recommended monthly limit — 10 % below [averageMonthlySpend].
  final double suggestedAmount;

  /// How many complete calendar months contributed to the average.
  final int basedOnMonths;

  /// Raw average monthly spend before the 10 % reduction.
  final double averageMonthlySpend;

  /// The expected saving versus spending at the current average rate.
  final double potentialSavings;

  const BudgetSuggestion({
    required this.suggestedAmount,
    required this.basedOnMonths,
    required this.averageMonthlySpend,
    required this.potentialSavings,
  });
}

/// On-device budget suggestion engine.
///
/// Uses only the user's own expense history — no network. The suggestion is
/// intentionally simple: average the last 3 complete months of spend, subtract
/// 10 %, and round to the nearest "nice" number so the output feels like a
/// human recommendation rather than a raw computer figure.
class BudgetSuggester {
  final SuggesterConverter _convert;

  BudgetSuggester({required SuggesterConverter convert}) : _convert = convert;

  /// Analyses [expenses] and returns a budget suggestion, or null when there is
  /// no data to base one on.
  ///
  /// Looks at up to the last **3 complete** calendar months (i.e. months before
  /// the current one). When fewer than 3 complete months exist it uses whatever
  /// is available, down to a single complete month. If only partial-month data
  /// is present it still suggests based on that partial data extrapolated to
  /// one month, clearly communicating how limited the data is.
  BudgetSuggestion? analyzePastSpending(List<Expense> expenses) {
    if (expenses.isEmpty) return null;

    final now = DateTime.now();

    // Collect up to 3 complete calendar months before the current one.
    final monthTotals = <double>[];
    for (var offset = 1; offset <= 3; offset++) {
      final target = _monthOffset(now, -offset);
      final total = _monthTotal(expenses, target.year, target.month);
      if (total != null) monthTotals.add(total);
    }

    double averageMonthlySpend;
    int basedOnMonths;

    if (monthTotals.isNotEmpty) {
      // Use complete months when available.
      averageMonthlySpend =
          monthTotals.reduce((a, b) => a + b) / monthTotals.length;
      basedOnMonths = monthTotals.length;
    } else {
      // Fall back: extrapolate from partial current-month data.
      final partialTotal = _monthTotal(expenses, now.year, now.month);
      if (partialTotal == null || partialTotal <= 0) return null;

      // Pro-rate to a full month based on how many days have elapsed.
      final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      final daysPassed = now.day;
      averageMonthlySpend = partialTotal / daysPassed * daysInMonth;
      basedOnMonths = 0; // signals "partial data" to the UI
    }

    if (averageMonthlySpend <= 0) return null;

    // Suggest 10 % below average, then round to a "nice" number so it reads
    // like a human-set budget (nearest 100 for > 1 000, nearest 10 otherwise).
    final rawSuggestion = averageMonthlySpend * 0.9;
    final suggested = _niceRound(rawSuggestion);
    final savings = averageMonthlySpend - suggested;

    return BudgetSuggestion(
      suggestedAmount: suggested,
      basedOnMonths: basedOnMonths,
      averageMonthlySpend: averageMonthlySpend,
      potentialSavings: savings,
    );
  }

  /// Total spend for [year]/[month] in the display currency, or null when the
  /// month has no expenses at all in [expenses].
  double? _monthTotal(List<Expense> expenses, int year, int month) {
    final monthExpenses = expenses.where(
      (e) => e.date.year == year && e.date.month == month,
    );
    if (monthExpenses.isEmpty) return null;

    return monthExpenses.fold<double>(
      0.0,
      (sum, e) => sum + _convert(e.amount, e.currencyCode),
    );
  }

  /// Returns a DateTime representing [now] shifted by [monthDelta] months.
  ///
  /// Clamping to the 1st of the month keeps it safe for edge days like the
  /// 31st when the target month has fewer days.
  static DateTime _monthOffset(DateTime now, int monthDelta) {
    var month = now.month + monthDelta;
    var year = now.year;
    while (month < 1) {
      month += 12;
      year -= 1;
    }
    while (month > 12) {
      month -= 12;
      year += 1;
    }
    return DateTime(year, month, 1);
  }

  /// Rounds [value] to a "friendly" budget number.
  ///
  /// Values >= 10 000 → nearest 1 000
  /// Values >= 1 000  → nearest 500
  /// Values >= 100    → nearest 100
  /// Values >= 10     → nearest 10
  /// Smaller          → nearest 5
  static double _niceRound(double value) {
    if (value >= 10000) return (value / 1000).round() * 1000.0;
    if (value >= 1000) return (value / 500).round() * 500.0;
    if (value >= 100) return (value / 100).round() * 100.0;
    if (value >= 10) return (value / 10).round() * 10.0;
    return (value / 5).round() * 5.0;
  }
}

import 'dart:math' as math;

/// Investment profile options for the Time Machine feature.
///
/// Each profile represents a different investment strategy with a corresponding
/// annual return rate. Used to calculate what past expenses would be worth today
/// if invested instead of spent.
enum InvestmentProfile {
  /// Conservative: bonds, savings accounts. ~6% annual return.
  conservative,

  /// Moderate: index funds, diversified portfolio. ~12% annual return.
  moderate,

  /// Aggressive: stocks, crypto, high-risk growth. ~20% annual return.
  aggressive,
}

extension InvestmentProfileX on InvestmentProfile {
  /// Annual return rate as a decimal (e.g., 0.06 for 6%).
  double get annualReturnRate => switch (this) {
        InvestmentProfile.conservative => 0.06,
        InvestmentProfile.moderate => 0.12,
        InvestmentProfile.aggressive => 0.20,
      };

  /// Human-readable label for UI display.
  String get label => switch (this) {
        InvestmentProfile.conservative => 'Conservative',
        InvestmentProfile.moderate => 'Moderate',
        InvestmentProfile.aggressive => 'Aggressive',
      };

  /// Short description of the strategy.
  String get description => switch (this) {
        InvestmentProfile.conservative => 'Bonds & savings (~6% return)',
        InvestmentProfile.moderate => 'Index funds (~12% return)',
        InvestmentProfile.aggressive => 'Stocks & crypto (~20% return)',
      };
}

/// Result of a time machine calculation.
///
/// Shows what an expense would have grown to if invested, and the gain.
class TimeMachineResult {
  /// The original expense amount.
  final double originalAmount;

  /// What that amount would be worth today if invested.
  final double futureValue;

  /// The investment gain (futureValue - originalAmount).
  final double gain;

  /// The number of years the investment would have compounded.
  final double yearsInvested;

  /// Total percentage gain from the original amount.
  double get gainPercentage {
    if (originalAmount <= 0) return 0;
    return ((futureValue - originalAmount) / originalAmount) * 100;
  }

  const TimeMachineResult({
    required this.originalAmount,
    required this.futureValue,
    required this.gain,
    required this.yearsInvested,
  });
}

/// Calculates investment returns using compound interest.
///
/// The Time Machine feature uses this to show users what their past expenses
/// would be worth today if they had invested that money instead of spending it.
class TimeMachineCalculator {
  const TimeMachineCalculator._();

  /// Calculates the future value of an amount spent in the past.
  ///
  /// Uses compound interest formula: FV = PV × (1 + r)^t
  /// where:
  ///   - PV = principal amount (original expense)
  ///   - r = annual return rate (as decimal, e.g., 0.12 for 12%)
  ///   - t = time in years
  ///
  /// Returns a [TimeMachineResult] with the future value and gain.
  static TimeMachineResult calculateFutureValue(
    double amount,
    DateTime spentDate,
    InvestmentProfile profile,
  ) {
    if (amount <= 0) {
      return TimeMachineResult(
        originalAmount: amount,
        futureValue: amount,
        gain: 0,
        yearsInvested: 0,
      );
    }

    // Time Machine spec: use a fixed projection period (in YEARS), not the
    // number of days since the expense.
    //
    // Projection duration is passed via [spentDate] being the *anchor* date,
    // so callers should shift the time machine UI by adjusting the annual
    // compounding exponent explicitly. For the core calculator we treat
    // [spentDate] as the projection anchor and compute 1 year by default.
    //
    // NOTE: This function is used by both the portfolio and per-expense card
    // paths; callers now pass "spentDate" = now - years*365d so that the
    // computed years matches the selected projection.
    final now = DateTime.now();
    final duration = now.difference(spentDate);
    final yearsInvested = duration.inDays / 365.25;

    final t = yearsInvested.clamp(0.0, double.infinity);

    final r = profile.annualReturnRate;
    final futureValue = amount * math.pow(1 + r, t).toDouble();
    final gain = futureValue - amount;

    return TimeMachineResult(
      originalAmount: amount,
      futureValue: futureValue,
      gain: gain,
      yearsInvested: t,
    );
  }

  /// Projects a principal forward over a fixed number of [years].
  ///
  /// Unlike [calculateFutureValue], which measures elapsed time since a past
  /// expense date, this answers "what could this be worth in N years?" using
  /// the same compound interest formula: FV = PV × (1 + r)^t.
  ///
  /// Used by the Time Machine projection-period selector (1/3/5/10 years).
  static TimeMachineResult projectOverYears(
    double principal,
    int years,
    InvestmentProfile profile,
  ) {
    if (principal <= 0 || years <= 0) {
      return TimeMachineResult(
        originalAmount: principal,
        futureValue: principal,
        gain: 0,
        yearsInvested: years.toDouble(),
      );
    }

    final r = profile.annualReturnRate;
    final futureValue = principal * math.pow(1 + r, years).toDouble();

    return TimeMachineResult(
      originalAmount: principal,
      futureValue: futureValue,
      gain: futureValue - principal,
      yearsInvested: years.toDouble(),
    );
  }

  /// Convenience method to calculate for multiple expenses and return totals.
  ///
  /// Useful for generating summary statistics across all expenses in a month.
  static TimeMachineResult calculatePortfolioValue(
    List<({double amount, DateTime date})> expenses,
    InvestmentProfile profile,
  ) {
    if (expenses.isEmpty) {
      return TimeMachineResult(
        originalAmount: 0,
        futureValue: 0,
        gain: 0,
        yearsInvested: 0,
      );
    }

    double totalOriginal = 0;
    double totalFuture = 0;

    for (final expense in expenses) {
      final result = calculateFutureValue(expense.amount, expense.date, profile);
      totalOriginal += result.originalAmount;
      totalFuture += result.futureValue;
    }

    final gain = totalFuture - totalOriginal;
    final avgDaysAgo =
        expenses.fold(0.0, (sum, e) => sum + DateTime.now().difference(e.date).inDays) /
            expenses.length;
    final avgYears = avgDaysAgo / 365.25;

    return TimeMachineResult(
      originalAmount: totalOriginal,
      futureValue: totalFuture,
      gain: gain,
      yearsInvested: avgYears,
    );
  }
}

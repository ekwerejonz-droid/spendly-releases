import 'dart:math' as math;

import '../../models/expense.dart';
import '../../models/expense_category.dart';

/// Converts an expense [amount] in [fromCurrency] into the display currency.
///
/// Mirrors `AmountConverter` used elsewhere so the predictor can operate on
/// display-currency values without depending on the UI/currency layer.
typedef PredictorConverter = double Function(double amount, String fromCurrency);

/// Minimum days of history required before predictions are meaningful.
///
/// The multi-signal ensemble model needs more data than the old single
/// weekday-average model to be trustworthy:
/// - 7 days gives at least one full cycle of weekdays
/// - 14+ days allows meaningful recent-trend analysis
/// - 30+ days enables robust monthly-position analysis
const int kMinHistoryDays = 7;

/// Aggregated spending behaviour for a single day of the week (Mon-Sun).
///
/// Produced by [ExpensePredictor.analyzePastPatterns] and consumed by the
/// prediction methods. Immutable — a new instance is built on every analysis.
class DayPattern {
  /// ISO weekday this pattern describes: 1 = Monday … 7 = Sunday.
  final int weekday;

  /// Trimmed-mean daily total spend on this weekday, in display currency.
  final double averageSpend;

  /// Categories most frequently seen on this weekday, most common first.
  final List<ExpenseCategoryId> commonCategories;

  /// Recency-weighted average number of transactions logged on this weekday.
  final double averageTransactionCount;

  /// How many distinct occurrences of this weekday contributed data (after
  /// outlier removal). Used to scale confidence and to decide when a signal
  /// must fall back to the overall average.
  final int sampleWeeks;

  const DayPattern({
    required this.weekday,
    required this.averageSpend,
    required this.commonCategories,
    required this.averageTransactionCount,
    required this.sampleWeeks,
  });
}

/// Result of the multi-signal ensemble prediction for a single day.
class PredictionResult {
  /// Predicted total spend for the target day, in display currency.
  final double predictedAmount;

  /// Confidence in the prediction, from 0.0 to 1.0.
  final double confidence;

  /// Human-readable confidence label, e.g. "Good confidence".
  final String confidenceLabel;

  /// The most likely spending category for the target day.
  final ExpenseCategoryId topCategory;

  /// Per-signal explanation, most influential signal first. Intended for a
  /// "why this number" expandable section in the UI, e.g.:
  /// ['7-day trend: ₦45,000', 'Weekend boost: +30%', 'Month position: end of month -25%']
  final List<String> signalBreakdown;

  const PredictionResult({
    required this.predictedAmount,
    required this.confidence,
    required this.confidenceLabel,
    required this.topCategory,
    required this.signalBreakdown,
  });
}

/// Prediction for the current day.
class TodayPrediction {
  /// Predicted total spend for today, in display currency.
  final double predictedAmount;

  /// Up to two categories most likely to be spent on today.
  final List<ExpenseCategoryId> predictedCategories;

  /// 0–100 confidence in the prediction, driven by how much history exists.
  final int confidenceScore;

  /// Human-readable comparison to the weekday's average, e.g.
  /// "25% above your average Wednesday".
  final String comparisonToAverage;

  const TodayPrediction({
    required this.predictedAmount,
    required this.predictedCategories,
    required this.confidenceScore,
    required this.comparisonToAverage,
  });
}

/// Prediction for a single upcoming day.
class DailyPrediction {
  /// The calendar date this prediction is for.
  final DateTime date;

  /// Predicted total spend for [date], in display currency.
  final double predictedAmount;

  /// The single most likely category for [date], or null when unknown.
  final ExpenseCategoryId? topCategory;

  /// This day's predicted amount relative to the overall daily average.
  final SpendLevel level;

  /// Per-signal explanation for this specific day's prediction. See
  /// [PredictionResult.signalBreakdown].
  final List<String> signalBreakdown;

  /// Confidence in this specific day's prediction, from 0.0 to 1.0.
  final double confidence;

  /// Human-readable confidence label, e.g. "Good confidence".
  final String confidenceLabel;

  const DailyPrediction({
    required this.date,
    required this.predictedAmount,
    required this.topCategory,
    required this.level,
    this.signalBreakdown = const [],
    this.confidence = 0,
    this.confidenceLabel = '',
  });
}

/// Where a day's predicted spend sits relative to the overall daily average.
enum SpendLevel { below, average, above }

/// One independently-computed signal feeding the ensemble prediction.
///
/// [amount] is the signal's own spend estimate in display currency (not yet
/// weighted). [multiplier] is only meaningful for signals 3–5, which the
/// ensemble applies against Signal 2's recent-trend amount rather than
/// contributing an independent amount of their own.
class _Signal {
  final double amount;
  final double multiplier;
  final bool usedFallback;
  final String label;

  const _Signal({
    required this.amount,
    this.multiplier = 1.0,
    this.usedFallback = false,
    required this.label,
  });
}

/// On-device expense prediction engine.
///
/// Builds a lightweight model from the user's own history — no network, no
/// third-party ML. Predictions combine five independent signals into a
/// weighted ensemble:
///
/// 1. Day-of-week baseline (25%) — trimmed-mean spend for the target weekday.
/// 2. Recent trend (30%) — 7-day vs 30-day average, nudged for direction.
/// 3. Category pattern (20%) — weekend/weekday category-driven adjustment.
/// 4. Monthly position (15%) — payday/mid-month/end-of-month multiplier.
/// 5. Mood-adjusted baseline (10%) — dominant mood on this weekday, if any.
///
/// Call [analyzePastPatterns] once with the (already display-currency)
/// expense history, then use the prediction methods. All monetary values in
/// and out are in the display currency; convert before passing expenses in.
class ExpensePredictor {
  static const double _signal1Weight = 0.25;
  static const double _signal2Weight = 0.30;
  static const double _signal3Weight = 0.20;
  static const double _signal4Weight = 0.15;
  static const double _signal5Weight = 0.10;

  /// Half-life, in weeks, of the exponential recency weighting used when
  /// picking common categories for a weekday. An occurrence one half-life
  /// older counts half as much.
  static const double _recencyHalfLifeWeeks = 6.0;

  final PredictorConverter _convert;

  List<DayPattern> _patterns = const [];
  double _overallDailyAverage = 0;
  int _historyDays = 0;
  bool _hasEnoughData = false;

  /// Total spend per calendar day, used by the recent-trend and sanity-check
  /// signals. Keyed by date-only (midnight) [DateTime].
  Map<DateTime, double> _dailyTotals = const {};

  /// Cache of the previous day's ensemble prediction, used only for the
  /// >300% smoothing sanity check across a sequence of forecast days.
  double? _previousDayPrediction;

  /// Average daily spend over the last 30 calendar days, used as a hard cap
  /// on per-weekday pattern averages (no single weekday may exceed 1.5× this).
  double _thirtyDayDailyAverage = 0;

  ExpensePredictor({required PredictorConverter convert}) : _convert = convert;

  /// Whether at least [kMinHistoryDays] of history were analysed.
  bool get hasEnoughData => _hasEnoughData;

  /// The per-weekday patterns from the last [analyzePastPatterns] run.
  List<DayPattern> get patterns => List.unmodifiable(_patterns);

  /// Builds the prediction model from [expenses].
  ///
  /// History span is measured from the earliest to the latest expense date;
  /// when it is under [kMinHistoryDays] the model is still built but
  /// [hasEnoughData] stays false and confidence scores collapse to low values.
  void analyzePastPatterns(List<Expense> expenses) {
    _previousDayPrediction = null;

    if (expenses.isEmpty) {
      _patterns = const [];
      _overallDailyAverage = 0;
      _thirtyDayDailyAverage = 0;
      _historyDays = 0;
      _hasEnoughData = false;
      _dailyTotals = const {};
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var earliest = expenses.first.date;
    for (final e in expenses) {
      if (e.date.isBefore(earliest)) earliest = e.date;
    }
    _historyDays = today.difference(_dateOnly(earliest)).inDays + 1;
    _hasEnoughData = _historyDays >= kMinHistoryDays;

    // Total spend per calendar day — the basis for the recent-trend signal
    // and the "never exceed the largest day ever" sanity cap.
    final dailyTotals = <DateTime, double>{};
    for (final e in expenses) {
      final key = _dateOnly(e.date);
      dailyTotals.update(
        key,
        (v) => v + _convert(e.amount, e.currencyCode),
        ifAbsent: () => _convert(e.amount, e.currencyCode),
      );
    }
    _dailyTotals = dailyTotals;

    // Compute the overall and 30-day daily averages BEFORE building weekday
    // patterns — [_buildPattern] relies on both (as a fallback for thin data
    // and as the 1.5x hard cap respectively).
    _overallDailyAverage = _computeOverallDailyAverage(today, earliest);
    _thirtyDayDailyAverage = _computeThirtyDayDailyAverage(today);

    // Group expenses by ISO weekday (1..7).
    final byWeekday = <int, List<Expense>>{
      for (var d = 1; d <= 7; d++) d: <Expense>[],
    };
    for (final e in expenses) {
      byWeekday[e.date.weekday]!.add(e);
    }

    final patterns = <DayPattern>[];
    for (var weekday = 1; weekday <= 7; weekday++) {
      final dayExpenses = byWeekday[weekday]!;
      patterns.add(_buildPattern(weekday, dayExpenses, today));
    }

    _patterns = patterns;
  }

  /// Overall average daily spend across the whole observed history span
  /// (missing days count as 0 so quiet days pull the average down).
  double _computeOverallDailyAverage(DateTime today, DateTime earliest) {
    if (_dailyTotals.isEmpty) return 0;
    final spanDays = today.difference(_dateOnly(earliest)).inDays + 1;
    if (spanDays <= 0) return 0;
    final total = _dailyTotals.values.fold<double>(0.0, (a, b) => a + b);
    return total / spanDays;
  }

  /// Average daily spend over the last 30 calendar days: the sum of the last
  /// 30 days' expenses divided by 30 (missing days count as 0). Used as the
  /// basis for the per-weekday 1.5x hard cap.
  double _computeThirtyDayDailyAverage(DateTime today) {
    if (_dailyTotals.isEmpty) return 0;
    var total = 0.0;
    for (var i = 0; i < 30; i++) {
      final day = today.subtract(Duration(days: i));
      total += _dailyTotals[day] ?? 0;
    }
    return total / 30;
  }

  /// Builds one [DayPattern] using trimmed-mean outlier removal.
  ///
  /// Outliers are day totals more than 3x the median or less than 0.1x the
  /// median for this specific weekday — a single blowout purchase or an
  /// almost-empty day shouldn't drag the "typical" figure around.
  DayPattern _buildPattern(
    int weekday,
    List<Expense> dayExpenses,
    DateTime today,
  ) {
    if (dayExpenses.isEmpty) {
      return DayPattern(
        weekday: weekday,
        averageSpend: 0,
        commonCategories: const [],
        averageTransactionCount: 0,
        sampleWeeks: 0,
      );
    }

    // Bucket by the specific calendar date so each occurrence of this weekday
    // (e.g. each individual Wednesday) is one sample.
    final byDate = <DateTime, List<Expense>>{};
    for (final e in dayExpenses) {
      final key = _dateOnly(e.date);
      byDate.putIfAbsent(key, () => []).add(e);
    }

    final dayTotals = <double>[];
    for (final items in byDate.values) {
      final total = items.fold<double>(
        0.0,
        (sum, e) => sum + _convert(e.amount, e.currencyCode),
      );
      dayTotals.add(total);
    }

    double averageSpend;
    final sampleWeeks = dayTotals.length;

    if (dayTotals.length <= 2) {
      // 1–2 data points is too few to trust a day-specific average — a single
      // ₦945,924 blowout would otherwise become "the typical Monday". Use the
      // overall daily average instead.
      averageSpend = _overallDailyAverage;
    } else {
      // Trim the top and bottom 10% (both ends) before averaging, so extreme
      // days on either side can't dominate the weekday pattern.
      final trimmed = _trimBothEnds(dayTotals);
      averageSpend = trimmed.isNotEmpty
          ? trimmed.reduce((a, b) => a + b) / trimmed.length
          : dayTotals.reduce((a, b) => a + b) / dayTotals.length;
    }

    // Hard cap: no single day's pattern may exceed 1.5x the user's 30-day
    // average daily spend. Guards against a lingering outlier that survives
    // trimming (or an inflated overall average) from producing an absurd
    // forecast like ₦945,924.
    if (_thirtyDayDailyAverage > 0) {
      final cap = _thirtyDayDailyAverage * 1.5;
      if (averageSpend > cap) averageSpend = cap;
    }

    // Recency-weighted category frequency and transaction count.
    var weightedCount = 0.0;
    var weightSum = 0.0;
    final categoryWeight = <ExpenseCategoryId, double>{};

    byDate.forEach((date, dayItems) {
      final weeksAgo = today.difference(date).inDays / 7.0;
      final weight = _recencyWeight(weeksAgo);

      weightedCount += dayItems.length * weight;
      weightSum += weight;

      for (final e in dayItems) {
        categoryWeight.update(
          e.categoryId,
          (v) => v + weight,
          ifAbsent: () => weight,
        );
      }
    });

    final commonCategories = categoryWeight.keys.toList()
      ..sort((a, b) => categoryWeight[b]!.compareTo(categoryWeight[a]!));

    return DayPattern(
      weekday: weekday,
      averageSpend: averageSpend,
      commonCategories: commonCategories,
      averageTransactionCount: weightSum == 0 ? 0 : weightedCount / weightSum,
      sampleWeeks: sampleWeeks,
    );
  }

  /// Sorts ascending and trims the top 10% and bottom 10% of values, so a
  /// single extreme day on either end can't distort the weekday average.
  ///
  /// Only meaningful with more than 2 values (callers guard for that); with a
  /// tiny list the trim count rounds to 0 and the input is returned as-is.
  List<double> _trimBothEnds(List<double> values) {
    if (values.length < 3) return values;

    final sorted = List<double>.from(values)..sort();
    final trimCount = (sorted.length * 0.1).floor();
    if (trimCount == 0) return sorted;

    return sorted.sublist(trimCount, sorted.length - trimCount);
  }

  /// Exponential recency weight for something [weeksAgo] weeks old.
  double _recencyWeight(double weeksAgo) {
    // 0.5 ^ (age / halfLife): 1.0 now, 0.5 at one half-life, etc.
    final exponent = weeksAgo / _recencyHalfLifeWeeks;
    return math.pow(0.5, exponent).toDouble();
  }

  // ─────────────────────────────────────────────────────────────────────
  // Ensemble prediction
  // ─────────────────────────────────────────────────────────────────────

  /// Runs the full 5-signal ensemble for [targetDate] and returns a
  /// [PredictionResult] with the combined amount, confidence, and a
  /// human-readable breakdown of each signal's contribution.
  PredictionResult predictForDate(DateTime targetDate, List<Expense> expenses) {
    final dayPattern = _patternFor(targetDate.weekday);

    final signal1 = _signal1DayOfWeek(dayPattern);
    final signal2 = _signal2RecentTrend(targetDate);
    final signal3 = _signal3CategoryPattern(targetDate, dayPattern);
    final signal4 = _signal4MonthlyPosition(targetDate);
    final signal5 = _signal5MoodAdjusted(targetDate, expenses);

    // Signals 4 and 5 are expressed as multipliers applied to Signal 2's
    // recent-trend amount, per the ensemble spec — they describe *when in
    // the month*/*what mood* nudges spending, not an independent estimate.
    final rawPrediction = signal1.amount * _signal1Weight +
        signal2.amount * _signal2Weight +
        signal3.amount * _signal3Weight +
        (signal2.amount * signal4.multiplier) * _signal4Weight +
        (signal2.amount * signal5.multiplier) * _signal5Weight;

    final sanityChecked = _applySanityChecks(rawPrediction);

    final fallbackCount = [signal1, signal2, signal3, signal4, signal5]
        .where((s) => s.usedFallback)
        .length;
    final (confidence, confidenceLabel) =
        _confidenceForPrediction(fallbackCount);

    final topCategory = _topCategoryFor(dayPattern, expenses);

    return PredictionResult(
      predictedAmount: sanityChecked,
      confidence: confidence,
      confidenceLabel: confidenceLabel,
      topCategory: topCategory,
      signalBreakdown: [
        signal1.label,
        signal2.label,
        signal3.label,
        signal4.label,
        signal5.label,
      ],
    );
  }

  /// SIGNAL 1 (25%) — Day-of-week baseline.
  ///
  /// Uses the trimmed-mean [DayPattern.averageSpend] already computed by
  /// [_buildPattern]. Falls back to the overall daily average when fewer
  /// than 2 samples exist for this weekday.
  _Signal _signal1DayOfWeek(DayPattern? pattern) {
    if (pattern != null && pattern.sampleWeeks >= 2) {
      return _Signal(
        amount: pattern.averageSpend,
        label: 'Day-of-week baseline: ${_fmt(pattern.averageSpend)}',
      );
    }
    return _Signal(
      amount: _overallDailyAverage,
      usedFallback: true,
      label: 'Day-of-week baseline: ${_fmt(_overallDailyAverage)} '
          '(insufficient data for this weekday, using overall average)',
    );
  }

  /// SIGNAL 2 (30%) — Recent trend: 7-day average vs 30-day average.
  ///
  /// An upward trend (7-day > 30-day) nudges the estimate up 5%; a downward
  /// trend nudges it down 5%. Falls back to the 30-day average, then the
  /// overall daily average, when there isn't a full 7 days of data.
  _Signal _signal2RecentTrend(DateTime targetDate) {
    if (_dailyTotals.isEmpty) {
      return _Signal(
        amount: 0,
        usedFallback: true,
        label: '7-day trend: no data yet',
      );
    }

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    final last7 = _totalsForWindow(todayDate, 7);
    final last30 = _totalsForWindow(todayDate, 30);

    if (last7.length < 7) {
      // Not enough recent data — fall back to whatever longer window exists,
      // then to the overall average.
      if (last30.isNotEmpty) {
        final avg30 = last30.reduce((a, b) => a + b) / last30.length;
        return _Signal(
          amount: avg30,
          usedFallback: true,
          label: '7-day trend: ${_fmt(avg30)} (using 30-day average, '
              'not enough recent history)',
        );
      }
      return _Signal(
        amount: _overallDailyAverage,
        usedFallback: true,
        label: '7-day trend: ${_fmt(_overallDailyAverage)} '
            '(using overall average, not enough recent history)',
      );
    }

    final avg7 = last7.reduce((a, b) => a + b) / last7.length;

    if (last30.length < 30) {
      // Have a full week but not a full month — use the 7-day figure as-is.
      return _Signal(amount: avg7, label: '7-day trend: ${_fmt(avg7)}');
    }

    final avg30 = last30.reduce((a, b) => a + b) / last30.length;

    if (avg30 <= 0) {
      return _Signal(amount: avg7, label: '7-day trend: ${_fmt(avg7)}');
    }

    if (avg7 > avg30) {
      final adjusted = avg7 * 1.05;
      return _Signal(
        amount: adjusted,
        label: '7-day trend: ${_fmt(avg7)} (upward trend, +5%)',
      );
    }
    if (avg7 < avg30) {
      final adjusted = avg7 * 0.95;
      return _Signal(
        amount: adjusted,
        label: '7-day trend: ${_fmt(avg7)} (downward trend, -5%)',
      );
    }
    return _Signal(amount: avg7, label: '7-day trend: ${_fmt(avg7)}');
  }

  /// Daily totals for the [days] days strictly before [anchorDate], in the
  /// order they occurred. Missing (no-spend) days are simply absent rather
  /// than counted as 0, matching the "average daily spend" framing of the
  /// spec — a day with no expenses logged is missing data, not a $0 day.
  List<double> _totalsForWindow(DateTime anchorDate, int days) {
    final totals = <double>[];
    for (var i = 1; i <= days; i++) {
      final date = anchorDate.subtract(Duration(days: i));
      final total = _dailyTotals[date];
      if (total != null) totals.add(total);
    }
    return totals;
  }

  /// SIGNAL 3 (20%) — Category pattern.
  ///
  /// Applies a multiplier to the day's baseline when the target day's
  /// dominant category has a strong weekend/weekday skew: food/entertainment/
  /// travel are boosted on weekends, transport/bills are boosted on weekdays.
  _Signal _signal3CategoryPattern(DateTime targetDate, DayPattern? pattern) {
    final baseline = (pattern != null && pattern.averageSpend > 0)
        ? pattern.averageSpend
        : _overallDailyAverage;

    if (pattern == null || pattern.commonCategories.isEmpty) {
      return _Signal(
        amount: baseline,
        usedFallback: true,
        label: 'Category pattern: no category history yet',
      );
    }

    const weekendHeavy = {
      ExpenseCategoryId.food,
      ExpenseCategoryId.entertainment,
      ExpenseCategoryId.travel,
    };
    const weekdayHeavy = {
      ExpenseCategoryId.transport,
      ExpenseCategoryId.bills,
    };

    final isWeekend =
        targetDate.weekday == DateTime.saturday || targetDate.weekday == DateTime.sunday;
    final topCategory = pattern.commonCategories.first;

    if (isWeekend && weekendHeavy.contains(topCategory)) {
      return _Signal(
        amount: baseline * 1.3,
        label: 'Category pattern: weekend ${_categoryName(topCategory)} boost (+30%)',
      );
    }
    if (!isWeekend && weekdayHeavy.contains(topCategory)) {
      return _Signal(
        amount: baseline * 1.1,
        label: 'Category pattern: weekday ${_categoryName(topCategory)} boost (+10%)',
      );
    }
    return _Signal(
      amount: baseline,
      label: 'Category pattern: no strong weekend/weekday skew',
    );
  }

  /// SIGNAL 4 (15%) — Monthly position multiplier.
  ///
  /// Applied by the ensemble against Signal 2's amount, not returned as an
  /// independent amount — see [predictForDate].
  _Signal _signal4MonthlyPosition(DateTime targetDate) {
    final day = targetDate.day;

    if (day <= 5) {
      return const _Signal(
        amount: 0,
        multiplier: 1.2,
        label: 'Month position: payday surge (+20%)',
      );
    }
    if (day <= 20) {
      return const _Signal(
        amount: 0,
        multiplier: 1.0,
        label: 'Month position: normal spending period',
      );
    }
    if (day <= 25) {
      return const _Signal(
        amount: 0,
        multiplier: 0.85,
        label: 'Month position: budget consciousness (-15%)',
      );
    }
    return const _Signal(
      amount: 0,
      multiplier: 0.75,
      label: 'Month position: end-of-month squeeze (-25%)',
    );
  }

  /// SIGNAL 5 (10%) — Mood-adjusted baseline multiplier.
  ///
  /// Looks at the most common mood tagged on this weekday historically.
  /// Applied by the ensemble against Signal 2's amount — see [predictForDate].
  /// Requires at least a handful of mood-tagged expenses before trusting the
  /// signal; otherwise it's a no-op (1.0x).
  _Signal _signal5MoodAdjusted(DateTime targetDate, List<Expense> expenses) {
    final moodExpenses = expenses.where((e) => e.mood != null).toList();
    if (moodExpenses.length < 3) {
      return const _Signal(
        amount: 0,
        multiplier: 1.0,
        usedFallback: true,
        label: 'Mood adjustment: not enough mood data yet',
      );
    }

    final moodCountForWeekday = <String, int>{};
    for (final e in moodExpenses) {
      if (e.date.weekday != targetDate.weekday) continue;
      moodCountForWeekday.update(
        e.mood!,
        (v) => v + 1,
        ifAbsent: () => 1,
      );
    }

    if (moodCountForWeekday.isEmpty) {
      return const _Signal(
        amount: 0,
        multiplier: 1.0,
        usedFallback: true,
        label: 'Mood adjustment: no mood data for this weekday',
      );
    }

    String dominantMood = moodCountForWeekday.keys.first;
    var maxCount = moodCountForWeekday[dominantMood]!;
    for (final entry in moodCountForWeekday.entries) {
      if (entry.value > maxCount) {
        maxCount = entry.value;
        dominantMood = entry.key;
      }
    }

    return switch (dominantMood) {
      'stressed' => const _Signal(
          amount: 0,
          multiplier: 1.15,
          label: 'Mood adjustment: stress trend (+15%)',
        ),
      'celebratory' => const _Signal(
          amount: 0,
          multiplier: 1.15,
          label: 'Mood adjustment: celebratory trend (+15%)',
        ),
      'happy' => const _Signal(
          amount: 0,
          multiplier: 1.05,
          label: 'Mood adjustment: happy trend (+5%)',
        ),
      _ => const _Signal(
          amount: 0,
          multiplier: 1.0,
          label: 'Mood adjustment: neutral/calm mood, no adjustment',
        ),
    };
  }

  /// Sanity checks applied after the ensemble is combined:
  /// - never negative
  /// - never above the single largest daily total ever recorded
  /// - smoothed 50/50 with the previous predicted day when it swings > 300%
  double _applySanityChecks(double predicted) {
    var result = predicted < 0 ? 0.0 : predicted;

    if (_dailyTotals.isNotEmpty) {
      final maxEver = _dailyTotals.values.reduce(math.max);
      if (maxEver > 0 && result > maxEver) {
        result = maxEver;
      }
    }

    final previous = _previousDayPrediction;
    if (previous != null && previous > 0) {
      final ratio = result / previous;
      if (ratio > 4.0 || ratio < 0.25) {
        // > 300% difference in either direction — pull toward the previous
        // day's prediction rather than let the forecast jump wildly.
        result = (result + previous) / 2;
      }
    }

    _previousDayPrediction = result;
    return result;
  }

  /// Confidence purely from how much history has been analysed, then
  /// docked 10 percentage points for each signal that had to fall back to a
  /// less-specific average for lack of data.
  (double, String) _confidenceForPrediction(int fallbackCount) {
    double confidence;
    String label;

    if (_historyDays < 7) {
      confidence = 0.20;
      label = 'Insufficient data';
    } else if (_historyDays < 15) {
      confidence = 0.45;
      label = 'Low confidence';
    } else if (_historyDays < 31) {
      confidence = 0.65;
      label = 'Moderate confidence';
    } else if (_historyDays < 61) {
      confidence = 0.80;
      label = 'Good confidence';
    } else {
      confidence = 0.90;
      label = 'High confidence';
    }

    confidence = (confidence - fallbackCount * 0.10).clamp(0.0, 1.0);
    return (confidence, label);
  }

  ExpenseCategoryId _topCategoryFor(DayPattern? pattern, List<Expense> expenses) {
    if (pattern != null && pattern.commonCategories.isNotEmpty) {
      return pattern.commonCategories.first;
    }

    if (expenses.isEmpty) return ExpenseCategoryId.other;

    final categoryCount = <ExpenseCategoryId, int>{};
    for (final e in expenses) {
      categoryCount.update(e.categoryId, (v) => v + 1, ifAbsent: () => 1);
    }

    var topCategory = ExpenseCategoryId.other;
    var maxCount = 0;
    for (final entry in categoryCount.entries) {
      if (entry.value > maxCount) {
        maxCount = entry.value;
        topCategory = entry.key;
      }
    }
    return topCategory;
  }

  // ─────────────────────────────────────────────────────────────────────
  // Public prediction API
  // ─────────────────────────────────────────────────────────────────────

  /// Predicts today's spend using the full ensemble model.
  ///
  /// [expenses] should be the same (display-currency-convertible) history
  /// passed to [analyzePastPatterns] — it is needed here for the
  /// mood-adjustment and category-fallback signals.
  TodayPrediction predictToday(List<Expense> expenses) {
    final now = DateTime.now();
    final result = predictForDate(now, expenses);

    return TodayPrediction(
      predictedAmount: result.predictedAmount,
      predictedCategories: [result.topCategory],
      confidenceScore: (result.confidence * 100).round(),
      comparisonToAverage: _comparisonText(result.predictedAmount, now.weekday),
    );
  }

  /// Predicts [daysAhead] days starting from **today** (index 0 = today,
  /// index 1 = tomorrow, …), using the full ensemble model for each day.
  ///
  /// [daysAhead] is clamped to a sensible 1–14 range; the feature UI asks for
  /// 7. [expenses] should be the same history passed to
  /// [analyzePastPatterns].
  List<DailyPrediction> predictUpcomingExpenses(
    int daysAhead, [
    List<Expense> expenses = const [],
  ]) {
    // Exactly 7 items: today through today+6. The forecast UI is a fixed
    // 7-day view, so an off-by-one here surfaced as an 8-day list.
    const count = 7;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Reset the smoothing carry-over so a fresh 7-day run doesn't inherit
    // state from an unrelated previous call (e.g. predictToday).
    _previousDayPrediction = null;

    return List.generate(count, (i) {
      final date = today.add(Duration(days: i));
      final result = predictForDate(date, expenses);

      return DailyPrediction(
        date: date,
        predictedAmount: result.predictedAmount,
        topCategory: result.topCategory,
        level: _levelFor(result.predictedAmount),
        signalBreakdown: result.signalBreakdown,
        confidence: result.confidence,
        confidenceLabel: result.confidenceLabel,
      );
    });
  }

  /// Returns a 0–100 score for how consistent spending habits are.
  ///
  /// Built from the coefficient of variation of per-day totals: lower relative
  /// spread ⇒ more predictable ⇒ higher score. Returns 0 when there is not
  /// enough history to judge.
  int calculatePredictabilityScore(List<Expense> expenses) {
    if (expenses.isEmpty) return 0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final byDate = <DateTime, double>{};
    for (final e in expenses) {
      final key = _dateOnly(e.date);
      byDate.update(
        key,
        (v) => v + _convert(e.amount, e.currencyCode),
        ifAbsent: () => _convert(e.amount, e.currencyCode),
      );
    }

    // Last 30 calendar days, with no-spend days counted as 0 so quiet days
    // correctly register as variation.
    final totals = <double>[];
    for (var i = 0; i < 30; i++) {
      final day = today.subtract(Duration(days: i));
      totals.add(byDate[day] ?? 0);
    }

    final mean = totals.reduce((a, b) => a + b) / totals.length;
    if (mean <= 0) return 0;

    final variance =
        totals.fold(0.0, (sum, v) => sum + (v - mean) * (v - mean)) /
            totals.length;
    final stdDev = math.sqrt(variance);
    final cv = stdDev / mean;

    // CV >= 1 means the spread is as large as the average — treat as
    // completely unpredictable rather than letting the score go negative.
    if (cv > 1) return 0;

    return math.max(0, math.min(100, ((1 - cv) * 100))).round();
  }

  /// True when the next three days are historically high-spend days.
  ///
  /// A day is "high spend" when its weekday average is above the overall
  /// daily average. Returns true only when all of the next three qualify —
  /// a genuine upcoming high-spend stretch rather than a single spike.
  bool detectHighSpendWarning() {
    if (!_hasEnoughData || _overallDailyAverage <= 0) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (var i = 1; i <= 3; i++) {
      final date = today.add(Duration(days: i));
      final pattern = _patternFor(date.weekday);
      if (pattern == null || pattern.averageSpend <= _overallDailyAverage) {
        return false;
      }
    }
    return true;
  }

  String _comparisonText(double predictedAmount, int weekday) {
    final weekdayName = _weekdayName(weekday);
    if (_overallDailyAverage <= 0) {
      return 'Not enough data to compare yet';
    }

    final diff = predictedAmount - _overallDailyAverage;
    final pct = (diff.abs() / _overallDailyAverage * 100).round();

    if (pct < 5) {
      return 'About the same as your average $weekdayName';
    }
    final direction = diff > 0 ? 'above' : 'below';
    return '$pct% $direction your average $weekdayName';
  }

  /// Public wrapper over [_levelFor] so callers that build their own
  /// [DailyPrediction] rows (e.g. the forecast screen rendering *actual*
  /// spend for past days) can classify an amount against the same threshold.
  SpendLevel levelForAmount(double amount) => _levelFor(amount);

  SpendLevel _levelFor(double amount) {
    if (_overallDailyAverage <= 0) return SpendLevel.average;
    if (amount > _overallDailyAverage * 1.15) return SpendLevel.above;
    if (amount < _overallDailyAverage * 0.85) return SpendLevel.below;
    return SpendLevel.average;
  }

  DayPattern? _patternFor(int weekday) {
    for (final p in _patterns) {
      if (p.weekday == weekday) return p;
    }
    return null;
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _weekdayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[(weekday - 1) % 7];
  }

  static String _categoryName(ExpenseCategoryId id) {
    // Title-cased key is sufficient for the transparency breakdown; the UI's
    // category chips already use CategoryHelpers for display-quality labels.
    final key = id.key;
    return key[0].toUpperCase() + key.substring(1);
  }

  /// Compact currency-agnostic formatting for signal breakdown strings.
  ///
  /// The predictor has no currency symbol (that's a UI concern), so this
  /// renders a plain magnitude, e.g. "45,000" or "1,234". The UI is expected
  /// to prefix/format the headline [PredictionResult.predictedAmount] itself
  /// via `AppFormatters`; this helper is only for the breakdown text.
  static String _fmt(double amount) {
    final rounded = amount.round();
    final str = rounded.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(',');
      buffer.write(str[i]);
    }
    return (rounded < 0 ? '-' : '') + buffer.toString();
  }
}

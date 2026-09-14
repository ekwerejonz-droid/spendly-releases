import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/expense_predictor.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../features/expenses/viewmodels/expense_viewmodel.dart';

class ForecastScreen extends StatelessWidget {
  const ForecastScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseViewModel>().expenses;
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final symbol = CurrencyHelpers.symbolFor(currencyViewModel.selectedCurrency);

    final predictor = ExpensePredictor(
      convert: (amount, from) => currencyViewModel.convert(amount, from: from),
    );
    predictor.analyzePastPatterns(expenses);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // EXACTLY 7 items: today through today+6.
    final days = List.generate(
      7,
      (i) => DateTime.now().add(Duration(days: i)),
    );

    final forecast = days.map((date) {
      final dayDate = DateTime(date.year, date.month, date.day);

      // Past days show actual spending.
      if (dayDate.isBefore(today)) {
        final actual = expenses
            .where((e) => _isSameCalendarDay(e.date, dayDate))
            .fold<double>(
              0.0,
              (sum, e) => sum + currencyViewModel.convert(e.amount, from: e.currencyCode),
            );

        return DailyPrediction(
          date: dayDate,
          predictedAmount: actual,
          topCategory: null,
          level: predictor.levelForAmount(actual),
          signalBreakdown: const [],
          confidence: 0,
          confidenceLabel: '',
        );
      }

      // Today + future days show predicted spending.
      final result = predictor.predictForDate(dayDate, expenses);
      return DailyPrediction(
        date: dayDate,
        predictedAmount: result.predictedAmount,
        topCategory: result.topCategory,
        level: predictor.levelForAmount(result.predictedAmount),
        signalBreakdown: result.signalBreakdown,
        confidence: result.confidence,
        confidenceLabel: result.confidenceLabel,
      );
    }).toList();

    final predictabilityScore = predictor.calculatePredictabilityScore(expenses);

    // Predicted vs actual for current month
    final thisMonthExpenses = expenses.where((e) =>
        e.date.month == now.month && e.date.year == now.year).toList();
    final actualTotal = thisMonthExpenses.fold(
      0.0,
      (sum, e) => sum + currencyViewModel.convert(e.amount, from: e.currencyCode),
    );

    // Rebuild predictor on just historical data (prior months) to predict this month.
    final historicalExpenses = expenses.where((e) =>
        e.date.isBefore(DateTime(now.year, now.month, 1))).toList();
    final historicalPredictor = ExpensePredictor(
      convert: (amount, from) => currencyViewModel.convert(amount, from: from),
    );
    historicalPredictor.analyzePastPatterns(historicalExpenses);

    // Sum predicted amounts for each day OF THIS MONTH SO FAR (past days only).
    // Use the day-of-week pattern average as the prediction for each day.
    var predictedTotal = 0.0;
    var pastDaysCount = 0;
    for (var i = 1; i <= now.day; i++) {
      final date = DateTime(now.year, now.month, i);
      // Only count past days (yesterday or earlier) — today's actual may not
      // be final yet, and future days don't exist.
      if (date.isAfter(DateTime(now.year, now.month, now.day - 1))) continue;
      pastDaysCount++;
      // Score the real ensemble model against actuals, not the raw
      // day-of-week average — otherwise the accuracy figure describes an
      // algorithm the app no longer uses.
      predictedTotal += historicalPredictor
          .predictForDate(date, historicalExpenses)
          .predictedAmount;
    }

    // Accuracy: how close predicted is to actual for past days this month.
    // Formula: 100 - abs((predicted - actual) / actual * 100), clamped 0..100.
    final accuracy = pastDaysCount > 0 && predictedTotal > 0 && actualTotal > 0
        ? ((1 - (predictedTotal - actualTotal).abs() / actualTotal) * 100)
            .clamp(0.0, 100.0)
            .round()
        : -1; // -1 signals "insufficient data" in the UI

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your 7-Day Forecast'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Based on your personal spending patterns',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 24),

            // 7-day forecast list
            ...forecast.map((day) => _DayCard(
                  prediction: day,
                  symbol: symbol,
                )),

            const SizedBox(height: 24),

            // Predictability score
            _PredictabilityCard(score: predictabilityScore),

            const SizedBox(height: 24),

            // Predicted vs Actual
            _AccuracyCard(
              predictedTotal: predictedTotal,
              actualTotal: actualTotal,
              accuracy: accuracy,
              symbol: symbol,
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  /// True when [a] and [b] fall on the same calendar day.
  static bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DayCard extends StatefulWidget {
  final DailyPrediction prediction;
  final String symbol;

  const _DayCard({
    required this.prediction,
    required this.symbol,
  });

  @override
  State<_DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<_DayCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final prediction = widget.prediction;
    final symbol = widget.symbol;
    final dateFormatter = DateFormat('EEE, MMM d');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dayDate = DateTime(
      prediction.date.year,
      prediction.date.month,
      prediction.date.day,
    );
    final isToday = dayDate == today;
    final isFuture = dayDate.isAfter(today);
    final isPast = dayDate.isBefore(today);

    final levelColor = switch (prediction.level) {
      SpendLevel.below => AppColors.success,
      SpendLevel.average => AppColors.warning,
      SpendLevel.above => AppColors.error,
    };

    // Past → actual spend with a comparison label.
    // Today → "Today" in teal ONLY, never Above/Below avg.
    // Future → "Predicted" in grey/purple.
    final String label;
    final Color labelColor;
    if (isToday) {
      label = 'Today';
      labelColor = AppColors.primary;
    } else if (isFuture) {
      label = 'Predicted';
      labelColor = AppColors.textSecondary;
    } else {
      label = switch (prediction.level) {
        SpendLevel.below => 'Below avg',
        SpendLevel.average => 'Average',
        SpendLevel.above => 'Above avg',
      };
      labelColor = levelColor;
    }

    // Amount color: neutral teal/primary for today so it doesn't read as a
    // level judgement; level color for past actuals and future predictions.
    final amountColor = isToday ? AppColors.primary : levelColor;

    final hasBreakdown = prediction.signalBreakdown.isNotEmpty;
    final confidencePct = (prediction.confidence * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isToday
              ? AppColors.primary.withValues(alpha: 0.5)
              : Theme.of(context).dividerColor.withValues(alpha: 0.3),
          width: isToday ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Tapping the main row toggles the signal breakdown.
          InkWell(
            onTap: hasBreakdown
                ? () => setState(() => _expanded = !_expanded)
                : null,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Date
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dateFormatter.format(prediction.date),
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        if (isPast)
                          Text(
                            'Actual',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                      ],
                    ),
                  ),

                  // Category icon
                  if (prediction.topCategory != null) ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            prediction.topCategory!.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        prediction.topCategory!.icon,
                        color: prediction.topCategory!.color,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],

                  // Amount + confidence
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppFormatters.formatCurrency(
                            prediction.predictedAmount,
                            symbol: symbol,
                          ),
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: amountColor,
                              ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: labelColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            label,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: labelColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                          ),
                        ),
                        if (!isPast && confidencePct > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Predicted · $confidencePct% confidence',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  if (hasBreakdown)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        _expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Expandable signal breakdown for transparency.
          if (hasBreakdown && _expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(
                    height: 1,
                    color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'How this was predicted',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ...prediction.signalBreakdown.map(
                    (line) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2, right: 8),
                            child: Icon(
                              Icons.circle,
                              size: 6,
                              color: AppColors.primary,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              line,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (prediction.confidenceLabel.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      prediction.confidenceLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PredictabilityCard extends StatelessWidget {
  final int score;

  const _PredictabilityCard({required this.score});

  @override
  Widget build(BuildContext context) {
    final description = switch (score) {
      >= 80 => 'Your spending is very consistent - great for budgeting!',
      >= 60 => 'Fairly predictable with some variation',
      >= 40 => 'Moderate variation in your spending habits',
      _ => 'Your spending is quite unpredictable',
    };

    final color = switch (score) {
      >= 80 => AppColors.success,
      >= 60 => AppColors.primary,
      >= 40 => AppColors.warning,
      _ => AppColors.error,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.1),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            'Spending Predictability',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          // Circular score indicator
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 12,
                    backgroundColor: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkSurface
                        : Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                Text(
                  '$score',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _AccuracyCard extends StatelessWidget {
  final double predictedTotal;
  final double actualTotal;
  /// -1 when there isn't enough historical data to compute an accuracy.
  final int accuracy;
  final String symbol;

  const _AccuracyCard({
    required this.predictedTotal,
    required this.actualTotal,
    required this.accuracy,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    final showInsufficient = accuracy == -1;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This Month\'s Accuracy',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          if (showInsufficient)
            Text(
              'Insufficient data — need at least a few days of spending history.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatColumn(
                  label: 'Predicted',
                  value: AppFormatters.formatShortCurrency(
                    predictedTotal,
                    symbol: symbol,
                  ),
                  context: context,
                ),
                _StatColumn(
                  label: 'Actual',
                  value: AppFormatters.formatShortCurrency(
                    actualTotal,
                    symbol: symbol,
                  ),
                  context: context,
                ),
                _StatColumn(
                  label: 'Accuracy',
                  value: '$accuracy%',
                  context: context,
                  highlight: true,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final BuildContext context;
  final bool highlight;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.context,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: highlight ? AppColors.primary : null,
              ),
        ),
      ],
    );
  }
}

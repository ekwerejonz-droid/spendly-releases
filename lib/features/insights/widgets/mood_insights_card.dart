import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../models/expense.dart';
import '../../../models/expense_category.dart';
import '../../../models/mood.dart';

/// A dedicated "Mood & Spending" insight card for the Insights tab.
///
/// Appears only when at least 3 expenses have mood tags. Produces warm,
/// empathetic insights — never judgmental — that help users understand how
/// their emotions relate to their spending patterns.
class MoodInsightsCard extends StatelessWidget {
  final List<Expense> expenses;

  const MoodInsightsCard({super.key, required this.expenses});

  /// Filter to only expenses that carry a mood tag.
  List<Expense> get _moodExpenses =>
      expenses.where((e) => e.mood != null && e.mood!.isNotEmpty).toList();

  bool get _hasEnoughData => _moodExpenses.length >= 3;

  @override
  Widget build(BuildContext context) {
    if (!_hasEnoughData) return const SizedBox.shrink();

    final currencyViewModel = context.watch<CurrencyViewModel>();
    final displaySymbol =
        CurrencyHelpers.symbolFor(currencyViewModel.selectedCurrency);

    final moodInsights = _generateInsights(displaySymbol, currencyViewModel);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mood, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Mood & Spending',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'How your feelings connect with your spending',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          // Mood breakdown list
          ...moodInsights.map((insight) => _InsightRow(
                mood: insight.mood,
                totalAmount: insight.totalAmount,
                avgAmount: insight.avgAmount,
                percentage: insight.percentage,
                symbol: displaySymbol,
              )),
          const SizedBox(height: 16),
          // Extra insights if we have data
          if (_moodExpenses.length >= 5) ...[
            _ExtraInsight(
              moodExpenses: _moodExpenses,
              currencyViewModel: currencyViewModel,
              symbol: displaySymbol,
            ),
          ],
        ],
      ),
    );
  }

  /// Generates per-mood totals and averages in the display currency.
  List<_MoodInsightData> _generateInsights(
    String symbol,
    CurrencyViewModel currencyViewModel,
  ) {
    final byMood = <Mood, List<Expense>>{};
    for (final expense in _moodExpenses) {
      final mood = MoodX.fromKey(expense.mood);
      if (mood == null) continue;
      byMood.putIfAbsent(mood, () => []).add(expense);
    }

    final totalAll = _moodExpenses.fold(
      0.0,
      (sum, e) => sum + currencyViewModel.convert(e.amount, from: e.currencyCode),
    );

    final result = <_MoodInsightData>[];
    for (final mood in Mood.values) {
      final exps = byMood[mood];
      if (exps == null || exps.isEmpty) continue;

      final total = exps.fold(
        0.0,
        (sum, e) => sum + currencyViewModel.convert(e.amount, from: e.currencyCode),
      );
      final avg = total / exps.length;
      final pct = totalAll > 0 ? (total / totalAll * 100) : 0.0;

      result.add(_MoodInsightData(
        mood: mood,
        totalAmount: total,
        avgAmount: avg,
        expenseCount: exps.length,
        percentage: pct,
      ));
    }

    // Sort by total amount descending
    result.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return result;
  }
}

/// Data bundle for a single mood's spending breakdown.
class _MoodInsightData {
  final Mood mood;
  final double totalAmount;
  final double avgAmount;
  final int expenseCount;
  final double percentage;

  const _MoodInsightData({
    required this.mood,
    required this.totalAmount,
    required this.avgAmount,
    required this.expenseCount,
    required this.percentage,
  });
}

/// A single row in the mood breakdown list.
class _InsightRow extends StatelessWidget {
  final Mood mood;
  final double totalAmount;
  final double avgAmount;
  final double percentage;
  final String symbol;

  const _InsightRow({
    required this.mood,
    required this.totalAmount,
    required this.avgAmount,
    required this.percentage,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          // Emoji
          SizedBox(
            width: 36,
            child: Text(
              mood.emoji,
              style: const TextStyle(fontSize: 22),
            ),
          ),
          // Mood name and average
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mood.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  'avg ${AppFormatters.formatCurrency(avgAmount, symbol: symbol)} per purchase',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          // Total and percentage
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormatters.formatCurrency(totalAmount, symbol: symbol),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(
                '${percentage.round()}%',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primary,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Additional contextual insights beyond the basic breakdown.
class _ExtraInsight extends StatelessWidget {
  final List<Expense> moodExpenses;
  final CurrencyViewModel currencyViewModel;
  final String symbol;

  const _ExtraInsight({
    required this.moodExpenses,
    required this.currencyViewModel,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    // Find the mood with the highest average spend
    final byMood = <Mood, List<Expense>>{};
    for (final expense in moodExpenses) {
      final mood = MoodX.fromKey(expense.mood);
      if (mood != null) {
        byMood.putIfAbsent(mood, () => []).add(expense);
      }
    }

    if (byMood.isEmpty) return const SizedBox.shrink();

    // Calculate averages
    Mood? highestAvgMood;
    double highestAvg = 0;

    for (final entry in byMood.entries) {
      final total = entry.value.fold(
        0.0,
        (sum, e) => sum + currencyViewModel.convert(e.amount, from: e.currencyCode),
      );
      final avg = total / entry.value.length;
      if (avg > highestAvg) {
        highestAvg = avg;
        highestAvgMood = entry.key;
      }
    }

    // Get category breakdown for top mood
    if (highestAvgMood == null) return const SizedBox.shrink();

    final topMoodExpenses = byMood[highestAvgMood]!;
    final byCategory = <ExpenseCategoryId, double>{};
    for (final e in topMoodExpenses) {
      final converted = currencyViewModel.convert(e.amount, from: e.currencyCode);
      byCategory[e.categoryId] = (byCategory[e.categoryId] ?? 0) + converted;
    }

    ExpenseCategoryId? topCategory;
    double topCategoryAmount = 0;
    for (final entry in byCategory.entries) {
      if (entry.value > topCategoryAmount) {
        topCategoryAmount = entry.value;
        topCategory = entry.key;
      }
    }

    // Only show if we have enough data
    if (topCategory == null) return const SizedBox.shrink();

    final categoryLabel = topCategory.label;

    // Warm, empathetic insight text
    final insightText =
        'When you feel ${highestAvgMood.label.toLowerCase()}, '
        'you tend to spend an average of '
        '${AppFormatters.formatCurrency(highestAvg, symbol: symbol)} '
        'on ${categoryLabel.toLowerCase()}.';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            highestAvgMood.emoji,
            style: const TextStyle(fontSize: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              insightText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
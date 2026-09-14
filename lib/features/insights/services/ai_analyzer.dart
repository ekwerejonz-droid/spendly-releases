import 'package:flutter/material.dart';

import '../../../core/constants/categories.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/expense.dart';
import '../../../models/expense_category.dart';
import '../models/insight.dart';

/// Converts [amount] out of [fromCurrency] into the display currency.
/// Implementations should return [amount] unchanged when no rate is available.
typedef InsightAmountConverter = double Function(
  double amount,
  String fromCurrency,
);

/// A lightweight on-device spending analyzer. Produces a set of [Insight]s from
/// a list of [Expense]s — no external API or model calls involved.
///
/// Every expense is FX-converted out of its own stored `currencyCode` into the
/// active display currency *before* any aggregation, so all figures in the
/// returned insights are real converted values in [symbol] — never raw
/// stored-currency amounts.
class AIAnalyzer {
  const AIAnalyzer._();

  /// Restates every expense in the display currency so all downstream
  /// aggregation (totals, averages, category splits) is currency-coherent.
  static List<Expense> _toDisplayCurrency(
    List<Expense> expenses,
    InsightAmountConverter? convert,
  ) {
    if (convert == null) return expenses;
    return expenses
        .map((e) => e.copyWith(amount: convert(e.amount, e.currencyCode)))
        .toList();
  }

  static const _weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Generates the full ordered list of insights for the insights screen.
  ///
  /// [convert] restates each expense from its stored currency into the display
  /// currency before any maths runs. [baseCurrency] names the currency that
  /// [budgets] amounts are stored in, so budget comparisons happen in the same
  /// currency as the converted spend.
  static List<Insight> generate(
    List<Expense> rawExpenses, {
    required String symbol,
    Map<ExpenseCategoryId, double> budgets = const {},
    InsightAmountConverter? convert,
    String baseCurrency = 'USD',
  }) {
    if (rawExpenses.isEmpty) return const [];

    final expenses = _toDisplayCurrency(rawExpenses, convert);

    // Budgets are stored in the user's base currency — convert them too or
    // the over/under-budget comparisons would mix currencies.
    final convertedBudgets = convert == null
        ? budgets
        : <ExpenseCategoryId, double>{
            for (final e in budgets.entries)
              e.key: convert(e.value, baseCurrency),
          };

    final now = DateTime.now();
    final monthExpenses = expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .toList();

    final insights = <Insight>[];

    // Always available, even with no current-month spend yet.
    _addTrackingStreak(insights, expenses, now);

    if (monthExpenses.isEmpty) {
      insights.add(const Insight(
        icon: Icons.calendar_today_rounded,
        title: 'No spending yet this month',
        message: 'Add an expense to unlock this month\'s insights.',
        severity: InsightSeverity.info,
      ));
      return insights;
    }

    final monthTotal = monthExpenses.fold(0.0, (s, e) => s + e.amount);

    _addSpendingVelocity(insights, monthTotal, now, symbol);
    _addTopCategories(insights, monthExpenses, monthTotal, symbol);
    _addBiggestExpense(insights, monthExpenses, symbol);
    _addBusiestDay(insights, monthExpenses, symbol);
    _addWeekendVsWeekday(insights, monthExpenses);
    _addMonthOverMonth(insights, expenses, monthTotal, now, symbol);
    _addBudgetStatus(insights, monthExpenses, convertedBudgets, symbol);
    _addUnusualSpending(insights, monthExpenses, monthTotal, symbol);

    return insights;
  }

  // --- Individual insight builders ----------------------------------------

  static void _addSpendingVelocity(
    List<Insight> out,
    double monthTotal,
    DateTime now,
    String symbol,
  ) {
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final dailyAvg = monthTotal / now.day;
    final projected = dailyAvg * daysInMonth;

    out.add(Insight(
      icon: Icons.speed_rounded,
      title: 'Spending velocity',
      message:
          'At ${AppFormatters.formatCurrency(dailyAvg, symbol: symbol)}/day, '
          'you\'re on track to spend about '
          '${AppFormatters.formatCurrency(projected, symbol: symbol)} '
          'by month end.',
      severity: InsightSeverity.info,
    ));
  }

  static void _addTopCategories(
    List<Insight> out,
    List<Expense> monthExpenses,
    double monthTotal,
    String symbol,
  ) {
    final breakdown = _categoryBreakdown(monthExpenses);
    if (breakdown.isEmpty || monthTotal <= 0) return;

    final sorted = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(3).toList();

    final lines = top.map((e) {
      final pct = (e.value / monthTotal * 100).round();
      return '• ${e.key.label}: '
          '${AppFormatters.formatCurrency(e.value, symbol: symbol)} ($pct%)';
    }).join('\n');

    out.add(Insight(
      icon: Icons.pie_chart_rounded,
      title: 'Top ${top.length} categories',
      message: lines,
      severity: InsightSeverity.info,
    ));
  }

  static void _addBiggestExpense(
    List<Insight> out,
    List<Expense> monthExpenses,
    String symbol,
  ) {
    final biggest =
        monthExpenses.reduce((a, b) => a.amount >= b.amount ? a : b);
    final desc =
        biggest.description.trim().isEmpty ? 'Untitled' : biggest.description;

    out.add(Insight(
      icon: Icons.trending_up_rounded,
      title: 'Biggest expense this month',
      message: '$desc — '
          '${AppFormatters.formatCurrency(biggest.amount, symbol: symbol)} '
          'on ${AppFormatters.formatDate(biggest.date)}.',
      severity: InsightSeverity.info,
    ));
  }

  static void _addBusiestDay(
    List<Insight> out,
    List<Expense> monthExpenses,
    String symbol,
  ) {
    final byWeekday = <int, double>{};
    for (final e in monthExpenses) {
      byWeekday[e.date.weekday] = (byWeekday[e.date.weekday] ?? 0) + e.amount;
    }
    if (byWeekday.isEmpty) return;

    final top = byWeekday.entries.reduce((a, b) => a.value > b.value ? a : b);
    out.add(Insight(
      icon: Icons.event_rounded,
      title: 'Your biggest spending day',
      message: '${_weekdayNames[top.key - 1]} is when you spend most — '
          '${AppFormatters.formatCurrency(top.value, symbol: symbol)} total '
          'this month.',
      severity: InsightSeverity.info,
    ));
  }

  static void _addWeekendVsWeekday(
    List<Insight> out,
    List<Expense> monthExpenses,
  ) {
    final weekend = monthExpenses
        .where((e) => e.date.isWeekend)
        .fold(0.0, (s, e) => s + e.amount);
    final weekday = monthExpenses
        .where((e) => !e.date.isWeekend)
        .fold(0.0, (s, e) => s + e.amount);
    if (weekend <= 0 || weekday <= 0) return;

    // Normalise to a per-day average (roughly 8 weekend days, 22 weekdays).
    final weekendAvg = weekend / 8;
    final weekdayAvg = weekday / 22;
    if (weekdayAvg <= 0) return;

    if (weekendAvg > weekdayAvg) {
      final pct = ((weekendAvg - weekdayAvg) / weekdayAvg * 100).round();
      out.add(Insight(
        icon: Icons.weekend_rounded,
        title: 'Weekends cost more',
        message: 'You spend about $pct% more per day on weekends than on '
            'weekdays.',
        severity: pct >= 40 ? InsightSeverity.warning : InsightSeverity.info,
      ));
    } else {
      final pct = ((weekdayAvg - weekendAvg) / weekdayAvg * 100).round();
      out.add(Insight(
        icon: Icons.work_outline_rounded,
        title: 'Weekdays cost more',
        message: 'Your weekday spending runs about $pct% higher per day than '
            'weekends.',
        severity: InsightSeverity.info,
      ));
    }
  }

  static void _addMonthOverMonth(
    List<Insight> out,
    List<Expense> allExpenses,
    double monthTotal,
    DateTime now,
    String symbol,
  ) {
    final prev = now.previousMonth();
    final prevTotal = allExpenses
        .where((e) => e.date.month == prev.month && e.date.year == prev.year)
        .fold(0.0, (s, e) => s + e.amount);
    if (prevTotal <= 0) return;

    final change = ((monthTotal - prevTotal) / prevTotal * 100).round();
    if (change > 5) {
      out.add(Insight(
        icon: Icons.arrow_upward_rounded,
        title: 'Up vs last month',
        message: 'You\'ve spent $change% more than the same point last month '
            '(${AppFormatters.formatCurrency(prevTotal, symbol: symbol)} total '
            'last month).',
        severity: InsightSeverity.warning,
      ));
    } else if (change < -5) {
      out.add(Insight(
        icon: Icons.arrow_downward_rounded,
        title: 'Down vs last month',
        message: 'Nice — you\'re spending ${change.abs()}% less than last '
            'month so far.',
        severity: InsightSeverity.positive,
      ));
    } else {
      out.add(Insight(
        icon: Icons.horizontal_rule_rounded,
        title: 'Steady spending',
        message: 'Your spending is about the same as last month.',
        severity: InsightSeverity.info,
      ));
    }
  }

  static void _addBudgetStatus(
    List<Insight> out,
    List<Expense> monthExpenses,
    Map<ExpenseCategoryId, double> budgets,
    String symbol,
  ) {
    if (budgets.isEmpty) return;

    final spendByCategory = _categoryBreakdown(monthExpenses);
    var anyOver = false;

    for (final entry in budgets.entries) {
      final limit = entry.value;
      if (limit <= 0) continue;
      final spent = spendByCategory[entry.key] ?? 0;
      final ratio = spent / limit;

      if (ratio > 1) {
        anyOver = true;
        final over = spent - limit;
        out.add(Insight(
          icon: Icons.warning_amber_rounded,
          title: '${entry.key.label} over budget',
          message: 'You\'ve spent '
              '${AppFormatters.formatCurrency(spent, symbol: symbol)} of your '
              '${AppFormatters.formatCurrency(limit, symbol: symbol)} '
              '${entry.key.label} budget — '
              '${AppFormatters.formatCurrency(over, symbol: symbol)} over.',
          severity: InsightSeverity.alert,
        ));
      } else if (ratio >= 0.8) {
        anyOver = true;
        final pct = (ratio * 100).round();
        out.add(Insight(
          icon: Icons.notifications_active_rounded,
          title: '${entry.key.label} budget almost used',
          message: 'You\'ve used $pct% of your ${entry.key.label} budget '
              '(${AppFormatters.formatCurrency(spent, symbol: symbol)} of '
              '${AppFormatters.formatCurrency(limit, symbol: symbol)}).',
          severity: InsightSeverity.warning,
        ));
      }
    }

    if (!anyOver) {
      out.add(const Insight(
        icon: Icons.check_circle_rounded,
        title: 'Budgets on track',
        message: 'Every category with a budget is comfortably within its '
            'limit. Keep it up!',
        severity: InsightSeverity.positive,
      ));
    }
  }

  static void _addUnusualSpending(
    List<Insight> out,
    List<Expense> monthExpenses,
    double monthTotal,
    String symbol,
  ) {
    if (monthTotal <= 0) return;

    final biggest =
        monthExpenses.reduce((a, b) => a.amount >= b.amount ? a : b);
    final share = biggest.amount / monthTotal;
    if (share <= 0.3) return;

    final pct = (share * 100).round();
    final desc =
        biggest.description.trim().isEmpty ? 'a single expense' : biggest.description;
    out.add(Insight(
      icon: Icons.priority_high_rounded,
      title: 'Unusually large expense',
      message: '"$desc" alone is $pct% of your total spend this month '
          '(${AppFormatters.formatCurrency(biggest.amount, symbol: symbol)}).',
      severity: InsightSeverity.alert,
    ));
  }

  static void _addTrackingStreak(
    List<Insight> out,
    List<Expense> allExpenses,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);

    // Track which calendar days have at least one expense.
    final daysWithExpense = allExpenses
        .map((e) => DateTime(e.date.year, e.date.month, e.date.day))
        .toSet();

    if (daysWithExpense.isEmpty) return;

    // Find the most recent expense day.
    final latest = daysWithExpense
        .reduce((a, b) => a.isAfter(b) ? a : b);

    final daysSinceLatest = today.difference(latest).inDays;

    if (daysSinceLatest > 0) {
      out.add(Insight(
        icon: Icons.event_busy_rounded,
        title: 'Days since last expense',
        message: 'You haven\'t added an expense in $daysSinceLatest '
            '${daysSinceLatest == 1 ? 'day' : 'days'}.' ,
        severity: InsightSeverity.warning,
      ));
      return;
    }

    // Compute a consecutive streak ending today.
    var streak = 0;
    var cursor = today;
    while (daysWithExpense.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    out.add(Insight(
      icon: Icons.local_fire_department_rounded,
      title: 'Tracking streak',
      message: streak <= 1
          ? 'You\'ve started tracking today. Keep it up!'
          : 'You\'ve been tracking for $streak days straight — nice work.',
      severity: InsightSeverity.positive,
    ));
  }

  // --- Helpers -------------------------------------------------------------

  static Map<ExpenseCategoryId, double> _categoryBreakdown(
    List<Expense> expenses,
  ) {
    final breakdown = <ExpenseCategoryId, double>{};
    for (final e in expenses) {
      breakdown[e.categoryId] = (breakdown[e.categoryId] ?? 0) + e.amount;
    }
    return breakdown;
  }

  /// Overspending alerts shown at the top of Insights, before regular insights.
  ///
  /// Evaluates four conditions:
  /// 1. Total spend >= 80% of monthly budget → warning
  /// 2. Total spend >= 100% of monthly budget → critical
  /// 3. Any single expense > 40% of remaining budget → alert
  /// 4. Any single category > 90% of its proportional share → warning
  ///
  /// Returns empty when no conditions are met.
  static List<Insight> generateOverspendingAlerts(
    List<Expense> rawExpenses, {
    required String symbol,
    Map<ExpenseCategoryId, double> budgets = const {},
    InsightAmountConverter? convert,
    String baseCurrency = 'USD',
  }) {
    if (rawExpenses.isEmpty) return const [];

    final expenses = _toDisplayCurrency(rawExpenses, convert);
    final convertedBudgets = convert == null
        ? budgets
        : <ExpenseCategoryId, double>{
            for (final e in budgets.entries)
              e.key: convert(e.value, baseCurrency),
          };

    final now = DateTime.now();
    final monthExpenses = expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .toList();
    if (monthExpenses.isEmpty) return const [];

    final monthTotal = monthExpenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalBudget = convertedBudgets.values.fold(0.0, (sum, b) => sum + b);
    final breakdown = _categoryBreakdown(monthExpenses);

    final alerts = <Insight>[];

    // Condition 1 & 2: Total spend vs budget
    if (totalBudget > 0) {
      final ratio = monthTotal / totalBudget;
      final remaining = totalBudget - monthTotal;

      if (ratio >= 1.0) {
        // Condition 2: Budget exceeded
        final overage = monthTotal - totalBudget;
        alerts.add(Insight(
          icon: Icons.warning_rounded,
          title: 'Budget Exceeded',
          message: 'You\'ve spent ${AppFormatters.formatCurrency(monthTotal, symbol: symbol)} of your '
              '${AppFormatters.formatCurrency(totalBudget, symbol: symbol)} budget. '
              'You are ${AppFormatters.formatCurrency(overage, symbol: symbol)} over budget.',
          severity: InsightSeverity.alert,
          type: InsightType.overspendingAlert,
        ));
      } else if (ratio >= 0.8) {
        // Condition 1: Budget 80% used
        alerts.add(Insight(
          icon: Icons.warning_amber_rounded,
          title: 'Budget 80% Used',
          message: 'You\'ve spent ${AppFormatters.formatCurrency(monthTotal, symbol: symbol)} of your '
              '${AppFormatters.formatCurrency(totalBudget, symbol: symbol)} budget. '
              '${AppFormatters.formatCurrency(remaining, symbol: symbol)} remaining this month.',
          severity: InsightSeverity.warning,
          type: InsightType.overspendingAlert,
        ));
      }

      // Condition 3: Any single expense > 40% of remaining budget
      if (remaining > 0) {
        for (final expense in monthExpenses) {
          final expensePercent = (expense.amount / remaining * 100);
          if (expensePercent > 40) {
            final desc = expense.description.trim().isEmpty
                ? 'An expense'
                : expense.description;
            alerts.add(Insight(
              icon: Icons.shopping_cart_checkout_rounded,
              title: 'Large Purchase Alert',
              message: '$desc used ${expensePercent.toStringAsFixed(0)}% of your '
                  'remaining budget.',
              severity: InsightSeverity.alert,
              type: InsightType.overspendingAlert,
            ));
            break; // Only show once
          }
        }
      }
    }

    // Condition 4: Any single category > 90% of its proportional share
    if (totalBudget > 0 && breakdown.isNotEmpty) {
      for (final entry in breakdown.entries) {
        final categoryBudget = convertedBudgets[entry.key];
        if (categoryBudget == null || categoryBudget <= 0) continue;

        // "Proportional share" for a category is its own budget share.
        final categoryPercent = (entry.value / categoryBudget * 100);

        if (categoryPercent > 90) {
          alerts.add(Insight(
            icon: Icons.category_rounded,
            title: '${entry.key.label} Spending High',
            message: 'You\'ve used '
                '${categoryPercent.toStringAsFixed(0)}% of your '
                '${entry.key.label} budget share this month.',
            severity: InsightSeverity.warning,
            type: InsightType.overspendingAlert,
          ));
        }
      }
    }

    return alerts;
  }

  /// Savings-opportunity insights for the dedicated Insights section.
  ///
  /// Produces 2–3 cards: a cooking-at-home suggestion for Food, a 3-month
  /// average comparison for any category 20%+ above its rolling average, and
  /// a generic trim suggestion for the largest remaining category.
  static List<Insight> generateSavingsOpportunities(
    List<Expense> rawExpenses, {
    required String symbol,
    InsightAmountConverter? convert,
  }) {
    if (rawExpenses.isEmpty) return const [];

    final expenses = _toDisplayCurrency(rawExpenses, convert);
    final now = DateTime.now();
    final monthExpenses = expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .toList();
    if (monthExpenses.isEmpty) return const [];

    final thisMonth = _categoryBreakdown(monthExpenses);
    final opportunities = <Insight>[];

    // 1. Food cooking-at-home suggestion.
    final foodSpend = thisMonth[ExpenseCategoryId.food] ?? 0;
    if (foodSpend > 0) {
      final saving = foodSpend * 0.3;
      opportunities.add(Insight(
        icon: Icons.lightbulb_outline_rounded,
        title: '💡 Cook at home more often',
        message:
            'You spent ${AppFormatters.formatCurrency(foodSpend, symbol: symbol)} '
            'on Food this month. Cooking at home 3 days a week could save '
            '${AppFormatters.formatCurrency(saving, symbol: symbol)} monthly.',
        severity: InsightSeverity.positive,
        type: InsightType.savingsOpportunity,
      ));
    }

    // 2. Categories 20%+ above their 3-month average.
    for (final category in ExpenseCategoryId.values) {
      if (opportunities.length >= 3) break;
      if (category == ExpenseCategoryId.food &&
          opportunities.any((i) => i.type == InsightType.savingsOpportunity)) {
        // Food already has a dedicated cooking-at-home insight.
        continue;
      }

      final current = thisMonth[category] ?? 0;
      if (current <= 0) continue;

      final avg = _threeMonthAverage(expenses, category, now);
      if (avg <= 0) continue;

      final above = ((current - avg) / avg * 100).round();
      if (above >= 20) {
        final saving = current - avg;
        opportunities.add(Insight(
          icon: Icons.lightbulb_outline_rounded,
          title: '💡 ${category.label} above average',
          message:
              'Your ${category.label} spend is $above% above your 3-month '
              'average. Cutting back could free up '
              '${AppFormatters.formatCurrency(saving, symbol: symbol)}.',
          severity: InsightSeverity.positive,
          type: InsightType.savingsOpportunity,
        ));
      }
    }

    // 3. Generic trim on the largest remaining category if we still have room.
    if (opportunities.length < 2 && thisMonth.isNotEmpty) {
      final top = thisMonth.entries.reduce((a, b) => a.value > b.value ? a : b);
      final alreadyCovered = opportunities.any(
        (i) => i.message.contains(top.key.label),
      );
      if (!alreadyCovered && top.value > 0) {
        final saving = top.value * 0.2;
        opportunities.add(Insight(
          icon: Icons.lightbulb_outline_rounded,
          title: '💡 Trim ${top.key.label} by 20%',
          message:
              'If you trimmed ${top.key.label} by 20%, you\'d save about '
              '${AppFormatters.formatCurrency(saving, symbol: symbol)} a month.',
          severity: InsightSeverity.positive,
          type: InsightType.savingsOpportunity,
        ));
      }
    }

    return opportunities.take(3).toList();
  }

  /// Average monthly spend for [category] across the previous 3 full months.
  static double _threeMonthAverage(
    List<Expense> expenses,
    ExpenseCategoryId category,
    DateTime now,
  ) {
    var cursor = now.previousMonth();
    var total = 0.0;
    var monthsWithSpend = 0;
    for (var i = 0; i < 3; i++) {
      final monthTotal = expenses
          .where(
            (e) =>
                e.categoryId == category &&
                e.date.month == cursor.month &&
                e.date.year == cursor.year,
          )
          .fold(0.0, (s, e) => s + e.amount);
      if (monthTotal > 0) monthsWithSpend++;
      total += monthTotal;
      cursor = cursor.previousMonth();
    }
    if (monthsWithSpend == 0) return 0;
    return total / 3;
  }

  /// A short natural-language summary of this month's spending, in [symbol].
  static String plainEnglishSummary(
    List<Expense> rawExpenses, {
    required String symbol,
    InsightAmountConverter? convert,
  }) {
    if (rawExpenses.isEmpty) {
      return 'You have not recorded any expenses yet. Start tracking to see '
          'your spending patterns!';
    }

    final expenses = _toDisplayCurrency(rawExpenses, convert);

    final now = DateTime.now();
    final month = expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .toList();

    if (month.isEmpty) return 'No expenses recorded for this month yet.';

    final total = month.fold(0.0, (s, e) => s + e.amount);
    final count = month.length;
    final avg = total / count;

    final breakdown = _categoryBreakdown(month);
    final top = breakdown.entries.isNotEmpty
        ? breakdown.entries.reduce((a, b) => a.value > b.value ? a : b)
        : null;

    final buffer = StringBuffer(
        'This month you spent ${AppFormatters.formatCurrency(total, symbol: symbol)} '
        'across $count ${count == 1 ? 'transaction' : 'transactions'}. ');
    if (top != null && total > 0) {
      final pct = (top.value / total * 100).round();
      buffer.write('Your largest category is ${top.key.label} '
          '(${AppFormatters.formatCurrency(top.value, symbol: symbol)}, $pct%). ');
    }
    buffer.write('Your average transaction is '
        '${AppFormatters.formatCurrency(avg, symbol: symbol)}.');
    return buffer.toString();
  }
}

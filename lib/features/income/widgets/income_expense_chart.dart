import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../expenses/viewmodels/expense_viewmodel.dart';
import '../viewmodels/income_viewmodel.dart';

class IncomeExpenseChart extends StatelessWidget {
  final String? displayCurrency;
  const IncomeExpenseChart({super.key, this.displayCurrency});

  @override
  Widget build(BuildContext context) {
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final activeCurrency = displayCurrency ?? currencyViewModel.selectedCurrency;
    final symbol = CurrencyHelpers.symbolFor(activeCurrency);

    final incomeViewModel = context.watch<IncomeViewModel>();
    final expenseViewModel = context.watch<ExpenseViewModel>();

    final now = DateTime.now();

    // Convert an amount into the ACTIVE display currency (the session dropdown
    // value), not the app-wide selected currency. `CurrencyViewModel.convert`
    // always targets the global `selectedCurrency`, so it cannot be used here:
    // it would convert to the wrong currency while the labels below still show
    // `activeCurrency`'s symbol. `convertNullable` lets us name the target
    // explicitly, matching how the individual entry cards convert.
    double toActive(double amount, String from) {
      final converted = currencyViewModel.convertNullable(
        amount: amount,
        from: from,
        to: activeCurrency,
      );
      return converted ?? amount;
    }

    // Convert each income entry from its stored currency into the active
    // display currency so the chart always shows figures in one currency.
    final income = incomeViewModel.monthlyTotalConverted(toActive);

    final expenses = expenseViewModel.expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .fold(0.0, (total, e) => total + toActive(e.amount, e.currencyCode));

    final net = income - expenses;
    final isSurplus = net >= 0;

    // Check if end of month (last 3 days)
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0).day;
    final isEndOfMonth = (lastDayOfMonth - now.day) <= 3;

    final savingsRate = income > 0 ? ((income - expenses) / income * 100).clamp(0, 100) : 0.0;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Income vs Expenses',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          // Bar Chart Visualization
          SizedBox(
            height: 120,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Income Bar
                _Bar(
                  label: 'Income',
                  amount: income,
                  color: AppColors.success,
                  symbol: symbol,
                  maxAmount: (income > expenses ? income : expenses),
                ),
                // Expenses Bar
                _Bar(
                  label: 'Expenses',
                  amount: expenses,
                  color: AppColors.error,
                  symbol: symbol,
                  maxAmount: (income > expenses ? income : expenses),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          // Text Summary
          Text(
            'This month: Income ${AppFormatters.formatCurrency(income, symbol: symbol)} · Expenses ${AppFormatters.formatCurrency(expenses, symbol: symbol)} · Net ${isSurplus ? '+' : ''}${AppFormatters.formatCurrency(net, symbol: symbol)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isSurplus ? AppColors.success : AppColors.error,
            ),
          ),
          const SizedBox(height: 8),
          // Net Surplus/Deficit Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: (isSurplus ? AppColors.success : AppColors.error).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isSurplus
                  ? 'Net Surplus: +${AppFormatters.formatCurrency(net, symbol: symbol)}'
                  : 'Net Deficit: ${AppFormatters.formatCurrency(net, symbol: symbol)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSurplus ? AppColors.success : AppColors.error,
                fontSize: 13,
              ),
            ),
          ),
          // End of Month Summary Card
          if (isEndOfMonth) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.summarize, color: AppColors.primary, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Monthly Summary',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Savings Rate: ${savingsRate.toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 13),
                  ),
                  Text(
                    'Total Saved: ${AppFormatters.formatCurrency(net > 0 ? net : 0, symbol: symbol)}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final String symbol;
  final double maxAmount;

  const _Bar({
    required this.label,
    required this.amount,
    required this.color,
    required this.symbol,
    required this.maxAmount,
  });

  @override
  Widget build(BuildContext context) {
    final heightRatio = maxAmount > 0 ? (amount / maxAmount).clamp(0.1, 1.0) : 0.1;
    final barHeight = 80.0 * heightRatio;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          AppFormatters.formatShortCurrency(amount, symbol: symbol),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 40,
          height: barHeight,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

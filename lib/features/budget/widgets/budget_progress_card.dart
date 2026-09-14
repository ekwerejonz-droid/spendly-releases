import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../income/viewmodels/income_viewmodel.dart';
import '../viewmodels/monthly_budget_viewmodel.dart';
import '../views/budget_breakdown_screen.dart';
import '../views/set_monthly_budget_screen.dart';

/// Dashboard card for the current month's overall budget.
///
/// Hidden until a monthly budget has been set. Colour of the bar:
/// green 0–60%, amber 60–85%, red 85%+.
class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MonthlyBudgetViewModel>();
    if (!viewModel.hasBudget) return const SizedBox.shrink();

    final symbol = CurrencyHelpers.symbolFor(
      context.watch<CurrencyViewModel>().selectedCurrency,
    );
    final spentRatio = viewModel.percentageUsed;
    final barColor = _barColor(spentRatio);
    final remaining = viewModel.remaining;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BudgetBreakdownScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: viewModel.isOverBudget
                ? AppColors.error.withValues(alpha: 0.35)
                : Theme.of(context).dividerColor.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              viewModel.isOverBudget
                  ? 'Monthly Budget: over by ${AppFormatters.formatCurrency(remaining.abs(), symbol: symbol)}'
                  : 'Monthly Budget: ${AppFormatters.formatCurrency(remaining, symbol: symbol)} remaining of ${AppFormatters.formatCurrency(viewModel.monthlyLimit, symbol: symbol)}',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: 0,
                  end: (spentRatio / 100).clamp(0.0, 1.0),
                ),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    backgroundColor: barColor.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${spentRatio.clamp(0, 999).toStringAsFixed(0)}% spent',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: barColor,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const _IncomeBudgetLine(),
            if (viewModel.isOverBudget) ...[
              const SizedBox(height: 8),
              Text(
                'Over Budget!',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Color _barColor(double percentage) {
    if (percentage < 60) return AppColors.success;
    if (percentage < 85) return AppColors.warning;
    return AppColors.error;
  }
}

class _IncomeBudgetLine extends StatelessWidget {
  const _IncomeBudgetLine();

  @override
  Widget build(BuildContext context) {
    final incomeViewModel = context.watch<IncomeViewModel>();
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final monthlyBudgetViewModel = context.watch<MonthlyBudgetViewModel>();

    // Income is stored in multiple currencies, so always display it in the
    // currently selected display currency.
    final incomeConverted = incomeViewModel.monthlyTotalConverted(
      (amount, fromCurrency) =>
          currencyViewModel.convert(amount, from: fromCurrency),
    );

    if (incomeConverted <= 0) return const SizedBox.shrink();

    // Total spend is already converted into the display currency via
    // MonthlyBudgetViewModel, but we still route it through CurrencyViewModel
    // to satisfy the contract that all displayed amounts pass through
    // CurrencyViewModel.convert().
    final spentConverted = currencyViewModel.convert(
      monthlyBudgetViewModel.totalSpent,
      from: currencyViewModel.selectedCurrency,
    );

    final remaining = incomeConverted - spentConverted;
    final savingsRate =
        ((remaining / incomeConverted) * 100).clamp(0, 100);
    final symbol = CurrencyHelpers.symbolFor(currencyViewModel.selectedCurrency);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Income ${AppFormatters.formatCurrency(incomeConverted, symbol: symbol)} | '
        'Spent ${AppFormatters.formatCurrency(spentConverted, symbol: symbol)} | '
        'Remaining ${AppFormatters.formatCurrency(remaining, symbol: symbol)}\n'
        'Saving ${savingsRate.toStringAsFixed(0)}% of income this month',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

/// Compact prompt shown on the dashboard when no monthly budget exists yet.
class SetMonthlyBudgetPrompt extends StatelessWidget {
  const SetMonthlyBudgetPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final hasBudget = context.watch<MonthlyBudgetViewModel>().hasBudget;
    if (hasBudget) return const SizedBox.shrink();

    return OutlinedButton.icon(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SetMonthlyBudgetScreen()),
        );
      },
      icon: const Icon(Icons.savings_outlined),
      label: const Text('Set a monthly budget'),
    );
  }
}

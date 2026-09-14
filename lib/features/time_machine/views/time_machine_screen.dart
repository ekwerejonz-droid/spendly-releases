import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/time_machine_calculator.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../models/expense.dart';
import '../../expenses/viewmodels/expense_viewmodel.dart';

/// Shows users what their past expenses would be worth today if invested.
///
/// Uses compound interest calculations with three investment profiles
/// (Conservative, Moderate, Aggressive) to help users understand the
/// opportunity cost of their spending in a motivational, non-judgmental way.
class TimeMachineScreen extends StatefulWidget {
  const TimeMachineScreen({super.key});

  @override
  State<TimeMachineScreen> createState() => _TimeMachineScreenState();
}

/// Time period options for the financial time machine projection.
enum TimePeriod {
  one(1, '1 Year'),
  three(3, '3 Years'),
  five(5, '5 Years'),
  ten(10, '10 Years');

  const TimePeriod(this.years, this.label);
  final int years;
  final String label;
}

class _TimeMachineScreenState extends State<TimeMachineScreen> {
  InvestmentProfile _selectedProfile = InvestmentProfile.moderate;
  TimePeriod _selectedPeriod = TimePeriod.one;

  // Rotating motivational messages (non-judgmental)
  static const _motivationalMessages = [
    'Small changes compound over time.',
    'Every ₦1,000 saved today could be ₦1,200 in a year at 20% returns.',
    'Investing is a journey, not a destination.',
    'The best time to start was yesterday. The next best time is today.',
  ];

  int _messageIndex = 0;

  @override
  void initState() {
    super.initState();
    // Rotate messages every 8 seconds
    Future.delayed(const Duration(seconds: 8), _rotateMessage);
  }

  void _rotateMessage() {
    if (!mounted) return;
    setState(() {
      _messageIndex = (_messageIndex + 1) % _motivationalMessages.length;
    });
    Future.delayed(const Duration(seconds: 8), _rotateMessage);
  }

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseViewModel>().expenses;
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final symbol = CurrencyHelpers.symbolFor(currencyViewModel.selectedCurrency);

    // Get this month's expenses
    final now = DateTime.now();
    final thisMonthExpenses = expenses.where((e) {
      return e.date.month == now.month && e.date.year == now.year;
    }).toList();

    // Convert all amounts to display currency
    final convertedExpenses = thisMonthExpenses.map((e) {
      final converted = currencyViewModel.convert(e.amount, from: e.currencyCode);
      return (amount: converted, date: e.date, expense: e);
    }).toList();

    // Project this month's total spend forward over the selected period.
    final totalSpent = convertedExpenses.fold<double>(
      0,
      (sum, e) => sum + e.amount,
    );
    final projection = TimeMachineCalculator.projectOverYears(
      totalSpent,
      _selectedPeriod.years,
      _selectedProfile,
    );

    // Get top 5 biggest expenses
    final sortedExpenses = convertedExpenses.toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final top5 = sortedExpenses.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Time Machine'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Center(
              child: Column(
                children: [
                  const Text(
                    '⏳',
                    style: TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'What if you had invested instead?',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Investment profile selector
            _ProfileSelector(
              selectedProfile: _selectedProfile,
              onProfileSelected: (profile) {
                setState(() {
                  _selectedProfile = profile;
                });
              },
            ),
            const SizedBox(height: 16),

            // Projection period selector
            _PeriodSelector(
              selectedPeriod: _selectedPeriod,
              onPeriodSelected: (period) {
                setState(() {
                  _selectedPeriod = period;
                });
              },
            ),
            const SizedBox(height: 24),

            // Summary card
            _SummaryCard(
              totalSpent: projection.originalAmount,
              futureValue: projection.futureValue,
              gain: projection.gain,
              growthPercent: projection.gainPercentage,
              selectedPeriod: _selectedPeriod,
              profile: _selectedProfile,
              symbol: symbol,
            ),
            const SizedBox(height: 24),

            // Top 5 expenses
            if (top5.isNotEmpty) ...[
              Text(
                'Your Top Expenses This Month',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'See what they could be worth in ${_selectedPeriod.label}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 12),
              ...top5.map((item) {
                // Project each expense forward using the selected period
                final result = TimeMachineCalculator.projectOverYears(
                  item.amount,
                  _selectedPeriod.years,
                  _selectedProfile,
                );
                return _ExpenseTimeCard(
                  expense: item.expense,
                  result: result,
                  symbol: symbol,
                  selectedPeriod: _selectedPeriod,
                );
              }),
            ],

            // Motivational message
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _motivationalMessages[_messageIndex],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

/// Investment profile selector with 3 toggle buttons.
class _ProfileSelector extends StatelessWidget {
  final InvestmentProfile selectedProfile;
  final ValueChanged<InvestmentProfile> onProfileSelected;

  const _ProfileSelector({
    required this.selectedProfile,
    required this.onProfileSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Investment Profile',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: InvestmentProfile.values.map((profile) {
            final isSelected = profile == selectedProfile;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: profile != InvestmentProfile.aggressive ? 8 : 0,
                ),
                child: GestureDetector(
                  onTap: () => onProfileSelected(profile),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : Theme.of(context).dividerColor,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text(
                          profile.label,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                fontWeight:
                                    isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? AppColors.primary : null,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${(profile.annualReturnRate * 100).round()}% return',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Projection period selector: 1 Year | 3 Years | 5 Years | 10 Years.
class _PeriodSelector extends StatelessWidget {
  final TimePeriod selectedPeriod;
  final ValueChanged<TimePeriod> onPeriodSelected;

  const _PeriodSelector({
    required this.selectedPeriod,
    required this.onPeriodSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Projection Period',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: TimePeriod.values.map((period) {
            final isSelected = period == selectedPeriod;
            final isLast = period == TimePeriod.values.last;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: isLast ? 0 : 8),
                child: GestureDetector(
                  onTap: () => onPeriodSelected(period),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : Theme.of(context).dividerColor,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      period.label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? AppColors.primary : null,
                          ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Summary card showing total spent, future value, and potential gain.
class _SummaryCard extends StatelessWidget {
  final double totalSpent;
  final double futureValue;
  final double gain;
  final double growthPercent;
  final TimePeriod selectedPeriod;
  final InvestmentProfile profile;
  final String symbol;

  const _SummaryCard({
    required this.totalSpent,
    required this.futureValue,
    required this.gain,
    required this.growthPercent,
    required this.selectedPeriod,
    required this.profile,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.1),
            AppColors.primary.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          // Total spent this month
          Text(
            'Total Spent This Month',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            AppFormatters.formatCurrency(totalSpent, symbol: symbol),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 20),

          // Divider
          Container(
            height: 1,
            color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),

          // Could be worth in N year(s)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Could be worth in ${selectedPeriod.label}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatters.formatCurrency(futureValue, symbol: symbol),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.success,
                        ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Potential gain: +${AppFormatters.formatCurrency(gain, symbol: symbol)}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Growth: +${growthPercent.round()}%',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card showing an individual expense and its investment equivalent.
class _ExpenseTimeCard extends StatelessWidget {
  final Expense expense;
  final TimeMachineResult result;
  final String symbol;
  final TimePeriod selectedPeriod;

  const _ExpenseTimeCard({
    required this.expense,
    required this.result,
    required this.symbol,
    required this.selectedPeriod,
  });

  @override
  Widget build(BuildContext context) {
    final daysSince = DateTime.now().difference(expense.date).inDays;
    final gainPercent = result.gainPercentage;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Category icon
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: expense.categoryId.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              expense.categoryId.icon,
              color: expense.categoryId.color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Expense details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.description.isNotEmpty
                      ? expense.description
                      : expense.categoryId.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      AppFormatters.formatCurrency(
                        result.originalAmount,
                        symbol: symbol,
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '•',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      daysSince == 0
                          ? 'Today'
                          : daysSince == 1
                              ? '1 day ago'
                              : '$daysSince days ago',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Future value
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'In ${selectedPeriod.label}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    AppFormatters.formatCurrency(
                      result.futureValue,
                      symbol: symbol,
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.success,
                        ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '+${gainPercent.round()}%',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../models/expense_category.dart';
import '../../../models/monthly_budget.dart';
import '../viewmodels/monthly_budget_viewmodel.dart';
import 'set_monthly_budget_screen.dart';

class BudgetBreakdownScreen extends StatefulWidget {
  const BudgetBreakdownScreen({super.key});

  @override
  State<BudgetBreakdownScreen> createState() => _BudgetBreakdownScreenState();
}

class _BudgetBreakdownScreenState extends State<BudgetBreakdownScreen> {
  late int _year;
  late int _month;
  MonthlyBudget? _selectedBudget;
  bool _loadingBudget = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBudget());
  }

  Future<void> _loadBudget() async {
    setState(() => _loadingBudget = true);
    final budget = await context.read<MonthlyBudgetViewModel>().budgetFor(
          _year,
          _month,
        );
    if (!mounted) return;
    setState(() {
      _selectedBudget = budget;
      _loadingBudget = false;
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month += delta;
      while (_month < 1) {
        _month += 12;
        _year -= 1;
      }
      while (_month > 12) {
        _month -= 12;
        _year += 1;
      }
    });
    _loadBudget();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MonthlyBudgetViewModel>();
    final symbol = CurrencyHelpers.symbolFor(
      context.watch<CurrencyViewModel>().selectedCurrency,
    );
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime(_year, _month));
    final spent = viewModel.spentFor(_year, _month);
    final limit = _limitInDisplay(viewModel, symbol);
    final remaining = limit - spent;
    final categories = viewModel.categorySpend(year: _year, month: _month);

    return Scaffold(
      appBar: AppBar(
        title: Text('Budget Breakdown - $monthLabel'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MonthSelector(
            label: monthLabel,
            onPrev: () => _shiftMonth(-1),
            onNext: () => _shiftMonth(1),
          ),
          const SizedBox(height: 16),
          _SummaryRow(
            limit: limit,
            spent: spent,
            remaining: remaining,
            symbol: symbol,
            loading: _loadingBudget,
          ),
          const SizedBox(height: 24),
          if (categories.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No spending in this month yet.')),
            )
          else ...[
            _CategoryPie(
              categories: categories,
              spent: spent,
              symbol: symbol,
            ),
            const SizedBox(height: 24),
            Text(
              'By category',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...categories.map(
              (row) => _CategoryBar(
                categoryLabel: row.category.label,
                icon: row.category.icon,
                color: row.category.color,
                amount: row.amount,
                percentOfBudget: limit > 0 ? (row.amount / limit) * 100 : 0,
                symbol: symbol,
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SetMonthlyBudgetScreen(
                      year: _year,
                      month: _month,
                    ),
                  ),
                );
                if (mounted) _loadBudget();
              },
              child: const Text('Update Budget'),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  double _limitInDisplay(MonthlyBudgetViewModel viewModel, String symbol) {
    // Current month uses the already-converted getter; other months convert
    // the fetched document through the same path by comparing to current.
    final now = DateTime.now();
    if (_year == now.year && _month == now.month) {
      return viewModel.monthlyLimit;
    }
    final raw = _selectedBudget?.monthlyLimit ?? 0;
    if (raw <= 0) return 0;
    // spentFor already converts expenses; reuse monthlyLimit ratio if we have
    // both a raw current budget and a display current budget.
    if (viewModel.budget != null && viewModel.budget!.monthlyLimit > 0) {
      final ratio = viewModel.monthlyLimit / viewModel.budget!.monthlyLimit;
      return raw * ratio;
    }
    return raw;
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.limit,
    required this.spent,
    required this.remaining,
    required this.symbol,
    required this.loading,
  });

  final double limit;
  final double spent;
  final double remaining;
  final String symbol;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, double amount, {Color? color}) {
      return Expanded(
        child: Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              loading
                  ? '—'
                  : AppFormatters.formatCurrency(amount, symbol: symbol),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        cell('Total Budget', limit),
        cell('Spent', spent),
        cell(
          'Remaining',
          remaining,
          color: remaining < 0 ? AppColors.error : AppColors.success,
        ),
      ],
    );
  }
}

class _CategoryPie extends StatelessWidget {
  const _CategoryPie({
    required this.categories,
    required this.spent,
    required this.symbol,
  });

  final List<({ExpenseCategoryId category, double amount})> categories;
  final double spent;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 56,
                  sections: [
                    for (final row in categories)
                      PieChartSectionData(
                        value: row.amount,
                        color: row.category.color,
                        radius: 48,
                        title: '',
                      ),
                  ],
                ),
              ),
              Text(
                AppFormatters.formatShortCurrency(spent, symbol: symbol),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final row in categories)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: row.category.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${row.category.label} ${AppFormatters.formatCurrency(row.amount, symbol: symbol)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categoryLabel,
    required this.icon,
    required this.color,
    required this.amount,
    required this.percentOfBudget,
    required this.symbol,
  });

  final String categoryLabel;
  final IconData icon;
  final Color color;
  final double amount;
  final double percentOfBudget;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  categoryLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Text(
                AppFormatters.formatCurrency(amount, symbol: symbol),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0,
                end: (percentOfBudget / 100).clamp(0.0, 1.0),
              ),
              duration: const Duration(milliseconds: 600),
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${percentOfBudget.toStringAsFixed(0)}% of total budget',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

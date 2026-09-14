import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/budget_suggester.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../viewmodels/monthly_budget_viewmodel.dart';

class SetMonthlyBudgetScreen extends StatefulWidget {
  const SetMonthlyBudgetScreen({
    super.key,
    this.year,
    this.month,
  });

  /// Defaults to the current calendar month when omitted.
  final int? year;
  final int? month;

  @override
  State<SetMonthlyBudgetScreen> createState() => _SetMonthlyBudgetScreenState();
}

class _SetMonthlyBudgetScreenState extends State<SetMonthlyBudgetScreen> {
  final _controller = TextEditingController();
  bool _acceptedSuggestion = false;
  bool _initialized = false;

  int get _year => widget.year ?? DateTime.now().year;
  int get _month => widget.month ?? DateTime.now().month;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final viewModel = context.read<MonthlyBudgetViewModel>();
    final existing = viewModel.monthlyLimit;
    if (existing > 0 &&
        _year == DateTime.now().year &&
        _month == DateTime.now().month) {
      _controller.text = existing.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MonthlyBudgetViewModel>();
    final symbol = CurrencyHelpers.symbolFor(
      context.watch<CurrencyViewModel>().selectedCurrency,
    );
    final suggestion = viewModel.suggestion();
    final isUpdate = viewModel.hasBudget &&
        _year == DateTime.now().year &&
        _month == DateTime.now().month;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Set Your Monthly Budget'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isUpdate) ...[
            Text(
              'Current budget: ${AppFormatters.formatCurrency(viewModel.monthlyLimit, symbol: symbol)}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Update the amount below to change this month\'s limit.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
          ],
          if (suggestion != null) _SuggestionCard(
            suggestion: suggestion,
            symbol: symbol,
            onAccept: () {
              setState(() {
                _acceptedSuggestion = true;
                _controller.text = suggestion.suggestedAmount.toStringAsFixed(0);
              });
            },
          ),
          if (suggestion != null) const SizedBox(height: 24),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Monthly budget',
              prefixText: '$symbol ',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: viewModel.isSaving
                  ? null
                  : () => _save(viewModel),
              child: viewModel.isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isUpdate ? 'Update Budget' : 'Set Budget'),
            ),
          ),
          if (viewModel.error != null) ...[
            const SizedBox(height: 12),
            Text(
              viewModel.error!,
              style: const TextStyle(color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _save(MonthlyBudgetViewModel viewModel) async {
    final amount = double.tryParse(_controller.text.trim()) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a budget greater than zero.')),
      );
      return;
    }

    final ok = await viewModel.setBudget(
      displayAmount: amount,
      year: _year,
      month: _month,
      isAISuggested: _acceptedSuggestion,
    );
    if (!mounted) return;
    if (ok) Navigator.pop(context);
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.symbol,
    required this.onAccept,
  });

  final BudgetSuggestion suggestion;
  final String symbol;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final dataLine = suggestion.basedOnMonths == 0
        ? 'Based on this month so far'
        : 'Based on ${suggestion.basedOnMonths} month${suggestion.basedOnMonths == 1 ? '' : 's'} of spending';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Based on your spending, we suggest: ${AppFormatters.formatCurrency(suggestion.suggestedAmount, symbol: symbol)}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'This is 10% below your ${AppFormatters.formatCurrency(suggestion.averageMonthlySpend, symbol: symbol)} monthly average',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Potential savings: ${AppFormatters.formatCurrency(suggestion.potentialSavings, symbol: symbol)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            dataLine,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onAccept,
              child: const Text('Accept Suggestion'),
            ),
          ),
        ],
      ),
    );
  }
}

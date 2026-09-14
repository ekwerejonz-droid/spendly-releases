import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/budget_viewmodel.dart';
import '../widgets/budget_progress.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/categories.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../../models/expense_category.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showBudgetDialog(context),
          ),
        ],
      ),
      body: Consumer<BudgetViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final currencyViewModel = context.watch<CurrencyViewModel>();
          final symbol = CurrencyHelpers.symbolFor(
            currencyViewModel.selectedCurrency,
          );

          // Budget amounts are always stored in the user's base currency, so
          // they must be converted out of it before being shown alongside
          // spend figures in the selected display currency.
          final baseCurrency = context
                  .watch<AuthViewModel>()
                  .currentUser
                  ?.baseCurrencyCode ??
              'USD';

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: allCategories.length,
            itemBuilder: (context, index) {
              final category = allCategories[index];

              final rawBudget = viewModel.getCategoryBudget(category);
              final budget = rawBudget == null
                  ? null
                  : currencyViewModel.convert(rawBudget, from: baseCurrency);

              // Each expense is converted out of its own stored currency
              // before summing, so mixed-currency spend aggregates correctly.
              final spent = viewModel.getCategorySpendingConverted(
                category,
                currencyViewModel.convert,
              );

              // Compare converted values — the raw comparison would mix
              // currencies.
              final isOverBudget =
                  budget != null && budget > 0 && spent > budget;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: category.color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(category.icon, color: category.color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category.label,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                if (budget != null && budget > 0)
                                  Text(
                                    'Budget: ${AppFormatters.formatCurrency(budget, symbol: symbol)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          if (isOverBudget)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Over',
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (budget != null && budget > 0)
                        Column(
                          children: [
                            BudgetProgress(spent: spent, budget: budget),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Spent: ${AppFormatters.formatCurrency(spent, symbol: symbol)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Text(
                                  'Remaining: ${AppFormatters.formatCurrency((budget - spent), symbol: symbol)}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: spent > budget
                                            ? AppColors.error
                                            : AppColors.success,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        )
                      else
                        Center(
                          child: TextButton(
                            onPressed: () =>
                                _showBudgetDialog(context, category),
                            child: const Text('Set Budget'),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showBudgetDialog(BuildContext context, [ExpenseCategoryId? category]) {
    final budgetController = TextEditingController();
    final selectedCategory = category ?? allCategories.first;

    // Budgets are persisted in the base currency, so the input must say which
    // currency the number is being entered in.
    final baseCurrency =
        context.read<AuthViewModel>().currentUser?.baseCurrencyCode ?? 'USD';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<ExpenseCategoryId>(
                initialValue: selectedCategory,
                items: allCategories.map((cat) {
                  return DropdownMenuItem(value: cat, child: Text(cat.label));
                }).toList(),
                onChanged: (value) {},
              ),
              const SizedBox(height: 16),
              TextField(
                controller: budgetController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Budget Amount ($baseCurrency)',
                  prefixText: '${CurrencyHelpers.symbolFor(baseCurrency)} ',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(budgetController.text) ?? 0;
                if (amount > 0) {
                  context.read<BudgetViewModel>().setBudget(
                    selectedCategory,
                    amount,
                  );
                  Navigator.pop(context);
                }
              },
              child: const Text('Set'),
            ),
          ],
        );
      },
    );
  }
}

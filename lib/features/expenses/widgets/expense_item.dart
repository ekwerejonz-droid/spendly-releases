import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/expense.dart';
import '../../../core/constants/categories.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../models/mood.dart';

class ExpenseItem extends StatelessWidget {
  final Expense expense;
  final VoidCallback? onTap;

  const ExpenseItem({super.key, required this.expense, this.onTap});

  @override
  Widget build(BuildContext context) {
    final category = expense.categoryId;

    // Convert the stored amount (in the expense's own currency) into the
    // user's selected display currency. Falls back to the raw amount when
    // rates have not loaded yet.
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final displayCurrency = currencyViewModel.selectedCurrency;
    final convertedAmount = currencyViewModel.convert(
      expense.amount,
      from: expense.currencyCode,
    );
    final displaySymbol = CurrencyHelpers.symbolFor(displayCurrency);

    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Stack(
        alignment: Alignment.topRight,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: category.color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              category.icon,
              color: category.color,
              size: 24,
            ),
          ),
          // Mood emoji badge, bottom-right of the category icon
          if (expense.mood != null && expense.moodValue != null)
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  expense.moodValue!.emoji,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
        ],
      ),
      title: Text(
        expense.description,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        AppFormatters.formatDate(expense.date),
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Text(
        AppFormatters.formatCurrency(
          convertedAmount,
          symbol: displaySymbol,
        ),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87,
        ),
      ),
    );
  }
}

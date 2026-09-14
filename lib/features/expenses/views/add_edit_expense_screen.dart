import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/constants/categories.dart';
import '../../../core/constants/currencies.dart';
import '../../../models/expense_category.dart';
import '../../../models/mood.dart';

class AddEditExpenseScreen extends StatefulWidget {
  const AddEditExpenseScreen({super.key});

  @override
  State<AddEditExpenseScreen> createState() => _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends State<AddEditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final viewModel = context.read<ExpenseViewModel>();
    _amountController.text = viewModel.amount > 0 ? viewModel.amount.toString() : '';
    _descriptionController.text = viewModel.description;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final viewModel = context.read<ExpenseViewModel>();
    final success = await viewModel.save();

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expense saved successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (mounted && viewModel.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.error!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.watch<ExpenseViewModel>().isEditing
            ? 'Edit Expense'
            : 'Add Expense'),
      ),
      body: Consumer<ExpenseViewModel>(
        builder: (context, viewModel, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                    validator: Validators.validateAmount,
                    onChanged: viewModel.setAmount,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<ExpenseCategoryId>(
                    value: viewModel.category,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: allCategories.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Row(
                          children: [
                            Icon(category.icon, color: category.color, size: 20),
                            const SizedBox(width: 12),
                            Text(category.label),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) viewModel.setCategory(value);
                    },
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                    validator: Validators.validateDescription,
                    onChanged: viewModel.setDescription,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 20),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Date'),
                    subtitle: Text(AppFormatters.formatDate(viewModel.date)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: viewModel.date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) viewModel.setDate(picked);
                    },
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: viewModel.currencyCode,
                    decoration: const InputDecoration(
                      labelText: 'Currency',
                      prefixIcon: Icon(Icons.currency_exchange),
                    ),
                    items: supportedCurrencies.map((currency) {
                      return DropdownMenuItem(
                        value: currency.code,
                        child: Text('${currency.flag} ${currency.code}'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) viewModel.setCurrency(value);
                    },
                  ),
                  const SizedBox(height: 20),
                  _MoodSelector(
                    selectedMood: viewModel.mood,
                    onMoodSelected: viewModel.setMood,
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: viewModel.isSaving ? null : _submit,
                    child: viewModel.isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(viewModel.isEditing ? 'Update' : 'Add Expense'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A horizontal mood picker with 6 emoji buttons.
///
/// Mood tagging is entirely optional — null is a valid selection. Tapping a
/// selected mood again deselects it, and the buttons flow naturally on mobile.
class _MoodSelector extends StatelessWidget {
  final String? selectedMood;
  final ValueChanged<String?> onMoodSelected;

  const _MoodSelector({
    required this.selectedMood,
    required this.onMoodSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How are you feeling? (optional)',
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: allMoods.map((mood) {
            final isSelected = selectedMood == mood.key;
            return GestureDetector(
              onTap: () {
                // Tap the selected mood to deselect it.
                if (isSelected) {
                  onMoodSelected(null);
                } else {
                  onMoodSelected(mood.key);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mood.emoji,
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      mood.label,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

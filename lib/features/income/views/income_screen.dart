import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../models/income_entry.dart';
import '../../../core/constants/currencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../features/auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/income_viewmodel.dart';
import '../widgets/income_expense_chart.dart';

class IncomeScreen extends StatefulWidget {
  const IncomeScreen({super.key});

  @override
  State<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends State<IncomeScreen> {
  String? _sessionDisplayCurrency;

  @override
  void initState() {
    super.initState();
    _sessionDisplayCurrency = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Income & Gifts'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _CompactAddIncomeButton(
              onTap: () => _showAddIncomeSheet(context),
            ),
          ),
        ],
      ),
      body: Consumer<IncomeViewModel>(
        builder: (context, viewModel, _) {
          final currencyViewModel = context.watch<CurrencyViewModel>();
          final displayCurrency = _sessionDisplayCurrency ?? currencyViewModel.selectedCurrency;

          return Column(
            children: [
              // Currency selector pill
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text(
                      'View in:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: DropdownButton<String>(
                        value: displayCurrency,
                        items: supportedCurrencies.map((c) {
                          return DropdownMenuItem(
                            value: c.code,
                            child: Row(
                              children: [
                                Text(c.flag.isNotEmpty ? '${c.flag} ' : ''),
                                Text(c.code),
                                const SizedBox(width: 4),
                                Text(c.symbol),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _sessionDisplayCurrency = value;
                            });
                          }
                        },
                        underline: const SizedBox(),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ],
                ),
              ),
              IncomeExpenseChart(displayCurrency: displayCurrency),
              Expanded(
                child: viewModel.isLoading && viewModel.entries.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: () async {
                          viewModel.sync(
                            userId: context
                                .read<AuthViewModel>()
                                .currentUser
                                ?.uid,
                          );
                        },
                        child: ListView.builder(
                          itemCount: viewModel.entries.length,
                              itemBuilder: (context, index) {
                                final entry = viewModel.entries[index];
                                return _IncomeEntryCard(
                                  entry: entry,
                                  displayCurrency: displayCurrency,
                                  onEdit: () => _showEditIncomeSheet(context, entry),
                                  onDelete: () => _showDeleteDialog(context, entry),
                                );
                              },
                            ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showDeleteDialog(
    BuildContext context,
    IncomeEntry entry,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Income Entry'),
        content: const Text(
          'Delete this income entry? Cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final viewModel = context.read<IncomeViewModel>();
      await viewModel.deleteIncome(entry.id);
      if (context.mounted) {
        if (viewModel.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(viewModel.error!),
              backgroundColor: AppColors.error,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Income entry deleted'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
    }
  }

  void _showEditIncomeSheet(BuildContext context, IncomeEntry entry) {
    // Edit in the currency the entry was originally recorded in. The prefilled
    // amount is the raw stored value, so saving it under a different currency
    // would silently reinterpret the number.
    final symbol = CurrencyHelpers.symbolFor(entry.currencyCode);

    final amountController = TextEditingController(text: entry.amount.toString());
    final descriptionController = TextEditingController(text: entry.description);
    DateTime selectedDate = entry.date;
    IncomeType selectedType = entry.type;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Edit Income',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '$symbol ',
                  border: OutlineInputBorder(
                    borderRadius: const BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<IncomeType>(
                value: selectedType,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
                items: IncomeType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Row(
                      children: [
                        Text(type.icon, style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 8),
                        Text(type.label),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) => setState(() => selectedType = value!),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text('Date: ${AppFormatters.formatDate(selectedDate)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => selectedDate = date);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text);
                    if (amount == null || amount <= 0) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a valid amount'),
                          ),
                        );
                      }
                      return;
                    }

                    final userId =
                        context.read<AuthViewModel>().currentUser?.uid;
                    if (userId == null || userId.isEmpty) {
                      AppLogger.error('Cannot update income: userId is null or empty');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('You must be signed in to update income'),
                          ),
                        );
                      }
                      return;
                    }

                    final updatedEntry = IncomeEntry(
                      id: entry.id,
                      amount: amount,
                      currencyCode: entry.currencyCode,
                      type: selectedType,
                      description: descriptionController.text.trim(),
                      date: selectedDate,
                      userId: userId,
                    );

                    final viewModel = context.read<IncomeViewModel>();
                    await viewModel.updateIncome(updatedEntry);

                    if (!context.mounted) return;

                    if (viewModel.error != null) {
                      AppLogger.error(
                        'Failed to update income: ${viewModel.error}',
                        error: viewModel.error,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Failed to update income: ${viewModel.error}',
                          ),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    } else {
                      AppLogger.debug('Income updated successfully');
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Income updated successfully'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  child: const Text('Update'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddIncomeSheet(BuildContext context) {
    final currencyViewModel = context.read<CurrencyViewModel>();
    // Use the Income tab's session "View in:" currency when one is selected,
    // falling back to the profile currency otherwise — matches the
    // `displayCurrency` computation in build(). Without this, the amount
    // field and saved entry always used the profile currency even after the
    // user switched "View in:" to something else.
    final viewCurrency =
        _sessionDisplayCurrency ?? currencyViewModel.selectedCurrency;
    final symbol = CurrencyHelpers.symbolFor(viewCurrency);

    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    IncomeType selectedType = IncomeType.salary;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Add Income',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '$symbol ',
                  border: OutlineInputBorder(
                    borderRadius: const BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<IncomeType>(
                value: selectedType,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
                items: IncomeType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Row(
                      children: [
                        Text(type.icon, style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 8),
                        Text(type.label),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) => setState(() => selectedType = value!),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text('Date: ${AppFormatters.formatDate(selectedDate)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => selectedDate = date);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text);
                    if (amount == null || amount <= 0) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a valid amount'),
                          ),
                        );
                      }
                      return;
                    }

                    final userId =
                        context.read<AuthViewModel>().currentUser?.uid;
                    if (userId == null || userId.isEmpty) {
                      AppLogger.error('Cannot save income: userId is null or empty');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('You must be signed in to save income'),
                          ),
                        );
                      }
                      return;
                    }

                    AppLogger.debug(
                      'Saving income: userId=$userId, amount=$amount, type=${selectedType.name}',
                    );

                    final entry = IncomeEntry(
                      id: const Uuid().v4(),
                      amount: amount,
                      currencyCode: viewCurrency,
                      type: selectedType,
                      description: descriptionController.text.trim(),
                      date: selectedDate,
                      userId: userId,
                    );

                    final viewModel = context.read<IncomeViewModel>();
                    await viewModel.addIncome(entry);

                    if (!context.mounted) return;

                    if (viewModel.error != null) {
                      AppLogger.error(
                        'Failed to save income: ${viewModel.error}',
                        error: viewModel.error,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Failed to save income: ${viewModel.error}',
                          ),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    } else {
                      AppLogger.debug('Income saved successfully');
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Income saved successfully'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  child: const Text('Save Income'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactAddIncomeButton extends StatefulWidget {
  final VoidCallback onTap;
  const _CompactAddIncomeButton({required this.onTap});

  @override
  State<_CompactAddIncomeButton> createState() =>
      _CompactAddIncomeButtonState();
}

class _CompactAddIncomeButtonState extends State<_CompactAddIncomeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF6C47FF);
    const teal = Color(0xFF00D4AA);

    return Tooltip(
      message: 'Add Income',
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: GestureDetector(
            onTap: widget.onTap,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [purple, teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: purple.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedAddIncomeButton extends StatefulWidget {
  final VoidCallback onTap;

  const _AnimatedAddIncomeButton({
    required this.onTap,
  });

  @override
  State<_AnimatedAddIncomeButton> createState() =>
      __AnimatedAddIncomeButtonState();
}

class __AnimatedAddIncomeButtonState extends State<_AnimatedAddIncomeButton>
    with TickerProviderStateMixin {
  static const _pulseDuration = Duration(seconds: 2);
  static const _shimmerDuration = Duration(seconds: 3);

  late final AnimationController _pulseController;
  late final AnimationController _shimmerController;
  late final AnimationController _tapController;

  late final Animation<double> _pulseScale;
  late final Animation<double> _glowOpacity;
  late final Animation<double> _tapScale;

  bool _isPressed = false;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: _pulseDuration,
    )..repeat(reverse: true);

    _shimmerController = AnimationController(
      vsync: this,
      duration: _shimmerDuration,
    )..repeat();

    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _pulseScale = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    _glowOpacity = Tween<double>(
      begin: 0.3,
      end: 0.6,
    ).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    _tapScale = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(
      CurvedAnimation(
        parent: _tapController,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _shimmerController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (_isPressed) return;
    _isPressed = true;
    _tapController.stop();
    _tapController.value = 0.0;
    _tapController.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_isPressed) return;
    _isPressed = false;
    _tapController.stop();
    _tapController.reverse();
    widget.onTap();
  }

  void _handleTapCancel() {
    if (!_isPressed) return;
    _isPressed = false;
    _tapController.stop();
    _tapController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF6C47FF);
    const teal = Color(0xFF00D4AA);

    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _pulseController,
            _shimmerController,
            _tapController,
          ]),
          builder: (context, _) {
            final glowOpacity = _glowOpacity.value;
            final pulseScale = _pulseScale.value;
            final tapScale = _tapController.value == 0
                ? 1.0
                : _tapScale.value;

            final baseScale = pulseScale * tapScale;

            return Transform.scale(
              scale: baseScale,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: _handleTapDown,
                onTapUp: _handleTapUp,
                onTapCancel: _handleTapCancel,
                child: RepaintBoundary(
                  child: Container(
                    height: 56,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [purple, teal],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: purple.withOpacity(glowOpacity),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color: teal.withOpacity(0.2),
                          blurRadius: 40,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Shimmer overlay
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final t = _shimmerController.value;
                              final dx = (t * 1.4 - 0.7) * width;

                              return Transform.translate(
                                offset: Offset(dx, 0),
                                child: Container(
                                  width: 80,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        Colors.white.withOpacity(0.35),
                                        Colors.transparent,
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.add_rounded,
                                size: 32,
                                color: Colors.white,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Add Income',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _IncomeEntryCard extends StatelessWidget {
  final IncomeEntry entry;
  final String displayCurrency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _IncomeEntryCard({
    required this.entry,
    required this.displayCurrency,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Convert from the currency the entry was saved in into the currently
    // selected display currency, so amounts always match the user's preference
    // even when income was recorded in a different currency.
    final currencyViewModel = context.watch<CurrencyViewModel>();

    final convertedAmount = () {
      final rate = currencyViewModel.convertNullable(
        amount: entry.amount,
        from: entry.currencyCode,
        to: displayCurrency,
      );
      return rate ?? entry.amount;
    }();

    final symbol = CurrencyHelpers.symbolFor(displayCurrency);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Text(
            entry.type.icon,
            style: const TextStyle(fontSize: 20),
          ),
        ),
        title: Text(entry.description.isEmpty ? entry.type.label : entry.description),
        subtitle: Text('${AppFormatters.formatDate(entry.date)} • ${entry.type.label}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppFormatters.formatCurrency(convertedAmount, symbol: symbol),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.success,
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

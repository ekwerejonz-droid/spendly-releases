import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/currency_helpers.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../../features/budget/viewmodels/monthly_budget_viewmodel.dart';
import '../../../features/expenses/viewmodels/expense_viewmodel.dart';
import '../../../features/income/viewmodels/income_viewmodel.dart';
import '../../../models/income_entry.dart';
import '../services/export_service.dart';

/// How many months back the export month selector may reach.
const int _kMaxMonthsBack = 12;

enum _ExportFormat { csv, pdf }

/// Opens the export bottom sheet, capturing the view models from [context] so
/// the sheet keeps working regardless of the modal's own provider scope.
Future<void> showExportSheet(BuildContext context) {
  final expenseViewModel = context.read<ExpenseViewModel>();
  final incomeViewModel = context.read<IncomeViewModel>();
  final currencyViewModel = context.read<CurrencyViewModel>();
  final monthlyBudgetViewModel = context.read<MonthlyBudgetViewModel>();
  final authViewModel = context.read<AuthViewModel>();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => ExportSheet(
      expenseViewModel: expenseViewModel,
      incomeViewModel: incomeViewModel,
      currencyViewModel: currencyViewModel,
      monthlyBudgetViewModel: monthlyBudgetViewModel,
      authViewModel: authViewModel,
    ),
  );
}

/// Bottom sheet that lets the user pick a month and a format (CSV or PDF) and
/// export their expenses + income. Amounts are converted to the active display
/// currency before export.
class ExportSheet extends StatefulWidget {
  const ExportSheet({
    super.key,
    required this.expenseViewModel,
    required this.incomeViewModel,
    required this.currencyViewModel,
    required this.monthlyBudgetViewModel,
    required this.authViewModel,
    this.exportService = const ExportService(),
  });

  final ExpenseViewModel expenseViewModel;
  final IncomeViewModel incomeViewModel;
  final CurrencyViewModel currencyViewModel;
  final MonthlyBudgetViewModel monthlyBudgetViewModel;
  final AuthViewModel authViewModel;
  final ExportService exportService;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  static const _purple = Color(0xFF6C47FF);
  static const _teal = Color(0xFF00D4AA);
  static const _green = Color(0xFF10B981);
  static const _red = Color(0xFFEF4444);

  late DateTime _selectedMonth;
  _ExportFormat _format = _ExportFormat.csv;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
  }

  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  DateTime get _earliestMonth {
    final c = _currentMonth;
    return DateTime(c.year, c.month - (_kMaxMonthsBack - 1));
  }

  bool get _canGoNewer => _selectedMonth.isBefore(_currentMonth);
  bool get _canGoOlder => _selectedMonth.isAfter(_earliestMonth);

  void _shiftMonth(int delta) {
    final next = DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    if (next.isAfter(_currentMonth) || next.isBefore(_earliestMonth)) return;
    setState(() => _selectedMonth = next);
  }

  String get _monthLabel => DateFormat('MMMM yyyy').format(_selectedMonth);
  String get _formatLabel => _format == _ExportFormat.csv ? 'CSV' : 'PDF';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Export Data',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Choose your export format',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.textTheme.bodySmall?.color,
            ),
          ),
          const SizedBox(height: 20),
          _buildMonthSelector(theme),
          const SizedBox(height: 20),
          _buildFormatCard(
            format: _ExportFormat.csv,
            icon: Icons.table_chart_outlined,
            accent: _green,
            title: 'Spreadsheet (CSV)',
            subtitle: 'Open in Excel, Google Sheets',
          ),
          const SizedBox(height: 12),
          _buildFormatCard(
            format: _ExportFormat.pdf,
            icon: Icons.picture_as_pdf_outlined,
            accent: _red,
            title: 'PDF Report',
            subtitle: 'Formatted monthly report',
          ),
          const SizedBox(height: 24),
          _buildExportButton(),
        ],
      ),
    );
  }

  Widget _buildMonthSelector(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: _canGoOlder ? () => _shiftMonth(-1) : null,
            tooltip: 'Previous month',
          ),
          Expanded(
            child: Text(
              _monthLabel,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: _canGoNewer ? () => _shiftMonth(1) : null,
            tooltip: 'Next month',
          ),
        ],
      ),
    );
  }

  Widget _buildFormatCard({
    required _ExportFormat format,
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);
    final isSelected = _format == format;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _isExporting ? null : () => setState(() => _format = format),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? accent : theme.dividerColor,
            width: isSelected ? 2 : 1,
          ),
          color: isSelected
              ? accent.withValues(alpha: 0.06)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withValues(
                        alpha: 0.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: accent)
            else
              Icon(
                Icons.radio_button_unchecked,
                color: theme.dividerColor,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_purple, _teal],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: ElevatedButton(
        onPressed: _isExporting ? null : _runExport,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        child: _isExporting
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                'Export $_monthLabel as $_formatLabel',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  bool _isInSelectedMonth(DateTime date) =>
      date.year == _selectedMonth.year && date.month == _selectedMonth.month;

  Future<void> _runExport() async {
    setState(() => _isExporting = true);

    try {
      final currency = widget.currencyViewModel;
      final displayCode = currency.selectedCurrency;
      final symbol = CurrencyHelpers.symbolFor(displayCode);

      // Filter to the selected month and restate every amount in the display
      // currency so the file is currency-coherent.
      final expenses = widget.expenseViewModel.expenses
          .where((e) => _isInSelectedMonth(e.date))
          .map((e) => e.copyWith(
                amount: currency.convert(e.amount, from: e.currencyCode),
                currencyCode: displayCode,
              ))
          .toList();

      final income = widget.incomeViewModel.entries
          .where((i) => _isInSelectedMonth(i.date))
          .map((i) => IncomeEntry(
                id: i.id,
                amount: currency.convert(i.amount, from: i.currencyCode),
                currencyCode: displayCode,
                type: i.type,
                description: i.description,
                date: i.date,
                userId: i.userId,
              ))
          .toList();

      if (_format == _ExportFormat.csv) {
        await widget.exportService.exportToCSV(
          expenses,
          income,
          symbol,
          _monthLabel,
        );
      } else {
        final totalBudget = await _budgetForSelectedMonth(displayCode);
        await widget.exportService.exportToPDF(
          expenses,
          income,
          symbol,
          _monthLabel,
          totalBudget,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Export ready! Check your downloads'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed. Please try again. ($e)'),
          backgroundColor: _red,
        ),
      );
    }
  }

  /// Resolves the selected month's budget in the display currency, or 0 when
  /// none is set / it can't be fetched (the PDF then shows "—" for budget used).
  Future<double> _budgetForSelectedMonth(String displayCode) async {
    try {
      final budget = await widget.monthlyBudgetViewModel.budgetFor(
        _selectedMonth.year,
        _selectedMonth.month,
      );
      if (budget == null || budget.monthlyLimit <= 0) return 0;

      final baseCurrency =
          widget.authViewModel.currentUser?.baseCurrencyCode ?? 'USD';
      return widget.currencyViewModel.convert(
        budget.monthlyLimit,
        from: baseCurrency,
      );
    } catch (_) {
      return 0;
    }
  }
}

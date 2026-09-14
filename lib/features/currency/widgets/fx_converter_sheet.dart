import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/currencies.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';

/// Bottom sheet for currency conversion with live preview.
class FxConverterSheet extends StatefulWidget {
  const FxConverterSheet({super.key});

  @override
  State<FxConverterSheet> createState() => _FxConverterSheetState();
}

class _FxConverterSheetState extends State<FxConverterSheet> {
  final TextEditingController _amountController = TextEditingController();

  String _fromCurrency = 'USD';
  String _toCurrency = 'USD';

  double? _convertedAmount;
  String? _rateNote;
  bool _isRateUnavailable = false;

  @override
  void initState() {
    super.initState();

    final currencyViewModel =
        // ignore: invalid_use_of_protected_member
        context.read<CurrencyViewModel>();

    _fromCurrency = currencyViewModel.selectedCurrency;
    _toCurrency = 'USD';
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _calculateConversion() {
    final amount = double.tryParse(_amountController.text);

    if (amount == null || amount <= 0) {
      setState(() {
        _convertedAmount = null;
        _rateNote = null;
        _isRateUnavailable = false;
      });
      return;
    }

    final currencyViewModel = context.read<CurrencyViewModel>();

    // Spec requirement: do NOT use rateFor() because it may default missing
    // rates to 1.0 silently.
    // Instead probe convertNullable() so we can detect missing/null rates.
    final unitRate = currencyViewModel.convertNullable(
      amount: 1.0,
      from: _fromCurrency,
      to: _toCurrency,
    );

    if (unitRate == null) {
      setState(() {
        _convertedAmount = null;
        _rateNote = null;
        _isRateUnavailable = true;
      });
      return;
    }

    final converted = amount * unitRate;
    final symbolTo = CurrencyHelpers.symbolFor(_toCurrency);

    setState(() {
      _convertedAmount = converted;
      _rateNote =
          '1 $_fromCurrency = ${AppFormatters.formatCurrency(unitRate, symbol: symbolTo)} $_toCurrency';
      _isRateUnavailable = false;
    });
  }

  void _swapCurrencies() {
    setState(() {
      final temp = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = temp;
    });

    _calculateConversion();
  }

  List<DropdownMenuItem<String>> _currencyDropdownItems() {
    return supportedCurrencies
        .map(
          (c) => DropdownMenuItem(
            value: c.code,
            child: Text('${c.code} · ${c.symbol}'),
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaInsets = MediaQuery.of(context).viewInsets.bottom;

    final symbolTo = CurrencyHelpers.symbolFor(_toCurrency);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: mediaInsets,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 48,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.disabledColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),

            // Title row
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(Icons.currency_exchange, size: 24),
                const SizedBox(width: 10),
                const Text(
                  'Currency Converter',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // From dropdown
            Row(
              children: [
                const Text(
                  'From:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _fromCurrency,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                    items: _currencyDropdownItems(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _fromCurrency = value;
                      });
                      _calculateConversion();
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Amount TextField
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                signed: false,
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '${CurrencyHelpers.symbolFor(_fromCurrency)} ',
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                hintText: 'Enter amount',
              ),
              onChanged: (_) => _calculateConversion(),
            ),

            const SizedBox(height: 16),

            // To dropdown
            Row(
              children: [
                const Text(
                  'To:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _toCurrency,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                    items: _currencyDropdownItems(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _toCurrency = value;
                      });
                      _calculateConversion();
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Swap button
            Center(
              child: IconButton(
                onPressed: _swapCurrencies,
                icon: const Icon(Icons.swap_horiz_rounded),
                iconSize: 34,
                color: theme.primaryColor,
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
                visualDensity: VisualDensity.compact,
              ),
            ),

            const SizedBox(height: 24),

            // Live result
            if (_convertedAmount != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.primaryColor, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.formatCurrency(
                        _convertedAmount!,
                        symbol: symbolTo,
                      ),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _toCurrency,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.disabledColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Rate note below
            if (_rateNote != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _rateNote!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.disabledColor,
                    fontSize: 12,
                  ),
                ),
              ),

            // Rate unavailable warning (amber)
            if (_isRateUnavailable && _amountController.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rate unavailable offline',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.warning,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

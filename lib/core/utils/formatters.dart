import 'package:intl/intl.dart';

class AppFormatters {
  /// Groups thousands with commas and always shows two decimals
  /// (e.g. 100600 -> "100,600.00"). The currency symbol is prefixed manually
  /// so every currency renders consistently regardless of the device locale.
  static final _amountFormatter = NumberFormat('#,##0.00');
  static final _dateFormatter = DateFormat('MMM dd, yyyy');
  static final _timeFormatter = DateFormat('h:mm a');
  static final _dateTimeFormatter = DateFormat('MMM dd, yyyy h:mm a');

  /// Formats [amount] with thousand separators and two decimals, prefixed by
  /// [symbol] (e.g. "₦100,600.00"). Negative amounts render as "-₦100,600.00".
  static String formatCurrency(double amount, {String symbol = '\$'}) {
    final isNegative = amount.isNegative;
    final formatted = _amountFormatter.format(amount.abs());
    return '${isNegative ? '-' : ''}$symbol$formatted';
  }

  static String formatShortCurrency(double amount, {String symbol = '\$'}) {
    if (amount >= 1000000) {
      return '${symbol}${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '${symbol}${(amount / 1000).toStringAsFixed(1)}K';
    }
    return '${symbol}${amount.toStringAsFixed(2)}';
  }

  static String formatDate(DateTime date) {
    return _dateFormatter.format(date);
  }

  static String formatTime(DateTime date) {
    return _timeFormatter.format(date);
  }

  static String formatDateTime(DateTime date) {
    return _dateTimeFormatter.format(date);
  }

  static String formatRelativeDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else {
      return '${(difference.inDays / 365).floor()} years ago';
    }
  }
}

import 'currencies.dart';

/// Lookup helpers over [supportedCurrencies].
class CurrencyHelpers {
  const CurrencyHelpers._();

  static CurrencyInfo infoFor(String code) {
    return supportedCurrencies.firstWhere(
      (c) => c.code == code,
      orElse: () => supportedCurrencies.first,
    );
  }

  static String symbolFor(String code) => infoFor(code).symbol;

  static bool isSupported(String code) =>
      supportedCurrencies.any((c) => c.code == code);
}

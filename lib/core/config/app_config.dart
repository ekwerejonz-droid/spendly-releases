class AppConfig {
  /// Toggle this to `true` after running `flutterfire configure`
  /// and adding google-services.json / GoogleService-Info.plist
  static const bool useFirebase = false;

  /// Default currency code used when none is provided
  static const String defaultCurrency = 'USD';

  /// Exchange rate API settings
  static const String exchangeRateApiBaseUrl = 'https://open.er-api.com/v6/latest';
}

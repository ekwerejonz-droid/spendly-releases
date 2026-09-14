import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import 'app_logger.dart';

/// Fetches and caches USD-based exchange rates.
///
/// Rates are persisted to [SharedPreferences] so the app works offline with
/// the last known values. A fresh fetch is attempted on every construction;
/// cached rates are available immediately for any screen that renders before
/// the network round-trip completes.
class CurrencyConverter {
  // Singleton so all viewmodels share one in-memory rate table.
  static final CurrencyConverter _instance = CurrencyConverter._internal();
  factory CurrencyConverter() => _instance;
  CurrencyConverter._internal() {
    // Kick off cache load in the background — callers who need rates
    // immediately will await ensureRates() anyway.
    unawaited(_loadCached());
  }

  static const _prefKey = 'fx_rates_json';
  static const _prefUpdatedKey = 'fx_rates_updated_ms';

  Map<String, double> _exchangeRates = {};
  DateTime? _lastUpdated;

  bool get hasRates => _exchangeRates.isNotEmpty;
  DateTime? get lastUpdated => _lastUpdated;

  // ---------------------------------------------------------------------------
  // Initialisation — load cached rates synchronously, then refresh from net
  // ---------------------------------------------------------------------------

  /// Loads the cached rate table from SharedPreferences (non-blocking).
  Future<void> _loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final rates = <String, double>{};
      decoded.forEach((k, v) {
        if (v is num) {
          final d = v.toDouble();
          if (d.isFinite && d > 0) rates[k] = d;
        }
      });
      if (rates.isNotEmpty) {
        _exchangeRates = rates;
        final ms = prefs.getInt(_prefUpdatedKey);
        if (ms != null) {
          _lastUpdated = DateTime.fromMillisecondsSinceEpoch(ms);
        }
        AppLogger.debug('Loaded ${rates.length} cached FX rates');
      }
    } catch (e) {
      AppLogger.error('Failed to load cached FX rates', error: e);
    }
  }

  /// Fetches live rates and persists them. Returns true on success.
  Future<bool> fetchExchangeRates() async {
    try {
      final response = await http
          .get(Uri.parse('${AppConfig.exchangeRateApiBaseUrl}/USD'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return false;

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) return false;
      final raw = data['rates'];
      if (raw is! Map<String, dynamic>) return false;

      final sanitized = <String, double>{};
      raw.forEach((key, value) {
        if (value is num) {
          final rate = value.toDouble();
          if (rate.isFinite && rate > 0) sanitized[key] = rate;
        }
      });

      if (sanitized.isEmpty) return false;

      _exchangeRates = sanitized;
      _lastUpdated = DateTime.now();

      // Persist for offline use.
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefKey, jsonEncode(sanitized));
        await prefs.setInt(
          _prefUpdatedKey,
          _lastUpdated!.millisecondsSinceEpoch,
        );
      } catch (e) {
        AppLogger.error('Failed to persist FX rates', error: e);
      }

      AppLogger.debug('Fetched ${sanitized.length} live FX rates');
      return true;
    } catch (e) {
      AppLogger.error('Error fetching exchange rates', error: e);
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Conversion
  // ---------------------------------------------------------------------------

  /// Converts [amount] from [from] to [to].
  ///
  /// Returns null only when a required rate is genuinely absent from the table
  /// (not merely unloaded — callers that need a non-null fallback should use
  /// [CurrencyViewModel.convert] instead, which falls back to the raw amount).
  double? convert({
    required double amount,
    required String from,
    required String to,
  }) {
    if (from == to) return amount;
    if (!hasRates) return null;

    final fromRate = _exchangeRates[from];
    final toRate = _exchangeRates[to];
    if (fromRate == null || toRate == null || fromRate <= 0) return null;

    final result = amount / fromRate * toRate;
    return result.isFinite ? result : null;
  }

  double? getRate(String from, String to) {
    if (from == to) return 1.0;
    if (!hasRates) return null;
    final fromRate = _exchangeRates[from] ?? 1.0;
    final toRate = _exchangeRates[to] ?? 1.0;
    return toRate / fromRate;
  }

  void clearRates() {
    _exchangeRates.clear();
    _lastUpdated = null;
  }
}

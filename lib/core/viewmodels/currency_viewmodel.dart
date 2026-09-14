import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/currency_converter.dart';

/// Persists the user's chosen display currency (wired to
/// `AuthViewModel.updateBaseCurrency`).
typedef CurrencyPersister = Future<void> Function(String currencyCode);

/// Key for storing the user's preferred currency in SharedPreferences.
const String _kCurrencyPrefKey = 'user_currency';

/// Key marking that the user *deliberately* chose a currency (as opposed to a
/// value merely cached from Firestore). Once true, the local preference is
/// authoritative and must survive reloads — Firestore is written back to match
/// it rather than the other way around.
const String _kCurrencyUserSetKey = 'currency_user_set';

class CurrencyViewModel extends ChangeNotifier {
  final CurrencyConverter _converter;

  /// Set by [syncWithUser] once an authenticated user is available.
  CurrencyPersister? _persist;

  bool _isLoading = false;
  DateTime? _lastUpdated;
  String _selectedCurrency = 'USD';

  // Track a best-effort loading indicator for the UI.
  bool _isFetching = false;

  // True once a currency has been settled for this session — either from a
  // signed-in user's Firestore document via [syncWithUser], or from a stored
  // explicit local choice. Guards against the SharedPreferences fallback load
  // (which resolves asynchronously and may finish late) clobbering a value
  // that has already been settled.
  bool _userSynced = false;

  // True when the user has explicitly picked a currency (this session, or in a
  // previous one — persisted under [_kCurrencyUserSetKey]). An explicit choice
  // outranks whatever Firestore reports, because a stale/defaulted
  // `baseCurrencyCode` of 'USD' on the profile document would otherwise
  // silently revert the user's selection on the next reload.
  bool _hasExplicitPreference = false;

  CurrencyViewModel({CurrencyConverter? converter})
      : _converter = converter ?? CurrencyConverter() {
    // Ensure we kick off a background fetch once the view model exists.
    // Cached rates are loaded immediately by CurrencyConverter.
    Future.microtask(() async {
      await ensureRates();
    });

    // Load the last-known currency from SharedPreferences immediately, so the
    // UI shows the right currency before Firestore/auth has resolved — e.g.
    // on cold start, or in the moment between sign-in completing and the
    // user's profile document arriving.
    Future.microtask(loadSavedCurrency);

    // Timeout gate: ensure dashboard renders within 3 seconds regardless of
    // Firestore response time. This prevents the loading screen from staying
    // too long on slower devices or with slower network. When Firestore
    // eventually responds, syncWithUser will update the currency and trigger
    // a rebuild with the correct value.
    Future.delayed(const Duration(seconds: 3), () {
      if (!_userSynced) {
        _userSynced = true;
        notifyListeners();
      }
    });
  }

  bool get isLoading => _isLoading || _isFetching;

  /// True when the initial currency sync from Firestore (or SharedPreferences
  /// fallback) has completed. Use this to gate calculations that depend on
  /// a settled currency value — until ready, the amounts may be stale/zero.
  bool get isReady => _userSynced && _selectedCurrency.isNotEmpty;

  /// True when the converter has at least one cached rate.
  bool get hasRates => _converter.hasRates;

  DateTime? get lastUpdated => _lastUpdated;

  String get selectedCurrency => _selectedCurrency;

  /// Adopts the signed-in user's saved currency and wires up persistence.
  ///
  /// Called from a `ProxyProvider.update`, i.e. during a build.
  ///
  /// Deliberately does NOT call notifyListeners because the widget tree is
  /// already rebuilding.
  void syncWithUser({String? savedCurrency, CurrencyPersister? persist}) {
    _persist = persist;

    // A null/empty savedCurrency means there is no signed-in user (or their
    // profile hasn't loaded yet) — never let that overwrite a real
    // preference, whether it came from Firestore earlier or from the
    // SharedPreferences fallback.
    if (savedCurrency == null || savedCurrency.isEmpty) return;

    // The user has already made a deliberate choice, so the local preference
    // wins. Firestore's value here may be a stale default ('USD') that has not
    // caught up with the selection — adopting it is exactly what used to make
    // the currency revert. Push the local value up instead so the two agree.
    if (_hasExplicitPreference) {
      _userSynced = true;
      if (savedCurrency != _selectedCurrency) {
        unawaited(_persistRemotely(_selectedCurrency));
      }
      return;
    }

    // Firestore is the source of truth on sign-in: adopt its non-empty value
    // and cache it to SharedPreferences so the choice survives a cold start or
    // a new web session where the cache may have been cleared. The user-set
    // flag is deliberately NOT written here — adopting a stored value is not
    // itself a deliberate new choice, so it must not outrank a later Firestore
    // update. Caching unconditionally keeps the local copy warm even when the
    // value is unchanged.
    _userSynced = true;
    _selectedCurrency = savedCurrency;
    unawaited(_persistLocally(savedCurrency));
  }

  /// Loads the last-known currency from SharedPreferences.
  ///
  /// This is read on every init, BEFORE Firestore answers. When the stored
  /// value was an explicit user choice ([_kCurrencyUserSetKey]) it becomes
  /// authoritative for the session, so the subsequent [syncWithUser] cannot
  /// replace it with a stale Firestore default. Otherwise the stored value is
  /// only a cache covering the window until Firestore answers.
  Future<void> loadSavedCurrency() async {
    if (_userSynced) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kCurrencyPrefKey);
      final wasUserSet = prefs.getBool(_kCurrencyUserSetKey) ?? false;

      // Re-check after the await: syncWithUser may have run while we were
      // waiting on SharedPreferences.
      if (_userSynced) return;

      if (saved == null || saved.isEmpty) return;

      if (wasUserSet) {
        // A deliberate choice made in an earlier session. Mark it before any
        // notify so a syncWithUser triggered by the rebuild sees it.
        _hasExplicitPreference = true;
        _userSynced = true;
      }

      if (saved != _selectedCurrency) {
        _selectedCurrency = saved;
        notifyListeners();
      }
    } catch (_) {
      // Best-effort fallback only — a read failure just means we stay on the
      // in-memory default until Firestore answers.
    }
  }

  /// Saves [currencyCode] to SharedPreferences.
  ///
  /// When [markUserSet] is true the explicit-preference flag is also stored, so
  /// the choice survives a reload and overrides any Firestore default on the
  /// next sync. Pass false (the default) only when caching a value that arrived
  /// from Firestore — that should NOT be treated as a deliberate user choice.
  Future<void> _persistLocally(String currencyCode,
      {bool markUserSet = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCurrencyPrefKey, currencyCode);
      if (markUserSet) {
        await prefs.setBool(_kCurrencyUserSetKey, true);
      }
    } catch (_) {
      // Non-critical — Firestore remains the source of truth.
    }
  }

  /// Pushes [currencyCode] back to Firestore when the local explicit preference
  /// differs from what Firestore currently holds.
  Future<void> _persistRemotely(String currencyCode) async {
    await _persist?.call(currencyCode);
  }

  /// Loads rates once and updates a subtle UI loading indicator.
  Future<void> ensureRates() async {
    if (_converter.hasRates || _isFetching) {
      _lastUpdated = _converter.lastUpdated;
      return;
    }

    _isFetching = true;
    try {
      _isLoading = true;
      notifyListeners();

      final ok = await _converter.fetchExchangeRates();
      _lastUpdated = ok ? _converter.lastUpdated : null;
    } finally {
      _isLoading = false;
      _isFetching = false;
      notifyListeners();
    }
  }

  /// Converts [amount] from [from] into the selected display currency.
  ///
  /// Required behavior:
  /// - If rates are not loaded yet, return the raw amount (not null).
  /// - If [from] equals the selected currency, return [amount] unchanged.
  double convert(double amount, {required String from}) {
    if (from == _selectedCurrency) return amount;

    final converted = _converter.convert(
      amount: amount,
      from: from,
      to: _selectedCurrency,
    );

    // Fallback to raw amount when rates are missing.
    return converted ?? amount;
  }

  /// Selects a display currency and persists it to the user's profile.
  Future<void> setSelectedCurrency(String currencyCode) async {
    if (currencyCode == _selectedCurrency) return;

    _selectedCurrency = currencyCode;
    // A deliberate user choice is authoritative from here on.
    _userSynced = true;
    _hasExplicitPreference = true;
    notifyListeners();

    // Cache locally FIRST (with the user-set flag) so the choice survives a
    // restart even if the Firestore write below fails or the app is killed
    // mid-sync. On the next reload, loadSavedCurrency will read the flag and
    // mark _hasExplicitPreference = true before syncWithUser runs — so the
    // Firestore default can never revert this selection.
    await _persistLocally(currencyCode, markUserSet: true);

    // Totals in the new currency are unusable without rates.
    await ensureRates();
    await _persistRemotely(currencyCode);
  }

  /// Select a display currency without triggering notify.
  /// Useful when called from a proxy-provider during rebuild.
  void setSelectedCurrencySilent(String currencyCode) {
    _selectedCurrency = currencyCode;
  }

  double? rateFor({required String from, required String to}) {
    return _converter.getRate(from, to);
  }

  /// Converts [amount] from [from] into [to] without applying a raw-amount
  /// fallback when a rate pair is missing.
  ///
  /// Returns:
  /// - [amount] when [from] == [to]
  /// - null when rates are unavailable or the specific rate pair is missing
  double? convertNullable({
    required double amount,
    required String from,
    required String to,
  }) {
    if (from == to) return amount;
    return _converter.convert(
      amount: amount,
      from: from,
      to: to,
    );
  }
}

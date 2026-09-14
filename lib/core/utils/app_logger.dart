import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// Debug-only logging.
///
/// Firestore exceptions embed document paths and uids, so logging them in a
/// release build leaks user data into logcat/console. Every call here is
/// compiled out of release builds by the `kDebugMode` guard.
class AppLogger {
  const AppLogger._();

  static void debug(String message, {String name = 'spendly'}) {
    if (kDebugMode) {
      developer.log(message, name: name);
    }
  }

  static void error(String message, {Object? error, String name = 'spendly'}) {
    if (kDebugMode) {
      developer.log(message, name: name, error: error);
    }
  }
}

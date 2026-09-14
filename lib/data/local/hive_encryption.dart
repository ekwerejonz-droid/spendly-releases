import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

import '../../core/utils/app_logger.dart';

/// Supplies the AES key used to encrypt every Hive box holding financial data.
///
/// The key is generated once per install and stored in the platform keystore
/// (Keychain on iOS/macOS, EncryptedSharedPreferences on Android). It is never
/// written into the Hive file itself.
///
/// Note: on web there is no OS keystore — flutter_secure_storage falls back to
/// browser storage, so web encryption is obfuscation rather than a hard control.
/// Web deployments must rely on the Firestore rules as the real boundary.
class HiveEncryption {
  const HiveEncryption._();

  static const _keyName = 'spendly_hive_encryption_key_v1';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Returns the cipher for opening encrypted boxes, or null if the platform
  /// keystore is unavailable — callers then fall back to an unencrypted box
  /// rather than failing to start.
  static Future<HiveAesCipher?> cipher() async {
    try {
      final existing = await _storage.read(key: _keyName);
      if (existing != null) {
        return HiveAesCipher(base64Url.decode(existing));
      }

      final freshKey = Hive.generateSecureKey();
      await _storage.write(key: _keyName, value: base64Url.encode(freshKey));
      return HiveAesCipher(freshKey);
    } catch (e) {
      AppLogger.error('Hive encryption key unavailable', error: e);
      return null;
    }
  }
}

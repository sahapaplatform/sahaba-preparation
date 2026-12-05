import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App tokens live in the platform secure store (Android Keystore, iOS
/// Keychain) instead of plaintext SharedPreferences.
///
/// NOTE: on Flutter Web, flutter_secure_storage falls back to localStorage,
/// so web builds do not gain encryption from this change; native builds do.
/// `orders_cache` (customer names/phones) stays in SharedPreferences for now
/// and is still plaintext — see the PR description.
class SecureStore {
  static const _storage = FlutterSecureStorage();

  static const tokenKey = 'token';
  static const rtRefreshKey = 'rt_refresh';

  static Future<String?> readKey(String key) => _storage.read(key: key);
  static Future<void> writeKey(String key, String value) =>
      _storage.write(key: key, value: value);
  static Future<void> deleteKey(String key) => _storage.delete(key: key);

  static Future<String?> readToken() => readKey(tokenKey);
  static Future<void> writeToken(String value) => writeKey(tokenKey, value);
  static Future<void> deleteToken() => deleteKey(tokenKey);

  static Future<String?> readRtRefresh() => readKey(rtRefreshKey);
  static Future<void> writeRtRefresh(String value) =>
      writeKey(rtRefreshKey, value);
  static Future<void> deleteRtRefresh() => deleteKey(rtRefreshKey);

  /// One-time migration for existing installs: move any token / rt_refresh
  /// saved by older versions in SharedPreferences into secure storage,
  /// then delete the old SharedPreferences keys so the plaintext copy
  /// does not linger. Existing installs stay logged in.
  static Future<void> migrateFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in [tokenKey, rtRefreshKey]) {
        final oldValue = prefs.getString(key);
        if (oldValue != null && oldValue.isNotEmpty) {
          final current = await _storage.read(key: key);
          if (current == null || current.isEmpty) {
            await _storage.write(key: key, value: oldValue);
          }
          await prefs.remove(key);
        }
      }
    } catch (_) {
      // Migration is best-effort: a failure must not block app startup.
      // The old plaintext keys are then still read by nothing, and the
      // user simply activates again.
    }
  }
}

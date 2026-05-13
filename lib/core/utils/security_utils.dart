import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';

class SecurityUtils {
  SecurityUtils._();

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Generate a cryptographically secure random salt
  static String _generateSalt([int length = 32]) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Hash a PIN with a salt using SHA-256
  static String _hashPin(String pin, String salt) {
    final combined = utf8.encode('$salt:$pin');
    final digest = sha256.convert(combined);
    return digest.toString();
  }

  /// Create and store a new PIN
  static Future<void> createPin(String pin) async {
    final salt = _generateSalt();
    final hash = _hashPin(pin, salt);

    await _secureStorage.write(key: AppConstants.pinSaltKey, value: salt);
    await _secureStorage.write(key: AppConstants.pinHashKey, value: hash);
    await _secureStorage.write(
        key: AppConstants.isFirstLaunchKey, value: 'false');
  }

  /// Verify a PIN against stored hash
  static Future<bool> verifyPin(String pin) async {
    final storedSalt =
        await _secureStorage.read(key: AppConstants.pinSaltKey);
    final storedHash =
        await _secureStorage.read(key: AppConstants.pinHashKey);

    if (storedSalt == null || storedHash == null) return false;

    final hash = _hashPin(pin, storedSalt);
    return hash == storedHash;
  }

  /// Check if a PIN has been set
  static Future<bool> isPinSet() async {
    final hash = await _secureStorage.read(key: AppConstants.pinHashKey);
    return hash != null;
  }

  /// Check if this is the first launch
  static Future<bool> isFirstLaunch() async {
    final val =
        await _secureStorage.read(key: AppConstants.isFirstLaunchKey);
    return val == null || val == 'true';
  }

  /// Biometric toggle
  static Future<void> setBiometricEnabled(bool enabled) async {
    await _secureStorage.write(
      key: AppConstants.biometricEnabledKey,
      value: enabled.toString(),
    );
  }

  static Future<bool> isBiometricEnabled() async {
    final val =
        await _secureStorage.read(key: AppConstants.biometricEnabledKey);
    return val == 'true';
  }

  /// Store user name
  static Future<void> setUserName(String name) async {
    await _secureStorage.write(key: AppConstants.userNameKey, value: name);
  }

  static Future<String> getUserName() async {
    return await _secureStorage.read(key: AppConstants.userNameKey) ?? 'User';
  }

  /// Generate database encryption key
  static Future<String> getOrCreateDbKey() async {
    var key = await _secureStorage.read(key: AppConstants.dbEncryptionKey);
    if (key == null) {
      key = _generateSalt(32);
      await _secureStorage.write(
          key: AppConstants.dbEncryptionKey, value: key);
    }
    return key;
  }

  /// Clear all secure data (for account reset)
  static Future<void> clearAll() async {
    await _secureStorage.deleteAll();
  }
}

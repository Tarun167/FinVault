class AppConstants {
  AppConstants._();

  static const String appName = 'FinVault';
  static const String appTagline = 'Your finances, locked down.';
  static const String appVersion = '0.1.0';

  // Security
  static const int pinLength = 4;
  static const int maxPinAttempts = 5;
  static const int lockoutDurationSeconds = 30;

  // Database
  static const String dbName = 'finvault_secure.db';
  static const int dbVersion = 1;

  // Keys for secure storage
  static const String pinHashKey = 'finvault_pin_hash';
  static const String pinSaltKey = 'finvault_pin_salt';
  static const String biometricEnabledKey = 'finvault_biometric_enabled';
  static const String dbEncryptionKey = 'finvault_db_key';
  static const String isFirstLaunchKey = 'finvault_first_launch';
  static const String userNameKey = 'finvault_user_name';
  static const String themeKey = 'finvault_theme_mode';

  // Categories default icons
  static const List<String> defaultExpenseCategories = [
    'Food & Dining',
    'Transport',
    'Shopping',
    'Bills & Utilities',
    'Health',
    'Entertainment',
    'Education',
    'Travel',
    'Groceries',
    'Other',
  ];

  static const List<String> defaultIncomeCategories = [
    'Salary',
    'Freelance',
    'Investment',
    'Gift',
    'Refund',
    'Other Income',
  ];

  static const List<String> paymentModes = [
    'Cash',
    'UPI',
    'Credit Card',
    'Debit Card',
    'Bank Transfer',
    'Wallet',
    'Other',
  ];
}

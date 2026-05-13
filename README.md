# 💰 FinVault — Offline Expense Tracker

> Your finances, locked down. A highly secure, offline-first Flutter expense tracker.

FinVault is a beautifully designed, dark-mode-first Android application that keeps your financial data completely private by storing everything strictly on your device using military-grade SQLCipher encryption.

## ✨ Features
* **100% Offline & Private:** No cloud servers, no tracking. Your data stays yours.
* **Bank-grade Security:** PIN protection and Biometric (Fingerprint/Face) unlock support.
* **Encrypted Database:** Powered by Drift & SQLCipher.
* **Data Portability:** Full JSON backup export and import functionality.
* **Premium UI:** Smooth glassmorphism design with dynamic charts and analytics.

## 🚀 Installation (For Android Users)
1. Go to the [Releases](https://github.com/YOUR_USERNAME/FinVault/releases) page.
2. Download the latest `FinVault-v0.1.0-release.apk` file.
3. Open the file on your Android device (you may need to allow "Install from Unknown Sources").
4. Follow the setup wizard to create your PIN.

## 🛠️ Build from Source
```bash
git clone https://github.com/YOUR_USERNAME/FinVault.git
cd FinVault
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
```

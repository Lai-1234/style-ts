import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemePrefs {
  static const _storage = FlutterSecureStorage();
  static const _key = 'app_theme_mode';

  /// Dark is the initial theme. Android encrypts this preference with Keystore.
  static Future<bool> loadThemeMode() async {
    try {
      return await _storage.read(key: _key) != 'light';
    } on PlatformException {
      return true;
    }
  }

  static Future<void> saveThemeMode(bool isDarkMode) =>
      _storage.write(key: _key, value: isDarkMode ? 'dark' : 'light');
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages app-wide theme mode (dark / light) with persistence.
class ThemeProvider extends ChangeNotifier {
  static const _kThemeMode = 'theme_mode';

  ThemeMode _themeMode;

  ThemeProvider({ThemeMode initialMode = ThemeMode.dark})
    : _themeMode = initialMode;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> toggleTheme() async {
    _themeMode = _themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kThemeMode,
      _themeMode == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  /// Reads the persisted theme mode from SharedPreferences.
  static Future<ThemeMode> loadSavedThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_kThemeMode);
    if (value == 'light') return ThemeMode.light;
    return ThemeMode.dark;
  }
}

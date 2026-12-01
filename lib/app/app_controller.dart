import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppController extends ChangeNotifier {
  AppController();

  ThemeMode _themeMode = ThemeMode.system;
  Locale _locale = const Locale('ps');

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedTheme = preferences.getString('nava_theme_mode');
      final savedLanguage = preferences.getString('nava_language');

      switch (savedTheme) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;
        case 'dark':
          _themeMode = ThemeMode.dark;
          break;
        default:
          _themeMode = ThemeMode.system;
      }

      if (savedLanguage != null &&
          const {'ps', 'fa', 'en', 'ar'}.contains(savedLanguage)) {
        _locale = Locale(savedLanguage);
      }
    } catch (_) {
      // Preferences are optional; the app remains usable with safe defaults.
    }
  }

  Future<void> setThemeMode(ThemeMode value) async {
    if (_themeMode == value) return;
    _themeMode = value;
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('nava_theme_mode', value.name);
    } catch (_) {
      // Keep the in-memory setting even if persistence is unavailable.
    }
  }

  Future<void> setLocale(Locale value) async {
    if (_locale == value) return;
    _locale = value;
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('nava_language', value.languageCode);
    } catch (_) {
      // Keep the in-memory setting even if persistence is unavailable.
    }
  }
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  static const _preferenceKey = 'themeMode';

  ThemeController({required SharedPreferences preferences})
    : _preferences = preferences;

  final SharedPreferences _preferences;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<bool> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return true;

    final saved = await _preferences.setString(_preferenceKey, mode.name);
    if (!saved) return false;
    _themeMode = mode;
    notifyListeners();
    return true;
  }

  static Future<ThemeController> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedMode = preferences.getString(_preferenceKey);
    final controller = ThemeController(preferences: preferences);
    controller._themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == savedMode,
      orElse: () => ThemeMode.system,
    );
    return controller;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/utils/controllers/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults to system theme when no choice has been saved', () async {
    SharedPreferences.setMockInitialValues({});

    final controller = await ThemeController.load();

    expect(controller.themeMode, ThemeMode.system);
  });

  test('saves and restores the selected light or dark theme', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = await ThemeController.load();

    await controller.setThemeMode(ThemeMode.dark);
    expect(controller.themeMode, ThemeMode.dark);

    final reloadedController = await ThemeController.load();
    expect(reloadedController.themeMode, ThemeMode.dark);

    await reloadedController.setThemeMode(ThemeMode.light);
    final finalController = await ThemeController.load();
    expect(finalController.themeMode, ThemeMode.light);
  });
}

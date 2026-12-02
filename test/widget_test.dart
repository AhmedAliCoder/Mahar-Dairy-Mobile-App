// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/SplashScreen/splash.dart';
import 'package:mahar_dairy_farm/main.dart';
import 'package:mahar_dairy_farm/utils/controllers/theme_controller.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App starts on the splash screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeController = await ThemeController.load();
    await tester.pumpWidget(
      MyApp(
        themeController: themeController,
        connectionMonitor: ConnectionMonitor.instance,
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Welcome to Mahar Dairy Farm'), findsOneWidget);
  });
}

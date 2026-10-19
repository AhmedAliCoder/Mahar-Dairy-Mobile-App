import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/my_routes.dart';
import 'package:mahar_dairy_farm/utils/theme/theme.dart';
import 'package:provider/provider.dart';
import 'package:mahar_dairy_farm/SplashScreen/splash.dart';
import 'package:mahar_dairy_farm/utils/controllers/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = await ThemeController.load();
  runApp(MyApp(themeController: themeController));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => AnimalProvider()),
        ChangeNotifierProvider.value(value: themeController),
      ],
      child: Consumer<ThemeController>(
        builder:
            (context, controller, _) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: TAppTheme.lightTheme,
              darkTheme: TAppTheme.darkTheme,
              themeMode: controller.themeMode,
              routes: MyRoutes.getRoutes(),
              home: const SplashScreen(),
            ),
      ),
    );
  }
}

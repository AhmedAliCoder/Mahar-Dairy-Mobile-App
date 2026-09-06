import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/backend/src/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/backend/src/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/buyer/buyer_navigation_menu.dart';
import 'package:mahar_dairy_farm/myRoutes.dart';
import 'package:mahar_dairy_farm/role.dart';
import 'package:mahar_dairy_farm/utils/theme/theme.dart';
import 'package:provider/provider.dart';
import 'package:mahar_dairy_farm/SplashScreen/splash.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => AnimalProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TAppTheme.lightTheme, // ✅ Light Theme
        darkTheme: TAppTheme.darkTheme, // ✅ Dark Theme
        themeMode: ThemeMode.system, // system / light / dark
        routes: MyRoutes.getRoutes(),
        home: const AddAnimalScreen(),
      ),
    );
  }
}

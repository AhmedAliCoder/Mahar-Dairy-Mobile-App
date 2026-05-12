import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:mahar_dairy_farm/admin/Providers/user_provider.dart';
import 'package:mahar_dairy_farm/utils/theme/theme.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

import 'package:mahar_dairy_farm/admin/Class/myRoutes.dart';
import 'package:mahar_dairy_farm/admin/Screens/SplashScreen/splash.dart';

import 'package:mahar_dairy_farm/admin/Providers/user_detail.dart';
import 'package:mahar_dairy_farm/admin/Providers/auth_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/animal_registratin_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/FeedProviders/feed_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/MilkProviders/milk_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/registration_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/MilkProviders/worker_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/Filter%20Provider/filter.dart';
import 'package:mahar_dairy_farm/admin/Providers/CowProvider/cows_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/MilkProviders/milk_record.dart';
import 'package:mahar_dairy_farm/admin/Providers/Medical/add_medical.dart';
import 'package:mahar_dairy_farm/admin/Providers/InventoryProviders/InventoryProvider.dart';
import 'package:mahar_dairy_farm/admin/Providers/DailyRecordProvider/dailyRecordProvider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserDetail()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AnimalRegistratinProvider()),
        ChangeNotifierProvider(create: (_) => FeedProvider()),
        ChangeNotifierProvider(create: (_) => MilkProvider()),
        ChangeNotifierProvider(create: (_) => RegistrationProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => WorkerProvider()),
        ChangeNotifierProvider(create: (_) => FilterProvider()),
        ChangeNotifierProvider(create: (_) => CowsProvider()),
        ChangeNotifierProvider(create: (_) => MilkRecordProvider()),
        ChangeNotifierProvider(create: (_) => AddMedical()),
        ChangeNotifierProvider(create: (_) => FeedInventoryProvider()),
        ChangeNotifierProvider(create: (_) => DairyRecordProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TAppTheme.lightTheme, // ✅ Light Theme
        darkTheme: TAppTheme.darkTheme, // ✅ Dark Theme
        themeMode: ThemeMode.system, // system / light / dark
        routes: MyRoutes.getRoutes(),
        home: const SplashScreen(),
      ),
    );
  }
}

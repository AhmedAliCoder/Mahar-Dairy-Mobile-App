import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/seller/seller_navigation_menu.dart';
import 'package:online_cattle_mandi/utils/theme/theme.dart';

void main() async {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Online Cattle Mandi',
      theme: TAppTheme.lightTheme,
      darkTheme: TAppTheme.darkTheme,
      themeMode: ThemeMode.system,

      // Show first Screen
      home: SellerNavigationMenu(),
    );
  }
}

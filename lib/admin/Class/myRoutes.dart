import 'package:flutter/cupertino.dart';
import 'package:mahar_dairy_farm/admin/Screens/AdminScreen/AnimalRegistration/animalRegistrationPage.dart';
import 'package:mahar_dairy_farm/admin/Screens/Dashboard/Dashboard.dart';
import 'package:mahar_dairy_farm/admin/Screens/Dashboard/UserDashboard/user_dashboard.dart';
import 'package:mahar_dairy_farm/admin/Screens/Home/Home.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';

class MyRoutes {
  static const String login = "/login";
  static const String homePage = "/home";
  static const String dashboard = "/dashboard";
  static const String userdashboard = "/userdashboard";
  static const String animalRegistration = "/animalRegistration";
  static const String feedEntry = "/feedEntry";

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      login: (context) => const LoginScreen(),
      homePage: (context) => const home(),
      dashboard: (context) => const Dashboard(),
      userdashboard: (context) => const UserDashboard(),
      animalRegistration: (context) => const AnimalRegistrationPage(),
      // feedEntry: (context) => const feedEntryPage(),
    };
  }
}

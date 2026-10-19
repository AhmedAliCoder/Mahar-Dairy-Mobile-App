import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';

class MyRoutes {
  static const String login = "/login";
  static const String admin = "/admin";
  static const String user = "/user";

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      login: (context) => const LoginScreen(),
      admin: (context) => const AdminNavigationMenu(),
      user: (context) => const UserNavigationMenu(),
    };
  }
}

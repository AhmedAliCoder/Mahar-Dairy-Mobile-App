<<<<<<< HEAD
import 'package:flutter/cupertino.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/buyer/buyer_navigation_menu.dart';
=======
import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48

class MyRoutes {
  static const String login = "/login";
  static const String admin = "/admin";
  static const String user = "/user";

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      login: (context) => const LoginScreen(),
      admin: (context) => const AdminNavigationMenu(),
<<<<<<< HEAD
      buyer: (context) => const BuyerNavigationMenu(),
=======
      user: (context) => const UserNavigationMenu(),
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
    };
  }
}

import 'package:flutter/cupertino.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';

class MyRoutes {
  static const String login = "/login";
  static const String admin = "/admin";
  static const String buyer = "/buyer";

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      login: (context) => const LoginScreen(),
      admin: (context) => const Placeholder(),
      buyer: (context) => const Placeholder(),
    };
  }
}

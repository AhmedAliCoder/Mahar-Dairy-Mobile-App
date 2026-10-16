import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkUserData();
    });
  }

  checkUserData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('authToken');
    final role = prefs.getString('role');

    await Future.delayed(const Duration(seconds: 1));
    //checking if the user detail is available then
    if (token != null && token.isNotEmpty) {
      //get user data from the preference and store it in userdetail class
      /*  Provider.of<UserDetail>(
        context,
        listen: false,
      ).setUserDetailByPreferences();
*/
      if (role == 'admin') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const AdminNavigationMenu()),
          (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const UserNavigationMenu()),
          (route) => false,
        );
      }
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.white,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SpinKitPouringHourGlass(color: TColors.primaryColor, size: 80),
            const SizedBox(height: 150),
            Center(
              child: Image.asset(
                "assets/Logo.png", // Your logo or image
                width: 150,
                height: 150,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Welcome to Mahar Dairy Farm",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

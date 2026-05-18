import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/buyer/buyer_navigation_menu.dart';

class LoginController {
  /// Controllers
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();

  /// States
  bool rememberMe = false;
  bool obscurePassword = true;
  bool isLoading = false;

  /// Toggle Password
  void togglePasswordVisibility() {
    obscurePassword = !obscurePassword;
  }

  /// Toggle Remember Me
  void toggleRemember(bool? value) {
    rememberMe = value ?? false;
  }

  /// LOGIN FUNCTION
  Future<void> login(BuildContext context) async {
    try {
      isLoading = true;

      String emailText = email.text.trim();
      String passwordText = password.text.trim();

      if (emailText.isEmpty || passwordText.isEmpty) {
        throw "Please fill all fields";
      }

      /// 🔐 Firebase Login
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: emailText, password: passwordText);

      String uid = userCredential.user!.uid;

      /// 🔥 Get role
      DocumentSnapshot userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (!userDoc.exists) {
        throw "User data not found";
      }

      String role = userDoc['role'] ?? 'buyer';

      /// 💾 Save login
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);

      /// 🚀 Navigate
      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminNavigationMenu()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const BuyerNavigationMenu()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      isLoading = false;
    }
  }

  /// Dispose
  void dispose() {
    email.dispose();
    password.dispose();
  }
}

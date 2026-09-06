import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/buyer/buyer_navigation_menu.dart';

class LoginController {
  /// =========================================================
  /// API BASE URL
  /// =========================================================

  // Android Emulator:
  // http://10.0.2.2:5000/api
  //
  // Physical Mobile:
  // http://YOUR_PC_IP:5000/api
  //
  // Example:
  // http://192.168.1.100:5000/api

  static const String baseUrl = 'http://10.0.2.2:5000/api';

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

  /// =========================================================
  /// LOGIN FUNCTION
  /// =========================================================

  Future<void> login(BuildContext context) async {
    try {
      isLoading = true;

      final emailText = email.text.trim();
      final passwordText = password.text.trim();

      if (emailText.isEmpty || passwordText.isEmpty) {
        throw Exception('Please fill all fields');
      }

      /// =====================================================
      /// LOGIN THROUGH NODE.JS API
      /// =====================================================

      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': emailText, 'password': passwordText}),
      );

      /// Convert response to JSON
      final data = jsonDecode(response.body);

      /// =====================================================
      /// SUCCESS
      /// =====================================================

      if (response.statusCode == 200) {
        final user = data['user'];

        if (user == null) {
          throw Exception('User data not found');
        }

        final String userId = user['id']?.toString() ?? '';

        final String role = user['role']?.toString().toLowerCase() ?? 'buyer';

        final String? token = data['token']?.toString();

        /// ===================================================
        /// SAVE LOGIN INFORMATION
        /// ===================================================

        final prefs = await SharedPreferences.getInstance();

        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userId', userId);
        await prefs.setString('role', role);

        if (token != null && token.isNotEmpty) {
          await prefs.setString('token', token);
        }

        /// ===================================================
        /// NAVIGATION
        /// ===================================================

        if (!context.mounted) return;

        if (role == 'admin') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const AdminNavigationMenu(),
            ),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const BuyerNavigationMenu(),
            ),
          );
        }
      }
      /// =====================================================
      /// INVALID LOGIN
      /// =====================================================
      else if (response.statusCode == 401) {
        throw Exception(data['message'] ?? 'Invalid email or password');
      }
      /// =====================================================
      /// OTHER SERVER ERROR
      /// =====================================================
      else {
        throw Exception(data['message'] ?? 'Login failed. Please try again.');
      }
    } catch (e) {
      if (!context.mounted) return;

      String message = e.toString();

      if (message.startsWith('Exception: ')) {
        message = message.replaceFirst('Exception: ', '');
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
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

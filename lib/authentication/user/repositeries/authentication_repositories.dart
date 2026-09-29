import 'dart:convert';
import 'package:flutter/foundation.dart'; // 🔴 kIsWeb ke liye yeh import zaroori hai
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mahar_dairy_farm/SplashScreen/splash.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/buyer/buyer_navigation_menu.dart';

class AuthenticationRepository {
  AuthenticationRepository._();

  static final AuthenticationRepository instance = AuthenticationRepository._();

  /// =========================================================
  /// API BASE URL (Dynamic for Web, Emulator, and Real Mobile)
  /// =========================================================

  static const String pcIPAddress = "10.17.19.78"; // Aapke PC ka Wi-Fi IP
  static const bool isPhysicalMobile =
      true; // Real mobile ke liye true, Emulator ke liye false karein

  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:5000/api'; // Web ke liye
    } else if (isPhysicalMobile) {
      return 'http://$pcIPAddress:5000/api'; // Real Mobile (Data Cable) ke liye
    } else {
      return 'http://10.0.2.2:5000/api'; // Android Emulator ke liye
    }
  }

  /// =========================================================
  /// SCREEN REDIRECT
  /// =========================================================

  Future<void> screenRedirect(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    final bool isFirstTime = prefs.getBool('isFirstTime') ?? true;
    final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final String role = prefs.getString('role') ?? 'buyer';

    if (!context.mounted) return;

    if (isFirstTime) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SplashScreen()),
      );
    } else if (isLoggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const BuyerNavigationMenu()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  /// =========================================================
  /// REGISTER USER
  /// =========================================================

  Future<Map<String, dynamic>> registerWithEmailAndPassword({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
    String role = 'buyer',
    String profilePicture = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullName,
          'username': username,
          'email': email,
          'phoneNumber': phoneNumber,
          'password': password,
          'role': role,
          'profilePicture': profilePicture,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return data;
      }

      throw Exception(
        data['message'] ?? 'Registration failed. Please try again.',
      );
    } catch (e) {
      debugPrint('Registration Error: $e');
      rethrow;
    }
  }

  /// =========================================================
  /// LOGIN USER
  /// =========================================================

  Future<Map<String, dynamic>> loginWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      }

      throw Exception(data['message'] ?? 'Invalid email or password.');
    } catch (e) {
      debugPrint('Login Error: $e');
      rethrow;
    }
  }

  /// =========================================================
  /// LOGOUT USER
  /// =========================================================

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('isLoggedIn');
    await prefs.remove('userId');
    await prefs.remove('role');
    await prefs.remove('token');
  }

  /// =========================================================
  /// CHECK LOGIN STATUS
  /// =========================================================

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isLoggedIn') ?? false;
  }

  /// =========================================================
  /// GET CURRENT USER ID
  /// =========================================================

  Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userId');
  }

  /// =========================================================
  /// GET JWT TOKEN
  /// =========================================================

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  /// =========================================================
  /// GET USER ROLE
  /// =========================================================

  Future<String> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('role') ?? 'buyer';
  }
}

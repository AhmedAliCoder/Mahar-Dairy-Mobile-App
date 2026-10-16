<<<<<<< HEAD
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';
import 'package:mahar_dairy_farm/utils/roles.dart';
import 'package:provider/provider.dart';
=======
import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48

class LoginController {
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();

  bool rememberMe = false;
  bool obscurePassword = true;
  bool isLoading = false;

  void togglePasswordVisibility() {
    obscurePassword = !obscurePassword;
  }

  void toggleRemember(bool? value) {
    rememberMe = value ?? false;
  }

<<<<<<< HEAD
  /// =========================================================
  /// LOGIN FUNCTION
  /// =========================================================

=======
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
  Future<void> login(BuildContext context) async {
    try {
      isLoading = true;

      final emailText = email.text.trim();
<<<<<<< HEAD
      final passwordText = password.text.trim();

      if (emailText.isEmpty || passwordText.isEmpty) {
        throw Exception('Please fill all fields');
      }

      /// =====================================================
      /// LOGIN THROUGH NODE.JS API
      /// =====================================================

      // Yahan APIConstants.baseUrl use kiya gaya hai taake Web/Mobile dono par chale
      final response = await http.post(
        Uri.parse('${APIConstants.baseUrl}/auth/login'),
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

        final String role = AppRoles.normalize(user['role']?.toString());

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

        if (context.mounted && userId.isNotEmpty) {
          await context.read<UserProvider>().fetchUser(userId);
        }

        /// ===================================================
        /// NAVIGATION
        /// ===================================================

        if (!context.mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AppRoles.homeFor(role)),
        );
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
=======
      final passwordText = password.text;
      if (emailText.isEmpty || passwordText.isEmpty) {
        throw const ApiException('Please fill all fields.');
      }

      final response = await AuthenticationRepository.instance
          .signInWithEmailAndPassword(email: emailText, password: passwordText);
      if (!context.mounted) return;

      final user = response['user'] as Map<String, dynamic>;
      final role = user['role'] as String? ?? 'user';
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) =>
                  role == 'admin'
                      ? const AdminNavigationMenu()
                      : const UserNavigationMenu(),
        ),
      );
    } catch (error) {
      if (error is ApiException && error.code == 'email_not_verified') {
        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VerifyEmailScreen(email: email.text.trim()),
            ),
          );
        }
        return;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
    } finally {
      isLoading = false;
    }
  }

  void dispose() {
    email.dispose();
    password.dispose();
  }
}

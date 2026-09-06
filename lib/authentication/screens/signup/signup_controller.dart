import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';

class SignUpController {
  /// =========================================================
  /// API BASE URL
  /// =========================================================

  // Android Emulator:
  // http://10.0.2.2:5000/api
  //
  // Physical Android phone:
  // http://YOUR_PC_IP:5000/api

  static const String baseUrl = 'http://10.0.2.2:5000/api';

  /// Form Key
  final GlobalKey<FormState> signUpFormKey = GlobalKey<FormState>();

  /// Text Controllers
  final TextEditingController fullName = TextEditingController();
  final TextEditingController username = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController password = TextEditingController();

  /// States
  bool isChecked = false;
  bool obscurePassword = true;
  bool isLoading = false;

  /// =========================================================
  /// Toggle password visibility
  /// =========================================================

  void togglePasswordVisibility() {
    obscurePassword = !obscurePassword;
  }

  /// =========================================================
  /// Toggle terms checkbox
  /// =========================================================

  void toggleCheckbox(bool? value) {
    isChecked = value ?? false;
  }

  /// =========================================================
  /// Form Validation
  /// =========================================================

  bool validateForm() {
    if (!signUpFormKey.currentState!.validate()) {
      return false;
    }

    if (!isChecked) {
      return false;
    }

    return true;
  }

  /// =========================================================
  /// SIGNUP FUNCTION
  /// =========================================================

  Future<void> signup(BuildContext context) async {
    try {
      /// Start Loading
      isLoading = true;

      /// Validate Form
      if (!validateForm()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all fields and accept the terms.'),
          ),
        );
        return;
      }

      /// =====================================================
      /// GET FORM DATA
      /// =====================================================

      final String fullNameText = fullName.text.trim();
      final String usernameText = username.text.trim();
      final String emailText = email.text.trim();
      final String phoneText = phone.text.trim();
      final String passwordText = password.text.trim();

      /// =====================================================
      /// SEND DATA TO NODE.JS BACKEND
      /// =====================================================

      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullNameText,
          'username': usernameText,
          'email': emailText,
          'phoneNumber': phoneText,
          'password': passwordText,
          'role': 'buyer',
          'profilePicture': '',
        }),
      );

      /// Convert response to JSON
      final data = jsonDecode(response.body);

      /// =====================================================
      /// SUCCESS
      /// =====================================================

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Account created successfully!'),
          ),
        );

        /// Go to Email Verification screen
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const VerifyEmailScreen()),
        );
      }
      /// =====================================================
      /// USER ALREADY EXISTS
      /// =====================================================
      else if (response.statusCode == 409) {
        throw Exception(data['message'] ?? 'Email or username already exists.');
      }
      /// =====================================================
      /// VALIDATION ERROR
      /// =====================================================
      else if (response.statusCode == 400) {
        throw Exception(data['message'] ?? 'Invalid registration information.');
      }
      /// =====================================================
      /// SERVER ERROR
      /// =====================================================
      else {
        throw Exception(
          data['message'] ?? 'Registration failed. Please try again.',
        );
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

  /// =========================================================
  /// Dispose controllers
  /// =========================================================

  void dispose() {
    fullName.dispose();
    username.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
  }
}

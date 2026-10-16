import 'dart:convert';

import 'package:flutter/material.dart';
<<<<<<< HEAD
import 'package:http/http.dart' as http;

import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';
// API Constants ko import kiya gaya hai
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';
=======
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/models/user_model.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48

class SignUpController {
  final GlobalKey<FormState> signUpFormKey = GlobalKey<FormState>();

  final TextEditingController fullName = TextEditingController();
  final TextEditingController username = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController password = TextEditingController();

  bool isChecked = false;
  bool obscurePassword = true;
  bool isLoading = false;

<<<<<<< HEAD
  /// =========================================================
  /// Toggle password visibility
  /// =========================================================

=======
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
  void togglePasswordVisibility() {
    obscurePassword = !obscurePassword;
  }

<<<<<<< HEAD
  /// =========================================================
  /// Toggle terms checkbox
  /// =========================================================

=======
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
  void toggleCheckbox(bool? value) {
    isChecked = value ?? false;
  }

<<<<<<< HEAD
  /// =========================================================
  /// Form Validation
  /// =========================================================

=======
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
  bool validateForm() {
    return signUpFormKey.currentState!.validate() && isChecked;
  }

<<<<<<< HEAD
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
=======
  Future<void> signup(BuildContext context) async {
    try {
      isLoading = true;
      final response = await AuthenticationRepository.instance
          .registerWithEmailAndPassword(
            fullName: fullName.text.trim(),
            username: username.text.trim(),
            email: email.text.trim(),
            phoneNumber: phone.text.trim(),
            password: password.text,
          );
      if (!context.mounted) return;

      if (response['verificationRequired'] == true) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VerifyEmailScreen(email: email.text.trim()),
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
          ),
        );
        return;
      }

<<<<<<< HEAD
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

      // Yahan APIConstants.baseUrl use kiya gaya hai taake Web/Mobile dono par chale
      final response = await http.post(
        Uri.parse('${APIConstants.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullNameText,
          'username': usernameText,
          'email': emailText,
          'phoneNumber': phoneText,
          'password': passwordText,
          'role': 'user', // backend always stores public sign-ups as user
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
=======
      final user = UserModel.fromJson(response['user'] as Map<String, dynamic>);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder:
              (_) =>
                  user.role == 'admin'
                      ? const AdminNavigationMenu()
                      : const UserNavigationMenu(),
        ),
        (_) => false,
      );
    } catch (error) {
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

<<<<<<< HEAD
  /// =========================================================
  /// Dispose controllers
  /// =========================================================

=======
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
  void dispose() {
    fullName.dispose();
    username.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
  }
}

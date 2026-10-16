import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';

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

  Future<void> login(BuildContext context) async {
    try {
      isLoading = true;

      final emailText = email.text.trim();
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
    } finally {
      isLoading = false;
    }
  }

  void dispose() {
    email.dispose();
    password.dispose();
  }
}

import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/utils/roles.dart';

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
    isLoading = true;
    try {
      final emailText = email.text.trim();
      final passwordText = password.text;
      if (emailText.isEmpty || passwordText.isEmpty) {
        throw const ApiException('Please fill all fields.');
      }

      final response = await AuthenticationRepository.instance
          .signInWithEmailAndPassword(email: emailText, password: passwordText);
      if (!context.mounted) return;

      final rawUser = response['user'];
      if (rawUser is! Map<String, dynamic>) {
        throw StateError('The server did not return user details.');
      }
      final role = rawUser['role']?.toString() ?? 'user';
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AppRoles.homeFor(role)),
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

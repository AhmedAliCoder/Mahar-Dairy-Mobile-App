import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/demo_accounts.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/utils/roles.dart';
import 'package:provider/provider.dart';

class LoginController {
  LoginController({
    Future<Map<String, dynamic>> Function({
      required String email,
      required String password,
    })?
    signIn,
  }) : _signIn =
           signIn ??
           AuthenticationRepository.instance.signInWithEmailAndPassword;

  final Future<Map<String, dynamic>> Function({
    required String email,
    required String password,
  })
  _signIn;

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

  /// =========================================================
  /// LOGIN FUNCTION
  /// =========================================================

  Future<void> login(BuildContext context) async {
    try {
      isLoading = true;

      final emailText = email.text.trim();
      final passwordText = password.text;

      if (emailText.isEmpty || passwordText.isEmpty) {
        throw Exception('Please fill all fields');
      }
      if (!DemoAccounts.isAllowedIdentifier(emailText)) {
        throw Exception('Enter a valid email address');
      }

      final response = await _signIn(email: emailText, password: passwordText);
      final rawUser = response['user'];
      if (rawUser is! Map<String, dynamic>) {
        throw const ApiException('The server did not return user details.');
      }
      final user = UserModel.fromJson(rawUser);
      if (user.id.isEmpty) {
        throw const ApiException(
          'The server returned an invalid user profile.',
        );
      }
      final role = AppRoles.normalize(user.role);

      if (!context.mounted) return;
      context.read<UserProvider>().setUser(user);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AppRoles.homeFor(role)),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      isLoading = false;
    }
  }

  void dispose() {
    email.dispose();
    password.dispose();
  }
}

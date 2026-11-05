import 'package:flutter/foundation.dart';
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
      required String identifier,
      required String password,
    })?
    signIn,
  }) : _signIn =
           signIn ?? AuthenticationRepository.instance.signInWithCredentials;

  final Future<Map<String, dynamic>> Function({
    required String identifier,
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

      if (emailText.isEmpty) {
        throw const ApiException('Please enter your username or email.');
      }
      if (passwordText.isEmpty) {
        throw const ApiException('Please enter your password.');
      }
      if (!DemoAccounts.isAllowedIdentifier(emailText)) {
        throw const ApiException('Please enter a valid username or email.');
      }

      final response = await _signIn(
        identifier: emailText,
        password: passwordText,
      );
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
    } on ApiException catch (error) {
      if (!context.mounted) return;

      if (kDebugMode) {
        debugPrint(
          'Login request failed (status: ${error.statusCode ?? 'local'}, '
          'code: ${error.code ?? 'none'}).',
        );
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Login failed unexpectedly: $error');
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to connect to the server. Please try again.'),
        ),
      );
    } finally {
      isLoading = false;
    }
  }

  void dispose() {
    email.dispose();
    password.dispose();
  }
}

import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/utils/local_storage/token_storage.dart';
import 'package:mahar_dairy_farm/utils/roles.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthenticationRepository {
  AuthenticationRepository._();
  static final instance = AuthenticationRepository._();

  Future<Map<String, dynamic>> registerWithEmailAndPassword({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    final response = await ApiClient.post('auth/register', {
      'fullName': fullName,
      'username': username,
      'email': email,
      'phoneNumber': phoneNumber,
      'password': password,
    });
    await _saveSessionIfPresent(response);
    return response;
  }

  Future<Map<String, dynamic>> signInWithCredentials({
    required String identifier,
    required String password,
  }) async {
    final response = await ApiClient.post('auth/login', {
      'identifier': identifier,
      'password': password,
    });
    await _saveSessionIfPresent(response);
    return response;
  }

  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    final response = await ApiClient.post('auth/verify-email', {
      'email': email,
      'code': code,
    });
    await _saveSessionIfPresent(response);
  }

  Future<void> resendVerificationCode(String email) async {
    await ApiClient.post('auth/resend-verification', {'email': email});
  }

  Future<void> sendPasswordResetCode(String email) async {
    await ApiClient.post('auth/forgot-password', {'email': email});
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    await ApiClient.post('auth/reset-password', {
      'email': email,
      'code': code,
      'password': password,
    });
  }

  Future<UserModel> getCurrentUser() async {
    final response = await ApiClient.get('auth/me', authenticated: true);
    final user = response['user'];
    if (user is! Map<String, dynamic>) {
      throw const ApiException('The server returned an invalid user profile.');
    }
    return UserModel.fromJson(user);
  }

  Future<void> screenRedirect(BuildContext context) async {
    final token = await TokenStorage.read();
    if (!context.mounted) return;
    if (token == null || token.isEmpty) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    try {
      final user = await getCurrentUser();
      if (!context.mounted) return;
      await _saveProfile(user);
      if (!context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AppRoles.homeFor(user.role)),
      );
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      await logout();
      if (!context.mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<bool> logout() async {
    var remotelyRevoked = false;
    try {
      await ApiClient.post('auth/logout', const {}, authenticated: true);
      remotelyRevoked = true;
    } on ApiException {
      // Local sign-out must still complete when the API cannot revoke the token.
    } finally {
      await TokenStorage.clear();
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove('userId');
      await preferences.remove('role');
      await preferences.remove('isLoggedIn');
    }
    return remotelyRevoked;
  }

  Future<void> _saveSessionIfPresent(Map<String, dynamic> response) async {
    final token = response['token'];
    final user = response['user'];
    if (response['verificationRequired'] == true) return;
    if (token is! String || token.isEmpty || user is! Map<String, dynamic>) {
      throw const ApiException(
        'The server returned an incomplete sign-in response.',
      );
    }

    await TokenStorage.write(token);
    await _saveProfile(UserModel.fromJson(user));
  }

  Future<void> _saveProfile(UserModel user) async {
    if (user.id.isEmpty) {
      throw const ApiException('The server returned an invalid user profile.');
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('userId', user.id);
    await preferences.setString('role', AppRoles.normalize(user.role));
    await preferences.setBool('isLoggedIn', true);
  }
}

import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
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

  Future<Map<String, dynamic>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final response = await ApiClient.post('auth/login', {
      'email': email,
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

  Future<void> screenRedirect(BuildContext context) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('authToken');
    final role = preferences.getString('role');
    if (!context.mounted) return;
    if (token == null || token.isEmpty) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    Navigator.pushReplacementNamed(
      context,
      role == 'admin' ? '/admin' : '/user',
    );
  }

  Future<void> logout() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('authToken');
    await preferences.remove('userId');
    await preferences.remove('role');
    await preferences.remove('isLoggedIn');
  }

  Future<void> _saveSessionIfPresent(Map<String, dynamic> response) async {
    final token = response['token'];
    final user = response['user'];
    if (token is! String || user is! Map<String, dynamic>) return;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('authToken', token);
    await preferences.setString('userId', user['id'] as String);
    await preferences.setString('role', user['role'] as String? ?? 'user');
    await preferences.setBool('isLoggedIn', true);
  }
}

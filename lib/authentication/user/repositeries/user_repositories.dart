import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mahar_dairy_farm/utils/http/api_client.dart';
import '../models/user_model.dart';

/// Repository class for user-related API operations.
class UserRepository {
  static String get baseUrl => ApiClient.baseUrl;

  /// Save user data to PostgreSQL through Node.js API
  Future<UserModel> saveUserRecord(UserModel user) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users'),
        headers: await ApiClient.jsonHeaders(),
        body: jsonEncode(user.toJson()),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return UserModel.fromJson(data['user'] ?? data);
      }

      throw Exception(
        data['message'] ?? 'Something went wrong while saving user.',
      );
    } catch (e) {
      throw Exception('Unable to save user: $e');
    }
  }

  /// Fetch single user by ID
  Future<UserModel> fetchUserDetails(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/$userId'),
        headers: await ApiClient.jsonHeaders(),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return UserModel.fromJson(data['user'] ?? data);
      }

      if (response.statusCode == 404) {
        throw Exception('User not found');
      }

      throw Exception(
        data['message'] ?? 'Something went wrong while fetching user.',
      );
    } catch (e) {
      throw Exception('Unable to fetch user: $e');
    }
  }

  /// Update user data
  Future<UserModel> updateUserRecord(UserModel user) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/${user.id}'),
        headers: await ApiClient.jsonHeaders(),
        body: jsonEncode(user.toJson()),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return UserModel.fromJson(data['user'] ?? data);
      }

      if (response.statusCode == 404) {
        throw Exception('User not found');
      }

      throw Exception(
        data['message'] ?? 'Something went wrong while updating user.',
      );
    } catch (e) {
      throw Exception('Unable to update user: $e');
    }
  }

  /// Delete user
  Future<void> deleteUserRecord(String userId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/users/$userId'),
        headers: await ApiClient.jsonHeaders(),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return;
      }

      final data = jsonDecode(response.body);

      throw Exception(
        data['message'] ?? 'Something went wrong while deleting user.',
      );
    } catch (e) {
      throw Exception('Unable to delete user: $e');
    }
  }

  /// Get all users
  Future<List<UserModel>> getAllUsers() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users'),
        headers: await ApiClient.jsonHeaders(),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List users = data['users'] ?? data;

        return users
            .map((user) => UserModel.fromJson(Map<String, dynamic>.from(user)))
            .toList();
      }

      throw Exception(
        data['message'] ?? 'Something went wrong while fetching users.',
      );
    } catch (e) {
      throw Exception('Unable to fetch users: $e');
    }
  }
}

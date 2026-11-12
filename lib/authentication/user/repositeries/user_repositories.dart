import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart' as api;

/// Repository class for user-related API operations.
class UserRepository {
  /// Account creation must use the registration flow, which requires credentials.
  Future<UserModel> saveUserRecord(UserModel _) async {
    throw const api.ApiException(
      'Create accounts through the registration flow.',
    );
  }

  /// Fetch the signed-in user and ensure it matches the requested account.
  Future<UserModel> fetchUserDetails(String userId) async {
    final response = await api.ApiClient.get('auth/me', authenticated: true);
    final userData = response['user'];
    if (userData is! Map<String, dynamic>) {
      throw const api.ApiException(
        'The server returned an invalid user profile.',
      );
    }
    final user = UserModel.fromJson(userData);
    if (user.id != userId) {
      throw const api.ApiException(
        'The requested user does not match the session.',
      );
    }
    return user;
  }

  /// Update the signed-in user's editable profile fields.
  Future<UserModel> updateUserRecord(UserModel user) async {
    final response = await api.ApiClient.patch('users/me', {
      'fullName': user.fullName,
      'username': user.username,
      'phoneNumber': user.phoneNumber,
      'profilePicture': user.profilePicture,
    }, authenticated: true);
    final userData = response['user'];
    if (userData is! Map<String, dynamic>) {
      throw const api.ApiException(
        'The server returned an invalid user profile.',
      );
    }
    final savedUser = UserModel.fromJson(userData);
    if (savedUser.id != user.id) {
      throw const api.ApiException('The server updated a different user.');
    }
    return savedUser;
  }

  /// Delete a user account. The server restricts this endpoint to admins.
  Future<void> deleteUserRecord(String userId) async {
    await api.ApiClient.delete('users/$userId', authenticated: true);
  }

  /// Fetch all users. The server restricts this endpoint to admins.
  Future<List<UserModel>> getAllUsers() async {
    final response = await api.ApiClient.get('users', authenticated: true);
    final users = response['users'];
    if (users is! List) {
      throw const api.ApiException('The server returned an invalid user list.');
    }
    return users
        .whereType<Map>()
        .map((user) => UserModel.fromJson(Map<String, dynamic>.from(user)))
        .toList();
  }
}

import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';

class UserRepository {
  Future<UserModel> fetchUserDetails(String userId) async {
    final response = await ApiClient.get('auth/me', authenticated: true);
    final currentUser = UserModel.fromJson(
      response['user'] as Map<String, dynamic>,
    );
    if (currentUser.id != userId) {
      throw const ApiException(
        'The requested user does not match the session.',
      );
    }
    return currentUser;
  }

  Future<void> updateUserRecord(UserModel user) async {
    final response = await ApiClient.patch('users/me', {
      'fullName': user.fullName,
      'username': user.username,
      'phoneNumber': user.phoneNumber,
      'profilePicture': user.profilePicture,
    }, authenticated: true);
    final savedUser = UserModel.fromJson(
      response['user'] as Map<String, dynamic>,
    );
    if (savedUser.id != user.id) {
      throw const ApiException('The server updated a different user.');
    }
  }

  Future<void> deleteUserRecord(String userId) async {
    await ApiClient.delete('users/$userId', authenticated: true);
  }

  Future<List<UserModel>> getAllUsers() async {
    final response = await ApiClient.get('users', authenticated: true);
    final users = response['users'] as List<dynamic>;
    return users
        .map((user) => UserModel.fromJson(user as Map<String, dynamic>))
        .toList();
  }
}

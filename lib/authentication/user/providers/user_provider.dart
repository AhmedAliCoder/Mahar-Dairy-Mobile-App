import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../repositeries/user_repositories.dart';

class UserProvider with ChangeNotifier {
  final UserRepository _userRepository = UserRepository();

  UserModel _user = UserModel.empty();
  bool _isLoading = false;

  UserModel get user => _user;
  bool get isLoading => _isLoading;

  void setUser(UserModel user) {
    _user = user;
    notifyListeners();
  }

  /// Fetch user from PostgreSQL through Node.js API
  Future<void> fetchUser(String id) async {
    try {
      _isLoading = true;
      notifyListeners();

      _user = await _userRepository.fetchUserDetails(id);
    } catch (e) {
      debugPrint('Fetch User Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Create user in PostgreSQL through Node.js API
  Future<void> createUser(UserModel userModel) async {
    try {
      _isLoading = true;
      notifyListeners();

      _user = await _userRepository.saveUserRecord(userModel);
    } catch (e) {
      debugPrint('Create User Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update user in PostgreSQL through Node.js API
  Future<void> updateUser(UserModel updatedUser) async {
    try {
      _isLoading = true;
      notifyListeners();

      _user = await _userRepository.updateUserRecord(updatedUser);
    } catch (e) {
      debugPrint('Update User Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear current user
  void clearUser() {
    _user = UserModel.empty();
    notifyListeners();
  }
}

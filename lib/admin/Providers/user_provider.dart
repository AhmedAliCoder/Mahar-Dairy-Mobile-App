import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/models/user_model.dart';
import 'package:mahar_dairy_farm/data/repositeries/user_repositories.dart';

class UserProvider extends ChangeNotifier {
  final UserRepository _userRepository = UserRepository();

  /// 🔹 State Variables
  UserModel _user = UserModel.empty();
  bool _isLoading = false;
  String? _error;

  /// 🔹 Getters
  UserModel get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// 🔹 Set Loading
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// 🔹 Set Error
  void _setError(String? message) {
    _error = message;
    notifyListeners();
  }

  /// 🔹 Clear Error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ============================================================
  // 🔥 CRUD OPERATIONS
  // ============================================================

  /// ✅ Create / Save User
  Future<void> createUser(UserModel user) async {
    try {
      _setLoading(true);
      _setError(null);

      await _userRepository.saveUserRecord(user);

      _user = user;
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// ✅ Fetch User
  Future<void> fetchUser(String userId) async {
    try {
      _setLoading(true);
      _setError(null);

      final userData = await _userRepository.fetchUserDetails(userId);
      _user = userData;
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// ✅ Update User
  Future<void> updateUser(UserModel updatedUser) async {
    try {
      _setLoading(true);
      _setError(null);

      await _userRepository.updateUserRecord(updatedUser);
      _user = updatedUser;
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// ✅ Delete User
  Future<void> deleteUser(String userId) async {
    try {
      _setLoading(true);
      _setError(null);

      await _userRepository.deleteUserRecord(userId);
      _user = UserModel.empty();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// ✅ Realtime Stream (Optional Advanced)
  void listenToUser(String userId) {
    _userRepository.streamUser(userId).listen((userData) {
      _user = userData;
      notifyListeners();
    });
  }
}

import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/data/repositeries/user_repositories.dart';

class UserProvider with ChangeNotifier {
  final UserRepository _repository = UserRepository();

  UserModel _user = UserModel.empty();
  bool _isLoading = false;

  UserModel get user => _user;
  bool get isLoading => _isLoading;

  /// 🔹 Fetch User Data
  Future<void> fetchUser(String uid) async {
    try {
      _isLoading = true;
      notifyListeners();

      _user = await _repository.fetchUserDetails(uid);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 🔹 Update User
  Future<void> updateUser(UserModel updatedUser) async {
    await _repository.updateUserRecord(updatedUser);
    _user = updatedUser;
    notifyListeners();
  }

  /// 🔹 Clear User (Logout case)
  void clearUser() {
    _user = UserModel.empty();
    notifyListeners();
  }
}

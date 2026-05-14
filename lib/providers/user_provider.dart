import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mahar_dairy_farm/authentication/models/user_model.dart';

class UserProvider with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  UserModel _user = UserModel.empty();
  bool _isLoading = false;

  UserModel get user => _user;
  bool get isLoading => _isLoading;

  /// 🔹 Fetch User Data
  Future<void> fetchUser(String uid) async {
    try {
      _isLoading = true;
      notifyListeners();

      final doc = await _db.collection('users').doc(uid).get();

      if (doc.exists) {
        _user = UserModel.fromSnapshot(doc);
      } else {
        _user = UserModel.empty();
      }
    } catch (e) {
      debugPrint("Fetch Error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 🔹 Create User
  Future<void> createUser(UserModel userModel) async {
    try {
      await _db.collection('users').doc(userModel.id).set(userModel.toJson());
      _user = userModel;
      notifyListeners();
    } catch (e) {
      debugPrint("Create Error: $e");
    }
  }

  /// 🔹 Update User
  Future<void> updateUser(UserModel updatedUser) async {
    try {
      await _db
          .collection('users')
          .doc(updatedUser.id)
          .update(updatedUser.toJson());
      _user = updatedUser;
      notifyListeners();
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  /// 🔹 Clear User (Logout case)
  void clearUser() {
    _user = UserModel.empty();
    notifyListeners();
  }
}

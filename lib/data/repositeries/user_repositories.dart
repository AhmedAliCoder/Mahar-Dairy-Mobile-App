import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:mahar_dairy_farm/authentication/models/user_model.dart';
import 'package:mahar_dairy_farm/exception/firebase_exception.dart';
import 'package:mahar_dairy_farm/exception/format_exception.dart';
import 'package:mahar_dairy_farm/exception/platform_exception.dart';

/// Repository class for user-related operations.
class UserRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// 🔹 Save user data to Firestore
  Future<void> saveUserRecord(UserModel user) async {
    try {
      await _db.collection("Users").doc(user.id).set(user.toJson());
    } on FirebaseAuthException catch (e) {
      print("FirebaseAuthException: ${e.code} | ${e.message}");
      throw e;
    } on FirebaseException catch (e) {
      print("FirebaseException: ${e.code} | ${e.message}");
      throw e;
    } on FormatException catch (e) {
      print("FormatException: $e");
      throw e;
    } on PlatformException catch (e) {
      print("PlatformException: ${e.code} | ${e.message}");
      throw e;
    } catch (e, stackTrace) {
      print("Unknown Error: $e");
      print("StackTrace: $stackTrace");
      throw e;
    } /*on FirebaseException catch (e) {
      throw TFirebaseException(e.code).message;
    } on FormatException {
      throw TFormatException('Invalid data format. Please check your input.');
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (_) {
      throw 'Something went wrong. Please try again';
    }*/
  }

  /// 🔹 Fetch single user data by ID
  Future<UserModel> fetchUserDetails(String userId) async {
    try {
      final documentSnapshot = await _db.collection("Users").doc(userId).get();

      if (documentSnapshot.exists) {
        return UserModel.fromSnapshot(documentSnapshot);
      } else {
        throw 'User not found';
      }
    } on FirebaseException catch (e) {
      throw TFirebaseException(e.code).message;
    } on FormatException {
      throw TFormatException('Invalid format while fetching data.');
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (_) {
      throw 'Something went wrong while fetching user.';
    }
  }

  /// 🔹 Update user data
  Future<void> updateUserRecord(UserModel user) async {
    try {
      await _db.collection("Users").doc(user.id).update(user.toJson());
    } on FirebaseException catch (e) {
      throw TFirebaseException(e.code).message;
    } on FormatException {
      throw TFormatException('Invalid data format.');
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (_) {
      throw 'Something went wrong while updating user.';
    }
  }

  /// 🔹 Delete user
  Future<void> deleteUserRecord(String userId) async {
    try {
      await _db.collection("Users").doc(userId).delete();
    } on FirebaseException catch (e) {
      throw TFirebaseException(e.code).message;
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (_) {
      throw 'Something went wrong while deleting user.';
    }
  }

  /// 🔹 Get all users (List)
  Future<List<UserModel>> getAllUsers() async {
    try {
      final querySnapshot = await _db.collection("Users").get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromSnapshot(doc))
          .toList();
    } on FirebaseException catch (e) {
      throw TFirebaseException(e.code).message;
    } on FormatException {
      throw TFormatException('Invalid format while fetching users.');
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (_) {
      throw 'Something went wrong while fetching users.';
    }
  }

  /// 🔹 Stream user data (Realtime updates)
  Stream<UserModel> streamUser(String userId) {
    try {
      return _db
          .collection("Users")
          .doc(userId)
          .snapshots()
          .map((event) => UserModel.fromSnapshot(event));
    } catch (e) {
      throw 'Something went wrong while streaming user.';
    }
  }
}

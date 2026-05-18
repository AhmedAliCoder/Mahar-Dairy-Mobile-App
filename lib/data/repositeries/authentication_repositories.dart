import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mahar_dairy_farm/SplashScreen/splash.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/buyer/buyer_navigation_menu.dart';
import 'package:mahar_dairy_farm/exception/firebase_auth_exception.dart';
import 'package:mahar_dairy_farm/exception/firebase_exception.dart';
import 'package:mahar_dairy_farm/exception/format_exception.dart';
import 'package:mahar_dairy_farm/exception/platform_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthenticationRepository {
  AuthenticationRepository._();
  static final instance = AuthenticationRepository._();
  final _auth = FirebaseAuth.instance;

  Future<void> screenRedirect(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    final bool isFirstTime = prefs.getBool('isFirstTime') ?? true;
    final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (isFirstTime) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SplashScreen()),
      );
    } else if (isLoggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const BuyerNavigationMenu()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen()),
      );
    }
  }

  //---------------Email & Password sign in
  //[Email Authentication]- SignIn
  //[Email Authentication]- Register
  Future<UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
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
    }
    /*on FirebaseAuthException catch (e) {
      throw FirebaseAuthException(
        code: e.code,
        message: TFirebaseAuthException(e.code).message,
      );
    } on FirebaseException catch (e) {
      throw TFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw TFormatException('Invalid data format. Please check your input.');
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw "Something went wrong. Please try again";
    }*/
  }
  //[Email Verification]- Mail Verification
  //[ReAuthentication]- ReAuthentication User
  //[Email Authentication]- Forgot Password

  //---------------Federated identity & social sign in
  //[Google Authentication]- GOOGLE
  //[Facebook Authentication]- FACEBOOK

  //---------------./end Federated identity & social sign in
  //[Logout user]- Valid for any Authentication.
  //[Delete user]- Remove user Auth and Firestore Account
}

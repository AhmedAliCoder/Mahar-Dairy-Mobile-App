import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';

class SignUpController {
  final GlobalKey<FormState> signUpFormKey = GlobalKey<FormState>();

  final TextEditingController fullName = TextEditingController();
  final TextEditingController username = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController password = TextEditingController();

  bool isChecked = false;
  bool obscurePassword = true;
  bool isLoading = false;

  void togglePasswordVisibility() {
    obscurePassword = !obscurePassword;
  }

  void toggleCheckbox(bool? value) {
    isChecked = value ?? false;
  }

  bool validateForm() {
    return signUpFormKey.currentState?.validate() == true && isChecked;
  }

  Future<void> signup(BuildContext context) async {
    if (!validateForm()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields and accept the terms.'),
        ),
      );
      return;
    }

    isLoading = true;
    try {
      final response = await AuthenticationRepository.instance
          .registerWithEmailAndPassword(
            fullName: fullName.text.trim(),
            username: username.text.trim(),
            email: email.text.trim(),
            phoneNumber: phone.text.trim(),
            password: password.text,
          );
      if (!context.mounted) return;

      if (response['verificationRequired'] == true) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VerifyEmailScreen(email: email.text.trim()),
          ),
        );
        return;
      }

      final rawUser = response['user'];
      if (rawUser is! Map<String, dynamic>) {
        throw StateError('The server did not return user details.');
      }
      final user = UserModel.fromJson(rawUser);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder:
              (_) =>
                  user.role == 'admin'
                      ? const AdminNavigationMenu()
                      : const UserNavigationMenu(),
        ),
        (_) => false,
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      isLoading = false;
    }
  }

  void dispose() {
    fullName.dispose();
    username.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
  }
}

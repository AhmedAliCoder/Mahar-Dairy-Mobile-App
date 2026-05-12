import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/models/user_model.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/verify_email.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/data/repositeries/user_repositories.dart';

class SignUpController {
  /// Form Key
  final GlobalKey<FormState> signUpFormKey = GlobalKey<FormState>();

  /// Text Controllers
  final TextEditingController firstName = TextEditingController();
  final TextEditingController lastName = TextEditingController();
  final TextEditingController username = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController password = TextEditingController();

  /// States
  bool isChecked = false;
  bool obscurePassword = true;

  /// Toggle password visibility
  void togglePasswordVisibility() {
    obscurePassword = !obscurePassword;
  }

  /// Toggle terms checkbox
  void toggleCheckbox(bool? value) {
    isChecked = value ?? false;
  }

  /// Form Validation
  bool validateForm() {
    if (!signUpFormKey.currentState!.validate()) {
      return false;
    }

    if (!isChecked) {
      return false;
    }

    return true;
  }

  void signup(BuildContext context) async {
    try {
      //  Start Loading
      /*TFullScreenLoader.openLoadingDialog(
          context, "We are processing your information...", TImage.lightAppLogo,
          isImage: true);
      //Cheak Internet Connnection
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected) {
        TFullScreenLoader.stopLoading(context);
        return;
      }

      //Form Validation
      if (!signUpFormKey.currentState!.validate()) {
        TFullScreenLoader.stopLoading(context);
        return;
      }
*/
      //Register user in the Firebase Authentication and Save user data in Firebase.
      final UserCredential = await AuthenticationRepository.instance
          .registerWithEmailAndPassword(
            email.text.trim(),
            password.text.trim(),
          );

      //Save Authenticated user data in the firebase Firestore
      final newUser = UserModel(
        id: UserCredential.user!.uid,
        firstName: firstName.text.trim(),
        lastName: lastName.text.trim(),
        username: username.text.trim(),
        email: email.text.trim(),
        phoneNumber: phone.text.trim(),
        profilePicture: '',
      );

      final userRepository = UserRepository();
      await userRepository.saveUserRecord(newUser);

      //Remove Loader
      /*TFullScreenLoader.stopLoading(context);

      //Show Success Message
      TLoaders.successSnackBar(
          title: "Congratulations",
          message:
              "Your Account Created Successfully! Verify Email to Continue.");
*/
      //Move to Verify Email Screen
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const VerifyEmailScreen()),
      );
    } catch (e) {
      Placeholder();
      //Remove Loader
      /*TFullScreenLoader.stopLoading(context);

      //Show Some Generic error to the user
      TLoaders.errorSnackBar(title: 'Oh Snap!', message: e.toString());*/
    }
  }

  /// Dispose controllers
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    username.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
  }
}

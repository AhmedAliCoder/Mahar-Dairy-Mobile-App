import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class TValidator {
  //Empty Text Validation
  static String? validateEmptyText(String? fieldName, String? value) {
    if (value!.isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  static String? validateEmail(String value) {
    if (value.isEmpty) {
      return "Email is Required";
    }

    final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

    if (!emailRegExp.hasMatch(value)) {
      return 'Invalid Email Address';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is Required.';
    }

    if (value.length < 6) {
      return 'Password must contains at least 6 characters long';
    }

    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contains at least One Uppercase letter';
    }

    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password must contains at least One number';
    }
    return null;
  }

  static String? validatePhoneNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }

    try {
      final phoneNumber = PhoneNumber.parse(value);

      if (!phoneNumber.isValid()) {
        return 'Invalid phone number';
      }
    } catch (e) {
      return 'Invalid phone number';
    }

    return null;
  }
}

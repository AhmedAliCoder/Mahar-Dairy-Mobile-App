import 'package:mahar_dairy_farm/utils/formatters/formatter.dart';

class UserModel {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String phoneNumber;
  final String profilePicture;
  final String role;
<<<<<<< HEAD:lib/authentication/user/models/user_model.dart
=======
  final bool emailVerified;
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48:lib/authentication/models/user_model.dart

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.profilePicture,
<<<<<<< HEAD:lib/authentication/user/models/user_model.dart
    required this.role,
=======
    this.role = 'user',
    this.emailVerified = false,
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48:lib/authentication/models/user_model.dart
  });

  // Formatted phone number
  String get formatPhoneNo => TFormatter.formatPhoneNumber(phoneNumber);

  // Safe name split
  static List<String> nameParts(String fullName) {
    final cleaned = fullName.trim();

    if (cleaned.isEmpty) return [];

    return cleaned.split(RegExp(r'\s+'));
  }

  // Empty user
  static UserModel empty() => const UserModel(
    id: '',
    fullName: '',
    username: '',
    email: '',
    phoneNumber: '',
    profilePicture: '',
    role: 'user',
<<<<<<< HEAD:lib/authentication/user/models/user_model.dart
=======
    emailVerified: false,
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48:lib/authentication/models/user_model.dart
  );

  // Convert UserModel to JSON
  // JSON will be sent to Node.js API
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'username': username,
      'email': email,
      'phoneNumber': phoneNumber,
      'profilePicture': profilePicture,
      'role': role,
<<<<<<< HEAD:lib/authentication/user/models/user_model.dart
    };
  }

  // Convert JSON received from Node.js API
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString() ?? '',
      profilePicture: json['profilePicture']?.toString() ?? '',
      role: json['role']?.toString().toLowerCase() ?? 'user',
=======
      'emailVerified': emailVerified,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> data) {
    return UserModel(
      id: data['id'] as String,
      fullName: data['fullName'] as String? ?? '',
      username: data['username'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phoneNumber: data['phoneNumber'] as String? ?? '',
      profilePicture: data['profilePicture'] as String? ?? '',
      role: data['role'] as String? ?? 'user',
      emailVerified: data['emailVerified'] as bool? ?? false,
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48:lib/authentication/models/user_model.dart
    );
  }

  // Copy user with changed values
  UserModel copyWith({
    String? id,
    String? fullName,
    String? username,
    String? email,
    String? phoneNumber,
    String? profilePicture,
    String? role,
<<<<<<< HEAD:lib/authentication/user/models/user_model.dart
=======
    bool? emailVerified,
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48:lib/authentication/models/user_model.dart
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePicture: profilePicture ?? this.profilePicture,
      role: role ?? this.role,
<<<<<<< HEAD:lib/authentication/user/models/user_model.dart
=======
      emailVerified: emailVerified ?? this.emailVerified,
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48:lib/authentication/models/user_model.dart
    );
  }
}

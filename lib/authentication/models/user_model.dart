import 'package:mahar_dairy_farm/utils/formatters/formatter.dart';

class UserModel {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String phoneNumber;
  final String profilePicture;
  final String role;
  final bool emailVerified;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.profilePicture,
    this.role = 'user',
    this.emailVerified = false,
  });

  // 🔥 formatted phone
  String get formatPhoneNo => TFormatter.formatPhoneNumber(phoneNumber);

  // 🔥 safe name split
  static List<String> nameParts(String fullName) {
    final cleaned = fullName.trim();
    if (cleaned.isEmpty) return [];
    return cleaned.split(RegExp(r'\s+'));
  }

  // 🔥 empty model
  static UserModel empty() => const UserModel(
    id: '',
    fullName: '',
    username: '',
    email: '',
    phoneNumber: '',
    profilePicture: '',
    role: 'user',
    emailVerified: false,
  );

  // 🔥 to JSON (FIXED)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'username': username,
      'email': email,
      'phoneNumber': phoneNumber,
      'profilePicture': profilePicture,
      'role': role,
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
    );
  }

  // 🔥 copyWith
  UserModel copyWith({
    String? id,
    String? fullName,
    String? username,
    String? email,
    String? phoneNumber,
    String? profilePicture,
    String? role,
    bool? emailVerified,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePicture: profilePicture ?? this.profilePicture,
      role: role ?? this.role,
      emailVerified: emailVerified ?? this.emailVerified,
    );
  }
}

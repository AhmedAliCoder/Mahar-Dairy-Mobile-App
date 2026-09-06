import 'package:mahar_dairy_farm/utils/formatters/formatter.dart';

class UserModel {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String phoneNumber;
  final String profilePicture;
  final String role;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.profilePicture,
    required this.role,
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
    role: 'buyer',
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
      role: json['role']?.toString().toLowerCase() ?? 'buyer',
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
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePicture: profilePicture ?? this.profilePicture,
      role: role ?? this.role,
    );
  }
}

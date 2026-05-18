import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mahar_dairy_farm/utils/formatters/formatter.dart';

class UserModel {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String phoneNumber;
  final String profilePicture;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.profilePicture,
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
    };
  }

  // 🔥 safe snapshot parsing
  factory UserModel.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw Exception("User data is null");
    }

    return UserModel(
      id: document.id,
      fullName: data['fullName'] ?? '',
      username: data['username'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      profilePicture: data['profilePicture'] ?? '',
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
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePicture: profilePicture ?? this.profilePicture,
    );
  }
}

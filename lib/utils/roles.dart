import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';

/// Product roles: Owner/Admin vs User (buyer + seller).
class AppRoles {
  static const admin = 'admin';
  static const user = 'user';

  static String normalize(String? role) {
    final value = (role ?? user).trim().toLowerCase();
    if (value == admin || value == 'owner') return admin;
    return user;
  }

  static bool isAdmin(String? role) => normalize(role) == admin;

  /// Buyer accounts are stored as `user` and shown as User in the app.
  static String label(String? role) => isAdmin(role) ? 'Admin' : 'User';

  static Widget homeFor(String? role) {
    return isAdmin(role)
        ? const AdminNavigationMenu()
        : const UserNavigationMenu();
  }
}
